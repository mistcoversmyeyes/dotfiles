// Exercise the real graph and Git reads; replace only Herdr/GPUI host APIs.
import { test, after } from "node:test";
import assert from "node:assert/strict";
import { registerHooks } from "node:module";
import { execFileSync } from "node:child_process";
import { mkdtempSync, writeFileSync, readFileSync, rmSync } from "node:fs";
import { tmpdir } from "node:os";
import { join } from "node:path";

const repo = mkdtempSync(join(tmpdir(), "herdr-keyboard-"));
const env = { ...process.env, GIT_CONFIG_GLOBAL: "/dev/null", GIT_CONFIG_NOSYSTEM: "1",
  GIT_AUTHOR_NAME: "Fixture", GIT_COMMITTER_NAME: "Fixture",
  GIT_AUTHOR_EMAIL: "fixture@example.invalid", GIT_COMMITTER_EMAIL: "fixture@example.invalid" };
const git = (...args) => execFileSync("git", args, { cwd: repo, env, encoding: "utf8" });
git("init", "-q", "-b", "main");
for (let revision = 0; revision < 3; revision++) {
  for (const name of ["a.txt", "中文 file.txt"]) writeFileSync(join(repo, name), Array.from({ length: 50 }, (_, i) => `${revision}: line ${i}\n`).join(""));
  git("add", "."); git("commit", "-qm", `Revision ${revision}`);
}
after(() => rmSync(repo, { recursive: true, force: true }));

class Element {
  constructor() {
    const proxy = new Proxy(this, { get: (target, key) => key in target ? target[key] : () => proxy });
    return proxy;
  }
  when(condition, fn) { return condition ? fn(this) : this; }
  on_key_down(fn) { this.keyHandler = fn; return this; }
}
const element = () => new Element();
const scroll = { new: () => ({ last: null, scroll_to_item(i) { this.last = i; } }) };
const host = {
  folder: repo, calls: [], errors: [],
  props: () => ({ folder: host.folder }),
  spaces: () => [], panes: () => [], focused: () => null,
  exec: async (program, args, options) => {
    assert.equal(program, "git"); host.calls.push(args);
    try { return { code: 0, stdout: execFileSync(program, args, { cwd: options.cwd, env, encoding: "utf8", stdio: ["ignore", "pipe", "pipe"] }), stderr: "" }; }
    catch (e) { return { code: e.status, stdout: e.stdout, stderr: e.stderr }; }
  },
  watchFolder: () => new Promise(() => {}),
  readTextFile: async (path) => readFileSync(path, "utf8"),
  theme: () => ({}), themes: () => [], settings: () => ({ zoom: 1 }),
  shared: (key) => key === "git-graph.update" ? { off: true } : null,
  setShared: () => {}, openOverlay: () => {}, closeOverlay: () => {}, notify: () => {}, run: () => {},
  home: () => "/fixture-home", knownAgents: async () => [], updates: () => ({ app: { version: "0.1.14" } }),
};
globalThis.__gitGraphHost = host;
globalThis.__gitGraphUI = { element, scroll };
const modules = {
  herdr: Object.keys(host).filter((k) => typeof host[k] === "function").map((k) => `export const ${k} = globalThis.__gitGraphHost.${k};`).join("\n"),
  "gpui-kit": 'export const div = globalThis.__gitGraphUI.element, svg = div, image = div, PathBuilder = { stroke: div };',
  "gpui-base": 'export const v_flex = globalThis.__gitGraphUI.element, h_flex = v_flex, v_virtual_list = v_flex, Scrollbar = { vertical: v_flex }, TextView = { markdown: v_flex }, ScrollHandle = globalThis.__gitGraphUI.scroll, VirtualListScrollHandle = ScrollHandle;',
};
registerHooks({ resolve(specifier, context, next) {
  return specifier in modules ? { url: `data:text/javascript,${encodeURIComponent(modules[specifier])}`, shortCircuit: true } : next(specifier, context);
} });
const { Graph } = await import("../dot_config/herdr-app/mods/git-graph/graph.js");
const until = async (predicate) => {
  for (let i = 0; i < 100; i++) { if (predicate()) return; await new Promise((resolve) => setImmediate(resolve)); }
  assert.fail("Graph did not settle");
};
async function openGraph() {
  host.calls = []; host.errors = [];
  const handle = { focus() {}, is_focused: () => true };
  const cx = { focus_handle: () => handle, notify() {}, timer: { after() {}, every() {} },
    spawn(fn) { Promise.resolve(fn(cx)).catch((e) => host.errors.push(e)); } };
  const graph = new Graph(); graph.init(cx);
  await until(() => graph.state === "ready");
  const key = (chord) => {
    let stopped = false;
    const root = graph.render(cx);
    root.keyHandler({ key: chord.split("-").at(-1), keystroke: chord }, { ...cx, stop_propagation() { stopped = true; } });
    return stopped;
  };
  return { graph, key, cx };
}

test("arrows choose commits without opening details; Enter reads files and diff; Escape returns in order", async () => {
  const { graph, key } = await openGraph();
  assert.equal(key("down"), true);
  assert.equal(graph.cursor, graph.commits[1].hash);
  assert.equal(graph.commitScroll.last, 1);
  assert.equal(graph.selected, null);
  assert.equal(key("enter"), true);
  await until(() => graph.details?.files);
  assert.equal(graph.selected, graph.commits[1].hash);
  key("down"); assert.equal(graph.fileScroll.last, 2); key("enter");
  await until(() => graph.diff?.rows);
  assert.equal(graph.diff.path, "中文 file.txt");
  assert.ok(graph.diff.rows.some((r) => r.kind === "+" && r.text === "1: line 0"));
  key("escape"); assert.equal(graph.diff, null); assert.ok(graph.details);
  key("enter"); await until(() => graph.diff?.rows);
  assert.equal(graph.diff.path, "中文 file.txt");
  key("escape"); key("escape");
  assert.equal(graph.selected, null); assert.equal(graph.cursor, graph.commits[1].hash);
  assert.deepEqual(host.errors, []);
  assert.ok(host.calls.every((args) => !args.some((a) => ["checkout", "switch", "reset", "commit", "add"].includes(a))));
});

test("navigation clamps at list ends, scrolls the diff, and leaves modified shortcuts to Herdr", async () => {
  const { graph, key } = await openGraph();
  key("up"); assert.equal(graph.cursor, graph.commits[0].hash);
  key("end"); assert.equal(graph.cursor, graph.commits[2].hash);
  key("down"); assert.equal(graph.cursor, graph.commits[2].hash);
  const before = graph.cursor;
  for (const chord of ["alt-up", "alt-down", "alt-left", "alt-right", "ctrl-shift-t", "shift-up"]) assert.equal(key(chord), false, chord);
  assert.equal(graph.cursor, before);
  key("home"); key("enter"); await until(() => graph.details?.files);
  key("enter"); await until(() => graph.diff?.rows);
  key("pagedown"); assert.equal(graph.diffLine, 12); assert.equal(graph.diffScroll.last, 12);
  key("end"); assert.equal(graph.diffLine, graph.diff.rows.length - 1);
  key("down"); assert.equal(graph.diffLine, graph.diff.rows.length - 1);
  key("home"); assert.equal(graph.diffLine, 0);
});

test("refresh reconciles a removed commit; empty and pending file lists cannot open an invalid diff", async () => {
  const { graph, key } = await openGraph();
  key("end"); const removed = graph.cursor;
  graph.base = graph.base.filter((c) => c.hash !== removed); graph.build();
  assert.equal(graph.cursor, graph.commits[0].hash);
  key("enter");
  assert.doesNotThrow(() => key("enter"));
  await until(() => graph.details?.files);
  graph.details = { ...graph.details, files: [], more: 0 };
  key("down"); key("enter"); assert.equal(graph.diff, null);
  key("escape"); graph.base = []; graph.files = []; graph.build();
  for (const chord of ["up", "down", "enter", "home", "end", "escape"]) assert.doesNotThrow(() => key(chord));
  assert.equal(graph.selected, null); assert.equal(graph.cursor, null);
  assert.deepEqual(host.errors, []);
});
