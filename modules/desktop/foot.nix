{
  home-manager.users.zesty = {
    programs.foot = {
      enable = true;
      settings.main = {
        font = "Hack Nerd Font Mono:size=12";
        pad = "16x12 center";
        selection-target = "both";
      };
      settings.url = {
        launch = "xdg-open \${url}";
        osc8-underline = "always";
      };
      settings.key-bindings = {
        show-urls-launch = "Control+Shift+o";
        show-urls-copy = "Control+Shift+y";
      };
      settings.cursor = {
        style = "underline";
        blink = true;
        underline-thickness = 2;
      };
      settings.csd = {
        preferred = "client";
        size = 36;
        font = "Noto Sans:style=Bold:size=11";
        color = "ff1e1e2e";
        button-width = 36;
        button-color = "ffeff1f5";
        button-minimize-color = "ff524a3e";
        button-maximize-color = "ff404f48";
        button-close-color = "ff603c50";
      };
      settings.colors-dark = {
        foreground = "cdd6f4";
        background = "1e1e2e";
        cursor = "1e1e2e f5e0dc";
        regular0 = "45475a";
        regular1 = "f38ba8";
        regular2 = "a6e3a1";
        regular3 = "f9e2af";
        regular4 = "89b4fa";
        regular5 = "f5c2e7";
        regular6 = "94e2d5";
        regular7 = "bac2de";
        bright0 = "585b70";
        bright1 = "f38ba8";
        bright2 = "a6e3a1";
        bright3 = "f9e2af";
        bright4 = "89b4fa";
        bright5 = "f5c2e7";
        bright6 = "94e2d5";
        bright7 = "a6adc8";
        selection-foreground = "cdd6f4";
        selection-background = "585b70";
      };
    };

    xdg.terminal-exec = {
      enable = true;
      settings.default = [ "foot.desktop" ];
    };
  };
}
