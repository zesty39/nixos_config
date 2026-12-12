{ pkgs, ... }:

{
  home-manager.users.zesty.programs.obsidian = {
    enable = true;
    vaults.personal = {
      target = "Documents/Obsidian";
      settings.themes = [ pkgs.local.obsidian-catppuccin ];
    };
  };
}
