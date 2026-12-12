{ pkgs, ... }:

{
  environment.systemPackages = with pkgs; [
    local.animeko
    celluloid
    libreoffice-stable
    xdg-utils
    xdotool
  ];
}
