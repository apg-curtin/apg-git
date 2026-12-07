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
  echo -e "${space}${GREEN}Done!${NC}"
  echo

  return 0

}
 


