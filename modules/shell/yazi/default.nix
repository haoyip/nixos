{...}: {
  flake.nixosModules.yazi = {pkgs, ...}: let
    yaziConfig = pkgs.runCommandLocal "yazi-config" {} ''
      mkdir -p $out/plugins
      ln -s ${./yazi.toml} $out/yazi.toml
      ln -s ${./keymap.toml} $out/keymap.toml
      ln -s ${./theme.toml} $out/theme.toml
      ln -s ${pkgs.yaziPlugins.smart-enter} $out/plugins/smart-enter.yazi
    '';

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
        pkgs.yazi
        yaziDesktop
      ];

      # Yazi reads its config dir directly, so no files in $HOME are needed.
      variables.YAZI_CONFIG_HOME = "${yaziConfig}";

      # The portal checks $XDG_CONFIG_HOME, then /etc/xdg.
      etc."xdg/xdg-desktop-portal-termfilechooser/config".source = termfilechooserConfig;
    };
  };
}
