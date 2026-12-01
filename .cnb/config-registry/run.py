"""Preview Config registry changes against one committed chezmoi snapshot."""

import argparse
import json
from pathlib import Path
import subprocess
import sys

from collections.abc import Callable
from typing import Any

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
    parser.add_argument("--ref", default="origin/main", help="Git ref to pin for this run")
    parser.add_argument("--classification", type=Path, help="JSON decisions keyed by target")
    args = parser.parse_args()

    def classify(_: Snapshot) -> dict[str, Any]:
        return json.loads(args.classification.read_text()) if args.classification else {}

    report = run_task(args.repo, args.ref, classify)
    print(json.dumps(report, indent=2, ensure_ascii=False))


if __name__ == "__main__":
    try:
        main()
    except (ValueError, OSError, subprocess.SubprocessError) as error:
        sys.exit(f"Config registry scan failed: {error}")
