{...}: {
  flake.modules.nixos.maintenance = {
    nix.gc = {
      automatic = true;
      dates = "Sun *-*-* 03:00:00";
      options = "--delete-older-than 14d";
      persistent = true;
    };

    systemd.services.nix-gc.serviceConfig = {
      Nice = 19;
      CPUSchedulingPolicy = "idle";
      IOSchedulingClass = "idle";
    };

    nix.settings.auto-optimise-store = true;
  };
}
