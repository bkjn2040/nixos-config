{ inputs, pkgs, ... }:

let
  speedrunPort = 25566;
  worldReset = pkgs.fetchurl {
    url = "https://cdn.modrinth.com/data/xfwMgINI/versions/EUKxWvdT/WorldReset-2.0fix4.jar";
    hash = "sha256-VKosXPL+Sg2Khj9xi2M87tiqcVfw87RZHVf+QgaA2Io=";
  };
in
{
  imports = [ inputs.nix-minecraft.nixosModules.minecraft-servers ];

  nixpkgs.overlays = [ inputs.nix-minecraft.overlay ];

  users.users.jun2040.extraGroups = [ "minecraft" ];

  services.minecraft-servers = {
    enable = true;
    # Required to run the server: https://www.minecraft.net/eula
    eula = true;
    openFirewall = true;

    servers.paper = {
      enable = true;
      package = pkgs.paperServers.paper-26_3;
      jvmOpts = "-Xms2G -Xmx4G";

      serverProperties = {
        server-port = 25565;
        gamemode = "survival";
        difficulty = "hard";
        max-players = 20;
        motd = "2026 AAA Server";
        online-mode = true;
        white-list = false;
      };
    };

    servers.speedrun = {
      enable = true;
      package = pkgs.paperServers.paper-26_3;
      jvmOpts = "-Xms1G -Xmx4G";
      openFirewall = false;

      symlinks."plugins/WorldReset.jar" = worldReset;

      serverProperties = {
        server-port = speedrunPort;
        level-name = "speedrun";
        gamemode = "survival";
        difficulty = "hard";
        motd = "Speedrun";
        online-mode = true;
      };
    };
  };

  networking.firewall.interfaces.tailscale0.allowedTCPPorts = [ speedrunPort ];
}
