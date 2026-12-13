{ callPackage, vocotype }:

let
  hostTool = name: callPackage ./host-tools { inherit name; };
in
{
  animeko = callPackage ./animeko { };
  check-hosts = hostTool "check-hosts";
  goodix53x5 = callPackage ./goodix53x5 { };
  mihomo = callPackage ./mihomo { };
  nix-temp-run = callPackage ./nix-temp-run { };
  noctalia-plugins = callPackage ./noctalia/plugins.nix { };
  obsidian-catppuccin = callPackage ./obsidian/catppuccin.nix { };
  switch-current = hostTool "switch-current";
  uucp = callPackage ./uucp { };
  vocotype = callPackage ./vocotype { inherit vocotype; };
  vocotype-models = callPackage ./vocotype/models.nix { inherit vocotype; };
  xwayland-satellite = callPackage ./xwayland-satellite { };
}
