#!/bin/bash

set -u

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

PREFIX="${HOME}/.local/share"
INSTALL="${PREFIX}/apg-git"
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
