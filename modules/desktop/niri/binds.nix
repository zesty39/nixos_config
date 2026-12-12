{ lib }:

{
  # Applications and launcher
  "Mod+Return" = {
    hotkey-overlay.title = "Open Foot";
    action.spawn = "foot";
  };
  "Mod+W" = {
    hotkey-overlay.title = "Open Zen";
    action.spawn = "zen-beta";
  };
  "Mod+E" = {
    hotkey-overlay.title = "Open Luciole";
    action.spawn = "luciole";
  };
  "Mod+Slash" = {
    hotkey-overlay.title = "Open the Launcher";
    action.spawn = [
      "noctalia"
      "msg"
      "panel-toggle"
      "launcher"
    ];
  };

  # Window management
  "Alt+Tab" = {
    hotkey-overlay.title = "Switch Windows";
    action.spawn = [
      "noctalia"
      "msg"
      "window-switcher"
      "hold"
    ];
  };
  "Alt+Shift+Tab" = {
    hotkey-overlay.title = "Switch Windows Backward";
    action.spawn = [
      "noctalia"
      "msg"
      "window-switcher"
      "hold"
      "reverse"
    ];
  };
  "Mod+O" = {
    repeat = false;
    action.toggle-overview = [ ];
  };
  "Mod+Shift+C" = {
    repeat = false;
    action.close-window = [ ];
  };
  "Mod+H".action.focus-window-up-or-column-left = [ ];
  "Mod+L".action.focus-window-down-or-column-right = [ ];
  "Mod+Shift+H".action.move-column-left = [ ];
  "Mod+Shift+L".action.move-column-right = [ ];
  "Mod+Left".action.focus-column-left = [ ];
  "Mod+Right".action.focus-column-right = [ ];
  "Mod+Up".action.focus-window-up = [ ];
  "Mod+Down".action.focus-window-down = [ ];
  "Mod+Home".action.focus-column-first = [ ];
  "Mod+End".action.focus-column-last = [ ];
  "Mod+Shift+Home".action.move-column-to-first = [ ];
  "Mod+Shift+End".action.move-column-to-last = [ ];

  # Floating windows and columns
  "Mod+Space".action.toggle-window-floating = [ ];
  "Mod+Alt+Space".action.switch-focus-between-floating-and-tiling = [ ];
  "Mod+T".action.toggle-column-tabbed-display = [ ];
  "Mod+BracketLeft".action.consume-or-expel-window-left = [ ];
  "Mod+BracketRight".action.consume-or-expel-window-right = [ ];
  "Mod+Comma".action.consume-window-into-column = [ ];
  "Mod+Period".action.expel-window-from-column = [ ];

  # Window size and alignment
  "Mod+F".action.maximize-column = [ ];
  "Mod+Shift+F".action.fullscreen-window = [ ];
  "Mod+M".action.maximize-window-to-edges = [ ];
  "Mod+Ctrl+F".action.expand-column-to-available-width = [ ];
  "Mod+C".action.center-column = [ ];
  "Mod+Ctrl+C".action.center-visible-columns = [ ];
  "Mod+R".action.switch-preset-column-width = [ ];
  "Mod+Shift+R".action.switch-preset-window-height = [ ];
  "Mod+Alt+R".action.reset-window-height = [ ];
  "Mod+Minus".action.set-column-width = "-10%";
  "Mod+Equal".action.set-column-width = "+10%";
  "Mod+Shift+Minus".action.set-window-height = "-10%";
  "Mod+Shift+Equal".action.set-window-height = "+10%";

  # Workspaces
  "Mod+Tab".action.focus-workspace-previous = [ ];
  "Mod+J".action.focus-workspace-down = [ ];
  "Mod+K".action.focus-workspace-up = [ ];
  "Mod+Shift+J".action.move-window-to-workspace-down = [ ];
  "Mod+Shift+K".action.move-window-to-workspace-up = [ ];
  "Mod+Ctrl+J".action.move-column-to-workspace-down = [ ];
  "Mod+Ctrl+K".action.move-column-to-workspace-up = [ ];
  "Mod+Page_Down".action.focus-workspace-down = [ ];
  "Mod+Page_Up".action.focus-workspace-up = [ ];
  "Mod+Shift+Page_Down".action.move-workspace-down = [ ];
  "Mod+Shift+Page_Up".action.move-workspace-up = [ ];
  "Mod+Ctrl+Page_Down".action.move-column-to-workspace-down = [ ];
  "Mod+Ctrl+Page_Up".action.move-column-to-workspace-up = [ ];

  # Monitors
  "Mod+Alt+H".action.focus-monitor-left = [ ];
  "Mod+Alt+Shift+H".action.move-window-to-monitor-left = [ ];
  "Mod+Alt+Ctrl+H".action.move-column-to-monitor-left = [ ];
  "Mod+Alt+J".action.focus-monitor-down = [ ];
  "Mod+Alt+Shift+J".action.move-window-to-monitor-down = [ ];
  "Mod+Alt+Ctrl+J".action.move-column-to-monitor-down = [ ];
  "Mod+Alt+K".action.focus-monitor-up = [ ];
  "Mod+Alt+Shift+K".action.move-window-to-monitor-up = [ ];
  "Mod+Alt+Ctrl+K".action.move-column-to-monitor-up = [ ];
  "Mod+Alt+L".action.focus-monitor-right = [ ];
  "Mod+Alt+Shift+L".action.move-window-to-monitor-right = [ ];
  "Mod+Alt+Ctrl+L".action.move-column-to-monitor-right = [ ];

  # Mouse wheel
  "Mod+WheelScrollDown" = {
    cooldown-ms = 150;
    action.focus-workspace-down = [ ];
  };
  "Mod+WheelScrollUp" = {
    cooldown-ms = 150;
    action.focus-workspace-up = [ ];
  };
  "Mod+Ctrl+WheelScrollDown" = {
    cooldown-ms = 150;
    action.move-column-to-workspace-down = [ ];
  };
  "Mod+Ctrl+WheelScrollUp" = {
    cooldown-ms = 150;
    action.move-column-to-workspace-up = [ ];
  };
  "Mod+WheelScrollRight".action.focus-column-right = [ ];
  "Mod+WheelScrollLeft".action.focus-column-left = [ ];
  "Mod+Ctrl+WheelScrollRight".action.move-column-right = [ ];
  "Mod+Ctrl+WheelScrollLeft".action.move-column-left = [ ];
  "Mod+Shift+WheelScrollDown".action.focus-column-right = [ ];
  "Mod+Shift+WheelScrollUp".action.focus-column-left = [ ];
  "Mod+Ctrl+Shift+WheelScrollDown".action.move-column-right = [ ];
  "Mod+Ctrl+Shift+WheelScrollUp".action.move-column-left = [ ];

  # Screenshots
  "Mod+Alt+S".action.screenshot = [ ];
  "Mod+Shift+S".action.screenshot-screen = [ ];
  "Mod+Ctrl+S".action.screenshot-window = [ ];
  "Mod+S" = {
    hotkey-overlay.title = "Capture and Annotate a Region";
    action.spawn = [
      "noctalia"
      "msg"
      "screenshot-region"
      "--annotate"
    ];
  };

  # Audio, media and brightness
  "XF86AudioRaiseVolume" = {
    allow-when-locked = true;
    action.spawn-sh = "wpctl set-volume @DEFAULT_AUDIO_SINK@ 0.1+ -l 1.0";
  };
  "XF86AudioLowerVolume" = {
    allow-when-locked = true;
    action.spawn-sh = "wpctl set-volume @DEFAULT_AUDIO_SINK@ 0.1-";
  };
  "XF86AudioMute" = {
    allow-when-locked = true;
    action.spawn-sh = "wpctl set-mute @DEFAULT_AUDIO_SINK@ toggle";
  };
  "XF86AudioMicMute" = {
    allow-when-locked = true;
    action.spawn-sh = "wpctl set-mute @DEFAULT_AUDIO_SOURCE@ toggle";
  };
  "XF86AudioPlay" = {
    allow-when-locked = true;
    action.spawn = [
      "noctalia"
      "msg"
      "media"
      "toggle"
    ];
  };
  "XF86AudioStop" = {
    allow-when-locked = true;
    action.spawn = [
      "noctalia"
      "msg"
      "media"
      "stop"
    ];
  };
  "XF86AudioPrev" = {
    allow-when-locked = true;
    action.spawn = [
      "noctalia"
      "msg"
      "media"
      "previous"
    ];
  };
  "XF86AudioNext" = {
    allow-when-locked = true;
    action.spawn = [
      "noctalia"
      "msg"
      "media"
      "next"
    ];
  };
  "XF86MonBrightnessUp" = {
    allow-when-locked = true;
    action.spawn = [
      "brightnessctl"
      "--class=backlight"
      "set"
      "+10%"
    ];
  };
  "XF86MonBrightnessDown" = {
    allow-when-locked = true;
    action.spawn = [
      "brightnessctl"
      "--class=backlight"
      "set"
      "10%-"
    ];
  };

  # Session, accessibility and shortcuts
  "Mod+Ctrl+L" = {
    hotkey-overlay.title = "Lock the Screen";
    action.spawn = [
      "noctalia"
      "msg"
      "session"
      "lock"
    ];
  };
  "Mod+Alt+E".action.quit = [ ];
  "Mod+Alt+P".action.power-off-monitors = [ ];
  "Mod+Alt+Slash".action.show-hotkey-overlay = [ ];
  "Mod+Escape" = {
    allow-inhibiting = false;
    action.toggle-keyboard-shortcuts-inhibit = [ ];
  };
}
# Numbered workspaces
// lib.mergeAttrsList (
  map (n: {
    "Mod+${toString n}".action.focus-workspace = n;
    "Mod+Shift+${toString n}".action.move-column-to-workspace = n;
  }) (lib.range 1 9)
)
