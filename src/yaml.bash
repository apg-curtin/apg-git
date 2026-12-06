#!/bin/bash

install_yaml() {

  local _yaml=${1}

  case "$(uname -s)" in
    Linux)
      os='linux'
      ;;
    Darwin)
      os='darwin'
      ;;
    *)
      echo -e "${space}${RED}ERROR: Invalid OS ${YELLOW}$(uname -s)${NC}" >&2
      return 1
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
      return 1
      ;;
  esac
  
  yd_url="https://github.com/mikefarah/yq/releases/latest/download/yq_${os}_${arch}"
 
  echo -e "${space}Installing yq (YAML parser)"
  if which wget &>/dev/null; then
    echo -n "${space}"
    wget ${yd_url} -O ${_yaml} &>/dev/null &
    local p=$!
    loading_bar $p
  elif which curl &>/dev/null; then
    echo -n "${space}"
    curl -L ${yd_url} -o ${_yaml} &>/dev/null &
    local p=$!
    loading_bar $p
  else
    echo -e "${space}${RED}ERROR: yq installation failed${NC}" >&2
    echo -e "${sspace} Could not find either wget or curl" >&2
    return 1
  fi
  if [[ ! -f ${_yaml} ]]; then
    echo -e "${space}${RED}ERROR: yq installation failed${NC}" >&2
    echo -e "${space}${yd_url}"
    return 1
  fi
  chmod +x ${_yaml}
  echo -e "${space}${GREEN}Done!"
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

