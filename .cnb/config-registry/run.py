"""Preview Config registry changes against one committed chezmoi snapshot."""

import argparse
import json
from pathlib import Path
import subprocess
import sys

from preview import preview, scan


def main() -> None:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--repo", type=Path, default=Path.cwd())
    parser.add_argument("--ref", default="origin/main", help="Git ref to pin for this run")
    parser.add_argument("--classification", type=Path, help="JSON decisions keyed by target")
    args = parser.parse_args()

    snapshot = scan(args.repo, args.ref)
    decisions = json.loads(args.classification.read_text()) if args.classification else {}
    print(json.dumps(preview(snapshot, decisions).report, indent=2, ensure_ascii=False))


if __name__ == "__main__":
    try:
        main()
    except (ValueError, OSError, subprocess.SubprocessError) as error:
        sys.exit(f"Config registry scan failed: {error}")
