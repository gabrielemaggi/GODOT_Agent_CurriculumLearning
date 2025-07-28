#!/bin/sh
echo -ne '\033c\033]0;Gym\a'
base_path="$(dirname "$(realpath "$0")")"
"$base_path/Gym_Curr_Training_tst.x86_64" "$@"
