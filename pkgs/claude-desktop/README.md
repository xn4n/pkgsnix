# claude-desktop

Claude Desktop for macOS (Claude, Claude Code and Cowork in one app), from
upstream's signed, notarized universal zip. `$out/Applications/Claude.app` is
the bundle unchanged, with a `bin/claude-desktop` launcher. Nothing is
compiled.

On macOS, `claude-desktop` runs the app's copy in Home Manager's, then
nix-darwin's app folder when its executable, `Info.plist` and code-signature
seal match the package's, and falls back to the store bundle. An opt-in Home
Manager module instead links both Finder and the command directly to the
same store bundle without making an app copy.

**Systems:** `aarch64-darwin`, macOS 13 or later. Upstream also ships Linux
`.deb` builds (beta); this flake doesn't package them yet.

**License:** unfree. This flake's own `packages` allow it; through the
overlay, the consuming nixpkgs config has to allow `claude-desktop`.

**How it's installed:** upstream's prebuilt release, with the macOS app left
unchanged so its signature holds; nothing compiles.

## Unpinned

Applies to macOS, the only supported platform.

- **What escapes:** Claude Desktop's Squirrel.Mac updater checks for and
  downloads updates, and the Code tab downloads and updates the Claude Code
  binary it runs.
- **Why:** upstream's [`disableAutoUpdates` policy](https://support.claude.com/en/articles/12622667-enterprise-configuration-for-claude-desktop)
  requires managed preferences, configured outside the package.
- **What the package does:** preserves the signed app on the read-only Nix
  store. The nix-darwin copy is also read-only; writable Home Manager copies
  can be protected with the `read-only-apps` module. The store-only module
  installs no app copy.
- **What would close it:** an upstream switch that Nix can enforce without
  a separately installed configuration profile. Recheck on each bump.

## Usage

```nix
# nix-darwin
environment.systemPackages = [ pkgs.xn4n.claude-desktop ];
# or Home Manager
home.packages = [ pkgs.xn4n.claude-desktop ];
```

### Store-only Home Manager (optional)

Instead of adding the package to `home.packages` or
`environment.systemPackages`, import and enable:

```nix
imports = [ xn4n.homeManagerModules.claude-desktop ];
programs.claude-desktop = {
  enable = true;
  runningAppPolicy = "require-closed";
};
```

- `programs.claude-desktop.package`: the signed package (defaults to this
  flake's Claude Desktop).
- `~/Applications/Claude.app` and `claude-desktop` from the profile resolve
  to the same Nix store bundle/executable. There is no extra app copy and
  no persistent wrapper process.
- After a switch, the module registers the current symlink and unregisters
  old store paths belonging only to `claude-desktop`. It leaves other apps,
  separately installed Claude copies and previous store generations alone.
  It does not reset the LaunchServices database. It may be unable to register
  when no GUI session is available; this emits a warning.
- Remove any separate Claude Desktop declaration or cask before enabling
  the module to avoid duplicates. Existing standalone apps are not removed.
- `runningAppPolicy` controls the preflight when Claude is running and its
  link would change:
  - `"require-closed"` (default): stop Home Manager activation before changing
    its managed files. Save and quit Claude, then rerun the switch.
  - `"warn"`: print a warning and continue; quit and reopen Claude to use
    the new version.
  - `"ignore"`: skip the running-app check.
  An unchanged link does not trigger the check. No option force-quits Claude.
  In an integrated nix-darwin switch, this aborts the Home Manager stage,
  not system changes that may have occurred earlier.
- The native registry test verified two store versions become one registered
  bundle after cleanup. Actual Finder Open With, Spotlight, and the running
  app's interaction with macOS have not been validated; symlinks can have
  limited Spotlight integration.

## Integrity

Upstream's release feed (`RELEASES.json`, what the app's own updater reads)
publishes no checksum, so the pinned zip is checked through the bundle's own
Apple code signature, without macOS (`verify/codesign-check.py`, with
`rcodesign` and `openssl`):

- every Mach-O in the bundle (the app, its helpers, frameworks and tools)
  carries a valid signature by a Developer ID Application certificate of
  Anthropic's team `Q6L2SF6YDW` that chains to Apple's root CA;
- `Info.plist` and the seal (`_CodeSignature/CodeResources`) match the hashes
  in the app's signed code directory, and every file the seal lists matches,
  `Resources/app.asar` (the app's code) included; nested bundles and tools
  match the cdhash the seal records;
- no file sits outside the seal, except those Apple's rules omit and the
  stapled notarization ticket.

The macOS install check runs this on the installed bundle before an update lands. Updates pass through a pull
request.

## Migration

The package no longer ships a configuration profile. Any previously installed
profile remains active until removed manually in System Settings → General →
Device Management.

## Updates and telemetry

Claude Desktop updates itself with Squirrel.Mac, and its Code tab also
downloads and updates the Claude Code binary it runs. Its updater can't
replace the read-only store copy or nix-darwin's root-owned, read-only copy in
`/Applications/Nix Apps`, but it still checks for and downloads updates; Home
Manager's writable copy in `~/Applications/Home Manager Apps`
(`targets.darwin.copyApps`) it could replace, unless
`homeManagerModules.read-only-apps` keeps it read-only (see the
[modules README](../../modules/README.md#read-only-apps)). Updates belong to this flake
(`nix flake update xn4n`).

The app's own update policy is left unchanged. Administrators can manage it
separately using upstream's documented enterprise configuration; no managed
preferences or configuration profile is supplied by this package.

Telemetry: Claude Desktop's telemetry switches (`disableNonessentialTelemetry`
and the like) apply only to its third-party-inference mode; for a Claude.ai
account no client-side switch was found, so this package doesn't claim to
turn telemetry off. The account's privacy settings on claude.ai still apply.

## Maintenance

On a bump, recheck the feed's layout and URL pattern, the bundle identifier
and minimum macOS version, the signing team, the `disableAutoUpdates` key and
where the app reads managed preferences from, and whether a Claude.ai account
gains a telemetry switch.
