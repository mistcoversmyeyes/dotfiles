import { STATUS, diffArgs, fileArgs, joinFiles, logArgs, parseLog, parseStatus, withUncommitted } from "./git.js";

export const PAGE_SIZE = 250;

const checked = async (git, args) => {
  const result = await git(args);
  if (result.code !== 0) throw new Error(result.stderr.trim() || "Git command failed");
  return result.stdout;
};

export async function readHistory(git, { remotes, branches, limit }) {
  const refPrefix = ["refs/heads", ...(remotes ? ["refs/remotes"] : [])];
  const [refs, headResult, status] = await Promise.all([
    checked(git, ["for-each-ref", "--format=%(refname)", ...refPrefix]),
    git(["rev-parse", "--verify", "-q", "HEAD"]),
    checked(git, STATUS),
  ]);
  const options = refs.split("\n").filter(ref => ref && !/^refs\/remotes\/[^/]+\/HEAD$/.test(ref))
    .map(ref => ({ id: ref, name: ref.replace(/^refs\/(heads|remotes)\//, "") }));
  const selected = options.filter(ref => branches.has(ref.id)).map(ref => ref.id);
  const args = logArgs({ all: !selected.length, remotes, limit: limit + 1 });
  if (selected.length) args.splice(2, 1, ...selected);
  args.push("--");
  // With refs an unborn branch can still show the rest of the repository.
  const history = headResult.code === 0 || options.length
    ? parseLog(await checked(git, args)) : [];
  const head = headResult.code === 0 ? headResult.stdout.trim() : null;
  const files = parseStatus(status);
  const more = history.length > limit;
  const visible = history.slice(0, limit);
  const commits = withUncommitted(visible,
    !selected.length || visible.some(commit => commit.hash === head) ? files.length : 0, head);
  return { commits, head, files, options, more };
}

export async function readDetails(git, commit, history) {
  if (commit.uncommitted) {
    const stats = history.head
      ? await checked(git, ["diff", "--no-renames", "--no-ext-diff", "--no-textconv", "--numstat", "-z", "HEAD"])
      : "";
    const counts = joinFiles(history.files.map(file => file.status + "\0" + file.path + "\0").join(""), stats);
    return { message: "Working tree compared with HEAD", files: counts.map((file, index) => ({
      ...history.files[index], ...file,
    })) };
  }
  const args = fileArgs(commit);
  const [message, status, stats] = await Promise.all([
    checked(git, ["show", "-s", "--format=%B", commit.hash]),
    checked(git, args.status),
    checked(git, args.numstat),
  ]);
  return { message: message.trim(), files: joinFiles(status, stats) };
}

export async function readPatch(git, commit, file, head) {
  if (commit.uncommitted && (file.untracked || !head) && file.status !== "D") {
    const result = await git(["diff", "--no-index", "--no-color", "--no-ext-diff", "--no-textconv",
      "--", "/dev/null", file.path]);
    if (result.code > 1 || (result.stderr && !result.stdout))
      throw new Error(result.stderr.trim() || "Unable to read untracked file");
    return { patch: result.stdout };
  }
  const args = diffArgs(commit, file.path);
  // A path can become a directory in the other revision. Keep the selected
  // addition or deletion and exclude the other side's directory descendants.
  args.splice(1, 0, "--no-renames", ...(["A", "D"].includes(file.status) ? ["--diff-filter=" + file.status] : []));
  return { patch: await checked(git, ["--literal-pathspecs", ...args]), binary: file.binary };
}
