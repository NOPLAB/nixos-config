# dotfiles

nopのPC設定をまとめたリポジトリです。NixOS（V3・WSL）のシステム設定と、
Windowsや他のLinuxでも使う設定ファイル・導入スクリプトを管理します。

- NixOS: このREADMEの手順で反映します。`config/` はHome Managerが配置します。
- それ以外のPC: [scripts/README.md](scripts/README.md) を参照してください。

fishをログインシェルとして使用します。

NeovimのLua LSPはNixの `lua-language-server` を使用します。
追加のLSPもNixで導入し、`config/nvim/lua/plugins/lsp.lua` で有効化してください。

lazy.nvimのプラグインは初回起動時に取得します。更新可能なlockfileは
`~/.local/share/nvim/lazy-lock.json` に初回のみ配置します。
更新を保存する場合は、このファイルを `config/nvim/lazy-lock.json` に取り込みます。

既存の設定ファイルはHome Managerへの移行時に `.before-home-manager` 付きで
バックアップします。同名のバックアップが既にある場合は、先に移動してください。

## 構成

- `hosts/v3/`: V3固有の設定、ハードウェア設定、ディスク構成、stateVersion
- `hosts/wsl/`: NixOS-WSL用の設定（`nixosConfigurations.wsl`）
- `modules/nixos/`: ネットワーク、ロケール、ユーザー、開発環境などのNixOS設定
- `modules/nixos/desktop/`: Plasma・音声・印刷・フォント・日本語入力などデスクトップ用のNixOS設定
- `home/nop/`: ユーザー情報、CLIツール、Fish・tmux・NeovimのHome Manager設定（GUIアプリは `home/nop/desktop.nix`）
- `config/`: 設定ファイル本体（NixOSではHome Manager、それ以外では `scripts/` で配置）
- `scripts/`: NixOS以外のPC向けの導入・反映スクリプト
- `pkgs/`: 独自パッケージ定義（`overlays/` 経由で `pkgs.tern` などとして使用、`nix build .#tern` で単体ビルド）
- `overlays/`: `pkgs/` の独自パッケージと、llm-agents側の新しいnixpkgs（`pkgs.newerPkgs`）を追加するoverlay

機種ごとに `hosts/v3/`、`hosts/desktop/` のように分けます。
現在の `nixosConfigurations.nopp-v3` は `hosts/v3/` を読み込みます。
Desktopを追加する場合は、その実機で生成した `hardware-configuration.nix` と
専用の `default.nix` を `hosts/desktop/` に置き、flakeの構成を追加します。
ディスクUUID・マウント設定は機種ごとに指定し、V3の値を流用しないでください。
共通設定は `modules/nixos/` を読み込みます。

設定は `flake.nix` から読み込みます。再構築コマンドは従来どおりです。

```bash
sudo nixos-rebuild switch --flake /etc/nixos#nopp-v3
```

## 開発環境とdirenv

Fishでdirenv・nix-direnvを利用します。プロジェクトの `.envrc` を
`direnv allow` で承認すると、移動時に開発環境が読み込まれます。
環境はnix-direnvがキャッシュします。

RSJ用のTeX・Ghostscript・Poppler・Pythonはシステム全体ではなく、
`devshells/tex.nix` で管理します。手動で使う場合:

```bash
cd ~/dev/lab/RSJ
nix develop /etc/nixos#tex
make check
```

再構築後、新しいFishセッションで自動読み込みを設定する場合:

```bash
cd ~/dev/lab/RSJ
# 既存の .envrc がある場合は上書きせず、次の行を追記してください。
echo 'use flake "$HOME/dotfiles#tex"' >> .envrc
direnv allow
```

`.direnv/` はプロジェクトのGit除外設定に追加してください。
Node.jsはfnm、Rustはrustupで管理します（NixのnodejsとcargoはPATHの競合を避けるため入れていません）。
初回は次でバージョンを選びます。

```bash
fnm install --lts && fnm default lts-latest
rustup default stable
```

## ROS 2 Humble

`nix-ros-overlay` のHumble desktop開発環境を使用します。
システムとは別に、overlay側のnixpkgsでROSの依存関係を管理します。

```bash
nix develop /etc/nixos#ros2-humble
echo "$ROS_DISTRO"
ros2 --help
colcon --help
```

開発シェルはBashです。終了するには `exit` を実行します。
システムの再構築後はROS用のバイナリキャッシュも利用できます。
キャッシュにないパッケージはソースからビルドされる場合があります。

## Tern

`pkgs/tern.nix` で公式Linuxバイナリをパッケージ化し、Home Managerで導入します。
ターミナルでは `tern`、アプリ一覧では「Tern」から起動できます。
配布ファイルの取得にはStencilへのログインが必要です。ブラウザで取得後、
再構築前に一度だけNixストアへ登録してください。

```bash
# <version> は pkgs/tern.nix の version と同じ値
nix-store --add-fixed sha256 ~/Downloads/Tern-<version>-linux-x86_64.tar.gz
sudo nixos-rebuild switch --flake /etc/nixos#nopp-v3
```

登録後のビルドはDownloadsを参照せず、固定したSHA-256で内容を検証します。
ストアのGCで削除された場合は再登録してください。
更新時は `pkgs/tern.nix` の `version` と `hash` を更新します。
正確な登録コマンドは、未登録の状態で再構築したときのエラーメッセージにも表示されます。

## ChatGPT / Claude

ChatGPTは `llm-agents` が参照する新しいnixpkgsの公式アプリパッケージ `chatgpt`、Claudeは
`llm-agents` の `claude-desktop` で公式Linux版を導入します。
アプリ一覧の「ChatGPT」「Claude」、または `chatgpt` / `claude-desktop` で起動します。
Claudeの更新は `nix flake update llm-agents` を実行し、再構築してください。
Claude Cowork用のQEMU・仮想マシン環境はこの設定には含めていません。
システムのnixpkgs 26.05ではChatGPTがmacOS専用、WinBoatのElectronがサポート終了済みのため、
この2つは `flake.lock` で固定された `llm-agents` 側のnixpkgsから導入します。

## Bottles / Microsoft 365

`pkgs/bottles.nix` でOfficeのインストーラーに対応したBottles 67.6のコミットを固定し、
`llm-agents` 側のnixpkgsでビルドします。Sodaの認証補助プロセスにもPythonの依存関係を渡します。

Office用のBottleは `Microsoft-365`、ランナーは `soda-11.0-38-experimental` です。
ランナーとOffice本体はNixストアではなく `~/.local/share/bottles/` 内でBottlesが管理します。
学校ライセンスでは、契約にデスクトップ版が含まれる場合にMicrosoft 365 Apps for enterpriseを使用します。
認証はOffice内から学校アカウントで行います。

アプリ一覧の「Microsoft Word」「Microsoft Excel」「Microsoft PowerPoint」などから起動できます。
Wordの通常起動ではWineのローダーロック待ちが発生することがあります。
切り分けにはセーフモードを使用します（安定動作を保証するものではありません）。

```bash
bottles-cli run -b Microsoft-365 -p 'Microsoft Word' -- /safe
```

Soda実験版とOfficeの対応状況・導入手順は
[Bottles公式のOffice対応Issue](https://github.com/bottlesdevs/programs/issues/500) を参照してください。
描画・保存・サインインには未解決の問題があり、実験版の導入だけで動作を保証するものではありません。

## ホストごとのデスクトップ切り替え

ホストの `default.nix` で指定します。既定値は `false` で、V3では明示的に
`true` にしています。

```nix
profiles.desktop.enable = true; # GUIなしのホストでは false
```

この設定でPlasma・SDDM、音声・印刷、KWallet、Firefox・1Password、
Home ManagerのGUIアプリ、日本語入力・フォントをまとめて切り替えます。
CLIツール、Fish・tmux・Neovimの設定はどちらでも利用できます。
NixOS側の設定は `modules/nixos/desktop/`、Home ManagerのGUIアプリは `home/nop/desktop.nix` にまとめています。
Home Manager側はNixOSの `osConfig.profiles.desktop.enable` を参照します。

## WSL

`hosts/wsl/` はNixOS-WSLのモジュールと共通の `modules/nixos/` を読み込み、
`profiles.desktop.enable = false;` とします。`hosts/v3/` のディスク・音声・
ブートローダー設定は読み込みません。WSLがネットワークとresolv.confを管理するため
NetworkManagerは無効にし、ホスト名は `wsl` にしています。
Tailscale・SoftEther（`profiles.vpn.enable`）はWindows側で使うため、WSLでは有効にしません。

```bash
sudo nixos-rebuild switch --flake /etc/nixos#wsl
```

新規導入時はNixOS-WSLの `nixos.wsl` を `wsl --install --from-file` で取り込み、
このリポジトリを `~/dotfiles` にcloneして `/etc/nixos` からリンクします。
既定ユーザーを `nixos` から `nop` に変える初回だけは `switch` ではなく `boot` を使い、
`wsl -t NixOS` で再起動してから `switch` します。

## V3の有線LAN共有

`hosts/v3/networking.nix` で有線LAN用のプロファイルを管理します。
プロファイルはUSB有線アダプタのMACアドレスで結び付けます。挿すポートでインターフェース名が
`enp198s0f4u1u3` と `enp198s0f3u1u3` に変わるため、ファイアウォールは両方を許可します。
どちらも自動接続しません。既存の接続プロファイルは維持します。
再構築後、Plasmaの接続一覧または次のコマンドで選択します。

```bash
# Wi-Fiなど別の接続を上流にして、有線LANへDHCP・DNS・NATを提供
nmcli connection up "Wired NAT 192.168.1.1"

# 通常の有線LAN接続（DHCPクライアント）に戻す
nmcli connection up "Wired DHCP"
```

NAT側はPCが `192.168.1.1/24`、接続機器はDHCPで設定します。
NetworkManagerは現在のデフォルト接続へ転送するため、Wi-Fiが上流か `ip route` で
確認してください。上流やVPNが `192.168.1.0/24` と重複する場合は使用せず、
`address1` を重複しないネットワークに変更してください。
NAT用ケーブルは配下の機器または専用スイッチに接続します。
DNS/DHCPの受信用ポートはこの有線インターフェースに限って開放しています。
USB LANアダプター変更時は同ファイルの `interface` を更新してください。

### Raspberry Piのオフライン時刻同期

`Wired NAT 192.168.1.1` を使うと、Pi（`192.168.1.50`）は有線LANでPCに
時刻を合わせられます。PCはオンライン時にNICTに同期し、オフライン時は
自身の時計を配信します。オフラインでは2台の時刻はそろいますが、
PCの時計がずれていれば正しいUTCにはなりません。

PC側は `sudo nixos-rebuild switch --flake /etc/nixos#nopp-v3` で反映します。
再構築前にツールだけ使う場合は、Nix shellから起動できます（サービスは起動しません）。

```bash
nix shell --inputs-from /etc/nixos nixpkgs#chrony -c chronyc --version
```

PiのChronyには `server 192.168.1.1 iburst` を設定し、この有線構成で
別の時刻源を選ばないようにします。PCの配信を確認するまでは、Piの既存の同期先を残してください。

```bash
# PCで同期状態を確認
chronyc tracking

# PiでPCからの応答と時刻差を確認（時計は変更しない）
chronyd -Q -t 10 -f /dev/null 'server 192.168.1.1 iburst'

# PiでPCが選ばれ、時刻補正の残りが10 ms以内になるまで確認
chronyc -n sources
chronyc waitsync 30 0.01
```

録画やナビゲーションを始める前に、Piの `sources` に `^* 192.168.1.1` が
表示されることを確認してください。PCの上流を切っても同じ同期先が選ばれることが、
オフライン運用の確認になります。

## V3のUSBシリアル（FTDI）

`hosts/v3/serial.nix` で、FTDI 製 USB-シリアル変換器（近藤 ICS 用の RS-485 変換器など）の
`latency_timer` を挿した時点で 16 ms から 1 ms にします。既定値のままだとサーボとの 1 往復が
約 16 ms かかり、計測ループが約 50 Hz に制限されます。ユーザー `nop` は `dialout` グループに入っているので、
`/dev/ttyUSB*` は sudo なしで開けます。反映後は変換器を挿し直し、次で確認します。

```bash
cat /sys/bus/usb-serial/devices/ttyUSB0/latency_timer  # 1
```

## 整形とチェック

```bash
nix fmt                 # すべての .nix を nixfmt で整形
nix flake check         # 整形と、nixos・wsl 両ホストのビルドを確認
```
