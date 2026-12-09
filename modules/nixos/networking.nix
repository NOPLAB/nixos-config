{
  config,
  lib,
  pkgs,
  ...
}:

{
  options.profiles.vpn.enable = lib.mkEnableOption "Tailscale and the SoftEther client for the university VPN";

  config = lib.mkMerge [
    {
      networking = {
        timeServers = [ "ntp.nict.jp" ];
        networkmanager.enable = lib.mkDefault true;
      };
    }

    (lib.mkIf config.profiles.vpn.enable {
      networking = {
        networkmanager.unmanaged = [ "interface-name:vpn_uedac" ];
        dhcpcd.denyInterfaces = [ "vpn_uedac" ];
      };

      services.tailscale.enable = true;
      services.softether = {
        enable = true;
        vpnclient.enable = true;
      };

      # Backport NixOS/nixpkgs#537675: SoftEther writes state beside argv[0].
      systemd.services.vpnclient.serviceConfig = {
        ExecStart = lib.mkForce "/var/lib/softether/vpnclient/vpnclient start";
        ExecStop = lib.mkForce "/var/lib/softether/vpnclient/vpnclient stop";
      };

      environment.systemPackages = with pkgs; [
        dhcpcd
        iproute2
      ];
    })
  ];
}
