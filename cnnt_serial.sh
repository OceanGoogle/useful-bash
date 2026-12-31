#!/usr/bin/env bash

# linux profile mod:
# id -nG  #  to show whether current user in 'dialout' group or not
# cat /etc/group   # to see 'dialout' grp exists or not
# newgrp dialout   # if no, create it
# sudo usermod -aG dialout $USER # add & append current user into 'dialog'


set -eu
cmp_ptn=""

if [[ $(uname -s) == Darwin ]]; then
   type='Mac'; cmp_ptn='cu.usb*' ; min=1
else
   type='Linux' ; cmp_ptn='ttyUSB*' ; min=0
fi

if [ $# -lt 1 ]; then {
  if [ $type = 'Mac' ]; then
     tar_no=0; 
  else    
     tar_no=1;   # linux kubuntu begin with 1
  fi
}
else 
  tar_no="$1"; 
fi

baud=115200

echo tar_no=$tar_no

tar_cnt=0; r_line= ; r_line= ; line=
while read -r r_line; do
  if [[ "$r_line" = $cmp_ptn ]];  then 
    ((++tar_cnt))
    [ "$tar_cnt" -ge $tar_no ] && { line="$r_line"; break; }
  fi
# done < <(list -c /dev 'cu.usb*')
done < <(list -c /dev '*usb*')

[[ -z "$line" ]] && { echo fail finding in /dev; exit 0; }

echo found line is "$line"
device=/dev/"$line"
echo device=$device
screen "$device" "$baud"
