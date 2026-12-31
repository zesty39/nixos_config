{ callPackage, vinput }:

let
  hostTool = name: callPackage ./host-tools { inherit name; };
in
{
  animeko = callPackage ./animeko { };
  check-hosts = hostTool "check-hosts";
  fcitx5-vinput = callPackage ./vinput { inherit vinput; };
  goodix53x5 = callPackage ./goodix53x5 { };
  mihomo = callPackage ./mihomo { };
  nix-temp-run = callPackage ./nix-temp-run { };
  noctalia-rdp-connect = callPackage ./rdp-connect { };
  noctalia-plugins = callPackage ./noctalia/plugins.nix { };
  obsidian-catppuccin = callPackage ./obsidian/catppuccin.nix { };
  switch-current = hostTool "switch-current";
  uucp = callPackage ./uucp { };
  xwayland-satellite = callPackage ./xwayland-satellite { };
}
