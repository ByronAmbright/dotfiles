#!/bin/bash
########################################################################################################################
# Misc Functions                                                                                                       #
########################################################################################################################


function get_random_logo_for_fastfetch() {
  local dir="$HOME/.config/fastfetch/ascii" files
  files=("$dir"/*.txt)
  # Slice syntax is 0-based in both bash and zsh (plain zsh array indexes start at 1).
  echo "${files[@]:$((RANDOM % ${#files[@]})):1}"
}


decode () {
  echo "$1" | base64 -d ; echo
}

decodeJWT () {
  echo "$1" | jq -R 'split(".") | .[1] | @base64d | fromjson'
}

##########################################################################################
# Docker                                                                                 #
##########################################################################################

function migrate_tar_to_docker_volume() {
  for file in *.tar; do
    echo $file
    y=${file%.tar}
    echo $y
    docker-volume-snapshot restore $file $y
  done
}

# Returns success when running inside a Docker or Kubernetes container.
# Uses return (not exit) because this is sourced into the interactive shell.
function isInContainer() {
  [[ -r /proc/1/cgroup ]] && grep -qE 'docker|kubepods' /proc/1/cgroup
}

##########################################################################################
# Git Related Functions                                                                 #
##########################################################################################

function remove_indention_on_empty_lines_on_git_changes() {
  # Get the list of files with changes
  files=$(git diff --name-only)

  # Loop through each file
  while read -r file; do
    # Use sed to remove indentation on empty lines
    sed -i 's/^[[:space:]]*$//' "$file"
  done <<< "$files"
}
