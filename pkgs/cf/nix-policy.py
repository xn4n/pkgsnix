"""Apply the Nix package's update and telemetry defaults to upstream's JS."""
import re
import sys
from pathlib import Path

root = Path(sys.argv[1])
dist = root / "dist"


def replace_once(path, old, new):
    data = path.read_text()
    if data.count(old) != 1:
        raise SystemExit(f"{path}: expected one occurrence of {old!r}")
    path.write_text(data.replace(old, new, 1))


def find_one(pattern, predicate):
    paths = [path for path in dist.glob(pattern) if predicate(path.read_text())]
    if len(paths) != 1:
        raise SystemExit(f"{pattern}: expected exactly one matching bundle, found {paths}")
    return paths[0]


# A bare Nix command must not switch to another cf executable in the project.
# Projects can still invoke their own package explicitly.
replace_once(
    root / "bin/cf",
    'const { maybeDelegateFromProcess } = await import("../dist/delegate.mjs");\n'
    "const delegation = await maybeDelegateFromProcess();",
    "const delegation = { delegated: false };",
)

# The facade is only used by the CLI's update banner and background refresh.
# Do not set CI=true: that would change prompts and development commands.
find_one(
    "update-check-*.mjs",
    lambda text: " as getUpdateNotice" in text
    and " as maybeStartBackgroundUpdateCheck" in text,
).write_text(
    "export function getUpdateNotice() {}\n"
    "export function maybeStartBackgroundUpdateCheck() {}\n"
)

updater = find_one(
    "self-update-*.mjs",
    lambda text: "command:`self-update [target]`" in text
    and "describe:`Update the current installation of cf`" in text,
)
source = updater.read_text()
# The builder may be a reference or an inlined function (cf 1.3.0).
# The selected command's bundle must contain exactly one async handler.
handler = r"(,handler:async [\w$]+=>\{)"
source, count = re.subn(
    handler,
    r"\g<1>throw new Error(`cf: updates are managed through Nix`);",
    source,
)
if count != 1:
    raise SystemExit(f"{updater}: expected exactly one self-update handler")
updater.write_text(source)

# Preserve the user's explicit setting, env override, and DO_NOT_TRACK.
telemetry = find_one("run-*.mjs", lambda text: "`CF_SEND_TELEMETRY`" in text)
replace_once(telemetry, "{enabled:!0,source:`default`}", "{enabled:!1,source:`default`}")
