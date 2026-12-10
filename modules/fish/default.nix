{
  config,
  inputs,
  self,
  ...
}: let
  inherit (inputs.nixpkgs) lib;

  username = config.meta.username;

  starshipSettings = {
    add_newline = false;
  };

  starshipConfig = pkgs: (pkgs.formats.toml {}).generate "starship.toml" starshipSettings;

  mkFish = pkgs: let
    # On NixOS these hooks come from `programs.starship` and `programs.direnv`.
    # A standalone package has no NixOS module behind it, so fold the same
    # setup into the shell configuration, guarded so non-interactive shells
    # stay cheap.
    shellConfig = pkgs.writeText "fish-config.fish" ''
      if status is-interactive
        if test "$TERM" != dumb
          # Don't override a config the user already selected.
          set -q STARSHIP_CONFIG; or set STARSHIP_CONFIG "$HOME/.config/starship.toml"
          if not test -f "$STARSHIP_CONFIG"
            set -x STARSHIP_CONFIG ${starshipConfig pkgs}
          end

          ${lib.getExe pkgs.starship} init fish | source
        end

        ${lib.getExe pkgs.direnv} hook fish | source
        ${lib.getExe pkgs.zoxide} init --cmd cd fish | source

        ${builtins.readFile ./config.fish}
      end
    '';

    configData = pkgs.runCommandLocal "fish-config" {} ''
      install -D -m 0644 ${shellConfig} $out/share/fish/vendor_conf.d/zz-fish-config.fish
    '';

    plugins = [pkgs.fishPlugins.fzf-fish];

    runtimeDeps = with pkgs; [
      direnv
      fzf
      starship
      zoxide
    ];
  in
    pkgs.symlinkJoin {
      name = "fish";
      paths = [pkgs.fish];

      nativeBuildInputs = [pkgs.makeWrapper];

      postBuild = ''
        wrapProgram $out/bin/fish \
          --prefix PATH : ${lib.makeBinPath runtimeDeps} \
          --prefix XDG_DATA_DIRS : ${lib.makeSearchPath "share" (plugins ++ [configData])}
      '';

      meta = pkgs.fish.meta // {mainProgram = "fish";};

      # Let `users.users.<name>.shell` accept the wrapper as a shell.
      shellPath = pkgs.fish.shellPath;
    };
in {
  perSystem = {pkgs, ...}: {
    packages.fish = mkFish pkgs;
  };

  flake.nixosModules.fish = {
    pkgs,
    lib,
    ...
  }: let
    fish = self.packages.${pkgs.stdenv.hostPlatform.system}.fish;
  in {
    users.users.${username}.shell = fish;

    programs.fish = {
      enable = true;
      package = fish;

      # The package sources its configuration before /etc/fish/config.fish, so
      # drop the default NixOS `ls` alias that would shadow ours.
      shellAliases.ls = lib.mkForce null;
    };

    programs.starship = {
      enable = true;
      settings = starshipSettings;
    };

    programs.direnv.enable = true;
    programs.zoxide.enable = true;
  };
}
