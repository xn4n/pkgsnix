# Packages

Every package in this flake. Each name links to the package's own README:
how to install it, its options, and what it turns off (self-update,
telemetry) and how to turn that back on. For installing packages in
general, see [the top-level README](../README.md#quick-start).

- **macOS, Linux:** the Nix control level the package has on that platform
  (see `AGENTS.md`, "Full Nix control"), or `–` where the package is not
  available. macOS means Apple Silicon (`aarch64-darwin`); Linux means both
  `x86_64-linux` and `aarch64-linux`.
  - `pinned`: Nix controls the package's version and updates (no self-update,
    update check, or mutable overwrite). Telemetry is documented separately
    under `Updates and telemetry`.
  - `pinned (module)`: the same, but only with the package's module enabled.
    The package alone leaves an update check on, or a self-update that can be
    turned on; the link says what to do without the module.
  - `unpinned`: the link goes to the package's `Not fully Nix-controlled`
    section, which says what escapes and why.
- **Modules:** the module kinds the package ships: `home`
  (`homeManagerModules.<name>`), `darwin` (`darwinModules.<name>`) and
  `nixos` (`nixosModules.<name>`), or `–` for none.
- Unfree packages are marked in their own README; the flake's own `packages`
  allow them, and with the overlay the configuration's nixpkgs has to allow
  them: `darwinModules.default` and `nixosModules.default` do, or
  `nixpkgs.config.allowUnfreePackages = xn4n.lib.unfreePackages`.

| Package | macOS | Linux | Modules |
|---|---|---|---|
| [1mcp](1mcp) | pinned | pinned | nixos |
| [anoa](anoa) | pinned | pinned | – |
| [antigravity-cli](antigravity-cli) | pinned | pinned | – |
| [atuin](atuin) | pinned | pinned | – |
| [bend](bend) | pinned | pinned | – |
| [brew](brew) | pinned | – | darwin |
| [cf](cf) | pinned | pinned | – |
| [chatgpt](chatgpt) | [unpinned](chatgpt/README.md#not-fully-nix-controlled) | – | darwin |
| [claude-code](claude-code) | [unpinned](claude-code/README.md#not-fully-nix-controlled) | [unpinned](claude-code/README.md#not-fully-nix-controlled) | – |
| [claude-desktop](claude-desktop) | [unpinned](claude-desktop/README.md#not-fully-nix-controlled) | – | – |
| [cloudflare-warp](cloudflare-warp) | pinned ([module](cloudflare-warp/README.md#updates-and-telemetry)) | pinned ([module](cloudflare-warp/README.md#updates-and-telemetry)) | darwin, nixos |
| [cloudflared](cloudflared) | pinned | pinned | – |
| [codex](codex) | pinned ([module](codex/README.md#updates-and-telemetry)) | pinned ([module](codex/README.md#updates-and-telemetry)) | home |
| [cua-driver](cua-driver) | – | [unpinned](cua-driver/README.md#not-fully-nix-controlled) | – |
| [deepseek-harness](deepseek-harness) | pinned | pinned | – |
| [dnscrypt-proxy](dnscrypt-proxy) | pinned | pinned | darwin, nixos |
| [firefox](firefox) | [unpinned](firefox/README.md#not-fully-nix-controlled) | [unpinned](firefox/README.md#not-fully-nix-controlled) | home |
| [ghostty](ghostty) | [unpinned](ghostty/README.md#not-fully-nix-controlled) | – | – |
| [ghostty-tip](ghostty-tip) | [unpinned](ghostty-tip/README.md#not-fully-nix-controlled) | – | – |
| [google-chrome](google-chrome) | [unpinned](google-chrome/README.md#not-fully-nix-controlled) | – | – |
| [google-drive](google-drive) | [unpinned](google-drive/README.md#not-fully-nix-controlled) | – | darwin |
| [helium](helium) | [unpinned](helium/README.md#not-fully-nix-controlled) | pinned | home |
| [herdr](herdr) | pinned ([module](herdr/README.md#updates-and-telemetry)) | pinned | darwin, nixos |
| [hermes-agent](hermes-agent) | – | [unpinned](hermes-agent#not-fully-nix-controlled) (x86_64 only) | home, nixos |
| [kiri](kiri) | [unpinned](kiri/README.md#not-fully-nix-controlled) | – | home |
| [leaf](leaf) | pinned | pinned | – |
| [lite-xl](lite-xl) | pinned | – | – |
| [littlesnitch](littlesnitch) | – | pinned ([module](littlesnitch/README.md#updates-and-telemetry)) | nixos |
| [llama](llama) | – | pinned | – |
| [microsoft-excel](microsoft-excel) | pinned | – | – |
| [microsoft-office](microsoft-office) | pinned | – | darwin |
| [microsoft-powerpoint](microsoft-powerpoint) | pinned | – | – |
| [microsoft-word](microsoft-word) | pinned | – | – |
| [muxin](muxin) | pinned ([module](muxin/README.md#updates-and-telemetry)) | pinned ([module](muxin/README.md#updates-and-telemetry)) | home |
| [nh](nh) | pinned | pinned | – |
| [nixos-shell](nixos-shell) | pinned | – | – |
| [nodejs-24-lts](nodejs-24-lts) | pinned | pinned | – |
| [nodejs-26-lts](nodejs-26-lts) | pinned | pinned | – |
| [nullclaw](nullclaw) | pinned | pinned | home, darwin, nixos |
| [nullclaw-chat-ui](nullclaw-chat-ui) | pinned | pinned | – |
| [opencode](opencode) | [unpinned](opencode/README.md#not-fully-nix-controlled) | [unpinned](opencode/README.md#not-fully-nix-controlled) | – |
| [openmono](openmono) | pinned | pinned | – |
| [optmem](optmem) | pinned | pinned | home |
| [pi](pi) | pinned | pinned | – |
| [pi-roam](pi-roam) | [unpinned](pi-roam/README.md#not-fully-nix-controlled) | [unpinned](pi-roam/README.md#not-fully-nix-controlled) | home, darwin, nixos |
| [rayfish](rayfish) | pinned ([module](rayfish/README.md#updates-and-telemetry)) | pinned ([module](rayfish/README.md#updates-and-telemetry)) | darwin, nixos |
| [rex](rex) | [unpinned](rex/README.md#not-fully-nix-controlled) | pinned | home, nixos |
| [santa](santa) | pinned | – | darwin |
| [tailscale](tailscale) | – | [unpinned](tailscale/README.md#not-fully-nix-controlled) | – |
| [telegram](telegram) | [unpinned](telegram/README.md#not-fully-nix-controlled) | – | – |
| [tinycast](tinycast) | [unpinned](tinycast/README.md#not-fully-nix-controlled) | – | home |
| [utm](utm) | pinned | – | – |
| [whatsapp](whatsapp) | [unpinned](whatsapp/README.md#not-fully-nix-controlled) | – | home |
| [zed](zed) | [unpinned](zed/README.md#not-fully-nix-controlled) | [unpinned](zed/README.md#not-fully-nix-controlled) | home |
