import importlib.util
import json
import os
from pathlib import Path
import subprocess
import tempfile
import unittest

MODULE = Path(__file__).resolve().parents[1] / "scripts/cnb_snapshot_backup.py"
spec = importlib.util.spec_from_file_location("cnb_snapshot_backup", MODULE)
m = importlib.util.module_from_spec(spec)
spec.loader.exec_module(m)


class BackupTests(unittest.TestCase):
    def setUp(self):
        self.tmp = tempfile.TemporaryDirectory()
        self.addCleanup(self.tmp.cleanup)
        self.root = Path(self.tmp.name)
        self.repo = self.root / "source"
        self.env = dict(os.environ, GIT_CONFIG_NOSYSTEM="1", GIT_CONFIG_GLOBAL="/dev/null", GIT_OPTIONAL_LOCKS="0")
        self.g("init", "-b", "main", self.repo, cwd=self.root)
        self.g("config", "user.name", "Probe")
        self.g("config", "user.email", "probe@example.invalid")
        self.g("config", "commit.gpgsign", "false")
        (self.repo / "file").write_text("base\n")
        self.g("add", "file")
        self.g("commit", "-m", "base")
        self.base = self.g("rev-parse", "HEAD")

    def g(self, *args, cwd=None):
        return subprocess.run(["git", "-C", str(cwd or self.repo), *map(str, args)], env=self.env, check=True, text=True, stdout=subprocess.PIPE, stderr=subprocess.PIPE).stdout.strip()

    def entry(self, remote="origin"):
        self.g("remote", "add", remote, "git@github.com:mistcoversmyeyes/demo.git")
        self.g("update-ref", "refs/remotes/" + remote + "/main", self.base)
        self.g("symbolic-ref", "refs/remotes/" + remote + "/HEAD", "refs/remotes/" + remote + "/main")
        return m.inspect_repository(str(self.repo))

    def test_identity_requires_real_github_host(self):
        self.assertEqual(m.github_identity("git@github.com:mistcoversmyeyes/demo.git"), ("mistcoversmyeyes", "demo"))
        self.assertEqual(m.github_identity("https://github.com/LearningOS/2025s-rcore-mistcoversmyeyes.git"), ("LearningOS", "2025s-rcore-mistcoversmyeyes"))
        self.assertIsNone(m.github_identity("https://github.com.evil.invalid/mistcoversmyeyes/demo"))
        self.assertIsNone(m.github_identity("https://example.invalid/github/mistcoversmyeyes"))

    def test_snapshots_exclude_local_ahead_tag_and_symbolic_head(self):
        self.entry()
        self.g("tag", "v1.0.0")
        (self.repo / "file").write_text("local only\n")
        self.g("commit", "-am", "local only")
        entry = m.inspect_repository(str(self.repo))
        self.assertEqual(entry["heads"], {"main": self.base})
        self.assertNotEqual(entry["heads"]["main"], self.g("rev-parse", "HEAD"))

    def test_missing_snapshot_does_not_use_local_branch(self):
        self.g("remote", "add", "origin", "git@github.com:mistcoversmyeyes/demo.git")
        self.assertEqual(m.inspect_repository(str(self.repo))["heads"], {})

    def test_push_only_snapshot_never_local_ahead_or_tag(self):
        self.entry()
        self.g("tag", "v1.0.0")
        (self.repo / "file").write_text("local only\n")
        self.g("commit", "-am", "local only")
        bare = self.root / "target.git"
        self.g("init", "--bare", bare, cwd=self.root)
        result = m.push_snapshots(str(self.repo), str(bare), {"main": self.base})
        self.assertTrue(result["ok"], result)
        refs = self.g("--git-dir", bare, "for-each-ref", "--format=%(refname) %(objectname)", cwd=self.root)
        self.assertEqual(refs, "refs/heads/main " + self.base)

    def test_non_fast_forward_is_not_overwritten(self):
        (self.repo / "file").write_text("ahead\n")
        self.g("commit", "-am", "ahead")
        ahead = self.g("rev-parse", "HEAD")
        bare = self.root / "target.git"
        self.g("init", "--bare", bare, cwd=self.root)
        self.g("push", bare, "main")
        result = m.push_snapshots(str(self.repo), str(bare), {"main": self.base})
        self.assertFalse(result["ok"])
        self.assertEqual(self.g("--git-dir", bare, "rev-parse", "refs/heads/main", cwd=self.root), ahead)

    def test_configure_preserves_upstream_dirty_files_and_index(self):
        entry = self.entry("fork")
        self.g("remote", "add", "origin", "git@github.com:upstream-org/demo.git")
        self.g("update-ref", "refs/remotes/origin/main", self.base)
        self.g("branch", "upstream-reader")
        self.g("config", "branch.upstream-reader.remote", "origin")
        self.g("config", "branch.upstream-reader.merge", "refs/heads/main")
        self.g("config", "branch.main.remote", "fork")
        self.g("config", "branch.main.merge", "refs/heads/main")
        (self.repo / "file").write_text("staged\n")
        self.g("add", "file")
        (self.repo / "file").write_text("unstaged\n")
        before = (self.repo / ".git/index").read_bytes()
        evidence = self.root / "evidence"
        result = m.configure_remotes(entry, {"main": self.base}, evidence)
        self.assertTrue(result["ok"], result)
        self.assertEqual(self.g("config", "--get", "remote.origin.url"), "work:mistcoversmyeyes/demo.git")
        self.assertEqual(self.g("config", "--get", "remote.github.url"), "github:mistcoversmyeyes/demo.git")
        self.assertEqual(self.g("config", "--get", "remote.cnb.url"), "cnb:mistcoversmyeys/demo.git")
        self.assertEqual(self.g("config", "--get", "remote.upstream.url"), "git@github.com:upstream-org/demo.git")
        self.assertEqual(self.g("config", "--get", "branch.main.remote"), "origin")
        self.assertEqual(self.g("config", "--get", "branch.upstream-reader.remote"), "upstream")
        self.assertEqual(self.g("rev-parse", "refs/remotes/origin/main"), self.base)
        self.assertEqual((self.repo / ".git/index").read_bytes(), before)
        self.assertEqual((self.repo / "file").read_text(), "unstaged\n")

    def test_report_drops_secret_and_match_fields(self):
        raw = [{"RuleID": "generic-api-key", "File": "old/config", "StartLine": 2, "Secret": "DO_NOT_KEEP", "Match": "DO_NOT_KEEP", "Commit": "abc"}]
        clean = m.sanitize_findings(raw)
        self.assertNotIn("DO_NOT_KEEP", json.dumps(clean))
        self.assertEqual(clean[0]["rule"], "generic-api-key")
        self.assertEqual(clean[0]["file"], "old/config")

    def test_clean_history_scans_all_reachable_objects(self):
        entry = self.entry()
        scanner = "/home/yuming/.local/share/chezmoi/.git/recovery/cnb-batch-20261024/tools/gitleaks-8.30.1/gitleaks"
        result = m.scan_history(entry, scanner, self.root / "scan")
        self.assertEqual(result["status"], "clean", result)
        self.assertGreaterEqual(result["objects_scanned"], 2)

    def test_secret_deleted_before_tip_still_pauses_history(self):
        import hashlib
        self.entry()
        value = hashlib.sha256(b"offline test fixture, never a live credential").hexdigest()
        (self.repo / "config").write_text('api_key = "' + value + '"\n')
        self.g("add", "config")
        self.g("commit", "-m", "old config")
        self.g("rm", "config")
        self.g("commit", "-m", "remove config")
        self.g("update-ref", "refs/remotes/origin/main", self.g("rev-parse", "HEAD"))
        scanner = "/home/yuming/.local/share/chezmoi/.git/recovery/cnb-batch-20261024/tools/gitleaks-8.30.1/gitleaks"
        result = m.scan_history(m.inspect_repository(str(self.repo)), scanner, self.root / "scan")
        self.assertEqual(result["status"], "sensitive", result)
        self.assertTrue(result["findings"])
        self.assertNotIn(value, json.dumps(result))

    def test_mirror_and_custom_push_refspec_pause_before_mutation(self):
        entry = self.entry()
        for key, value in [("remote.origin.mirror", "true"), ("remote.origin.push", "refs/*:refs/*")]:
            with self.subTest(key=key):
                self.g("config", key, value)
                before = (self.repo / ".git/config").read_bytes()
                with self.assertRaises(ValueError):
                    m.configure_remotes(entry, entry["heads"], self.root / "evidence")
                self.assertEqual(before, (self.repo / ".git/config").read_bytes())
                self.g("config", "--unset-all", key)

    def test_local_push_override_is_removed_instead_of_retaining_both(self):
        entry = self.entry()
        self.g("config", "remote.pushDefault", "both")
        self.g("config", "branch.main.pushRemote", "github")
        m.configure_remotes(entry, entry["heads"], self.root / "evidence")
        for key in ("remote.pushDefault", "branch.main.pushRemote"):
            p = subprocess.run(["git", "-C", str(self.repo), "config", "--local", "--get", key], capture_output=True)
            self.assertEqual(p.returncode, 1)

    def test_non_fast_forward_preflight_rejects_all_before_any_push(self):
        entry = self.entry()
        (self.repo / "file").write_text("ahead\n")
        self.g("commit", "-am", "ahead")
        ahead = self.g("rev-parse", "HEAD")
        with self.assertRaises(ValueError):
            m.validate_existing_heads(entry, {"main": ahead})
        m.validate_existing_heads(entry, {"main": self.base, "preserve-extra": ahead})

    def test_sensitive_repository_never_reaches_api_or_changes_config(self):
        import hashlib
        self.entry()
        value = hashlib.sha256(b"offline runner gate fixture").hexdigest()
        (self.repo / "config").write_text('api_key = "' + value + '"\n')
        self.g("add", "config")
        self.g("commit", "-m", "config")
        self.g("update-ref", "refs/remotes/origin/main", self.g("rev-parse", "HEAD"))
        before = (self.repo / ".git/config").read_bytes()
        class ForbiddenApi:
            def repository(self, target):
                raise AssertionError("API called before sensitive gate")
        scanner = "/home/yuming/.local/share/chezmoi/.git/recovery/cnb-batch-20261024/tools/gitleaks-8.30.1/gitleaks"
        result = m.run_repository(m.inspect_repository(str(self.repo)), ForbiddenApi(), scanner, self.root / "run")
        self.assertEqual(result["status"], "sensitive")
        self.assertEqual(before, (self.repo / ".git/config").read_bytes())
        self.assertNotIn(value, (self.root / "run/result.json").read_text())

    def test_native_alias_probe_uses_effective_repository_url_rules(self):
        self.g("config", "url.https://cnb.cool/mistcoversmyeys/.insteadOf", "work:mistcoversmyeyes/")
        for push in (False, True):
            self.assertEqual(m.resolve_alias(str(self.repo), "work:mistcoversmyeyes/demo.git", push), ["https://cnb.cool/mistcoversmyeys/demo.git"])

    def test_replace_cannot_hide_secret_from_full_object_scan(self):
        import hashlib
        self.entry()
        secret = hashlib.sha256(b"offline replace fixture").hexdigest()
        (self.repo / "config").write_text('api_key = "' + secret + '"\n')
        self.g("add", "config")
        self.g("commit", "-m", "original")
        original = self.g("rev-parse", "HEAD:config")
        (self.repo / "benign").write_text("harmless\n")
        benign = self.g("hash-object", "-w", "benign")
        self.g("replace", original, benign)
        self.g("update-ref", "refs/remotes/origin/main", self.g("rev-parse", "HEAD"))
        scanner = "/home/yuming/.local/share/chezmoi/.git/recovery/cnb-batch-20261024/tools/gitleaks-8.30.1/gitleaks"
        result = m.scan_history(m.inspect_repository(str(self.repo)), scanner, self.root / "scan")
        self.assertEqual(result["status"], "sensitive", result)
        self.assertNotIn(secret, json.dumps(result))

    def test_legacy_grafts_pause_instead_of_hiding_ancestors(self):
        entry = self.entry()
        (self.repo / ".git/info/grafts").write_text(self.base + "\n")
        scanner = "/home/yuming/.local/share/chezmoi/.git/recovery/cnb-batch-20261024/tools/gitleaks-8.30.1/gitleaks"
        self.assertEqual(m.scan_history(entry, scanner, self.root / "scan")["status"], "legacy_grafts_require_review")

    def test_completed_resume_verifies_new_source_and_config(self):
        entry = self.entry()
        prior = {"status": "complete", "path": entry["path"], "target": entry["target"], "snapshots": entry["heads"], "verified_heads": entry["heads"]}
        # Even identical source tips must not hide an unmigrated/mutated origin route.
        class ForbiddenApi:
            pass
        result = m.verify_completed(entry, prior, ForbiddenApi(), self.root / "resume")
        self.assertEqual(result["status"], "paused")
        self.assertEqual(result["stage"], "resume_verification")

    def test_binary_private_key_container_path_cannot_hide_behind_blob_hash(self):
        self.entry()
        (self.repo / "ordinary.bin").write_bytes(b"\x00offline binary fixture\x01")
        self.g("add", "ordinary.bin")
        self.g("commit", "-m", "binary")
        # Identical blob with a second historically significant path.
        (self.repo / "cert.p12").write_bytes((self.repo / "ordinary.bin").read_bytes())
        self.g("add", "cert.p12")
        self.g("commit", "-m", "private container name")
        self.g("rm", "cert.p12")
        self.g("commit", "-m", "removed from tip")
        self.g("update-ref", "refs/remotes/origin/main", self.g("rev-parse", "HEAD"))
        scanner = "/home/yuming/.local/share/chezmoi/.git/recovery/cnb-batch-20261024/tools/gitleaks-8.30.1/gitleaks"
        result = m.scan_history(m.inspect_repository(str(self.repo)), scanner, self.root / "scan")
        self.assertEqual(result["status"], "sensitive", result)
        self.assertTrue(any(x["rule"] == "pkcs12-file" for x in result["findings"]))

    def test_live_destination_guard_rejects_other_platform_or_namespace(self):
        m.validate_cnb_url("https://cnb.cool/mistcoversmyeys/demo.git", "mistcoversmyeys/demo")
        for url in ["https://github.com/mistcoversmyeyes/demo", "https://cnb.cool.evil.invalid/mistcoversmyeys/demo", "https://cnb.cool/other/demo", "https://cnb.cool/mistcoversmyeys/demo?token=bad"]:
            with self.subTest(url=url), self.assertRaises(ValueError):
                m.validate_cnb_url(url, "mistcoversmyeys/demo")


if __name__ == "__main__":
    unittest.main()
