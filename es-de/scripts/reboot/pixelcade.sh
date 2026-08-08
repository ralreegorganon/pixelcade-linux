#!/bin/bash
#
# ES-DE reboot event, fired on system reboot.
#
# No parameters. Note the quit event is fired as well, so keep this short or
# you will see two messages go by.
#

source "$(dirname "$(dirname "$(readlink -f "$0")")")/pixelcade-common.sh"

main() {
  pc_call_sync "attract/stop"
  pc_call "text?t=Rebooting"
}

main "$@" >> /dev/null 2>/dev/null &
exit 0
