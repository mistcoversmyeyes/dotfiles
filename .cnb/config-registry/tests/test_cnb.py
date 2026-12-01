import json
from pathlib import Path
import re
import subprocess
import sys
import unittest

from test_preview import SnapshotFixture

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
from cnb import Cnb
from run import run_task


SLUG = "owner/dotfiles"
TARGET = ".config/btop/btop.conf"


class ApiFixture:
    def __init__(self):
        self.events = []
        self.pulls = []
        self.payload = None

    def __call__(self, method, path, payload=None):
        self.events.append((method, path))
        if path == "/-/build/start":
            if payload["event"] != "api_trigger_config_registry_classify" or payload["branch"] != "main":
                raise AssertionError("Expected isolated classification on main")
            self.payload = payload
            return {"sn": "child-1", "success": True}
        if path == "/-/build/status/child-1":
            return {
                "status": "success",
                "pipelinesStatus": {"pipe-0": {"id": "pipe-0", "stages": [
                    {"id": "stage-0", "name": "输出归类结果", "status": "success"},
                ]}},
            }
        if path == "/-/build/logs/stage/child-1/pipe-0/stage-0":
            tag = re.search(r"<config-registry-[0-9a-f]+>", self.payload["env"]["CONFIG_REGISTRY_PROMPT"]).group()
            candidates = json.loads(self.payload["env"]["CONFIG_REGISTRY_PROMPT"].split("\nINPUT:\n", 1)[1])["candidates"]
            decisions = {
                target: {"status": "skip", "reason": "Support asset."} for target in candidates
            }
            if TARGET in candidates:
                decisions[TARGET] = {
                    "status": "register", "name": "btop", "purpose": "btop settings",
                    "reason": "New tool.",
                }
            return {"status": "success", "content": [
                "agent log", tag, json.dumps(decisions), tag.replace("<", "</", 1), "done",
            ]}
        if path == "/user":
            return {"username": "maintenance-user"}
        if path.startswith("/-/pulls?"):
            return [pull.copy() for pull in self.pulls if pull["state"] == "open"]
        if path.startswith("/-/pulls/"):
            number = path.rsplit("/", 1)[-1]
            pull = next(pull for pull in self.pulls if pull["number"] == number)
            if method == "PATCH":
                pull.update(payload)
            return pull
        if path == "/-/pulls" and method == "POST":
            return self.create(payload)
        raise AssertionError((method, path))

    def create(self, payload):
        raise AssertionError("Unexpected PR creation")


class CnbRunTest(SnapshotFixture, unittest.TestCase):
    def setUp(self):
        super().setUp()
        self.write(".cnb/config-registry/rules.md", "Only managed configuration.")
        self.sha = self.commit("add rules")
        self.remote = self.root / "remote.git"
        subprocess.run(["git", "clone", "--bare", str(self.repo), str(self.remote)],
                       check=True, capture_output=True)
        self.api = ApiFixture()
        self.platform = Cnb(self.repo, SLUG, str(self.remote), self.api)

    def test_cnb_run_uses_readonly_classification_and_pushes_a_registry_only_proposal(self):
        def create(payload):
            self.assertEqual(payload["base"], "main")
            self.assertEqual(payload["head_repo"], SLUG)
            head = payload["head"]
            sha = self.remote_git("rev-parse", head)
            self.assertEqual(self.remote_git("rev-parse", head + "^"), self.sha)
            self.assertEqual(self.remote_git("diff", "--name-only", self.sha, head),
                             "dot_config/config-edit/registry.zsh")
            self.assertIn('btop "$HOME/.config/btop/btop.conf"',
                          self.remote_git("show", head + ":dot_config/config-edit/registry.zsh"))
            pull = {
                "number": "42", "state": "open", "body": payload["body"],
                "author": {"username": "maintenance-user"},
                "base": {"ref": "refs/heads/main", "repo": {"path": SLUG}},
                "head": {"ref": "refs/heads/" + head, "sha": sha, "repo": {"path": SLUG}},
            }
            self.api.pulls.append(pull)
            return pull

        self.api.create = create
        result = run_task(self.repo, "main", self.platform.classify, self.platform)
        self.assertEqual(self.api.payload["sha"], self.sha)
        self.assertEqual(result["pull_requests"]["created"], "42")
        # A similarly titled PR from an ordinary branch is not automation-owned.
        self.api.pulls.insert(0, {
            **self.api.pulls[0], "number": "41",
            "head": {**self.api.pulls[0]["head"], "ref": "refs/heads/manual-change"},
        })
        self.api.pulls.insert(1, {
            **self.api.pulls[1], "number": "40", "author": {"username": "human-reviewer"},
        })
        result = run_task(self.repo, "main", self.platform.classify, self.platform)
        self.assertEqual(result["pull_requests"], {"created": None, "reused": "42", "closed": []})
        self.assertEqual(self.api.events.count(("POST", "/-/pulls")), 1)

        registry = self.repo / "dot_config/config-edit/registry.zsh"
        registry.write_text(registry.read_text().replace(
            "\n)", '\n  btop "$HOME/.config/btop/btop.conf"\n)',
        ))
        self.commit("register btop independently")
        self.git("push", str(self.remote), "main")
        result = run_task(self.repo, "main", self.platform.classify, self.platform)
        self.assertEqual(result["pull_requests"], {"created": None, "reused": None, "closed": ["42"]})
        self.assertEqual(self.api.pulls[0]["state"], "open")
        self.assertEqual(self.api.pulls[1]["state"], "open")
        self.assertEqual(self.api.pulls[2]["state"], "closed")

    def test_cnb_run_fails_closed_when_main_moves(self):
        self.write("dot_config/next", "settings")
        self.commit("advance main")
        self.git("push", str(self.remote), "main")
        with self.assertRaisesRegex(RuntimeError, "main moved"):
            run_task(self.repo, self.sha, self.platform.classify, self.platform)
        self.assertNotIn(("POST", "/-/pulls"), self.api.events)

    def remote_git(self, *args):
        return subprocess.check_output(
            ["git", "--git-dir", str(self.remote), *args], text=True,
        ).strip()
