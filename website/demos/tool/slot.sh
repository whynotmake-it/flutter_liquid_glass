#!/bin/bash
# slot.sh <pool> <n> <command...>
#
# Runs the command when one of the pool's n slots is free, and gives the slot
# back when it ends. Those who wait are served in the order they came, the
# short jobs, run with GLASS_DOCS_SHORT=1, first. The command finds the slot's
# number in GLASS_DOCS_SLOT and in place of {slot} in its words. With
# GLASS_DOCS_WITH_PARENT=1 it stops waiting when who asked is gone.
#
# A slot is a folder under GLASS_DOCS_SLOTS (/tmp/glass-docs-slots) that holds
# the pid of its owner; one whose owner is dead is taken over.
set -u
pool=$1
count=$2
shift 2
root=${GLASS_DOCS_SLOTS:-/tmp/glass-docs-slots}
line=$root/$pool.line
mkdir -p "$line"

held=
child=
ticket=$line/$([ -n "${GLASS_DOCS_SHORT:-}" ] && echo 0)$(date +%s).$$
: >"$ticket"

give_back() {
  unlink "$1/pid" 2>/dev/null
  rmdir "$1" 2>/dev/null
}

release() {
  unlink "$ticket" 2>/dev/null
  if [ -n "$child" ]; then kill -TERM "$child" 2>/dev/null; fi
  if [ -n "$held" ]; then give_back "$held"; fi
}
trap release EXIT
trap 'exit 143' TERM
trap 'exit 130' INT

take() {
  local lock=$1 owner
  if mkdir "$lock" 2>/dev/null; then
    echo $$ >"$lock/pid"
    return 0
  fi
  owner=$(cat "$lock/pid" 2>/dev/null)
  if [ -n "$owner" ]; then
    kill -0 "$owner" 2>/dev/null && return 1
  elif [ -z "$(find "$lock" -maxdepth 0 -mmin +1 2>/dev/null)" ]; then
    return 1
  fi
  mv "$lock" "$lock.stale.$$" 2>/dev/null && give_back "$lock.stale.$$"
  return 1
}

is_near_the_front() {
  local other ahead=0
  for other in "$line"/*; do
    [ "$other" = "$ticket" ] && return 0
    if kill -0 "${other##*.}" 2>/dev/null; then
      ahead=$((ahead + 1))
      [ "$ahead" -lt "$count" ] || return 1
    else
      unlink "$other" 2>/dev/null
    fi
  done
  return 0
}

while [ -z "$held" ]; do
  if [ -n "${GLASS_DOCS_WITH_PARENT:-}" ] && ! kill -0 "$PPID" 2>/dev/null; then
    exit 1
  fi
  if is_near_the_front; then
    for ((slot = 1; slot <= count; slot++)); do
      if take "$root/$pool.$slot"; then
        held=$root/$pool.$slot
        break
      fi
    done
  fi
  [ -n "$held" ] || sleep "0.$((RANDOM % 6 + 3))"
done
unlink "$ticket" 2>/dev/null

export GLASS_DOCS_SLOT=$slot
command=()
for word in "$@"; do command+=("${word//\{slot\}/$slot}"); done
"${command[@]}" <&0 &
child=$!
wait "$child"
status=$?
child=
exit $status
