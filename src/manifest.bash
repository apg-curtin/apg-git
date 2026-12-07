#!/bin/bash
configure_manifest() {

  local _yaml=${1}
  local _config_file=${2}
  local _local_store=${3}
  
  local -n _options=${4}
  local -n _manifest_file=${5}
  local -n _manifest_file_online=${6}
    
  local -r manifest_repo="${_local_store%/}/manifest_repo"

  local url_initialised=true

  local did_init=false

  local _req_init=${options[init]}
  local _swap_manifest=${options[swap_manifest]}

  if [[ -f ${_config_file} ]]; then
    if [[ $(${_yaml} '.manifest | has("url")' ${_config_file}) == false ]]; then
      url_initialised=false
    fi
  else
    touch ${_config_file}
    url_initialised=false
  fi

  if [[ ${url_initialised} == false && ${_req_init} == false ]]; then
    echo -e "${space}${YELLOW}Not yet initialised${NC}"
  elif [[ ${url_initialised} == false && ${_req_init} == true ]]; then 
    echo -e "${space}${YELLOW}Initialising${NC}"
  elif [[ ${url_initialised} == true && ${_req_init} == true ]]; then 
    echo -e "${space}${YELLOW}Re-initialising directory${NC}"
    echo -e "${sspace}For safety, this operation will ${RED}not${NC} delete any existing repositories."
    echo 
  fi

  if [[ ${url_initialised} == false || ${_req_init} == true ]]; then

    did_init=true

    if [[ ${_swap_manifest} == true ]]; then
      echo -e "${space}${RED}ERROR: ${NC}You requested to swap manifests before initialisation"
      return 1
    fi

    echo -e "${sspace}Enter the URL of the git repo containing your manifest file:"
    local url=''
    local valid=false
    while [[ -z ${url} || ${valid} == false ]]
    do
      echo -n "${sspace}--> "
      printf "${ESC}[?25h" #reenable cursor
      read url
      printf "${ESC}[?25l" #disable cursor
    
      valid=true
      if [[ ! -z ${url} ]]; then
        if [[ ${url} != 'git@github.com:'?* ]]; then
          echo -e "${ssspace}${RED}Invalid URL ${NC}- it should begin with 'git@github.com:'"
          valid=false
        else
          echo -e "${ssspace}Validating URL" 
          git ls-remote ${url} &>/dev/null &
          p=$!
          echo -n "${ssspace}"
          loading_bar $p
          if ! wait $p; then
            echo -e "${ssspace}${RED}Invalid URL or broken connection${NC} - cannot find ${YELLOW}${url}${NC}"
            valid=false
          fi
          echo -e "${ssspace}${GREEN}Valid!${NC}"
        fi
      fi
    done
   
    #Set the manifest url in the config file:
    ${_yaml} '.manifest.url="'${url}'"' -i ${_config_file}

    #Delete the manifest file from the config file:
    ${_yaml} 'del(.manifest.file)' -i ${_config_file}
    
    [[ -d ${manifest_repo} ]] && rm -rf ${manifest_repo}

  fi

  #Now we are assured to have a manifest url in the config file
  #If the url was just (re)initialised then there will be no manifest repo at this point

  if [[ ! -d ${manifest_repo} ]]; then
    url=$(${_yaml} '.manifest.url' ${_config_file})
    
    did_init=true
   
    echo -e "${ssspace}Cloning manifest repo" 
    git clone ${url} ${manifest_repo} &>/dev/null &
    p=$!
    echo -n "${ssspace}"
    loading_bar $p
    if ! wait $p; then
      echo -e "${space}${RED}ERROR: failed to clone manifest repo:${NC}"
      echo -e "${space}${url} -> ${manifest_repo}"
    fi
    echo -e "${ssspace}${GREEN}Done!${NC}"
    echo
  else
    if [[ ${_options[check_manifest_updates]} == true ]]; then
      echo -e "${space}Checking for upstream commits to the manifest${NC}"
      echo -n "${space}"
      git -C ${manifest_repo} fetch &>/dev/null &
      p=$!
      loading_bar $p

      local commits_behind=$(git -C ${manifest_repo} rev-list --count HEAD..@{u})

      if [[ ${commits_behind} -ne 0 ]]; then
      
        echo -e "${space}${YELLOW}There are upstream commits to your manifest.${NC}"
        echo -e "${space}Press [y/Y] to pull them, or any other key to continue.${NC}"
        local key
        read -rsn1 key

        if [[ ${key} == y || ${key} == Y ]]; then
          echo -n "${space}"
          git -C ${manifest_repo} merge &>/dev/null &
          local p=$!
          loading_bar $p
        fi
      fi
      echo -e "${sspace}${GREEN}Up to date!${NC}"
    fi
  fi

  #Now we are assured to have the manifest repo present
  #The manifest file may or may not be chosen already at this point

  if [[ ${_swap_manifest} == true ]]; then
    ${_yaml} 'del(.manifest.file)' -i ${_config_file}
    echo
    echo -e "${space}${YELLOW}Swapping manifest${NC}"
    echo -e "${sspace}For safety, this operation will ${RED}not${NC} delete any existing repositories."
    echo
  fi

  local manifest_file_initialised=false
  if [[ $(${_yaml} '.manifest | has("file")' ${_config_file}) == true ]]; then
    _manifest_file=$(${_yaml} '.manifest.file' ${_config_file})
    [[ -f ${_manifest_file} ]] && manifest_file_initialised=true
  fi
  
  if [[ ${manifest_file_initialised} == false ]]; then
    
    did_init=true

    local files=( $(ls ${manifest_repo}/*.yaml 2>/dev/null) )
    local nfiles=${#files[@]}
    local nfilesm1=$((${nfiles}-1))
    if [[ ${nfiles} -eq 0 ]]; then
      echo -e "${space}${RED}ERROR: No <manifest>.yaml files found in the provided repo"
      return 1
    elif [[ ${nfiles} -eq 1 ]]; then
      _manifest_file=${files[0]}
      echo -e "${space}${GREEN}Located manifest file ${YELLOW}[ ${_manifest_file##*/} ]${NC}"
    else
      echo -e "${space}${YELLOW}Select a manifest file:${NC}"
     
      for i in $(seq 0 ${nfilesm1})
      do
        shortfiles[${i}]=${files[${i}]##*/}
      done

      select_option ${shortfiles[@]}
      i=$?
      _manifest_file=${files[${i}]}


      #for i in $(seq 0 ${nfilesm1}) 
      #do
      #  echo -e "${sspace}${BLUE}$((${i}+1)). ${NC}${files[${i}]##*/}"
      #done

      #echo
      #echo -e "${space}${YELLOW}Enter a number [1-${nfiles}] to choose a manifest file:${NC}"
      #local -i i 
      #local valid=false
      #while [[ ${valid} == false ]]
      #do
      #  echo -n "${sspace}--> "
      #  printf "${ESC}[?25h" #reenable cursor
      #  read i
      #  printf "${ESC}[?25l" #disable cursor
      #
      #  valid=true
      #  [[ ${i} -lt 1 || ${i} -gt ${nfiles} ]] && valid=false
      #done
      #_manifest_file=${files[$((${i}-1))]}

    fi
    
    ${_yaml} '.manifest.file="'${_manifest_file}'"' -i ${config_file}

  fi

  url=$(${_yaml} '.manifest.url' ${config_file})
  
  local temp="${url#git@}"
  temp=${temp%/}
  temp=${temp%.git}
  manifest_file_online="${temp}/${YELLOW}[${_manifest_file##*/}]${NC}"

  echo
  if [[ ${did_init} == true && ${_swap_manifest} == false ]]; then
    echo -e "${space}${GREEN}Initialisation completed${NC}"
    echo
  fi

  echo -e "${space}Manifest ${YELLOW}[ ${_manifest_file##*/} ]${NC}"
  echo

  return 0
}

process_manifest() {
  local _yaml=${1}
  local _src_dir=${2}
  local _manifest_file=${3}
  local _manifest_file_online=${4}
  local -n _repo_dirs=${5}
  local -n _repo_urls=${6}

  local -r _manifest='manifest'

  #Check existence of .common.fetch in manifest file
  local common_fetch='NULL'
  if [[ $(${_yaml} '.common | has("fetch")' ${_manifest_file}) == 'true' ]]; then
    common_fetch=$(${_yaml} '.common.fetch' ${_manifest_file})
  fi

  local valid_manifest=true

  #Check that manifest file contains a manifest
  if [[ $(${_yaml} 'has("manifest")' ${_manifest_file}) == false ]]; then
    echo -e "${space}${RED}ERROR: missing manifest in manifest file${NC}:"
    echo -e "${sspace}${manifest_file_online}"
    valid_manifest=false
  fi

  #Check existence of repos in manifest
  if [[ ${valid_manifest} == true ]]; then
    if [[ $(${_yaml} '[.'${_manifest}'[] | .repo] | length > 0' ${_manifest_file}) == 'false' ]]; then
      echo -e "${space}${RED}ERROR: no repos found in manifest ${YELLOW}${_manifest}${NC}"
      valid_manifest=false
    fi
  fi

  #Extract information from manifest file
  repos=( $(${_yaml} '.'${_manifest}'[].repo' ${_manifest_file}) )
  for repo in ${repos[@]} 
  do

    if [[ $(${_yaml} '.'${_manifest}'[] | select(.repo=="'${repo}'") | has("dir")' ${_manifest_file}) == 'true' ]]; then
      repo_dirs[${repo}]=$(${_yaml} '.'${_manifest}'[] | select(.repo=="'${repo}'") | .dir' ${_manifest_file})
    else
      repo_dirs[${repo}]="${repo}"
    fi
    
    if [[ $(${_yaml} '.'${_manifest}'[] | select(.repo=="'${repo}'") | has("fetch")' ${_manifest_file}) == 'true' ]]; then
      fetch=$(${_yaml} '.'${_manifest}'[] | select(.repo=="'${repo}'") | .fetch' ${_manifest_file})
    else
      fetch=${common_fetch}
      if [[ ${fetch} == 'NULL' ]]; then
        echo -e "${space}${RED}ERROR: missing fetch url for repo ${YELLOW}${repo} ${RED}in manifest ${YELLOW}${_manifest}${NC}"
        echo -e "${sspace}(Did you forget to define a common fetch url?)"
        valid_manifest=false
      fi
    fi
    repo_urls[${repo}]="${fetch%/}/${repo%.git}.git"

  done

  if [[ ${valid_manifest} == false && -f ${_src_dir}/sample_manifest.yaml ]]; then
    echo
    echo -e "${GREEN}${space}Example manifest file:${NC}"
    ${_yaml} -C ${_src_dir}/sample_manifest.yaml | sed "s/^/${sspace}/"
    return 1
  fi

  return 0
  
}
