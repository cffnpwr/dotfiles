{
  lib,
  stdenvNoCC,
  fetchurl,
  _7zz,
  bintools,
  makeWrapper,
  patchelf,
  adwaita-icon-theme,
  alsa-lib,
  at-spi2-core,
  cairo,
  cups,
  dbus,
  expat,
  gcc-unwrapped,
  glib,
  gsettings-desktop-schemas,
  gtk3,
  libgbm,
  libglvnd,
  libsecret,
  libx11,
  libxcb,
  libxcomposite,
  libxdamage,
  libxext,
  libxfixes,
  libxkbcommon,
  libxrandr,
  nspr,
  nss,
  pango,
  systemdLibs,
  wayland,
  xdg-utils,
}:
let
  sources = builtins.fromJSON (builtins.readFile ./sources.json);
  source = sources.sources.${stdenvNoCC.hostPlatform.system};

  linuxLibraries = [
    alsa-lib
    at-spi2-core
    cairo
    cups
    dbus
    expat
    gcc-unwrapped.lib
    glib
    gtk3
    libgbm
    libglvnd
    libsecret
    libx11
    libxcb
    libxcomposite
    libxdamage
    libxext
    libxfixes
    libxkbcommon
    libxrandr
    nspr
    nss
    pango
    systemdLibs
    wayland
  ];

  darwinAttrs = {
    # APFSのDMGのため7zzで展開
    nativeBuildInputs = [ _7zz ];

    unpackPhase = ''
      runHook preUnpack
      7zz x -snld "$src" Ardia.app
      runHook postUnpack
    '';

    # ad-hoc署名を維持
    dontFixup = true;

    installPhase = ''
      runHook preInstall
      mkdir -p "$out/Applications"
      mv Ardia.app "$out/Applications/Ardia.app"
      runHook postInstall
    '';
  };

  linuxAttrs = {
    nativeBuildInputs = [
      makeWrapper
      patchelf
    ];

    # XDG_ICON_DIRSとGSETTINGS_SCHEMAS_PATHの設定に必要
    buildInputs = [
      adwaita-icon-theme
      glib
      gsettings-desktop-schemas
      gtk3
    ];

    dontStrip = true;
    # 設定したRPATHをfixupが削除しないように無効化
    dontPatchELF = true;

    libraryPath = lib.makeLibraryPath linuxLibraries;

    installPhase = ''
      runHook preInstall

      mkdir -p "$out/bin" "$out/lib" "$out/share"
      cp -R lib/ardia "$out/lib/ardia"
      cp -R share/applications share/icons "$out/share/"
      substituteInPlace "$out"/share/applications/ardia*.desktop \
        --replace-fail "Exec=ardia " "Exec=$out/bin/ardia "

      # ardiaは同じディレクトリのlibardia_app.soを読み込む
      for executable in ardia chrome-sandbox chrome_crashpad_handler; do
        patchelf \
          --set-interpreter ${bintools.dynamicLinker} \
          --set-rpath "$out/lib/ardia:$libraryPath" \
          "$out/lib/ardia/$executable"
      done

      makeWrapper "$out/lib/ardia/ardia-launch" "$out/bin/ardia" \
        --prefix LD_LIBRARY_PATH : "$libraryPath" \
        --suffix PATH : "${lib.makeBinPath [ xdg-utils ]}" \
        --prefix XDG_DATA_DIRS : "$XDG_ICON_DIRS:$GSETTINGS_SCHEMAS_PATH"

      runHook postInstall
    '';
  };
in
stdenvNoCC.mkDerivation (
  finalAttrs:
  {
    pname = "ardia";
    version = sources.version;

    src = fetchurl { inherit (source) url hash; };

    dontConfigure = true;
    dontBuild = true;

    passthru = {
      settingSchemas = builtins.fetchurl {
        inherit (sources.settingSchemas) url;
        sha256 = sources.settingSchemas.hash;
      };
      updateScript = ./update.sh;
    };

    meta = {
      description = "Chromium-based web browser with a sidebar for tabs";
      homepage = "https://ardia.dev/";
      changelog = "https://ardia.dev/release-notes/${finalAttrs.version}/";
      license = lib.licenses.gpl3Only;
      sourceProvenance = [ lib.sourceTypes.binaryNativeCode ];
      platforms = lib.attrNames sources.sources;
      mainProgram = "ardia";
    };
  }
  // (if stdenvNoCC.hostPlatform.isDarwin then darwinAttrs else linuxAttrs)
)
