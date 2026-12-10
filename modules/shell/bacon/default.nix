{config, ...}: let
  username = config.meta.username;
in {
  flake.nixosModules.bacon = {pkgs, ...}: {
    environment.systemPackages = [pkgs.bacon];

    systemd.tmpfiles.rules = [
      "L+ /home/${username}/.config/bacon/prefs.toml - - - - ${./prefs.toml}"
    ];
  };
}
