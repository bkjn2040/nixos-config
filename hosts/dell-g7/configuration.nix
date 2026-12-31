{
  config,
  inputs,
  lib,
  pkgs,
  ...
}:

let
  hermesWithGoogle = inputs.hermes-agent.packages.${pkgs.stdenv.hostPlatform.system}.default.override {
    extraDependencyGroups = [ "google" ];
  };
  googleWorkspaceScripts = builtins.path {
    name = "hermes-google-workspace-scripts";
    path = inputs.hermes-agent + "/skills/productivity/google-workspace/scripts";
  };
  hermesPython = "${hermesWithGoogle.hermesVenv}/bin/python3";
  hermesGoogleDocs = pkgs.writeShellScriptBin "hermes-google-docs" ''
    exec ${hermesPython} ${googleWorkspaceScripts}/google_api.py docs "$@"
  '';
  hermesGoogleDocsAuth = pkgs.writeShellScriptBin "hermes-google-docs-auth" ''
    exec ${hermesPython} ${./hermes-google-docs-auth.py} ${googleWorkspaceScripts} "$@"
  '';
in
{
  imports = [
    # Include the results of the hardware scan.
    ./hardware-configuration.nix

    ../../modules/hardware/nvidia-gpu

    ../../modules/boot/systemd-boot.nix

    ../../modules/users/jun2040

    ../../modules/access/authorized-keys.nix
    ../../modules/access/nix-trusted-users.nix
    ../../modules/access/allow-sudo-without-password.nix

    ../../modules/profiles/headless.nix

    ../../modules/roles/hardware-monitor.nix

    ../../modules/features/services/minecraft-server
    inputs.hermes-agent.nixosModules.default
  ];

  networking.hostName = "dell-g7"; # Define your hostname.

  sops.secrets.hermes-env.sopsFile = ../../secrets/dell-g7.yaml;

  sops.secrets.hermes-github-app = {
    sopsFile = ../../secrets/dell-g7-hermes-github-app.sops.json;
    format = "binary";
    owner = "hermes";
    mode = "0400";
  };

  services.hermes-agent = {
    enable = true;
    package = hermesWithGoogle;
    addToSystemPackages = true;
    environmentFiles = [ config.sops.secrets.hermes-env.path ];
    hermesHomeFiles."skills/productivity/google-docs/SKILL.md" = ./hermes-google-docs-skill.md;
    settings = {
      auth.codex_login_flow = "device_code";
      model = {
        provider = "openai-codex";
        default = "gpt-6.2-sol";
      };
      fallback_providers = [
        {
          provider = "gemini";
          model = "gemini-3.5-flash-lite";
        }
      ];
      webapp = {
        enabled = true;
        host = "127.0.0.1";
        port = 9120;
        public_url = "https://dell-g7.tail12edd6.ts.net";
      };
    };
    extraPackages = [
      pkgs.gh
      hermesGoogleDocs
      hermesGoogleDocsAuth
      (import ./hermes-github.nix {
        inherit pkgs;
        keyPath = config.sops.secrets.hermes-github-app.path;
      })
    ];
  };

  systemd.services.hermes-agent.restartTriggers = [
    (builtins.toJSON config.services.hermes-agent.settings.webapp)
    config.sops.secrets.hermes-env.sopsFile
  ];

  systemd.services.hermes-webapp-serve =
    let
      tailscale = lib.getExe config.services.tailscale.package;
      webapp = config.services.hermes-agent.settings.webapp;
      serve = "${tailscale} serve --bg --yes --https=443";
    in
    {
      description = "Serve the Hermes Webapp on Tailscale";
      wantedBy = [ "multi-user.target" ];
      wants = [ "tailscaled.service" ];
      after = [
        "tailscaled.service"
        "hermes-agent.service"
      ];
      serviceConfig = {
        Type = "oneshot";
        RemainAfterExit = true;
        ExecStartPre = "${tailscale} wait --timeout=10s";
        ExecStart = "${serve} http://${webapp.host}:${toString webapp.port}";
        ExecStop = "${serve} off";
        TimeoutStartSec = "30s";
        Restart = "on-failure";
        RestartSec = "15s";
      };
    };

  services.logind.settings.Login = {
    HandleLidSwitch = "ignore";
    HandleLidSwitchExternalPower = "ignore";
    HandleLidSwitchDocked = "ignore";
  };

  # DO NOT CHANGE
  system.stateVersion = "25.11";
}
