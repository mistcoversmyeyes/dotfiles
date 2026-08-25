#!/usr/bin/env python3
"""Exercise Herdr's completion listing in a clean interactive Zsh PTY."""

from __future__ import annotations

import fcntl
import os
import pty
import re
import select
import struct
import sys
import termios
import time
from pathlib import Path


ANSI_ESCAPE = re.compile(r"\x1b(?:\[[0-?]*[ -/]*[@-~]|\][^\x07]*(?:\x07|\x1b\\))")
CONTROL = re.compile(r"[\x00-\x08\x0b\x0c\x0e-\x1f\x7f]")
TIMEOUT_SECONDS = 8.0


def read_until(fd: int, marker: bytes, timeout: float = TIMEOUT_SECONDS) -> bytes:
    output = bytearray()
    deadline = time.monotonic() + timeout
    while marker not in output:
        remaining = deadline - time.monotonic()
        if remaining <= 0:
            raise AssertionError(
                f"timed out waiting for {marker!r}; output={bytes(output)!r}"
            )
        readable, _, _ = select.select([fd], [], [], remaining)
        if not readable:
            continue
        chunk = os.read(fd, 4096)
        if not chunk:
            raise AssertionError(
                f"PTY closed before {marker!r}; output={bytes(output)!r}"
            )
        output.extend(chunk)
    return bytes(output)


def separator_column(line: str, command: str) -> int:
    command_index = line.find(command)
    if command_index < 0:
        raise AssertionError(f"missing command {command!r} in line {line!r}")
    separator_index = line.find("--", command_index + len(command))
    if separator_index < 0:
        raise AssertionError(f"missing literal separator in line {line!r}")
    return separator_index


def render_listing(completion: Path, sentinel: str) -> tuple[int, int, str]:
    pid, fd = pty.fork()
    if pid == 0:
        os.execvp("zsh", ["zsh", "-f"])

    fcntl.ioctl(fd, termios.TIOCSWINSZ, struct.pack("HHHH", 40, 120, 0, 0))
    setup = f"""
unsetopt beep
setopt no_global_rcs
autoload -Uz compinit
compinit -D
zstyle ':completion:*' verbose yes
zstyle ':completion:*' list-grouped yes
zstyle ':completion:*' list-colors ''
zstyle ':completion:*' list-separator ' -- '
source {str(completion)!r}
_herdr_native_commands() {{
    local commands; commands=(
        {sentinel + ':Native sentinel command'!r}
    )
    _describe -t commands 'herdr commands' commands "$@"
}}
PS1='HERDR_TEST_READY> '
RPS1=
print -r -- HERDR_TEST_SETUP_DONE
"""

    try:
        os.write(fd, setup.encode())
        read_until(fd, b"HERDR_TEST_SETUP_DONE")
        read_until(fd, b"HERDR_TEST_READY> ")
        os.write(fd, b"herdr \t")
        output = read_until(fd, b"Native sentinel command")
        while select.select([fd], [], [], 0.1)[0]:
            output += os.read(fd, 4096)
    finally:
        try:
            os.write(fd, b"\x03exit\n")
        except OSError:
            pass
        os.close(fd)
        os.waitpid(pid, 0)

    text = output.decode("utf-8", errors="replace").replace("\r", "")
    text = ANSI_ESCAPE.sub("", text)
    text = CONTROL.sub("", text)
    lines = text.splitlines()
    sentinel_lines = [line for line in lines if sentinel in line and "--" in line]
    open_lines = [
        line
        for line in lines
        if re.search(r"(^|\s)open\s+--\s+Open a project", line)
    ]
    if len(sentinel_lines) != 1 or len(open_lines) != 1:
        raise AssertionError(
            "expected exactly one sentinel and open listing line; "
            f"sentinel={sentinel_lines!r}, open={open_lines!r}, output={text!r}"
        )

    return (
        separator_column(sentinel_lines[0], sentinel),
        separator_column(open_lines[0], "open"),
        text,
    )


def main() -> int:
    repo_root = Path(__file__).resolve().parent.parent
    completion = repo_root / "dot_oh-my-zsh/custom/completions/_herdr"
    evidence: list[str] = []
    columns: list[int] = []
    for sentinel in ("sentinelmedium", "sentinelextraordinarilylong"):
        native_column, open_column, _ = render_listing(completion, sentinel)
        evidence.append(
            f"sentinel={sentinel} native_column={native_column} "
            f"open_column={open_column}"
        )
        if native_column != open_column:
            raise AssertionError(
                f"completion separators misaligned: {evidence[-1]}"
            )
        columns.append(native_column)

    if columns[0] == columns[1]:
        raise AssertionError(
            f"completion alignment did not respond to sentinel width: {columns!r}"
        )

    print("\n".join(evidence))
    print("HERDR_ZSH_COMPLETION_ALIGNMENT_TESTS_OK")
    return 0


if __name__ == "__main__":
    try:
        raise SystemExit(main())
    except AssertionError as error:
        print(f"FAIL: {error}", file=sys.stderr)
        raise SystemExit(1)
