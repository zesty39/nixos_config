{ pkgs, ... }:

{
  environment.systemPackages = with pkgs; [
    gcc
    clang-tools
    gdb
    gnumake
    pkg-config
    autoconf
    automake
    bison
    cmake
    flex
    gperf
    libtool
    meson
    ninja
  ];
}
