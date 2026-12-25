# optmem

Installs [OptMem](https://github.com/VictorTaelin/OptMem) as `memo`.

**Systems:** `aarch64-darwin`, `x86_64-linux`, `aarch64-linux`.

**License:** unfree: the pinned revision has no license. This flake's own
`packages` allow it; through the overlay, the consuming nixpkgs config has to
allow `optmem`.

**How it's installed:** Nix fetches the pinned Python script and sets its
interpreter to Python 3.13. No compilation or upstream installer is needed.

## Usage

```nix
home.packages = [ pkgs.xn4n.optmem ];
```

Or through `homeManagerModules.optmem`:

```nix
programs.optmem = {
  enable = true;
  # Optional; ~/.optmem/memory without it.
  memoryDir = "${config.xdg.dataHome}/optmem";
};
```

Run `memo init` to create a memory and print suggested agent instructions.
Review those instructions before adding them to any agent. Installation
itself leaves agent configuration and memory untouched. With `memo` on `PATH` the printed
instructions call it by name, so they stay valid across updates. Without it
(`nix run`) they hold a store path, which an update or garbage collection
outdates.

Storage defaults to `~/.optmem/memory`. Set `MEMORY_DIR` before initialization
and keep it set for subsequent commands to use another directory; the
module's `memoryDir` does that for every call to its `memo`.
The log is append-only. `memo forget` invalidates a summary and leaves the
original notes intact. Keep secrets out of notes.

## Updates and telemetry

The pinned script has no self-updater or telemetry. Updates go through Nix.

## Maintenance

`update.sh` pins the head of upstream's default branch and its two file hashes
in `hashes.json`; upstream has no releases. Recheck licensing, Python compatibility, storage defaults and network access.
The install check runs `init` and `wake` in an isolated home, then runs the
upstream synthetic memory tests against a copy of the installed script.
