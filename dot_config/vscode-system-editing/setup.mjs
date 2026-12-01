import fs from 'node:fs';
import fsp from 'node:fs/promises';
import os from 'node:os';
import path from 'node:path';
import { pathToFileURL } from 'node:url';
import { spawnSync } from 'node:child_process';

const settingKeys = ['cmake.enableLanguageServices','cmake.configureOnOpen','cmake.configureOnEdit','cmake.enableAutomaticKitScan'];
const serverIds = ['neocmakelsp','kconfig'];
// Historical backups remain valid after narrowing the active configuration.
const rollbackSettingKeys = [...settingKeys,'devicetree.diagnostics.enableSyntaxValidation','devicetree.diagnostics.enableWarnings'];
const rollbackServerIds = [...serverIds,'devicetree'];
const deviceTreeAssociations = ['*.dts','*.dtsi','*.dtso','*.overlay','*.keymap','*.dts_compiled','*.dts.pre.tmp'];
const deviceTreeEditorKeys = ['editor.snippetSuggestions','editor.suggest.showSnippets','editor.tabCompletion','editor.defaultFormatter','editor.formatOnSave','editor.tabSize','editor.insertSpaces'];
const types = {neocmakelsp:'cmake',kconfig:'kconfig'};
const help = `vscode-system-editing-setup install\n  Install pinned setup dependencies, CMake and Kconfig servers. DeviceTree uses its separately installed published client. Does not edit settings.\nvscode-system-editing-setup configure\n  Configure CMake/Kconfig and the exact CMakeLists.txt association in this WSL; back up managed keys.\nvscode-system-editing-setup configure-devicetree\n  Configure the published DeviceTree client 0.14.2; back up only its associations and editor settings.\nvscode-system-editing-setup rollback <backup-directory>\n  Restore only this feature's settings. Changed managed keys cause a conflict.\n`;

export function preflight(host) {
  if (host.platform !== 'linux' || !/microsoft|wsl/i.test(host.kernelRelease)) throw new Error('This setup targets WSL only');
  if (host.arch !== 'x64') throw new Error('Only verified linux-x64 releases are supported');
  if (!/^\d+\./.test(host.nodeVersion) || Number(host.nodeVersion.split('.')[0]) < 20) throw new Error('Node.js >=20 is required');
  if (!path.isAbsolute(host.nodePath)) throw new Error('Node runtime must be an absolute executable path');
  fs.accessSync(host.nodePath,fs.constants.X_OK);
  if (!fs.statSync(host.nodePath).isFile()) throw new Error('Node runtime is not a file');
}

export function buildDeviceTreeChanges(defaults) {
  if (Object.keys(defaults).sort().join('|') !== ['editor','formatDiagnostics'].sort().join('|') || Object.keys(defaults.editor ?? {}).sort().join('|') !== [...deviceTreeEditorKeys].sort().join('|') || defaults.formatDiagnostics !== false || defaults.editor['editor.defaultFormatter'] !== 'KyleMicallefBonnici.dts-lsp') throw new Error('Unsupported DeviceTree settings footprint');
  return [
    ...deviceTreeAssociations.map(key=>({path:['files.associations',key],value:'devicetree'})),
    ...deviceTreeEditorKeys.map(key=>({path:['[devicetree]',key],value:defaults.editor[key]})),
    {path:['devicetree.defaultShowFormattingErrorAsDiagnostics'],value:defaults.formatDiagnostics}
  ];
}

export function buildChanges(defaults, installed) {
  if (Object.keys(defaults.settings ?? {}).sort().join('|') !== [...settingKeys].sort().join('|') || Object.keys(defaults.servers ?? {}).sort().join('|') !== [...serverIds].sort().join('|')) throw new Error('Defaults contain an unsupported settings footprint');
  const changes = settingKeys.map(key => {
    if (typeof defaults.settings[key] !== 'boolean') throw new Error('Managed switches must be boolean');
    return {path:[key],value:defaults.settings[key]};
  });
  changes.push({path:['files.associations','CMakeLists.txt'],value:'cmake'});
  for (const id of serverIds) {
    const entry = defaults.servers[id];
    const cmd = installed[id]?.cmd;
    if (!Array.isArray(cmd) || !cmd.length || cmd.some(s=>typeof s !== 'string' || !s) || JSON.stringify(entry.filetypes) !== JSON.stringify([types[id]]) || entry.formatting !== false) throw new Error(`Invalid ${id} command or language selector`);
    changes.push({path:['simpleLspClient.servers',id],value:{...entry,cmd}});
  }
  return changes;
}

function allowedJournal(journal) {
  if (!Array.isArray(journal)) return false;
  return journal.every(entry => {
    const p = entry.path;
    const allowed = Array.isArray(p) && ((p.length === 2 && p[0] === '[devicetree]' && deviceTreeEditorKeys.includes(p[1])) || (p.length === 1 && [...rollbackSettingKeys,'devicetree.defaultShowFormattingErrorAsDiagnostics'].includes(p[0])) || (p.length === 2 && p[0] === 'simpleLspClient.servers' && rollbackServerIds.includes(p[1])) || (p.length === 2 && p[0] === 'files.associations' && ['CMakeLists.txt',...deviceTreeAssociations].includes(p[1])));
    return allowed && (entry.createdParents ?? []).every(parent=>Array.isArray(parent) && parent.length < p.length && parent.every((v,i)=>v === p[i]));
  });
}

export async function run(argv, env = process.env) {
  if (!argv.length || (argv.length === 1 && ['--help','-h'].includes(argv[0]))) { console.log(help); return 0; }
  const [command,...args] = argv;
  if (!['install','configure','configure-devicetree','rollback'].includes(command) || args.length !== (command === 'rollback' ? 1 : 0)) { console.error(help); return 2; }
  try {
    preflight({platform:process.platform,arch:process.arch,kernelRelease:os.release(),nodeVersion:process.versions.node,nodePath:process.execPath});
    const home = env.HOME || os.homedir();
    if (!path.isAbsolute(home)) throw new Error('HOME must identify an absolute user directory');
    const config = path.join(env.XDG_CONFIG_HOME || path.join(home,'.config'),'vscode-system-editing');
    const target = path.join(home,'.vscode-server','data','Machine','settings.json');
    const dataRoot = path.join(home,'.local','share','vscode-language-servers');
    const backups = path.join(home,'.local','state','vscode-system-editing','backups');
    if (command === 'install') {
      const npm = spawnSync('npm',['ci','--ignore-scripts','--omit=dev','--no-audit','--no-fund'],{cwd:config,env,stdio:'inherit'});
      if (npm.error || npm.status !== 0) throw new Error('Setup dependency installation failed; check npm and the lockfile');
      const { installServers } = await import(pathToFileURL(path.join(config,'install.mjs')));
      const manifest = JSON.parse(await fsp.readFile(path.join(config,'servers.json'),'utf8'));
      const installed = await installServers(manifest,dataRoot,process.execPath);
      console.log('Installed verified versions: '+Object.entries(installed).map(([id,v])=>id+' '+v.version).join(', '));
      console.log('Settings were not changed. Run configure explicitly.');
      return 0;
    }
    // Preflight installed dependencies even when this module has already been cached.
    for (const dep of ['jsonc-parser','tar']) await fsp.access(path.join(config,'node_modules',dep,'package.json'));
    const { applySettings,rollbackSettings } = await import(pathToFileURL(path.join(config,'settings.mjs')));
    console.log(`Target: ${target}`);
    if (command === 'rollback') {
      const backup = JSON.parse(await fsp.readFile(path.join(args[0],'journal.json'),'utf8'));
      if (backup.target !== target || !allowedJournal(backup.journal)) throw new Error('Backup target or managed settings footprint does not match');
      const result = await rollbackSettings(target,args[0]);
      console.log(result.changed ? 'Managed settings restored; restart Simple LSP Client.' : 'No changes.');
    } else if (command === 'configure-devicetree') {
      const JSONC = (await import('jsonc-parser')).default;
      const errors = [];
      const text = await fsp.readFile(target,'utf8').catch(error=>{if(error.code === 'ENOENT')return '';throw error;});
      const current = JSONC.parse(text.replace(/^\uFEFF/,''),errors,{allowTrailingComma:true,allowEmptyContent:true});
      if (errors.length || current?.['simpleLspClient.servers']?.devicetree) throw new Error('Remove the conflicting Simple LSP DeviceTree entry first; settings were not changed');
      const extensionRoot = path.join(home,'.vscode-server','extensions');
      const extensions = JSON.parse(await fsp.readFile(path.join(extensionRoot,'extensions.json'),'utf8'));
      const entry = extensions.find(e=>e.identifier?.id?.toLowerCase() === 'kylemicallefbonnici.dts-lsp' && e.version === '0.14.2');
      if (!entry || typeof entry.relativeLocation !== 'string' || entry.relativeLocation !== path.basename(entry.relativeLocation)) throw new Error('Install KyleMicallefBonnici.dts-lsp 0.14.2 in WSL Default first');
      const pkg = JSON.parse(await fsp.readFile(path.join(extensionRoot,entry.relativeLocation,'package.json'),'utf8'));
      if (pkg.version !== '0.14.2' || pkg.publisher !== 'KyleMicallefBonnici' || pkg.name !== 'dts-lsp') throw new Error('Unexpected DeviceTree client package');
      const defaults = JSON.parse(await fsp.readFile(path.join(config,'devicetree.json'),'utf8'));
      const result = await applySettings(target,buildDeviceTreeChanges(defaults),backups);
      console.log(result.changed ? `Backup: ${result.backupDir}\nDeviceTree configured; reload the window. Personal dts snippets also need the devicetree scope (see README).` : 'No changes.');
    } else {
      const cmake = spawnSync('cmake',['--version'],{env,encoding:'utf8',timeout:5000});
      if (cmake.error || cmake.status !== 0) throw new Error('CMake runtime is missing or unusable; settings were not changed');
      const { resolveInstalled } = await import(pathToFileURL(path.join(config,'install.mjs')));
      const manifest = JSON.parse(await fsp.readFile(path.join(config,'servers.json'),'utf8'));
      if (manifest.servers?.some(server=>server.id === 'devicetree')) throw new Error('DeviceTree integration is deferred; use the current CMake/Kconfig manifest. Settings were not changed');
      const installed = await resolveInstalled(manifest,dataRoot,process.execPath);
      const defaults = JSON.parse(await fsp.readFile(path.join(config,'defaults.json'),'utf8'));
      const result = await applySettings(target,buildChanges(defaults,installed),backups);
      console.log(result.changed ? `Backup: ${result.backupDir}\nManaged settings configured; restart Simple LSP Client.` : 'No changes.');
    }
    return 0;
  } catch (error) {
    console.error(`${command} failed: ${error.message}\nUse --help; run install first if dependencies or servers are missing.`);
    return 1;
  }
}

if (process.argv[1] && import.meta.url === pathToFileURL(path.resolve(process.argv[1])).href) process.exitCode = await run(process.argv.slice(2));
