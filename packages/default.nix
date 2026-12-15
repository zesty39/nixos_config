{ callPackage, vocotype }:

let
  hostTool = name: callPackage ./host-tools { inherit name; };
  llmModels = callPackage ./llm-models { };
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
  inherit (llmModels)
    qwen3_5-0_8b
    qwen3_5-2b
    qwen3_5-4b
    ;
  inherit vocotype;
  xwayland-satellite = callPackage ./xwayland-satellite { };
}
