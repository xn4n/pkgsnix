# anoa

[Anoa](https://github.com/porcupine-md/anoa-browser) is a browser CLI with
emulated CDP on macOS and Linux. This package uses upstream's prebuilt binaries.

- macOS Apple Silicon: the signed universal executable uses WKWebView. Anoa
  2 no longer ships an app bundle.
- Linux x86-64 and ARM64: the executable uses Nix's WebKitGTK 4.1 and GTK 3.
  Xvfb is on the launcher path for headless use without a display.

```nix
{ environment.systemPackages = [ pkgs.xn4n.anoa ]; }
```

Updates come from the flake. CI checks `anoa --version` and verifies the macOS
binary's Developer ID signature (team `TVFQAT4MZP`).
