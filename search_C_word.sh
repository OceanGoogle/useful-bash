#!/usr/bin/env bash
# ln -s search_C_word.sh ~/bin/srch
# chmod +x seach_C_word.sh

help_you () {
  echo "usage :" 
  echo "srch <word> <dir>"
  echo "if no dir--> search from current dir"
}

dir=
patt=

[ -n "$#"  ] && { help_you;}

patt="$1"
[ "$#" -gt 2 ] && dir="$dir" || dir='.'

grep -RInE '^[[:space:]]*(export[[:space:]]+)?"${patt}"[[:space:]]*[:?+]?=' "$dir"
