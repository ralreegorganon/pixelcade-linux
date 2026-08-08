#!/bin/bash
#
# ES-DE suspend event, fired on system suspend (on platforms that support it).
#
# No parameters.
#

source "$(dirname "$(dirname "$(readlink -f "$0")")")/pixelcade-common.sh"

main() {
  pc_call_sync "attract/stop"
  pc_call "console/stream/black"  #blank the marquee while the machine is asleep
}

main "$@" >> /dev/null 2>/dev/null &
exit 0
