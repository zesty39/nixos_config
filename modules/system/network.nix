{ config, lib, ... }:

{
  networking.networkmanager.enable = true;
  users.users.zesty.extraGroups = [ "networkmanager" ];

  services.openssh.enable = true;

  services.tailscale = {
    enable = true;
    openFirewall = true;
    extraSetFlags = [ "--operator=zesty" ];
  };

  # Check IPv6 sources before application modules' global port allowances.
  networking.firewall.extraCommands = lib.mkIf config.networking.enableIPv6 ''
    ip6tables -w -N ipv6-inbound 2>/dev/null || ip6tables -w -F ipv6-inbound
    ip6tables -w -A ipv6-inbound -i lo -j RETURN
    ip6tables -w -A ipv6-inbound -m conntrack --ctstate ESTABLISHED,RELATED -j RETURN
    ip6tables -w -A ipv6-inbound -p ipv6-icmp -j RETURN
    ip6tables -w -A ipv6-inbound -s fe80::/10 -j RETURN
    ip6tables -w -A ipv6-inbound -s fc00::/7 -j RETURN
    ${lib.optionalString config.services.tailscale.enable ''
      ip6tables -w -A ipv6-inbound -i ${config.services.tailscale.interfaceName} -j RETURN
      ip6tables -w -A ipv6-inbound -p udp --dport ${toString config.services.tailscale.port} -j RETURN
    ''}
    ip6tables -w -A ipv6-inbound -j DROP
    ip6tables -w -I nixos-fw 1 -j ipv6-inbound
  '';
}
