{self, inputs, ...}: {
  perSystem = {pkgs, ...}: {
    packages.yazi = inputs.wrapper-modules.wrappers.yazi.wrap {
      inherit pkgs;
      settings = {
        yazi = builtins.fromTOML (builtins.readFile ./yazi.toml);
        keymap = builtins.fromTOML (builtins.readFile ./keymap.toml);
        theme = builtins.fromTOML (builtins.readFile ./theme.toml);
      };
      plugins.smart-enter = pkgs.yaziPlugins.smart-enter;
    };
  };

  flake.nixosModules.yazi = {pkgs, ...}: let
    termfilechooserConfig = pkgs.writeText "termfilechooser-config" ''
      [filechooser]
      cmd=${pkgs.xdg-desktop-portal-termfilechooser}/share/xdg-desktop-portal-termfilechooser/yazi-wrapper.sh
      default_dir=$HOME
      env=TERMCMD='ghostty --title="File Chooser" -e'
      open_mode=suggested
      save_mode=last
    '';

    yaziDesktop = pkgs.makeDesktopItem {
      name = "yazi";
      desktopName = "Yazi";
      genericName = "File Manager";
      exec = "ghostty -e yazi";
      terminal = false;
      categories = ["System" "FileTools" "FileManager"];
      mimeTypes = ["inode/directory"];
      icon = "${./yazi.png}";
    };
  in {
    environment = {
      systemPackages = [
        self.packages.${pkgs.stdenv.hostPlatform.system}.yazi
        yaziDesktop
      ];

      # The portal checks $XDG_CONFIG_HOME, then /etc/xdg.
      etc."xdg/xdg-desktop-portal-termfilechooser/config".source = termfilechooserConfig;
    };
  };
}
