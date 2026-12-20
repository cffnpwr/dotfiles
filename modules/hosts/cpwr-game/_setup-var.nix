{
  lib,
  fenix,
  makeRustPlatform,
  fetchFromGitHub,
}:
let
  target = "x86_64-unknown-uefi";
  toolchain = fenix.combine [
    fenix.stable.rustc
    fenix.stable.cargo
    fenix.targets.${target}.stable.rust-std
  ];
  rustPlatform = makeRustPlatform {
    cargo = toolchain;
    rustc = toolchain;
  };
in
rustPlatform.buildRustPackage (finalAttrs: {
  pname = "setup-var";
  version = "0.3.1";

  src = fetchFromGitHub {
    owner = "datasone";
    repo = "setup_var.efi";
    tag = finalAttrs.version;
    hash = "sha256-VTAJQUPdJ8Kf7zLw23+n4FkvOHOI+P+WYXMYMYg6cWc=";
  };

  cargoHash = "sha256-UcK/9LCRJIv74FBoWi2gkn+Kbhppmur4FtV+8qcC5VM=";

  # cargo-auditableが埋め込むデータをUEFI向けのリンカーが扱えないため無効化
  auditable = false;

  # Driver####のロードオプションから実行できるように、UEFIアプリケーションではなくブートサービスドライバーとしてリンク
  env.RUSTFLAGS = "-C link-arg=/subsystem:efi_boot_service_driver";

  # cargoBuildHookはビルドするホストのターゲットを指定するため、UEFIのターゲットを直接指定
  buildPhase = ''
    runHook preBuild
    cargo build --release --offline --target ${target}
    runHook postBuild
  '';

  doCheck = false;

  installPhase = ''
    runHook preInstall
    install -D --mode=0444 target/${target}/release/setup_var.efi $out/setup_var.efi
    runHook postInstall
  '';

  dontFixup = true;

  meta = {
    description = "UEFI command-line tool for read/write access of variables";
    homepage = "https://github.com/datasone/setup_var.efi";
    license = with lib.licenses; [
      asl20
      mit
    ];
  };
})
