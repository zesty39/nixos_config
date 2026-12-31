{
  config,
  inputs,
  lib,
  pkgs,
  ...
}:

{
  imports = [
    ./greeter.nix
    ./mihomo-control.nix
    ./phone-connect.nix
    ./rdp-connect.nix
  ];

  system.checks = [
    (
      let
        home = config.home-manager.users.zesty;
        configFile = home.xdg.configFile."noctalia/config.toml".source;
      in
      pkgs.runCommand "validate-noctalia-config" { } ''
        export HOME="$TMPDIR"
        # Noctalia exits successfully even when it skips invalid settings.
        set -o pipefail
        ${lib.getExe home.programs.noctalia.package} config validate ${configFile} | tee "$out"
        if grep -q '^WARN[[:space:]]' "$out"; then
          exit 1
        fi
      ''
    )
  ];

  home-manager.users.zesty = {
    imports = [ inputs.noctalia.homeModules.default ];

    programs.noctalia = {
      enable = true;
      customPalettes."Catppuccin-Mocha-Mauve" = import ./palette.nix;

      settings = {
        plugins.source = [
          {
            name = "community";
            kind = "path";
            location = "${pkgs.local.noctalia-plugins}";
            enabled = true;
          }
        ];

        idle.behavior = {
          lock = {
            enabled = true;
            action = "lock";
            timeout = 600.0;
          };
          screen-off = {
            enabled = true;
            action = "screen_off";
            timeout = 900.0;
          };
        };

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

        plugins.enabled = [ "yocraft/custom-shortcut" ];
        plugin_settings."yocraft/custom-shortcut" = {
          label = "Vinput";
          icon = "microphone";
          onclick_cmd = lib.getExe' pkgs.local.fcitx5-vinput "vinput-gui";
        };

        control_center.shortcuts = map (type: { inherit type; }) [
          "wifi"
          "bluetooth"
          "caffeine"
          "icefish/phone-connect:tile"
          "clipboard"
          "yocraft/custom-shortcut:shortcut"
        ];

        dock = import ./dock.nix {
          inherit lib;
          steamEnabled = config.programs.steam.enable;
        };
      };
    };
  };
}
