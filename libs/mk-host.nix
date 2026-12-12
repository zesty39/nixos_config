{ inputs }:
{
  host,
  stateVersion,
  profile ? "core",
}:
let
  profiles = {
    core = ../features/core.nix;
    base = ../features/base.nix;
  };
in
inputs.nixpkgs.lib.nixosSystem {
  specialArgs = {
    inherit inputs;
  };

  modules = [
    inputs.home-manager.nixosModules.home-manager
    profiles.${profile}
    {
      nixpkgs.overlays = [ inputs.self.overlays.default ];
      home-manager.useGlobalPkgs = true;
      home-manager.useUserPackages = true;
      home-manager.backupFileExtension = "hm-backup";
      home-manager.users.zesty.home.stateVersion = stateVersion;
      system.stateVersion = stateVersion;
    }
    host
  ];
}
