// Public Git read -> file list -> per-file diff boundary, using real Git.
import { test } from "node:test";
import assert from "node:assert/strict";
import { execFileSync, spawnSync } from "node:child_process";
import { mkdirSync, mkdtempSync, symlinkSync, writeFileSync, rmSync } from "node:fs";
import { tmpdir } from "node:os";
import { join } from "node:path";
import { fileArgs, joinFiles, diffArgs, diffRows } from "../dot_config/herdr-app/mods/git-graph/git.js";
import { readDetails, readHistory, readPatch } from "../dot_config/herdr-app/mods/git-graph/browser-data.js";
import { graphLayout } from "../dot_config/herdr-app/mods/git-graph/browser-layout.js";

test("committed file details retain literal filenames and open the correct diff", () => {
  const repo = mkdtempSync(join(tmpdir(), "herdr-graph-paths-"));
  const env = { ...process.env, GIT_CONFIG_GLOBAL: "/dev/null", GIT_CONFIG_NOSYSTEM: "1",
    GIT_AUTHOR_NAME: "Fixture", GIT_COMMITTER_NAME: "Fixture",
    GIT_AUTHOR_EMAIL: "fixture@example.invalid", GIT_COMMITTER_EMAIL: "fixture@example.invalid" };
  const git = (...args) => execFileSync("git", args, { cwd: repo, env, encoding: "utf8", stdio: ["ignore", "pipe", "pipe"] });
  const names = ["中文 file.txt", "tab\tname.txt", "line\nname.txt", 'quote"name.txt', "back\\slash.txt"];
  try {
    git("init", "-q", "-b", "main");
    git("config", "core.quotePath", "true");
    for (const name of names) writeFileSync(join(repo, name), "initial line\n");
    git("add", "."); git("commit", "-qm", "root");
    const root = { hash: git("rev-parse", "HEAD").trim(), parents: [] };
    const verify = (commit, expectedAdd, expectedDel, addedText) => {
      const args = fileArgs(commit), files = joinFiles(git(...args.status), git(...args.numstat));
      assert.deepEqual(files.map((f) => f.path).sort(), [...names].sort());
      for (const name of names) {
        const file = files.find((f) => f.path === name);
        assert.equal(file.add, expectedAdd, name); assert.equal(file.del, expectedDel, name);
        const rows = diffRows(git(...diffArgs(commit, file.path)));
        assert.ok(rows?.some((row) => row.kind === "+" && row.text === addedText), name);
      }
    };
    verify(root, 1, 0, "initial line");
    for (const name of names) writeFileSync(join(repo, name), "replacement line\n");
    git("commit", "-qam", "update");
    verify({ hash: git("rev-parse", "HEAD").trim(), parents: [root.hash] }, 1, 1, "replacement line");
  } finally { rmSync(repo, { recursive: true, force: true }); }
});

test("browser reads branch history, working tree changes and the literal selected file", async () => {
  const repo = mkdtempSync(join(tmpdir(), "herdr-browser-"));
  const env = { ...process.env, GIT_CONFIG_GLOBAL: "/dev/null", GIT_CONFIG_NOSYSTEM: "1",
    GIT_AUTHOR_NAME: "Fixture", GIT_COMMITTER_NAME: "Fixture",
    GIT_AUTHOR_EMAIL: "fixture@example.invalid", GIT_COMMITTER_EMAIL: "fixture@example.invalid" };
  const git = (...args) => execFileSync("git", args, { cwd: repo, env, encoding: "utf8" });
  const readGit = args => {
    const result = spawnSync("git", args, { cwd: repo, env, encoding: "utf8" });
    return { code: result.status, stdout: result.stdout, stderr: result.stderr };
  };
  const name = "混合 [source].txt";
  try {
    git("init", "-qb", "main");
    writeFileSync(join(repo, name), "original\n");
    git("add", ".");
    git("commit", "-qm", "root");
    git("update-ref", "refs/remotes/upstream/main", "HEAD");
    git("checkout", "-qb", "review");
    writeFileSync(join(repo, name), "changed\n");
    git("commit", "-qam", "review");
    git("checkout", "-q", "main");
    writeFileSync(join(repo, "new.txt"), "untracked without newline");
    symlinkSync(name, join(repo, "link.txt"));
    const all = await readHistory(readGit, { branches: new Set(), remotes: true, limit: 20 });
    assert.deepEqual(all.commits.map(c => c.uncommitted ? "working tree" : c.subject), ["working tree", "review", "root"]);
    assert.ok(all.options.some(ref => ref.name === "upstream/main"));
    const main = await readHistory(readGit, { branches: new Set(["refs/heads/main"]), remotes: false, limit: 20 });
    assert.deepEqual(main.commits.slice(1).map(c => c.subject), ["root"]);
    assert.ok(main.options.every(ref => !ref.id.startsWith("refs/remotes/")));
    const commit = all.commits.find(c => c.subject === "review");
    const details = await readDetails(readGit, commit, all);
    assert.deepEqual(details.files.map(f => f.path), [name]);
    assert.match((await readPatch(readGit, commit, details.files[0], all.head)).patch, /^\+changed$/m);
    const dirty = await readDetails(readGit, all.commits[0], all);
    const untracked = dirty.files.find(file => file.path === "new.txt");
    assert.match((await readPatch(readGit, all.commits[0], untracked, all.head)).patch,
      /^\+untracked without newline\n\\ No newline at end of file$/m);
    const link = dirty.files.find(file => file.path === "link.txt");
    assert.ok((await readPatch(readGit, all.commits[0], link, all.head)).patch.includes("\n+" + name + "\n"));
    git("rm", name);
    mkdirSync(join(repo, name));
    writeFileSync(join(repo, name, "child"), "a different file\n");
    git("add", ".");
    git("commit", "-qm", "replace file with directory");
    const updated = await readHistory(readGit, { branches: new Set(), remotes: true, limit: 20 });
    const replacement = updated.commits.find(c => c.subject === "replace file with directory");
    const changes = await readDetails(readGit, replacement, updated);
    const deleted = changes.files.find(file => file.path === name);
    const exact = await readPatch(readGit, replacement, deleted, updated.head);
    assert.match(exact.patch, /^-original$/m);
    assert.doesNotMatch(exact.patch, /a different file/);
  } finally { rmSync(repo, { recursive: true, force: true }); }
});

test("a merge diamond lands both branches on their shared parent", () => {
  const commits = [
    {hash: "merge", parents: ["left", "right"]},
    {hash: "right", parents: ["root"]},
    {hash: "left", parents: ["root"]},
    {hash: "root", parents: []},
  ];
  const graph = graphLayout(commits, "left", 175, {panel: "black", lanes: ["blue", "pink"]});
  const parent = graph.nodes.at(-1);
  const branch = graph.paths.find(path => !path.shadow && path.color === "pink");
  assert.ok(branch.path.endsWith(`${parent.x},${parent.y}`), branch.path);
});
