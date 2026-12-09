#!/bin/bash

set -u
  
case "$(uname -s)" in
  Linux)
    os='linux'
    ;;
  Darwin)
    os='darwin'
    ;;
  *)
    abort "Invalid OS ${YELLOW}$(uname -s)"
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
    abort "Invalid architecture $(uname -m)"
    ;;
esac

# string formatters
if [[ -t 1 ]]
then
  tty_escape() { printf "\033[%sm" "$1"; }
else
  tty_escape() { :; }
fi
tty_mkbold() { tty_escape "1;$1"; }
tty_underline="$(tty_escape "4;39")"
tty_blue="$(tty_mkbold 34)"
tty_red="$(tty_mkbold 31)"
tty_bold="$(tty_mkbold 39)"
tty_reset="$(tty_escape 0)"

shell_join()
{
  local arg
  printf "%s" "$1"
  shift
  for arg in "$@"
  do
    printf " %s" "${arg// /\ }"
  done
}

chomp()
{
  printf "%s" "${1/"$'\n'"/}"
}

ohai()
{
  printf "${tty_blue}==>${tty_bold} %s${tty_reset}\n" "$(shell_join "$@")"
}

warn()
{
  printf "${tty_red}Warning${tty_reset}: %s\n" "$(chomp "$1")" >&2
}

abort()
{
  printf "${tty_red}ERROR${tty_reset}: %s\n" "$(chomp "$1")" >&2
  exit 1
}

DEFAULT_PREFIX="${HOME}/.local/share"
ohai "Enter install prefix, or press [enter] to use default prefix [${DEFAULT_PREFIX}]"
read PREFIX
[[ -z ${PREFIX} ]] && PREFIX=${DEFAULT_PREFIX}

DEFAULT_LINK_PREFIX="${HOME}/bin"
ohai "Enter prefix for symlink to apg-git, or press [enter] to use default prefix [${DEFAULT_LINK_PREFIX}]"
read LINK_PREFIX
[[ -z ${LINK_PREFIX} ]] && LINK_PREFIX=${DEFAULT_LINK_PREFIX}

[[ ! -d ${PREFIX} ]] && mkdir -p ${PREFIX}
[[ ! -d ${LINK_PREFIX} ]] && mkdir -p ${LINK_PREFIX}

PREFIX=$(realpath ${PREFIX})
LINK_PREFIX=$(realpath ${LINK_PREFIX})

INSTALL="${PREFIX}/apg-git"
LINK="${LINK_PREFIX}/apg-git"
LINK_TARGET="${INSTALL}/apg-git"

ohai "Installing into [${INSTALL} ]"
ohai "Linking [${LINK} -> ${LINK_TARGET}]"

GIT_REMOTE="git@github.com:tpg-curtin/apg-git.git"

if ! which git &>/dev/null; then
  abort "OOPS! Cannot locate git. Please install it"
fi


if [[ -d ${INSTALL} ]]; then
  warn "APG-GIT already installed at ${INSTALL}"

  if ! git -C ${INSTALL} status &>/dev/null; then
    abort "OOPS! [${INSTALL}] is not a git repo. Something has gone awry..."
  fi

  ohai "Updating..."
  git -C ${INSTALL} pull 
else
  git clone ${GIT_REMOTE} ${INSTALL}
fi

[[ ! -d ${LINK_PREFIX} ]] && mkdir ${LINK_PREFIX} 

make_link() {
  local _LINK=${1}
  local _LINK_TARGET=${2}
  
  if [[ -L "${_LINK}" ]]; then
    if [[ ! -e "${_LINK}" ]]; then
      #symlink exists, target is missing. Just remove the link.
      rm ${_LINK}
    elif [[ "$(readlink ${_LINK})" != "${_LINK_TARGET}" ]]; then
      abort "[${_LINK} > $(readlink ${_LINK})] already exists"
    else
      return #Link exists and doesn't need replacing
    fi
  fi
  ln -s ${_LINK_TARGET} ${_LINK}
}

make_link ${LINK} ${LINK_TARGET}


yaml="${INSTALL}/yq"

if ! which yq; then

  yd_url="https://github.com/mikefarah/yq/releases/latest/download/yq_${os}_${arch}"
  
  echo
  ohai "Installing yq (YAML parser)"
  if which wget &>/dev/null; then
    wget ${yd_url} -O ${yaml} 
  elif which curl &>/dev/null; then
    curl -L ${yd_url} -o ${yaml} 
  else
    abort "yq installation failed; could not find either wget or curl"
  fi
  if [[ ! -f ${yaml} ]]; then
    abort "yq installation failed"
  fi
  chmod +x ${yaml}
  echo 'yq' >> ${INSTALL}/.git/info/exclude

  YQ_LINK="${LINK_PREFIX}/yq"

  make_link ${YQ_LINK} ${yaml}
fi
