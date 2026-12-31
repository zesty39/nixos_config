{ lib, pkgs, ... }:

{
  home-manager.users.zesty = {
    home.packages = [ pkgs.local.noctalia-rdp-connect ];

    programs.noctalia = {
      extraPackages = [ pkgs.local.noctalia-rdp-connect ];
      settings.plugins = {
        enabled = [ "zesty/rdp-connect" ];
        source = lib.mkAfter [
          {
            name = "rdp-connect";
            kind = "path";
            location = "${pkgs.local.noctalia-rdp-connect}/share/noctalia/plugins";
            enabled = true;
          }
        ];
      };
    };
  };
}
