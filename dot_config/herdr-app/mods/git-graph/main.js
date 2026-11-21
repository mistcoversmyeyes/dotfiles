import { View } from "gpui-kit";
import { props, nextCommand } from "herdr";
import { Graph } from "./graph.js";
import { Menu } from "./menu.js";
import { Dialog } from "./dialog.js";
import { Update } from "./update.js";
import { Settings } from "./settings.js";

// One mod, several roles: the graph (a panel or a pane), and over the window the
// right-click menu, the dialogs its actions ask first, the update window and
// the Manygit settings (props.role).
export default class GitGraph extends View {
  init(_props, cx) {
    const role = props()?.role;
    this.part = role === "menu" ? new Menu() : role === "dialog" ? new Dialog() : role === "update" ? new Update() : role === "settings" ? new Settings() : new Graph();
    this.part.init(cx);
    // Only the graph copy joins pane navigation; overlays keep their own focus.
    if (this.part instanceof Graph) {
      cx.spawn(async (cx) => {
        for (;;) {
          const command = await nextCommand();
          if (role === "shell-viewer" && command.startsWith("shell-context.")) {
            const context = JSON.parse(decodeURIComponent(command.slice("shell-context.".length)));
            this.part.setShellLocation(context, cx);
          } else if (command === "focus") {
            this.part.handle.focus();
            cx.notify();
          }
        }
      });
    }
  }

  render(cx) { return this.part.render(cx); }
}
