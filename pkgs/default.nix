final: prev: {
  ardia = final.callPackage ./ardia/package.nix { };
  ardia-cli = final.callPackage ./ardia-cli/package.nix { };
  keyguard-bin = final.callPackage ./keyguard-bin/package.nix { };
  notchnook-pro = final.callPackage ./notchnook-pro/package.nix { };
  tinycast = final.callPackage ./tinycast/package.nix { inherit (prev) tinycast; };
}
