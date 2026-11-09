// Public Git read -> file list -> per-file diff boundary, using real Git.
import { test } from "node:test";
import assert from "node:assert/strict";
import { execFileSync } from "node:child_process";
import { mkdtempSync, writeFileSync, rmSync } from "node:fs";
import { tmpdir } from "node:os";
import { join } from "node:path";
import { fileArgs, joinFiles, diffArgs, diffRows } from "../dot_config/herdr-app/mods/git-graph/git.js";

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
