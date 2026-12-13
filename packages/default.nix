{ callPackage, vocotype }:

{
  animeko = callPackage ./animeko { };
  goodix53x5 = callPackage ./goodix53x5 { };
  mihomo = callPackage ./mihomo { };
  nix-temp-run = callPackage ./nix-temp-run { };
  noctalia-plugins = callPackage ./noctalia/plugins.nix { };
  obsidian-catppuccin = callPackage ./obsidian/catppuccin.nix { };
  uucp = callPackage ./uucp { };
  vocotype = callPackage ./vocotype { inherit vocotype; };
  vocotype-models = callPackage ./vocotype/models.nix { inherit vocotype; };
  xwayland-satellite = callPackage ./xwayland-satellite { };
}
