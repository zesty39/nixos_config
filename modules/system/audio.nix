{
  config,
  lib,
  pkgs,
  ...
}:

let
  extraOutputs = config.hardware.audio.extraOutputs;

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
    services.pipewire.wireplumber.extraConfig."51-multi-output" = lib.mkIf (extraOutputs != { }) {
      "monitor.alsa.rules" = lib.mapAttrsToList multiOutputRule extraOutputs;
    };
  };
}
