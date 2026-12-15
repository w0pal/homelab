{ config, lib, pkgs, ... }:

{
  # =====================================================================
  # PLACEHOLDER - DO NOT BOOT WITH THIS
  # =====================================================================
  # Generate the real one on the target during install:
  #
  #   nixos-generate-config --dir /etc/nixos
  #
  # and copy the file it produces over this one. The device UUIDs below
  # are deliberately fake so a stale copy cannot silently mount the wrong
  # disk.
  # =====================================================================

  imports = [ ];

  boot.initrd.availableKernelModules = [
    "nvme"
    "ext4"
    "xhci_pci"
    "usbhid"
    "sd_mod"
  ];

  boot.kernelModules = [ ];
  boot.extraModulePackages = [ ];

  fileSystems."/" = {
    device = "/dev/disk/by-uuid/REPLACE-ME-root";
    fsType = "ext4";
  };

  fileSystems."/boot/efi" = {
    device = "/dev/disk/by-uuid/REPLACE-ME-efi";
    fsType = "vfat";
    options = [
      "fmask=0077"
      "dmask=0077"
    ];
  };

  # Keep these if the disks are separate; wordcraft writes to both.
  fileSystems."/mnt/backup" = {
    device = "/dev/disk/by-uuid/REPLACE-ME-md0";
    fsType = "ext4";
  };
  fileSystems."/mnt/usb-sda" = {
    device = "/dev/disk/by-uuid/REPLACE-ME-usb";
    fsType = "ext4";
  };

  swapDevices = [
    {
      device = "/dev/disk/by-uuid/REPLACE-ME-swap";
    }
  ];

  networking.wireless.enable = false;

  hardware.cpu.intel.updateMicrocode = lib.mkDefault config.hardware.enableRedistributableFirmware;
}