# Packages

Every package in this flake. Each name links to the package's own README:
how to install it, its options, and what it turns off (self-update,
telemetry) and how to turn that back on. For installing packages in
general, see [the top-level README](../README.md#quick-start).

- **Systems:** macOS means Apple Silicon (`aarch64-darwin`); Linux means
  both `x86_64-linux` and `aarch64-linux`.
- **Modules:** the module kinds the package ships, as
  `darwinModules.<name>`, `nixosModules.<name>` or
  `homeManagerModules.<name>`.
- **Control:** `full` when Nix controls the package's version, updates and
  telemetry (see `AGENTS.md`, "Full Nix control"); `partial` links to the
  package's `Not fully Nix-controlled` section, which says what escapes and
  why.
- **Unfree:** the flake's own `packages` allow it; with the overlay, the
  configuration's nixpkgs has to allow it: `darwinModules.default` and
  `nixosModules.default` do, or `nixpkgs.config.allowUnfreePackages =
  xn4n.lib.unfreePackages`.

| Package | Systems | Modules | Unfree | Control |
|---|---|---|---|---|
| [1mcp](1mcp) | macOS, Linux | NixOS | | full |
| [anoa](anoa) | macOS, Linux | | | full |
| [antigravity-cli](antigravity-cli) | macOS, Linux | | yes | full |
| [atuin](atuin) | macOS, Linux | | | full |
| [bend](bend) | macOS, Linux | | | full |
| [brew](brew) | macOS | nix-darwin | | full |
| [chatgpt](chatgpt) | macOS | nix-darwin | yes | [partial](chatgpt/README.md#not-fully-nix-controlled) |
| [claude-code](claude-code) | macOS, Linux | | yes | full |
| [claude-desktop](claude-desktop) | macOS | | yes | [partial](claude-desktop/README.md#not-fully-nix-controlled) |
| [cloudflare-warp](cloudflare-warp) | macOS, Linux | nix-darwin, NixOS | yes | full |
| [codex](codex) | macOS, Linux | Home Manager | | full |
| [cua-driver](cua-driver) | Linux | | | full |
| [deepseek-harness](deepseek-harness) | macOS, Linux | | | full |
| [firefox](firefox) | macOS, Linux | Home Manager | yes | [partial](firefox/README.md#not-fully-nix-controlled) |
| [ghostty](ghostty) | macOS | | | [partial](ghostty/README.md#not-fully-nix-controlled) |
| [ghostty-tip](ghostty-tip) | macOS | | | [partial](ghostty-tip/README.md#not-fully-nix-controlled) |
| [google-chrome](google-chrome) | macOS | | yes | [partial](google-chrome/README.md#not-fully-nix-controlled) |
| [google-drive](google-drive) | macOS | nix-darwin | yes | [partial](google-drive/README.md#not-fully-nix-controlled) |
| [helium](helium) | macOS, Linux | Home Manager | | [partial](helium/README.md#not-fully-nix-controlled) |
| [herdr](herdr) | macOS, Linux | nix-darwin, NixOS | | full |
| [hermes-agent](hermes-agent) | x86_64 Linux | NixOS, Home Manager | | full |
| [kiri](kiri) | macOS | Home Manager | | [partial](kiri/README.md#not-fully-nix-controlled) |
| [leaf](leaf) | macOS, Linux | | | full |
| [lite-xl](lite-xl) | macOS | | | full |
| [littlesnitch](littlesnitch) | Linux | NixOS | yes | full |
| [llama](llama) | Linux | | | full |
| [microsoft-excel](microsoft-excel) | macOS | | yes | full |
| [microsoft-office](microsoft-office) | macOS | nix-darwin | yes | full |
| [microsoft-powerpoint](microsoft-powerpoint) | macOS | | yes | full |
| [microsoft-word](microsoft-word) | macOS | | yes | full |
| [muxin](muxin) | macOS, Linux | Home Manager | | full |
| [nh](nh) | macOS, Linux | | | full |
| [nixos-shell](nixos-shell) | macOS | | | full |
| [nodejs-24-lts](nodejs-24-lts) | macOS, Linux | | | full |
| [nullclaw](nullclaw) | macOS, Linux | nix-darwin, NixOS, Home Manager | | full |
| [nullclaw-chat-ui](nullclaw-chat-ui) | macOS, Linux | | | full |
| [opencode](opencode) | macOS, Linux | | | full |
| [openmono](openmono) | macOS, Linux | | | full |
| [pi](pi) | macOS, Linux | | | full |
| [rayfish](rayfish) | macOS, Linux | nix-darwin, NixOS | | full |
| [rex](rex) | macOS, Linux | NixOS, Home Manager | yes | [partial](rex/README.md#not-fully-nix-controlled) |
| [santa](santa) | macOS | nix-darwin | | full |
| [tailscale](tailscale) | Linux | | | full |
| [telegram](telegram) | macOS | | | [partial](telegram/README.md#not-fully-nix-controlled) |
| [tinycast](tinycast) | macOS | Home Manager | | [partial](tinycast/README.md#not-fully-nix-controlled) |
| [utm](utm) | macOS | | | full |
| [whatsapp](whatsapp) | macOS | Home Manager | yes | [partial](whatsapp/README.md#not-fully-nix-controlled) |
| [zed](zed) | macOS, Linux | Home Manager | | full |
