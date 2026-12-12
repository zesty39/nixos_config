{ pkgs, ... }:

{
  boot.loader.systemd-boot.enable = true;
  boot.loader.timeout = 0;
  boot.loader.efi.canTouchEfiVariables = true;
  boot.consoleLogLevel = 0;
  boot.kernelParams = [
    "quiet"
    "systemd.show_status=false"
    "rd.systemd.show_status=false"
    "rd.udev.log_level=0"
    "udev.log_priority=0"
    "vt.global_cursor_default=0"
  ];
  boot.plymouth = {
    enable = true;
    theme = "catppuccin-mocha";
    logo = pkgs.runCommand "transparent.png" { } ''
      ${pkgs.imagemagick}/bin/magick -size 1x1 xc:none PNG32:$out
    '';
    themePackages = [ (pkgs.catppuccin-plymouth.override { variant = "mocha"; }) ];
  };
}
