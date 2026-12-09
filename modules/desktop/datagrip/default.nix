{config, ...}: let
  username = config.meta.username;
in {
  flake.modules.nixos.datagrip = {pkgs, ...}: {
    environment.systemPackages = [pkgs.datagrip];

    systemd.tmpfiles.rules = [
      "L+ /home/${username}/.config/ideavim/ideavimrc - - - - ${./ideavimrc}"
    ];
  };
}
