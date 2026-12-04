{ ... }:

{
  imports = [
    ./hardware-configuration.nix

    ../../modules/hardware/amd-gpu
    ../../modules/hardware/workstation-audio

    ../../modules/boot/secure-boot.nix

    ../../modules/users/jun2040

    ../../modules/profiles/interactive.nix

    ../../modules/roles/audio-workstation.nix
    ../../modules/roles/aarch64-emulator.nix
    ../../modules/roles/service-manager.nix

    ../../modules/features/fcitx5
    ../../modules/features/localisation/korean-fonts
    # ../../modules/features/services/caldav-mcp
    ../../modules/features/services/ollama-rocm
    ../../modules/features/services/odysseus
    # ../../modules/features/services/open-webui

    ../../modules/features/networking/kdeconnect.nix
  ];

  services.odysseus.enable = true;

  sops.defaultSopsFile = ../../secrets/workstation.yaml;

  networking.hostName = "nixos";

  # DO NOT CHANGE
  system.stateVersion = "25.11";
}
