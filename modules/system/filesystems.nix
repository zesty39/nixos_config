{
  boot.tmp.useTmpfs = true;
  zramSwap.enable = true;

  services.udisks2 = {
    enable = true;
    mountOnMedia = true;
  };

  fileSystems."/media" = {
    device = "tmpfs";
    fsType = "tmpfs";
    options = [ "mode=0755" "nosuid" "nodev" "size=16M" ];
  };
}
