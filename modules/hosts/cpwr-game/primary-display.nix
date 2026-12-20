{
  # ファームウェアの設定画面に無いPrimary DisplayをPEG（外部GPU）に設定
  flake.modules.nixos."hosts/cpwr-game" =
    {
      config,
      lib,
      pkgs,
      ...
    }:
    let
      setupVar = pkgs.fetchurl {
        url = "https://github.com/datasone/setup_var.efi/releases/download/0.3.1/setup_var.efi";
        hash = "sha256-y+V3e2EnbT81BqKLNIRTJukvbBcb/1kXfjkS/iD0mEA=";
      };

      # 0xA45はPrimary Display（0: IGFX・1: PEG・2: PCI・3: Auto・4: SG）
      arguments = "--reboot=auto Setup(1):0xA45=0x01";
      argumentsFile = pkgs.runCommand "setup-var-arguments" { } ''
        printf -- ${
          lib.escapeShellArg (
            # setup_var.efiはロードオプションの引数をNUL終端のUCS-2として読み取る
            lib.concatMapStrings (c: c + "\\000") (lib.stringToCharacters arguments) + "\\000\\000"
          )
        } > $out
      '';

      label = "Set Primary Display to PEG";
      espPath = "EFI/tools/setup_var.efi";

      efiSysMountPoint = config.boot.loader.efi.efiSysMountPoint;
    in
    {
      boot.loader.systemd-boot.extraFiles.${espPath} = setupVar;

      # ReadyToBootより前に実行されるDriver####のロードオプションとしてsetup_var.efiを登録
      systemd.services.register-set-primary-display = {
        description = "Register UEFI driver load option to set Primary Display";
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
          pkgs.util-linux
        ];
        script = ''
          if efibootmgr --driver | grep --quiet --fixed-strings ${lib.escapeShellArg "* ${label}"}; then
            exit 0
          fi

          partition=$(findmnt --noheadings --output SOURCE ${lib.escapeShellArg efiSysMountPoint})
          disk=$(lsblk --noheadings --output PKNAME "$partition")
          number=$(lsblk --noheadings --output PARTN "$partition")

          efibootmgr --driver --create --full-dev-path \
            --disk "/dev/$disk" --part "$number" \
            --loader ${lib.escapeShellArg ("\\" + lib.replaceStrings [ "/" ] [ "\\" ] espPath)} \
            --label ${lib.escapeShellArg label} \
            --append-binary-args ${argumentsFile}
        '';
      };
    };
}
