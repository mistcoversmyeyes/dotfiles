import fs from 'node:fs/promises';
import { constants } from 'node:fs';
import path from 'node:path';
import { createHash } from 'node:crypto';
import { isDeepStrictEqual } from 'node:util';
import * as tar from 'tar';

const ids = new Set(['neocmakelsp', 'devicetree', 'kconfig']);
const hash = bytes => createHash('sha256').update(bytes).digest('hex');
function safeRelative(name) {
  return typeof name === 'string' && name.length && !name.startsWith('/') && !/^[A-Za-z]:/.test(name) && !name.includes('\\') && !name.split('/').includes('..');
}
function validate(manifest) {
  if (!Array.isArray(manifest?.servers) || !manifest.servers.length) throw new Error('Invalid server manifest');
  const seen = new Set();
  for (const row of manifest.servers) {
    if (!ids.has(row.id) || seen.has(row.id) || !/^\d+\.\d+\.\d+$/.test(row.version) || !safeRelative(row.executable)) throw new Error('Invalid manifest identity or executable path');
    if (row.platform !== `${process.platform}-${process.arch}` || row.platform !== 'linux-x64') throw new Error('Unsupported server platform');
    if (new URL(row.url).protocol !== 'https:' || !/^(sha256-[a-f0-9]{64}|sha512-[A-Za-z0-9+/]{86}==)$/.test(row.integrity)) throw new Error('Invalid source URL or integrity');
    seen.add(row.id);
  }
}
async function download(url) {
  const response = await fetch(url, {signal:AbortSignal.timeout(30000)});
  if (!response.ok) throw new Error(`Download failed: HTTP ${response.status} for ${url}`);
  const parts = []; let size = 0;
  for await (const chunk of response.body) {
    size += chunk.length;
    if (size > 64 * 1024 * 1024) throw new Error('Download exceeds 64 MiB');
    parts.push(chunk);
  }
  return Buffer.concat(parts);
}
function checkIntegrity(bytes, expected) {
  const dash = expected.indexOf('-');
  const algorithm = expected.slice(0,dash);
  const actual = createHash(algorithm).update(bytes).digest(algorithm === 'sha256' ? 'hex' : 'base64');
  if (actual !== expected.slice(dash+1)) throw new Error('Archive integrity digest mismatch');
}
async function filesAt(root, sub = '') {
  const out = {};
  for (const entry of await fs.readdir(path.join(root,sub), {withFileTypes:true})) {
    const relative = path.join(sub,entry.name);
    if (!sub && entry.name === 'installation.json') continue;
    if (entry.isDirectory()) Object.assign(out,await filesAt(root,relative));
    else if (entry.isFile()) out[relative] = hash(await fs.readFile(path.join(root,relative)));
    else throw new Error('Installed file is not a regular file or directory');
  }
  return out;
}
async function resolveRow(row, dataRoot, nodePath) {
  const directory = path.join(dataRoot,row.id,row.version);
  const stat = await fs.lstat(directory);
  if (!stat.isDirectory() || stat.isSymbolicLink()) throw new Error('Existing install must be a regular directory');
  const marker = path.join(directory,'installation.json');
  if (!(await fs.lstat(marker)).isFile()) throw new Error('Invalid installation marker');
  const record = JSON.parse(await fs.readFile(marker,'utf8'));
  if (record.schema !== 1 || record.id !== row.id || record.version !== row.version || record.integrity !== row.integrity || record.executable !== row.executable || !isDeepStrictEqual(record.files,await filesAt(directory))) throw new Error(`Installed ${row.id} integrity changed; existing files were preserved`);
  const executable = path.join(directory,row.executable);
  if (!(await fs.lstat(executable)).isFile()) throw new Error('Installed executable missing or not regular');
  if (row.id !== 'devicetree') await fs.access(executable, constants.X_OK);
  if (row.id === 'devicetree') {
    if (!path.isAbsolute(nodePath) || !(await fs.stat(nodePath)).isFile()) throw new Error('Node runtime path is invalid');
    await fs.access(nodePath, constants.X_OK);
  }
  return {version:row.version, cmd:row.id === 'devicetree' ? [nodePath,executable,'--stdio'] : row.id === 'neocmakelsp' ? [executable,'stdio'] : [executable]};
}

export async function resolveInstalled(manifest, dataRoot, nodePath) {
  validate(manifest);
  const result = {};
  for (const row of manifest.servers) result[row.id] = await resolveRow(row,dataRoot,nodePath);
  return result;
}

export async function installServers(manifest, dataRoot, nodePath, fetchBytes = download) {
  validate(manifest);
  const result = {};
  for (const row of manifest.servers) {
    const directory = path.join(dataRoot,row.id,row.version);
    let exists = true;
    try { await fs.lstat(directory); } catch (e) { if (e.code === 'ENOENT') exists = false; else throw e; }
    if (exists) { result[row.id] = await resolveRow(row,dataRoot,nodePath); continue; }
    const bytes = await fetchBytes(row.url);
    checkIntegrity(bytes,row.integrity);
    const parent = path.dirname(directory);
    await fs.mkdir(parent,{recursive:true,mode:0o700});
    const work = await fs.mkdtemp(path.join(parent,'.staging-'));
    try {
      const archive = path.join(work,'archive.tgz');
      await fs.writeFile(archive,bytes,{mode:0o600});
      let invalid = false, total = 0;
      await tar.t({file:archive,strict:true,preservePaths:true,onReadEntry(entry) {
        total += entry.size;
        if (!safeRelative(entry.path) || !['File','OldFile','Directory'].includes(entry.type) || entry.linkpath || total > 128*1024*1024) invalid = true;
      }});
      if (invalid) throw new Error('Unsafe archive path, link, or member');
      const unpacked = path.join(work,'unpacked');
      await fs.mkdir(unpacked,{mode:0o700});
      await tar.x({file:archive,cwd:unpacked,strict:true,preservePaths:false});
      const executable = path.join(unpacked,row.executable);
      if (!(await fs.lstat(executable)).isFile()) throw new Error('Archive entrypoint is not a regular file');
      if (row.id !== 'devicetree') await fs.chmod(executable,0o755);
      const record = {schema:1,id:row.id,version:row.version,integrity:row.integrity,executable:row.executable,files:await filesAt(unpacked)};
      await fs.writeFile(path.join(unpacked,'installation.json'),JSON.stringify(record,null,2)+'\n',{flag:'wx',mode:0o600});
      await fs.rename(unpacked,directory);
      result[row.id] = await resolveRow(row,dataRoot,nodePath);
    } finally { await fs.rm(work,{recursive:true,force:true}); }
  }
  return result;
}
