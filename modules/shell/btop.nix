{inputs, ...}: {
  perSystem = {pkgs, ...}: {
    packages.btop = inputs.wrapper-modules.wrappers.btop.wrap {
      inherit pkgs;
      settings = {
        color_theme = "tokyo-night";
        theme_background = true;
        update_ms = 500;
        vim_keys = true;
      };
    };
  };
}
