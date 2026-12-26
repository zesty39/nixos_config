{
  config,
  lib,
  pkgs,
  ...
}:

{
  home-manager.users.zesty = lib.mkIf config.services.tailscale.enable {
    systemd.user.services.tailscale-systray = {
      Unit = {
        Description = "Tailscale system tray";
        PartOf = [ "graphical-session.target" ];
        After = [ "graphical-session-pre.target" ];
      };
      Service = {
        ExecStart = "${config.services.tailscale.package}/bin/tailscale systray --theme=light:nobg";
        Restart = "on-failure";
        RestartSec = 5;
      };
      Install.WantedBy = [ "graphical-session.target" ];
    };

    xdg.desktopEntries.tailscale = {
      name = "Tailscale";
      comment = "Start the Tailscale system tray";
      exec = "${pkgs.systemd}/bin/systemctl --user start tailscale-systray.service";
      icon = "network-vpn";
      categories = [ "Network" ];
    };
  };
}
