{ pkgs, ... }:

{
  environment.systemPackages = with pkgs; [
    android-tools
    dtc
    mtdutils
    ubootTools
  ];
}
