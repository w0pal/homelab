{ pkgs, ... }:

{
  # ===========================================================================
  # systemd replacements for init/*.openrc
  # ===========================================================================

  # 9router - local LLM router on :20128
  systemd.services."9router" = {
    description = "9router local LLM router";
    wantedBy = [ "multi-user.target" ];
    serviceConfig = {
      User = "tomori";
      WorkingDirectory = "/home/tomori";
      ExecStart = "${pkgs.nodejs}/bin/node /home/tomori/.npm-global/lib/node_modules/9router/cli.js --no-browser -t";
      Restart = "on-failure";
      RestartSec = 5;
    };
  };

  # hermes-gateway - messaging gateway, default profile
  systemd.services.hermes-gateway = {
    description = "Hermes Agent messaging gateway";
    wantedBy = [ "multi-user.target" ];
    serviceConfig = {
      User = "tomori";
      WorkingDirectory = "/home/tomori/.hermes/hermes-agent";
      ExecStartPre = "/home/tomori/.hermes/selfbot-patch.sh";
      ExecStart = "/home/tomori/.hermes/hermes-agent/hermes --profile default gateway run --quiet";
      Restart = "on-failure";
      RestartSec = 5;
    };
  };

  # paseo - local agent control plane
  systemd.services.paseo = {
    description = "Paseo daemon";
    wantedBy = [ "multi-user.target" ];
    serviceConfig = {
      User = "tomori";
      WorkingDirectory = "/home/tomori";
      ExecStart = "${pkgs.paseo}/bin/paseo daemon run";
      Restart = "on-failure";
      RestartSec = 5;
    };
  };

  # portfolio-api - dev API behind the tailscale funnel /homelab-status
  systemd.services.portfolio-api = {
    description = "Portfolio dev API";
    wantedBy = [ "multi-user.target" ];
    serviceConfig = {
      User = "tomori";
      WorkingDirectory = "/home/tomori/storage/Projects/portfolio-web";
      ExecStart = "${pkgs.nodejs}/bin/node --env-file=.env scripts/dev-api.mjs";
      Restart = "on-failure";
      RestartSec = 5;
    };
  };

  # ===========================================================================
  # powertop tunings (oneshot, as root, like the old OpenRC script)
  # ===========================================================================
  systemd.services.powertop-tune = {
    description = "Apply low-power tunings";
    wantedBy = [ "multi-user.target" ];
    serviceConfig = {
      Type = "oneshot";
      ExecStart = "${pkgs.writeScript "powertop-tune" (builtins.readFile ../files/powertop-tune.sh)}";
    };
  };
}