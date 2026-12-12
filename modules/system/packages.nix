{ pkgs, ... }:

{
  environment.systemPackages = with pkgs; [
    bc
    bubblewrap
    fd
    file
    git
    patchelf
    ripgrep
    shellcheck
    unzip
    wget

    ffmpeg
    yt-dlp

    dosfstools
    e2fsprogs
    parted
    squashfsTools

    iperf3
    netcat-openbsd
    nmap
    socat
    tcpdump

    usbutils
    local.uucp
  ];

  programs.nix-ld.enable = true;
  systemd.tmpfiles.packages = [ pkgs.local.uucp ];
}
