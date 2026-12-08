#!/bin/bash

workspace=$1
repo=$2
shift 2
open_repo=("$@" open --dir "$workspace" -- "$repo")

status=0
if "${open_repo[@]}"; then
  printf '\nApp name (Enter to cancel): '
  IFS= read -r app && [[ -n $app ]] || exit 0
  "${open_repo[@]}" "$app" || status=$?
else
  status=$?
fi

if (( status != 0 )); then
  printf '\nPress Enter to close: '
  IFS= read -r _
fi
exit "$status"
