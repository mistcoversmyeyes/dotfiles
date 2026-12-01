import { View, div } from "gpui-kit";
import { Editor, EditorState } from "gpui-base";

export default class EditorProbe extends View {
  init(_props, cx) {
    this.code = EditorState.new({
      language: "rust", readonly: false, line_numbers: true,
      value: "// isolated editor probe\nlet before = 1;\n"
    });
    if (this.code.value() !== "// isolated editor probe\nlet before = 1;\n") {
      throw new Error("Editor initial value mismatch");
    }
    this.code.set_value("// isolated editor probe\nlet after = 2;\n");
    if (this.code.value() !== "// isolated editor probe\nlet after = 2;\n") {
      throw new Error("Editor state update mismatch");
    }
    if (!this.code.on("change", (_event, cx) => { cx.notify(); })) {
      throw new Error("Editor change subscription rejected");
    }
  }
  render(cx) {
    return div().size_full().child(Editor.new(this.code).size_full());
  }
}
