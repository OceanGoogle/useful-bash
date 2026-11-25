#!/usr/bin/env bash
# ln -s search_C_word.sh ~/bin/srch
# chmod +x seach_C_word.sh


#### for return value ####
re_ary=()
re_r1=
re_r2=

proc_type='var'
chg_dir=
debug_on='no'
target_dir=$(pwd)
filt_patt=
tar_word=
#>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>
help_you () {
  cat <<"EOF"
  "usage :" 
   "srch -option <dir>  <target word>"
   "-c    change dir"
   "-f    functiion"
   "-v    variable"
   "-t    struct" 
   "-h    this menu"
EOF
}

str2array () {
   arg_list='' #; var=$1
   
   # cut ver
   # i=1
   # while [ "$i" -le "${#var}" ];
   # do
   #    ch=$(echo "$var" | cut -c"$i")
   #    arg_list="$arg_list $ch"
   #    i=$((i+1))
   # done

   # sed ver
   arg_list=$(echo "$1" | sed 's/./& /g')
}

parse_inp () 
{ # V:$1: arguments value (string)  
    
    str2array "$1"arg_list
    
    for i in "$arg_list"; do      
         case  "$i" in 
            h* | 'Help') proc_type="help" ;; 
            c* | C*) chg_dir="yes" ;; 
            f* | F*) proc_type="func" ;; 
            v* | V*) proc_type="var" ;;
            t* | T*) proc_type="struct" ;;
            s* | debug*) debug_on='yes' ;;
         esac
    done
}
#>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>
#>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>
# main begins

[ "$#" -lt 1  ] &&  help_you;

dir= ; patt= ; word= ;
arg_list=("$@")

for i in "${arg_list[@]}" ; do
    case "$i" in
        -*) 
          i="${i#-}"   # remove '-'  
          [ -n "$i" ] && parse_inp "$i"
        ;;
        
        *) 
          # directory assignment || target word
          if [ -d "$i" ] ;  then
            [ "$chg_dir" = "yes" ] && { target_dir="$target_dir $i"; }  
          else 
            tar_word="$i"
          fi   
        ;;
    esac 
done

[ -z "$tar_word" ] && {echo 'missing target word'; exit 0;}
# { [ "$chg_dir" = "done" ] && [ -n "$target_dir" ]; } &&  cd "$target_dir";


case "$proc_type" in 
   func*)   pattern="^[[:space:]]*(export[[:space:]]+)?${tar_word}[[:space:]]*[:?+]?[=]?"  ;;
   var*)    pattern="^[[:space:]]*(export[[:space:]]+)?${tar_word}[[:space:]]*[:?+]?[=]?"  ;;
   struct*) pattern="^[[:space:]]*(export[[:space:]]+)?${tar_word}[[:space:]]*[:?+]?[=]?"  ;;
esac

printf "in dir: "; printf "%s "  "$target_dir"; 
grep -RInE "$pattern" "$target_dir" 2>/dev/null
