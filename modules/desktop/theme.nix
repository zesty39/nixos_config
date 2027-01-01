{ pkgs, ... }:

let
  kdeTheme = pkgs.catppuccin-kde.override {
    flavour = [ "mocha" ];
    accents = [ "mauve" ];
  };
  theme = {
    name = "Catppuccin-GTK-Mauve-Dark";
    package = pkgs.magnetic-catppuccin-gtk.override {
      accent = [ "mauve" ];
      shade = "dark";
      size = "standard";
    };
  };
in
{
  environment.etc."xdg/kdeglobals".source =
    "${kdeTheme}/share/color-schemes/CatppuccinMochaMauve.colors";

  home-manager.users.zesty = {
    home.pointerCursor = {
      enable = true;
      name = "catppuccin-mocha-dark-cursors";
      package = pkgs.catppuccin-cursors.mochaDark;
      size = 24;
      gtk.enable = true;
    };

    gtk = {
      enable = true;
      colorScheme = "dark";
      inherit theme;
      gtk3.extraConfig.gtk-decoration-layout = ":close";
      gtk4.extraConfig.gtk-decoration-layout = ":close";
      gtk4.theme = theme;
      iconTheme = {
        name = "Colloid-Purple-Catppuccin-Dark";
        package = pkgs.colloid-icon-theme.override {
          schemeVariants = [ "catppuccin" ];
          colorVariants = [ "purple" ];
        };
      };
    };

    qt = {
      enable = true;
      platformTheme.name = "gtk3";
      style.name = "kvantum";
      kvantum = {
        enable = true;
        settings.General.theme = "catppuccin-mocha-mauve";
        themes = [
          (pkgs.catppuccin-kvantum.override {
            variant = "mocha";
            accent = "mauve";
          })
        ];
      };
    };
  };
}
