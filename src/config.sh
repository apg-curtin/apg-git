#!/bin/bash


read_option() {

  local -n _result=${1}
 
  if [[ ${_result} == true ]]; then
    echo -e -n "${space}   [Current: ${GREEN}TRUE${NC}]"
  else
    echo -e -n "${space}   [Current: ${RED}FALSE${NC}]"
  fi

  local orig=${_result}
  _result=NULL

  while [[ ${_result} == NULL ]]
  do
    read -rsn1 key
    if [[ ${key} == y || ${key} == Y ]]; then
      _result=true
    elif [[ ${key} == n || ${key} == N ]]; then
      _result=false
    elif [[ ${key} == '' ]]; then
      _result=${orig}
    fi
  done
  
  if [[ ${_result} == true ]]; then
    echo -e "${CL}${space}   [Current: ${GREEN}TRUE${NC}]"
  else
    echo -e "${CL}${space}   [Current: ${RED}FALSE${NC}]"
  fi
 
  [[ ${_result} != ${orig} ]] && sleep 0.5

}

configure_apg_git() {
  local _config_file=${1}
  local _yaml=${2}
  local _req_config=${3}
  local -n _options=${4}
  
  local optnames=( ${!_options[@]} )

  touch ${_config_file}

  for option in ${optnames[@]}
  do
    if [[ $(${_yaml} '.config | has("'${option}'")' ${_config_file}) == true ]]; then
      _options[${option}]=$(${_yaml} '.config.'${option} ${_config_file})
    fi
  done
  
  if [[ ${req_config} == true ]]; then
    
    [[ ${_options[check_self_updates]} == true ]] && fetch_self_updates ${SELF_GIT_DIR} pid_fetch
    
    echo -e "${space}${YELLOW}[ CONFIGURING OPTIONS ]${NC}"
    echo -e "${space}Press [${YELLOW}space${NC}] to toggle options ${GREEN}ON${NC}/${RED}OFF${NC}"
    echo -e "${space}Press [${GREEN}enter${NC}] to finalise options"
    echo

    local -a preselection=( ${_options[@]} )

    declare _options_int
    multiselect _options_int optnames preselection

    for i in $(seq 0 $((${#optnames[@]}-1)))
    do
      opt=${optnames[${i}]}
      _options[${opt}]=${_options_int[${i}]}
    done

  fi

  for option in ${optnames[@]}
  do
    ${_yaml} '.config.'${option}'='${_options[${option}]} -i ${_config_file}
  done

  if [[ ${req_config} == true ]]; then
    echo
    echo -e "${space}${YELLOW}[ CONFIG COMPLETE; EXITING ]${NC}"

    [[ ${_options[check_self_updates]} == true ]] && check_self_updates ${SELF_GIT_DIR} ${pid_fetch}
    
    return 1
  fi

  return 0



}


