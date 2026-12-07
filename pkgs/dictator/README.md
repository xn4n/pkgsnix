# dictator

Dictator is Telegram’s AI agent for macOS. It runs in a local Linux VM and
connects to the native Telegram client through the **AI Assistant** chat.
Dictator and Telegram are installed separately. Dictator requires an Apple
Silicon Mac running macOS 14 or later.

**How it's installed:** the upstream signed app from a build-specific DMG,
with no compilation or bundle modification.

## Usage

```nix
environment.systemPackages = [ pkgs.xn4n.telegram pkgs.xn4n.dictator ];
```

Open Dictator, select **Connect**, then accept pairing in the native
Telegram app. VM setup and model selection happen in Dictator after launch.
This package does not provision the VM or grant macOS permissions.

The Telegram client can also install Dictator separately from its in-app
**Install Dictator** screen. That route installs outside Nix; use one route
to avoid duplicate copies. See [Telegram](../telegram#dictator).

## Updates and telemetry

Prefer updating the flake input and rebuilding. Telegram can check for and
offer Dictator updates over its own channel. No control for turning those
checks or telemetry off is provided by this package. Do not use Telegram's
in-app **Update** or **Uninstall** on a Nix-managed Dictator installation.
The root-owned nix-darwin app copy protects it against replacement by an
updater running as the user. Home Manager installations should use the
[read-only-apps module](../../modules/README.md#read-only-apps).

## Maintenance

The public DMG download button tracks the latest build. Pin the
build-specific DMG (not the moving `Dictator.dmg` URL), compare the two
downloads for a new release, and verify version, build, architecture and
the Telegram Developer ID in native macOS CI. Bumps are manual; no public
HTTP appcast for the DMG is assumed.
