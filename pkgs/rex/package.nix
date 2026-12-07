{ callPackage, stdenv }:
if stdenv.hostPlatform.isDarwin then
  callPackage ./app/package.nix { }
else
  callPackage ./linux.nix { }
