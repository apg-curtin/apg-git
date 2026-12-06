#!/bin/bash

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
  echo -n -e "${CL}${NC}"
    
  for url 
  do
    if ! wait ${pids[${url}]}; then
      echo -e "${CL}${sspace}${RED}ERROR:${NC} cannot find remote ${url}"
      success=false
    fi
  done
  [[ ${success} == false ]] && return 1
  echo -e "${CL}${sspace}${GREEN}Success!${NC}"
  echo

  return 0

}
  
update_repo() {
  local repo=${1}
  local dir=${2}
  local url=${3}
  local fetch_url=${url#*@}
  fetch_url=${fetch_url%.git}

  realdir="$(${realpath} -m ${dir})"

  if [[ "${realdir}" != "${PWD}" && "${realdir}" != "${PWD}/"* ]]; then
    echo -e "${sspace}${RED}ERROR: directory ${NC}[${realdir}] ${RED}for repo ${NC}${repo} ${RED}is above the current directory.${NC}"
    return 1
  fi

  local temp_file=$(mktemp)
  local msg_file=$(mktemp)

  echo -e "${space}${YELLOW}[ ${fetch_url} -> ./${2} ]${NC}"

  mkdir -p ${dir}

  {
    if ls ${dir}/.git &>/dev/null; then #Already a git repo
      local remote=$(git -C ${dir} remote)
      local remote_url=$(git -C ${dir} remote get-url ${remote})
      if [[ ! ${remote_url} == ${url} ]]; then
        echo "${RED}ERROR: URL mismatch${NC}" >> ${msg_file}
        echo ${remote_url} ${url} >> ${msg_file}
        return 1
      fi

      git -C ${dir} fetch --prune &>${temp_file}
      if [[ $? -ne 0 ]]; then
        echo "${RED}ERROR: git fetch FAILED${NC}" >> ${msg_file}
        echo "${YELLOW}Message from git:${NC}" >> ${msg_file}
        sed "s/^/|${space}/" ${temp_file} >> ${msg_file}
        return 1
      fi

      echo "${GREEN}Repository fetched${NC}" >> ${msg_file}

      local curr_branch=$(git -C ${dir} branch --show-current)

      for branch in $(git -C ${dir} for-each-ref --format='%(refname:lstrip=3)' refs/remotes/)
      do
        [[ "${branch}" == "HEAD" ]] && continue
        
        echo "|" >> ${msg_file}

        git -C ${dir} switch ${branch} &>${temp_file}
        if [[ $? -ne 0 ]]; then
          echo "|-[${branch}] : ${RED}ERROR: git switch ${NC}[${curr_branch}->${branch}] ${RED}FAILED${NC}" >> ${msg_file}
          echo "${sspace}${YELLOW}Message from git:${NC}" >> ${msg_file}
          sed "s/^/${sspace}|${space}/" ${temp_file} >> ${msg_file}
          return 1
        fi
        local old_head=$(git -C ${dir} rev-parse HEAD)
        git -C ${dir} merge &>${temp_file}
        if [[ $? -ne 0 ]]; then
          echo "|-[${branch}] : ${RED}ERROR: git merge ${NC}[${branch}] ${RED}FAILED${NC}" >> ${msg_file}
          echo "${sspace}${YELLOW}Message from git:${NC}" >> ${msg_file} 
          sed "s/^/${sspace}|${space}/" ${temp_file} >> ${msg_file}
          return 1
        fi
        local new_head=$(git -C ${dir} rev-parse HEAD)
        
        [[ "${branch}" == "${curr_branch}" ]] && branch="${PURPLE}*${curr_branch}${NC}"

        if [[ "${new_head}" == "${old_head}" ]]; then
          echo "|-[${branch}] : no updates" >> ${msg_file}
        else
          echo "|-[${branch}] : updated" >> ${msg_file}
        fi

      done

      git -C ${dir} switch ${curr_branch} &>${temp_file}
      if [[ $? -ne 0 ]]; then
        echo "" >> ${msg_file}
        echo "${RED}ERROR: git switch ${NC}[back to ${branch}] ${RED}:FAILED${NC}" >> ${msg_file}
        echo "${YELLOW}Message from git:${NC}" >> ${msg_file}
        sed "s/^/|${space}/" ${temp_file} >> ${msg_file}
        return 1
      fi

    else
      #Either new directory or existing directory thats not a repo
      if [[ ! -z $(ls -A ${dir}) ]]; then
        echo "${RED}ERROR: directory already exists and isn't empty${NC}" >> ${msg_file}
        return 1
      fi

      git clone ${url} ${dir} &>${temp_file}
      if [[ $? -ne 0 ]]; then
        echo "{RED}ERROR: git clone FAILED${NC}" >> ${msg_file}
        echo "${YELLOW}Message from git:${NC}" >> ${msg_file}
        sed "s/^/|${space}/" ${temp_file} >> ${msg_file}
        return 1
      fi

      local branch=$(git -C ${dir} branch --show-current)
      echo "${GREEN}Repository cloned${NC}" >> ${msg_file}
      echo "[branch = ${branch}]" >> ${msg_file}

    fi

  } &

  p=$!

  echo -n "${sspace}"
  loading_bar $p

  echo -e "${CL}$(sed "s/^/${sspace}/" ${msg_file})"
  echo
  
  return 0

}

fetch_self_updates() {
  local _self_git_dir=${1}
  local -n _p=${2}

  if [[ -d ${_self_git_dir}/.git ]]; then
    git -C ${_self_git_dir} fetch &>/dev/null &
    _p=$!
  else
    p='NULL'
  fi
}

check_self_updates() {
  local _self_git_dir=${1}
  local _p=${2}

  [[ ${_p} == 'NULL' ]] && return 0

  wait $_p

  [[ -d ${_self_git_dir}/.git ]] || return 0

  local commits_behind=$(git -C ${_self_git_dir} rev-list --count HEAD..@{u})

  if [[ ${commits_behind} -ne 0 ]]; then
    echo -e "${space}${PURPLE}Psst!${NC} There are upstream commits to the APG GIT utility."
    echo -e "${space}I've already fetched the updates, would you like me to merge them?"
    echo -e "${space}To disable this feature, run me again with the 'config' command-line option"
    echo
    echo -e "${space}Press [y/Y] to merge the updates, or any other key to continue.${NC}"
    local key
    read -rsn1 key

    if [[ ${key} == y || ${key} == Y ]]; then
      git -C ${_self_git_dir} merge &>/dev/null &
      local p=$1
      loading_bar $p
      if ! wait $p &>/dev/null; then
        echo -e "${sspace}${RED}FAILED :( ${NC}You might need to investigate..."
      else
        echo -e "${sspace}${GREEN}Up to date!${NC}"
      fi
    fi

  fi
}
