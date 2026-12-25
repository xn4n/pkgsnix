# nodejs-24-lts

Official prebuilt [Node.js](https://nodejs.org) 24 LTS binaries with an
independently pinned npm release (including npx) from the official npm registry.
The bundled npm is replaced during assembly. No source compilation or npm
install/lifecycle scripts: Nix extracts both archives, pins npm/npx JavaScript
shebangs to this runtime, and patches Linux dynamic-library paths.
The signed macOS Node executable is not modified or re-signed.

**Systems:** `aarch64-darwin`, `x86_64-linux`, `aarch64-linux` (glibc, not
musl).

**How it's installed:** assembled from the official Node.js and npm release
archives; nothing compiles.

## Usage

```sh
nix run github:xn4n/pkgsnix#nodejs-24-lts -- --version
nix build github:xn4n/pkgsnix#nodejs-24-lts
```

Pi in this flake uses `nodejs-26-lts`. Installing this package does not
replace a separately installed global Node, nor does it change the user's
project Node selection.

## Updates and telemetry

npm's update check is off, set in npm's builtin `npmrc`; `update-notifier=true`
in the user's `.npmrc` turns it back on. `npm install -g` cannot replace the
store copy, so updates come from this flake. Node.js sends no telemetry.

## Maintenance

```sh
pkgs/nodejs-24-lts/update.sh
nix build --dry-run .#nodejs-24-lts .#cf .#deepseek-harness
nix build .#nodejs-24-lts .#cf .#deepseek-harness
```

Python 3 standard library only, plus `gpgv`. The updater selects the newest stable Node 24
release marked LTS in the official release index and pins archive hashes from
its HTTPS SHA-256 manifest. It also pins npm's `latest` release and SHA-512
integrity metadata, checking that its Node engine range supports this runtime.
If latest npm becomes incompatible or uses an unfamiliar engine-range syntax,
the updater fails instead of silently selecting an unverified version. Both
Node and npm are checked even when the Node version has not changed.

The Node manifest must carry a good signature by a Node release key (keyring
from github.com/nodejs/release-keys); npm's publisher signatures are not
verified. Builds verify downloaded archives against pinned hashes.
Latest does not imply vulnerability-free; advisories need separate review.
No automatic major-version migration. Downstream flake locks still require an
explicit update to consume a newer runtime.

Linux system libraries and packaging tools come from nixpkgs. Check the dry run
before building: no local compilation requires those dependencies to be cached.
Install checks run Node, npm and npx; CI runs them on every supported system.
Upstream prebuilt binaries can have stricter OS minimums than nixpkgs builds.

### Sources

Sources checked 2026-10-22 for Node 24.22.1 and npm 12.2.1:

- https://nodejs.org/dist/index.json
- https://nodejs.org/dist/v24.22.1/SHASUMS256.txt
- https://nodejs.org/dist/v24.22.1/
- https://registry.npmjs.org/npm/latest
