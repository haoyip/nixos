{inputs, ...}: let
  shellPackages = pkgs:
    with pkgs; [
      # cli
      bacon
      bat
      caligula
      delta
      dua
      eza
      fastfetch
      fd
      ffmpeg
      fswatch
      fzf
      gpclient
      gptfdisk
      inotify-tools
      jaq
      lsof
      nmap
      pastel
      pciutils
      pgcli
      psmisc
      radeontop
      ripgrep
      rsync
      smartmontools
      speedtest-cli
      sshfs
      tealdeer
      unzip
      usbutils
      wakeonlan
      wl-clipboard
      xh
      yt-dlp
      zip

      # nix
      nh
      nix-output-monitor

      # dev
      bunyan-rs
      cargo-deny
      cargo-expand
      cargo-machete
      cargo-nextest
      cargo-outdated
      cargo-wizard
      just
      opencode
      opentofu
    ];

  batConfig = pkgs:
    pkgs.runCommandLocal "bat-config" {} ''
      mkdir -p $out
      ln -s ${pkgs.writeText "bat-config" "--theme=catppuccin-frappe"} $out/config
      ln -s ${./bat/themes} $out/themes
    '';

  btopConfig = pkgs:
    pkgs.writeText "btop.conf" ''
      color_theme = "tokyo-night"
      theme_background = True
      update_ms = 500
      vim_keys = True
    '';

  btopWrapped = pkgs:
    pkgs.symlinkJoin {
      name = "btop";
      paths = [pkgs.btop];

      nativeBuildInputs = [pkgs.makeWrapper];

      postBuild = ''
        wrapProgram $out/bin/btop --add-flags "-c ${btopConfig pkgs}"
      '';

      meta = pkgs.btop.meta;
    };

  yaziConfig = pkgs:
    pkgs.runCommandLocal "yazi-config" {} ''
      mkdir -p $out/plugins
      ln -s ${./yazi/yazi.toml} $out/yazi.toml
      ln -s ${./yazi/keymap.toml} $out/keymap.toml
      ln -s ${./yazi/theme.toml} $out/theme.toml
      ln -s ${pkgs.yaziPlugins.smart-enter} $out/plugins/smart-enter.yazi
    '';
in {
  perSystem = {
    pkgs,
    config,
    ...
  }: {
    packages.shell = pkgs.symlinkJoin {
      name = "shell";
      paths =
        shellPackages pkgs
        ++ [
          config.packages.fish

          pkgs.btop
          pkgs.yazi
        ];

      nativeBuildInputs = [
        pkgs.makeWrapper
      ];

      postBuild = ''
        wrapProgram $out/bin/fish --prefix PATH : $out/bin

        wrapProgram $out/bin/bat \
          --set-default BAT_CONFIG_DIR ${batConfig pkgs}

        wrapProgram $out/bin/btop \
          --add-flags "-c ${btopConfig pkgs}"

        wrapProgram $out/bin/yazi \
          --set-default YAZI_CONFIG_HOME ${yaziConfig pkgs}
      '';

      meta = config.packages.fish.meta // {mainProgram = "fish";};
    };
  };

  flake.nixosModules.shell = {pkgs, ...}: {
    imports = [
      inputs.self.nixosModules.fish
      inputs.self.nixosModules.yazi
    ];

    environment = {
      systemPackages = shellPackages pkgs ++ [(btopWrapped pkgs)];
      variables.BAT_CONFIG_DIR = "${batConfig pkgs}";
    };

    programs = {
      git = {
        enable = true;

        config = {
          user = {
            email = "haoyiphoh@gmail.com";
            name = "haoyiphoh";
          };

          init.defaultBranch = "main";

          core.pager = "delta";
          interactive.diffFilter = "delta --color-only";

          delta = {
            navigate = true;
            light = false;
            side-by-side = false;
          };

          merge.conflictstyle = "diff3";
          diff.colorMoved = "default";

          gpg.format = "ssh";
        };
      };

      lazygit = {
        enable = true;

        settings.git.diffRenderers = [
          {
            colorArg = "always";
            command = "delta --dark --paging=never";
          }
        ];
      };
    };
  };
}
