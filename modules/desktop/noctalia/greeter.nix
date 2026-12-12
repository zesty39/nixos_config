{ config, inputs, ... }:

let
  cursor = config.home-manager.users.zesty.home.pointerCursor;
  palette = (import ./palette.nix).dark;
in
{
  imports = [ inputs.noctalia-greeter.nixosModules.default ];

  services.displayManager.noctalia-greeter = {
    enable = true;
    settings.cursor = {
      theme = cursor.name;
      inherit (cursor) size;
      path = cursor.package;
    };
    settings.appearance = {
      scheme = "Synced";
      theme_mode = "dark";
      hide_logo = true;
      scheme_selector_position = "hidden";
      power_buttons_position = "bottom-right";
      wallpaper = {
        path = "${./dusk.png}";
        fill_mode = "crop";
        blur = 0.12;
        tint = 0.3;
      };
      palette =
        removeAttrs palette [
          "surface_container"
          "outline_variant"
          "terminal"
        ]
        // {
          surface_variant = palette.surface_container;
          outline = palette.outline_variant;
        };
    };
    settings.clock = {
      enabled = true;
      position = "above-panel";
      time_format = "{:%H:%M}";
      date_format = "%m月%d日  %A";
      time_font_size = 64;
      date_font_size = 16;
    };
    settings.session.default = "niri";
  };
}
