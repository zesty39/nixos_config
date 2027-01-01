{
  config,
  inputs,
  lib,
  ...
}:

let
  icons = config.home-manager.users.zesty.gtk.iconTheme;
in
{
  services.gvfs.enable = true;

  xdg.portal = {
    extraPortals = [ config.home-manager.users.zesty.programs.luciole.package ];
    # Override Niri's GTK-only file chooser preference.
    config.niri."org.freedesktop.impl.portal.FileChooser" = lib.mkForce [
      "luciole"
      "gtk"
    ];
  };

  home-manager.users.zesty = {
    imports = [ inputs.luciole.homeModules.default ];
    programs.luciole.enable = true;

    xdg.dataFile."icons/${icons.name}/apps/scalable/dev.noctalia.luciole.svg".source =
      "${icons.package}/share/icons/${icons.name}/apps/scalable/system-file-manager.svg";

    xdg.mimeApps = {
      enable = true;
      defaultApplications."inode/directory" = [ "dev.noctalia.luciole.desktop" ];
    };
  };
}
