import json
from pathlib import Path
import subprocess
import sys
import tempfile
import unittest


ENTRY = Path(__file__).resolve().parents[1] / "run.py"
REGISTRY = "dot_config/config-edit/registry.zsh"


class SnapshotFixture:
    def setUp(self):
        workspace = tempfile.TemporaryDirectory()
        self.addCleanup(workspace.cleanup)
        self.root = Path(workspace.name)
        self.repo = self.root / "repository"
        self.repo.mkdir()
        self.git("init", "--initial-branch=main")
        self.write(REGISTRY, """# Keep the maintainer's comments
typeset -ga _config_edit_entries=(
  git "$HOME/.gitconfig"
  git "$HOME/.config/git/"
  zsh "$ZSH_CUSTOM/config/config.zsh"
  stale "$HOME/.old"
)
""")
        self.write(".chezmoiignore", "excluded\n")
        self.write(".cnb/config-registry/ignore.txt", "# Maintainer decisions\n.config/hold/\n")
        self.write("dot_gitconfig", "git settings\n")
        self.write("dot_config/git/nested/ignore", "git ignore\n")
        self.write("dot_oh-my-zsh/custom/config/config.zsh", "config\n")
        self.write("excluded", "chezmoi excluded\n")
        self.write("dot_config/hold/ignored", "registry excluded\n")
        self.write("dot_config/btop/btop.conf", "btop settings\n")
        self.sha = self.commit("fixture")

    def write(self, path, text):
        target = self.repo / path
        target.parent.mkdir(parents=True, exist_ok=True)
        target.write_text(text)

    def git(self, *args):
        return subprocess.check_output(
            ["git", "-C", str(self.repo), *args], stderr=subprocess.PIPE, text=True
        ).strip()

    def commit(self, subject):
        self.git("add", ".")
        self.git("-c", "user.name=Test", "-c", "user.email=test@example.invalid",
                 "-c", "commit.gpgsign=false", "commit", "-m", subject)
        return self.git("rev-parse", "HEAD")

    def run_preview(self, decisions=None, expected=0):
        args = [sys.executable, str(ENTRY), "--repo", str(self.repo), "--ref", self.sha]
        if decisions is not None:
            file = self.root / "classifications.json"
            file.write_text(json.dumps(decisions))
            args += ["--classification", str(file)]
        result = subprocess.run(args, text=True, capture_output=True)
        self.assertEqual(result.returncode, expected, result.stderr)
        return json.loads(result.stdout) if expected == 0 else result.stderr

class PreviewTest(SnapshotFixture, unittest.TestCase):
    def test_preview_reports_current_snapshot_and_adds_only_the_confirmed_gap(self):
        self.write("dot_config/uncommitted", "working tree changes are irrelevant\n")
        decisions = {
            ".config/btop/btop.conf": {
                "status": "register", "name": "btop", "purpose": "btop settings",
                "reason": "New tool with no existing registration.",
            }
        }
        result = self.run_preview(decisions)
        self.assertEqual(self.run_preview(decisions), result)
        self.assertEqual(result["commit"], self.sha)
        self.assertEqual(result["candidates"], [
            {"target": ".config/btop/btop.conf", "source": "dot_config/btop/btop.conf"},
            {"target": ".config/config-edit/registry.zsh", "source": REGISTRY},
        ])
        self.assertEqual(result["stale"], [{"name": "stale", "target": ".old"}])
        self.assertEqual(result["ignored"], [".config/hold/ignored"])
        self.assertEqual(result["mappings"], [{"name": "btop", "target": ".config/btop/btop.conf"}])
        self.assertIn('+  btop "$HOME/.config/btop/btop.conf"', result["diff"])
        self.assertNotIn("-  ", result["diff"])
        self.assertEqual(self.git("status", "--porcelain"), "?? dot_config/uncommitted")


    def test_directory_suggestion_requires_every_managed_file_to_share_the_purpose(self):
        self.write("dot_config/btop/themes/dark", "btop theme")
        self.write("dot_config/editor/extra.toml", "settings")
        self.write("dot_config/editor/generated.lock", "lock")
        self.sha = self.commit("add pure and mixed directories")
        decisions = {
            ".config/btop/btop.conf": {
                "status": "register", "name": "btop", "directory": ".config/btop/",
                "purpose": "btop settings", "reason": "New configuration family.",
            },
            ".config/btop/themes/dark": {
                "status": "register", "name": "btop", "directory": ".config/btop/",
                "purpose": "btop theme", "reason": "Part of btop configuration.",
            },
            ".config/editor/extra.toml": {
                "status": "register", "name": "git", "directory": ".config/editor/",
                "purpose": "Git editor behavior", "reason": "Its main purpose is Git integration.",
                "alternatives": ["editor"],
            },
            ".config/editor/generated.lock": {"status": "skip", "reason": "Generated lock."},
        }
        result = self.run_preview(decisions)
        self.assertEqual(result["mappings"], [
            {"name": "btop", "target": ".config/btop/"},
            {"name": "git", "target": ".config/editor/extra.toml"},
        ])
        finding = next(item for item in result["findings"] if item.get("name") == "git")
        self.assertEqual(finding["alternatives"], ["editor"])
        self.assertIn("Git integration", finding["reason"])
        self.assertTrue(any(item["status"] == "uncertain" for item in result["findings"]))

    def test_patch_preserves_registry_line_endings_and_accepts_unicode_in_paths(self):
        registry = self.repo / REGISTRY
        contents = registry.read_bytes().replace(b"\n", b"\r\n")
        registry.write_bytes(contents)
        filename = "extra\u2028file.conf"
        self.write("dot_config/btop/" + filename, "settings")
        self.sha = self.commit("fixture with CRLF and a Unicode filename")
        target = ".config/btop/" + filename
        result = self.run_preview({
            target: {"status": "register", "name": "btop", "purpose": "btop", "reason": "Settings."}
        })
        patch = self.root / "proposal.diff"
        patch.write_text(result["diff"])
        self.git("apply", str(patch))
        expected = contents.replace(
            b")\r\n", f'  btop "$HOME/{target}"\r\n)\r\n'.encode(),
        )
        self.assertEqual(registry.read_bytes(), expected)
        self.sha = self.commit("apply proposed mapping")
        self.assertFalse(any(item["target"] == target for item in self.run_preview()["candidates"]))

    def test_registry_uses_canonical_xdg_and_zsh_paths_and_unicode_names(self):
        registry = self.repo / REGISTRY
        registry.write_text(registry.read_text().replace(
            "\n)", '\n  工具 "$XDG_CONFIG_HOME/btop/btop.conf"\n)',
        ))
        self.sha = self.commit("register XDG target")
        result = self.run_preview()
        self.assertEqual(result["candidates"], [
            {"target": ".config/config-edit/registry.zsh", "source": REGISTRY},
        ])

    def test_empty_and_invalid_decisions(self):
        self.assertEqual(self.run_preview()["diff"], "")
        self.assertIn("pinned candidate list", self.run_preview({
            ".gitconfig": {"status": "register"}
        }, expected=1))


if __name__ == "__main__":
    unittest.main()
