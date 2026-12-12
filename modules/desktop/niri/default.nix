{
  config,
  inputs,
  pkgs,
  ...
}:

let
  cursor = config.home-manager.users.zesty.home.pointerCursor;
in
{
  programs.niri = {
    enable = true;
    useNautilus = false;
  };

  environment.systemPackages = with pkgs; [
    brightnessctl
    local.xwayland-satellite
  ];

  home-manager.users.zesty = {
    imports = [ inputs.niri.homeModules.config ];
    programs.niri = {
      inherit (config.programs.niri) package;
      settings = {
        spawn-at-startup = [ { argv = [ "noctalia" ]; } ];
        hotkey-overlay.skip-at-startup = true;
        screenshot-path = "~/Pictures/Screenshots/Screenshot from %Y-%m-%d %H-%M-%S.png";
        cursor = {
          theme = cursor.name;
          inherit (cursor) size;
        };
        input = {
          keyboard = {
            xkb.options = "ctrl:nocaps";
            numlock = true;
          };
          touchpad = {
            tap = true;
            natural-scroll = true;
          };
        };
        layout = {
          always-center-single-column = true;
          default-column-width.proportion = 0.5;
          preset-column-widths = map (proportion: { inherit proportion; }) [
            0.33333
            0.5
            0.66667
          ];
          focus-ring = {
            width = 2;
            active.color = "#cba6f7";
            inactive.color = "#505050";
          };
        };
        window-rules = import ./window-rules.nix;
        binds = import ./binds.nix { inherit (pkgs) lib; };
      };
    };
  };
}
