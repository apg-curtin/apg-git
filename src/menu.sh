#!/bin/bash

#https://unix.stackexchange.com/questions/146570/arrow-key-enter-menu


function select_option {

    # little helpers for terminal print control and key input
    local _ESC=$( printf "\033")
    cursor_blink_on()  { printf "$_ESC[?25h"; }
    cursor_blink_off() { printf "$_ESC[?25l"; }
    cursor_to()        { printf "$_ESC[$1;${2:-1}H"; }
    print_option()     { printf "   $1 "; }
    print_selected()   { printf "  $_ESC[7m $1 $_ESC[27m"; }
    print_chosen()     { printf "  ${HLGREEN} $1 ${NC}"; }
    get_cursor_row()   { IFS=';' read -sdR -p $'\E[6n' ROW COL; echo ${ROW#*[}; }
    key_input()        { read -s -n3 key 2>/dev/null >&2
                         if [[ $key = $_ESC[A ]]; then echo up;    fi
                         if [[ $key = $_ESC[B ]]; then echo down;  fi
                         if [[ $key = ""     ]]; then echo enter; fi; }

    # initially print empty new lines (scroll down if at bottom of screen)
    for opt; do printf "\n"; done

    # determine current screen position for overwriting the options
    local lastrow=`get_cursor_row`
    local startrow=$(($lastrow - $#))

    # ensure cursor and input echoing back on upon a ctrl+c during read -s
    trap "cursor_blink_on; stty echo; printf '\n'; exit" 2
    cursor_blink_off

    local selected=0
    while true; do
        # print options by overwriting the last lines
        local idx=0
        for opt; do
            cursor_to $(($startrow + $idx))
            if [ $idx -eq $selected ]; then
                print_selected "$opt"
            else
                print_option "$opt"
            fi
            ((idx++))
        done

        # user key control
        case `key_input` in
            enter) break;;
            up)    ((selected--));
                   if [ $selected -lt 0 ]; then selected=$(($# - 1)); fi;;
            down)  ((selected++));
                   if [ $selected -ge $# ]; then selected=0; fi;;
        esac
    done
    
   
    for i in $(seq 1 6)
    do
      local idx=0
      for opt; do
          cursor_to $(($startrow + $idx))
          if [ $idx -eq $selected ]; then
            if [[ $((${i}%2)) -eq 0 ]]; then   
              print_chosen "$opt"
            else
              print_selected "$opt"
            fi
          else
              print_option "$opt"
          fi
          ((idx++))
      done
      sleep 0.04
    done
    
    sleep 0.25
   
    #cursor_to $((${startrow}-1))
    #for i in $(seq 1 $((${#opts}+1))); do echo -e "${CL}"; done
    
    #cursor_to $(($startrow-1))

    echo ""
  
    return $selected
}

multiselect() {
    # little helpers for terminal print control and key input
    local _ESC=$( printf "\033")
    cursor_blink_on()   { printf "$_ESC[?25h"; }
    cursor_blink_off()  { printf "$_ESC[?25l"; }
    cursor_to()         { printf "$_ESC[$1;${2:-1}H"; }
    print_inactive()    { printf "$2   $1 "; }
    print_active()      { printf "$2  $_ESC[7m $1 $_ESC[27m"; }
    get_cursor_row()    { IFS=';' read -sdR -p $'\E[6n' ROW COL; echo ${ROW#*[}; }

    local return_value=$1
    local -n _options=$2
    local -n _defaults=$3

    local selected=()
    for ((i=0; i<${#_options[@]}; i++)); do
        if [[ ${_defaults[i]} = "true" ]]; then
            selected+=("true")
        else
            selected+=("false")
        fi
        printf "\n"
    done

    # determine current screen position for overwriting the options
    local lastrow=`get_cursor_row`
    local startrow=$(($lastrow - ${#_options[@]}))

    # ensure cursor and input echoing back on upon a ctrl+c during read -s
    trap "cursor_blink_on; stty echo; printf '\n'; exit" 2
    cursor_blink_off

    key_input() {
        local key
        IFS= read -rsn1 key 2>/dev/null >&2
        if [[ $key = ""      ]]; then echo enter; fi;
        if [[ $key = $'\x20' ]]; then echo space; fi;
        if [[ $key = "k" ]]; then echo up; fi;
        if [[ $key = "j" ]]; then echo down; fi;
        if [[ $key = $'\x1b' ]]; then
            read -rsn2 key
            if [[ $key = [A || $key = k ]]; then echo up;    fi;
            if [[ $key = [B || $key = j ]]; then echo down;  fi;
        fi
    }

    toggle_option() {
        local option=$1
        if [[ ${selected[$option]} == true ]]; then
            selected[$option]=false
        else
            selected[$option]=true
        fi
    }

    print_options() {
        # print options by overwriting the last lines
        local idx=0
        for option in "${_options[@]}"; do
            local prefix="[ ]"
            if [[ ${selected[idx]} == true ]]; then
              prefix="  [\e[38;5;46m✔\e[0m]"
            else
              prefix="  [\e[1;31m✘\e[0m]"
            fi

            cursor_to $(($startrow + $idx))
            if [ $idx -eq $1 ]; then
                print_active "$option" "$prefix"
            else
                print_inactive "$option" "$prefix"
            fi
            ((idx++))
        done
    }

    local active=0
    while true; do
        print_options $active

        # user key control
        case `key_input` in
            space)  toggle_option $active;;
            enter)  print_options -1; break;;
            up)     ((active--));
                    if [ $active -lt 0 ]; then active=$((${#_options[@]} - 1)); fi;;
            down)   ((active++));
                    if [ $active -ge ${#_options[@]} ]; then active=0; fi;;
        esac
    done

    # cursor position back to normal
    cursor_to $lastrow
    printf "\n"
    cursor_blink_on

    eval $return_value='("${selected[@]}")'
}

#opts=( 'file 1' 'longerfile 2')
#
#select_option "${opts[@]}"
#
#echo $?
#
#my_options=(   "Option 1"  "Option 2"  "Option 3" )
#preselection=( "true"      "true"      "false"    )
#
#multiselect result my_options preselection
#
#echo ${result[@]}
