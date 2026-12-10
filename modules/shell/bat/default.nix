{inputs, ...}: {
  perSystem = {
    pkgs,
    self',
    ...
  }: {
    packages.bat = inputs.wrapper-modules.wrappers.bat.wrap {
      inherit pkgs;
      settings.theme = "catppuccin-frappe";
      themes."catppuccin-frappe.tmTheme" = ./themes/catppuccin-frappe.tmTheme;
    };
  };
}
