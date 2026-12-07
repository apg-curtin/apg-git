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

configure_apg_git_old() {
  local _config_file=${1}
  local _yaml=${2}
  local -n _options=${3}
  
  for option in 'check_self_updates' 'check_manifest_updates'
  do

    if [[ $(${_yaml} '.config | has("'${option}'")' ${_config_file}) == true ]]; then
      _options[${option}]=$(${_yaml} '.config.'${option} ${_config_file})
    fi

  done

  if [[ ${options[config]} == true ]]; then
    
    echo -e "${space}${YELLOW}[ CONFIGURING OPTIONS ]${NC}"
    echo -e "${space}  Press [y/n] to change options or [enter] to keep the same"
    
    echo
    echo -e "${space}1. Check for manifest updates each time?"
    read_option options[check_manifest_updates]
    
    echo
    echo -e "${space}2. Check for updates of this utility each time? [y/n]"
    read_option options[check_self_updates]

  fi
  
  for option in 'check_self_updates' 'check_manifest_updates'
  do
    ${_yaml} '.config.'${option}'='${_options[${option}]} -i ${_config_file}
  done

  if [[ ${options[config]} == true ]]; then
    echo
    echo -e "${space}${YELLOW}[ CONFIG COMPLETE; EXITING ]${NC}"
    return 1
  fi

  return 0
}

configure_apg_git() {
  local _config_file=${1}
  local _yaml=${2}
  local -n _options=${3}
  
  local optnames=( 'check_self_updates' 'check_manifest_updates' )

  touch ${_config_file}

  for option in ${optnames[@]}
  do
    if [[ $(${_yaml} '.config | has("'${option}'")' ${_config_file}) == true ]]; then
      _options[${option}]=$(${_yaml} '.config.'${option} ${_config_file})
    fi
  done
  
  if [[ ${options[config]} == true ]]; then
    
    echo -e "${space}${YELLOW}[ CONFIGURING OPTIONS ]${NC}"
    echo -e "${space}Press [${YELLOW}space${NC}] to toggle options ${GREEN}ON${NC}/${RED}OFF${NC}"
    echo -e "${space}Press [${GREEN}enter${NC}] to finalise options"
    echo

    local -a preselection=( ${_options[check_self_updates]} ${options[check_manifest_updates]} )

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

  if [[ ${options[config]} == true ]]; then
    echo
    echo -e "${space}${YELLOW}[ CONFIG COMPLETE; EXITING ]${NC}"
    return 1
  fi

  return 0



}


