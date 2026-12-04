{ config, inputs, ... }:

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

  services.hermes-agent = {
    enable = true;
    addToSystemPackages = true;
    settings = {
      auth.codex_login_flow = "device_code";
      model = {
        provider = "openai-codex";
        default = "gpt-6.2-sol";
      };
      webapp = {
        enabled = true;
        host = "127.0.0.1";
        port = 9120;
      };
    };
  };

  systemd.services.hermes-agent.restartTriggers = [
    (builtins.toJSON config.services.hermes-agent.settings.webapp)
  ];

  services.logind.settings.Login = {
    HandleLidSwitch = "ignore";
    HandleLidSwitchExternalPower = "ignore";
    HandleLidSwitchDocked = "ignore";
  };

  # DO NOT CHANGE
  system.stateVersion = "25.11";
}
