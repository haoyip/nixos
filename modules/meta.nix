{lib, ...}: {
  options.meta = {
    username = lib.mkOption {
      type = lib.types.str;
      default = "hao";
    };

    domain = lib.mkOption {
      type = lib.types.str;
      default = "tingb.xyz";
    };
  };

  config.systems = ["x86_64-linux"];
}
