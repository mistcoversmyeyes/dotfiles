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
  items = [];
  constructor() {
    const proxy = new Proxy(this, { get: (target, key) => key in target ? target[key] : () => proxy });
    return proxy;
  }
  when(condition, fn) { return condition ? fn(this) : this; }
  on_key_down(fn) { this.keyHandler = fn; return this; }
  on_scroll_wheel(fn) { this.wheel = fn; return this; }
  font_semibold() { this.semibold = true; return this; }
  hover(style) {
    this.hoverStyle = style(new Element());
    return this;
  }
  on_item_click(fn) { this.itemClick = fn; return this; }
  on_click(fn) { this.click = fn; return this; }
  id(id) { this.elementId = id; return this; }
  bg(color) { this.background = color; return this; }
  border_l(width) { this.leftBorder = width; return this; }
  tooltip(text) { this.tooltipText = text; return this; }
  child(child) { this.items.push(child); return this; }
  children(children) { this.items.push(...children); return this; }
  find(predicate) {
    if (predicate(this)) return this;
    for (const child of this.items) {
      if (!(child instanceof Element)) continue;
      const found = child.find(predicate);
      if (found) return found;
    }
  }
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
const virtualList = (id, count, sizes, _key, render) => {
  const list = element().id(id);
  list.itemCount = count;
  list.itemSizes = sizes;
  list.renderRange = (start, end) => list.children(render({ start, end }));
  return list;
};
globalThis.__gitGraphUI = { element, scroll, virtualList };
globalThis.window = { paint_path: () => { const path = element(); path.graphStroke = true; return path; } };
const modules = {
  herdr: Object.keys(host).filter((k) => typeof host[k] === "function").map((k) => `export const ${k} = globalThis.__gitGraphHost.${k};`).join("\n"),
  "gpui-kit": 'export const div = globalThis.__gitGraphUI.element, svg = div, image = div, PathBuilder = { stroke: div }, View = class {};',
  "gpui-base": 'export const v_flex = globalThis.__gitGraphUI.element, h_flex = v_flex, v_virtual_list = globalThis.__gitGraphUI.virtualList, Scrollbar = { vertical: v_flex }, TextView = { markdown: v_flex }, ScrollHandle = globalThis.__gitGraphUI.scroll, VirtualListScrollHandle = ScrollHandle, InputState = { new: v_flex }, Input = InputState;',
};
registerHooks({ resolve(specifier, context, next) {
  return specifier in modules ? { url: `data:text/javascript,${encodeURIComponent(modules[specifier])}`, shortCircuit: true } : next(specifier, context);
} });
const { parseRefs } = await import("../dot_config/herdr-app/mods/git-graph/git.js");
const { Browser } = await import("../dot_config/herdr-app/mods/git-graph/browser.js");
const { palette } = await import("../dot_config/herdr-app/mods/git-graph/browser-palette.js");
const { Graph } = await import("../dot_config/herdr-app/mods/git-graph/graph.js");
const until = async (predicate) => {
  for (let i = 0; i < 100; i++) { if (predicate()) return; await new Promise((resolve) => setImmediate(resolve)); }
  assert.fail("Graph did not settle");
};
async function openGraph() {
  host.calls = []; host.errors = [];
  const handle = { focus() {}, is_focused: () => true };
  const cx = { focus_handle: () => handle, new(Class) { return new Class(); }, notify() {}, timer: { after() {}, every() {} },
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

test("long history builds only visible rows with a shared highlight for the graph and text", async () => {
  const { cx } = await openGraph();
  const browser = new Browser();
  browser.init(cx);
  const commits = Array.from({length: 1000}, (_, i) => ({
    hash: String(i), subject: "Revision " + i, refs: [], parents: i < 999 ? [String(i + 1)] : [],
  }));
  browser.setHistory({ ...browser.history, commits });
  browser.active = "505";
  browser.detailHeight = 191;

  const root = browser.render(cx);
  const history = root.find(item => item.elementId === "history");
  assert.equal(history.itemCount, 1000);
  assert.equal(history.itemSizes[505], 223);
  assert.equal(history.items.length, 0, "the initial render must not build off-screen rows");
  history.renderRange(500, 512);
  assert.equal(history.items.length, 12);

  const { hover, selected, panel } = palette();
  for (const [hash, expected] of [["504", panel], ["505", selected], ["506", panel]]) {
    const row = history.find(item => item.elementId === "commit-" + hash);
    assert.equal(row.background, expected);
    assert.equal(row.hoverStyle.background, hover);
    assert.ok(row.find(item => item.graphStroke === true),
      "the graph ink must paint over the same row background as the commit text");
  }
  assert.equal(history.find(item => item.elementId === "commit-499"), undefined);
});

test("a file in retained inline details opens its diff in the history view", async () => {
  const { cx } = await openGraph();
  const browser = new Browser();
  let displayedRows;
  // A nested task started by the details-view click can only invalidate
  // that child. Track what a notification to the history view would paint.
  const detailsCx = { ...cx, notify() {} };
  const historyCx = {
    ...cx,
    notify(view) { if (!view) displayedRows = browser.diff?.rows; },
    spawn(fn) { Promise.resolve(fn(detailsCx)).catch(error => host.errors.push(error)); },
  };
  browser.init({ ...cx, spawn(fn) { Promise.resolve(fn(historyCx)).catch(error => host.errors.push(error)); } });
  const [hash, parent] = git("rev-list", "--first-parent", "-n2", "HEAD").trim().split("\n");
  browser.context = { cwd: repo };
  browser.setHistory({ ...browser.history, commits: [{ hash, subject: "Revision 2", refs: [], parents: [parent] }] });
  browser.active = hash;
  browser.detailsData = { files: [{ path: "a.txt", status: "M" }] };

  const details = browser.detailsView.render();
  details.find(item => item.elementId === "file-a.txt").click();
  await until(() => browser.diff?.rows);
  assert.equal(displayedRows, browser.diff.rows, "the completed patch must redraw the history view");
  assert.equal(browser.active, hash);
  assert.equal(browser.lastFile, "a.txt");
  assert.ok(browser.diff.rows.some(row => row.next?.text === "2: line 0"));
  browser.closeDiff(cx);
  assert.equal(browser.file, null);
  assert.equal(browser.lastFile, "a.txt");
  assert.deepEqual(host.errors, []);
});

test("the details toolbar switches file views and closes only the details", async () => {
  const { cx } = await openGraph();
  const browser = new Browser();
  browser.init(cx);
  browser.setHistory({ ...browser.history, commits: [{ hash: "test", subject: "Test", refs: [], parents: [] }] });
  browser.active = "test";
  browser.detailsData = { files: [{ path: "src/main.js", status: "M" }] };

  const render = () => browser.detailsView.render();
  const find = (element, id) => element.find(item => item.elementId === id);
  const details = render();
  const actions = find(details, "detail-actions");
  const { selected, surface } = palette();
  assert.ok(actions);
  assert.ok(find(details, "folder-src"));
  assert.equal(find(actions, "file-tree").background, selected);
  assert.equal(find(actions, "file-list").background, surface);

  find(actions, "file-list").click({}, cx);
  const flat = render();
  assert.equal(find(flat, "folder-src"), undefined);
  assert.ok(find(flat, "file-src/main.js"));
  assert.equal(find(flat, "file-list").background, selected);

  find(flat, "file-tree").click({}, cx);
  const tree = render();
  assert.ok(find(tree, "folder-src"));
  assert.equal(find(tree, "file-tree").background, selected);
  find(tree, "close-detail").click({}, cx);
  await until(() => browser.active === null);
  assert.equal(browser.file, null);
  assert.equal(browser.rows().length, 1);
});

test("code review highlights unread files and clears them only when their diff loads", async () => {
  const { cx } = await openGraph();
  const browser = new Browser();
  browser.init(cx);
  browser.context = { cwd: repo };
  const [hash, parent] = git("rev-list", "--first-parent", "-n2", "HEAD").trim().split("\n");
  const commits = [
    { hash, subject: "Revision 2", refs: [], parents: [parent] },
    { hash: parent, subject: "Revision 1", refs: [], parents: [] },
  ];
  const files = [{ path: "a.txt", status: "M" }, { path: "中文 file.txt", status: "M" }];
  browser.setHistory({ ...browser.history, commits });
  browser.active = hash;
  browser.detailsData = { files };

  const detail = id => browser.detailsView.render().find(item => item.elementId === id);
  const click = id => detail(id).click({}, cx);
  const emphasized = path => detail("file-" + path).find(item => item.semibold === true);
  assert.equal(emphasized("a.txt"), undefined);
  assert.deepEqual(detail("detail-actions").items.map(item => item.elementId),
    ["close-detail", "code-review", "file-tree", "file-list"]);
  click("code-review");
  assert.ok(emphasized("a.txt"));
  assert.ok(emphasized("中文 file.txt"));

  click("file-a.txt");
  await until(() => browser.diff?.rows);
  browser.closeDiff(cx);
  assert.equal(emphasized("a.txt"), undefined);
  assert.ok(emphasized("中文 file.txt"));
  click("file-list");
  assert.ok(emphasized("中文 file.txt"));

  const readGit = browser.git.bind(browser);
  browser.git = async () => { throw new Error("Unable to load fixture diff"); };
  click("file-中文 file.txt");
  await until(() => browser.diff?.error);
  browser.closeDiff(cx);
  browser.git = readGit;
  assert.ok(emphasized("中文 file.txt"));

  browser.active = parent;
  assert.equal(emphasized("中文 file.txt"), undefined);
  browser.active = hash;
  assert.ok(emphasized("中文 file.txt"));
  click("code-review");
  assert.equal(emphasized("中文 file.txt"), undefined);
});

test("review highlights folders until every descendant file has been viewed", async () => {
  const { cx } = await openGraph();
  const browser = new Browser();
  browser.init(cx);
  const hash = "1".repeat(40);
  browser.setHistory({ ...browser.history, commits: [{ hash, subject: "Test", refs: [], parents: [] }] });
  browser.active = hash;
  browser.detailsData = { files: ["src/one.txt", "src/nested/two.txt", "extra/three.txt"]
    .map(path => ({ path, status: "M" })) };
  browser.git = async () => ({ code: 0, stdout: "@@ -1 +1 @@\n-before\n+after\n" });

  const element = id => browser.detailsView.render().find(item => item.elementId === id);
  const click = id => element(id).click({}, cx);
  const bold = folder => Boolean(element("folder-" + folder).find(item => item.semibold === true));
  const reviewFile = async path => {
    click("file-" + path);
    await until(() => browser.diff);
    assert.equal(browser.diff.error, undefined);
    assert.ok(browser.diff.rows.length);
    browser.closeDiff(cx);
  };

  assert.equal(bold("src"), false);
  click("code-review");
  assert.equal(bold("src"), true);
  assert.equal(bold("src/nested"), true);
  click("folder-src/nested");
  assert.equal(element("file-src/nested/two.txt"), undefined);
  await reviewFile("src/one.txt");
  assert.equal(bold("src"), true);
  assert.equal(bold("src/nested"), true);
  click("folder-src/nested");
  await reviewFile("src/nested/two.txt");
  assert.equal(bold("src"), false);
  assert.equal(bold("src/nested"), false);
  assert.equal(bold("extra"), true);
  click("code-review");
  assert.equal(bold("extra"), false);
});

test("only the changed-files panel stops the history wheel event", async () => {
  const { cx } = await openGraph();
  const browser = new Browser();
  browser.init(cx);
  browser.setHistory({ ...browser.history, commits: [{ hash: "test", subject: "Test", refs: [], parents: [] }] });
  browser.active = "test";
  const details = browser.detailsView.render();
  const find = id => details.find(item => item.elementId === id);
  assert.equal(Object.hasOwn(find("detail-test"), "wheel"), false);
  assert.equal(Object.hasOwn(find("detail-actions"), "wheel"), false);
  let stopped = false;
  find("detail-files").wheel({}, { stop_propagation() { stopped = true; } });
  assert.equal(stopped, true);
});

test("commit rows group same-name remote refs with their local branch", async () => {
  const { cx } = await openGraph();
  const browser = new Browser();
  browser.init(cx);
  const branch = "feat/long-branch-name-shared-by-two-remotes";
  const commits = [
    { hash: "same-tip", subject: "Shared commit", parents: ["old-tip"],
      refs: parseRefs(`refs/remotes/origin/${branch}, refs/remotes/cnb-mirror/${branch}, refs/heads/${branch}, refs/remotes/origin/other`) },
    { hash: "old-tip", subject: "Diverged remote", parents: [], refs: parseRefs(`refs/remotes/backup/${branch}`) },
  ];
  browser.setHistory({ ...browser.history, commits });
  const renderedRows = () => browser.render(cx).find(item => item.elementId === "history").renderRange(0, commits.length);
  const text = item => typeof item === "string" ? [item] : item instanceof Element ? item.items.flatMap(text) : [];

  let rows = renderedRows();
  let shared = rows.find(item => item.elementId === "commit-same-tip");
  const badge = shared.find(item => text(item).join("|") === branch + "|origin|cnb-mirror");
  assert.ok(badge, "one badge contains the full local name and both remote names");
  assert.deepEqual(badge.items.filter(item => item.leftBorder === 1).map(text), [["origin"], ["cnb-mirror"]]);
  assert.ok(text(shared).includes("origin/other"));
  assert.ok(!text(shared).includes("origin/" + branch));
  assert.ok(shared.tooltipText.includes("origin/" + branch));
  assert.ok(shared.tooltipText.includes("cnb-mirror/" + branch));
  assert.ok(text(rows.find(item => item.elementId === "commit-old-tip")).includes("backup/" + branch));

  browser.refs = false;
  rows = renderedRows();
  shared = rows.find(item => item.elementId === "commit-same-tip");
  assert.ok(text(shared).includes(branch));
  assert.ok(!text(shared).includes("origin"));
  assert.ok(!text(shared).includes("cnb-mirror"));
  assert.ok(!shared.tooltipText.includes("origin/" + branch));
});
