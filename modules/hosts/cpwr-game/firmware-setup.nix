{
  # ファームウェアの設定を起動時にsetup_var.efiで書き込む
  dotfiles.modules.nixos.hosts.cpwr-game =
    {
      config,
      lib,
      pkgs,
      ...
    }:
    let
      setupVar = pkgs.callPackage ./_setup-var.nix { };

      # Setupのオフセットと値
      settings = [
        # Wake System from S5 via RTC（0: Disabled・1: Enabled）
        "Setup(1):0xE=0x00"
        # Primary Display（0: IGFX・1: PEG・2: PCI・3: Auto・4: SG）
        "Setup(1):0xA45=0x01"
      ];

      arguments = "--reboot=auto ${lib.concatStringsSep " " settings}";
      argumentsFile = pkgs.runCommand "setup-var-arguments" { } ''
        printf -- ${
          lib.escapeShellArg (
            # setup_var.efiはロードオプションの引数をNUL終端のUCS-2として読み取る
            lib.concatMapStrings (c: c + "\\000") (lib.stringToCharacters arguments) + "\\000\\000"
          )
        } > $out
      '';

      label = "Apply firmware setup";
      espPath = "EFI/tools/setup_var.efi";
      loader = "\\" + lib.replaceStrings [ "/" ] [ "\\" ] espPath;

      efiSysMountPoint = config.boot.loader.efi.efiSysMountPoint;
    in
    {
      boot.loader.systemd-boot.extraFiles.${espPath} = "${setupVar}/setup_var.efi";

      # ReadyToBootより前に実行されるDriver####のロードオプションとしてsetup_var.efiを登録
      systemd.services.register-firmware-setup = {
        description = "Register UEFI driver load option to apply firmware setup";
        wantedBy = [ "multi-user.target" ];
        unitConfig = {
          ConditionPathExists = "/sys/firmware/efi/efivars";
          RequiresMountsFor = efiSysMountPoint;
        };
        serviceConfig = {
          Type = "oneshot";
          RemainAfterExit = true;
        };
        path = [
          pkgs.efibootmgr
          pkgs.gnugrep
          pkgs.gnused
          pkgs.util-linux
        ];
        script = ''
          label=${lib.escapeShellArg label}
          loader=${lib.escapeShellArg loader}
          arguments=${lib.escapeShellArg arguments}

          entries=$(efibootmgr --driver --unicode | grep --fixed-strings -- "$loader" || true)

          # 登録済みの項目がラベル・引数とも一致する場合は何もしない
          if [ "$(printf '%s' "$entries" | grep --count "")" -eq 1 ]; then
            case "$entries" in
              *"* $label"$'\t'*"$loader$arguments") exit 0 ;;
            esac
          fi

          printf '%s\n' "$entries" | sed --quiet 's/^Driver\([0-9A-F]\{4\}\).*/\1/p' | while read -r number; do
            efibootmgr --driver --bootnum "$number" --delete-bootnum
          done

          partition=$(findmnt --noheadings --output SOURCE ${lib.escapeShellArg efiSysMountPoint})
          disk=$(lsblk --noheadings --output PKNAME "$partition")
          number=$(lsblk --noheadings --output PARTN "$partition")

          efibootmgr --driver --create --full-dev-path \
            --disk "/dev/$disk" --part "$number" \
            --loader "$loader" \
            --label "$label" \
            --append-binary-args ${argumentsFile}
        '';
      };
    };
}
