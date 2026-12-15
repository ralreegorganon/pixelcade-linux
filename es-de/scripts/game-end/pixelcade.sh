#!/bin/bash
#
# ES-DE game-end event
#
# $1 = The full path of the rom file, BACKSLASH ESCAPED by ES-DE
# $2 = The game name as shown in the gamelist view
# $3 = The system name
# $4 = The full system name
#
# Right now we are just using this script for visual pinball and dmd switching.
# If visual pinball was launched earlier then pixelweb would have been stopped
# and tty control given to vpx dmd mode, so when we have exited any game we
# check whether pixelweb is running and start it again if not.
#
# Note this event also fires when ES-DE wakes up again if it was running in the
# background during the game.
#

source "$(dirname "$(dirname "$(readlink -f "$0")")")/pixelcade-common.sh"

#*************************************************
# These are parameters you can customize
STARTUP_IMAGE="system/pixelcade.png" #shown by pixelweb when it is restarted, relative to $PIXELCADE_DIR
SYSTEMD_UNIT="pixelcade.service"     #systemd user unit to prefer, blank to always launch directly
#*************************************************

# Is Pixelcade answering on its REST port
pixelcade_is_up() {
  curl -s --max-time 2 -o /dev/null "${PIXELCADEBASEURL}currentgame"
}

# Is pixelweb owned by a systemd user service on this machine
have_systemd_unit() {
  [ -n "$SYSTEMD_UNIT" ] || return 1
  command -v systemctl > /dev/null 2>&1 || return 1
  systemctl --user cat "$SYSTEMD_UNIT" > /dev/null 2>&1
}

start_pixelweb() {
  # If a systemd user unit owns pixelweb, start it through systemd. Launching it
  # by hand leaves the unit "inactive" while a stray process holds the USB device,
  # so systemd and the stray copy end up fighting over it on the next start.
  # --no-block because the unit's start check can fail a start, which systemd
  # retries itself; only a start that cannot even be queued falls through here.
  if have_systemd_unit; then
    systemctl --user start --no-block "$SYSTEMD_UNIT" && return 0
  fi

  cd "$PIXELCADE_DIR" || return 1
  if [ -x "./pixelweb" ]; then
    ./pixelweb -image "$STARTUP_IMAGE" -startup -logfile pixelweb.log & #for some reason we don't get issues when logging is on
  elif [ -f "./pixelweb.jar" ]; then
    local java="java"
    [ -x "${PIXELCADE_DIR}/jdk/bin/java" ] && java="${PIXELCADE_DIR}/jdk/bin/java"
    "$java" -jar pixelweb.jar -b -s &
  fi
}

main() {
  pgrep -x "pixelweb" > /dev/null && return 0  #already running, nothing to do
  pixelcade_is_up && return 0                  #something is already serving the API

  [ -d "$PIXELCADE_DIR" ] || return 0

  pc_call_sync "quit"  #to be on the safe side as we get into trouble if we start and it's already running
  start_pixelweb
}

main "$@" >> /dev/null 2>/dev/null &
exit 0
