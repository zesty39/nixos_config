{ pkgs, ... }:

{
  environment.systemPackages = [ pkgs.distrobox ];
  environment.etc."distrobox/distrobox.conf".text = "container_generate_entry=0\n";
  virtualisation.podman.enable = true;
}
