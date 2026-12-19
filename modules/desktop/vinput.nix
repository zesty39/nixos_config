{ pkgs, ... }:

let
  vinput = pkgs.local.fcitx5-vinput;
in
{
  i18n.inputMethod.fcitx5.addons = [ vinput ];
  i18n.inputMethod.fcitx5.settings.addons.vinput.globalSection.MenuKey = "";
  environment.systemPackages = [ vinput ];
  services.dbus.packages = [ vinput ];
  services.udev.packages = [ vinput ];
  systemd.packages = [ vinput ];
}
