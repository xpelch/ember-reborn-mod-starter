#!/bin/sh
# Git Bash loses the quotes of a .cmd file whose folder has a space in its name.
unset PSModulePath
exec powershell -NoProfile -ExecutionPolicy Bypass -File "$(cygpath -w "$(dirname "$0")")\\scripts\\mod.ps1" "$@"
