{ config, lib, pkgs, ... }:

{
  imports = [ ./modules/default.nix ];

  # NixOS is glibc + systemd by default. Nothing here selects musl or
  # an alternate init, and there is no apk/OpenRC layer left after install.
  system.stateVersion = "25.05";

  # --- boot ----------------------------------------------------------------
  boot.loader.grub = {
    enable = true;
    device = "/dev/nvme0n1"; # verify with: lsblk
    efiSupport = true;
    efiInstallAsRemovable = false;
    useOSProber = false;
    configurationLimit = 10;
  };

  boot.kernel.sysctl."vm.swappiness" = 10;

  # --- networking -----------------------------------------------------------
  networking.hostName = "takamatsu";
  networking.useDHCP = true; # reserve 192.168.0.240 in the router
  networking.firewall.enable = true;
  networking.firewall.allowedTCPPorts = [ 22 80 443 ];

  # --- time / locale --------------------------------------------------------
  time.timeZone = "Asia/Jakarta";
  i18n.defaultLocale = "en_US.UTF-8";
  console.keyMap = "us";

  # --- ssh ------------------------------------------------------------------
  services.openssh = {
    enable = true;
    openFirewall = true;
    settings = {
      PermitRootLogin = "no";
      PasswordAuthentication = false;
      KbdInteractiveAuthentication = false;
    };
  };

  # --- user ------------------------------------------------------------------
  users.users.tomori = {
    isNormalUser = true;
    extraGroups = [ "wheel" "docker" ];
    openssh.authorizedKeys.keys = [
      "ssh-ed25519 REPLACE_WITH_YOUR_PUBLIC_KEY"
    ];
  };

  # --- nix -------------------------------------------------------------------
  nix.settings = {
    experimental-features = [ "nix-command" "flakes" ];
    trusted-users = [ "root" "tomori" ];
  };
  nix.gc.automatic = true;
  nix.gc.options = "--delete-older-than 14d";
  nix.optimise.automatic = true;
}