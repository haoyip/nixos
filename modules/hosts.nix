{
  inputs,
  lib,
  ...
}: let
  system = "x86_64-linux";

  pkgs = import inputs.nixpkgs {
    inherit system;
    config.allowUnfree = true;
  };

  mkSystem = modules:
    lib.nixosSystem {
      inherit modules system pkgs;
    };

  commonAspects = with inputs.self.modules.nixos; [
    common-configuration
    maintenance
    common-scripts
    sops
  ];

  shellAspects = with inputs.self.modules.nixos; [
    shell
    bacon
    btop
    fish
    yazi
  ];

  desktopAspects = with inputs.self.modules.nixos; [
    desktop
    datagrip
    easyeffects
    game
    ghostty
    gtk
    mime
    niri
  ];
in {
  flake.nixosConfigurations = {
    b450 = mkSystem (
      commonAspects
      ++ shellAspects
      ++ (with inputs.self.modules.nixos; [
        b450-anki-sync-server
        b450-backup
        b450-caddy
        b450-configuration
        b450-hardware-configuration
        b450-immich
        b450-jellyfin
        b450-opencloud
        b450-openssh
        b450-samba
        b450-scripts
        b450-ssh
        b450-update-ddns
        b450-vaultwarden
        b450-wireguard
        neovim
      ])
    );

    zen = mkSystem (
      commonAspects
      ++ shellAspects
      ++ desktopAspects
      ++ (with inputs.self.modules.nixos; [
        zen-backup
        zen-configuration
        zen-hardware-configuration
        zen-scripts
        zen-ssh
        zen-virtualisation
        zen-wireguard
        neovim-full
      ])
    );
  };
}
