#!/bin/bash
#
# ES-DE startup event, fired once when ES-DE starts.
#
# No parameters.
#

source "$(dirname "$(dirname "$(readlink -f "$0")")")/pixelcade-common.sh"

#*************************************************
# These are parameters you can customize
STARTUP_MARQUEE="es-de" #console marquee to show on startup, ex. es-de, arcade, retropie
#*************************************************

main() {
  pc_call_sync "attract/stop"  #in case attract mode was left running by a previous session
  pc_call "console/stream/${STARTUP_MARQUEE}?event=FEScroll"
  # If you don't have artwork for the above, use scrolling text instead:
  # pc_call "text?t=ES-DE&ss=1&l=1&scroll=true"
}

main "$@" >> /dev/null 2>/dev/null &
exit 0
