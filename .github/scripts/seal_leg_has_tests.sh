#!/bin/bash
# Prints run=true when this leg must run: always without a test filter, and with
# one only when a selected test class lives in one of the leg's modules.
# $1 = the leg's Maven -pl selector (a module list, or "!a,!b" exclusions).
set -e
if [ -z "$TEST_FILTER" ]; then echo "run=true"; exit 0; fi

IFS=',' read -r -a sel <<< "$1"
dirs=()
if [[ "${sel[0]}" == '!'* ]]; then
  for d in */; do
    d="${d%/}"
    [ -f "$d/pom.xml" ] || continue
    skip=false
    for s in "${sel[@]}"; do [ "!$d" = "$s" ] && skip=true; done
    $skip || dirs+=("$d")
  done
else
  dirs=("${sel[@]}")
fi

IFS=',' read -r -a tests <<< "$TEST_FILTER"
for t in "${tests[@]}"; do
  cls="${t%%#*}"
  cls="${cls##*.}"
  if [ -n "$(find "${dirs[@]}" -path '*/src/test/*' -name "$cls.java" -print -quit 2>/dev/null)" ]; then
    echo "run=true"; exit 0
  fi
done
echo "run=false"
