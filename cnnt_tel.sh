#!/usr/bin/env bash

# linux pc need editing /etc/hosts, add <hostname.local & ip>


set -eu

# 1520 -- hostname
# ip="ast3-client485DEB057CFE.local";  port=24 # 1520


# 1530 -- hostname 
ip="JustAddPower-TX4E2526.local";  port=23 # 1530
# ip="169.254.4.21";  port=23 # 1530


exec telnet "$ip" "$port"
