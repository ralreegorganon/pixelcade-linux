#!/bin/bash
#
# Pixelcade shared helpers for ES-DE custom event scripts
#
# This file lives in <appdata>/scripts/ and NOT in <appdata>/scripts/<event>/
# ES-DE only scans scripts/<eventName>/ for files to execute, so nothing here
# is ever run directly as an event script.
#
# Event scripts pull it in with:
#   source "$(dirname "$(dirname "$(readlink -f "$0")")")/pixelcade-common.sh"
#

#*************************************************
# These are parameters you can customize
PIXELCADEBASEURL="http://127.0.0.1:8080/"  # note localhost won't work if the user is not ethernet or wifi connected
PIXELCADE_DIR="${HOME}/pixelcade"          # only used for optional debug output, may not exist
PIXELCADE_TIMEOUT=3                        # seconds, so a hung Pixelcade can never stall ES-DE
#*************************************************

# Fire a Pixelcade REST call in the background and return immediately.
# ES-DE blocks on the script for every event except the browsing ones, so
# nothing in here may ever wait on the network.
pc_call() {
  curl -s --max-time "$PIXELCADE_TIMEOUT" "${PIXELCADEBASEURL}${1}" >> /dev/null 2>/dev/null &
}

# Same call but synchronous, for the few places where ordering matters
# (ex. quitting pixelweb before an emulator grabs the USB device).
pc_call_sync() {
  curl -s --max-time "$PIXELCADE_TIMEOUT" "${PIXELCADEBASEURL}${1}" >> /dev/null 2>/dev/null
}

# Ask Pixelcade what it is currently showing, returns "<system>%<rom>"
# ex. mame%digdug, or steam%Deep Rock Galactic: Survivor
pc_currentgame() {
  curl -s --max-time "$PIXELCADE_TIMEOUT" "${PIXELCADEBASEURL}currentgame" 2>/dev/null
}

# Just the rom part of pc_currentgame, ex. digdug. Strips to the first
# separator rather than splitting, since rom names contain commas themselves
# ex. "Pop Town (Europe) (En,Fr,It)". Comma is accepted for older builds.
pc_currentgame_rom() {
  local current
  current=$(pc_currentgame)
  printf '%s' "${current#*[%,]}"
}

rawurlencode() {  #this is needed for rom names with spaces
  local LC_ALL=C  #operate on bytes so non-ASCII (ex. the © in "© CAPCOM") percent encodes as valid UTF-8
  local string="${1}"
  local strlen=${#string}
  local encoded=""
  local pos c o

  for (( pos=0 ; pos<strlen ; pos++ )); do
     c=${string:$pos:1}
     case "$c" in
        [-_.~a-zA-Z0-9] ) o="${c}" ;;
        * )               printf -v o '%%%02x' "'$c"
     esac
     encoded+="${o}"
  done
  echo "${encoded}"    # You can either set a return variable (FASTER)
  REPLY="${encoded}"   #+or echo the result (EASIER)... or both... :p
}

# ES-DE passes the rom path through Utils::FileSystem::getEscapedPath() for the
# game-start and game-end events only, which inserts a backslash before spaces
# and before \ ' " ! $ ^ & * ( ) { } [ ] ? ; < >
# So "Ms. Pac-Man.zip" arrives as "Ms.\ Pac-Man.zip" and has to be un-escaped
# before we take the basename or url encode it.
# Do NOT use this on game-select / system-select / screensaver-game-select,
# those events pass the path unescaped.
pc_unescape() {
  printf '%s' "${1//\\/}"
}

# Where ES-DE keeps its roms. Empty or missing means ES-DE's own default.
pc_rom_dir() {
  local settings="${HOME}/ES-DE/settings/es_settings.xml" dir=""
  if [ -f "$settings" ]; then
    dir=$(sed -n 's/.*<string name="ROMDirectory" value="\([^"]*\)".*/\1/p' "$settings" | head -1)
  fi
  [ -n "$dir" ] || dir="${HOME}/ROMs"
  # shellcheck disable=SC2088  # patterns match a literal tilde, not an expansion
  case "$dir" in
    "~")   dir="$HOME" ;;
    "~/"*) dir="${HOME}/${dir#\~/}" ;;
  esac
  printf '%s' "$dir"
}

# Map a steam appid back to its launcher filename, ex. 2321470 ->
# "Deep Rock Galactic: Survivor". Needed because ES-DE resolves
# %ENABLESHORTCUTS% systems before game-start, so that event gets
# steam://rungameid/2321470 where game-select got the .desktop path.
# Returns non-zero with no output if unmatched, so callers keep their name.
pc_launcher_for_appid() {
  local appid="$1" system="$2" romdir f name
  case "$appid" in
    ""|*[!0-9]*) return 1 ;;
  esac
  [ -n "$system" ] || return 1

  romdir=$(pc_rom_dir)
  for f in "${romdir}/${system}"/*.desktop "${romdir}/${system}"/*.sh; do
    [ -f "$f" ] || continue
    if grep -qE "steam://(rungameid|run)/${appid}([^0-9]|\$)" "$f" 2>/dev/null; then
      name=$(basename "$f")
      printf '%s' "${name%.*}"
      return 0
    fi
  done
  return 1
}

# Map an ES-DE system name onto the name Pixelcade uses for its artwork.
# Pixelcade's own console.csv handles most of the translation server side, so
# this is only for the cases where ES-DE disagrees outright. Add your own here.
map_system() {
  case "$1" in
    arcade|fbneo|neogeo) echo "mame" ;;
    *)                   echo "$1" ;;
  esac
}

# Strip the "(USA)" / "[!]" style suffixes off a display name before scrolling it
pc_clean_title() {
  local title="$1"
  title=$(echo "$title" | cut -d "(" -f 1)
  title=$(echo "$title" | cut -d "[" -f 1)
  echo "$title"
}
