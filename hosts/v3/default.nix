{ ... }:

{
  imports = [
    ./hardware-configuration.nix
    ./audio.nix
    ./system.nix
    ./networking.nix
    ./serial.nix
    ./agent.nix
    ../../modules/nixos
  ];

  networking.hostName = "nopp-v3";
  profiles.desktop.enable = true;
  profiles.vpn.enable = true;

  fileSystems."/mnt/windows" = {
    device = "/dev/disk/by-uuid/B8525008524FCA38";
    fsType = "ntfs3";
    options = [
      "rw"
      "nofail"
      "uid=1000"
      "gid=100"
      "umask=0022"
    ];
  };

  # Compatibility baseline for this installation; keep across release upgrades.
  system.stateVersion = "26.05";
}
