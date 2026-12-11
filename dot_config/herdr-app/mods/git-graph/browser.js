import { div, PathBuilder, View } from "gpui-kit";
import { h_flex, v_flex, v_virtual_list, Scrollbar, ScrollHandle, VirtualListScrollHandle, InputState, Input } from "gpui-base";
import { closeOverlay, exec, props, settings } from "herdr";
import { READ, labelsOf } from "./git.js";
import { readHistory, readDetails, readPatch, PAGE_SIZE } from "./browser-data.js";
import { graphLayout, rowHeight } from "./browser-layout.js";
import { icon } from "./browser-icons.js";
import { palette } from "./browser-palette.js";

const historyScrollbarWidth = 12;
const detailActionSize = 22;

function label(t, text, width) {
  return div().w(width).flex_none().truncate().text_color(t.muted).child(text);
}
function button(t, id, text, action, active = false) {
  return div().id(id).px(9).py(4).rounded(4).cursor_pointer()
    .bg(active ? t.selected : t.surface).hover(s => s.bg(t.hover))
    .on_click(action).child(text);
}

function iconButton(t, id, glyph, title, action, active = false) {
  return h_flex().id(id).size(27).flex_none().items_center().justify_center().rounded(5)
    .cursor_pointer().bg(active ? t.selected : t.surface).hover(s => s.bg(t.selected))
    .accessibility_label(title).tooltip(title).on_click(action).child(icon(glyph, active ? t.accent : t.foreground));
}

function refBadge(t, label, color) {
  const [ref, ...remotes] = label.parts;
  const branchSuffix = "/" + ref.name;
  return h_flex().gap(0).h(20).max_w_full().flex_none().items_center().overflow_hidden().rounded(4)
    .bg(t.badge).border_1().border_color(label.head ? color : t.badgeBorder)
    .child(h_flex().w(20).h_full().flex_none().items_center().justify_center()
      .bg(color).child(icon(ref.kind === "remote" ? "remote" : "branch", t.badgeIcon, 13)))
    .child(div().min_w(0).truncate().px(5).text_size(11.5).text_color(t.foreground)
      .when(label.head, el => el.font_semibold()).child(ref.name))
    .children(remotes.map(part => h_flex().h_full().flex_none().items_center().px(5)
      .border_l(1).border_color(t.badgeBorder).text_size(11).text_color(t.muted)
      .child(part.name.slice(0, -branchSuffix.length))));
}

function stamp(seconds) {
  if (seconds == null) return "";
  const date = new Date(seconds * 1000);
  const p = number => String(number).padStart(2, "0");
  return `${date.getFullYear()}-${p(date.getMonth() + 1)}-${p(date.getDate())}`;
}

function checked(t, active) {
  const mark = div().size(14).flex_none().rounded(3).border_1().border_color(active ? t.accent : t.controlBorder);
  return active ? mark.bg(t.checked).child(icon("check", t.accent, 12)) : mark;
}

function diffRows(patch) {
  const rows = [];
  let oldLine = 0, newLine = 0, added = [], removed = [];
  let lastLine = [];
  const flush = () => {
    for (let i = 0; i < Math.max(removed.length, added.length); i++)
      rows.push({old: removed[i], next: added[i]});
    added = [];
    removed = [];
  };
  for (const text of patch.split("\n")) {
    const header = /^@@ -(\d+)(?:,\d+)? \+(\d+)(?:,\d+)? @@/.exec(text);
    if (header) {
      flush();
      oldLine = Number(header[1]);
      newLine = Number(header[2]);
      rows.push({hunk: text});
    } else if (oldLine || newLine) {
      if (text[0] === "-") {
        const line = { number: oldLine++, text: text.slice(1), sign: "−" };
        removed.push(line);
        lastLine = [line];
      } else if (text[0] === "+") {
        const line = { number: newLine++, text: text.slice(1), sign: "+" };
        added.push(line);
        lastLine = [line];
      } else if (text[0] === " ") {
        flush();
        const old = { number: oldLine++, text: text.slice(1) };
        const next = { number: newLine++, text: text.slice(1) };
        rows.push({ old, next });
        lastLine = [old, next];
      } else if (text === "\\ No newline at end of file") {
        for (const line of lastLine) line.noNewline = true;
      }
    }
  }
  flush();
  return rows;
}

function diffCell(line, t, gutter) {
  const color = line?.sign === "+" ? t.added : line?.sign === "−" ? t.removed : t.muted;
  const background = line?.sign === "+" ? t.diffAdded : line?.sign === "−" ? t.diffRemoved :
    line ? t.panel : t.surface;
  const cell = h_flex().flex_1().min_w(0).min_h(21).items_stretch().bg(background)
    .child(h_flex().w(gutter).flex_none().px(6).py(2).gap(5).items_start()
      .border_r(1).border_color(t.border).text_color(color)
      .child(div().flex_1().text_right().child(line ? String(line.number) : ""))
      .child(div().w(9).flex_none().child(line?.sign ?? "")));
  if (!line) return cell;
  // Expand tabs by column and allow the code to wrap without shifting either gutter.
  let column = 0;
  const code = Array.from(line.text, character => {
    if (character !== "\t") { column++; return character; }
    const spaces = 4 - column % 4;
    column += spaces;
    return " ".repeat(spaces);
  }).join("");
  return cell.child(v_flex().flex_1().min_w(0).px(8).py(2).child(code || " ")
    .when(line.noNewline, item => item.child(div().text_color(t.muted).text_size(10).child("No newline at end of file"))));
}

function laneColor(lane, t) {
  return lane < 0 ? t.worktree : t.lanes[lane % t.lanes.length];
}

function edgePath(edge, y, nextY, width) {
  const {x, toX, anchoredAtStart} = edge;
  const builder = PathBuilder.stroke(width);
  builder.move_to(x, y);
  if (x !== toX) {
    const start = anchoredAtStart ? y : nextY - rowHeight;
    const end = start + rowHeight;
    const tangent = rowHeight * 0.8;
    if (start !== y) builder.line_to(x, start);
    builder.cubic_bezier_to(toX, end, x, start + tangent, toX, end - tangent);
    if (end !== nextY) builder.line_to(toX, nextY);
  } else {
    builder.line_to(toX, nextY);
  }
  return builder.build();
}

function graphPaths(edges, index, expanded, detailHeight, t) {
  const height = rowHeight + (index === expanded ? detailHeight : 0);
  const layer = div().absolute().top(0).left(0).w_full().h(height).overflow_hidden();
  for (const edge of edges) {
    const extra = edge.row === expanded ? detailHeight : 0;
    const y = rowHeight / 2 + (edge.row - index) * rowHeight - (edge.row < index ? extra : 0);
    const nextY = y + rowHeight + extra;
    layer.child(window.paint_path(edgePath(edge, y, nextY, 4), t.panel).absolute().top(0).left(0).size_full().opacity(0.75));
    layer.child(window.paint_path(edgePath(edge, y, nextY, 2), laneColor(edge.lane, t)).absolute().top(0).left(0).size_full());
  }
  return layer;
}

export class Browser {
  init(cx) {
    this.focus = cx.focus_handle();
    this.focus.focus();
    this.refs = true;
    this.branches = new Set();
    this.folders = new Set();
    this.reviews = new Map();
    this.scroll = VirtualListScrollHandle.new();
    this.filesScroll = ScrollHandle.new();
    this.search = InputState.new({placeholder: "Search messages, refs, hashes…"});
    this.search.on("change", (_, cx) => {
      this.match = null;
      this.find(1, cx);
      cx.notify();
    });
    this.detailHeight = 175;
    const browser = this;
    // A retained view can register file, folder and resize handlers. The
    // virtual list's row renderer only describes elements visible in layout.
    this.detailsView = cx.new(class extends View {
      render() {
        const commit = browser.rows().find(item => item.hash === browser.active);
        return commit ? browser.details(commit, palette()) : div();
      }
    });
    // Commands from the details view run with the history view's context.
    const actions = [];
    let wake;
    this.runInHistory = action => { actions.push(action); wake?.(); };
    cx.spawn(async cx => {
      for (;;) {
        if (!actions.length) await new Promise(resolve => { wake = resolve; });
        for (const action of actions.splice(0)) action(cx);
      }
    });
    this.setHistory({ commits: [], options: [], more: false, files: [], head: null });
    this.limit = PAGE_SIZE;
    this.host = props()?.role === "browser-tab" ? "tab" : "dialog";
    this.context = this.host === "tab" ? props() : null;
    if (this.context) this.refresh(cx);
  }
  rows() { return this.history.commits; }
  setHistory(history) {
    // Compute ancestry when the Git result changes, outside the frame budget.
    const layout = graphLayout(history.commits);
    this.history = history;
    this.layout = layout;
  }
  git(args) { return exec("git", [...READ, ...args], this.context); }
  setShellLocation(context, cx) {
    if (this.context || typeof context.cwd !== "string" || !context.cwd.startsWith("/") || typeof context.on !== "string") return;
    this.context = context;
    this.refresh(cx);
  }
  refresh(cx) {
    if (!this.context) return;
    const request = this.historyRequest = (this.historyRequest ?? 0) + 1;
    const { remotes, branches, limit } = this.stateForHistory();
    this.loading = true;
    this.error = null;
    cx.notify();
    cx.spawn(async (cx) => {
      try {
        const history = await readHistory(args => this.git(args), { remotes, branches, limit });
        if (this.historyRequest !== request) return;
        this.setHistory(history);
        const active = history.commits.find(commit => commit.hash === this.active);
        if (!active) this.show(null, cx);
        else if (active.uncommitted && !this.file) this.loadDetails(active, cx);
      } catch (error) {
        if (this.historyRequest === request) this.error = String(error?.message ?? error);
      } finally {
        if (this.historyRequest === request) { this.loading = false; cx.notify(); }
      }
    });
  }
  stateForHistory() {
    return { remotes: this.refs, branches: new Set(this.branches), limit: this.limit };
  }
  show(commit, cx) {
    this.active = commit?.hash ?? null;
    this.detailsData = null;
    this.file = null;
    this.diff = null;
    this.lastFile = null;
    this.folders.clear();
    this.filesScroll.scroll_to_item(0);
    this.focus.focus();
    cx.notify(this.detailsView);
    if (commit) this.loadDetails(commit, cx);
    cx.notify();
  }
  loadDetails(commit, cx) {
    const request = this.detailsRequest = (this.detailsRequest ?? 0) + 1;
    cx.spawn(async (cx) => {
      let details;
      try {
        details = await readDetails(args => this.git(args), commit, this.history);
      } catch (error) {
        details = { error: String(error?.message ?? error), files: [] };
      }
      if (this.active === commit.hash && this.detailsRequest === request) {
        this.detailsData = details;
        cx.notify(this.detailsView);
      }
    });
  }
  navigate(commit, cx) {
    if (!commit) return;
    this.show(commit, cx);
    const index = this.rows().indexOf(commit);
    if (index !== -1) this.reveal(index);
  }
  reveal(index) {
    const active = this.rows().findIndex(commit => commit.hash === this.active);
    const top = index * rowHeight + (active >= 0 && index > active ? this.detailHeight : 0);
    const offset = this.scroll.offset().y;
    const height = this.scroll.viewport_size().height;
    if (top < offset || top + rowHeight > offset + height) this.scroll.scroll_to_item(index);
  }
  matches() {
    const query = this.search.value().trim().toLowerCase();
    return query ? this.rows().filter(c => [c.subject, c.author, stamp(c.time), c.hash, ...c.refs.map(ref => ref.name)]
      .some(text => text.toLowerCase().includes(query))) : [];
  }
  find(direction, cx) {
    const hits = this.matches();
    if (!hits.length) return;
    const current = hits.findIndex(c => c.hash === this.match);
    const next = current < 0 ? 0 : (current + direction + hits.length) % hits.length;
    this.match = hits[next].hash;
    this.reveal(this.rows().indexOf(hits[next]));
    cx.notify();
  }
  toggleSearch(cx) {
    this.finding = !this.finding;
    this.picker = false;
    this.match = null;
    if (this.finding) this.search.focus();
    else this.focus.focus();
    cx.notify();
  }
  key(event, cx) {
    const {key, keystroke} = event;
    if (event.modifiers.alt) return;
    if (key === "escape" && this.host === "dialog") return;
    if (key === "q" && this.host === "dialog" && !this.finding) closeOverlay(props().overlay);
    else if (this.file) {
      if (key === "escape") this.closeDiff(cx);
      else if (key === "f7") this.moveDiff(event.modifiers.shift ? -1 : 1, cx);
      else return;
    } else if (keystroke === "ctrl-f" || keystroke === "cmd-f") this.toggleSearch(cx);
    else if (keystroke === "ctrl-h" || keystroke === "cmd-h")
      this.navigate(this.rows().find(c => c.head), cx);
    else if (key === "escape") {
      if (this.picker) this.picker = false;
      else if (this.finding) { this.toggleSearch(cx); }
      else if (this.active) this.show(null, cx);
      else return;
    } else if (this.finding && key === "enter") {
      this.find(event.modifiers.shift ? -1 : 1, cx);
    } else if (!this.finding && (key === "up" || key === "down")) {
      const rows = this.rows();
      const at = rows.findIndex(c => c.hash === this.active);
      let next = at < 0 ? rows[key === "down" ? 0 : rows.length - 1] : rows[at + (key === "down" ? 1 : -1)];
      if (at >= 0 && (event.modifiers.control || event.modifiers.platform)) {
        const parent = event.modifiers.shift ? 1 : 0;
        next = key === "down" ? rows.find(c => c.hash === rows[at]?.parents[parent])
          : rows.find(c => c.parents[parent] === this.active);
      }
      this.navigate(next, cx);
    } else return;
    cx.stop_propagation();
    cx.notify();
  }
  openDiff(file, cx) {
    const commit = this.rows().find(item => item.hash === this.active);
    if (!commit) return;
    this.file = file;
    this.lastFile = file.path;
    this.diff = null;
    this.focus.focus();
    const reviewedFiles = this.reviews.get(commit.hash);
    const request = this.diffRequest = (this.diffRequest ?? 0) + 1;
    // The nested task starts from a details-view event. Use the history
    // task's context to redraw the browser when the patch arrives.
    cx.spawn(async () => {
      let diff;
      try {
        diff = await readPatch(args => this.git(args), commit, file, this.history.head);
      } catch (error) {
        diff = { patch: "", error: String(error?.message ?? error) };
      }
      if (!this.file || this.diffRequest !== request) return;
      const rows = diffRows(diff.patch);
      const hunks = [];
      let digits = 1;
      rows.forEach((row, index) => {
        if (row.hunk) hunks.push(index);
        digits = Math.max(digits, String(row.old?.number ?? 0).length, String(row.next?.number ?? 0).length);
      });
      this.diff = { ...diff, rows, hunks, index: 0, gutter: Math.max(46, digits * 8 + 26), scroll: ScrollHandle.new() };
      if (reviewedFiles && !diff.error) {
        reviewedFiles.add(file.path);
        cx.notify(this.detailsView);
      }
      cx.notify();
    });
    cx.notify(this.detailsView);
    cx.notify();
  }
  moveDiff(direction, cx) {
    if (!this.diff) return;
    const { rows, hunks, index, scroll } = this.diff;
    if (hunks.length < 2) return;
    const next = (index + direction + hunks.length) % hunks.length;
    this.diff.index = next;
    let target = hunks[next];
    if (next > index) {
      const end = hunks[next + 1] ?? rows.length;
      for (let i = target + 1; i < end; i++) {
        if (rows[i].old?.sign || rows[i].next?.sign) target = i;
      }
    }
    scroll.scroll_to_item(target);
    cx.notify();
  }
  closeDiff(cx) {
    this.file = null;
    this.diff = null;
    this.focus.focus();
    cx.notify();
  }
  fileDiff(t) {
    const commit = this.rows().find(item => item.hash === this.active);
    const file = this.file;
    const { rows, hunks, index, gutter, scroll, binary, error } = this.diff ??
      { rows: [], hunks: [], index: 0 };

    const before = file.status === "A" ? "New file · no previous version" :
      commit.uncommitted ? "HEAD" : commit.parents[0]?.slice(0, 8) ?? "Empty tree";
    const after = file.status === "D" ? "Deleted file" :
      commit.uncommitted ? "Working tree" : commit.hash.slice(0, 8);
    const version = (side, revision) => h_flex().flex_1().min_w(0).px(12).gap(8).items_center()
      .child(div().font_semibold().child(side)).child(div().min_w(0).truncate().text_color(t.muted).child(revision));
    const patch = v_flex().id("patch-" + file.path).flex_1().min_h(0).overflow_y_scrollbar()
      .when(scroll, el => el.track_scroll(scroll)).font_family("Consolas").text_size(12).line_height("17px");
    for (const [rowIndex, row] of rows.entries()) {
      patch.child(row.hunk
        ? div().flex_none().px(12).py(4).bg(t.surface).text_color(t.muted)
          .when(rowIndex === hunks[index] && hunks.length > 1, el => el.text_color(t.accent))
          .border_b(1).border_color(t.border).child(row.hunk)
        : h_flex().flex_none().items_stretch()
          .child(diffCell(row.old, t, gutter))
          .child(div().w(1).flex_none().bg(t.border))
          .child(diffCell(row.next, t, gutter)));
    }
    if (!rows.length) patch.child(div().p(12).text_color(t.muted).child(
      error || (!this.diff ? "Loading diff…" : binary || /^(Binary files |GIT binary patch)/m.test(this.diff.patch)
        ? "Binary file changed" : "No text changes")));
    return v_flex().absolute().top(0).left(0).size_full().bg(t.panel)
      .child(h_flex().h(39).flex_none().px(10).gap(8).items_center().border_b(1).border_color(t.border)
        .child(iconButton(t, "back-diff", "back",
          this.host === "tab" ? "Back to commit details (Esc)" : "Back to commit details", (_,cx) => this.closeDiff(cx)))
        .child(icon("file", t.accent))
        .child(div().flex_1().min_w(0).truncate().font_semibold().child(file.path))
        .when(file.add > 0, el => el.child(div().text_color(t.added).child("+" + file.add)))
        .when(file.del > 0, el => el.child(div().text_color(t.removed).child("−" + file.del)))
        .when(hunks.length > 1, el => el
          .child(iconButton(t, "diff-prev", "up", "Previous change (Shift+F7)", (_,cx) => this.moveDiff(-1, cx)))
          .child(div().min_w(28).text_center().text_color(t.muted).child((index + 1) + " / " + hunks.length))
          .child(iconButton(t, "diff-next", "down", "Next change (F7)", (_,cx) => this.moveDiff(1, cx)))))
      .child(h_flex().h(28).flex_none().bg(t.surface).border_b(1).border_color(t.border)
        .child(version("Before", before)).child(div().w(1).flex_none().bg(t.border)).child(version("After", after)))
      .child(patch);
  }
  details(commit, t) {
    const reviewedFiles = this.reviews.get(commit.hash);
    const tree = v_flex().id("files-" + commit.hash).flex_1().min_w(0).h_full()
      .overflow_y_scrollbar().track_scroll(this.filesScroll).gap(3).p(8);
    let previous = [];
    const items = [];
    const files = [...(this.detailsData?.files ?? [])].sort((a, b) => a.path < b.path ? -1 : Number(a.path > b.path));
    const pendingFolders = new Set();
    if (reviewedFiles && !this.flat) {
      // Include descendants hidden inside collapsed folders.
      for (const { path } of files) {
        if (reviewedFiles.has(path)) continue;
        let slash = path.lastIndexOf("/");
        while (slash > 0) {
          const folder = path.slice(0, slash);
          if (pendingFolders.has(folder)) break;
          pendingFolders.add(folder);
          slash = folder.lastIndexOf("/");
        }
      }
    }
    for (const file of files) {
      const path = file.path.split("/");
      let common = 0;
      while (common < previous.length && common < path.length - 1 && previous[common] === path[common]) common++;
      let hidden = false;
      if (!this.flat) {
        for (let i = 0; i < path.length - 1; i++) {
          const folder = path.slice(0, i + 1).join("/");
          if (i >= common) {
            const collapsed = this.folders.has(folder);
            items.push(h_flex().id("folder-" + folder).h(23).pl(12 * i).gap(5).items_center()
              .cursor_pointer().hover(s => s.bg(t.selected))
              .on_click((_,cx) => {
                if (collapsed) this.folders.delete(folder); else this.folders.add(folder);
                cx.notify();
              }).child(icon(collapsed ? "right" : "down", t.muted, 12))
              .child(icon("folder", t.accent, 14))
              .child(div().when(pendingFolders.has(folder), el => el.font_semibold()).child(path[i])));
          }
          if (this.folders.has(folder)) { hidden = true; break; }
        }
        previous = path.slice(0, -1);
      }
      if (hidden) continue;
      const tone = file.status === "A" ? t.added : file.status === "D" ? t.removed : t.modified;
      items.push(h_flex().id("file-" + file.path).h(24).pl(this.flat ? 4 : 12 * path.length + 5)
        .pr(7).gap(7).items_center().cursor_pointer().rounded(4)
        .bg(this.lastFile === file.path ? t.selected : t.surface).hover(s => s.bg(t.selected))
        .on_click(() => this.runInHistory(cx => this.openDiff(file, cx)))
        .child(icon("file", tone, 14))
        .child(div().flex_1().min_w(0).truncate()
          .when(reviewedFiles && !reviewedFiles.has(file.path), el => el.font_semibold())
          .child(this.flat ? file.path : path.at(-1)))
        .child(div().text_color(t.added).child(file.add ? "+" + file.add : ""))
        .child(div().text_color(t.removed).child(file.del ? "−" + file.del : ""))
        .child(div().w(12).text_color(tone).child(file.status)));
    }
    const meta = v_flex().flex_1().min_w(0).h_full().p(12).gap(6).overflow_hidden();
    meta.child(div().font_semibold().child(commit.subject));
    if (!commit.uncommitted) {
      const parents = h_flex().flex_wrap().gap(8).items_center().child(div().text_color(t.muted).child("Parents"));
      for (const parent of commit.parents) {
        const item = this.rows().find(c => c.hash === parent);
        parents.child(div().id("parent-" + parent).text_color(item ? t.accent : t.muted).cursor_pointer()
          .on_click(() => this.runInHistory(cx => this.navigate(item, cx))).child(parent.slice(0,8)));
      }
      meta.child(h_flex().gap(8).items_center().child(div().text_color(t.muted).child("Commit"))
        .child(div().flex_1().min_w(0).truncate().font_family("Consolas").child(commit.hash))
        .child(iconButton(t, "copy-hash", "copy", "Copy full commit hash", (_, cx) => cx.write_to_clipboard(commit.hash))));
      meta.child(parents).child(div().text_color(t.muted).child((commit.author || "") + "  ·  " + stamp(commit.time)));
    }
    if (this.detailsData?.message && this.detailsData.message !== commit.subject)
      meta.child(div().text_color(t.foreground).child(this.detailsData.message));
    if (!this.detailsData || this.detailsData.error)
      tree.child(div().text_color(this.detailsData?.error ? t.removed : t.muted)
        .child(this.detailsData?.error ?? "Loading changed files…"));
    const filePanel = v_flex().id("detail-files").h_full().min_w(0).flex_1().border_l(1).border_color(t.border)
      // Let the file tree scroll without moving the history, even at its ends.
      .on_scroll_wheel((_, cx) => cx.stop_propagation())
      .child(h_flex().h(31).flex_none().px(8).items_center()
        .child(div().text_color(t.muted).child(files.length + " changed files")))
      .child(tree.h_auto().min_h(0).children(items));
    const setFileMode = flat => (_, cx) => {
      this.flat = flat;
      cx.notify();
    };
    const detailAction = (id, glyph, title, action, active) =>
      iconButton(t, id, glyph, title, action, active).size(detailActionSize);
    const actions = v_flex().id("detail-actions").h_full().flex_none().px(3).pt(2).gap(1)
      .border_l(1).border_color(t.border)
      .child(detailAction("close-detail", "close", "Close details", () => this.runInHistory(cx => this.show(null, cx))))
      .when(!commit.uncommitted, el => el.child(detailAction("code-review", "review",
        reviewedFiles ? "End code review" : "Start code review", (_, cx) => {
          if (reviewedFiles) this.reviews.delete(commit.hash);
          else this.reviews.set(commit.hash, new Set());
          cx.notify();
        }, Boolean(reviewedFiles))))
      .child(detailAction("file-tree", "tree", "Show file tree", setFileMode(false), !this.flat))
      .child(detailAction("file-list", "list", "Show file list", setFileMode(true), this.flat));
    return v_flex().size_full().bg(t.surface).border_t(1).border_color(t.border)
      .id("detail-" + commit.hash).on_click((_, cx) => cx.stop_propagation())
      .child(h_flex().flex_1().min_h(0).items_start().child(meta).child(filePanel).child(actions))
      .child(h_flex().id("detail-grip").h(9).flex_none().justify_center().items_center().bg(t.border).cursor_row_resize()
        .child(icon("grip", t.muted, 11))
        .on_mouse_down("left", (e,cx) => {this.moving = [e.position.y,this.detailHeight]; cx.stop_propagation();}));
  }
  row(r, index, expanded, graphWidth, t) {
    const c = r.commit, selected = index === expanded;
    const color = laneColor(r.lane, t);
    const refs = labelsOf(c, this.refs);
    const description = h_flex().flex_1().min_w(0).gap_x(4).flex_wrap().items_center().overflow_hidden();
    for (const ref of refs) {
      description.child(refBadge(t, ref, color));
    }
    description.child(div().flex_1().min_w(72).line_height("12px").truncate()
      .when(c.head, e => e.font_semibold())
      .when(c.hash === this.match, e => e.text_color(t.searchMatch)).child(c.subject));
    const background = selected ? t.selected : t.panel;
    const fullDescription = [c.subject, ...refs.flatMap(label => label.parts.map(part => part.name))].join("  ·  ");
    const dot = div().absolute().left(r.x - 4).top(rowHeight / 2 - 4).size(8).rounded(4);
    const graphCell = div().relative().w(graphWidth - 8).h_full().flex_none()
      .child(graphPaths(r.edges, index, expanded, this.detailHeight, t))
      .child(r.current ? dot.border(2).border_color(color).bg(background) : dot.bg(color));
    const head = h_flex().id("commit-" + c.hash).h(rowHeight).flex_none().items_center().gap(8).pr(10 + historyScrollbarWidth)
      .cursor_pointer().bg(background).hover(style => style.bg(t.hover))
      .child(graphCell).child(description)
      .when(refs.length > 0, el => el.tooltip(fullDescription))
      .child(label(t, stamp(c.time),82)).child(label(t, c.author,52)).child(label(t, c.uncommitted ? "" : c.hash.slice(0,8),64));
    // Keep the history scrollbar outside the details and its own scrollbars.
    return v_flex().flex_none().child(head).when(selected, el => el.child(h_flex().h(this.detailHeight).flex_none()
      .pr(historyScrollbarWidth)
      .child(div().w(graphWidth).flex_none())
      .child(v_flex().flex_1().min_w(0).h_full().child(this.detailsView))));
  }
  render(cx) {
    const t = palette();
    const rows = this.rows();
    const branches = this.history.options;
    const root = v_flex().id("gitgraph-browser").relative().size_full().min_h(0).bg(t.panel).text_color(t.foreground).text_size(12)
      .track_focus(this.focus)
      // Herdr only adds this context itself to dialogs without a layout.
      .when(this.host === "dialog", el => el.key_context("Overlay"))
      .on_window_mouse_move((e,cx) => {
        if (!this.moving) return;
        if (e.pressed_button !== "left") {this.moving = null; return;}
        const travel = (e.position.y - this.moving[0]) / (settings()?.zoom ?? 1);
        this.detailHeight = Math.max(105, Math.min(450,this.moving[1] + travel));
        cx.notify();
      }).on_key_down((e,cx) => this.key(e,cx));
    const branchLabel = !this.branches.size ? "Show all" : this.branches.size === 1 ? (branches.find(ref => this.branches.has(ref.id))?.name ?? "Show all") : this.branches.size + " branches";
    const toolbar = h_flex().h(39).flex_none().px(10).gap(8).items_center().border_b(1).border_color(t.border)
      .child(icon("branch", t.accent, 16)).child(div().font_semibold().truncate().min_w(0).child(this.context?.cwd.split("/").at(-1) || "GitGraph"))
      .child(div().flex_1()).child(div().text_color(t.muted).child("Branches"))
      .child(h_flex().id("branch").max_w(270).px(8).py(4).gap(6).items_center().border_1().border_color(t.border)
        .rounded(5).bg(t.surface).cursor_pointer().tooltip(branchLabel)
        .on_click((_,cx) => {this.picker = !this.picker; this.finding = false; this.focus.focus(); cx.notify();})
        .child(div().min_w(0).truncate().child(branchLabel)).child(icon("down", t.muted, 13)))
      .child(h_flex().id("remote").gap(5).items_center().cursor_pointer()
        .on_click((_,cx) => {
          this.refs = !this.refs;
          if (!this.refs) this.branches = new Set([...this.branches].filter(ref => !ref.startsWith("refs/remotes/")));
          this.limit = PAGE_SIZE;
          this.refresh(cx);
        }).child(checked(t, this.refs)).child("Remotes"))
      .child(iconButton(t, "search", "search", "Find in history (Ctrl+F)", (_,cx) => this.toggleSearch(cx), this.finding))
      .child(iconButton(t, "head", "target", "Show current commit (Ctrl+H)", (_,cx) => this.navigate(rows.find(c=>c.head),cx)));
    toolbar.child(iconButton(t, "refresh-history", "refresh", "Refresh history", (_, cx) => this.refresh(cx)));
    if (this.host === "dialog")
      toolbar.child(iconButton(t, "close-dialog", "close", "Close GitGraph", () => closeOverlay(props().overlay)));
    root.child(toolbar);
    if (this.picker) {
      const options = v_flex().id("branch-picker").w(397).flex_none().h(Math.min(165, (branches.length + 1) * 25 + 12))
        .overflow_y_scrollbar().p(5).rounded(5).border_1().border_color(t.controlBorder).bg(t.surface);
      for (const {id: ref, name: label} of [{id: "", name: "Show all"}, ...branches]) {
        options.child(h_flex().id("branch-option-" + ref).px(7).h(25).flex_none().gap(8).items_center()
          .cursor_pointer().hover(s => s.bg(t.selected))
          .on_click((_,cx) => {
            if (!ref) this.branches.clear();
            else if (this.branches.has(ref)) this.branches.delete(ref);
            else this.branches.add(ref);
            this.limit = PAGE_SIZE;
            this.refresh(cx);
          }).child(checked(t, ref ? this.branches.has(ref) : !this.branches.size)).child(label));
      }
      root.child(h_flex().flex_none().justify_end().pr(12).py(4).child(options));
    }
    if (this.finding) {
      const hits = this.matches(), position = hits.findIndex(c => c.hash === this.match);
      root.child(h_flex().h(36).flex_none().px(10).gap(5).items_center().bg(t.surface)
        .child(Input.new(this.search).h(27).w(290).px(7).rounded(4).border_1().border_color(t.border).bg(t.panel).text_color(t.foreground))
        .child(div().px(5).text_color(t.muted).child(hits.length ? (position + 1) + " / " + hits.length : "0 results"))
        .child(iconButton(t, "previous-match", "up", "Previous match", (_,cx) => this.find(-1,cx)))
        .child(iconButton(t, "next-match", "down", "Next match", (_,cx) => this.find(1,cx)))
        .child(iconButton(t, "close-find", "close", "Close search", (_,cx) => this.toggleSearch(cx))));
    }
    const { nodes, width } = this.layout;
    const graphWidth = Math.max(62, width);
    const list = div().relative().flex_1().min_h(0);
    if (rows.length) {
      const expanded = rows.findIndex(commit => commit.hash === this.active);
      const sizes = expanded < 0 ? rowHeight : new Array(rows.length).fill(rowHeight);
      if (expanded >= 0) sizes[expanded] += this.detailHeight;
      list.child(v_virtual_list("history", rows.length, sizes, index => rows[index].hash,
        ({start, end}) => nodes.slice(start, end).map((row, offset) => this.row(row, start + offset, expanded, graphWidth, t)))
        .on_item_click((id, cx) => this.show(id === this.active ? null : rows.find(commit => commit.hash === id), cx))
        .track_scroll(this.scroll).size_full())
        .child(Scrollbar.vertical("history").viewport_from_layout().absolute().top(0).bottom(0).right(0).w(historyScrollbarWidth));
    }
    if (!rows.length || this.error) {
      list.child(div().p(12).text_color(this.error ? t.removed : t.muted)
        .child(this.error ?? (this.loading || !this.context ? "Loading repository…" : "No commits")));
    }
    // Keep the graph mounted below the diff so Back restores the same scroll position.
    const body = v_flex().relative().flex_1().min_h(0)
      .child(h_flex().h(27).flex_none().gap(8).pr(10 + historyScrollbarWidth).items_center().bg(t.surface)
        .child(label(t, "  Graph",graphWidth - 8)).child(div().flex_1().child("Description")).child(label(t, "Date",82)).child(label(t, "Author",52)).child(label(t, "Commit",64)))
      .child(list);
    if (this.file) body.child(this.fileDiff(t));
    return root.child(body).child(h_flex().h(34).flex_none().px(10).gap(10).items_center().bg(t.surface)
      .child(div().flex_1().min_w(0).truncate().text_color(t.muted).child(this.context?.cwd ?? ""))
      .child(div().flex_none().text_color(t.muted).child(rows.length + " nodes"))
      .when(this.history.more, el => el.child(button(t, "load-commits", "Load more", (_, cx) => {
        if (!this.loading) { this.limit += PAGE_SIZE; this.refresh(cx); }
      }))));
  }
}
