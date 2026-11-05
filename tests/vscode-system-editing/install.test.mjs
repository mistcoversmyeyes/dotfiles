import test from 'node:test';
import assert from 'node:assert/strict';
import fs from 'node:fs/promises';
import os from 'node:os';
import path from 'node:path';
import { archive } from './helpers.mjs';
import { createHash } from 'node:crypto';
const api = await import('../../dot_config/vscode-system-editing/install.mjs').catch(() => ({}));
const { installServers, resolveInstalled } = api;
const integrity = b => 'sha256-'+createHash('sha256').update(b).digest('hex');
function manifest(bytes, extra={}) {return {servers:[{id:'kconfig',version:'0.3.4',platform:'linux-x64',url:'https://example.invalid/server.tar.gz',integrity:integrity(bytes),executable:'kconfig-lsp',...extra}]};}
async function fixture(t) {const root=await fs.mkdtemp(path.join(os.tmpdir(),'vscode install '));t.after(()=>fs.rm(root,{recursive:true,force:true}));return root;}

test('verified installation is usable and repeated installation needs no download', async t => {
  assert.equal(typeof installServers,'function','installer is implemented');
  const root=await fixture(t),bytes=archive(),m=manifest(bytes);
  const first=await installServers(m,root,process.execPath,async()=>bytes);
  assert.deepEqual(first.kconfig.cmd,[path.join(root,'kconfig','0.3.4','kconfig-lsp')]);
  assert.equal(await fs.readFile(first.kconfig.cmd[0],'utf8'),'sample executable');
  assert.equal((await fs.stat(first.kconfig.cmd[0])).mode&0o777,0o755);
  assert.deepEqual(await resolveInstalled(m,root,process.execPath),first);
  assert.deepEqual(await installServers(m,root,process.execPath,async()=>{throw Error('must not download');}),first);
});

test('bad digest leaves old installation and unrelated files unchanged', async t => {
  const root=await fixture(t),bytes=archive(),m=manifest(bytes,{integrity:'sha256-'+'0'.repeat(64)});
  await fs.mkdir(path.join(root,'kconfig','0.3.3'),{recursive:true});await fs.writeFile(path.join(root,'kconfig','0.3.3','old'),'keep');
  await fs.writeFile(path.join(root,'settings.json'),'unchanged');
  await assert.rejects(installServers(m,root,process.execPath,async()=>bytes),/integrity|digest|checksum/i);
  assert.equal(await fs.readFile(path.join(root,'kconfig','0.3.3','old'),'utf8'),'keep');
  assert.equal(await fs.readFile(path.join(root,'settings.json'),'utf8'),'unchanged');
  await assert.rejects(fs.stat(path.join(root,'kconfig','0.3.4')),{code:'ENOENT'});
});

for (const entry of [{name:'../escape',text:'bad'},{name:'/absolute-escape',text:'bad'},{name:'nested/../../escape',text:'bad'},{name:'kconfig-lsp',type:'2',link:'/etc/passwd'},{name:'kconfig-lsp',type:'1',link:'../elsewhere'}]) {
  test('rejects unsafe archive member '+entry.name+' type '+(entry.type??'0'),async t=>{
    const root=await fixture(t),bytes=archive([entry]);
    await assert.rejects(installServers(manifest(bytes),root,process.execPath,async()=>bytes),/archive|path|link|member/i);
    await assert.rejects(fs.stat(path.join(root,'kconfig','0.3.4')),{code:'ENOENT'});
  });
}

test('missing entrypoint and truncated archive do not publish a version',async t=>{
  const root=await fixture(t);
  for (const bytes of [archive([{name:'README',text:'no executable'}]),Buffer.from('not a tarball')]) {
    await assert.rejects(installServers(manifest(bytes),root,process.execPath,async()=>bytes));
    await assert.rejects(fs.stat(path.join(root,'kconfig','0.3.4')),{code:'ENOENT'});
  }
});

test('download failure and stale staging leave no active install',async t=>{
  const root=await fixture(t),bytes=archive();
  const stale=path.join(root,'kconfig','.staging-old');await fs.mkdir(stale,{recursive:true});await fs.writeFile(path.join(stale,'evidence'),'keep');
  await assert.rejects(installServers(manifest(bytes),root,process.execPath,async()=>{throw Error('network unavailable');}),/network unavailable/);
  assert.equal(await fs.readFile(path.join(stale,'evidence'),'utf8'),'keep');
  assert.ok((await fs.readdir(path.join(root,'kconfig'))).every(n=>n==='.staging-old'));
});

test('resolve rejects modified installation instead of trusting version name',async t=>{
  const root=await fixture(t),bytes=archive(),m=manifest(bytes);
  const result=await installServers(m,root,process.execPath,async()=>bytes);
  await fs.writeFile(result.kconfig.cmd[0],'changed');
  await assert.rejects(resolveInstalled(m,root,process.execPath),/integrity|changed|modified|hash/i);
  await assert.rejects(installServers(m,root,process.execPath,async()=>bytes),/existing|integrity|changed|modified|hash/i);
  assert.equal(await fs.readFile(result.kconfig.cmd[0],'utf8'),'changed');
});

test('Node server command keeps whitespace paths as separate arguments',async t=>{
  const root=await fixture(t),bytes=archive([{name:'package/dist/server.js',text:'console.log("fixture")'}]);
  const m=manifest(bytes,{id:'devicetree',version:'0.14.1',executable:'package/dist/server.js'});
  const result=await installServers(m,root,process.execPath,async()=>bytes);
  assert.deepEqual(result.devicetree.cmd,[process.execPath,path.join(root,'devicetree','0.14.1','package/dist/server.js'),'--stdio']);
});

test('unsupported platform and unsafe manifest paths fail before creating directories',async t=>{
  const root=await fixture(t),bytes=archive();
  for(const extra of [{platform:'linux-arm64'},{version:'../../elsewhere'},{id:'../elsewhere'},{executable:'../escape'}]) await assert.rejects(installServers(manifest(bytes,extra),root,process.execPath,async()=>bytes));
  assert.deepEqual(await fs.readdir(root),[]);
});

test('CMake uses the required stdio transport subcommand',async t=>{
  const root=await fixture(t),bytes=archive([{name:'neocmakelsp',text:'fixture'}]);
  const m=manifest(bytes,{id:'neocmakelsp',version:'0.11.2',executable:'neocmakelsp'});
  const result=await installServers(m,root,process.execPath,async()=>bytes);
  assert.deepEqual(result.neocmakelsp.cmd,[path.join(root,'neocmakelsp','0.11.2','neocmakelsp'),'stdio']);
});

test('non-executable native installation is not accepted as ready',async t=>{
  const root=await fixture(t),bytes=archive(),m=manifest(bytes);const result=await installServers(m,root,process.execPath,async()=>bytes);
  await fs.chmod(result.kconfig.cmd[0],0o600);
  await assert.rejects(resolveInstalled(m,root,process.execPath));
});
