{ inputs, config, ... }:
let
  userCffnpwr = config.dotfiles.users.cffnpwr;
in
{
  flake.modules.nixos."hosts/cpwr-game" =
    { pkgs, ... }:
    {
      imports = [ inputs.home-manager.nixosModules.home-manager ];

      nixpkgs.hostPlatform = "x86_64-linux";

      hardware = {
        enableRedistributableFirmware = true;
        cpu.intel.updateMicrocode = true;
      };

      boot = {
        initrd.availableKernelModules = [
          "xhci_pci"
          "ahci"
          "nvme"
          "usbhid"
          "usb_storage"
          "sd_mod"
        ];
        kernelModules = [ "kvm-intel" ];
        loader = {
          systemd-boot.enable = true;
          efi.canTouchEfiVariables = true;
        };
        kernelPackages = pkgs.linuxPackages_latest;
      };

      networking.interfaces.enp61s0.wakeOnLan.enable = true;

      fileSystems = {
        "/boot" = {
          device = "/dev/disk/by-uuid/989C-00BA";
          fsType = "vfat";
          options = [
            "fmask=0077"
            "dmask=0077"
          ];
        };
        "/" = {
          device = "/dev/disk/by-uuid/8d82b434-9ed4-4e99-a252-72cac329fcb8";
          fsType = "btrfs";
        };
        "/home" = {
          device = "/dev/disk/by-uuid/8d82b434-9ed4-4e99-a252-72cac329fcb8";
          fsType = "btrfs";
          options = [ "subvol=home" ];
        };
        "/nix" = {
          device = "/dev/disk/by-uuid/8d82b434-9ed4-4e99-a252-72cac329fcb8";
          fsType = "btrfs";
          options = [ "subvol=nix" ];
        };
      };

      home-manager.users.${userCffnpwr.username}.imports =
        builtins.attrValues config.flake.modules.homeManager;
    };
}
