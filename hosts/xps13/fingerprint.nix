{ pkgs, ... }:

{
  services.fprintd = {
    enable = true;
    enablePam = false; # Noctalia's lock screen uses fprintd over D-Bus.
    package = pkgs.local.goodix53x5;
  };
}
