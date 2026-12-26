let
  hdmi = "HDMI-A-1";
  displayPort = "DP-2";
in
{
  imports = [
    ./hardware-configuration.nix
    ../../features/development.nix
    ../../features/gaming.nix
    ../../features/noctalia-desktop.nix
  ];

  networking.hostName = "GTi13-Ultra";
  boot.initrd.kernelModules = [ "i915" ];

  feature.desktop.rdp = true;

  services.llama-cpp.settings = {
    alias = "Qwen/Qwen3.5-4B";
    hf-repo = "unsloth/Qwen3.5-4B-GGUF";
    hf-file = "Qwen3.5-4B-Q4_K_M.gguf";
  };

  hardware.audio.extraOutputs."alsa_card.pci-0000_00_1f.3" = [
    "hdmi-stereo"
    "hdmi-stereo-extra1"
  ];

  services.displayManager.noctalia-greeter.settings.output = {
    name = displayPort;
    # The preferred HDMI mode is 2560x1600, so the rotated screen is 1600 pixels wide.
    layout = "${hdmi}:0,0; ${displayPort}:1600,0";
    transforms = "${hdmi}:90; ${displayPort}:normal";
    scales = "${hdmi}:1; ${displayPort}:1";
    refresh_rate = "${hdmi}:60; ${displayPort}:120";
  };

  home-manager.users.zesty.programs.niri.settings.outputs = {
    ${displayPort} = {
      mode = {
        width = 2560;
        height = 1440;
        refresh = 119.998;
      };
      scale = 1;
      position = {
        x = 1050;
        y = 0;
      };
      focus-at-startup = true;
    };
    ${hdmi} = {
      mode = {
        width = 1680;
        height = 1050;
        refresh = 59.883;
      };
      scale = 1;
      transform.rotation = 90;
      position = {
        x = 0;
        y = 0;
      };
    };
  };
}
