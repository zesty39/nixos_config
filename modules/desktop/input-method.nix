{ config, pkgs, ... }:

let
  inherit (pkgs.local) vocotype;

  tabBindings = [
    {
      when = "composing";
      accept = "Tab";
      send = "Down";
    }
    {
      when = "composing";
      accept = "Shift+ISO_Left_Tab";
      send = "Up";
    }
  ];
in
{
  i18n.inputMethod = {
    enable = true;
    type = "fcitx5";
    fcitx5 = {
      waylandFrontend = true;
      addons = [
        vocotype
        (pkgs.fcitx5-rime.override {
          rimeDataPkgs = [
            pkgs.rime-ice
            pkgs.rime-japanese
          ];
        })
        (pkgs.catppuccin-fcitx5.override { withRoundedCorners = true; })
      ];
      settings = {
        globalOptions.Behavior.ActiveByDefault = true;
        inputMethod = {
          "Groups/0" = {
            Name = "Default";
            "Default Layout" = "us";
            DefaultIM = "rime";
          };
          "Groups/0/Items/0".Name = "rime";
          GroupOrder."0" = "Default";
        };
        addons.rime.globalSection.LatinModeNameFromSchema = true;
        addons.classicui.globalSection = {
          Theme = "catppuccin-mocha-mauve";
          DarkTheme = "catppuccin-mocha-mauve";
        };
      };
    };
  };

  environment.systemPackages = [ vocotype ];

  programs.ydotool.enable = true;
  users.users.zesty.extraGroups = [ config.programs.ydotool.group ];

  home-manager.users.zesty.home.file.".cache/modelscope/hub/models" = {
    source = pkgs.local.vocotype-models;
    recursive = true;
  };

  home-manager.users.zesty.xdg.dataFile = {
    "fcitx5/rime/default.custom.yaml".text = builtins.toJSON {
      patch = {
        __include = "rime_ice_suggestion:/";
        schema_list = map (schema: { inherit schema; }) [
          "rime_ice"
          "t9"
          "japanese"
        ];
        "key_binder/bindings/+" = tabBindings ++ [
          {
            when = "has_menu";
            accept = "minus";
            send = "Page_Up";
          }
          {
            when = "has_menu";
            accept = "equal";
            send = "Page_Down";
          }
        ];
      };
    };
    "fcitx5/rime/japanese.custom.yaml".text = builtins.toJSON {
      patch."switches/@0/states" = [
        "日"
        "英"
      ];
      patch."key_binder/bindings/+" = tabBindings;
    };
    "fcitx5/rime/rime_ice.custom.yaml".text = builtins.toJSON {
      # Fcitx uses the first character of the schema name for the non-Latin label.
      patch."schema/name" = "中文·雾凇拼音";
      patch."switches/@0/states" = [
        "中"
        "英"
      ];
      patch."switches/@0/reset" = 1;
    };
  };
}
