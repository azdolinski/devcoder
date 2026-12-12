#!/usr/bin/env bash

# Reusable logging module with module name prefix
# Usage:
#   source /path/to/echo_module.sh
#   set_module_name "my-module"
#   say "message"  # outputs: [my-module] message
#   echo "text" > file  # normal echo for file output

MODULE_ECHO_NAME=""
DEBUG_DEVCODER="${DEBUG_DEVCODER:-false}"
if [ -n "${DEVCODER_LOG_DIR:-}" ]; then
    LOG_DIR="${DEVCODER_LOG_DIR}"
else
    LOG_DIR="/var/log"
fi

if [ "${DEBUG_DEVCODER,,}" = "true" ]; then
    mkdir -p "$LOG_DIR"
fi

set_module_name() {
    MODULE_ECHO_NAME="$1"
}

say() {
    if [ -n "$MODULE_ECHO_NAME" ]; then
        MESSAGE="[$MODULE_ECHO_NAME] $*"
    else
        MESSAGE="$*"
    fi

    command echo "$MESSAGE"

    if [ "${DEBUG_DEVCODER,,}" = "true" ]; then
        mkdir -p "$LOG_DIR"
        local log_name="${MODULE_ECHO_NAME:-devcoder}.log"
        command echo "$MESSAGE" >> "$LOG_DIR/$log_name"
    fi
}

echo_legacy() {
    command echo "$*"
}

# parse_config_file: read a config file, skip blank lines and '#'-comments,
# join the remaining non-empty lines with single spaces.
#
# This is a local implementation. There is NO linuxserver upstream original of
# this function (verified by cloning linuxserver/docker-baseimage-selkies,
# docker-baseimage-debian, docker-baseimage-rdesktop, docker-vscodium and by
# web search — zero hits).
#
# Contract: parse_config_file "<file>"  =>  "<line1> <line2> ..."
parse_config_file() {
    local file="$1"
    if [ ! -f "$file" ]; then
        echo_legacy ""
        return
    fi
    # Read non-empty lines that do NOT start with '#', collapse each to a single
    # token, and print them on one space-separated line.
    grep -v '^\s*#' "$file" 2>/dev/null | grep -v '^\s*$' | tr -s ' \t\n\r' ' ' | sed 's/^ //;s/ $//'
}
