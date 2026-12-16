{ pkgs, ... }:

# エージェント（nopp-server の Hermes）専用の、権限を絞ったユーザー。
# nop のホーム・sudo・docker には触れられない。やり取りは /srv/agent の中だけで行う。
#   /srv/agent/share         受け渡しフォルダ。実体は nop の ~/share（両方から読み書きできる）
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
    "d /srv/agent/share 0750 agent agent-share -"
    "d /home/nop/share 2770 nop agent-share -"
    "A+ /home/nop/share - - - - default:group:agent-share:rwX,group:agent-share:rwX,default:user:nop:rwX"
  ];

  # 受け渡しフォルダの実体は nop の ~/share。agent には /srv/agent/share として見せる。
  # 中に作ったファイルは、ACL でお互いに読み書きできるようにする。
  fileSystems."/srv/agent/share" = {
    device = "/home/nop/share";
    fsType = "none";
    options = [
      "bind"
      "nofail"
    ];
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
