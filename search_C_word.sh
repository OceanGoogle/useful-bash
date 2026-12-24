#!/bin/dash

usage() {
    cat <<EOF
用法：${0##*/} [-b|-c|-m] [--] "目標文字" [目錄]
遞迴搜尋指定目錄，預設為目前目錄。文字區分大小寫，依原文比對。

  -b  Shell 腳本（預設，*.sh、*.bash、*.dash、*.ksh、*.zsh）
  -c  C 原始碼（*.c、*.h）
  -m  Makefile、makefile、GNUmakefile、*.mk、*.mak
  -h  顯示說明

搜尋以 - 開頭的文字時，請在文字前加上 --。
EOF
}

mode=b
case ${1-} in
    -h) usage; exit 0 ;;
    -b|-c|-m) mode=${1#-}; shift ;;
    --) ;;
    -*) usage >&2; exit 2 ;;
esac
if [ "${1-}" = -- ]; then
    shift
fi

if [ "$#" -lt 1 ] || [ "$#" -gt 2 ] || [ -z "$1" ]; then
    usage >&2
    exit 2
fi

SEARCH_TEXT=$1
export SEARCH_TEXT
dir=${2-.}
if [ ! -d "$dir" ]; then
    printf '目錄不存在或不是目錄：%s\n' "$dir" >&2
    exit 2
fi
case $dir in
    /*|./*|../*|.|..) ;;
    *) dir=./$dir ;;
esac

case $mode in
    b) set -- '*.sh' '*.bash' '*.dash' '*.ksh' '*.zsh' ;;
    c) set -- '*.c' '*.h' ;;
    m)
        # Makefile 檔名清單：要擴充時，在下一行末尾加上 '*.kvme' '.config'
        set -- 'Makefile' 'makefile' 'GNUmakefile' '*.mk' '*.mak'
        ;;
esac

# $1 是目錄，其餘參數是檔名清單。子目錄的符號連結可能形成迴圈。
search_dir() {
    local dir entry pattern
    dir=$1
    shift
    for entry in "${dir%/}"/* "${dir%/}"/.[!.]* "${dir%/}"/..?*; do
        [ -L "$entry" ] && continue
        if [ -d "$entry" ]; then
            search_dir "$entry" "$@" || return 1
        elif [ -f "$entry" ]; then
            for pattern do
                case ${entry##*/} in
                    $pattern)
                        awk '
                            BEGIN { target = ENVIRON["SEARCH_TEXT"] }
                            index($0, target) {
                                if (!found) {
                                    printf "<< %s：\n", FILENAME
                                    found = 1
                                }
                                printf "%d： %s\n", FNR, $0
                            }
                        ' "$entry" || return 1
                        break
                        ;;
                esac
            done
        fi
    done
    return 0
}

search_dir "$dir" "$@"
