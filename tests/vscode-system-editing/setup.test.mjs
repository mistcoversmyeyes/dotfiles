import test from 'node:test';
import assert from 'node:assert/strict';
import fs from 'node:fs/promises';
import os from 'node:os';
import path from 'node:path';
import { fileURLToPath } from 'node:url';
import { createHash } from 'node:crypto';
import { archive } from './helpers.mjs';
const configSource=fileURLToPath(new URL('../../dot_config/vscode-system-editing/',import.meta.url));
const api=await import('../../dot_config/vscode-system-editing/setup.mjs').catch(()=>({}));
const {buildChanges,preflight,run}=api;
const readJson=async p=>JSON.parse(await fs.readFile(p,'utf8'));
// Synthetic packages exercise the transaction, not real language-server compatibility.
async function fixture(t,{deviceTreeVersion='0.14.1',includeDeviceTree=false}={}){
  const home=await fs.mkdtemp(path.join(os.tmpdir(),'setup home '));t.after(()=>fs.rm(home,{recursive:true,force:true}));
  const config=path.join(home,'.config','vscode-system-editing');await fs.mkdir(config,{recursive:true});
  for(const file of ['package.json','package-lock.json','settings.mjs','install.mjs','defaults.json','servers.json','devicetree.json'])try{await fs.copyFile(path.join(configSource,file),path.join(config,file));}catch(e){if(e.code!=='ENOENT')throw e;}
  await fs.symlink(path.join(configSource,'node_modules'),path.join(config,'node_modules'));
  const target=path.join(home,'.vscode-server/data/Machine/settings.json');await fs.mkdir(path.dirname(target),{recursive:true});
  const original='{"nix.serverPath":"/existing/nil","files.associations":{"*.asm":"gas","*.txt":"wat"},"editor.acceptSuggestionOnEnter":"on","devicetree.diagnostics.enableSyntaxValidation":true,"devicetree.diagnostics.enableWarnings":true,"simpleLspClient.servers":{"shuck":{"cmd":["shuck"],"filetypes":["shellscript"]},"devicetree":{"cmd":["existing-dts"],"filetypes":["dts"]}}}\n';await fs.writeFile(target,original);
  const bins=path.join(home,'bin');await fs.mkdir(bins);await fs.writeFile(path.join(bins,'npm'),'#!/bin/sh\nexit 0\n',{mode:0o755});await fs.writeFile(path.join(bins,'cmake'),'#!/bin/sh\necho cmake version 3.22.1\n',{mode:0o755});
  const bytes={};const rows=[];
  const specs=[['neocmakelsp','neocmakelsp'],['kconfig','kconfig-lsp']];
  if(includeDeviceTree)specs.push(['devicetree','package/dist/server.js']);
  for(const [id,exe]of specs){
    bytes['https://test.invalid/'+id]=archive([{name:exe,text:'fixture '+id}]);
    rows.push({id,version:id==='neocmakelsp'?'0.11.2':id==='devicetree'?deviceTreeVersion:'0.3.4',platform:'linux-x64',url:'https://test.invalid/'+id,integrity:'sha256-'+createHash('sha256').update(bytes['https://test.invalid/'+id]).digest('hex'),executable:exe});
  }
  await fs.writeFile(path.join(config,'servers.json'),JSON.stringify({servers:rows}));
  t.mock.method(os,'release',()=> '6.6-microsoft-standard-WSL2');
  const logs=[];t.mock.method(console,'log',(...args)=>logs.push(args.join(' ')));t.mock.method(console,'error',(...args)=>logs.push(args.join(' ')));
  const env={...process.env,HOME:home,XDG_CONFIG_HOME:path.join(home,'.config'),PATH:bins};
  return {home,config,target,original,env,bytes,logs};
}
async function installFixture(t,f){t.mock.method(globalThis,'fetch',async url=>{assert.ok(f.bytes[url]);return new Response(f.bytes[url]);});assert.equal(await run(['install'],f.env),0);}

test('help is offline and works without config directory or dependencies',async t=>{
  assert.equal(typeof run,'function','setup CLI is implemented');
  const root=await fs.mkdtemp(path.join(os.tmpdir(),'setup help '));t.after(()=>fs.rm(root,{recursive:true,force:true}));
  t.mock.method(globalThis,'fetch',()=>{throw Error('network forbidden');});t.mock.method(console,'log',()=>{});
  assert.equal(await run(['--help'],{...process.env,HOME:root,XDG_CONFIG_HOME:path.join(root,'absent')}),0);
  assert.deepEqual(await fs.readdir(root),[]);
});

test('preflight rejects wrong host, architecture and unusable Node',()=>{
  assert.equal(typeof preflight,'function');
  const host={platform:'linux',arch:'x64',kernelRelease:'6.6-microsoft-standard-WSL2',nodeVersion:'24.8.0',nodePath:process.execPath};
  assert.doesNotThrow(()=>preflight(host));
  for(const bad of [{platform:'win32'},{kernelRelease:'6.8-native-linux'},{arch:'arm64'},{nodeVersion:'18.0.0'},{nodePath:'/missing/node'}])assert.throws(()=>preflight({...host,...bad}));
});

test('install writes verified servers but leaves settings untouched',async t=>{
  const f=await fixture(t);await installFixture(t,f);
  assert.equal(await fs.readFile(f.target,'utf8'),f.original);
  assert.ok((await fs.stat(path.join(f.home,'.local/share/vscode-language-servers/kconfig/0.3.4/installation.json'))).isFile());
});

test('configure is offline, restricted to managed keys, idempotent and reports backup',async t=>{
  const f=await fixture(t);await installFixture(t,f);
  t.mock.method(globalThis,'fetch',()=>{throw Error('configure must be offline');});
  assert.equal(await run(['configure'],f.env),0);
  const after=await readJson(f.target),before=JSON.parse(f.original);
  assert.equal(after['nix.serverPath'],'/existing/nil');assert.deepEqual(after['files.associations'],{...before['files.associations'],'CMakeLists.txt':'cmake'});
  assert.equal(after['editor.acceptSuggestionOnEnter'],'on');assert.deepEqual(after['simpleLspClient.servers'].shuck,before['simpleLspClient.servers'].shuck);
  assert.equal(after['cmake.enableLanguageServices'],false);assert.equal(after['devicetree.diagnostics.enableWarnings'],true);assert.equal(after['devicetree.diagnostics.enableSyntaxValidation'],true);
  assert.deepEqual(after['simpleLspClient.servers'].devicetree,before['simpleLspClient.servers'].devicetree);
  assert.deepEqual(after['simpleLspClient.servers'].neocmakelsp.filetypes,['cmake']);assert.deepEqual(after['simpleLspClient.servers'].kconfig.filetypes,['kconfig']);
  assert.equal(after['simpleLspClient.servers'].neocmakelsp.initializationOptions.scan_cmake_in_package,false);
  const backupRoot=path.join(f.home,'.local/state/vscode-system-editing/backups');assert.equal((await fs.readdir(backupRoot)).length,1);
  assert.ok(f.logs.some(s=>s.includes(f.target)));assert.ok(f.logs.some(s=>s.includes(backupRoot)));
  const text=await fs.readFile(f.target,'utf8');assert.equal(await run(['configure'],f.env),0);assert.equal(await fs.readFile(f.target,'utf8'),text);assert.equal((await fs.readdir(backupRoot)).length,1);
});

test('rollback preserves later user changes and rejects foreign journal keys',async t=>{
  const f=await fixture(t);await installFixture(t,f);assert.equal(await run(['configure'],f.env),0);
  const backups=path.join(f.home,'.local/state/vscode-system-editing/backups');const backup=path.join(backups,(await fs.readdir(backups))[0]);
  const after=await readJson(f.target);after['editor.fontSize']=19;await fs.writeFile(f.target,JSON.stringify(after));
  assert.equal(await run(['rollback',backup],f.env),0);const actual=await readJson(f.target);assert.equal(actual['editor.fontSize'],19);assert.deepEqual(actual['simpleLspClient.servers'].devicetree,JSON.parse(f.original)['simpleLspClient.servers'].devicetree);assert.equal(actual['files.associations']['CMakeLists.txt'],undefined);assert.equal(actual['files.associations']['*.txt'],'wat');
  const journal=await readJson(path.join(backup,'journal.json'));journal.journal.push({path:['editor.fontSize'],before:{exists:false},after:{exists:true,value:19}});await fs.writeFile(path.join(backup,'journal.json'),JSON.stringify(journal));
  const bytes=await fs.readFile(f.target,'utf8');assert.notEqual(await run(['rollback',backup],f.env),0);assert.equal(await fs.readFile(f.target,'utf8'),bytes);
});

test('invalid arguments, missing backends and missing dependencies never write settings',async t=>{
  const f=await fixture(t);
  for(const args of [['invalid'],['configure','--target','/elsewhere'],['rollback'],['configure']])assert.notEqual(await run(args,f.env),0);
  await fs.unlink(path.join(f.config,'node_modules'));assert.notEqual(await run(['configure'],f.env),0);
  assert.equal(await fs.readFile(f.target,'utf8'),f.original);
});

test('wrong WSL host is rejected before installation or settings writes',async t=>{
  const f=await fixture(t);t.mock.method(os,'release',()=> '6.8-native-linux');
  assert.notEqual(await run(['configure'],f.env),0);assert.equal(await fs.readFile(f.target,'utf8'),f.original);
  await assert.rejects(fs.stat(path.join(f.home,'.local/share/vscode-language-servers')),{code:'ENOENT'});
});


test('missing CMake runtime stops configure before switching off old language services',async t=>{
  const f=await fixture(t);await installFixture(t,f);await fs.unlink(path.join(f.home,'bin','cmake'));
  assert.notEqual(await run(['configure'],f.env),0);assert.equal(await fs.readFile(f.target,'utf8'),f.original);
});


test('known incompatible DeviceTree integration refuses configure before settings or backup writes',async t=>{
  const f=await fixture(t,{includeDeviceTree:true});await installFixture(t,f);
  const backups=path.join(f.home,'.local/state/vscode-system-editing/backups');
  assert.equal(await run(['configure'],f.env),1);
  assert.equal(await fs.readFile(f.target,'utf8'),f.original);
  await assert.rejects(fs.stat(backups),{code:'ENOENT'});
  assert.ok(f.logs.some(s=>s.includes('deferred')));
});


test('active manifest and changes contain only two new backends plus the exact CMake association',async()=>{
  const defaults=await readJson(path.join(configSource,'defaults.json'));
  const manifest=await readJson(path.join(configSource,'servers.json'));
  assert.deepEqual(manifest.servers.map(s=>s.id).sort(),['kconfig','neocmakelsp']);
  const changes=buildChanges(defaults,{neocmakelsp:{cmd:['/cmake-lsp','stdio']},kconfig:{cmd:['/kconfig-lsp']}});
  assert.deepEqual(changes.map(c=>c.path.join('/')).sort(),[
    'cmake.enableLanguageServices','cmake.configureOnOpen','cmake.configureOnEdit','cmake.enableAutomaticKitScan',
    'simpleLspClient.servers/neocmakelsp','simpleLspClient.servers/kconfig','files.associations/CMakeLists.txt'].sort());
  assert.equal(changes.find(c=>c.path[0]==='files.associations').value,'cmake');
});

test('legacy DeviceTree journals remain rollback-compatible after narrowing active scope',async t=>{
  const f=await fixture(t);
  const {applySettings}=await import('../../dot_config/vscode-system-editing/settings.mjs');
  const result=await applySettings(f.target,[
    {path:['devicetree.diagnostics.enableSyntaxValidation'],value:false},
    {path:['devicetree.diagnostics.enableWarnings'],value:false},
    {path:['simpleLspClient.servers','devicetree'],value:{cmd:['old-backend'],filetypes:['dts']}}
  ],path.join(f.home,'legacy-backups'));
  assert.equal(await run(['rollback',result.backupDir],f.env),0);
  assert.deepEqual(await readJson(f.target),JSON.parse(f.original));
});

test('any deferred DeviceTree manifest is refused without enabling an unverified replacement',async t=>{
  const f=await fixture(t,{includeDeviceTree:true,deviceTreeVersion:'0.0.0'});await installFixture(t,f);
  assert.equal(await run(['configure'],f.env),1);
  assert.equal(await fs.readFile(f.target,'utf8'),f.original);
  await assert.rejects(fs.stat(path.join(f.home,'.local/state/vscode-system-editing/backups')),{code:'ENOENT'});
});

test('rollback of a new association parent preserves a later unrelated association',async t=>{
  const f=await fixture(t);const before=JSON.parse(f.original);delete before['files.associations'];await fs.writeFile(f.target,JSON.stringify(before));await installFixture(t,f);
  assert.equal(await run(['configure'],f.env),0);
  const backupRoot=path.join(f.home,'.local/state/vscode-system-editing/backups');const dir=path.join(backupRoot,(await fs.readdir(backupRoot))[0]);
  const current=await readJson(f.target);current['files.associations']['*.custom']='plaintext';await fs.writeFile(f.target,JSON.stringify(current));
  assert.equal(await run(['rollback',dir],f.env),0);
  assert.deepEqual((await readJson(f.target))['files.associations'],{'*.custom':'plaintext'});
});


test('independent DeviceTree configure requires the published client and preserves unrelated paths on rollback',async t=>{
  const f=await fixture(t);
  const before=JSON.parse(f.original);delete before['simpleLspClient.servers'].devicetree;
  await fs.writeFile(f.target,JSON.stringify(before));
  assert.equal(await run(['configure-devicetree'],f.env),1);
  assert.deepEqual(await readJson(f.target),before);
  const extension=path.join(f.home,'.vscode-server/extensions/kylemicallefbonnici.dts-lsp-0.14.2');
  await fs.mkdir(extension,{recursive:true});
  await fs.writeFile(path.join(extension,'package.json'),JSON.stringify({publisher:'KyleMicallefBonnici',name:'dts-lsp',version:'0.14.2'}));
  await fs.writeFile(path.join(f.home,'.vscode-server/extensions/extensions.json'),JSON.stringify([{identifier:{id:'KyleMicallefBonnici.dts-lsp'},version:'0.14.2',relativeLocation:'kylemicallefbonnici.dts-lsp-0.14.2'}]));
  assert.equal(await run(['configure-devicetree'],f.env),0);
  const configured=await readJson(f.target);
  assert.equal(configured['files.associations']['*.overlay'],'devicetree');
  assert.equal(configured['files.associations']['*.dts'],'devicetree');
  assert.equal(configured['files.associations']['*.txt'],'wat');
  assert.equal(configured['[devicetree]']['editor.defaultFormatter'],'KyleMicallefBonnici.dts-lsp');
  assert.equal(configured['[devicetree]']['editor.formatOnSave'],false);
  assert.equal(configured['devicetree.defaultShowFormattingErrorAsDiagnostics'],false);
  assert.deepEqual(configured['simpleLspClient.servers'],before['simpleLspClient.servers']);
  const root=path.join(f.home,'.local/state/vscode-system-editing/backups');
  const backup=path.join(root,(await fs.readdir(root))[0]);
  assert.equal(await run(['configure-devicetree'],f.env),0);
  assert.equal((await fs.readdir(root)).length,1);
  const after=await readJson(f.target);after['[devicetree]']['editor.rulers']=[80];await fs.writeFile(f.target,JSON.stringify(after));
  assert.equal(await run(['rollback',backup],f.env),0);
  const restored=await readJson(f.target);
  assert.deepEqual(restored,{...before,'[devicetree]':{'editor.rulers':[80]}});
});

test('independent DeviceTree refuses a conflicting generic server before changing settings',async t=>{
  const f=await fixture(t);
  assert.equal(await run(['configure-devicetree'],f.env),1);
  assert.equal(await fs.readFile(f.target,'utf8'),f.original);
});

test('independent DeviceTree accepts missing, empty, comment-only and BOM settings through the shared transaction',async t=>{
  for (const original of [undefined,'','// keep this comment\n','\uFEFF{"files.associations":{"*.txt":"wat"}}\n']) {
    const f=await fixture(t);
    if(original===undefined)await fs.unlink(f.target);else await fs.writeFile(f.target,original);
    const extension=path.join(f.home,'.vscode-server/extensions/kylemicallefbonnici.dts-lsp-0.14.2');
    await fs.mkdir(extension,{recursive:true});
    await fs.writeFile(path.join(extension,'package.json'),JSON.stringify({publisher:'KyleMicallefBonnici',name:'dts-lsp',version:'0.14.2'}));
    await fs.writeFile(path.join(f.home,'.vscode-server/extensions/extensions.json'),JSON.stringify([{identifier:{id:'KyleMicallefBonnici.dts-lsp'},version:'0.14.2',relativeLocation:'kylemicallefbonnici.dts-lsp-0.14.2'}]));
    assert.equal(await run(['configure-devicetree'],f.env),0,`original: ${JSON.stringify(original)}`);
    const after=await fs.readFile(f.target,'utf8');
    if(original?.startsWith('\uFEFF'))assert.ok(after.startsWith('\uFEFF'));
    if(original?.includes('//'))assert.ok(after.includes('// keep this comment'));
    const root=path.join(f.home,'.local/state/vscode-system-editing/backups');const backup=path.join(root,(await fs.readdir(root))[0]);
    assert.equal(await run(['rollback',backup],f.env),0);
    if(original===undefined)await assert.rejects(fs.stat(f.target),{code:'ENOENT'});
    else {
      const restored=await fs.readFile(f.target,'utf8');
      if(original.includes('//'))assert.ok(restored.includes('// keep this comment'));
      else assert.deepEqual(JSON.parse(restored.replace(/^\uFEFF/,'').trim()||'{}'),JSON.parse(original.replace(/^\uFEFF/,'').trim()||'{}'));
    }
  }
});
