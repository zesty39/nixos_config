{
  imports = [
    ./hardware-configuration.nix
    ./fingerprint.nix
    ../../features/development.nix
    ../../features/gaming.nix
    ../../features/noctalia-desktop.nix
  ];

  networking.hostName = "XPS13";

  home-manager.users.zesty.programs.niri.settings.outputs."eDP-1".scale = 1.0;
  services.displayManager.noctalia-greeter.settings.output.scales = "eDP-1:1";

  services.llama-cpp.settings = {
    alias = "Qwen/Qwen3.5-0.8B";
    hf-repo = "unsloth/Qwen3.5-0.8B-GGUF";
    hf-file = "Qwen3.5-0.8B-Q8_0.gguf";
  };
}
