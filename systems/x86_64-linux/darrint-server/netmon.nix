# Internet path monitor for darrint-server.
#
# Every ~30 s, pings each hop between the server and the internet, checks DNS
# (system resolver and 1.1.1.1 directly) and HTTPS, and appends one CSV row to
# /var/lib/netmon/YYYY-MM-DD.csv. Files older than 30 days are deleted.
#
# Path order (nearest first):
#   openwrt  192.168.2.1     home OpenWrt router (LAN side)
#   attgw    192.168.1.254   AT&T BGW320 gateway (its LAN address, seen through OpenWrt)
#   atthop   107.207.164.1   first AT&T hop past the gateway
#   cf       1.1.1.1         Cloudflare
#   google   8.8.8.8         Google
{
  pkgs,
  ...
}: let
  netmon = pkgs.writeShellApplication {
    name = "netmon";
    runtimeInputs = with pkgs; [
      iputils
      dnsutils
      curl
      coreutils
      gnused
      gawk
      findutils
    ];
    text = builtins.readFile ./netmon.sh;
  };
in {
  systemd.services.netmon = {
    description = "Internet path monitor (ping/DNS/HTTPS logger)";
    serviceConfig = {
      Type = "oneshot";
      ExecStart = "${netmon}/bin/netmon";
      DynamicUser = true;
      StateDirectory = "netmon";
      StateDirectoryMode = "0755";
      Environment = "NETMON_DIR=/var/lib/netmon";
      UMask = "0022";
      TimeoutStartSec = "25s";
      Nice = 10;
      # Hardening
      NoNewPrivileges = true;
      ProtectSystem = "strict";
      ProtectHome = true;
      PrivateTmp = true;
      ProtectKernelTunables = true;
      ProtectControlGroups = true;
      RestrictAddressFamilies = [
        "AF_INET"
        "AF_INET6"
        "AF_UNIX"
        "AF_NETLINK"
      ];
    };
  };

  systemd.timers.netmon = {
    description = "Run the internet path monitor every 30 seconds";
    wantedBy = ["timers.target"];
    timerConfig = {
      OnBootSec = "1min";
      OnUnitActiveSec = "30s";
      AccuracySec = "1s";
    };
  };
}
