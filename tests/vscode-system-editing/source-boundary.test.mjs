import test from 'node:test';
import assert from 'node:assert/strict';
import fs from 'node:fs/promises';
import os from 'node:os';
import path from 'node:path';
import {spawnSync} from 'node:child_process';

test('chezmoi excludes setup runtime dependencies while keeping declarations and unrelated directories',async t=>{
  const temp=await fs.mkdtemp(path.join(os.tmpdir(),'vscode source boundary '));
  t.after(()=>fs.rm(temp,{recursive:true,force:true}));
  const source=path.join(temp,'source'),destination=path.join(temp,'destination');
  await fs.mkdir(source,{recursive:true});await fs.mkdir(destination,{recursive:true});
  await fs.copyFile(new URL('../../.chezmoiignore',import.meta.url),path.join(source,'.chezmoiignore'));
  await fs.writeFile(path.join(source,'.gitignore'),'node_modules/\n');
  for(const name of ['dot_config/vscode-system-editing/defaults.json','dot_config/vscode-system-editing/node_modules/jsonc-parser/runtime.js','dot_config/unrelated/node_modules/keep']) {
    const file=path.join(source,name);await fs.mkdir(path.dirname(file),{recursive:true});await fs.writeFile(file,'fixture\n');
  }
  const config=path.join(temp,'config.json');await fs.writeFile(config,'{"data":{"probe":true}}');
  const base=['-S',source,'-D',destination,'-c',config,'--config-format','json','--cache',path.join(temp,'cache'),'--persistent-state',path.join(temp,'state')];
  const command=(system,...args)=>{
    const p=spawnSync('chezmoi',[...base,'--override-data',JSON.stringify({chezmoi:{os:system}}),...args],{encoding:'utf8',timeout:10000});
    assert.equal(p.error,undefined);assert.equal(p.status,0,p.stderr);return p.stdout;
  };
  const managed=command('linux','managed');
  assert.ok(managed.includes('.config/vscode-system-editing/defaults.json'));
  assert.ok(!managed.includes('.config/vscode-system-editing/node_modules'),managed);
  assert.ok(managed.includes('.config/unrelated/node_modules/keep'));
  command('linux','apply');
  assert.equal(await fs.readFile(path.join(destination,'.config/vscode-system-editing/defaults.json'),'utf8'),'fixture\n');
  await assert.rejects(fs.stat(path.join(destination,'.config/vscode-system-editing/node_modules')),{code:'ENOENT'});
  assert.equal(command('windows','managed').trim(),''); // Never apply a Windows target.
});
