{config, ...}: let
  username = config.meta.username;
in {
  flake.modules.nixos.datagrip = {pkgs, ...}: {
    environment.systemPackages = [pkgs.jetbrains.datagrip];

    systemd.tmpfiles.rules = [
      "L+ /home/${username}/.config/ideavim/ideavimrc - - - - ${./ideavimrc}"
    ];
  };
}
