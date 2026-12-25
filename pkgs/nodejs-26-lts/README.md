# nodejs-26-lts

Official prebuilt [Node.js](https://nodejs.org) 26 LTS binaries with an
independently pinned npm release (including npx) from the official npm
registry. The bundled npm is replaced during assembly. Nix extracts both
archives, pins the npm and npx JavaScript shebangs to this runtime, and
patches Linux dynamic-library paths. The signed macOS Node executable is not
modified.

**Systems:** `aarch64-darwin`, `x86_64-linux`, `aarch64-linux` (glibc, not
musl).

**How it's installed:** assembled from the official Node.js and npm release
archives; nothing compiles.

## Usage

```nix
home.packages = [ pkgs.xn4n.nodejs-26-lts ];
```

```sh
nix run github:xn4n/pkgsnix#nodejs-26-lts -- --version
```

It provides the same commands as `nodejs-24-lts`, so a profile holds only one
of the two.

## Updates and telemetry

npm's update check is off, set in npm's builtin `npmrc`; `update-notifier=true`
in the user's `.npmrc` turns it back on. `npm install -g` cannot replace the
store copy, so updates come from this flake. Node.js sends no telemetry.

## Maintenance

```sh
pkgs/nodejs-26-lts/update.sh
nix build .#nodejs-26-lts
```

The updater needs Python 3 and `gpgv`. It picks the newest Node 26 release
marked LTS and pins the archive hashes from `SHASUMS256.txt`, which must carry
a good signature by a Node release key. It also pins npm's `latest` release by
its SHA-512 integrity, and fails if that release does not support this runtime.
