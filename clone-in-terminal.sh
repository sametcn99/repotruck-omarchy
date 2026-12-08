#!/bin/bash

"$@" && exit 0
status=$?
printf '\nPress Enter to close: '
IFS= read -r _
exit "$status"
