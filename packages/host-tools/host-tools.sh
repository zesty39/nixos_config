#!/usr/bin/env bash
# --- HELP BEGIN ---
# Usage:
#   nix run .#check-hosts
#   nix run .#switch-current [-- --build-only]
#
# Run from the flakes repository root. check-hosts builds both systems.
# switch-current builds the local system and requests desktop authentication
# through Niri unless --build-only is given. It never retries authentication.
# Pass --help after -- to display this message.
# --- HELP END ---
set -euo pipefail

# Variables
SCRIPT_DIR=$(dirname -- "${BASH_SOURCE[0]}")
SCRIPT_NAME=$(basename -- "${BASH_SOURCE[0]}")
ROOT=$(pwd -P)
REBUILD=/run/current-system/sw/bin/nixos-rebuild
HOSTS=(gti13-ultra xps13)
EXPECTED=

readonly SCRIPT_DIR
readonly SCRIPT_NAME
readonly ROOT
readonly REBUILD
readonly HOSTS

# Functions
print_usage() {
  sed -n '/^# --- HELP BEGIN ---$/,/^# --- HELP END ---$/{
    /^# --- HELP /d
    s/^# \{0,1\}//p
  }' "$SCRIPT_DIR/$SCRIPT_NAME"
}

info() {
  printf '[INFO]: %s\n' "$*"
}

error() {
  printf '[ERROR]: %s\n' "$*" >&2
  exit 2
}

build_host() {
  local host=$1
  info "Building $host"
  "$REBUILD" build --flake "$ROOT#$host"
  EXPECTED=$(readlink -e -- "$ROOT/result") || error "Missing build result for $host"
  [[ -x "$EXPECTED/bin/switch-to-configuration" ]] || error "Missing activation program for $host"
  info "$host: $EXPECTED"
}

switch_host() {
  local host=$1 state pid status link actual
  [[ -n ${NIRI_SOCKET:-} && -n ${XDG_RUNTIME_DIR:-} ]] || error "A Niri desktop session is required"
  state=$(mktemp -d "$XDG_RUNTIME_DIR/flakes-switch.XXXXXXXX")
  info "Switching $host. Log: $state/log"

  # Keep a non-root parent alive until Polkit and the rebuild have finished.
  # shellcheck disable=SC2016 # Expand variables in the spawned shell.
  /run/current-system/sw/bin/niri msg action spawn -- "$BASH" -c '
    state=$1
    printf "%s\n" "$BASHPID" > "$state/pid"
    cd -- "$2" && /run/wrappers/bin/pkexec --disable-internal-agent \
      /run/current-system/sw/bin/nixos-rebuild switch --flake "$2#$3" > "$state/log" 2>&1
    status=$?
    printf "%s\n" "$status" > "$state/status"
    exit "$status"
  ' flakes-switch "$state" "$ROOT" "$host"

  local deadline=$((SECONDS + 15))
  until [[ -s "$state/pid" ]]; do
    (( SECONDS < deadline )) || error "Niri did not start the switch helper"
    sleep 0.2
  done
  read -r pid < "$state/pid"
  while [[ ! -s "$state/status" ]] && kill -0 "$pid" 2>/dev/null; do
    sleep 0.5
  done
  [[ -s "$state/status" ]] || error "Switch helper exited without a status"
  read -r status < "$state/status"
  if (( status != 0 )); then
    tail -n 20 "$state/log" >&2
    if (( status == 126 )); then
      printf '[ERROR]: Desktop authentication cancelled.\n' >&2
    else
      printf '[ERROR]: Switch failed (exit %s).\n' "$status" >&2
    fi
    exit "$status"
  fi

  for link in /run/current-system /nix/var/nix/profiles/system; do
    actual=$(readlink -e -- "$link") || error "Cannot resolve $link"
    [[ $actual == "$EXPECTED" ]] || error "$link points to $actual, expected $EXPECTED"
  done
  info "Active and default systems verified: $EXPECTED"
}

# Main
if [[ $# == 1 && ( $1 == -h || $1 == --help ) ]]; then
  print_usage
  exit 0
fi
case "$SCRIPT_NAME" in
  check-hosts)
    (( $# == 0 )) || error "Unexpected argument. Use --help."
    ;;
  switch-current)
    [[ $# == 0 || ( $# == 1 && $1 == --build-only ) ]] || error "Unexpected argument. Use --help."
    ;;
  *) error "Unknown command: $SCRIPT_NAME" ;;
esac
[[ -f "$ROOT/flake.nix" && -d "$ROOT/hosts" ]] || error "Run from the flakes repository root"
if [[ $SCRIPT_NAME == check-hosts ]]; then
  for HOST in "${HOSTS[@]}"; do
    build_host "$HOST"
  done
else
  HOST=$(uname -n)
  HOST=${HOST,,}
  [[ " ${HOSTS[*]} " == *" $HOST "* ]] || error "Unsupported host: $HOST"
  build_host "$HOST"
  if [[ $# == 0 ]]; then
    switch_host "$HOST"
  fi
fi
