"""Inventory first-party chezmoi targets and validate proposed registry additions."""

from dataclasses import dataclass
import difflib
import io
import json
from pathlib import Path, PurePosixPath
import re
import subprocess
import tarfile
import tempfile
from typing import Any


REGISTRY = "dot_config/config-edit/registry.zsh"
TARGET_REGISTRY = ".config/config-edit/registry.zsh"
POLICY = ".cnb/config-registry"
TOOL = re.compile(r"\w[\w.+-]*")
ROOTS = {
    "$HOME": "",
    "$ZSH": ".oh-my-zsh/",
    "$ZSH_CUSTOM": ".oh-my-zsh/custom/",
    "$XDG_CONFIG_HOME": ".config/",
}
ENTRY = re.compile(
    r'\s*([^\s]+)\s+"(\$(?:HOME|ZSH|ZSH_CUSTOM|XDG_CONFIG_HOME))\/((?:\\["$`\\]|[^"\\$`])*)"\s*(?:#.*)?'
)


@dataclass(frozen=True, order=True)
class Mapping:
    name: str
    target: str


@dataclass
class Snapshot:
    commit: str
    managed: dict[str, str]
    registry: str
    mappings: list[Mapping]
    insertion: int
    ignore: list[str]
    rules: str

    @property
    def candidates(self) -> dict[str, str]:
        return {
            target: source for target, source in self.managed.items()
            if not self.ignores(target) and not self.covers(target)
        }

    def covers(self, target: str) -> bool:
        return any(includes(mapping.target, target) for mapping in self.mappings)

    def ignores(self, target: str) -> bool:
        return any(includes(pattern, target) for pattern in self.ignore)


@dataclass
class Proposal:
    report: dict[str, Any]
    registry: str
    mappings: tuple[Mapping, ...]


def git(repo: Path, *args: str) -> bytes:
    return subprocess.check_output(["git", "-C", str(repo), *args])


def includes(pattern: str, target: str) -> bool:
    return target.startswith(pattern) if pattern.endswith("/") else pattern == target


def target_path(value: str) -> str:
    path = value.removesuffix("/")
    if (
        not path or value.startswith("/") or ".." in PurePosixPath(path).parts
        or PurePosixPath(path).as_posix() != path or path == "."
        or any(ord(character) < 32 or ord(character) == 127 for character in value)
    ):
        raise ValueError(f"Expected a HOME-relative target path: {value!r}")
    return value


def registry_lines(registry: str) -> list[str]:
    return io.StringIO(registry, newline="\n").readlines()


def read_registry(registry: str) -> tuple[list[Mapping], int]:
    mappings = []
    opening = False
    insertion = None
    for index, line in enumerate(registry_lines(registry)):
        line = line.strip()
        if not line or line.startswith("#"):
            continue
        if not opening and line == "typeset -ga _config_edit_entries=(":
            opening = True
            continue
        if opening and insertion is None:
            if line == ")":
                insertion = index
                continue
            match = ENTRY.fullmatch(line)
            if match:
                name, root, encoded = match.groups()
                if name != "reload" and TOOL.fullmatch(name):
                    path = re.sub(r'\\(["$`\\])', r'\1', encoded)
                    mappings.append(Mapping(name, target_path(ROOTS[root] + path)))
                    continue
        raise ValueError(f"Unsupported registry syntax at line {index + 1}")
    if insertion is None:
        raise ValueError("Registry must declare the _config_edit_entries array")
    return mappings, insertion


def scan(repo: Path, ref: str) -> Snapshot:
    commit = git(repo, "rev-parse", "--verify", "--end-of-options", f"{ref}^{{commit}}").decode().strip()
    archive = git(repo, "archive", commit, "--", ".", ":(exclude,glob)**/.chezmoiexternal*")
    with tempfile.TemporaryDirectory(prefix="config-registry-") as temp:
        root = Path(temp)
        source = root / "source"
        with tarfile.open(fileobj=io.BytesIO(archive)) as tar:
            tar.extractall(source, filter="data")
        (root / "destination").mkdir()
        (root / "empty.toml").touch()
        results = json.loads(subprocess.check_output([
            "chezmoi", "--source", str(source), "--destination", str(root / "destination"),
            "--config", str(root / "empty.toml"), "--cache", str(root / "cache"),
            "--persistent-state", str(root / "state"), "--refresh-externals=never",
            "managed", "--include=files,symlinks", "--path-style=all", "--format=json",
        ], cwd=root))
        managed = {target_path(path): info["sourceRelative"] for path, info in sorted(results.items())}
        if managed.get(TARGET_REGISTRY) != REGISTRY:
            raise ValueError("Pinned snapshot must contain the managed registry")
        registry_path = source / REGISTRY
        if registry_path.is_symlink() or not registry_path.is_file():
            raise ValueError("Pinned registry source must be a regular file")
        registry = registry_path.read_bytes().decode()
        mappings, insertion = read_registry(registry)
        ignore_path = source / POLICY / "ignore.txt"
        ignore = []
        if ignore_path.is_file():
            for line in ignore_path.read_text().splitlines():
                entry = line.strip()
                if entry and not entry.startswith("#"):
                    ignore.append(target_path(entry))
        rules_path = source / POLICY / "rules.md"
        rules = rules_path.read_text() if rules_path.is_file() else ""
    return Snapshot(commit, managed, registry, mappings, insertion, ignore, rules)


def mapping_data(mapping: Mapping) -> dict[str, str]:
    return {"name": mapping.name, "target": mapping.target}


def render_registry(snapshot: Snapshot, mappings: tuple[Mapping, ...]) -> str:
    if not mappings:
        return snapshot.registry
    lines = registry_lines(snapshot.registry)
    newline = "\r\n" if lines[snapshot.insertion - 1].endswith("\r\n") else "\n"
    added = []
    for mapping in mappings:
        quoted = re.sub(r'(["$`\\])', r'\\\1', mapping.target)
        added.append(f'  {mapping.name} "$HOME/{quoted}"{newline}')
    lines[snapshot.insertion:snapshot.insertion] = added
    return "".join(lines)


def preview(snapshot: Snapshot, decisions: dict[str, Any]) -> Proposal:
    candidates = snapshot.candidates
    if not isinstance(decisions, dict) or decisions.keys() - candidates.keys():
        raise ValueError("Classification must be keyed by targets from the pinned candidate list")
    confirmed = {}
    findings = []
    for target in candidates:
        decision = decisions.get(target, {"status": "uncertain", "reason": "Awaiting classification"})
        if not isinstance(decision, dict):
            raise ValueError(f"Invalid classification for {target}")
        status = decision.get("status")
        reason = decision.get("reason")
        if status not in ("register", "skip", "uncertain") or not isinstance(reason, str) or not reason.strip():
            raise ValueError(f"Invalid classification status or reason for {target}")
        finding = {"target": target, "status": status, "reason": reason}
        if status == "register":
            name, purpose = decision.get("name"), decision.get("purpose")
            alternatives = decision.get("alternatives", [])
            directory = decision.get("directory")
            if (
                not isinstance(name, str) or not TOOL.fullmatch(name) or name == "reload"
                or not isinstance(purpose, str) or not purpose.strip()
                or not isinstance(alternatives, list)
                or not all(isinstance(option, str) and TOOL.fullmatch(option) for option in alternatives)
                or (directory is not None and (
                    not isinstance(directory, str) or not target_path(directory).endswith("/")
                    or directory == target or not includes(directory, target)
                ))
            ):
                raise ValueError(f"Invalid proposed registration for {target}")
            confirmed[target] = (name, directory)
            finding.update(name=name, purpose=purpose, alternatives=alternatives)
        findings.append(finding)

    directories = {
        directory for name, directory in confirmed.values()
        if directory is not None and all(
            confirmed.get(path) == (name, directory)
            for path in snapshot.managed if includes(directory, path)
        )
    }
    mappings = tuple(sorted({
        Mapping(name, directory if directory in directories else target)
        for target, (name, directory) in confirmed.items()
    }))
    registry = render_registry(snapshot, mappings)
    report = {
        "commit": snapshot.commit,
        "candidates": [{"target": target, "source": source} for target, source in candidates.items()],
        "ignored": [target for target in snapshot.managed if snapshot.ignores(target)],
        "stale": [
            mapping_data(mapping) for mapping in snapshot.mappings
            if not any(includes(mapping.target, path) for path in snapshot.managed)
        ],
        "findings": findings,
        "mappings": [mapping_data(mapping) for mapping in mappings],
        "diff": "".join(difflib.unified_diff(
            registry_lines(snapshot.registry), registry_lines(registry),
            fromfile=f"a/{REGISTRY}", tofile=f"b/{REGISTRY}",
        )),
    }
    return Proposal(report, registry, mappings)
