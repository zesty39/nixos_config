{ pkgs, ... }:

let
  package = pkgs.local.mihomo;
  configFile = "/etc/mihomo/config.yaml";
in
{
  users.groups.mihomo-config = { };
  users.users.zesty.extraGroups = [ "mihomo-config" ];

  networking.resolvconf.dnsExtensionMechanism = false;
  networking.usePredictableInterfaceNames = false;
  services.resolved.enable = true;

  systemd.tmpfiles.rules = [
    "d /etc/mihomo 2770 root mihomo-config -"
  ];

  environment.etc."mihomo/template.yaml".source = package.template;

  environment.systemPackages = [ package ];

  services.mihomo = {
    enable = true;
    inherit package configFile;
    tunMode = true;
    processesInfo = true;
  };

  systemd.services.mihomo = {
    unitConfig.ConditionPathExists = configFile;
    wants = [ "mihomo-dns.service" ];
  };

  systemd.services.mihomo-dns = {
    description = "Register Mihomo DNS with systemd-resolved";
    after = [
      "mihomo.service"
      "systemd-resolved.service"
    ];
    requires = [
      "mihomo.service"
      "systemd-resolved.service"
    ];
    partOf = [
      "mihomo.service"
      "systemd-resolved.service"
    ];
    unitConfig.ConditionPathExists = configFile;

    serviceConfig = {
      Type = "oneshot";
      RemainAfterExit = true;
    };

    script = ''
      for ((retry = 0; retry < 50; retry++)); do
        if ${pkgs.iproute2}/bin/ip link show mihomo-tun0 >/dev/null 2>&1; then
          ${pkgs.systemd}/bin/resolvectl dns mihomo-tun0 198.18.0.2
          ${pkgs.systemd}/bin/resolvectl domain mihomo-tun0 '~.'
          exit 0
        fi
        ${pkgs.coreutils}/bin/sleep 0.1
      done

      echo "mihomo-tun0 was not created" >&2
      exit 1
    '';
  };

  networking.firewall.trustedInterfaces = [ "mihomo-tun0" ];
}
