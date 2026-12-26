{
  description = "NixOS configurations for XPS13 and GTi13-Ultra";

  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs";

    vinput = {
      url = "github:vinput-universe/vinput";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    home-manager = {
      url = "github:nix-community/home-manager";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    nixvim = {
      url = "github:nix-community/nixvim";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    niri = {
      url = "git+https://github.com/sodiboo/niri-flake?shallow=1";
      inputs.nixpkgs-stable.follows = "nixpkgs";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    noctalia = {
      url = "github:noctalia-dev/noctalia";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    noctalia-greeter = {
      url = "github:noctalia-dev/noctalia-greeter";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    lamco-rdp-server.url = "https://github.com/lamco-admin/lamco-rdp-server/releases/download/v1.4.6/lamco-rdp-server-nix-1.4.6.tar.gz";
    luciole = {
      url = "github:noctalia-dev/luciole";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    zen-browser = {
      url = "github:0xc000022070/zen-browser-flake";
      inputs.nixpkgs.follows = "nixpkgs";
      inputs.home-manager.follows = "home-manager";
    };
    spicetify = {
      url = "git+https://github.com/Gerg-L/spicetify-nix?shallow=1";
      inputs.nixpkgs.follows = "nixpkgs";
    };
  };

  outputs =
    inputs:
    let
      mkHost = import ./libs/mk-host.nix { inherit inputs; };
      system = "x86_64-linux";
      overlay = final: _: {
        local = import ./packages {
          inherit (final) callPackage;
          vinput = inputs.vinput.packages.${final.stdenv.hostPlatform.system}.fcitx5-vinput;
        };
      };
      pkgs = inputs.nixpkgs.legacyPackages.${system}.extend overlay;
    in
    {
      nixosConfigurations = {
        xps13 = mkHost {
          host = ./hosts/xps13;
          profile = "base";
          stateVersion = "26.05";
        };
        gti13-ultra = mkHost {
          host = ./hosts/gti13-ultra;
          profile = "base";
          stateVersion = "26.05";
        };
      };

      overlays.default = overlay;
      packages.${system} = pkgs.local;
      formatter.${system} = pkgs.nixfmt;
    };
}
