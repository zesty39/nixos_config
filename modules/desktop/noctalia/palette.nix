{
  version = 2;
  base = "Catppuccin";
  dark = {
    primary = "#cba6f7";
    on_primary = "#1e1e2e";
    secondary = "#b4befe";
    on_secondary = "#1e1e2e";
    tertiary = "#89dceb";
    on_tertiary = "#1e1e2e";
    error = "#f38ba8";
    on_error = "#1e1e2e";
    surface = "#1e1e2e";
    on_surface = "#cdd6f4";
    surface_container = "#313244";
    on_surface_variant = "#a6adc8";
    outline_variant = "#6c7086";
    shadow = "#11111b";
    hover = "#45475a";
    on_hover = "#cdd6f4";
    terminal = rec {
      background = "#1e1e2e";
      foreground = "#cdd6f4";
      cursor = "#cba6f7";
      cursor_text = background;
      selection_bg = "#585b70";
      selection_fg = foreground;
      normal = {
        black = "#45475a";
        red = "#f38ba8";
        green = "#a6e3a1";
        yellow = "#f9e2af";
        blue = "#89b4fa";
        magenta = "#f5c2e7";
        cyan = "#94e2d5";
        white = "#bac2de";
      };
      bright = normal // {
        black = "#585b70";
        white = "#a6adc8";
      };
    };
  };
}
