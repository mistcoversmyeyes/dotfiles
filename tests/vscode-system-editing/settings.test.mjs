import test from 'node:test';
import assert from 'node:assert/strict';
import fs from 'node:fs/promises';
import os from 'node:os';
import path from 'node:path';
import { createRequire } from 'node:module';
const require = createRequire(new URL('../../dot_config/vscode-system-editing/package.json', import.meta.url));
const JSONC = require('jsonc-parser');
const api = await import('../../dot_config/vscode-system-editing/settings.mjs').catch(() => ({}));
const { planSettings, planRollback, applySettings, rollbackSettings } = api;
const serverPath = ['simpleLspClient.servers', 'devicetree'];
const changes = [{ path: serverPath, value: { cmd: ['node', '/with spaces/server.js', '--stdio'], filetypes: ['dts'] } }, { path: ['cmake.enableLanguageServices'], value: false }];
const source = '\uFEFF{\r\n    // keep this comment\r\n    "simpleLspClient.servers": { "shuck": {"cmd":["shuck"],"filetypes":["shellscript"]}, "custom": {"cmd":["other"],"filetypes":["x"]} },\r\n    "editor.fontSize": 16,\r\n}\r\n';
const parse = s => JSONC.parse(s.replace(/^\uFEFF/, ''), [], { allowTrailingComma: true });
async function fixture(t, text = source) {
  const dir = await fs.mkdtemp(path.join(os.tmpdir(), 'vscode settings '));
  t.after(() => fs.rm(dir, { recursive: true, force: true }));
  const target = path.join(dir, 'Machine', 'settings.json');
  const state = path.join(dir, 'backups');
  if (text !== null) { await fs.mkdir(path.dirname(target), { recursive: true }); await fs.writeFile(target, text, {mode: 0o640}); }
  return { dir, target, state };
}

test('preserves JSONC, BOM, CRLF, other servers and unrelated settings', () => {
  assert.equal(typeof planSettings, 'function', 'settings planner is implemented');
  const result = planSettings(source, changes);
  assert.ok(result.text.startsWith('\uFEFF{\r\n'));
  assert.ok(result.text.includes('// keep this comment\r\n'));
  assert.ok(result.text.includes('"shuck": {"cmd":["shuck"],"filetypes":["shellscript"]}'));
  assert.deepEqual(parse(result.text)['simpleLspClient.servers'].custom, { cmd: ['other'], filetypes: ['x'] });
  assert.deepEqual(parse(result.text)['simpleLspClient.servers'].devicetree.cmd, ['node', '/with spaces/server.js', '--stdio']);
  assert.equal(parse(result.text)['editor.fontSize'], 16);
  assert.equal(planSettings(result.text, changes).text, result.text);
  assert.deepEqual(planSettings(result.text, changes).journal, []);
});

test('rejects malformed JSONC and ambiguous managed ancestors before editing', () => {
  for (const value of ['{broken', '[]', '{"simpleLspClient.servers":null}', '{"simpleLspClient.servers":[]}', '{"simpleLspClient.servers":{},"simpleLspClient.servers":{}}', '{"simpleLspClient.servers":{"devicetree":{},"devicetree":{}}}']) {
    assert.throws(() => planSettings(value, changes));
  }
});

test('restores absent values and removes only newly created empty containers', () => {
  const first = planSettings('{}\n', changes);
  const undone = planRollback(first.text, first.journal);
  assert.deepEqual(parse(undone.text), {});
  assert.equal(planRollback(undone.text, first.journal).text, undone.text);
  const existed = planSettings('{"simpleLspClient.servers":{}}', changes);
  assert.deepEqual(parse(planRollback(existed.text, existed.journal).text), { 'simpleLspClient.servers': {} });
});

test('rollback preserves later unrelated settings and new server entries', () => {
  const first = planSettings(source, changes);
  let edited = JSONC.applyEdits(first.text.slice(1), JSONC.modify(first.text.slice(1), ['editor.fontSize'], 20, {}));
  edited = JSONC.applyEdits(edited, JSONC.modify(edited, ['simpleLspClient.servers', 'new-server'], {cmd:['new'], filetypes:['new']}, {}));
  const undone = parse(planRollback(edited, first.journal).text);
  assert.equal(undone['editor.fontSize'], 20);
  assert.deepEqual(undone['simpleLspClient.servers']['new-server'], {cmd:['new'], filetypes:['new']});
  assert.equal(undone['simpleLspClient.servers'].devicetree, undefined);
});

test('rollback preserves comments added inside a newly created parent', () => {
  const first = planSettings('{}', [changes[0]]);
  const text = first.text.replace('"simpleLspClient.servers": {', '"simpleLspClient.servers": {\n// user comment\n');
  const undone = planRollback(text, first.journal).text;
  assert.ok(undone.includes('// user comment'));
});

test('backup permissions, source bytes, target mode and no-op idempotence', async t => {
  const f = await fixture(t);
  const result = await applySettings(f.target, changes, f.state);
  assert.equal(result.changed, true);
  assert.equal(await fs.readFile(path.join(result.backupDir, 'original.jsonc'), 'utf8'), source);
  assert.equal((await fs.stat(result.backupDir)).mode & 0o777, 0o700);
  for (const file of ['original.jsonc', 'journal.json']) assert.equal((await fs.stat(path.join(result.backupDir, file))).mode & 0o777, 0o600);
  assert.equal((await fs.stat(f.target)).mode & 0o777, 0o640);
  const before = await fs.stat(f.target);
  assert.deepEqual(await applySettings(f.target, changes, f.state), {changed:false, backupDir:null});
  assert.equal((await fs.stat(f.target)).mtimeMs, before.mtimeMs);
  assert.equal((await fs.readdir(f.state)).length, 1);
  await rollbackSettings(f.target, result.backupDir);
  assert.deepEqual(parse(await fs.readFile(f.target, 'utf8')), parse(source));
});

test('managed conflict rejects the entire rollback without changing bytes', async t => {
  const f = await fixture(t);
  const result = await applySettings(f.target, changes, f.state);
  const edited = await fs.readFile(f.target, 'utf8');
  const altered = '\uFEFF' + JSONC.applyEdits(edited.slice(1), JSONC.modify(edited.slice(1), ['cmake.enableLanguageServices'], 'user override', {}));
  await fs.writeFile(f.target, altered);
  await assert.rejects(rollbackSettings(f.target, result.backupDir), /conflict/i);
  assert.equal(await fs.readFile(f.target, 'utf8'), altered);
});

test('missing original file returns to absence after rollback', async t => {
  const f = await fixture(t, null);
  const result = await applySettings(f.target, changes, f.state);
  assert.equal(parse(await fs.readFile(f.target, 'utf8'))['cmake.enableLanguageServices'], false);
  await rollbackSettings(f.target, result.backupDir);
  await assert.rejects(fs.stat(f.target), {code:'ENOENT'});
  assert.deepEqual(await rollbackSettings(f.target, result.backupDir), {changed:false});
});

test('missing original file retains later user content', async t => {
  const f = await fixture(t, null);
  const result = await applySettings(f.target, changes, f.state);
  let text = await fs.readFile(f.target, 'utf8');
  text = JSONC.applyEdits(text, JSONC.modify(text, ['editor.fontSize'], 21, {}));
  await fs.writeFile(f.target, text);
  await rollbackSettings(f.target, result.backupDir);
  assert.deepEqual(parse(await fs.readFile(f.target, 'utf8')), {'editor.fontSize':21});
});

test('rejects symlink settings and malformed file without backups', async t => {
  const f = await fixture(t, '{broken');
  await assert.rejects(applySettings(f.target, changes, f.state));
  assert.equal(await fs.readFile(f.target, 'utf8'), '{broken');
  await assert.rejects(fs.stat(f.state), {code:'ENOENT'});
  await fs.rename(f.target, f.target + '.real');
  await fs.symlink(f.target + '.real', f.target);
  await assert.rejects(applySettings(f.target, changes, f.state), /regular|symbolic|link/i);
  assert.equal(await fs.readFile(f.target + '.real', 'utf8'), '{broken');
});

test('detects an external edit between planning and commit', async t => {
  const f = await fixture(t);
  const originalWrite = fs.writeFile;
  t.mock.method(fs, 'writeFile', async (file, ...args) => {
    if (String(file).endsWith('journal.json')) await originalWrite(f.target, '{"user":"new text"}\n');
    return originalWrite(file, ...args);
  });
  await assert.rejects(applySettings(f.target, changes, f.state), /concurrent|changed/i);
  assert.equal(await fs.readFile(f.target, 'utf8'), '{"user":"new text"}\n');
});
