#!/usr/bin/env dash

set -eu

# Linux: check membership with id -nG. If needed, run:
# sudo usermod -aG dialout "$USER"

# 只有一個 port 時，改成 1 就會直接跳到 baud rate 設定。
skip_single_port=0

case $(uname -s) in
    Darwin) set -- /dev/cu.usb* ;;
    *)      set -- /dev/ttyUSB* ;;
esac

# 略過沒有匹配裝置的萬用字元。
for port in "$@"; do
    shift
    [ -c "$port" ] || continue
    set -- "$@" "$port"
done

if [ "$#" -eq 0 ]; then
    printf '錯誤：在 /dev 找不到 serial port。按任一鍵結束。' >&2
    if [ -t 0 ]; then
        saved_tty=$(stty -g)
        trap 'stty "$saved_tty"' EXIT
        trap 'exit 1' HUP INT TERM
        stty -icanon -echo min 1 time 0
        dd bs=1 count=1 >/dev/null 2>&1
    fi
    printf '\n' >&2
    exit 1
fi

for tool in dialog screen; do
    command -v "$tool" >/dev/null 2>&1 || {
        printf '錯誤：請先安裝 %s。\n' "$tool" >&2
        exit 1
    }
done

if [ "$#" -eq 1 ] && [ "$skip_single_port" -eq 1 ]; then
    device=$1
else
    device=$(dialog --stdout --clear --no-items --menu '選擇 serial port' 0 0 0 "$@") || exit 0
fi

baud=115200
prompt="設定 $device 的 baud rate"
while :; do
    baud=$(dialog --stdout --clear --inputbox "$prompt" 9 60 "$baud") || exit 0
    case "$baud" in
        ''|*[!0-9]*) ;;
        *[1-9]*) break ;;
    esac
    prompt='請輸入正整數作為 baud rate'
done

exec screen "$device" "$baud"
