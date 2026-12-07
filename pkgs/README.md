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

| Package | What it is | Systems | Modules | Unfree | Control |
|---|---|---|---|---|---|
| [1mcp](1mcp) | Runtime that serves many MCP servers behind one endpoint | macOS, Linux | NixOS | | full |
| [anoa](anoa) | Headless browser for agents (CDP, a command per action) | macOS, Linux | | | full |
| [antigravity-cli](antigravity-cli) | Google Antigravity CLI (`agy`) | macOS, Linux | | yes | full |
| [atuin](atuin) | Searchable shell history and session tracking | macOS, Linux | | | full |
| [bend](bend) | Bend, a parallel functional language | macOS, Linux | | | full |
| [chatgpt](chatgpt) | OpenAI ChatGPT desktop app (Chat, Work and Codex) | macOS | nix-darwin | yes | [partial](chatgpt/README.md#not-fully-nix-controlled) |
| [claude-code](claude-code) | Claude Code CLI | macOS, Linux | | yes | full |
| [claude-desktop](claude-desktop) | Claude Desktop app | macOS | | yes | [partial](claude-desktop/README.md#not-fully-nix-controlled) |
| [cloudflare-warp](cloudflare-warp) | Cloudflare WARP client, daemon and app | macOS, Linux | nix-darwin, NixOS | yes | full |
| [codex](codex) | OpenAI Codex CLI | macOS, Linux | Home Manager | | full |
| [cua-driver](cua-driver) | Desktop control driver for Hermes' computer use | Linux | | | full |
| [deepseek-harness](deepseek-harness) | DeepSeek Harness CLI (`dsh`) | macOS, Linux | | | full |
| [firefox](firefox) | Mozilla Firefox, latest release | macOS, Linux | Home Manager | yes | [partial](firefox/README.md#not-fully-nix-controlled) |
| [ghostty](ghostty) | Ghostty terminal, latest release | macOS | | | [partial](ghostty/README.md#not-fully-nix-controlled) |
| [ghostty-tip](ghostty-tip) | Ghostty's tip build from main, bumped daily | macOS | | | [partial](ghostty-tip/README.md#not-fully-nix-controlled) |
| [google-chrome](google-chrome) | Google Chrome, Stable channel | macOS | | yes | [partial](google-chrome/README.md#not-fully-nix-controlled) |
| [google-drive](google-drive) | Google Drive for desktop | macOS | nix-darwin | yes | [partial](google-drive/README.md#not-fully-nix-controlled) |
| [helium](helium) | Helium browser (Chromium-based, private by default) | macOS, Linux | Home Manager | | [partial](helium/README.md#not-fully-nix-controlled) |
| [herdr](herdr) | Herdr desktop app, herdr-core (`hc`) and the `herdr` CLI | macOS, Linux | nix-darwin, NixOS | | full |
| [hermes-agent](hermes-agent) | Hermes Agent, with upstream's modules | x86_64 Linux | NixOS, Home Manager | | full |
| [kiri](kiri) | Kiri container runtime, a Docker Desktop alternative | macOS | Home Manager | | [partial](kiri/README.md#not-fully-nix-controlled) |
| [leaf](leaf) | Terminal Markdown previewer with syntax highlighting, math and diagrams | macOS, Linux | | | full |
| [lite-xl](lite-xl) | Lite XL editor, with language plugins and colour schemes | macOS | | | [partial](lite-xl/README.md#not-fully-nix-controlled) |
| [littlesnitch](littlesnitch) | Little Snitch for Linux network monitor | Linux | NixOS | yes | full |
| [llama](llama) | Local models with an OpenAI-compatible API and chat UI (built with Vulkan) | Linux | | | full |
| [microsoft-excel](microsoft-excel) | Microsoft Excel; install it with `microsoft-office` | macOS | | yes | full |
| [microsoft-office](microsoft-office) | Word, Excel and PowerPoint, with their licensing helper | macOS | nix-darwin | yes | full |
| [microsoft-powerpoint](microsoft-powerpoint) | Microsoft PowerPoint; install it with `microsoft-office` | macOS | | yes | full |
| [microsoft-word](microsoft-word) | Microsoft Word; install it with `microsoft-office` | macOS | | yes | full |
| [muxin](muxin) | One app for many machines and their AI agents, over ssh | macOS, Linux | Home Manager | | full |
| [nh](nh) | Nix CLI helper | macOS, Linux | | | full |
| [nixos-shell](nixos-shell) | Headless ARM NixOS guest in a terminal | macOS | | | full |
| [nodejs-24-lts](nodejs-24-lts) | Node.js 24 LTS with the latest npm | macOS, Linux | | | full |
| [nullclaw](nullclaw) | Small autonomous AI assistant in one static binary | macOS, Linux | nix-darwin, NixOS, Home Manager | | full |
| [nullclaw-chat-ui](nullclaw-chat-ui) | NullClaw's web chat UI, as static files | macOS, Linux | | | full |
| [opencode](opencode) | OpenCode AI coding agent | macOS, Linux | | | full |
| [openmono](openmono) | OpenMono monospace font with an optional Nerd variant | macOS, Linux | | | full |
| [pi](pi) | Pi coding agent | macOS, Linux | | | full |
| [rayfish](rayfish) | Peer-to-peer mesh VPN (iroh) | macOS, Linux | nix-darwin, NixOS | | full |
| [rex](rex) | Rex multiplexer: app, bundled server and CLI on macOS; CLI/server on Linux | macOS, Linux | NixOS, Home Manager | yes | [partial](rex/README.md#not-fully-nix-controlled) |
| [santa](santa) | Santa binary and file access authorization | macOS | nix-darwin | | full |
| [tailscale](tailscale) | Tailscale CLI and node agent, for nixpkgs' `services.tailscale` | Linux | | | full |
| [telegram](telegram) | Official Telegram Desktop (Qt) | macOS | | | [partial](telegram/README.md#not-fully-nix-controlled) |
| [tinycast](tinycast) | Native launcher, hotkeys, clipboard history and window management | macOS | Home Manager | | [partial](tinycast/README.md#not-fully-nix-controlled) |
| [utm](utm) | UTM virtual machine host | macOS | | | [partial](utm/README.md#not-fully-nix-controlled) |
| [whatsapp](whatsapp) | Native WhatsApp for macOS | macOS | Home Manager | yes | [partial](whatsapp/README.md#not-fully-nix-controlled) |
| [zed](zed) | Zed editor | macOS, Linux | Home Manager | | full |
