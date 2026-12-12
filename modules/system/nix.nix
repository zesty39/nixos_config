{ config, pkgs, ... }:

{
  environment.systemPackages = [
    (pkgs.local.nix-temp-run.override { nix = config.nix.package; })
  ];

  nix.settings.experimental-features = [
    "nix-command"
    "flakes"
  ];
  nix.gc = {
    automatic = true;
    dates = "weekly";
    options = "--delete-older-than 7d";
  };
  nixpkgs.config.allowUnfree = true;
}
