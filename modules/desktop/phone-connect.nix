{ config, pkgs, ... }:

{
  programs.kdeconnect.enable = true;

  home-manager.users.zesty.programs.noctalia = {
    extraPackages = [
      config.programs.kdeconnect.package
      pkgs.glib
    ];
    settings.plugins = {
      enabled = [ "icefish/phone-connect" ];
      source = [
        {
          name = "community";
          kind = "path";
          location = "${pkgs.local.noctalia-plugins}";
          enabled = true;
        }
      ];
    };
  };
}
