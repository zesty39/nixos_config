{
  config,
  inputs,
  lib,
  ...
}:
{
  imports = [ inputs.lamco-rdp-server.nixosModules.default ];

  options.feature.desktop.rdp = lib.mkEnableOption ''
    Lamco RDP desktop sharing, which starts with the graphical session and opens
    TCP and UDP port 3389 in the firewall
  '';

  config = lib.mkIf config.feature.desktop.rdp {
    programs.lamco-rdp-server = {
      enable = true;
      autoStart = true;
      openFirewall = true;
    };
  };
}
