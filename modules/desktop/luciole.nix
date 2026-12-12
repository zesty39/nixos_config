{ config, inputs, ... }:

let
  icons = config.home-manager.users.zesty.gtk.iconTheme;
in
{
  services.gvfs.enable = true;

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
