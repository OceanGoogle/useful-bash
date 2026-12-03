#!/usr/bin/env bash

code=${1:-3702}
if [[ ! $code =~ ^[0-9]{4,6}[A-Za-z]?$ ]]; then
    echo "ERROR: Invalid stock code" >&2
    exit 1
fi

today=$(TZ=Asia/Taipei date +%Y%m%d)
url="https://query1.finance.yahoo.com/v8/finance/chart/${code}.TW?range=1d&interval=5m"

# Download the latest regular-session quote.
if ! json=$(curl -fsS --max-time 10 -A 'Mozilla/5.0' "$url"); then
    echo "ERROR: curl failed" >&2
    exit 1
fi

if ! stock=$(jq -ce '.chart.result[0].meta | objects' <<< "$json"); then
    echo "ERROR: Invalid stock data" >&2
    exit 2
fi

if ! trade_time=$(jq -er '.regularMarketTime | numbers | select(. > 0 and . == floor)' <<< "$stock") ||
   ! trade_date=$(TZ=Asia/Taipei date -d "@$trade_time" +%Y%m%d); then
    echo "ERROR: Invalid trading date" >&2
    exit 3
fi

if [ "$trade_date" != "$today" ]; then
    echo "尚無今日行情"
    exit 0
fi

if ! price=$(jq -er '.regularMarketPrice | numbers | select(. > 0)' <<< "$stock"); then
    echo "ERROR: No valid current price" >&2
    exit 4
fi

# With a 1-day intraday range, chartPreviousClose is also the previous close.
if ! prev=$(jq -er '(.previousClose // .chartPreviousClose) | numbers | select(. > 0)' <<< "$stock"); then
    echo "ERROR: Invalid previous price" >&2
    exit 5
fi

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

printf '%s\n' "$result"
