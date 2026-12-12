{
  networking.networkmanager.enable = true;
  users.users.zesty.extraGroups = [ "networkmanager" ];
}
