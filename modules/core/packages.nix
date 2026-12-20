{ lib, ... }:
let
  overlay = import ../../pkgs;
in
{
  perSystem =
    { pkgs, ... }:
    let
      extendedPkgs = pkgs.extend overlay;
      packageNames = lib.attrNames (overlay extendedPkgs pkgs);
    in
    {
      packages = lib.filterAttrs (_: lib.meta.availableOn pkgs.stdenv.hostPlatform) (
        lib.getAttrs packageNames extendedPkgs
      );
    };
}
