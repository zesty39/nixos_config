{ lib, steamEnabled }:

{
  enabled = true;
  position = "bottom";
  icon_size = 42;
  radius = 20;
  smart_auto_hide = true;
  reserve_space = false;
  pinned = [
    "foot"
    "zen-beta"
    "dev.noctalia.luciole"
    "md.obsidian.Obsidian"
    "org.kicad.kicad"
    "spotify"
  ]
  ++ lib.optional steamEnabled "steam"
  ++ [ "animeko" ];
}
