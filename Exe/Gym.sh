#!/bin/sh
echo -ne '\033c\033]0;Gym\a'
base_path="$(dirname "$(realpath "$0")")"
"$base_path/Gym.x86_64" "$@"
