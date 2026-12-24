#!/bin/dash

usage() {
    cat <<EOF
用法：${0##*/} [-b|-c|-m] [--] "名稱" [目錄]
遞迴搜尋指定目錄，預設為目前目錄。依完整名稱比對常見定義，區分大小寫。

  -b  Shell 變數賦值、函式（預設，*.sh、*.bash、*.dash、*.ksh、*.zsh）
  -c  C 變數、函式、巨集及型別（*.c、*.h）
  -m  變數及規則目標（Makefile、makefile、GNUmakefile、*.mk、*.mak）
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

# 以常見的定義語法比對，保留原行供輸出。
search_file() {
    awk -v mode="$mode" '
    BEGIN {
        name = ENVIRON["SEARCH_TEXT"]
        if (mode != "m" && name !~ /^[a-zA-Z_][a-zA-Z_0-9]*$/) exit
        ws = "[[:space:]]*"
        gap = "[[:space:]]+"
        id = "[a-zA-Z_][a-zA-Z_0-9]*"
        type = "^(" id gap ")*" id "(" gap "|" ws "[*]" ws "([*]" ws ")*)"
    }
    function emit(n, line) {
        if (!found++) printf "<< %s：\n", FILENAME
        printf "%d： %s\n", n, line
    }
    function shell_def(s) {
        if (s ~ ("^" name ws "[(]" ws "[)]")) return 1
        if (s ~ ("^function" gap name "([[:space:]({]|$)")) return 1
        sub(/^(local|export|readonly|declare|typeset)[[:space:]]+(-[a-zA-Z]+[[:space:]]+)*/, "", s)
        return s ~ ("^" name "(\\[[^]]+\\])?[+]?=")
    }
    function make_def(s, left, count, i, words) {
        if (s ~ /^\t/) return 0
        sub(/^[[:space:]]*/, "", s)
        sub(/#.*/, "", s)
        sub(/^((override|export|private)[[:space:]]+)+/, "", s)
        if (sub(/^define[[:space:]]+/, "", s)) s = s "="
        if (substr(s,1,length(name)) == name &&
            substr(s,length(name)+1) ~ /^[[:space:]]*([+?!]|::?:?)?=/) return 1
        if (s !~ /^[^:=]+:/ || s ~ /^[^:=]+::?:?=/) return 0
        left = substr(s,1,index(s,":")-1)
        count = split(left,words,/[[:space:]]+/)
        for (i=1; i<=count; i++) if (words[i] == name) return 1
        return 0
    }
    function clean_c(s, out) {
        gsub(/"([^"\\]|\\.)*"/, "\"\"", s)
        while (length(s)) {
            if (comment) {
                if (!match(s,/[*]\//)) return out
                s = substr(s,RSTART+2)
                comment = 0
            } else {
                if (!match(s,/\/[*\/]/)) return out s
                out = out substr(s,1,RSTART-1) " "
                if (substr(s,RSTART,2) == "//") return out
                s = substr(s,RSTART+2)
                comment = 1
            }
        }
        return out
    }
    function c_def(s, prefix) {
        s = clean_c(s)
        sub(/^[[:space:]]*/, "", s)
        if (!length(s)) return
        if (s ~ ("^#" ws "define" gap name "([^a-zA-Z_0-9]|$)")) {
            emit(NR,$0)
            return
        }
        if (s ~ /^#/) return
        # 函式或結構的左大括號可在後續行。遇到分號則是宣告。
        if (pending) {
            if (s ~ /^[^{;]*[{]/) emit(pending,original)
            if (s ~ /[;{]/) pending = 0
            return
        }
        if (s ~ /^(return|goto|case|if|while|switch|else|do|for|sizeof)[[:space:]]/) return
        prefix = type name ws
        if (s ~ (prefix "[(]") ||
            s ~ ("^(typedef" gap ")?(struct|enum|union)" gap name ws "([{]|$)")) {
            if (s ~ /^[^{;]*[{]/) emit(NR,$0)
            else if (s !~ /;/) {
                pending = NR
                original = $0
            }
        } else if (s ~ (prefix "(\\[[^]]*\\]" ws ")*[=;,]") &&
                   s !~ /^(struct|enum|union)[[:space:]]+[a-zA-Z_0-9]+[[:space:]]*;/ &&
                   (s !~ /^extern[[:space:]]/ || s ~ /=/)) emit(NR,$0)
    }
    {
        line = $0
        sub(/^[[:space:]]*/, "", line)
        if (mode == "b" && shell_def(line)) emit(NR,$0)
        if (mode == "m" && make_def($0)) emit(NR,$0)
        if (mode == "c") c_def(line)
    }
    ' "$1"
}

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
                        search_file "$entry" || return 1
                        break
                        ;;
                esac
            done
        fi
    done
    return 0
}

search_dir "$dir" "$@"
