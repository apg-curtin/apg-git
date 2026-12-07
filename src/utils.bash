#!/bin/bash

# Define a function for ending the script so it can be called naturally at the script end
# as well as when SIGTERM (ctrl-C) is send
close() {
  #clear
  #tput rmcup #switch back to the primary terminal screen
  printf "${ESC}[?25h" #reenable cursor
  stty echo #reenable input echoing
  echo -e "${CL}"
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

loading_bar_orig() {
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

print_load() {
  local _n=${1}
  local _d=${2}
  local _w=${3}

  echo -e -n "${CL}|"
  for i in $(seq 1 ${_w})
  do
    if [[ ${i} -eq ${_n} ]]; then
      if [[ ${_d} == 1 ]]; then
        echo -n -e "${GREEN}>${NC}"
      else
        echo -n -e "${GREEN}<${NC}"
      fi
    else
      echo -n ' '
    fi
  done
  echo -n '|'


}


loading_bar() {
  local _p=${1}

  local t=0.08
  local n=1
  local w=10
  local d=1

  echo -n "["
  for i in $(seq 1 ${w})
  do
    echo -n "-"
  done
  echo -n "]"
  for i in $(seq 1 ${w})
  do
    echo -n -e "\b"
  done

  while kill -0 $p &>/dev/null
  do
    if [[ ${n} -gt ${w} || ${n} -lt 1 ]]; then
      d=$((${d}*-1))
    fi
     
    if [[ ${n} -gt 1 && ${n} -le ${w} ]]; then
      if [[ ${d} -eq 1 ]]; then
        echo -n -e "\b-${GREEN}█${NC}"
      else
        echo -n -e "\b\b${GREEN}█${NC}-\b"
      fi
      sleep ${t}
    fi
    n=$((${n}+${d}))
    #print_load ${n} ${d} ${w}

  done
  echo -e -n "${CL}"

}
