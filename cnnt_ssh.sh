#!/usr/bin/env dash

set -eu

# 只有一個選項時，改成 1 就會直接連線。
skip_single_port=0
list="$HOME/.etc/tty_ssh.lst"

fail() {
    printf '錯誤：%s\n' "$1" >&2
    exit 1
}

read_list() {
    if [ -e "$list" ]; then
        cat "$list"
    else
        # 設定檔範例，欄位用空白或 Tab 分隔。
        cat <<'DEFAULTS'
name  hostname                 port
i5-2  ocean@Ubuntu-i5-2.local  22
DEFAULTS
    fi
}

entries=$(read_list) || fail "無法讀取 $list"
set --
line=0
while read -r name hostname port extra; do
    line=$((line + 1))
    if [ "$line" -eq 1 ]; then
        [ "$name $hostname $port" = "name hostname port" ] && [ -z "$extra" ] || fail '首行須為 name hostname port'
        continue
    fi
    case "$name" in ''|\#*) continue ;; esac
    case "$hostname" in ''|-*) fail "第 $line 行的 hostname 無效" ;; esac
    case "$port" in ''|*[!0-9]*) fail "第 $line 行的 port 無效" ;; esac
    [ -z "$extra" ] && [ "$port" -ge 1 ] && [ "$port" -le 65535 ] ||
        fail "第 $line 行須為 name hostname port，port 範圍為 1–65535"
    set -- "$@" "$(( $# / 2 + 1 ))" "$name    $hostname $port"
done <<EOF_LIST
$entries
EOF_LIST

[ "$#" -gt 0 ] || fail "$list 沒有連線項目"
if [ "$#" -ne 2 ] || [ "$skip_single_port" -eq 0 ]; then
    command -v dialog >/dev/null 2>&1 || fail '請先安裝 dialog'
    selected=$(dialog --stdout --clear --menu '選擇 SSH 連線' 0 0 0 "$@") || exit 0
    while [ "$1" != "$selected" ]; do
        shift 2
    done
fi

read -r name hostname port <<EOF_SELECTED
$2
EOF_SELECTED
exec ssh -p "$port" "$hostname"
