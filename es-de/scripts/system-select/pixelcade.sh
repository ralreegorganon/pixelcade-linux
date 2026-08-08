#!/bin/bash
#
# ES-DE system-select event
#
# $1 = The system name (ex. mame, nes, snes)
# $2 = The full system name (ex. Nintendo Entertainment System)
# $3 = The system rom path, NOT escaped for this event
#
# Requires "Browsing custom events" in Other settings, on top of "Enable custom
# event scripts".
#

source "$(dirname "$(dirname "$(readlink -f "$0")")")/pixelcade-common.sh"

main() {
  if [ -z "$1" ]; then
    pc_call "text?t=Error%20the%20system%20name%20is%20blank"
    return 0
  fi
  pc_call "console/stream/$(map_system "$1")/?event=FEScroll"
}

main "$@" >> /dev/null 2>/dev/null &
exit 0
