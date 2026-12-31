{ config, pkgs, ... }:

{
  programs.kdeconnect.enable = true;

  home-manager.users.zesty.programs.noctalia = {
    extraPackages = [
      config.programs.kdeconnect.package
      pkgs.glib
      pkgs.zenity
    ];
    settings.plugins.enabled = [ "icefish/phone-connect" ];
  };
}
