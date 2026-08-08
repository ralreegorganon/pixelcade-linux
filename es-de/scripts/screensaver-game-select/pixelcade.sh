#!/bin/bash
#
# ES-DE screensaver-game-select event, fired when the screensaver picks a new
# random game, so the marquee can follow along with what is on screen.
#
# $1 = The full path of the rom file, NOT escaped for this event
# $2 = The game name as shown in the gamelist view
# $3 = The system name
# $4 = The full system name
#

source "$(dirname "$(dirname "$(readlink -f "$0")")")/pixelcade-common.sh"

main() {
  [ -n "$1" ] || return 0
  [ -n "$3" ] || return 0

  local system gamename
  system=$(map_system "$3")
  gamename=$(basename "$1")
  gamename="${gamename%.*}"

  [ -n "$gamename" ] || return 0

  pc_call "arcade/stream/${system}/$(rawurlencode "$gamename")?event=FEScroll"
}

main "$@" >> /dev/null 2>/dev/null &
exit 0
