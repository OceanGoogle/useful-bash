#!/usr/bin/env bash
# ln -s search_C_word.sh ~/bin/srch
# chmod +x seach_C_word.sh


#### for return value ####
proc_type='var'
chg_dir='yes'
debug_on='no'
target_dir=''
pattern=
tar_word=
#>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>
readonly spc='[[:space:]]'
readonly blk='[[:blank:]]'
readonly alp='[a-zA-Z_]'
readonly alnum='[a-zA-Z_0-9]'
#>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>
help_you () {
  cat <<"EOF"
  "usage :" 
   "search -option <dir>  <target word>"
   "-c    change dir"
   "-f    functiion"
   "-v    makefile variable"
   "-V    C variable"
   "-t    C struct" 
   "-h    this menu"
EOF
}

str2array () {
   option_chars='' #; var=$1
   
   # cut ver
   # i=1
   # while [ "$i" -le "${#var}" ];
   # do
   #    ch=$(echo "$var" | cut -c"$i")
   #    arg_list="$arg_list $ch"
   #    i=$((i+1))
   # done

   # sed ver
   read -r -a option_chars <<< "$(echo "$1" | sed 's/./& /g')"
}

parse_inp () 
{ # V:$1: arguments value (string)  
    
    local -a option_chars
    local i
    str2array "$1"
    
    for i in "${option_chars[@]}"; do
         case  "$i" in 
            h* | 'Help') proc_type="help" ;; 
            c* | C*) chg_dir="yes" ;; 
            f* | F*) proc_type="func" ;; 
            v* )     proc_type="var" ;;     # makefile
            V*)      proc_type="var_c" ;;   # C files
            t* | T*) proc_type="struct" ;;
            s* | debug*) debug_on='yes' ;;
         esac
    done
}
#>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>
#>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>
# main begins

[ "$#" -lt 1  ] &&  help_you;

patt= ; 
arg_list=("$@")

# args paring
for i in "${arg_list[@]}" ; do
    case "$i" in
        -*) 
          i="${i#-}"   # remove '-'  
          [ -n "$i" ] && parse_inp "$i"
        ;;
        
        *) 
          # directory assignment || target word
          if [ -d "$i" ] ;  then
            [ "$chg_dir" = "yes" ] && { target_dir="$i $target_dir"; }  
          else 
            tar_word="$i"
          fi   
        ;;
    esac 
done

# main proc starts
[ -z "$tar_word" ] && { echo 'missing target word'; exit 0;}

target_dir=$(echo $target_dir | sed 's/^ *//; s/ *$//') # remove spc

case "$proc_type" in 
   var)    # makefile
            pattern="^$spc*(export$spc+)?${tar_word}$spc*[:?+]?[=]?"  
            grep -RInE "$pattern" "$target_dir"  # 2>/dev/null
   ;;
   func*)   # .c .h
            pattern="^$spc*($alp$alnum*$spc+)*${tar_word}$spc*[(][^)]*[)]"  
            grep -RInE "$pattern" "$target_dir"  # 2>/dev/null
   ;;
   var_c)  # .c .h
           [[ $tar_word =~ ^$alp$alnum*$ ]] || { echo 'invalid C variable name' >&2; exit 2; }
           pattern="^$spc*($alp$alnum*$spc+)+(\*${spc}*($alp$alnum*$spc+)*)*${tar_word}$spc*(\[[^]]*\]$spc*)*([=;,]|$)"
           grep -RInE --include='*.c' --include='*.h' -e "$pattern" -- "${target_dir:-.}"
   ;;
   struct*) # .c .h 
           pattern="^$spc*(export$spc+)?${tar_word}$spc*[:?+]?[=]?"  
           grep -RInE "$pattern" "$target_dir"  # 2>/dev/null
   ;;
esac


# done
