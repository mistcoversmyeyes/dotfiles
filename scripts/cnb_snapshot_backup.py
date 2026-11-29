#!/usr/bin/env python3
"""One-shot, evidence-backed backup of cached GitHub branch snapshots to CNB."""
import argparse
import hashlib
import json
import os
from pathlib import Path
import re
import shutil
import subprocess
import tempfile
import time
import urllib.error
import urllib.parse
import urllib.request

ORG = "mistcoversmyeys"


def git(path, *args, check=True, data=None, timeout=180):
    env = dict(os.environ, GIT_OPTIONAL_LOCKS="0", GIT_NO_LAZY_FETCH="1", GIT_NO_REPLACE_OBJECTS="1")
    p = subprocess.run(["git", "--no-optional-locks", "-c", "core.fsmonitor=false", "-C", str(path), *map(str, args)], input=data, text=True, encoding="utf-8", errors="surrogateescape", stdout=subprocess.PIPE, stderr=subprocess.PIPE, env=env, timeout=timeout)
    if check and p.returncode:
        raise RuntimeError("git_" + str(args[0]) + "_failed_" + str(p.returncode))
    return p


def output(path, *args):
    return git(path, *args).stdout.strip()


def save_json(path, data):
    path = Path(path)
    path.parent.mkdir(parents=True, exist_ok=True)
    os.chmod(path.parent, 0o700)
    temp = path.with_suffix(path.suffix + ".tmp")
    with temp.open("w", encoding="utf-8") as f:
        os.chmod(temp, 0o600)
        json.dump(data, f, ensure_ascii=True, indent=2)
        f.write("\n")
    temp.replace(path)


def github_identity(url):
    if "://" in url:
        try:
            u = urllib.parse.urlsplit(url)
            if u.hostname != "github.com" or u.scheme not in ("https", "ssh", "git") or u.query or u.fragment or u.password:
                return None
            path = u.path.strip("/")
        except ValueError:
            return None
    else:
        m = re.fullmatch(r"(?:git@)?github\.com:([^\s]+)", url)
        if not m:
            return None
        path = m.group(1).strip("/")
    path = path.removesuffix(".git")
    parts = path.split("/")
    if len(parts) != 2 or not all(re.fullmatch(r"[A-Za-z0-9_.-]+", p) and p not in (".", "..") for p in parts):
        return None
    if "mistcoversmyeyes" not in path.lower():
        return None
    return tuple(parts)


def validate_cnb_url(url, target):
    u = urllib.parse.urlsplit(url)
    if u.scheme != "https" or u.hostname != "cnb.cool" or u.port not in (None, 443) or u.username or u.password or u.query or u.fragment or u.path.strip("/").removesuffix(".git") != target:
        raise ValueError("destination_is_not_expected_cnb_repo")


def remote_urls(path, remote, push=False):
    p = git(path, "remote", "get-url", *(["--push"] if push else []), "--all", remote, check=False)
    return p.stdout.strip().splitlines() if p.returncode == 0 else []


def inspect_repository(path):
    names = output(path, "remote").splitlines()
    sources = {}
    for name in names:
        urls = remote_urls(path, name)
        ids = {github_identity(u) for u in urls}
        ids.discard(None)
        if ids:
            if len(ids) != 1 or len(urls) != 1:
                raise ValueError("ambiguous_source_urls")
            sources[name] = next(iter(ids))
    if not sources or len(set(sources.values())) != 1:
        raise ValueError("missing_or_multiple_github_identities")
    identity = next(iter(sources.values()))
    source = "github" if "github" in sources else ("origin" if "origin" in sources else next(iter(sources)))
    heads = {}
    for name in sources:
        prefix = "refs/remotes/" + name + "/"
        for line in git(path, "for-each-ref", "--format=%(refname)%09%(objectname)%09%(symref)", prefix).stdout.splitlines():
            ref, sha, sym = line.split("\t")
            if sym:
                continue
            branch = ref[len(prefix):]
            if branch in heads and heads[branch] != sha:
                raise ValueError("same_branch_different_cached_heads")
            heads[branch] = sha
    sym = git(path, "symbolic-ref", "--quiet", "refs/remotes/" + source + "/HEAD", check=False).stdout.strip()
    default = sym.removeprefix("refs/remotes/" + source + "/") if sym else None
    if default not in heads:
        default = "main" if "main" in heads else ("master" if "master" in heads else None)
    partial = git(path, "config", "--get-regexp", r"^remote\..*\.promisor$", check=False).stdout
    hook = output(path, "rev-parse", "--path-format=absolute", "--git-path", "hooks/pre-push")
    return {"path": str(path), "common_dir": os.path.realpath(output(path, "rev-parse", "--path-format=absolute", "--git-common-dir")), "owner": identity[0], "name": identity[1], "source": source, "sources": list(sources), "target": ORG + "/" + identity[1], "heads": heads, "default_branch": default, "shallow": output(path, "rev-parse", "--is-shallow-repository") == "true", "partial": bool(partial.strip()), "active_pre_push_hook": os.path.isfile(hook) and os.access(hook, os.X_OK)}


def sanitize_findings(items):
    return [{"rule": x.get("RuleID", "unknown"), "file": x.get("File", ""), "line": x.get("StartLine"), "commit": x.get("Commit", "")} for x in items]


def push_snapshots(path, destination, heads):
    refs = [sha + ":refs/heads/" + branch for branch, sha in sorted(heads.items())]
    if not refs:
        return {"ok": True, "pushed": 0}
    p = git(path, "-c", "push.followTags=false", "-c", "push.recurseSubmodules=no", "-c", "http.followRedirects=false", "push", "--porcelain", "--no-follow-tags", "--recurse-submodules=no", destination, *refs, check=False, timeout=1800)
    return {"ok": p.returncode == 0, "exit_code": p.returncode, "pushed": len(refs) if p.returncode == 0 else None}


def local_state(path):
    paths = {str(path)}
    listing = output(path, "worktree", "list", "--porcelain", "-z")
    for part in listing.split("\0"):
        if part.startswith("worktree ") and os.path.isdir(part[9:]):
            candidate = part[9:]
            top = git(candidate, "rev-parse", "--show-toplevel", check=False)
            if top.returncode == 0 and os.path.realpath(top.stdout.strip()) == os.path.realpath(candidate):
                paths.add(candidate)
    states = []
    for item in sorted(paths):
        index = Path(output(item, "rev-parse", "--path-format=absolute", "--git-path", "index"))
        states.append({"path": item, "index_sha256": hashlib.sha256(index.read_bytes()).hexdigest() if index.exists() else None, "status": output(item, "status", "--porcelain=v1", "--untracked-files=normal")})
    return {"worktrees": states, "local_heads": output(path, "for-each-ref", "--format=%(refname) %(objectname)", "refs/heads/")}


def migration_preflight(entry):
    path = entry["path"]
    names = output(path, "remote").splitlines()
    expected_github = (entry["owner"], entry["name"])
    if "github" in names and any(github_identity(u) != expected_github for u in remote_urls(path, "github")):
        raise ValueError("github_remote_name_conflict")
    if "cnb" in names:
        for u in remote_urls(path, "cnb") + remote_urls(path, "cnb", True):
            validate_cnb_url(u, entry["target"])
    if "origin" in names and "origin" not in entry["sources"]:
        urls = remote_urls(path, "origin")
        if len(urls) != 1:
            raise ValueError("origin_multiple_urls")
        u = urls[0]
        if u.startswith("https://cnb.cool/"):
            validate_cnb_url(u, entry["target"])
        else:
            destination = "upstream" if "github.com" in u else ("codeup" if "codeup.aliyun.com" in u else None)
            if not destination or destination in names:
                raise ValueError("old_origin_name_conflict")
    for name in set(entry["sources"]) | ({"origin", "github", "cnb"} & set(names)):
        for suffix in ("mirror", "push", "receivepack"):
            if git(path, "config", "--get-all", "remote." + name + "." + suffix, check=False).returncode == 0:
                raise ValueError("custom_remote_" + suffix + "_requires_review")
        fetch = git(path, "config", "--get-all", "remote." + name + ".fetch", check=False).stdout.splitlines()
        if fetch and fetch != ["+refs/heads/*:refs/remotes/" + name + "/*"]:
            raise ValueError("custom_fetch_refspec_requires_review")
    effective = git(path, "config", "--show-scope", "--get-regexp", r"^(remote\.pushdefault|branch\..*\.pushremote)$", check=False).stdout.splitlines()
    if any(row.split(None, 1)[0] != "local" for row in effective):
        raise ValueError("nonlocal_push_override_requires_review")
    overrides = git(path, "config", "--local", "--get-regexp", r"^(remote\.pushdefault|branch\..*\.pushremote)$", check=False).stdout.splitlines()
    for row in overrides:
        key, value = row.split(None, 1)
        if value not in set(entry["sources"]) | {"origin", "github", "cnb", "both"}:
            raise ValueError("custom_push_override_requires_review")
    return overrides


def configure_remotes(entry, cnb_heads, evidence):
    path = entry["path"]
    overrides = migration_preflight(entry)
    before = local_state(path)
    config = Path(entry["common_dir"]) / "config"
    evidence = Path(evidence)
    evidence.mkdir(parents=True, exist_ok=True)
    os.chmod(evidence, 0o700)
    if not (evidence / "config.before").exists():
        shutil.copyfile(config, evidence / "config.before")
        os.chmod(evidence / "config.before", 0o600)
    save_json(evidence / "local-state.before.json", before)
    save_json(evidence / "selected-source.json", entry)
    names = output(path, "remote").splitlines()
    source = entry["source"]
    if "origin" in names and "origin" not in entry["sources"]:
        current = remote_urls(path, "origin")[0]
        if not current.startswith("https://cnb.cool/"):
            dest = "upstream" if "github.com" in current else "codeup"
            git(path, "remote", "rename", "origin", dest)
    names = output(path, "remote").splitlines()
    if source != "github" and "github" not in names:
        git(path, "remote", "rename", source, "github")
    for name, url in {"origin": "work:" + entry["owner"] + "/" + entry["name"] + ".git", "github": "github:" + entry["owner"] + "/" + entry["name"] + ".git", "cnb": "cnb:" + entry["target"] + ".git"}.items():
        names = output(path, "remote").splitlines()
        if name not in names:
            git(path, "remote", "add", name, url)
        else:
            git(path, "config", "--local", "--replace-all", "remote." + name + ".url", url)
        git(path, "config", "--local", "--unset-all", "remote." + name + ".pushurl", check=False)
        git(path, "config", "--local", "remote." + name + ".fetch", "+refs/heads/*:refs/remotes/" + name + "/*")
    for name in ("origin", "cnb"):
        commands = "".join("update refs/remotes/" + name + "/" + branch + " " + sha + "\n" for branch, sha in cnb_heads.items())
        if commands:
            git(path, "update-ref", "--stdin", data=commands)
    for row in git(path, "config", "--local", "--get-regexp", r"^branch\..*\.remote$", check=False).stdout.splitlines():
        key, value = row.split(None, 1)
        if value in set(entry["sources"]) | {"github", "cnb"}:
            git(path, "config", "--local", key, "origin")
    for row in overrides:
        git(path, "config", "--local", "--unset-all", row.split(None, 1)[0], check=False)
    git(path, "config", "--local", "push.default", "current")
    git(path, "config", "--local", "push.followTags", "false")
    git(path, "config", "--local", "push.recurseSubmodules", "no")
    after = local_state(path)
    if before != after:
        raise RuntimeError("local_state_changed_during_config_migration")
    save_json(evidence / "local-state.after.json", after)
    return {"ok": True, "worktrees_verified": len(before["worktrees"]), "config_backup": str(evidence / "config.before")}


def scanner_command(scanner, mode, source, report, extra=()):
    env = dict(os.environ, GIT_OPTIONAL_LOCKS="0", GIT_NO_LAZY_FETCH="1", GIT_NO_REPLACE_OBJECTS="1")
    for key in list(env):
        if key.startswith("GITLEAKS_"):
            env.pop(key)
    config = str(Path(scanner).with_name("gitleaks.toml"))
    command = [scanner, mode, "--no-banner", "--no-color", "--redact=100", "--log-level=error", "--ignore-gitleaks-allow", "--gitleaks-ignore-path=/dev/null", "--config", config, "--report-format=json", "--report-path", str(report), *extra, str(source)]
    p = subprocess.run(command, stdout=subprocess.PIPE, stderr=subprocess.PIPE, env=env, timeout=3600)
    try:
        raw = json.loads(report.read_text()) if report.exists() else []
        findings = sanitize_findings(raw)
    finally:
        report.unlink(missing_ok=True)
    if p.returncode not in (0, 1) or (p.returncode == 1 and not findings):
        raise RuntimeError("gitleaks_failed_" + str(p.returncode))
    return findings


def scan_history(entry, scanner, evidence):
    path = entry["path"]
    evidence = Path(evidence)
    evidence.mkdir(parents=True, exist_ok=True)
    os.chmod(evidence, 0o700)
    grafts = Path(output(path, "rev-parse", "--path-format=absolute", "--git-path", "info/grafts"))
    if grafts.exists() and grafts.stat().st_size:
        return {"status": "legacy_grafts_require_review"}
    if not entry["heads"]:
        return {"status": "no_snapshots"}
    if entry["shallow"] or entry["partial"]:
        return {"status": "incomplete_history"}
    revs = "\n".join(set(entry["heads"].values())) + "\n"
    listing = git(path, "rev-list", "--objects", "--missing=print", "--stdin", data=revs).stdout.splitlines()
    if any(line.startswith("?") for line in listing):
        return {"status": "missing_objects"}
    paths = dict((line.split(" ", 1) + [""])[:2] for line in listing)
    checks = git(path, "cat-file", "--batch-check=%(objectname) %(objecttype) %(objectsize)", data="\n".join(paths) + "\n").stdout.splitlines()
    objects = []
    for line in checks:
        parts = line.split()
        if len(parts) != 3 or parts[1] == "missing":
            return {"status": "missing_objects"}
        if parts[1] in ("blob", "commit"):
            objects.append((parts[0], parts[1], int(parts[2])))
    log_opts = "--full-history -m --no-ext-diff --no-textconv " + " ".join(set(entry["heads"].values()))
    found = scanner_command(scanner, "git", path, evidence / "scan.raw.json", ("--log-opts=" + log_opts,))
    if found:
        result = {"status": "sensitive", "phase": "history_patches", "findings": found}
        save_json(evidence / "scan.json", result)
        return result
    # Raw history includes every add/modify path (including binary files and
    # same-blob renames). rev-list --objects supplies only one path per blob.
    raw_paths = git(path, "log", "--raw", "-z", "--no-abbrev", "--format=", "--root", "-m", "--full-history", "--no-renames", "--no-ext-diff", "--no-textconv", *set(entry["heads"].values()), timeout=3600).stdout.split("\0")
    historical_paths = {}
    i = 0
    while i < len(raw_paths):
        header = raw_paths[i].lstrip("\n")
        i += 1
        if not header:
            continue
        fields = header.split()
        if not header.startswith(":") or len(fields) != 5 or i >= len(raw_paths):
            raise RuntimeError("history_path_protocol_error")
        name = raw_paths[i]
        i += 1
        if Path(name).is_absolute() or any(part in (".", "..") for part in name.split("/")):
            return {"status": "unsafe_historical_path"}
        if fields[3] in paths:
            historical_paths.setdefault(fields[3], set()).add(name)
    scratch = Path(tempfile.mkdtemp(prefix="scan-objects-", dir=evidence))
    proc = subprocess.Popen(["git", "-C", path, "cat-file", "--batch"], stdin=subprocess.PIPE, stdout=subprocess.PIPE, stderr=subprocess.DEVNULL, env=dict(os.environ, GIT_NO_LAZY_FETCH="1", GIT_NO_REPLACE_OBJECTS="1", GIT_OPTIONAL_LOCKS="0"))
    scanned = 0
    batch_bytes = 0
    try:
        for oid, kind, size in objects:
            proc.stdin.write((oid + "\n").encode())
            proc.stdin.flush()
            header = proc.stdout.readline().decode().split()
            if len(header) != 3 or header[0] != oid or int(header[2]) != size:
                raise RuntimeError("object_batch_protocol_error")
            target = scratch / oid
            prefix = b""
            with target.open("wb") as f:
                os.chmod(target, 0o600)
                remaining = size
                while remaining:
                    data = proc.stdout.read(min(remaining, 1024 * 1024))
                    if not data:
                        raise RuntimeError("object_read_truncated")
                    if len(prefix) < 200:
                        prefix += data[:200 - len(prefix)]
                    f.write(data)
                    remaining -= len(data)
            if proc.stdout.read(1) != b"\n":
                raise RuntimeError("object_batch_terminator_error")
            if kind == "blob" and prefix.startswith(b"version https://git-lfs.github.com/spec/v1"):
                return {"status": "lfs_needs_validation", "object": oid, "file": paths.get(oid, "")}
            if kind == "blob":
                for name in historical_paths.get(oid, ()):
                    alias = scratch / ("paths-" + oid) / name
                    alias.parent.mkdir(parents=True, exist_ok=True)
                    os.link(target, alias)
            scanned += 1
            batch_bytes += size
            if batch_bytes >= 64 * 1024 * 1024 or scanned == len(objects):
                found = scanner_command(scanner, "dir", scratch, evidence / "scan.raw.json")
                if found:
                    for item in found:
                        relative = Path(item["file"])
                        if relative.is_absolute():
                            relative = relative.relative_to(scratch)
                        pieces = relative.parts
                        matched_oid = pieces[0].removeprefix("paths-")
                        item["object"] = matched_oid
                        item["file"] = "/".join(pieces[1:]) if pieces[0].startswith("paths-") else paths.get(matched_oid, item["file"])
                    result = {"status": "sensitive", "phase": "complete_objects", "findings": found}
                    save_json(evidence / "scan.json", result)
                    return result
                for file in scratch.iterdir():
                    if file.is_dir():
                        shutil.rmtree(file)
                    else:
                        file.unlink()
                batch_bytes = 0
        result = {"status": "clean", "objects_scanned": scanned, "reachable_objects": len(paths), "scanner": "Gitleaks 8.30.1 pinned default rules; Git patches + complete blob/commit objects"}
        save_json(evidence / "scan.json", result)
        return result
    finally:
        proc.stdin.close()
        proc.stdout.close()
        proc.wait(timeout=30)
        shutil.rmtree(scratch)


def validate_existing_heads(entry, existing):
    for branch, sha in entry['heads'].items():
        old = existing.get(branch)
        if old and old != sha:
            p = git(entry['path'], 'merge-base', '--is-ancestor', old, sha, check=False)
            if p.returncode != 0:
                raise ValueError('non_fast_forward_or_unknown_target_head:' + branch)


def resolve_alias(path, value, push=False):
    # Git remote get-url ignores remotes defined only via -c. Use a real scratch
    # config with the current repository's effective rewrite rules, without secrets.
    rules = git(path, "config", "--null", "--get-regexp", r"^url\..*\.(insteadof|pushinsteadof)$", check=False).stdout
    with tempfile.TemporaryDirectory(prefix="cnb-url-probe-") as directory:
        subprocess.run(["git", "init", "--bare", "--template=", directory], check=True, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
        git(directory, "config", "remote.probe.url", value)
        for rule in rules.split("\0"):
            if rule:
                key, rewrite = rule.split("\n", 1)
                git(directory, "config", "--add", key, rewrite)
        p = git(directory, "remote", "get-url", *(["--push"] if push else []), "--all", "probe")
        return p.stdout.strip().splitlines()


def verify_aliases(entry):
    path = entry['path']
    expected = 'https://cnb.cool/' + entry['target'] + '.git'
    for value in ('work:' + entry['owner'] + '/' + entry['name'] + '.git', 'cnb:' + entry['target'] + '.git'):
        for push in (False, True):
            if resolve_alias(path, value, push) != [expected]:
                raise ValueError('alias_mapping_mismatch')
    fixed = 'github:' + entry['owner'] + '/' + entry['name'] + '.git'
    if resolve_alias(path, fixed) != ['git@github.com:' + entry['owner'] + '/' + entry['name'] + '.git']:
        raise ValueError('fixed_github_alias_mismatch')
    # Raw destination must not be rewritten to another host, even for push.
    if resolve_alias(path, expected, True) != [expected]:
        raise ValueError('raw_cnb_url_rewritten')
    validate_cnb_url(expected, entry['target'])
    return expected


class NoRedirect(urllib.request.HTTPRedirectHandler):
    def redirect_request(self, req, fp, code, msg, headers, newurl):
        raise RuntimeError('cnb_api_redirect_refused')


class CNB:
    def __init__(self):
        self.token = os.environ.get('CNB_ACCESS_TOKEN')
        if not self.token:
            raise RuntimeError('CNB_ACCESS_TOKEN_missing')
        self.opener = urllib.request.build_opener(NoRedirect)

    def request(self, path, method='GET', body=None):
        request = urllib.request.Request('https://api.cnb.cool/' + path.lstrip('/'),
            data=json.dumps(body).encode() if body is not None else None,
            headers={'Authorization': 'Bearer ' + self.token, 'Accept': 'application/json', 'Content-Type': 'application/json'}, method=method)
        try:
            with self.opener.open(request, timeout=60) as r:
                raw = r.read()
                return json.loads(raw) if raw else None
        except urllib.error.HTTPError as e:
            if method == 'GET' and e.code == 404:
                return None
            raise RuntimeError('cnb_api_' + method + '_' + str(e.code)) from None
        except (urllib.error.URLError, TimeoutError):
            raise RuntimeError('cnb_api_network_error') from None

    def repository(self, target):
        return self.request(urllib.parse.quote(target, safe='/'))

    def create(self, name):
        self.request(ORG + '/-/repos', 'POST', {'name': name, 'description': 'Backup of cached GitHub branch snapshots', 'visibility': 'private'})


def remote_refs(path, destination):
    p = git(path, '-c', 'http.followRedirects=false', 'ls-remote', '--refs', destination, 'refs/heads/*', 'refs/tags/*', timeout=180)
    heads, tags = {}, {}
    for line in p.stdout.splitlines():
        sha, ref = line.split('\t')
        if ref.startswith('refs/heads/'):
            heads[ref[len('refs/heads/'):]] = sha
        elif ref.startswith('refs/tags/'):
            tags[ref[len('refs/tags/'):]] = sha
    return {'heads': heads, 'tags': tags}


def check_repository_info(info, entry):
    if not isinstance(info, dict) or info.get('path', '').lower() != entry['target'].lower():
        raise ValueError('cnb_repository_identity_mismatch')
    if str(info.get('visibility_level', '')).lower() not in ('private', 'public'):
        raise ValueError('unexpected_cnb_visibility')
    if info.get('freeze') or str(info.get('access', '')).lower() not in ('owner', 'master', 'developer'):
        raise ValueError('cnb_repository_frozen_or_insufficient_role')


def verify_migration(entry):
    expected = 'https://cnb.cool/' + entry['target'] + '.git'
    for name in ('origin', 'cnb'):
        if remote_urls(entry['path'], name) != [expected] or remote_urls(entry['path'], name, True) != [expected]:
            raise RuntimeError('migrated_route_verification_failed')
    github = 'git@github.com:' + entry['owner'] + '/' + entry['name'] + '.git'
    if remote_urls(entry['path'], 'github') != [github]:
        raise RuntimeError('migrated_github_verification_failed')


def run_repository(entry, api, scanner, evidence, *, config_only=False):
    evidence = Path(evidence)
    result = {'path': entry['path'], 'target': entry['target'], 'source': entry['owner'] + '/' + entry['name'],
              'snapshots': entry['heads'], 'status': 'started', 'stage': 'inspection'}
    def record(**values):
        result.update(values)
        save_json(evidence / 'result.json', result)
    record()
    try:
        save_json(evidence / 'selected-source.json', entry)
        if not config_only:
            record(stage='scan')
            scan = scan_history(entry, scanner, evidence)
            record(scan=scan)
            if scan['status'] != 'clean':
                record(status=scan['status'])
                return result
        record(stage='preflight')
        current = inspect_repository(entry['path'])
        if current['heads'] != entry['heads'] or current['target'] != entry['target']:
            raise ValueError('source_snapshot_changed')
        if current['active_pre_push_hook']:
            raise ValueError('active_pre_push_hook_requires_review')
        migration_preflight(entry)
        destination = verify_aliases(entry)
        before = local_state(entry['path'])
        save_json(evidence / 'local-state.pre-upload.json', before)
        record(stage='target_check')
        info = api.repository(entry['target'])
        if info is None:
            if config_only or not entry['default_branch']:
                raise ValueError('missing_target_or_unknown_default_branch')
            record(stage='create_private')
            api.create(entry['name'])
            info = api.repository(entry['target'])
            check_repository_info(info, entry)
            if str(info['visibility_level']).lower() != 'private':
                raise ValueError('new_repository_not_private')
            record(created=True)
        check_repository_info(info, entry)
        record(visibility=info['visibility_level'])
        existing = remote_refs(entry['path'], destination)
        save_json(evidence / 'cnb-refs.before.json', existing)
        if not config_only:
            validate_existing_heads(entry, existing['heads'])
            # Re-read frozen source refs just before upload, before any naming changes.
            current = inspect_repository(entry['path'])
            if current['heads'] != entry['heads'] or current['target'] != entry['target']:
                raise ValueError('source_snapshot_changed')
            if current['active_pre_push_hook']:
                raise ValueError('active_pre_push_hook_requires_review')
            if local_state(entry['path']) != before:
                raise ValueError('local_state_changed_before_upload')
            record(stage='push')
            todo = {branch: sha for branch, sha in entry['heads'].items() if existing['heads'].get(branch) != sha}
            # On a new empty repository, the source default branch must arrive first.
            if not existing['heads'] and todo:
                branch = entry['default_branch']
                pushed = push_snapshots(entry['path'], destination, {branch: todo.pop(branch)})
                if not pushed['ok']:
                    record(status='push_failed', push=pushed, remote_after=remote_refs(entry['path'], destination))
                    return result
            pushed = push_snapshots(entry['path'], destination, todo)
            if not pushed['ok']:
                record(status='push_failed', push=pushed, remote_after=remote_refs(entry['path'], destination))
                return result
        record(stage='verify_remote')
        after = remote_refs(entry['path'], destination)
        save_json(evidence / 'cnb-refs.after.json', after)
        expected = existing['heads'] if config_only else {**existing['heads'], **entry['heads']}
        if after['heads'] != expected or after['tags'] != existing['tags']:
            raise RuntimeError('remote_refs_or_tags_verification_failed')
        if local_state(entry['path']) != before:
            raise RuntimeError('local_state_changed_during_upload')
        record(stage='migrate_config')
        # Extra CNB-only heads may not exist locally: seed only verified available objects.
        available = {b: s for b, s in after['heads'].items() if git(entry['path'], 'cat-file', '-e', s + '^{commit}', check=False).returncode == 0}
        migrated = configure_remotes(entry, available, evidence)
        verify_migration(entry)
        if local_state(entry['path']) != before:
            raise RuntimeError('local_state_changed_during_migration')
        record(status='config_only_complete' if config_only else 'complete', stage='done', migration=migrated,
               verified_heads=after['heads'], tags_unchanged=True, unseeded_cnb_heads=sorted(set(after['heads']) - set(available)))
    except Exception as e:
        # Never serialize arbitrary subprocess/API exceptions (they can embed credentials).
        safe = str(e) if isinstance(e, (ValueError, RuntimeError)) else type(e).__name__
        record(status='paused', reason=safe)
    return result


def verify_completed(entry, prior, api, evidence):
    result = dict(prior, stage="resume_verification")
    try:
        if entry["target"] != prior["target"] or entry["heads"] != prior["snapshots"]:
            raise ValueError("source_snapshot_changed_since_completed_run")
        destination = verify_aliases(entry)
        verify_migration(entry)
        info = api.repository(entry["target"])
        check_repository_info(info, entry)
        current = remote_refs(entry["path"], destination)
        if any(current["heads"].get(b) != sha for b, sha in prior["verified_heads"].items()):
            raise ValueError("completed_remote_heads_changed")
        result["stage"] = "reverified"
    except Exception as e:
        result.update(status="paused", reason=str(e) if isinstance(e, (ValueError, RuntimeError)) else type(e).__name__)
    save_json(Path(evidence) / "resume-verification.json", result)
    return result


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--audit', type=Path, required=True)
    parser.add_argument('--evidence', type=Path, required=True)
    parser.add_argument('--scanner', required=True)
    parser.add_argument('--execute', action='store_true', help='Perform approved CNB-only backup and config migration')
    args = parser.parse_args()
    raw = json.loads(args.audit.read_text())
    entries, failures, seen, targets = [], [], set(), {}
    for item in raw['repositories']:
        try:
            entry = inspect_repository(item['path'])
            if entry['common_dir'] in seen:
                raise ValueError('duplicate_common_directory')
            seen.add(entry['common_dir'])
            if entry['target'].lower() in targets:
                raise ValueError('target_name_collision')
            targets[entry['target'].lower()] = entry['path']
            entries.append(entry)
        except Exception as e:
            failures.append({'path': item['path'], 'status': 'inspection_paused', 'reason': str(e) if isinstance(e, (ValueError, RuntimeError)) else type(e).__name__})
    if any(x['reason'] in ('target_name_collision', 'duplicate_common_directory') for x in failures):
        raise RuntimeError('batch_identity_collision_requires_review')
    # Keep previous runs as evidence rather than silently overwriting their source manifest.
    manifest = args.evidence / 'frozen-sources.json'
    if manifest.exists():
        save_json(args.evidence / ('frozen-sources.before-' + str(time.time_ns()) + '.json'), json.loads(manifest.read_text()))
    save_json(manifest, entries)
    save_json(args.evidence / 'inspection-paused.json', failures)
    print(json.dumps({'frozen': len(entries), 'inspection_paused': len(failures), 'execute': args.execute}), flush=True)
    if not args.execute:
        return
    api = CNB()
    results = list(failures)
    for i, entry in enumerate(entries, 1):
        folder = args.evidence / 'repos' / hashlib.sha256(entry['common_dir'].encode()).hexdigest()[:16]
        previous = folder / 'result.json'
        if previous.exists() and json.loads(previous.read_text()).get('status') in ('complete', 'config_only_complete'):
            result = verify_completed(entry, json.loads(previous.read_text()), api, folder)
        else:
            print(json.dumps({'index': i, 'of': len(entries), 'target': entry['target'], 'phase': 'start'}), flush=True)
            config_only = entry['target'] == ORG + '/dotfiles' and entry['path'] == '/home/yuming/.local/share/chezmoi'
            result = run_repository(entry, api, args.scanner, folder, config_only=config_only)
        results.append(result)
        save_json(args.evidence / 'results.json', results)
        print(json.dumps({'index': i, 'target': entry['target'], 'status': result['status'], 'stage': result.get('stage'), 'reason': result.get('reason')}), flush=True)
    save_json(args.evidence / 'results.json', results)


if __name__ == '__main__':
    main()
