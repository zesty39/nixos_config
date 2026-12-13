{ pkgs, ... }:

{
  home-manager.users.zesty.programs.noctalia = {
    extraPackages = [ pkgs.jq ];
    settings = {
      plugins.enabled = [ "mdj2812/mihomo-control" ];
      widget.mihomo-control = {
        type = "mdj2812/mihomo-control:widget";
        label_content = "none";
      };
    };
  };
}
