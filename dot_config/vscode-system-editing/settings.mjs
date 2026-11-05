import fs from 'node:fs/promises';
import { constants } from 'node:fs';
import path from 'node:path';
import { randomUUID } from 'node:crypto';
import { isDeepStrictEqual } from 'node:util';
import JSONC from 'jsonc-parser';

function document(text) {
  const bom = text.startsWith('\uFEFF') ? '\uFEFF' : '';
  const body = text.slice(bom.length);
  const errors = [];
  const root = JSONC.parseTree(body, errors, { allowTrailingComma: true, allowEmptyContent: true });
  if (errors.length || (root && root.type !== 'object')) throw new Error('Settings must be a valid JSONC object');
  return { bom, body, root };
}

function validatePath(parts) {
  if (!Array.isArray(parts) || !parts.length || parts.some(p => typeof p !== 'string' || !p.length)) throw new Error('Invalid managed path');
}

function child(node, key) {
  if (!node) return undefined;
  if (node.type !== 'object') throw new Error('Managed parent must be an object');
  const matches = (node.children ?? []).filter(p => p.children[0].value === key);
  if (matches.length > 1) throw new Error(`Duplicate managed key: ${key}`);
  return matches[0]?.children[1];
}

function uniqueTree(node) {
  if (!node) return;
  if (node.type === 'object') {
    const seen = new Set();
    for (const prop of node.children ?? []) {
      const key = prop.children[0].value;
      if (seen.has(key)) throw new Error(`Duplicate managed key: ${key}`);
      seen.add(key);
      uniqueTree(prop.children[1]);
    }
  } else if (node.type === 'array') for (const item of node.children ?? []) uniqueTree(item);
}

function valueAt(root, parts) {
  validatePath(parts);
  let node = root;
  for (const part of parts) node = child(node, part);
  uniqueTree(node);
  return node ? { exists: true, value: JSON.parse(JSON.stringify(JSONC.getNodeValue(node))) } : { exists: false };
}

function missingParents(root, parts) {
  const out = [];
  let node = root;
  for (let i = 0; i < parts.length - 1; i++) {
    node = child(node, parts[i]);
    if (!node) out.push(parts.slice(0, i + 1));
  }
  return out;
}

function format(body) {
  const indent = body.match(/\n([\t ]+)"/)?.[1] ?? '    ';
  return { insertSpaces: !indent.includes('\t'), tabSize: indent.includes('\t') ? 1 : indent.length, eol: body.includes('\r\n') ? '\r\n' : '\n' };
}

function edit(text, parts, state) {
  const d = document(text);
  // Formatting the containing line would also rewrite unrelated inline servers.
  // Format only the new value inside jsonc-parser's minimal insertion/replacement.
  const edits = JSONC.modify(d.body, parts, state.exists ? state.value : undefined, {});
  if (!state.exists) {
    for (const item of edits) {
      const removed = d.body.slice(item.offset, item.offset + item.length);
      const scanner = JSONC.createScanner(removed, false);
      const comments = [];
      for (let kind = scanner.scan(); kind !== JSONC.SyntaxKind.EOF; kind = scanner.scan()) {
        if ([JSONC.SyntaxKind.LineCommentTrivia, JSONC.SyntaxKind.BlockCommentTrivia].includes(kind)) comments.push(removed.slice(scanner.getTokenOffset(), scanner.getTokenOffset() + scanner.getTokenLength()));
      }
      if (comments.length) item.content = format(d.body).eol + comments.join(format(d.body).eol) + format(d.body).eol + item.content;
    }
  }
  if (state.exists && state.value !== null && typeof state.value === 'object') {
    const style = format(d.body);
    const unit = style.insertSpaces ? ' '.repeat(style.tabSize) : '\t';
    const raw = JSON.stringify(state.value);
    const pretty = JSON.stringify(state.value, null, unit).split('\n').map((line, i) => i ? unit.repeat(parts.length) + line : line).join(style.eol);
    for (const item of edits) {
      const offset = item.content.lastIndexOf(raw);
      if (offset >= 0) item.content = item.content.slice(0, offset) + pretty + item.content.slice(offset + raw.length);
    }
  }
  return d.bom + JSONC.applyEdits(d.body, edits);
}

export function planSettings(text, changes) {
  const d = document(text);
  const journal = [];
  const seen = new Set();
  for (const change of changes) {
    validatePath(change.path);
    const key = JSON.stringify(change.path);
    if (seen.has(key)) throw new Error('Duplicate change path');
    seen.add(key);
    if (change.value === undefined) throw new Error('Managed value must be JSON');
    const before = valueAt(d.root, change.path);
    const after = { exists: true, value: change.value };
    if (!isDeepStrictEqual(before, after)) journal.push({ path: change.path, before, after, createdParents: missingParents(d.root, change.path) });
  }
  for (const item of journal) text = edit(text, item.path, item.after);
  return { text, journal };
}

function hasComments(body, node) {
  const scan = JSONC.createScanner(body.slice(node.offset, node.offset + node.length), false);
  for (let kind = scan.scan(); kind !== JSONC.SyntaxKind.EOF; kind = scan.scan()) {
    if (kind === JSONC.SyntaxKind.LineCommentTrivia || kind === JSONC.SyntaxKind.BlockCommentTrivia) return true;
  }
  return false;
}

export function planRollback(text, journal) {
  const d = document(text);
  const actions = [];
  for (const item of journal) {
    if (typeof item.before?.exists !== 'boolean' || typeof item.after?.exists !== 'boolean') throw new Error('Invalid backup journal');
    const current = valueAt(d.root, item.path);
    if (isDeepStrictEqual(current, item.before)) continue;
    if (!isDeepStrictEqual(current, item.after)) throw new Error(`Rollback conflict: ${item.path.join(' / ')}`);
    actions.push(item);
  }
  for (const item of actions) text = edit(text, item.path, item.before);
  const parents = [...new Map(actions.flatMap(i => i.createdParents ?? []).map(p => [JSON.stringify(p), p])).values()].sort((a,b) => b.length - a.length);
  for (const parts of parents) {
    const now = document(text);
    let node = now.root;
    for (const part of parts) node = child(node, part);
    if (node?.type === 'object' && !(node.children?.length) && !hasComments(now.body, node)) text = edit(text, parts, {exists:false});
  }
  return { text, journal: actions };
}

async function snapshot(target) {
  let handle;
  try {
    handle = await fs.open(target, constants.O_RDONLY | constants.O_NOFOLLOW);
    const stat = await handle.stat();
    if (!stat.isFile()) throw new Error('Settings target must be a regular file');
    return { exists: true, text: await handle.readFile('utf8'), dev: stat.dev, ino: stat.ino, mode: stat.mode & 0o777 };
  } catch (e) {
    if (e.code === 'ENOENT') return { exists:false, text:'{}\n' };
    if (e.code === 'ELOOP') throw new Error('Symbolic link settings targets are not supported');
    throw e;
  } finally { await handle?.close(); }
}

async function assertUnchanged(target, before) {
  const current = await snapshot(target);
  if (current.exists !== before.exists || current.text !== before.text || current.dev !== before.dev || current.ino !== before.ino) throw new Error('Settings changed concurrently; no settings were written');
}

async function commit(target, before, text, remove = false) {
  await fs.mkdir(path.dirname(target), {recursive:true, mode:0o700});
  const temporary = path.join(path.dirname(target), `.${path.basename(target)}.${randomUUID()}.tmp`);
  try {
    if (!remove) {
      await fs.writeFile(temporary, text, {flag:'wx', mode:before.mode ?? 0o600});
      await fs.chmod(temporary, before.mode ?? 0o600);
    }
    await assertUnchanged(target, before);
    if (remove) await fs.unlink(target);
    else await fs.rename(temporary, target);
  } finally { await fs.rm(temporary, {force:true}); }
}

export async function applySettings(target, changes, stateRoot) {
  target = path.resolve(target);
  const before = await snapshot(target);
  const planned = planSettings(before.text, changes);
  if (!planned.journal.length) return { changed:false, backupDir:null };
  await fs.mkdir(stateRoot, {recursive:true, mode:0o700});
  const stamp = new Date().toISOString().replaceAll(':', '-');
  const backupDir = await fs.mkdtemp(path.join(stateRoot, `${stamp}-`));
  await fs.chmod(backupDir, 0o700);
  if (before.exists) await fs.writeFile(path.join(backupDir, 'original.jsonc'), before.text, {mode:0o600, flag:'wx'});
  await fs.writeFile(path.join(backupDir, 'journal.json'), JSON.stringify({schema:1, target, existed:before.exists, journal:planned.journal}, null, 2) + '\n', {mode:0o600, flag:'wx'});
  await commit(target, before, planned.text);
  return { changed:true, backupDir };
}

export async function rollbackSettings(target, backupDir) {
  target = path.resolve(target);
  const journalFile = path.join(backupDir, 'journal.json');
  const info = await snapshot(journalFile);
  if (!info.exists) throw new Error('Backup journal is missing');
  const backup = JSON.parse(info.text);
  if (backup.schema !== 1 || backup.target !== target || typeof backup.existed !== 'boolean' || !Array.isArray(backup.journal)) throw new Error('Backup does not belong to this settings target');
  const before = await snapshot(target);
  const planned = planRollback(before.text, backup.journal);
  if (!planned.journal.length) return {changed:false};
  const d = document(planned.text);
  const empty = !d.root || !d.root.children?.length;
  const scan = JSONC.createScanner(d.body, false);
  let comment = false;
  for (let kind = scan.scan(); kind !== JSONC.SyntaxKind.EOF; kind = scan.scan()) if ([JSONC.SyntaxKind.LineCommentTrivia, JSONC.SyntaxKind.BlockCommentTrivia].includes(kind)) comment = true;
  await commit(target, before, planned.text, !backup.existed && empty && !comment);
  return {changed:true};
}
