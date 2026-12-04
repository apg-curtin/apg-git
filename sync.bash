#!/bin/bash

#-=-= GLOBAL VARIABLE DECLARATIONS =-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=
  declare -r root_dir="${PWD}"
  declare -r space="  "
  declare -r sspace="${space}${space}"
  declare -r ssspace="${space}${sspace}"
  
  #Terminal escape character
  declare -r ESC=$( printf "\033")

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
  

#-=-= END GLOBAL VARIABLE DECLARATIONS =-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=
  

#-=-= FUNCTION DEFINITIONS =-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=
  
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
  
  update_repo() {
    local repo=${1}
    local dir=${2}
    local url=${3}
    local fetch_url=${url#*@}
    fetch_url=${fetch_url%.git}

    realdir="$(realpath -m ${dir})"

    if [[ "${realdir}" != "${PWD}" && "${realdir}" != "${PWD}/"* ]]; then
      echo -e "${sspace}${RED}ERROR: directory ${NC}[${realdir}] ${RED}for repo ${NC}${repo} ${RED}is above the current directory.${NC}"
      close
    fi

    local temp_file=$(mktemp)
    local msg_file=$(mktemp)

    echo -e "${space}${YELLOW}[ ${fetch_url} -> ./${2} ]${NC}"

    mkdir -p ${dir}

    if ! git check-ignore ${dir} &>/dev/null; then
      echo ${dir} >> .git/info/exclude 
    fi
   
    {
      if ls ${dir}/.git &>/dev/null; then #Already a git repo
        local remote=$(git -C ${dir} remote)
        local remote_url=$(git -C ${dir} remote get-url ${remote})
        if [[ ! ${remote_url} == ${url} ]]; then
          echo -e "${sspace}${RED}ERROR: URL mismatch${NC}"
          echo ${remote_url} ${url}
          exit 1
        fi

        git -C ${dir} fetch --prune &>${temp_file}
        if [[ $? -ne 0 ]]; then
          echo -e "${sspace}${RED}ERROR: git fetch FAILED${NC}"
          echo 
          echo "${sspace}${YELLOW}Message from git:${NC}"
          sed "s/^/${sspace}|${space}/" ${temp_file} 
          exit 1
        fi

        echo "${GREEN}Repository fetched${NC}" > ${msg_file}

        local curr_branch=$(git -C ${dir} branch --show-current)

        for branch in $(git -C ${dir} for-each-ref --format='%(refname:lstrip=3)' refs/remotes/)
        do
          [[ "${branch}" == "HEAD" ]] && continue

          git -C ${dir} switch ${branch} &>/dev/null
          if [[ $? -ne 0 ]]; then
            echo -e "${sspace}${RED}ERROR: git switch FAILED${NC}"
            echo 
            echo "${sspace}${YELLOW}Message from git:${NC}"
            sed "s/^/${sspace}|${space}/" ${temp_file} 
            exit 1
          fi
          local old_head=$(git -C ${dir} rev-parse HEAD)
          git -C ${dir} merge &>/dev/null 
          if [[ $? -ne 0 ]]; then
            echo -e "${sspace}${RED}ERROR: git merge [${branch}] FAILED${NC}"
            echo 
            echo "${sspace}${YELLOW}Message from git:${NC}"
            sed "s/^/${sspace}|${space}/" ${temp_file} 
            exit 1
          fi
          local new_head=$(git -C ${dir} rev-parse HEAD)
          echo "|" >> ${msg_file}
          
          [[ "${branch}" == "${curr_branch}" ]] && branch="${PURPLE}*${curr_branch}${NC}"

          if [[ "${new_head}" == "${old_head}" ]]; then
            echo "|-[${branch}] : no updates" >> ${msg_file}
          else
            echo "|-[${branch}] : updated" >> ${msg_file}
          fi

        done

        git -C ${dir} switch ${curr_branch} &>/dev/null

      else
        #Either new directory or existing directory thats not a repo
        if [[ ! -z $(ls -A ${dir}) ]]; then
          echo -e ${sspace}"${RED}ERROR: directory already exists and isn't empty${NC}"
          exit 1
        fi

        git clone ${url} ${dir} &>${temp_file}
        if [[ $? -ne 0 ]]; then
          echo -e "${sspace}${RED}ERROR: git clone FAILED${NC}"
          echo 
          echo "${sspace}${YELLOW}Message from git:${NC}"
          sed "s/^/${sspace}|${space}/" ${temp_file} 
          exit 1
        fi

        local branch=$(git -C ${dir} branch --show-current)
        echo "${GREEN}Repository cloned${NC}" > ${msg_file}
        echo "[branch = ${branch}]" >> ${msg_file}

      fi

    } &

    p=$!

    echo -n "${sspace}${GREEN}"
    while kill -0 $p &>/dev/null
    do
      sleep 0.5
      echo -n '█'
    done
    echo -n "${NC}"

    if ! wait $p; then
      echo -e "\r                               "
      close
    fi

    echo -e "\r$(sed "s/^/${sspace}/" ${msg_file})                     "
    echo
  }

  check_remotes() {
    echo -e "${space}${YELLOW}[ Validating remotes ]"
    local -A pids
    for url 
    do
      git ls-remote ${url} &>/dev/null &
      pids[${url}]=$!
    done
    success=true
    
    echo -n "${sspace}${GREEN}"
    while : 
    do
      sleep 0.5
      echo -n '█'
      finished=true
      for url
      do
        kill -0 ${pids[${url}]} &>/dev/null && finished=false
      done
      [[ ${finished} == true ]] && break 
    done
    echo -n -e "\r${NC}                                       "
      
    for url 
    do
      if ! wait ${pids[${url}]}; then
        echo -e "\r${sspace}${RED}ERROR:${NC} cannot find remote ${url}"
        success=false
      fi
    done
    [[ ${success} == false ]] && close
    echo -e "\r${sspace}${GREEN}Success!${NC}"
    echo
  }
  
#-=-= END FUNCTION DEFINITIONS =-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-




#-=-= MAIN SCRIPT START =-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=
  
  #trap ctrl-c and call close()
  trap close SIGINT 

  declare -r yaml=".apg-git/yq"
  mkdir -p .apg-git

  if ! git check-ignore .apg-git &>/dev/null; then
    echo .apg-git >> .git/info/exclude 
  fi
  
  case "$(uname -s)" in
    Linux)
      os='linux'
      ;;
    Darwin)
      is='darwin'
      ;;
    *)
      echo -e "${space}${RED}ERROR: Invalid OS ${YELLOW}$(uname -s)${NC}" >&2
      close
      ;;
  esac
  
  case "$(uname -m)" in
    x86_64)
      arch='amd64'
      ;;
    arm64)
      arch='arm64'
      ;;
    *)
      echo -e "${space}${RED}ERROR: Invalid architecture ${YELLOW}$(uname -m)${NC}" >&2
      close
      ;;
  esac
  
  yd_url="https://github.com/mikefarah/yq/releases/latest/download/yq_${os}_${arch}"
  if [[ ! -f ${yaml} ]]; then
    wget ${yd_url} -O ${yaml} &>/dev/null
    if [[ ! -f ${yaml} ]]; then
      echo -e "${space}${RED}ERROR: yq installation failed${NC}" >&2
      echo -e "${space}${yd_url}"
      close
    fi
    chmod +x ${yaml}
  fi

  #Process options
  manifest_file='manifests.yaml'
  manifest='default'
  while getopts ":f:m:" opt; do
    case "${opt}" in
      f)
        manifest_file="${OPTARG}"
        ;;
      m)
        manifest="${OPTARG}"
        ;;
      \?)
        echo -e "${space}${RED}ERROR: Invalid option ${YELLOW}-${OPTARG}${NC}" >&2
        close
        ;;
      :)
        echo -e "${RED}Option ${YELLOW}-${OPTARG} ${RED}requires an argument.${NC}" >&2
        close
    esac
  done

  #Check no extra arguments
  shift $((OPTIND - 1))
  if [[ $# -gt 0 ]]; then
    echo -e "${space}${RED}ERROR: Invalid option(s)${NC}" >&2
    echo -e "${space}Usage: $0 [-f manifest_file.yaml] [-m manifest]" >&2
    close
  fi

  #disable the cursor
  printf "${ESC}[?25l" 
 
  #Print startup logo
  echo; echo
  echo -e "${space}${BLUE} █████${NC}╗ ${BLUE}██████${NC}╗  ${BLUE}██████${NC}╗      ${BLUE}██████${NC}╗ ${BLUE}██${NC}╗${BLUE}████████${NC}╗${NC}"
  echo -e "${space}${BLUE}██${NC}╔══${BLUE}██${NC}╗${BLUE}██${NC}╔══${BLUE}██${NC}╗${BLUE}██${NC}╔════╝     ${BLUE}██${NC}╔════╝ ${BLUE}██${NC}║╚══${BLUE}██${NC}╔══╝${NC}"
  echo -e "${space}${BLUE}███████${NC}║${BLUE}██████${NC}╔╝${BLUE}██${NC}║  ${BLUE}███${NC}╗    ${BLUE}██${NC}║  ${BLUE}███${NC}╗${BLUE}██${NC}║   ${BLUE}██${NC}║   ${NC}"
  echo -e "${space}${BLUE}██${NC}╔══${BLUE}██${NC}║${BLUE}██${NC}╔═══╝ ${BLUE}██${NC}║   ${BLUE}██${NC}║    ${BLUE}██${NC}║   ${BLUE}██${NC}║${BLUE}██${NC}║   ${BLUE}██${NC}║   ${NC}"
  echo -e "${space}${BLUE}██${NC}║  ${BLUE}██${NC}║${BLUE}██${NC}║     ╚${BLUE}██████${NC}╔╝    ╚${BLUE}██████${NC}╔╝${BLUE}██${NC}║   ${BLUE}██${NC}║   ${NC}"
  echo -e "${space}${NC}╚═╝  ╚═╝╚═╝      ╚═════╝      ╚═════╝ ╚═╝   ╚═╝   ${NC}"
  echo; echo
  
  #Check existence of manifest file
  if [[ ! -f ${manifest_file} ]]; then
    echo -e "${space}${RED}ERROR: Manifest file ${YELLOW}${manifest_file}${RED} not found.${NC}"
    close
  fi
  
  #Check existence of manifest in the manifest file
  if [[ $(${yaml} 'has("'${manifest}'")' ${manifest_file}) == 'false' ]]; then
    echo -e "${space}${RED}ERROR: manifest ${YELLOW}${manifest}${RED} not found in ${YELLOW}${manifest_file} ${RED}file${NC}"
    close
  fi
  
  #Check existence of .common.fetch in manifest file
  common_fetch='NULL'
  if [[ $(${yaml} '.common | has("fetch")' ${manifest_file}) == 'true' ]]; then
    common_fetch=$(${yaml} '.common.fetch' ${manifest_file})
  fi
  declare -r common_fetch

  #Check existence of repos in manifest
  if [[ $(${yaml} '[.'${manifest}'[] | .repo] | length > 0' ${manifest_file}) == 'false' ]]; then
    echo -e "${space}${RED}ERROR: no repos found in manifest ${YELLOW}${manifest}${NC}"
    close
  fi

  #Extract information from manifest file
  repos=( $(${yaml} '.'${manifest}'[].repo' ${manifest_file}) )
  declare -A repo_dirs
  declare -A repo_urls
  for repo in ${repos[@]} 
  do

    if [[ $(${yaml} '.'${manifest}'[] | select(.repo=="'${repo}'") | has("dir")' ${manifest_file}) == 'true' ]]; then
      repo_dirs[${repo}]=$(${yaml} '.'${manifest}'[] | select(.repo=="'${repo}'") | .dir' ${manifest_file})
    else
      repo_dirs[${repo}]="${repo}"
    fi
    
    if [[ $(${yaml} '.'${manifest}'[] | select(.repo=="'${repo}'") | has("fetch")' ${manifest_file}) == 'true' ]]; then
      fetch=$(${yaml} '.'${manifest}'[] | select(.repo=="'${repo}'") | .fetch' ${manifest_file})
    else
      fetch=${common_fetch}
    fi
    repo_urls[${repo}]="${fetch%/}/${repo%.git}.git"

  done
  
  #Check all remotes are valid
  #check_remotes ${repo_urls[@]} !TODO taking a long time with many remotes?

  #Do the sync
  for repo in ${repos[@]}
  do
    update_repo ${repo} ${repo_dirs[${repo}]} ${repo_urls[${repo}]}
  done
  
  close
