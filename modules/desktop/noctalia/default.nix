{
  config,
  inputs,
  lib,
  ...
}:

{
  imports = [ ./greeter.nix ];

  home-manager.users.zesty = {
    imports = [ inputs.noctalia.homeModules.default ];

    programs.noctalia = {
      enable = true;
      customPalettes."Catppuccin-Mocha-Mauve" = import ./palette.nix;

      settings = {
        shell.polkit_agent = true;
        shell.panel.open_near_click_control_center = true;
        keybinds = {
          left = [
            "left"
            "ctrl+h"
          ];
          down = [
            "down"
            "ctrl+j"
          ];
          up = [
            "up"
            "ctrl+k"
          ];
          right = [
            "right"
            "ctrl+l"
          ];
        };
        theme = {
          mode = "dark";
          shell_mode = "follow";
          pure_black_dark = false;
          source = "custom";
          custom_palette = "Catppuccin-Mocha-Mauve";
          templates = {
            enable_builtin_templates = true;
            builtin_ids = [ "luciole" ];
          };
        };
        wallpaper.default.path = "${./dusk.png}";
        weather.enabled = true;

        bar.main = import ./bar.nix;
        widget = {
          launcher = {
            glyph = "layout-grid";
            color = "primary";
          };
          workspaces = {
            style = "focus_hint";
            pill_scale = 0.65;
            active_pill_size = 2.0;
            show_labels = false;
            show_icons = false;
            empty_color = "outline_variant";
          };
          clock.format = "{:%m月%d日  %H:%M}";
          weather.show_condition = false;
          media.hide_when_no_media = true;
          tray.drawer = true;
          network.show_label = false;
          volume.peek = true;
          battery.peek = true;
          control-center = {
            glyph = "adjustments-horizontal";
            color = "primary";
          };
        };

        control_center.shortcuts = map (type: { inherit type; }) [
          "wifi"
          "bluetooth"
          "caffeine"
          "icefish/phone-connect:tile"
          "clipboard"
          "system"
        ];

        dock = import ./dock.nix {
          inherit lib;
          steamEnabled = config.programs.steam.enable;
        };
      };
    };
  };
}
