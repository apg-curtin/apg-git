#!/bin/bash

set -u

declare -r realpath=${1}
shift 1

#-=-= GLOBAL VARIABLE DECLARATIONS =-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=
declare -r SRCDIR="$(dirname $(readlink -f $0))"

declare -r SELF_GIT_DIR="$(dirname ${SRCDIR})"

declare -r space="  "
declare -r sspace="${space}${space}"
declare -r ssspace="${space}${sspace}"

declare -r rootdir="${PWD}"

#Terminal escape character
declare -r ESC=$( printf "\033")

#Clear the line and move cursor back to beginning of line
declare -r CL="\r${ESC}[2K"

# Terminal escape codes to generate coloured text  
declare -r NC="${ESC}[0m" # No Color
declare -r NH="${ESC}[7;37m" # No Highlighting

declare -r with_colours=true

if [[ ${with_colours} == true ]]; then
  declare -r RED="${ESC}[1;31m"
  declare -r YELLOW="${ESC}[1;33m"
  declare -r GREEN="${ESC}[1;32m"
  declare -r BLUE="${ESC}[1;34m"
  declare -r PURPLE="${ESC}[1;35m"
  declare -r HLGREEN="$ESC[7;32m"
  declare -r HLPURPLE="$ESC[7;35m"
else
  declare -r RED=${NC}
  declare -r YELLOW=${NC}
  declare -r GREEN=${NC}
  declare -r BLUE=${NC}
  declare -r PURPLE=${NC}
  declare -r HLGREEN=${NH}
  declare -r HLPURPLE=${NH}
fi
  
source_dependencies() {
  local error=false
  local sources_dir=$1
  shift 1
  for dependency 
  do
    source ${sources_dir}/${dependency}  || { echo -e "${RED}Error${NC}: cannot source required script file ${sources_dir}/${YELLOW}${dependency}${NC}"; error=true; }
  done
  [[ ${error} == true ]] && return 1
  return 0
}

#-=-= MAIN SCRIPT STARTS HERE -=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=

if git status &>/dev/null; then
  echo -e "${space}${RED}ERROR: ${NC}The current directory is a git repo (or is a subdir of a git repo)."
  echo -e "${space}       Please run me somewhere else!"
  exit 1
fi

declare -r local_store_name='.apg-git-local-store'

dir=$(dirname ${rootdir})
while [[ "${dir}" != "/" ]]
do
  target=${dir}/${local_store_name}
  if [[ -d ${target} ]]; then
    echo -e "${space}${RED}ERROR: ${NC}The current directory is a subdir of an existing APG-GIT directory"
    echo -e "${space}       Existing: ${dir}"
    exit 1
  fi
  dir=$(dirname ${dir})
done

if ! curl -I https://github.com &>/dev/null; then
  echo -e "${space}${RED}ERROR: ${NC}Cannot connect to github."
  exit 1
fi

declare -r local_store="${rootdir}/.apg-git-local-store"
mkdir -p ${local_store}

declare -r config_file="${local_store}/.config.yaml"

source_dependencies ${SRCDIR} 'utils.sh' 'opts.sh' 'yaml.sh' 'config.sh' 'git.sh' 'manifest.sh' 'menu.sh' || exit 1

startup

if which yq &>/dev/null; then
  declare -r yaml=$(which yq)
else
  declare -r yaml="${local_store}/yq"
fi

[[ -f ${yaml} && -x ${yaml} ]] || install_yaml ${yaml} || close

declare req_init=false
declare swap_manifest=false
declare req_config=false
process_cli_options req_init swap_manifest req_config ${SRCDIR} ${yaml} $0 $@ || close

declare -A options
#Defaults:
options[check_self_updates]=true
options[check_manifest_updates]=true
options[new_option]=false

#Read/modify config file:
configure_apg_git ${config_file} ${yaml} ${req_config} options || close

#From command line:
options[init]=${req_init}
options[swap_manifest]=${swap_manifest}

declare pid_fetch
[[ ${options[check_self_updates]} == true ]] && fetch_self_updates ${SELF_GIT_DIR} pid_fetch

declare manifest_file=''
declare manifest_online=''
configure_manifest ${yaml} ${config_file} ${local_store} options manifest_file manifest_file_online || close

declare -A repo_dirs
declare -A repo_urls
process_manifest ${yaml} ${SRCDIR} ${manifest_file} ${manifest_file_online} repo_dirs repo_urls || close 

#Check all remotes are valid
#check_remotes ${repo_urls[@]} || close !TODO taking a long time with many remotes?

#Do the sync
for repo in ${repos[@]}
do
  update_repo ${repo} ${repo_dirs[${repo}]} ${repo_urls[${repo}]}
done


[[ ${options[check_self_updates]} == true ]] && check_self_updates ${SELF_GIT_DIR} ${pid_fetch}

close 
