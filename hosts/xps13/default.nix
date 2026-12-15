{ pkgs, ... }:

{
  imports = [
    ./hardware-configuration.nix
    ./fingerprint.nix
    ../../features/development.nix
    ../../features/gaming.nix
    ../../features/noctalia-desktop.nix
  ];

  networking.hostName = "XPS13";
  services.llama-cpp.settings = {
    alias = "Qwen/Qwen3.5-0.8B";
    model = "${pkgs.local.qwen3_5-0_8b}";
  };
}
