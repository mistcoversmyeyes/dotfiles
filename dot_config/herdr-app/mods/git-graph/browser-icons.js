// Small line icons drawn in Herdr's native renderer.
import { div, svg, PathBuilder } from "gpui-kit";

const shapes = {
  remote: [],
  search: [[[10.5, 10.5], [14, 14]], [[7, 2], [10.5, 3.5], [12, 7], [10.5, 10.5], [7, 12], [3.5, 10.5], [2, 7], [3.5, 3.5], [7, 2]]],
  target: [[[8, 2], [12, 4], [14, 8], [12, 12], [8, 14], [4, 12], [2, 8], [4, 4], [8, 2]], [[8, 5.5], [10.5, 8], [8, 10.5], [5.5, 8], [8, 5.5]]],
  down: [[[4, 6], [8, 10], [12, 6]]],
  up: [[[4, 10], [8, 6], [12, 10]]],
  refresh: [[[12, 3], [13, 6], [10, 6]], [[13, 6], [11, 3], [7, 2], [4, 4], [3, 8], [4, 12], [7, 14], [11, 13], [13, 10]]],
  right: [[[6, 4], [10, 8], [6, 12]]],
  back: [[[7, 4], [3, 8], [7, 12]], [[3, 8], [14, 8]]],
  close: [[[4, 4], [12, 12]], [[4, 12], [12, 4]]],
  folder: [[[2, 13], [2, 4], [7, 4], [9, 6], [14, 6], [14, 13], [2, 13]]],
  file: [[[4, 14], [4, 2], [9, 2], [12, 5], [12, 14], [4, 14]], [[9, 2], [9, 5], [12, 5]], [[6, 8], [10, 8]], [[6, 11], [10, 11]]],
  review: [[[3.4, 3], [1, 8], [3.4, 13]], [[12.6, 3], [15, 8], [12.6, 13]],
    [[9.3, 9], [12, 12]], [[7.4, 3.7], [9.5, 4.5], [10.4, 6.6], [9.5, 8.7], [7.4, 9.5],
      [5.3, 8.7], [4.5, 6.6], [5.3, 4.5], [7.4, 3.7]]],
  tree: [[[3, 3], [3, 12], [7, 12]], [[3, 7.5], [7, 7.5]], [[6, 3], [13, 3]], [[9, 7.5], [13, 7.5]], [[9, 12], [13, 12]]],
  list: [[[2, 4], [3, 4]], [[6, 4], [14, 4]], [[2, 8], [3, 8]], [[6, 8], [14, 8]], [[2, 12], [3, 12]], [[6, 12], [14, 12]]],
  check: [[[3, 8], [6, 11], [13, 4]]],
  copy: [[[6, 6], [14, 6], [14, 14], [6, 14], [6, 6]], [[10, 4], [10, 2], [2, 2], [2, 10], [4, 10]]],
  grip: [[[4, 6], [12, 6]], [[4, 10], [12, 10]]],
};

export function icon(name, color, size = 16) {
  if (name === "branch") {
    return svg("mods/git-graph/icons/git-branch.svg")
      .w(size * 10 / 16).h(size).flex_none().text_color(color);
  }
  const scale = size / 16;
  let pen = PathBuilder.stroke(1.25);
  for (const [first, ...rest] of shapes[name]) {
    pen = pen.move_to(first[0] * scale, first[1] * scale);
    for (const [x, y] of rest) pen = pen.line_to(x * scale, y * scale);
  }
  const point = (x, y) => [x * scale, y * scale];
  const curve = (x, y, ax, ay, bx, by) => {
    pen = pen.cubic_bezier_to(...point(x, y), ...point(ax, ay), ...point(bx, by));
  };
  if (name === "remote") {
    pen = pen.move_to(...point(4, 11.8)).line_to(...point(11.8, 11.8));
    curve(12.1, 7, 15, 11.8, 15, 7.5);
    curve(6.3, 5.8, 11, 3.4, 7.4, 3.5);
    curve(4, 11.8, 1.8, 5.9, 0.9, 11.7);
  }
  return div().relative().size(size).flex_none()
    .child(window.paint_path(pen.build(), color).absolute().top(0).left(0).size_full());
}
