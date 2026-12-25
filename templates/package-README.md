<!--
The format of every pkgs/<name>/README.md. Copy this file there, fill it in and
delete the comments. Keep the headings' names and order; leave out the parts
marked "only where". See AGENTS.md, "READMEs".
-->

# <name>

<!-- The attribute name, then what the package is and what it installs:
upstream's link, the launchers, what differs from upstream's own install. -->

[<Upstream name>](<homepage>) is …

<!-- Every system in meta.platforms, with upstream's minimum macOS version, and
what upstream ships that is not packaged. -->

**Systems:** `aarch64-darwin` (macOS <version> or later), `x86_64-linux`,
`aarch64-linux`.

<!-- Only where the package is unfree or upstream declares no license. -->

**License:** unfree. This flake's own `packages` allow it; through the overlay,
the consuming nixpkgs config has to allow `<name>`.

<!-- Which way of AGENTS.md's "What a package installs"; for a compiled package,
where it is cached. -->

**How it's installed:** upstream's prebuilt release; nothing compiles.

## Not fully Nix-controlled

<!-- Only where the package is `unpinned` on a platform (AGENTS.md, "Full Nix
control"). -->

Applies to <platforms>.

- **What escapes:** …
- **Why:** …
- **What the package does:** …
- **What would close it:** … Recheck on each bump.

## Usage

<!-- Opens with a snippet: the package from the overlay, or its module. -->

```nix
environment.systemPackages = [ pkgs.xn4n.<name> ];
```

### Options

<!-- Only where the package ships a module with options of its own. -->

| Option | Default | Description |
|---|---|---|
| `programs.<name>.enable` | `false` | … |

<!-- Sections of the package's own go here, such as Service, Integrity or
Migration. -->

## Updates and telemetry

<!-- For the user: what is turned off, how, and how to turn it back on; what the
program downloads while it runs. -->

Updates come from this flake (`nix flake update xn4n`).

## Maintenance

<!-- For work on the package: what update.sh follows and checks, then what to
recheck on a bump. -->

`update.sh` follows … On a bump, recheck …
