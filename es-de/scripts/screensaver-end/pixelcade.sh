#!/bin/bash
#
# ES-DE screensaver-end event, this is what Batocera calls screensaver-stop
#
# $1 = "cancel", "game-jump" or "game-start"
#

source "$(dirname "$(dirname "$(readlink -f "$0")")")/pixelcade-common.sh"

main() {
  # Stop attract mode. game-start also stops attract mode itself as a fail safe.
  pc_call "attract/stop"
}

main "$@" >> /dev/null 2>/dev/null &
exit 0
