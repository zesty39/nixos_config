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
    hf-repo = "unsloth/Qwen3.5-0.8B-GGUF";
    hf-file = "Qwen3.5-0.8B-Q8_0.gguf";
  };
}
