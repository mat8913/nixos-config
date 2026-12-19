{ config, lib, pkgs, ... }:

{
  # interface renaming seems to conflict with the udev rule
  networking.usePredictableInterfaceNames = false;

  services.udev.extraRules = ''
    SUBSYSTEM=="net", ACTION=="add", DEVPATH!="/devices/virtual/*", TAG+="systemd", ENV{SYSTEMD_WANTS}="move-to-netns-physical@.service"
  '';

  systemd.services."move-to-netns-physical@" = {
    path = [ pkgs.coreutils pkgs.iproute2 pkgs.iw ];

    script = ''
      devpath="$1"
      target_ns="physical"

      if [ -e "$devpath/phy80211" ]; then
          phy="$(basename "$(readlink "$devpath/phy80211")")"
          exec iw phy "$phy" set netns name "$target_ns"
      else
          ifname="$(basename "$devpath")"
          exec ip link set "$ifname" netns "$target_ns"
      fi
    '';

    scriptArgs = "%I";

    serviceConfig = {
      Type = "oneshot";
    };

    unitConfig = {
      Requires = "netns-physical.service";
      After = "netns-physical.service";
    };
  };

  systemd.services.netns-physical = {
    path = [ pkgs.util-linux pkgs.iproute2 ];

    script = ''
      flock --no-fork -- /var/run/netns.lock ip netns add physical
      ip -n physical link set lo up
    '';

    serviceConfig = {
      Type = "oneshot";
      RemainAfterExit = true;
    };
  };

  systemd.services.net-physical-init = {
    path = [ pkgs.coreutils pkgs.iproute2 ];

    script = ''
      exec /etc/wireguard-vpn/net-physical-init.sh
    '';

    wants = [ "network.target" "netns-physical.service" ];

    after = [ "network-pre.target" "netns-physical.service" ];

    before = [ "network.target" ];

    wantedBy = [ "multi-user.target" ];

    serviceConfig = {
      Type = "oneshot";
    };
  };

  systemd.services.net-wireguard-init = {
    path = [ pkgs.iproute2 pkgs.wireguard-tools ];

    script = ''
      exec /etc/wireguard-vpn/net-wireguard-init.sh
    '';

    wants = [ "network.target" "netns-physical.service" ];

    after = [ "network-pre.target" "netns-physical.service" ];

    before = [ "network.target" ];

    wantedBy = [ "multi-user.target" ];

    serviceConfig = {
      Type = "oneshot";
    };
  };
}
