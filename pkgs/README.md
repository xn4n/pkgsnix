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
- **Unfree:** the flake's own `packages` allow it; with the overlay, the
  configuration's nixpkgs has to allow it: `darwinModules.default` and
  `nixosModules.default` do, or `nixpkgs.config.allowUnfreePackages =
  xn4n.lib.unfreePackages`.

| Package | What it is | Systems | Modules | Unfree |
|---|---|---|---|---|
| [1mcp](1mcp) | Runtime that serves many MCP servers behind one endpoint | macOS, Linux | NixOS | |
| [anoa](anoa) | Headless browser for agents (CDP, a command per action) | macOS, Linux | | |
| [antigravity-cli](antigravity-cli) | Google Antigravity CLI (`agy`) | macOS, Linux | | yes |
| [atuin](atuin) | Searchable shell history and session tracking | macOS, Linux | | |
| [bend](bend) | Bend, a parallel functional language | macOS, Linux | | |
| [chatgpt](chatgpt) | OpenAI ChatGPT desktop app (Chat, Work and Codex) | macOS | nix-darwin | yes |
| [claude-code](claude-code) | Claude Code CLI | macOS, Linux | | yes |
| [claude-desktop](claude-desktop) | Claude Desktop app | macOS | | yes |
| [cloudflare-warp](cloudflare-warp) | Cloudflare WARP client, daemon and app | macOS, Linux | nix-darwin, NixOS | yes |
| [codex](codex) | OpenAI Codex CLI | macOS, Linux | Home Manager | |
| [cua-driver](cua-driver) | Desktop control driver for Hermes' computer use | Linux | | |
| [deepseek-harness](deepseek-harness) | DeepSeek Harness CLI (`dsh`) | macOS, Linux | | |
| [dictator](dictator) | Telegram’s Dictator companion for dictation and the AI Assistant chat | macOS | | yes |
| [firefox](firefox) | Mozilla Firefox, latest release | macOS, Linux | Home Manager | yes |
| [ghostty](ghostty) | Ghostty terminal, latest release | macOS | | |
| [ghostty-tip](ghostty-tip) | Ghostty's tip build from main, bumped daily | macOS | | |
| [google-chrome](google-chrome) | Google Chrome, Stable channel | macOS | | yes |
| [google-drive](google-drive) | Google Drive for desktop | macOS | nix-darwin | yes |
| [helium](helium) | Helium browser (Chromium-based, private by default) | macOS, Linux | Home Manager | |
| [herdr](herdr) | Herdr desktop app, herdr-core (`hc`) and the `herdr` CLI | macOS, Linux | nix-darwin, NixOS | |
| [hermes-agent](hermes-agent) | Hermes Agent, with upstream's modules | x86_64 Linux | NixOS, Home Manager | |
| [kiri](kiri) | Kiri container runtime, a Docker Desktop alternative | macOS | Home Manager | |
| [leaf](leaf) | Terminal Markdown previewer with syntax highlighting, math and diagrams | macOS, Linux | | |
| [lite-xl](lite-xl) | Lite XL editor, with language plugins and colour schemes | macOS | | |
| [littlesnitch](littlesnitch) | Little Snitch for Linux network monitor | Linux | NixOS | yes |
| [llama](llama) | Local models with an OpenAI-compatible API and chat UI (built with Vulkan) | Linux | | |
| [microsoft-excel](microsoft-excel) | Microsoft Excel; install it with `microsoft-office` | macOS | | yes |
| [microsoft-office](microsoft-office) | Word, Excel and PowerPoint, with their licensing helper | macOS | nix-darwin | yes |
| [microsoft-powerpoint](microsoft-powerpoint) | Microsoft PowerPoint; install it with `microsoft-office` | macOS | | yes |
| [microsoft-word](microsoft-word) | Microsoft Word; install it with `microsoft-office` | macOS | | yes |
| [muxin](muxin) | One app for many machines and their AI agents, over ssh | macOS, Linux | Home Manager | |
| [nh](nh) | Nix CLI helper | macOS, Linux | | |
| [nixos-shell](nixos-shell) | Headless ARM NixOS guest in a terminal | macOS | | |
| [nodejs-24-lts](nodejs-24-lts) | Node.js 24 LTS with the latest npm | macOS, Linux | | |
| [nullclaw](nullclaw) | Small autonomous AI assistant in one static binary | macOS, Linux | nix-darwin, NixOS, Home Manager | |
| [nullclaw-chat-ui](nullclaw-chat-ui) | NullClaw's web chat UI, as static files | macOS, Linux | | |
| [opencode](opencode) | OpenCode AI coding agent | macOS, Linux | | |
| [openmono](openmono) | OpenMono monospace font with an optional Nerd variant | macOS, Linux | | |
| [pi](pi) | Pi coding agent | macOS, Linux | | |
| [rayfish](rayfish) | Peer-to-peer mesh VPN (iroh) | macOS, Linux | nix-darwin, NixOS | |
| [rex](rex) | Rex multiplexer CLI and server, with upstream's modules | macOS, Linux | NixOS, Home Manager | yes |
| [rex-app](rex/app) | Native Rex terminal app with its embedded server | macOS | | yes |
| [santa](santa) | Santa binary and file access authorization | macOS | nix-darwin | |
| [tailscale](tailscale) | Tailscale CLI and node agent, for nixpkgs' `services.tailscale` | Linux | | |
| [telegram](telegram) | Native Telegram for macOS (not Telegram Desktop) | macOS | | |
| [tinycast](tinycast) | Native launcher, hotkeys, clipboard history and window management | macOS | Home Manager | |
| [utm](utm) | UTM virtual machine host | macOS | | |
| [whatsapp](whatsapp) | Native WhatsApp for macOS | macOS | Home Manager | yes |
| [zed](zed) | Zed editor | macOS, Linux | Home Manager | |
