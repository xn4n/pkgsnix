# Packages

Every package in this flake. Each name links to the package's own README:
how to install it, its options, and what it turns off (self-update,
telemetry) and how to turn that back on. For installing packages in
general, see [the top-level README](../README.md#quick-start).

- **macOS, Linux:** the Nix control level the package has on that platform
  (see `AGENTS.md`, "Full Nix control"), or `–` where the package is not
  available. macOS means Apple Silicon (`aarch64-darwin`); Linux means both
  `x86_64-linux` and `aarch64-linux`.
  - `full`: Nix controls the package's version and updates (no self-update,
    update check, or mutable overwrite). Telemetry is documented separately
    under `Updates and telemetry`.
  - `partial`: the link goes to the package's `Not fully Nix-controlled`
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
| [1mcp](1mcp) | full | full | nixos |
| [anoa](anoa) | full | full | – |
| [antigravity-cli](antigravity-cli) | full | full | – |
| [atuin](atuin) | full | full | – |
| [bend](bend) | full | full | – |
| [brew](brew) | full | – | darwin |
| [cf](cf) | full | full | – |
| [chatgpt](chatgpt) | [partial](chatgpt/README.md#not-fully-nix-controlled) | – | darwin |
| [claude-code](claude-code) | full | full | – |
| [claude-desktop](claude-desktop) | [partial](claude-desktop/README.md#not-fully-nix-controlled) | – | – |
| [cloudflare-warp](cloudflare-warp) | full | full | darwin, nixos |
| [cloudflared](cloudflared) | full | full | – |
| [codex](codex) | full | full | home |
| [cua-driver](cua-driver) | – | full | – |
| [deepseek-harness](deepseek-harness) | full | full | – |
| [dnscrypt-proxy](dnscrypt-proxy) | full | full | darwin, nixos |
| [firefox](firefox) | [partial](firefox/README.md#not-fully-nix-controlled) | full | home |
| [ghostty](ghostty) | [partial](ghostty/README.md#not-fully-nix-controlled) | – | – |
| [ghostty-tip](ghostty-tip) | [partial](ghostty-tip/README.md#not-fully-nix-controlled) | – | – |
| [google-chrome](google-chrome) | [partial](google-chrome/README.md#not-fully-nix-controlled) | – | – |
| [google-drive](google-drive) | [partial](google-drive/README.md#not-fully-nix-controlled) | – | darwin |
| [helium](helium) | [partial](helium/README.md#not-fully-nix-controlled) | full | home |
| [herdr](herdr) | full | full | darwin, nixos |
| [hermes-agent](hermes-agent) | – | [partial](hermes-agent#not-fully-nix-controlled) (x86_64 only) | home, nixos |
| [kiri](kiri) | [partial](kiri/README.md#not-fully-nix-controlled) | – | home |
| [leaf](leaf) | full | full | – |
| [lite-xl](lite-xl) | full | – | – |
| [littlesnitch](littlesnitch) | – | full | nixos |
| [llama](llama) | – | full | – |
| [microsoft-excel](microsoft-excel) | full | – | – |
| [microsoft-office](microsoft-office) | full | – | darwin |
| [microsoft-powerpoint](microsoft-powerpoint) | full | – | – |
| [microsoft-word](microsoft-word) | full | – | – |
| [muxin](muxin) | full | full | home |
| [nh](nh) | full | full | – |
| [nixos-shell](nixos-shell) | full | – | – |
| [nodejs-24-lts](nodejs-24-lts) | full | full | – |
| [nodejs-26-lts](nodejs-26-lts) | full | full | – |
| [nullclaw](nullclaw) | full | full | home, darwin, nixos |
| [nullclaw-chat-ui](nullclaw-chat-ui) | full | full | – |
| [opencode](opencode) | full | full | – |
| [openmono](openmono) | full | full | – |
| [optmem](optmem) | full | full | home |
| [pi](pi) | full | full | – |
| [pi-roam](pi-roam) | [partial](pi-roam/README.md#not-fully-nix-controlled) | [partial](pi-roam/README.md#not-fully-nix-controlled) | home, darwin, nixos |
| [rayfish](rayfish) | full | full | darwin, nixos |
| [rex](rex) | [partial](rex/README.md#not-fully-nix-controlled) | full | home, nixos |
| [santa](santa) | full | – | darwin |
| [tailscale](tailscale) | – | full | – |
| [telegram](telegram) | [partial](telegram/README.md#not-fully-nix-controlled) | – | – |
| [tinycast](tinycast) | [partial](tinycast/README.md#not-fully-nix-controlled) | – | home |
| [utm](utm) | full | – | – |
| [whatsapp](whatsapp) | [partial](whatsapp/README.md#not-fully-nix-controlled) | – | home |
| [zed](zed) | full | full | home |
