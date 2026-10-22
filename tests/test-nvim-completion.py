#!/usr/bin/env python3
"""Exercise real completion menus and keys without downloading/updating plugins.

Requires the configured Neovim/LazyVim runtime, clangd, and completion plugins.
Use --extra-plugins DIR to test freshly downloaded dependencies before deployment.
--live reads actual HOME configuration; state, fixtures, and cache stay temporary.
"""
import argparse
import json
import os
from pathlib import Path
import shutil
import subprocess
import tempfile
import time
import traceback

REPO = Path(__file__).resolve().parents[1]
parser = argparse.ArgumentParser(description=__doc__)
parser.add_argument("--extra-plugins", type=Path)
parser.add_argument("--live", action="store_true")
parser.add_argument("--keep", action="store_true", help="keep logs and results")
args = parser.parse_args()
T = Path(tempfile.mkdtemp(prefix="nvim-completion-"))
runtime = Path.home() / ".local/share/nvim"
config = Path.home() / ".config/nvim"
if not args.live:
    config = T / "config/nvim"
    shutil.copytree(REPO / "dot_config/nvim", config)
    data = T / "data/nvim"
    (data / "lazy").mkdir(parents=True)
    for source in runtime.iterdir():
        if source.name != "lazy":
            (data / source.name).symlink_to(source, target_is_directory=source.is_dir())
    plugin_dirs = [runtime / "lazy"]
    if args.extra_plugins:
        plugin_dirs.insert(0, args.extra_plugins.resolve())
    for directory in plugin_dirs:
        for source in directory.iterdir():
            target = data / "lazy" / source.name
            if not target.exists():
                target.symlink_to(source, target_is_directory=True)
    runtime = data

env = dict(os.environ, APPIMAGE_EXTRACT_AND_RUN="1", PREFIX_TEST_TMP=str(T),
           NVIM_LOG_FILE=str(T / "nvim.log"))
for name, path in {"config": config.parent, "data": runtime.parent,
                   "state": T / "state", "cache": T / "cache"}.items():
    env[f"XDG_{name.upper()}_HOME"] = str(path)
# Test project selection rather than inheriting this shell's toolchain override.
for name in ("RUSTUP_TOOLCHAIN", "RUSTUP_AUTO_INSTALL"):
    env.pop(name, None)
bootstrap = T / "bootstrap.lua"
bootstrap.write_text("""package.preload['config.ime']=function()return {setup=function()end}end
vim.opt.rtp:prepend(vim.fn.stdpath('data')..'/lazy/lazy.nvim')
local lazy=require('lazy');local setup=lazy.setup
lazy.setup=function(opts)
 if vim.env.PREFIX_TEST_LIVE ~= '1' then
  opts.dev={patterns={'.'},fallback=true,path=function(p)
   local path=vim.fn.stdpath('data')..'/lazy/'..p.name
   return vim.uv.fs_realpath(path) or path
  end}
 end
 opts.install={missing=false};opts.checker={enabled=false}
 opts.change_detection={enabled=false};opts.readme={enabled=false};opts.pkg={enabled=false}
 return setup(opts)
end
""")
env["PREFIX_TEST_LIVE"] = "1" if args.live else "0"
sock = T / "server.sock"
log = (T / "server.log").open("w")
nvim = os.environ.get("NVIM_BIN", "nvim")
server = subprocess.Popen(
    [nvim, "--headless", "-n", "-i", "NONE", "--listen", str(sock), "--cmd",
     "lua dofile(" + json.dumps(str(bootstrap)) + ")", "-u", str(config / "init.lua")],
    cwd=T, env=env, stdout=log, stderr=log,
)


def lua(code):
    expr = "json_encode(luaeval('(function() " + code.replace("'", "''") + " end)()'))"
    result = subprocess.run([nvim, "--server", str(sock), "--remote-expr", expr],
                            env=env, text=True, capture_output=True, timeout=30)
    assert result.returncode == 0, result.stderr
    return json.loads(result.stdout)


def wait(code, seconds=10):
    deadline = time.monotonic() + seconds
    while True:
        value = lua(code)
        if value:
            return value
        if time.monotonic() > deadline:
            raise AssertionError("Timed out: " + code)
        time.sleep(0.07)


def keys(text):
    # nvim-cmp intentionally ignores multi-character paste events. Simulate typing.
    for key in ([text] if "<" in text else list(text)):
        lua("return vim.api.nvim_input(" + json.dumps(key) + ")")
        time.sleep(0.045)


def entries():
    return lua('return vim.tbl_map(function(e)return {label=e.completion_item.label,'
               'filter=e.completion_item.filterText,source=e.source.name}end,'
               'require("cmp").get_entries())')


def reset(ft="rust"):
    keys("<Esc>")
    wait('return vim.fn.mode()=="n"')
    lua('if package.loaded.cmp then require("cmp").abort() end;vim.snippet.stop();'
        'vim.cmd("enew!");vim.bo.filetype=' + json.dumps(ft) + ';return true')
    keys("i")
    wait('return vim.fn.mode()=="i"')


results = []


def record(name, value=True):
    results.append({"name": name, "value": value})
    print("PASS", name, str(value)[:350], flush=True)


status = 0
try:
    deadline = time.monotonic() + 15
    while not sock.exists():
        assert server.poll() is None, "Server exited"
        assert time.monotonic() < deadline, "No socket"
        time.sleep(0.05)
    lua('vim.api.nvim_exec_autocmds("User",{pattern="VeryLazy"});return true')
    record("engine_not_eagerly_loaded", lua('return {cmp=package.loaded.cmp~=nil,'
                                          'blink=package.loaded["blink.cmp"]~=nil}'))
    exec(compile((REPO / "tests/nvim/completion-cases.py").read_text(),
                 str(REPO / "tests/nvim/completion-cases.py"), "exec"), globals())
except Exception:
    status = 1
    traceback.print_exc()
    try:
        print("STATE", lua('return {mode=vim.fn.mode(),line=vim.api.nvim_get_current_line(),'
                           'error=vim.v.errmsg,messages=vim.api.nvim_exec2("messages",{output=true}).output}'))
    except Exception:
        pass
finally:
    (T / "results.json").write_text(json.dumps(results, ensure_ascii=False, indent=2))
    server.terminate()
    try:
        server.wait(timeout=5)
    except subprocess.TimeoutExpired:
        server.kill()
        server.wait()
    log.close()
    if args.keep or status:
        print("Test artifacts:", T)
    else:
        shutil.rmtree(T)
raise SystemExit(status)
