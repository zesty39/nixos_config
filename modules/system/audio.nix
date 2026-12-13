{
  config,
  lib,
  pkgs,
  ...
}:

let
  extraOutputs = config.hardware.audio.extraOutputs;

  pipewire = config.services.pipewire.package;
  # Codex bundles ALSA without NixOS support for the multi-architecture "libs" field.
  codexAlsaConfig = pkgs.writeText "codex-alsa.conf" ''
    pcm_type.pipewire { lib "${pipewire}/lib/alsa-lib/libasound_module_pcm_pipewire.so" }
    ctl_type.pipewire { lib "${pipewire}/lib/alsa-lib/libasound_module_ctl_pipewire.so" }
    <${pipewire}/share/alsa/alsa.conf.d/50-pipewire.conf>
    <${pipewire}/share/alsa/alsa.conf.d/99-pipewire-default.conf>
  '';

  multiOutputRule =
    device: outputs:
    let
      profile = pkgs.writeText "multi-output.conf" (
        ".include ${config.services.pipewire.package}/share/alsa-card-profile/mixer/profile-sets/default.conf\n"
        + lib.generators.toINI { } {
          # Keep a saved single-output profile from taking precedence.
          General.auto-profiles = "no";
          "Profile multi-output" = {
            description = "Multiple Stereo Outputs";
            output-mappings = lib.concatStringsSep " " ([ "analog-stereo" ] ++ outputs);
            input-mappings = "analog-stereo";
            priority = 10000;
          };
          "Profile analog-duplex" = {
            output-mappings = "analog-stereo";
            input-mappings = "analog-stereo";
            priority = 10;
          };
        }
      );
    in
    {
      matches = [ { "device.name" = device; } ];
      actions.update-props = {
        "api.alsa.use-ucm" = false;
        "device.profile-set" = "${profile}";
        "device.profile" = "multi-output";
      };
    };
in
{
  options.hardware.audio.extraOutputs = lib.mkOption {
    type = lib.types.attrsOf (lib.types.nonEmptyListOf lib.types.singleLineStr);
    default = { };
    description = "Additional ALSA mappings to expose alongside analog stereo, keyed by WirePlumber device name.";
  };

  config = {
    security.rtkit.enable = true;

    # The voice helper clears ALSA_CONFIG_PATH and looks in the standard FHS location.
    # Keep the link stable across generations and leave existing files untouched.
    environment.etc."alsa/codex-alsa.conf".source = codexAlsaConfig;
    systemd.tmpfiles.rules = [
      "L /usr/share/alsa/alsa.conf - - - - /etc/alsa/codex-alsa.conf"
    ];

    services.pipewire.wireplumber.extraConfig."51-multi-output" = lib.mkIf (extraOutputs != { }) {
      "monitor.alsa.rules" = lib.mapAttrsToList multiOutputRule extraOutputs;
    };
  };
}
