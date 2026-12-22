# OptMem

Installs [OptMem](https://github.com/VictorTaelin/OptMem) as `memo` on macOS
and Linux (arm64 and x86_64). Treated as unfree because the pinned revision
has no license.

**How it's installed:** Nix fetches the pinned Python script and sets its
interpreter to Python 3.13. No compilation or upstream installer is needed.

## Usage

```nix
home.packages = [ pkgs.xn4n.optmem ];
```

Run `memo init` to create a memory and print suggested agent instructions.
Review those instructions before adding them to any agent. Installation
itself leaves agent configuration and memory untouched.

Storage defaults to `~/.optmem/memory`. Set `MEMORY_DIR` before initialization
and keep it set for subsequent commands to use another directory.
The log is append-only. `memo forget` invalidates a summary and leaves the
original notes intact. Keep secrets out of notes.

## Updates and telemetry

The pinned script has no self-updater or telemetry. Updates go through Nix.

## Maintenance

Pin the commit and date in `package.nix` and refresh both file hashes.
Recheck licensing, Python compatibility, storage defaults and network access.
The install check runs `init` and `wake` in an isolated home, then runs the
upstream synthetic memory tests against a copy of the installed script.
