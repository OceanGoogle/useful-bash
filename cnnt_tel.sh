#!/usr/bin/env dash

set -eu

# 只有一個選項時，改成 1 就會直接連線。
skip_single_port=0
list="$HOME/.etc/tty_telnet.lst"

fail() {
    printf '錯誤：%s\n' "$1" >&2
    exit 1
}

read_list() {
    if [ -e "$list" ]; then
        cat "$list"
    else
        # 預設清單也可作為設定檔範例。ip 欄可填 IP 或主機名稱。
        cat <<'DEFAULTS'
name  ip                             port
1520  ast3-client485DEB057CFE.local  24
1530  JustAddPower-TX4E2526.local    23
DEFAULTS
    fi
}

entries=$(read_list) || fail "無法讀取 $list"
set --
line=0
while read -r name ip port extra; do
    line=$((line + 1))
    if [ "$line" -eq 1 ]; then
        [ "$name $ip $port" = "name ip port" ] && [ -z "$extra" ] || fail '首行須為 name ip port'
        continue
    fi
    case "$name" in ''|\#*) continue ;; esac
    case "$ip" in ''|-*) fail "第 $line 行的 ip 無效" ;; esac
    case "$port" in ''|*[!0-9]*) fail "第 $line 行的 port 無效" ;; esac
    [ -z "$extra" ] && [ "$port" -ge 1 ] && [ "$port" -le 65535 ] ||
        fail "第 $line 行須為 name ip port，port 範圍為 1–65535"
    set -- "$@" "$(( $# / 2 + 1 ))" "$name    $ip $port"
done <<EOF_LIST
$entries
EOF_LIST

[ "$#" -gt 0 ] || fail "$list 沒有連線項目"
if [ "$#" -ne 2 ] || [ "$skip_single_port" -eq 0 ]; then
    command -v dialog >/dev/null 2>&1 || fail '請先安裝 dialog'
    selected=$(dialog --stdout --clear --menu '選擇 Telnet 連線' 0 0 0 "$@") || exit 0
    while [ "$1" != "$selected" ]; do
        shift 2
    done
fi

read -r name ip port <<EOF_SELECTED
$2
EOF_SELECTED
exec telnet "$ip" "$port"
