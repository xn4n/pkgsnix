# leaf

[Leaf](https://leaf.rivolink.mg) is a terminal Markdown previewer with rich
formatting, syntax highlighting, LaTeX math, Mermaid diagrams, file picking,
watch mode and inline rendering. MIT licensed.

**Systems:** `aarch64-darwin`, `x86_64-linux`, `aarch64-linux`.

**How it's installed:** upstream's native prebuilt release; nothing compiles.
The Linux ELF binary is patched for the Nix dynamic loader, while the
macOS binary is kept unchanged. Git is available for diff mode; Linux
also gets xdg-open for opening links. Clipboard helpers and external
editors are selected from the user's environment.

## Usage

```nix
home.packages = [ pkgs.xn4n.leaf ];
```

```sh
leaf README.md
leaf --watch README.md
leaf --inline plain README.md
git diff | leaf
```

Shell completions for Bash, Zsh and Fish are shipped through the profile.
The application retains its own configuration and history.

## Updates and telemetry

The wrapper refuses `--update` before the positional argument separator;
updates come through `nix flake update xn4n` instead. The upstream source for
this release only invokes its updater on an explicit update request. No
telemetry or automatic update-check setting was found in the inspected CLI and
configuration source.

## Maintenance

`update.sh` tracks the latest stable GitHub release, verifies its binaries
against upstream's checksums.txt and GitHub's asset digests, and pins the
SHA-256 hashes. The initial pin uses GitHub's published asset digests.

Recheck the asset names, checksum format, Linux shared libraries, self-update
flag, and completion commands on each bump. Install checks verify the
version, inline rendering and refusal of self-update on each platform.
