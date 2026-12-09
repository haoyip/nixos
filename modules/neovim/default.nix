{inputs, ...}: let
  variants = {
    default = [
      ./_nvf/base
    ];

    full = [
      ./_nvf/base
      ./_nvf/full
    ];
  };

  buildPlugin = pkgs: {
    name,
    src,
  }:
    pkgs.vimUtils.buildVimPlugin {
      pname = name;
      inherit src;
      version = toString (src.lastModifiedDate or "unstable");
      postInstall = ''
        rm -f "$out/deps"
      '';
    };

  mkNeovim = pkgs: variant:
    (inputs.nvf.lib.neovimConfiguration {
      inherit pkgs;

      extraSpecialArgs = {
        diffbanditPlugin = buildPlugin pkgs {
          name = "diffbandit";
          src = inputs.diffbandit;
        };
      };

      modules =
        [
          {
            _module.args = {
              lua = inputs.nixpkgs.lib.generators.mkLuaInline;
            };
          }
        ]
        ++ variants.${variant};
    }).neovim;

  mkNeovimAspect = variant: {pkgs, ...}: {
    programs.neovim = {
      enable = true;
      viAlias = true;
      vimAlias = true;
      defaultEditor = true;

      # The nvf wrapper only forwards part of `neovim-unwrapped.meta`.
      # Restore it so `programs.neovim` can inherit fields like `platforms`.
      package = (mkNeovim pkgs variant).overrideAttrs (old: {
        meta = pkgs.neovim-unwrapped.meta // (old.meta or {});
      });
    };
  };
in {
  perSystem = {pkgs, ...}: {
    packages = {
      nvim = mkNeovim pkgs "default";
      nvim-full = mkNeovim pkgs "full";

      default = mkNeovim pkgs "default";
      full = mkNeovim pkgs "full";
    };
  };

  flake.modules.nixos.neovim = mkNeovimAspect "default";
  flake.modules.nixos.neovim-full = mkNeovimAspect "full";
}
