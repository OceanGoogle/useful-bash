
#!/usr/bin/env bash


code=${1:-3702}
today=$(TZ=Asia/Taipei date +%Y%m%d)
url="https://mis.twse.com.tw/stock/api/getStockInfo.jsp"
url="$url?ex_ch=tse_${code}.tw&json=1&delay=0&_=$(date +%s)"

# 1. Download JSON
if ! json=$(curl -fsS --max-time 10 "$url"); then
    echo "ERROR: curl failed" >&2
    exit 1
fi

# 2. Extract stock object
if ! stock=$(printf '%s\n' "$json" | jq -ce '.msgArray[0]'); then
    echo "ERROR: Invalid stock data" >&2
    exit 2
fi

# 3. Extract trading date
if ! trade_date=$(printf '%s\n' "$stock" | jq -er '.d'); then
    echo "ERROR: Invalid trading date" >&2
    exit 3
fi

# 4. Check trading date
if [ "$trade_date" != "$today" ]; then
    echo "尚無今日行情"
    exit 0
fi

# 5. Extract current price
z=$(printf '%s\n' "$stock" | jq -r '.z // "-"')
pz=$(printf '%s\n' "$stock" | jq -r '.pz // "-"')

pattern='^[0-9]+([.][0-9]+)?$'

if printf '%s\n' "$z" | grep -qE "$pattern"; then
    price=$z
elif printf '%s\n' "$pz" | grep -qE "$pattern"; then
    price=$pz
else
    echo "ERROR: No valid current price" >&2
    exit 4
fi

# 6. Extract previous closing price
if ! prev=$(printf '%s\n' "$stock" | jq -er '.y | tonumber'); then
    echo "ERROR: Invalid previous price" >&2
    exit 5
fi

# 7. Compare prices
if ! result=$(LC_ALL=C awk -v p="$price" -v y="$prev" 'BEGIN {
    if (y <= 0)
        exit 1;

    if (p > y) {
        percent = (p - y) / y * 100;
        printf "上漲 %.2f%%\n", percent;
    }
    else if (p < y)
        print "下跌";
    else
        print "平盤";
}'); then
    echo "ERROR: awk failed" >&2
    exit 6
fi

# 8. Show result
printf '%s\n' "$result"
