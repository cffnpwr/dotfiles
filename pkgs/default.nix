final: _prev: {
  ardia = final.callPackage ./ardia/package.nix { };
  ardia-cli = final.callPackage ./ardia-cli/package.nix { };
  keyguard-bin = final.callPackage ./keyguard-bin/package.nix { };
}
