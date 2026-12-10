{...}: {
  flake.nixosModules.zen-configuration = {...}: {
    networking.hostName = "zen";
  };
}
