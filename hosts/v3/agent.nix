{ pkgs, ... }:

# エージェント（nopp-server の Hermes）専用の、権限を絞ったユーザー。
# nop のホーム・sudo・docker には触れられない。やり取りは /srv/agent の中だけで行う。
#   /srv/agent/share         エージェントが置いたファイル（nop は ~/Downloads/agent から読む）
#   /srv/agent/dev           nop の ~/dev（読み取り専用）
#   /srv/agent/downloads     nop の ~/Downloads（読み取り専用）
# 実験やビルドは rootless の Podman コンテナの中で行う。
{
  imports = [ ./agent-approve.nix ];

  users.groups.agent-share = { };
  users.groups.agent = { };

  users.users.agent = {
    isNormalUser = true;
    description = "Hermes agent (restricted)";
    # 主グループを users にしない（users に読める nop のファイルを見せない）。
    group = "agent";
    shell = pkgs.bash;
    # wheel・docker・dialout には入れない（root 相当や実機の操作をさせない）。
    extraGroups = [ "agent-share" ];
    openssh.authorizedKeys.keys = [
      "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIFsSFQ1bfDz8wxPvzPfwbuInsRjgKrUi2usMDg2s6PjO hermes-agents@nopp-server"
    ];
  };

  # nop も受け渡しフォルダを読み書きできるようにする。
  users.users.nop.extraGroups = [ "agent-share" ];

  # nop の ~/dev を agent から読み取り専用で見せる（/srv/agent/dev）。
  # 書き込みはできない。nop が 600 などにしたファイルは今まで通り読めない。
  fileSystems."/srv/agent/dev" = {
    device = "/home/nop/dev";
    fsType = "none";
    options = [
      "bind"
      "ro"
      "nofail"
    ];
  };

  # ~/Downloads も同じく読み取り専用で見せる（/srv/agent/downloads）。
  fileSystems."/srv/agent/downloads" = {
    device = "/home/nop/Downloads";
    fsType = "none";
    options = [
      "bind"
      "ro"
      "nofail"
    ];
  };

  # setgid 付きなので、中に作ったファイルは agent-share グループになる。
  systemd.tmpfiles.rules = [
    "d /srv/agent 0750 agent agent-share -"
    "d /srv/agent/share 2770 agent agent-share -"
  ];

  # nop からは ~/Downloads/agent で見える。
  home-manager.users.nop =
    { config, ... }:
    {
      home.file."Downloads/agent".source = config.lib.file.mkOutOfStoreSymlink "/srv/agent/share";
    };

  # 隔離した実験環境。docker（root 相当）とは別に、ユーザーごとの rootless コンテナを使う。
  virtualisation.podman.enable = true;
  virtualisation.containers.enable = true;

  # agent の SSH では転送や X11 を使わせない。
  services.openssh.extraConfig = ''
    Match User agent
      AllowTcpForwarding no
      AllowStreamLocalForwarding no
      X11Forwarding no
      PermitTunnel no
  '';
}
