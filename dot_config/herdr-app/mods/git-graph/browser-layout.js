export const rowHeight = 32;

const xAt = lane => 16 + lane * 16;

// Keep each live ancestry track in a stable column. A first parent continues
// its track; a secondary parent starts a new track or connects to an existing one.
export function graphLayout(commits, active, detailHeight, theme) {
  const indices = new Map(commits.map((commit, index) => [commit.hash, index]));
  const expanded = indices.get(active);
  const yAt = index => index * rowHeight + rowHeight / 2 + (index > expanded ? detailHeight : 0);
  const tracks = [];
  const nodes = [];
  const branches = [];
  let columns = 1;

  const allocate = (target, color) => {
    const free = tracks.indexOf(null);
    const lane = free < 0 ? tracks.length : free;
    const track = { lane, target, color: color ?? theme.lanes[lane % theme.lanes.length], paths: new Map() };
    tracks[lane] = track;
    columns = Math.max(columns, lane + 1);
    branches.push(track);
    return track;
  };
  const edge = (track, color, from, to, row, anchoredAtStart) => {
    const x = xAt(from), nextX = xAt(to), y = yAt(row), nextY = yAt(row + 1);
    let path = `M${x},${y}`;
    if (x !== nextX) {
      const start = anchoredAtStart ? y : nextY - rowHeight;
      const end = start + rowHeight;
      if (start !== y) path += `L${x},${start}`;
      const tangent = rowHeight * 0.8;
      path += `C${x},${start + tangent} ${nextX},${end - tangent} ${nextX},${end}`;
      if (end !== nextY) path += `L${nextX},${nextY}`;
    } else {
      path += `L${nextX},${nextY}`;
    }
    track.paths.set(color, (track.paths.get(color) ?? "") + path);
  };

  for (const [row, commit] of commits.entries()) {
    const arriving = tracks.filter(track => track?.target === commit.hash);
    const current = arriving[0] ?? allocate(commit.hash);
    const color = commit.uncommitted ? theme.worktree : current.color;
    nodes.push({ commit, x: xAt(current.lane), y: yAt(row), color,
      current: Boolean(commit.uncommitted || (commit.head && !commits[0].uncommitted)) });

    if (row + 1 === commits.length) break;
    const continuing = tracks.filter(track => track && track.target !== commit.hash);
    const [parent, ...others] = commit.parents.filter(hash => indices.has(hash) && indices.get(hash) > row);
    for (const track of arriving) tracks[track.lane] = null;
    tracks[current.lane] = null;
    if (parent) {
      current.target = parent;
      tracks[current.lane] = current;
      if (commit.uncommitted) current.incomingColor = color;
      else current.incomingColor = undefined;
      continuing.push(current);
    }
    const forks = others.map(target => tracks.find(track => track?.target === target) ?? allocate(target));
    const nextHash = commits[row + 1].hash;
    const nextLane = tracks.find(track => track?.target === nextHash)?.lane;
    const destination = track => track.target === nextHash ? nextLane : track.lane;
    for (const track of continuing) {
      edge(track, track.incomingColor ?? track.color, track.lane, destination(track), row, false);
    }
    for (const track of forks) {
      edge(track, track.color, current.lane, destination(track), row, true);
    }
  }
  const paths = branches.flatMap(({ paths }) => Array.from(paths, ([color, path]) => [
    { path, color: theme.panel, shadow: true },
    { path, color, shadow: false },
  ]).flat());
  return { nodes, paths, width: xAt(columns), height: commits.length * rowHeight + (expanded === undefined ? 0 : detailHeight) };
}
