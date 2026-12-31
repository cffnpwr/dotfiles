{
  lib,
  fenix,
  makeRustPlatform,
}:
let
  manifest = lib.importTOML ./Cargo.toml;
  toolchain = fenix.fromToolchainFile {
    file = ./rust-toolchain.toml;
    sha256 = "sha256-t1CsQqHaN+T3yycrJ5JtzP14MqXFAuxXBqS7nG4fRB8=";
  };
  rustPlatform = makeRustPlatform {
    cargo = toolchain;
    rustc = toolchain;
  };
in
rustPlatform.buildRustPackage {
  inherit (manifest.package) version;

  pname = manifest.package.name;

  src = lib.fileset.toSource {
    root = ./.;
    fileset = lib.fileset.unions [
      ./Cargo.toml
      ./Cargo.lock
      ./src
    ];
  };
  cargoLock.lockFile = ./Cargo.lock;

  meta.mainProgram = manifest.package.name;
}
