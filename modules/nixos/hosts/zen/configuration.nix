{...}: {
  flake.modules.nixos.zen-configuration = {...}: {
    networking.hostName = "zen";
  };
}
