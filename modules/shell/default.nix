{self, ...}: let
  shellPackages = pkgs:
    with pkgs; [
      # cli
      bacon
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
in {
  perSystem = {
    pkgs,
    self',
    ...
  }: {
    packages.shell = pkgs.symlinkJoin {
      name = "shell";
      paths =
        shellPackages pkgs
        ++ [
          self'.packages.bat
          self'.packages.btop
          self'.packages.fish
          self'.packages.yazi
        ];

      nativeBuildInputs = [
        pkgs.makeWrapper
      ];

      # `nix run` execs bin/fish without adding the package to PATH.
      postBuild = ''
        wrapProgram $out/bin/fish --prefix PATH : $out/bin
      '';

      meta = self'.packages.fish.meta // {mainProgram = "fish";};
    };
  };

  flake.nixosModules.shell = {pkgs, ...}: {
    # The shell aspect is a bundle: hosts only need to import `shell`.
    imports = [
      self.nixosModules.fish
      self.nixosModules.yazi
    ];

    environment.systemPackages =
      shellPackages pkgs
      ++ [
        self.packages.${pkgs.stdenv.hostPlatform.system}.bat
        self.packages.${pkgs.stdenv.hostPlatform.system}.btop
      ];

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
