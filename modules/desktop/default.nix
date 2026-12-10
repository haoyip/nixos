{...}: {
  flake.modules.nixos.desktop = {pkgs, ...}: let
    # nixpkgs wraps anydesk with `--prefix GDK_BACKEND : x11`, which yields
    # `x11:wayland` when GDK_BACKEND is already set. GTK only accepts
    # comma-separated backends, so force `x11` outright.
    anydesk = pkgs.anydesk.overrideAttrs (old: {
      postFixup = ''
        patchelf \
          --set-interpreter $(cat $NIX_CC/nix-support/dynamic-linker) \
          $out/bin/anydesk

        wrapProgram $out/bin/anydesk \
          --prefix PATH : ${
          pkgs.lib.makeBinPath [
            pkgs.lsb-release
            pkgs.pciutils
          ]
        } \
          --set GDK_BACKEND x11 \
          --suffix PATH : ${pkgs.lib.makeBinPath [pkgs.net-tools]} \
          --set GTK_THEME Adwaita --set GDK_SCALE 2 \
          --prefix LD_LIBRARY_PATH : ${pkgs.lib.makeLibraryPath old.buildInputs}
      '';
    });
  in {
    environment.systemPackages = with pkgs; [
      # desktop apps
      anki
      anydesk
      aseprite
      godot
      imv
      jellyfin-mpv-shim
      krita
      libreoffice
      librewolf
      mpv
      musescore
      obs-studio
      qbittorrent
      readest
      remmina
      ungoogled-chromium
      vlc
      wireshark
    ];

    programs.kdeconnect.enable = true;

    fonts = {
      fontconfig = {
        enable = true;
        subpixel.rgba = "rgb";
        hinting.style = "slight";
      };

      packages = with pkgs; [
        liberation_ttf
        maple-mono.NF
        noto-fonts
        noto-fonts-cjk-sans
        noto-fonts-color-emoji
      ];
    };

    i18n.inputMethod = {
      enable = true;
      type = "fcitx5";

      fcitx5 = {
        waylandFrontend = true;

        addons = with pkgs; [
          qt6Packages.fcitx5-chinese-addons
          qt6Packages.fcitx5-configtool
        ];
      };
    };
  };
}
