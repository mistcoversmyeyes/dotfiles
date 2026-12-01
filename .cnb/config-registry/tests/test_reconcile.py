from pathlib import Path
import sys
import unittest

from test_preview import SnapshotFixture

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
from preview import Mapping
from reconcile import Pull
from run import run_task


BTOP_PATH = ".config/btop/btop.conf"
BTOP = Mapping("btop", BTOP_PATH)
OTHER = Mapping("other", ".config/other/config")


def classification(*mappings):
    return {
        mapping.target: {
            "name": mapping.name, "status": "register", "purpose": "Git integration",
            "reason": "Existing integration owns this configuration.", "alternatives": ["editor"],
        }
        for mapping in mappings
    }


class Platform:
    def __init__(self, pulls=(), fail_create=False):
        self.pulls = list(pulls)
        self.fail_create = fail_create
        self.events = []

    def open_pulls(self):
        return self.pulls[:]

    def create(self, snapshot, proposal, body, replaces):
        self.events.append(("create", snapshot.commit, proposal.mappings, body, replaces))
        if self.fail_create:
            raise RuntimeError("creation failed")
        self.pulls.append(Pull("21", proposal.mappings, replaces))
        return self.pulls[-1]

    def close(self, pull, commit):
        self.events.append(("close", pull.number, commit))
        self.pulls.remove(pull)


class ReconciliationTest(SnapshotFixture, unittest.TestCase):
    def run_round(self, decisions, platform):
        return run_task(self.repo, "main", lambda _: decisions, platform)

    def test_create_and_reuse_a_full_proposal_from_main(self):
        platform = Platform()
        result = self.run_round(classification(BTOP), platform)
        self.assertIn("+  btop", result["diff"])
        self.assertEqual(len(platform.events), 1)
        operation, sha, mappings, body, _ = platform.events[0]
        self.assertEqual((operation, sha, mappings), ("create", self.sha, (BTOP,)))
        self.assertIn("editor", body)
        self.assertIn("Existing integration owns", body)
        self.run_round(classification(BTOP), platform)
        self.assertEqual(len(platform.events), 1)

    def test_replaces_only_after_create_and_pins_latest_main(self):
        platform = Platform([Pull("17", (BTOP,))])
        self.write("dot_config/other/config", "new settings")
        latest = self.commit("add more managed configuration")
        self.run_round(classification(BTOP, OTHER), platform)
        self.assertEqual([item[0] for item in platform.events], ["create", "close"])
        self.assertEqual(platform.events[0][1:3], (latest, (BTOP, OTHER)))
        self.assertIn("#17", platform.events[0][3])
        self.assertEqual(platform.events[1], ("close", "17", latest))

    def test_failed_create_and_scan_preserve_open_pulls(self):
        self.write("dot_config/other/config", "new settings")
        self.commit("add more managed configuration")
        platform = Platform([Pull("17", (BTOP,))], fail_create=True)
        with self.assertRaisesRegex(RuntimeError, "creation failed"):
            self.run_round(classification(BTOP, OTHER), platform)
        self.assertEqual([item[0] for item in platform.events], ["create"])
        with self.assertRaises(ValueError):
            self.run_round({".gitconfig": {"status": "register"}}, platform)
        self.assertEqual(len(platform.events), 1)

    def test_obsolete_targets_close_and_uncertain_targets_are_preserved(self):
        platform = Platform([
            Pull("10", (Mapping("old", ".gone"), Mapping("git", ".gitconfig"),
                        Mapping("hold", ".config/hold/ignored"))),
            Pull("17", (BTOP,)),
        ])
        self.run_round({}, platform)
        self.assertEqual(platform.events, [("close", "10", self.sha)])
        self.assertEqual([pull.number for pull in platform.pulls], ["17"])

    def test_reuses_replacement_and_retries_linked_closures(self):
        self.write("dot_config/other/config", "new settings")
        self.commit("add other tool")
        platform = Platform([Pull("17", (BTOP,)), Pull("21", (BTOP, OTHER), ("17",))])
        self.run_round(classification(BTOP, OTHER), platform)
        self.assertEqual([item[:2] for item in platform.events], [("close", "17")])

    def test_uncertainty_preserves_affected_pull_when_other_candidates_are_confirmed(self):
        self.write("dot_config/other/config", "new settings")
        self.commit("add other tool")
        platform = Platform([Pull("17", (BTOP,))])
        self.run_round(classification(OTHER), platform)
        self.assertEqual([item[0] for item in platform.events], ["create"])
        self.assertEqual(platform.events[0][2], (OTHER,))
        self.assertEqual(platform.events[0][4], ())

    def test_new_proposal_cannot_displace_an_unresolved_target_it_does_not_cover(self):
        self.write("dot_config/other/config", "new settings")
        self.commit("add other tool")
        platform = Platform([Pull("17", (BTOP,))])
        decisions = classification(OTHER)
        decisions[BTOP.target] = {"status": "skip", "reason": "Looks like a support asset."}
        self.run_round(decisions, platform)
        self.assertEqual([item[0] for item in platform.events], ["create"])
        self.assertEqual(platform.events[0][4], ())

    def test_manually_closed_proposal_does_not_hide_new_run(self):
        platform = Platform()
        self.run_round(classification(BTOP), platform)
        platform.pulls.clear()
        self.run_round(classification(BTOP), platform)
        self.assertEqual([item[0] for item in platform.events], ["create", "create"])
