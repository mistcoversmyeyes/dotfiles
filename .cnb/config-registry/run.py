"""Preview or reconcile the Config registry against one committed chezmoi snapshot."""

import argparse
from collections.abc import Callable
import json
import os
from pathlib import Path
import subprocess
import sys
import tempfile
from typing import Any

from cnb import Cnb, api_client
from preview import Snapshot, preview, scan
from reconcile import Platform, reconcile


def run_task(
    repo: Path, ref: str, classify: Callable[[Snapshot], dict[str, Any]],
    platform: Platform | None = None,
) -> dict[str, Any]:
    snapshot = scan(repo, ref)
    proposal = preview(snapshot, classify(snapshot))
    if platform is not None:
        proposal.report["pull_requests"] = reconcile(snapshot, proposal, platform)
    return proposal.report


def main() -> None:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--repo", type=Path, default=Path.cwd())
    parser.add_argument("--ref", help="Preview ref to pin (default: origin/main)")
    parser.add_argument("--cnb", action="store_true", help="Run the CNB main workflow")
    parser.add_argument("--classification", type=Path, help="JSON decisions keyed by target")
    args = parser.parse_args()
    if args.cnb:
        if args.ref is not None or args.classification is not None:
            parser.error("--cnb pins remote main and runs CodeBuddy")
        run_cnb(args.repo)
        return

    def classify(_: Snapshot) -> dict[str, Any]:
        return json.loads(args.classification.read_text()) if args.classification else {}

    report = run_task(args.repo, args.ref or "origin/main", classify)
    print(json.dumps(report, indent=2, ensure_ascii=False))


def run_cnb(repo: Path) -> None:
    if os.environ.get("CNB") != "true" or os.environ.get("CNB_BRANCH") != "main":
        raise RuntimeError("Run the CNB workflow on the repository's main branch")
    slug, token = os.environ.get("CNB_REPO_SLUG"), os.environ.get("CNB_TOKEN")
    if not slug or not token:
        raise RuntimeError("CNB repository and pipeline token are required")
    request = api_client(slug, token)
    with tempfile.TemporaryDirectory(prefix="config-registry-auth-") as temp:
        askpass = Path(temp) / "askpass"
        askpass.write_text(
            '#!/bin/sh\ncase "$1" in\n'
            '*Username*) printf "%s\\n" cnb ;;\n'
            '*Password*) printf "%s\\n" "$CNB_TOKEN" ;;\n'
            '*) exit 1 ;;\nesac\n'
        )
        askpass.chmod(0o700)
        git_env = {
            **os.environ, "GIT_ASKPASS": str(askpass),
            "GIT_TERMINAL_PROMPT": "0", "LC_ALL": "C",
        }
        platform = Cnb(repo, slug, f"https://cnb.cool/{slug}.git", request, git_env=git_env)
        commit = platform.fetch_main()
        print(f"Scanning CNB main: {commit}", flush=True, file=sys.stderr)
        report = run_task(repo, commit, platform.classify, platform)
        print(json.dumps(report, indent=2, ensure_ascii=False))


if __name__ == "__main__":
    try:
        main()
    except (ValueError, OSError, RuntimeError, KeyError, TypeError, subprocess.SubprocessError) as error:
        sys.exit(f"Config registry scan failed: {error}")
