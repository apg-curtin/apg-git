#!/bin/bash

# Define a function for ending the script so it can be called naturally at the script end
# as well as when SIGTERM (ctrl-C) is send
close() {
  #clear
  #tput rmcup #switch back to the primary terminal screen
  printf "${ESC}[?25h" #reenable cursor
  stty echo #reenable input echoing
  printf '\n'
  exit 0
}

startup() {

  #trap ctrl-c and call close()
  trap close SIGINT 
  
  #disable the cursor
  printf "${ESC}[?25l" 
 
  #tput smcup
  clear

  echo; echo
  echo -e "${space}${BLUE} █████${NC}╗ ${BLUE}██████${NC}╗  ${BLUE}██████${NC}╗      ${BLUE}██████${NC}╗ ${BLUE}██${NC}╗${BLUE}████████${NC}╗${NC}"
  echo -e "${space}${BLUE}██${NC}╔══${BLUE}██${NC}╗${BLUE}██${NC}╔══${BLUE}██${NC}╗${BLUE}██${NC}╔════╝     ${BLUE}██${NC}╔════╝ ${BLUE}██${NC}║╚══${BLUE}██${NC}╔══╝${NC}"
  echo -e "${space}${BLUE}███████${NC}║${BLUE}██████${NC}╔╝${BLUE}██${NC}║  ${BLUE}███${NC}╗    ${BLUE}██${NC}║  ${BLUE}███${NC}╗${BLUE}██${NC}║   ${BLUE}██${NC}║   ${NC}"
  echo -e "${space}${BLUE}██${NC}╔══${BLUE}██${NC}║${BLUE}██${NC}╔═══╝ ${BLUE}██${NC}║   ${BLUE}██${NC}║    ${BLUE}██${NC}║   ${BLUE}██${NC}║${BLUE}██${NC}║   ${BLUE}██${NC}║   ${NC}"
  echo -e "${space}${BLUE}██${NC}║  ${BLUE}██${NC}║${BLUE}██${NC}║     ╚${BLUE}██████${NC}╔╝    ╚${BLUE}██████${NC}╔╝${BLUE}██${NC}║   ${BLUE}██${NC}║   ${NC}"
  echo -e "${space}${NC}╚═╝  ╚═╝╚═╝      ╚═════╝      ╚═════╝ ╚═╝   ╚═╝   ${NC}"
  echo; echo

  return 0

}

loading_bar() {
  local _p=${1}

  echo -n "${GREEN}"
  local t=0.1
  local n=0
  while kill -0 $p &>/dev/null
  do
    n=$((${n}+1))
    sleep ${t}
    echo -n '█'
    [[ ${n} -gt $(($(tput cols)/2)) ]] && t=$(echo ${t} | awk '{print $1*1.1}')
  done
  echo -n -e "${CL}${NC}"

}
