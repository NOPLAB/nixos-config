{ pkgs, ... }:

# 承認つきの依頼: agent が「nop として（または root として）このコマンドを実行したい」と
# 依頼すると、nop の画面に確認の窓が出て、「はい」のときだけ 1 回実行する。
#   依頼: /srv/agent/requests/<id>.json（agent が書く）
#   結果: /srv/agent/results/<id>.json と <id>.log（nop が書き、agent は読むだけ）
# root が必要な依頼（admin=true）は、さらに polkit（パスワード／指紋）の確認が出る。
let
  approver = pkgs.writeShellApplication {
    name = "agent-approver";
    runtimeInputs = with pkgs; [
      coreutils
      findutils
      gnugrep
      jq
      kdePackages.kdialog
    ];
    text = ''
      REQ=/srv/agent/requests
      RES=/srv/agent/results
      JOBS="''${XDG_RUNTIME_DIR:?}/agent-jobs"
      mkdir -p "$JOBS"
      chmod 700 "$JOBS"
      umask 027

      log() { echo "$(date -Is) $*" >> "$RES/approver.log"; }
      result() { # id ok message [extra-json]
        jq -cn --arg ok "$2" --arg m "$3" --argjson x "''${4:-{\}}" \
          '{ok: ($ok == "true"), message: $m, time: (now | todate)} + $x' > "$RES/$1.json.tmp"
        mv "$RES/$1.json.tmp" "$RES/$1.json"
        log "$1 $2 $3"
      }
      # 画面の表示と実際の中身がずれないよう、見えない文字・向きを変える文字を拒否する
      plain() { ! LC_ALL=C.UTF-8 grep -qP '[\x00-\x08\x0b-\x1f\x7f\x{200b}-\x{200f}\x{202a}-\x{202e}\x{2066}-\x{2069}\x{feff}]' <<< "$1"; }

      handle() { # id file
        local id=$1 f=$2 cmd cwd reason admin tmo who text job
        if [ "$(stat -c %s "$f")" -gt 8192 ]; then result "$id" false "request too large"; return; fi
        if ! jq -e '.action == "exec" and (.command | type == "string")' "$f" > /dev/null 2>&1; then
          result "$id" false "bad request"; return
        fi
        cmd=$(jq -r '.command' "$f"); cwd=$(jq -r '.cwd // "/srv/agent/share"' "$f")
        reason=$(jq -r '.reason // ""' "$f"); admin=$(jq -r '.admin // false' "$f")
        tmo=$(jq -r '.timeout_sec // 1800 | floor' "$f")
        rm -f "$f"
        if [ -z "$cmd" ] || [ ''${#cmd} -gt 2000 ] || [ ''${#reason} -gt 300 ]; then result "$id" false "command empty or too long"; return; fi
        if ! plain "$cmd" || ! plain "$reason" || ! plain "$cwd"; then result "$id" false "hidden/control characters"; return; fi
        if [ ! -d "$cwd" ]; then result "$id" false "cwd not found: $cwd"; return; fi
        if [ "$tmo" -le 0 ] || [ "$tmo" -gt 14400 ]; then tmo=1800; fi
        if [ "$admin" = true ]; then who="root（このあと polkit の確認も出ます）"; else who="nop（管理者なし）"; fi
        text="[agent からの依頼]  $(date '+%Y-%m-%d %H:%M')

      理由: $reason

      実行（bash）:
      $cmd

      場所: $cwd
      権限: $who
      制限時間: $tmo 秒

      このコマンドを 1 回だけ実行してよいですか？（5 分で自動的に拒否）"
        if ! timeout 300 kdialog --title "Approve? — agent" --warningyesno "$text" --yes-label "はい" --no-label "いいえ"; then
          result "$id" false "denied by nop (or timed out)" '{"approved": false}'; return
        fi
        job="$JOBS/$id.sh"
        printf 'cd %q || exit 1\n%s\n' "$cwd" "$cmd" > "$job"
        log "$id approved admin=$admin cmd=$cmd"
        (
          rc=0
          if [ "$admin" = true ]; then
            timeout "$tmo" /run/wrappers/bin/pkexec ${pkgs.bash}/bin/bash "$job" > "$RES/$id.log" 2>&1 || rc=$?
          else
            timeout "$tmo" ${pkgs.bash}/bin/bash "$job" > "$RES/$id.log" 2>&1 || rc=$?
          fi
          rm -f "$job"
          ok=false; [ "$rc" -eq 0 ] && ok=true
          result "$id" "$ok" "exited $rc" "{\"approved\": true, \"exit_code\": $rc, \"log\": \"$id.log\"}"
        ) &
      }

      while true; do
        for f in "$REQ"/*.json; do
          [ -e "$f" ] || continue
          id=$(basename "$f" .json)
          if ! [[ $id =~ ^[A-Za-z0-9_-]{1,64}$ ]] || [ -e "$RES/$id.json" ]; then rm -f "$f"; continue; fi
          handle "$id" "$f" || result "$id" false "internal error"
          rm -f "$f"
        done
        find "$RES" -maxdepth 1 -type f -name 'x*' -mtime +7 -delete
        sleep 2
      done
    '';
  };

  request = pkgs.writeShellApplication {
    name = "agent-request";
    runtimeInputs = with pkgs; [
      coreutils
      jq
    ];
    text = ''
      usage() { echo "usage: agent-request [--admin] [--cwd DIR] [--timeout SEC] --reason TEXT -- COMMAND..." >&2; exit 2; }
      admin=false; cwd=/srv/agent/share; tmo=1800; reason=""
      while [ $# -gt 0 ]; do
        case $1 in
          --admin) admin=true; shift ;;
          --cwd) cwd=$2; shift 2 ;;
          --timeout) tmo=$2; shift 2 ;;
          --reason) reason=$2; shift 2 ;;
          --) shift; break ;;
          *) usage ;;
        esac
      done
      [ $# -gt 0 ] && [ -n "$reason" ] || usage
      cmd="$*"
      id="x$(date +%Y%m%d%H%M%S)-$RANDOM"
      jq -cn --arg c "$cmd" --arg d "$cwd" --arg r "$reason" --argjson a "$admin" --argjson t "$tmo" \
        '{action: "exec", command: $c, cwd: $d, reason: $r, admin: $a, timeout_sec: $t}' > "/srv/agent/requests/$id.tmp"
      mv "/srv/agent/requests/$id.tmp" "/srv/agent/requests/$id.json"
      echo "依頼 $id を出しました。のぷの承認を待っています…" >&2
      end=$(( $(date +%s) + 330 + tmo ))
      until [ -e "/srv/agent/results/$id.json" ]; do
        [ "$(date +%s)" -lt "$end" ] || { echo "no answer for $id" >&2; exit 1; }
        sleep 2
      done
      [ -e "/srv/agent/results/$id.log" ] && cat "/srv/agent/results/$id.log"
      echo "結果: $(cat "/srv/agent/results/$id.json")" >&2
      jq -e '.ok' "/srv/agent/results/$id.json" > /dev/null
    '';
  };
in
{
  systemd.tmpfiles.rules = [
    "d /srv/agent/requests 2770 agent agent-share -"
    "d /srv/agent/results 2750 nop agent-share -"
  ];

  users.users.agent.packages = [ request ];

  # nop のデスクトップにログインしている間だけ動く。
  systemd.user.services.agent-approver = {
    description = "Approve agent requests on nop's screen";
    wantedBy = [ "graphical-session.target" ];
    partOf = [ "graphical-session.target" ];
    after = [ "graphical-session.target" ];
    unitConfig.ConditionUser = "nop";
    serviceConfig = {
      ExecStart = "${approver}/bin/agent-approver";
      Restart = "always";
      RestartSec = 5;
    };
  };
}
