#!/bin/bash
  
process_cli_options() {
  local -n _req_init=${1}
  local -n _swap_manifest=${2}
  local -n _config_apg_git=${3}
  local _src_dir=${4}
  local _yaml=${5}
  local scriptname=${6##*/}

  shift 6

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
    if [[ ${valid} == true ]]; then
      echo
      echo -e "${sspace}When initialising, the util will ask you to provide a URL to a git repository"
      echo -e "${sspace}containing one of more manifest files. These are YAML files specifying the git"
      echo -e "${sspace}repos to sync and the directories to put them in." 
      if [[  -f ${_src_dir}/sample_manifest.yaml ]]; then
        echo
        echo -e "${GREEN}${sspace}Example manifest file:${NC}"
        ${_yaml} -C ${_src_dir}/sample_manifest.yaml | sed "s/^/${ssspace}/"
      fi
    fi
    return 1
  fi

  return 0
}
