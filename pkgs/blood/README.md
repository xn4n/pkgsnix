# blood

[Blood](https://blood-lang.org), a memory-safe systems language with typed
effects and built-in verification, from upstream's prebuilt release: the
archive upstream's
[`install.sh`](https://github.com/anomalyco/blood/blob/v0.0.23/tools/install/install.sh)
installs. Blood is an early pre-alpha, and upstream advises against using its
cryptography and TLS in production.

The `toolchain` output holds, in `libexec/blood`, what the installer puts in
`~/.blood/toolchains/v<version>`: the `blood` compiler, `blood-dev` (upstream's
tool for working on Blood itself), the standard library (`std-store/`) and
`share/`. The default output, the one profiles link, has only a wrapper for
each command in `bin/`, and `share/blood`, with the agent skill in
`share/blood/skill`.

On macOS the files are untouched. On Linux the binaries' interpreter is pointed
at Nix's loader. The compiler only accepts a standard library sealed for its
exact bytes, so the package seals one for the patched compiler from the same
release's `std/`, with upstream's own `blood build --std-store`.

**Systems:** `aarch64-darwin` (macOS 15 or later), `x86_64-linux` (AVX2: Intel
Haswell or AMD Zen, or newer), `aarch64-linux` (AWS Graviton2 or Raspberry Pi
5, or newer).

**How it's installed:** upstream's prebuilt release. On Linux only the standard
library is compiled, which takes under a minute; it isn't cached.

## Usage

```nix
home.packages = [ pkgs.xn4n.blood ];
```

```sh
blood new hello && cd hello
blood test
blood run
```

## Compiler tools

- **Linux:** the wrappers set `BLOOD_CC` to Nix's clang and `BLOOD_LIBLLVM` to
  its libLLVM, unless they are already set. Blood would otherwise look for the
  newest ones on the system, and Nix's loader can't open a distribution's
  libLLVM.
- **macOS:** Blood uses Apple's clang, from `xcode-select --install`.

Not provided: `wasm-ld`, which WebAssembly builds need, and `git`.

Blood keeps its cache in `~/.cache/blood`.

## Updates and telemetry

- **Update check and telemetry:** none. Upstream states that Blood sends no
  usage data and never checks for updates by itself.
- **`blood update`** is refused: it would install a second copy into
  `~/.blood`. Update the flake input instead. The wrapper refuses it; the
  compiler in the `toolchain` output, which is in no profile, doesn't.
- **Projects that pin another version** (`toolchain:` in `package.blood` or
  `workspace.blood`): upstream offers to download that compiler into
  `~/.blood/toolchains`. The wrapper sets `BLOOD_TOOLCHAIN_AUTO=0` when it is
  unset, so Blood stops with an error instead. `BLOOD_TOOLCHAIN=local` runs the
  packaged version anyway, `blood toolchain install <version>` installs the
  pinned one, and `BLOOD_TOOLCHAIN_AUTO=` (empty) brings the question back. On
  NixOS a compiler installed that way needs `nix-ld`.

## Maintenance

`update.sh` follows upstream's latest GitHub release and checks each archive
against its `SHA256SUMS.txt` and GitHub's digest. The source archive of the tag
has neither, and is pinned by its hash.

On a bump, recheck against the new release:

- that Blood still makes no update check of its own
  (`compiler/drive_core/toolchain/update.blood`);
- `BLOOD_TOOLCHAIN_AUTO`, and the flags that take a value before the command,
  which the guard skips (`compiler/drive_core/toolchain/dispatch.blood`);
- the lookup of clang and libLLVM (`compiler/emit/libllvm/locate.blood`), and
  the oldest clang the release supports.
