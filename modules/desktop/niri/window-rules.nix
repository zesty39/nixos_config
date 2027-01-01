[
  {
    geometry-corner-radius = {
      top-left = 12.0;
      top-right = 12.0;
      bottom-left = 12.0;
      bottom-right = 12.0;
    };
    clip-to-geometry = true;
  }
  {
    matches = [
      { title = "^Vinput Configuration$"; }
      { title = "^\\[Tauri Dev\\]"; }
      { app-id = "^org\\.kde\\.kdeconnect(\\..+)?$"; }
      { app-id = "(?i)^(org\\.gnome\\.)?zenity$"; }
      { title = "(?i)\\bzenity\\b"; }
      { app-id = "^xdg-desktop-portal-gtk$"; }
      { app-id = "^dev\\.noctalia\\.luciole(-chooser)?$"; }
      {
        app-id = "^(zen-beta|firefox)$";
        title = "^(Library|我的足迹|Picture-in-Picture|画中画)$";
      }
      {
        app-id = "(?i)^(md\\.obsidian\\.)?obsidian$";
        title = "^(Settings|设置)( - .+ - Obsidian [0-9.]+)?$";
      }
      { app-id = "^com\\.example\\."; }
    ];
    open-floating = true;
  }
  {
    matches = [ { app-id = "(?i)^steam$"; } ];
    excludes = [ { title = "^Steam$"; } ];
    open-floating = true;
  }
]
