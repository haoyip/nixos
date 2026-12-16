{self, ...}: let
  defaultPackages = pkgs:
    with pkgs; [
      delta
      eza
      fd
      fzf
      ripgrep
      rsync
      unzip
      zip
    ];

  fullPackages = pkgs:
    defaultPackages pkgs
    ++ (with pkgs; [
      # cli
      caligula
      dua
      fastfetch
      ffmpeg
      fswatch
      gpclient
      gptfdisk
      inotify-tools
      jaq
      lsof
      nh
      nix-output-monitor
      nmap
      pastel
      pciutils
      pgcli
      psmisc
      radeontop
      smartmontools
      speedtest-cli
      sshfs
      tealdeer
      usbutils
      wakeonlan
      wl-clipboard
      xh
      yt-dlp
      zellij

      # dev
      bacon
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
    ]);

  variants = {
    default = defaultPackages;
    full = fullPackages;
  };

  mkShellBundle = {
    pkgs,
    variant,
    self',
  }:
    pkgs.symlinkJoin {
      name = "shell-${variant}";

      paths =
        variants.${variant} pkgs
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

  mkShellAspect = variant: {pkgs, ...}: {
    # The shell aspect is a bundle: hosts only need to import `shell`.
    imports = [
      self.nixosModules.fish
      self.nixosModules.yazi
    ];

    environment.systemPackages =
      variants.${variant} pkgs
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
in {
  perSystem = {
    pkgs,
    self',
    ...
  }: {
    packages = {
      shell = mkShellBundle {
        inherit pkgs self';
        variant = "default";
      };

      shell-full = mkShellBundle {
        inherit pkgs self';
        variant = "full";
      };
    };
  };

  flake.nixosModules.shell = mkShellAspect "default";
  flake.nixosModules.shell-full = mkShellAspect "full";
}
