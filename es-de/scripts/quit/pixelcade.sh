#!/bin/bash
#
# ES-DE quit event, fired on application quit.
#
# No parameters. Unlike Batocera there is no "reboot"/"shutdown" argument here,
# ES-DE fires the separate reboot and poweroff events in ADDITION to this one.
#

source "$(dirname "$(dirname "$(readlink -f "$0")")")/pixelcade-common.sh"

main() {
  pc_call_sync "attract/stop"
  pc_call "text?t=Bye"
}

main "$@" >> /dev/null 2>/dev/null &
exit 0
