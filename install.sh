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

INSTALL="${PREFIX}/apg-git"
ohai "Installing into [${INSTALL}]"

GIT_REMOTE="git@github.com:tpg-curtin/apg-git.git"

if ! which git &>/dev/null; then
  abort "OOPS! Cannot locate git. Please install it"
fi

[[ ! -d ${PREFIX} ]] && mkdir -p ${PREFIX}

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

[[ ! -d ${HOME}/bin ]] && mkdir ${HOME}/bin

ln -s ${INSTALL}/sync.sh ${HOME}/bin/apg-git

yaml="${INSTALL}/yq"

if ! which yq; then

  yd_url="https://github.com/mikefarah/yq/releases/latest/download/yq_${os}_${arch}"
  
  echo -e "Installing yq (YAML parser)"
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

  ln -s ${yaml} ${HOME}/bin/yq
fi
