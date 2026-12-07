# Packages

Every package in this flake. Each name links to the package's own README:
how to install it, its options, and what it turns off (self-update,
telemetry) and how to turn that back on. For installing packages in
general, see [the top-level README](../README.md#quick-start).

- **Home, Darwin, NixOS:** the package's module of that kind
  (`homeManagerModules.<name>`, `darwinModules.<name>` or
  `nixosModules.<name>`), as the Nix control level the package has through it
  (see `AGENTS.md`, "Full Nix control"), or `–` when the package ships no
  module of that kind.
  - `full`: Nix controls the package's version, updates and telemetry.
  - `partial`: the link goes to the package's `Not fully Nix-controlled`
    section, which says what escapes, why, and which platform it concerns.
  - A Home Manager module runs on both macOS (Apple Silicon) and Linux. Where
    the level differs, the cell gives both, such as `partial (macOS) / full
    (Linux)`; the package's README explains the difference.
  - A package without modules has no cell to rate; its README states its
    control level.
- Unfree packages are marked in their own README; the flake's own `packages`
  allow them, and with the overlay the configuration's nixpkgs has to allow
  them: `darwinModules.default` and `nixosModules.default` do, or
  `nixpkgs.config.allowUnfreePackages = xn4n.lib.unfreePackages`.

| Package | Home | Darwin | NixOS |
|---|---|---|---|
| [1mcp](1mcp) | – | – | full |
| [anoa](anoa) | – | – | – |
| [antigravity-cli](antigravity-cli) | – | – | – |
| [atuin](atuin) | – | – | – |
| [bend](bend) | – | – | – |
| [brew](brew) | – | full | – |
| [chatgpt](chatgpt) | – | [partial](chatgpt/README.md#not-fully-nix-controlled) | – |
| [claude-code](claude-code) | – | – | – |
| [claude-desktop](claude-desktop) | – | – | – |
| [cloudflare-warp](cloudflare-warp) | – | full | full |
| [codex](codex) | full | – | – |
| [cua-driver](cua-driver) | – | – | – |
| [deepseek-harness](deepseek-harness) | – | – | – |
| [firefox](firefox) | [partial](firefox/README.md#not-fully-nix-controlled) (macOS) / full (Linux) | – | – |
| [ghostty](ghostty) | – | – | – |
| [ghostty-tip](ghostty-tip) | – | – | – |
| [google-chrome](google-chrome) | – | – | – |
| [google-drive](google-drive) | – | [partial](google-drive/README.md#not-fully-nix-controlled) | – |
| [helium](helium) | [partial](helium/README.md#not-fully-nix-controlled) (macOS) / full (Linux) | – | – |
| [herdr](herdr) | – | full | full |
| [hermes-agent](hermes-agent) | full | – | full |
| [kiri](kiri) | [partial](kiri/README.md#not-fully-nix-controlled) | – | – |
| [leaf](leaf) | – | – | – |
| [lite-xl](lite-xl) | – | – | – |
| [littlesnitch](littlesnitch) | – | – | full |
| [llama](llama) | – | – | – |
| [microsoft-excel](microsoft-excel) | – | – | – |
| [microsoft-office](microsoft-office) | – | full | – |
| [microsoft-powerpoint](microsoft-powerpoint) | – | – | – |
| [microsoft-word](microsoft-word) | – | – | – |
| [muxin](muxin) | full | – | – |
| [nh](nh) | – | – | – |
| [nixos-shell](nixos-shell) | – | – | – |
| [nodejs-24-lts](nodejs-24-lts) | – | – | – |
| [nullclaw](nullclaw) | full | full | full |
| [nullclaw-chat-ui](nullclaw-chat-ui) | – | – | – |
| [opencode](opencode) | – | – | – |
| [openmono](openmono) | – | – | – |
| [pi](pi) | – | – | – |
| [rayfish](rayfish) | – | full | full |
| [rex](rex) | [partial](rex/README.md#not-fully-nix-controlled) (macOS) / full (Linux) | – | full |
| [santa](santa) | – | full | – |
| [tailscale](tailscale) | – | – | – |
| [telegram](telegram) | – | – | – |
| [tinycast](tinycast) | [partial](tinycast/README.md#not-fully-nix-controlled) | – | – |
| [utm](utm) | – | – | – |
| [whatsapp](whatsapp) | [partial](whatsapp/README.md#not-fully-nix-controlled) | – | – |
| [zed](zed) | full | – | – |
