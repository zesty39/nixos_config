{ pkgs, ... }:

{
  environment.systemPackages = with pkgs; [
    python3
    pyright
  ];
}
