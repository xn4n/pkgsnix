#!/usr/bin/env python3
"""Checks every npm lock under pkgs/ against the advisories OSV publishes.

Prints one GitHub annotation per vulnerable dependency and exits 1 when one
needs an entry in the package's security-overrides.json: a patched release
that keeps the major version exists (AGENTS.md, "npm dependencies with an
advisory"). One that only a new major version fixes, or nothing yet, waits for
upstream and is a warning. A package published as malware always fails.

Run daily by advisories.yml, or by hand from anywhere: scripts/npm-advisories.py
[LOCK...]. Python's standard library only. Sends OSV the names and versions
in the locks, which are public.
"""

import json
import pathlib
import re
import sys
import time
import urllib.error
import urllib.request

API = "https://api.osv.dev/v1"
ROOT = pathlib.Path(__file__).resolve().parent.parent


def request(path, body=None):
    data = None if body is None else json.dumps(body).encode()
    headers = {"Content-Type": "application/json"}
    for attempt in range(4):
        try:
            with urllib.request.urlopen(
                urllib.request.Request(f"{API}/{path}", data, headers), timeout=60
            ) as response:
                return json.load(response)
        except (urllib.error.URLError, TimeoutError):
            if attempt == 3:
                raise
            time.sleep(5 * 2**attempt)


def key(version):
    """Sorts versions as semver does: a prerelease before its release."""
    core, _, pre = version.split("+")[0].partition("-")
    numbers = tuple(int(n) for n in (core.split(".") + ["0", "0"])[:3])
    parts = tuple((0, int(p), "") if p.isdigit() else (1, 0, p) for p in pre.split("."))
    return numbers, not pre, parts


def line(version):
    """What `^version` stays within: the major version, or 0.<minor>."""
    major, minor = key(version)[0][:2]
    return (major, minor) if major == 0 else (major,)


def fix(vuln, name, version):
    """The release that fixes `version` of `name`, or None."""
    fixes = []
    for affected in vuln.get("affected", []):
        package = affected.get("package", {})
        if (package.get("ecosystem"), package.get("name")) != ("npm", name):
            continue
        for versions in affected.get("ranges", []):
            if versions.get("type") != "SEMVER":
                continue
            introduced = None
            for event in versions.get("events", []):
                if "introduced" in event:
                    introduced = event["introduced"]
                elif "fixed" in event and introduced is not None:
                    if key(introduced) <= key(version) < key(event["fixed"]):
                        fixes.append(event["fixed"])
                    introduced = None
    # Ranges that overlap must all be left.
    return max(fixes, key=key, default=None)


def advisories(packages):
    """{(name, version): [advisory id]} for the vulnerable ones."""
    found = {}
    queries = [
        {"package": {"ecosystem": "npm", "name": n}, "version": v} for n, v in packages
    ]
    while queries:
        batch, queries = queries[:1000], queries[1000:]
        results = request("querybatch", {"queries": batch})["results"]
        if len(results) != len(batch):
            sys.exit("OSV answered another number of queries than asked")
        for query, result in zip(batch, results):
            package = (query["package"]["name"], query["version"])
            found.setdefault(package, []).extend(v["id"] for v in result.get("vulns", []))
            if result.get("next_page_token"):
                queries.append({**query, "page_token": result["next_page_token"]})
    return {package: ids for package, ids in found.items() if ids}


def main():
    locks = [pathlib.Path(p).resolve() for p in sys.argv[1:]] or sorted(
        ROOT.glob("pkgs/**/package-lock.json")
    )
    if not locks:
        sys.exit("No npm lock found")
    details, failed = {}, False
    for lock in locks:
        packages = sorted(
            {
                (entry.get("name") or path.split("node_modules/")[-1], entry["version"])
                for path, entry in json.loads(lock.read_text())["packages"].items()
                if path and "version" in entry
            }
        )
        where = lock.relative_to(ROOT) if lock.is_relative_to(ROOT) else lock
        print(f"{where}: {len(packages)} packages")
        for (name, version), ids in sorted(advisories(packages).items()):
            fixes, waiting, malware = {}, [], []
            for vuln_id in ids:
                if not re.fullmatch(r"[A-Za-z0-9-]+", vuln_id):
                    sys.exit(f"Unexpected advisory id {vuln_id!r}")
                if vuln_id not in details:
                    details[vuln_id] = request(f"vulns/{vuln_id}")
                vuln = details[vuln_id]
                if "withdrawn" in vuln:
                    continue
                patched = fix(vuln, name, version)
                if vuln_id.startswith("MAL-"):
                    malware.append(vuln_id)
                elif patched and line(patched) == line(version):
                    fixes[vuln_id] = patched
                else:
                    waiting.append(vuln_id)
            at = f"file={where}::{name} {version}"
            if malware:
                failed = True
                print(f"::error {at} was published as malware ({', '.join(malware)})")
            if fixes:
                failed = True
                patched = max(fixes.values(), key=key)
                print(
                    f"::error {at} needs {json.dumps(name)}: {json.dumps('^' + patched)}"
                    f" in security-overrides.json ({', '.join(fixes)})"
                )
            if waiting:
                print(
                    f"::warning {at} waits for upstream: no fix within its major"
                    f" version ({', '.join(waiting)})"
                )
    sys.exit(failed)


if __name__ == "__main__":
    main()
