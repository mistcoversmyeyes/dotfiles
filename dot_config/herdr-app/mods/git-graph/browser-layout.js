export const rowHeight = 32;

const xAt = lane => 16 + lane * 16;

// Keep each live ancestry track in a stable column. A first parent continues
// its track; a secondary parent starts a new track or connects to an existing one.
export function graphLayout(commits) {
  const indices = new Map(commits.map((commit, index) => [commit.hash, index]));
  const tracks = [];
  const nodes = [];
  const branches = [];
  let columns = 1;

  const allocate = target => {
    const free = tracks.indexOf(null);
    const lane = free < 0 ? tracks.length : free;
    const track = { lane, target, edges: [] };
    tracks[lane] = track;
    columns = Math.max(columns, lane + 1);
    branches.push(track);
    return track;
  };
  const edge = (track, lane, from, to, row, anchoredAtStart) => {
    track.edges.push({ row, lane, x: xAt(from), toX: xAt(to), anchoredAtStart });
  };

  for (const [row, commit] of commits.entries()) {
    const arriving = tracks.filter(track => track?.target === commit.hash);
    const current = arriving[0] ?? allocate(commit.hash);
    const lane = commit.uncommitted ? -1 : current.lane;
    nodes.push({ commit, x: xAt(current.lane), lane, edges: [],
      current: Boolean(commit.uncommitted || (commit.head && !commits[0].uncommitted)) });

    if (row + 1 === commits.length) break;
    const continuing = tracks.filter(track => track && track.target !== commit.hash);
    const [parent, ...others] = commit.parents.filter(hash => indices.has(hash) && indices.get(hash) > row);
    for (const track of arriving) tracks[track.lane] = null;
    tracks[current.lane] = null;
    if (parent) {
      current.target = parent;
      tracks[current.lane] = current;
      current.fromWorktree = Boolean(commit.uncommitted);
      continuing.push(current);
    }
    const forks = others.map(target => tracks.find(track => track?.target === target) ?? allocate(target));
    const nextHash = commits[row + 1].hash;
    const nextLane = tracks.find(track => track?.target === nextHash)?.lane;
    const destination = track => track.target === nextHash ? nextLane : track.lane;
    for (const track of continuing) {
      edge(track, track.fromWorktree ? -1 : track.lane, track.lane, destination(track), row, false);
    }
    for (const track of forks) {
      edge(track, track.lane, current.lane, destination(track), row, true);
    }
  }
  // Each edge is shared by the two rows that clip and paint it.
  for (const {edges} of branches) {
    for (const edge of edges) {
      nodes[edge.row].edges.push(edge);
      nodes[edge.row + 1].edges.push(edge);
    }
  }
  return { nodes, width: xAt(columns) };
}
