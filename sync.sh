#!/bin/bash -l

#This file only checks for dependencies and then calls the main.sh script

set -u

#First check current bash version
if [[ -z ${BASH} ]]; then
  echo "OOPS! This script needs to be executed by bash"
  exit 1
fi

if [[ -z ${BASH_VERSINFO} ]]; then
  echo "OOPS! Couldn't determine bash version"
  exit 1
fi

req_major_version=4
req_minor_version=3

major_version=${BASH_VERSINFO[0]}
minor_version=${BASH_VERSINFO[1]}

declare bash_exe
declare realpath_exe

if [[ ${major_version} -gt ${req_major_version} || ${major_version} -eq ${req_major_version} && ${minor_version} -ge ${req_minor_version} ]]; then
  bash=${BASH} #Path to binary for current shell
elif which brew &>/dev/null; then
  #Homebrew exists

  BREWBASH="$(brew --prefix)/bin/bash"
  if which ${BREWBASH} &>/dev/null; then
    BREWBASH_VERSINFO=( $( $(brew --prefix)/bin/bash --norc --noprofile -c 'echo ${BASH_VERSINFO[0]} ${BASH_VERSINFO[1]}') )

    brew_major_version=${BREWBASH_VERSINFO[0]}
    brew_minor_version=${BREWBASH_VERSINFO[1]}

    if [[ ${brew_major_version} -gt ${req_major_version} || ${brew_major_version} -eq ${req_major_version} && ${brew_minor_version} -ge ${req_minor_version} ]]; then
      bash=${BREWBASH} #Path to binary for current shell
    else
      echo "OOPS! Sorry, this utility requires bash v${req_major_version}.${req_minor_version} or higher"
      echo "      Default bash: ${BASH} v${major_version}.${minor_version}"
      echo "      I also found: ${BREWBASH} v${brew_major_version}.${brew_minor_version}"
      echo "      Consider running <brew upgrade bash>"
      exit 1
    fi
  else
    #Here, we have homebrew but not brew bash
    echo "OOPS! Sorry, this utility requires bash v${req_major_version}.${req_minor_version} or higher"
    echo "      Default bash: ${BASH} v${major_version}.${minor_version}"
    echo "      I found homebrew on your system."
    echo "      Consider running <brew install bash>"
    exit 1
  fi

else
  echo "OOPS! Sorry, this utility requires bash v${req_major_version}.${req_minor_version} or higher"
  echo "      You are stuck in the past with version ${major_version}.${minor_version}"
  echo "      Please update bash and try again."
  if [[ $(uname -s) == Darwin ]]; then
    #Here, we are on Mac but homebrew is not installed
    echo 
    echo "      Consider installing Homebrew: "
    echo '        /bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)'
    echo "      and running <brew install bash>"
  fi
  exit 1
fi

if realpath --relative-to . . &>/dev/null; then
  realpath="$(which realpath)"
elif grealpath --relative-to . . &>/dev/null; then
  realpath="$(which grealpath)"
else
 
  #I previously had a feature that required this that is no longer needed.
  #If realpath --relative-to is required again in the future then set the below to "true"
  req_realpath_rel_to=false

  if [[ ${req_realpath_rel_to} == true ]]; then
    echo "OOPS! Sorry, this utility requires GNU realpath"
    if [[ $(uname -s) == Darwin ]]; then
      if which brew &>/dev/null; then
        echo "      Consider running <brew install coreutils>"
      else
        echo "      Consider installing Homebrew: "
        echo '        /bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)'
        echo "      and running <brew install coreutils>"
      fi
    fi
  fi
fi

sync_script_path=$(dirname $(readlink -f $0))

SRCDIR="${sync_script_path}/src"
MAIN="${SRCDIR}/main.sh"

if [[ ! -f ${MAIN} ]]; then
  echo "ERROR: Missing ${MAIN}."
  echo "       Try reinstalling."
  exit 1
fi

${bash} ${MAIN} ${realpath} $@
