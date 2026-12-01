import importlib.machinery
import importlib.util
from pathlib import Path
from unittest import TestCase
from unittest.mock import patch


source = Path(__file__).resolve().parents[1] / "dot_local/bin/executable_herdr-gitgraph"
loader = importlib.machinery.SourceFileLoader("herdr_gitgraph", str(source))
launcher = importlib.util.module_from_spec(importlib.util.spec_from_loader(loader.name, loader))
loader.exec_module(launcher)


class GraphTabTest(TestCase):
    def test_reuse_renamed_tab_by_workspace_and_worktree(self):
        context = {"cwd": "/repo/工作树", "on": "wsl", "role": "browser-tab"}
        native = [{"id": "workspace", "tabs": [{
            "id": "t1", "name": "Renamed",
            "root": {"type": "row", "id": "t1", "children": [
                {"type": "block", "id": "p1", "content": {"mod": "git-graph", "props": context}},
            ]},
        }]}]
        with patch.object(launcher, "call") as call:
            launcher.open_tab("app", "wsl/workspace", context, native)
        self.assertEqual([event.args[2] for event in call.call_args_list], ["tab.select", "pane.focus"])
        self.assertEqual(call.call_args_list[0].args[-1], "wsl/t1")
        self.assertEqual(call.call_args_list[1].args[-1], "wsl/p1")
