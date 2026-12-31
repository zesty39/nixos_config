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
    matches = [ { app-id = "^org\\.wezfurlong\\.wezterm$"; } ];
    default-column-width = { };
  }
  {
    matches = [
      { title = "^Vinput Configuration$"; }
      { title = "^\\[Tauri Dev\\]"; }
      { app-id = "^org\\.kde\\.kdeconnect(\\..+)?$"; }
      { app-id = "(?i)^(org\\.gnome\\.)?zenity$"; }
      { app-id = "^xdg-desktop-portal-gtk$"; }
      {
        app-id = "^(zen-beta|firefox)$";
        title = "^(Library|我的足迹|Picture-in-Picture|画中画)$";
      }
      {
        app-id = "(?i)^(md\\.obsidian\\.)?obsidian$";
        title = "^(Settings|设置)( - .+ - Obsidian [0-9.]+)?$";
      }
    ];
    open-floating = true;
  }
  {
    matches = [ { app-id = "^dev\\.noctalia\\.luciole$"; } ];
    excludes = [
      {
        title = "^(Open File|Choose File|Select File|File Upload|Save File|Save As|Select Project Root|Open Folder|Pick Files|Pick a File|打开文件|选择文件|上传文件|保存文件|另存为|文件上传|打开文件夹)$";
      }
    ];
    open-floating = true;
  }
  {
    matches = [ { app-id = "(?i)^steam$"; } ];
    excludes = [ { title = "^Steam$"; } ];
    open-floating = true;
  }
]
