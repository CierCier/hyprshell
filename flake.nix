{
  description = "User environment for these dotfiles";

  # Input URLs match /etc/nixos so the first lock reuses the system's pins.
  inputs = {
    nixpkgs.url = "github:nixos/nixpkgs/nixos-26.11";
    noctalia.url = "github:noctalia-dev/noctalia";
    # quickshell.url = "git+https://git.outfoxxed.me/outfoxxed/quickshell";
    tg.url = "git+https://tangled.org/aly.codes/tg";
    hyprsm.url = "github:hyprwm/hyprsm";
    # Its own lock pins hyprtoolkit 0.8 but the code needs 0.9, so share hyprsm's
    hyprscreenshot = {
      url = "github:hyprwm/hyprscreenshot";
      inputs = {
        nixpkgs.follows = "hyprsm/nixpkgs";
        aquamarine.follows = "hyprsm/aquamarine";
        hyprgraphics.follows = "hyprsm/hyprgraphics";
        hyprtoolkit.follows = "hyprsm/hyprtoolkit";
        hyprutils.follows = "hyprsm/hyprutils";
      };
    };
  };

  outputs =
    { nixpkgs, ... }@inputs:
    let
      system = "x86_64-linux";
      pkgs = import nixpkgs {
        inherit system;
        config.allowUnfree = true; # rar
      };
    in
    {
      # nix profile add ~/.dots#cier-env, then: nix profile upgrade cier-env
      packages.${system} = {
        cier-env = import ./nix/cier-env.nix { inherit pkgs inputs; };
        default = inputs.self.packages.${system}.cier-env;
      };
      formatter.${system} = pkgs.nixfmt;
    };
}
