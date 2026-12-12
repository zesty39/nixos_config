{ ... }:

{
  imports = [
    ./hardware-configuration.nix
    ./fingerprint.nix
    ../../features/development.nix
    ../../features/gaming.nix
    ../../features/noctalia-desktop.nix
  ];

  networking.hostName = "XPS13";
}
