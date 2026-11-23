#!/usr/bin/env bash

set -eu


# 1520
# ip="169.254.9.41";  port=24

# test
# ip="192.168.1.1";  port=24

# 1520 -- hostname
ip="ast3-client485DEB057CFE.local";  port=24 # 1520


# 1530 -- hostname
ip="JustAddPower-TX4E2526.local";  port=23 # 1530

exec telnet "$ip" "$port"
