#!/bin/bash
  
process_cli_options() {
  local -n _req_init=${1}
  local -n _swap_manifest=${2}
  local -n _config_apg_git=${3}
  local scriptname=${4##*/}

  shift 4

  local valid=true

  if [[ $# -eq 0 ]]; then
    return 0
  elif [[ $# -gt 1 ]]; then
    valid=false
  fi

  _req_init=false
  _swap_manifest=false
  _config_apg_git=false
  local req_help=false

  case ${1} in
    'init')
      _req_init=true
      ;;
    'swap')
      _swap_manifest=true
      ;;
    'config')
      _config_apg_git=true
      ;;
    'help')
      req_help=true
      ;;
    *)
      valid=false
      ;;
  esac

  if [[ ${valid} == false ]]; then
    echo -e "${space}${RED}Invalid arguments${NC}"
    echo -e "${space}Usage:"
  fi
  if [[ ${req_help} == true ]]; then
    echo -e "${space}${YELLOW}[ HELP ]${NC}"
  fi
    
  if [[ ${valid} == false || ${req_help} == true ]]; then
    echo -e "${sspace}${GREEN}${scriptname}        ${NC}: Perform sync. Intialise if not already done."
    echo -e "${sspace}${GREEN}${scriptname} init   ${NC}: Initialise (or re-initialise) the directory."
    echo -e "${sspace}${GREEN}${scriptname} swap   ${NC}: Swap to a different manifest."
    echo -e "${sspace}${GREEN}${scriptname} config ${NC}: Configure options for the user experience."
    return 1
  fi


  return 0
}
