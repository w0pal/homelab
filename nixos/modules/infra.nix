{ pkgs, ... }:

{
  # --- daemons that already have NixOS modules --------------------------------
  services.tailscale = {
    enable = true;
    useRoutingFeatures = "none";
    extraUpFlags = [ "--accept-dns=false" ];
    disableTaildrop = true;
  };

  services.redis.servers."main".enable = true;

  # Keep Docker so the existing compose stacks can move over unchanged.
  # Podman-only local images (homelab-fetch, homelab-shell) need rebuilding.
  virtualisation.docker.enable = true;
}