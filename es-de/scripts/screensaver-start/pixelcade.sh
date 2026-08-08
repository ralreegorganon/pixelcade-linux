#!/bin/bash
#
# ES-DE screensaver-start event
#
# $1 = "timer" or "manual"
#

source "$(dirname "$(dirname "$(readlink -f "$0")")")/pixelcade-common.sh"

main() {
  # Start attract mode with no interrupt (won't stop on button press)
  pc_call "attract?nointerrupt"
}

main "$@" >> /dev/null 2>/dev/null &
exit 0
