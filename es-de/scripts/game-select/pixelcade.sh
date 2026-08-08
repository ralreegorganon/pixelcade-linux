#!/bin/bash
#
# ES-DE game-select event
#
# $1 = The full path of the rom file, NOT escaped for this event
#      (ex. /home/user/ROMs/snes/ACME Animation Factory (USA).zip)
# $2 = The game name as shown in the gamelist view
# $3 = The system name (ex. mame, nes, snes)
# $4 = The full system name
#
# Requires "Browsing custom events" in Other settings, on top of "Enable custom
# event scripts". ES-DE fires this event with all four parameters BLANK when
# fast scrolling starts, which we treat as "nothing to show" and ignore.
#

source "$(dirname "$(dirname "$(readlink -f "$0")")")/pixelcade-common.sh"

main() {
  [ -n "$1" ] || return 0  #fast scroll started, no game to display
  [ -n "$3" ] || return 0

  local system gamename previous
  system=$(map_system "$3")
  gamename=$(basename "$1")   #get rid of the path, just want the game name only
  gamename="${gamename%.*}"   #remove the extension

  [ -n "$gamename" ] || return 0

  previous=$(pc_currentgame)            #api call that gets the last game that was selected, returns mame,digdug
  previous=$(echo "$previous" | cut -d "," -f 2)  # we just want digdug

  if [ -d "$PIXELCADE_DIR" ]; then
    echo "$previous" > "${PIXELCADE_DIR}/lastgame.txt"  #for debugging, we're not actually using this file
  fi

  #let's skip the call if the current game is the same as the last game selected to avoid a marquee flicker
  [ "$gamename" = "$previous" ] && return 0

  #fyi, if we don't urlencode, games with spaces won't work
  pc_call "arcade/stream/${system}/$(rawurlencode "$gamename")?event=FEScroll"
}

main "$@" >> /dev/null 2>/dev/null &
exit 0
