"""Reconcile the current proposal with pending automation-owned pull requests."""

from dataclasses import dataclass
from html import escape
from typing import Protocol

from preview import Mapping, Proposal, Snapshot, includes


@dataclass(frozen=True)
class Pull:
    number: str
    mappings: tuple[Mapping, ...]
    replaces: tuple[str, ...] = ()


class Platform(Protocol):
    def open_pulls(self) -> list[Pull]: ...
    def create(
        self, snapshot: Snapshot, proposal: Proposal, body: str, replaces: tuple[str, ...]
    ) -> Pull: ...
    def close(self, pull: Pull, commit: str) -> None: ...


def plain(text: str) -> str:
    return escape(" ".join(text.split())).replace("@", "&#64;").replace("`", "&#96;")


def description(snapshot: Snapshot, proposal: Proposal, replaced: tuple[str, ...]) -> str:
    lines = [f"扫描提交：`{snapshot.commit}`", "", "## 建议登记", ""]
    for mapping in proposal.mappings:
        lines.append(f"- `{plain(mapping.name)}` → `{plain(mapping.target)}`")
    findings = [item for item in proposal.report["findings"] if item["status"] == "register"]
    for finding in findings:
        lines.extend([
            "",
            f"- `{plain(finding['target'])}` · {plain(finding['purpose'])}。"
            f"{plain(finding['reason'])}",
        ])
        if finding["alternatives"]:
            choices = ", ".join(f"`{plain(name)}`" for name in finding["alternatives"])
            lines.append(f"  其他可能入口：{choices}。")
    if replaced:
        lines.extend(["", "替代待审提案 " + ", ".join(f"#{number}" for number in replaced) + "。"])
    return "\n".join(lines)


def reconcile(snapshot: Snapshot, proposal: Proposal, platform: Platform) -> dict[str, object]:
    open_pulls = platform.open_pulls()
    obsolete = []
    replaceable = []
    for pull in open_pulls:
        targets = {
            path for path in snapshot.managed
            if any(includes(mapping.target, path) for mapping in pull.mappings)
        }
        outstanding = {path for path in targets if not snapshot.covers(path) and not snapshot.ignores(path)}
        if not outstanding:
            obsolete.append(pull)
        elif all(any(includes(mapping.target, path) for mapping in proposal.mappings) for path in outstanding):
            replaceable.append(pull)

    matching = next((item for item in open_pulls if item.mappings == proposal.mappings), None)
    created = None
    close = obsolete
    if matching:
        # Recover a run that created the replacement but failed before closing its predecessors.
        close += [
            item for item in replaceable
            if item != matching and (item.number in matching.replaces or item.mappings == matching.mappings)
        ]
    elif proposal.mappings:
        close += replaceable
        prior = tuple(item.number for item in close)
        body = description(snapshot, proposal, prior)
        created = platform.create(snapshot, proposal, body, prior)

    for pull in close:
        platform.close(pull, snapshot.commit)
    return {
        "created": created.number if created else None,
        "reused": matching.number if matching else None,
        "closed": [item.number for item in close],
    }
