#!/bin/bash
#
# ES-DE game-start event
#
# $1 = The full path of the rom file, BACKSLASH ESCAPED by ES-DE
#      (ex. /home/user/ROMs/mame/Ms.\ Pac-Man.zip)
# $2 = The game name as shown in the gamelist view (ex. Ms. Pac-Man)
# $3 = The system name (ex. mame, nes, snes)
# $4 = The full system name (ex. Multiple Arcade Machine Emulator)
#
# NOTE ES-DE blocks its UI until this script exits, so everything happens in
# main() which is backgrounded at the bottom of the file.
#

source "$(dirname "$(dirname "$(readlink -f "$0")")")/pixelcade-common.sh"

#*************************************************
# These are parameters you can customize
DISPLAYHIGHSCORES=yes
DISPLAYSCROLLINGTEXT=yes
DISPLAYANIMATIONS=no # if the game has both a PNG and a GIF, it will only play the PNG if this is set to no
NUMBERHIGHSCORES=3  #number of high scores to scroll, choose 1 for example to only show the top score
CYCLEMODE=no #cycle mode means we continually cycle between the game marquee and scrolling high scores. If set to no, then high scores will scroll only once on game launch and then display the game marquee
NUMBER_MARQUEE_LOOPS=10 #for cycle mode, the number of seconds a PNG will stay before going back to text, a GIF will always loop once independent of this param

# openhi2txt, https://github.com/... - leave OPENHI2TXT_BIN blank to autodetect
OPENHI2TXT_BIN=""
HI2TXT_DEFS="${HOME}/pixelcade/hi2txt/hi2txt.zip" #the hi2txt XML definitions zip, ships in this repo under hi2txt/

# Where to look for <romname>.hi files. The system specific directory is tried
# first (see hi_dir_for_system below), then this list in order, first hit wins.
HI_SEARCH_DIRS=(
  "${HOME}/.config/retroarch/saves/FinalBurn Neo/fbneo"
  "${HOME}/.config/retroarch/saves/MAME/mame/hi"
  "${HOME}/.config/retroarch/saves/mame2003-plus/hi"
  "${HOME}/.mame/hi"
)

VPINBALL_SYSTEM="vpinball" #this system takes over the display itself, see below
VPINBALL_USB_SETTLE=5      #seconds to let the USB device re-enumerate after pixelweb quits
#*************************************************

# Preferred .hi directory for a given raw ES-DE system name.
hi_dir_for_system() {
  case "$1" in
    fbneo|neogeo)  echo "${HOME}/.config/retroarch/saves/FinalBurn Neo/fbneo" ;;
    mame|arcade)   echo "${HOME}/.config/retroarch/saves/MAME/mame/hi" ;;
    *)             echo "" ;;
  esac
}

find_openhi2txt() {
  if [ -n "$OPENHI2TXT_BIN" ] && [ -x "$OPENHI2TXT_BIN" ]; then
    echo "$OPENHI2TXT_BIN"
    return
  fi
  local candidate
  candidate=$(command -v openhi2txt 2>/dev/null)
  if [ -n "$candidate" ]; then
    echo "$candidate"
    return
  fi
  for candidate in "${HOME}/pixelcade/bin/openhi2txt" /usr/local/bin/openhi2txt "${HOME}/code/openhi2txt/build/linux-ninja/openhi2txt"; do
    if [ -x "$candidate" ]; then
      echo "$candidate"
      return
    fi
  done
  echo ""
}

find_hifile() {
  local game="$1" rawsystem="$2" dir
  dir=$(hi_dir_for_system "$rawsystem")
  if [ -n "$dir" ] && [ -f "${dir}/${game}.hi" ]; then
    echo "${dir}/${game}.hi"
    return
  fi
  for dir in "${HI_SEARCH_DIRS[@]}"; do
    if [ -f "${dir}/${game}.hi" ]; then
      echo "${dir}/${game}.hi"
      return
    fi
  done
  echo ""
}

# Turn openhi2txt's pipe delimited table into "#1 40,000 CAPCOM #2 35,000 ALL"
#
# openhi2txt output looks like this, with the first line being the header:
#   RANK|SCORE|NAME
#   1|40,000|© CAPCOM
#   2|35,000|ALL
#
# Names are fixed width in the source data and are not trimmed by the renderer,
# and they can contain spaces, so this parses line by line rather than word
# splitting the whole blob the way the Batocera/RetroPie scripts do.
format_highscores() {
  local rank score name rest combined=""
  while IFS='|' read -r rank score name rest; do
    [[ "$rank" =~ ^[0-9]+$ ]] || continue  #skips the header row and any blank lines
    name="${name%"${name##*[![:space:]]}"}"  #right trim the fixed width padding
    [ -n "$combined" ] && combined="${combined} "
    combined="${combined}#${rank} ${score} ${name}"
  done <<< "$1"
  echo "$combined"
}

# NOTE the scrolling text has to reach pixelweb BEFORE the marquee call, so it
# goes out synchronously. main() is already backgrounded so this costs ES-DE
# nothing, and it is deterministic where two backgrounded curls would race.
nohighscore() {
  if [[ $DISPLAYSCROLLINGTEXT == "yes" ]]; then
    pc_call_sync "text?t=Now%20Playing%20${URLENCODED_TITLE}&ss=1&l=1&scroll=true&game=${URLENCODED_GAMENAME}&system=${SYSTEM}&event=GameStart"
  fi
  #now let's display the game marquee
  if [[ $DISPLAYANIMATIONS == "yes" ]]; then
    pc_call "arcade/stream/${SYSTEM}/${URLENCODED_GAMENAME}?l=99999&event=GameStart"
  else
    pc_call "arcade/stream/${SYSTEM}/${URLENCODED_GAMENAME}?l=99999&nogif&event=GameStart" # adding the nogif param
  fi
}

havehighscore() {
  local scoretext
  scoretext=$(format_highscores "$HIGHSCORE")
  URLENCODED_TITLE=$(rawurlencode "$scoretext")
  if [[ $CYCLEMODE == "yes" ]]; then
    pc_call "arcade/stream/${SYSTEM}/${URLENCODED_GAMENAME}?t=${URLENCODED_TITLE}&l=${NUMBER_MARQUEE_LOOPS}&event=GameStart&cycle"
  else
    pc_call_sync "text?t=${URLENCODED_TITLE}&ss=1&l=1&scroll=true&game=${URLENCODED_GAMENAME}&system=${SYSTEM}&event=GameStart"
    if [[ $DISPLAYANIMATIONS == "yes" ]]; then
      pc_call "arcade/stream/${SYSTEM}/${URLENCODED_GAMENAME}?l=99999&event=GameStart"
    else
      pc_call "arcade/stream/${SYSTEM}/${URLENCODED_GAMENAME}?l=99999&nogif&event=GameStart"
    fi
  fi
}

main() {
  # Stop attract mode on every game launch, regardless of emulator or whether args are present
  pc_call_sync "attract/stop"

  local rompath rawsystem launcher
  rompath=$(pc_unescape "$1")
  rawsystem="$3"

  SYSTEM=$(map_system "$rawsystem")
  GAMENAME=$(basename "$rompath")   #get rid of the path, just want the game name only
  GAMENAME="${GAMENAME%.*}"         #remove the extension, this is the marquee lookup key ex. digdug

  # For steam this event gets the resolved URI, so GAMENAME is the appid
  if [[ "$rompath" == *"steam://"* ]]; then
    launcher=$(pc_launcher_for_appid "$GAMENAME" "$rawsystem") && GAMENAME="$launcher"
  fi

  if [ -n "$2" ]; then
    GAMETITLE=$(pc_clean_title "$2")  #then the display name is populated
  else
    GAMETITLE="$GAMENAME"             #then it is not there so we'll use the rom name
  fi

  if [ -z "$SYSTEM" ] || [ -z "$GAMENAME" ]; then
    pc_call "text?t=Error%20the%20system%20name%20or%20the%20game%20name%20is%20blank"
    return 0
  fi

  #clear the Pixelcade Queue, see http://pixelcade.org/api for info on the Queue feature
  pc_call_sync "console/stream/black"
  sleep 1 #TO DO for some reason, doesn't always work without this, in theory it should not be needed

  URLENCODED_GAMENAME=$(rawurlencode "$GAMENAME")
  URLENCODED_TITLE=$(rawurlencode "$GAMETITLE")

  if [[ $DISPLAYHIGHSCORES != "yes" ]]; then
    nohighscore
    return 0
  fi

  local bin hifile
  bin=$(find_openhi2txt)
  hifile=$(find_hifile "$GAMENAME" "$rawsystem")
  if [ -z "$bin" ] || [ ! -f "$HI2TXT_DEFS" ] || [ -z "$hifile" ]; then
    #openhi2txt is not installed, the definitions zip is missing, or this game has no .hi file
    nohighscore
    return 0
  fi

  # The openhi2txt CLI always exits 0, even on failure, so success is "stdout is
  # not empty" and the exit status is deliberately ignored here.
  HIGHSCORE=$("$bin" -d "$HI2TXT_DEFS" \
    -max-lines "$NUMBERHIGHSCORES" -max-columns 3 \
    -keep-field RANK -keep-field SCORE -keep-field NAME \
    -score-grouping yes -score-grouping-separator , \
    "$hifile" 2>/dev/null)

  if [ -z "$HIGHSCORE" ]; then
    #this game does not have high scores or the definitions could not decode it
    nohighscore
  else
    havehighscore
  fi
}

# Visual Pinball drives the DMD itself, so hand the USB device over to it.
# ES-DE gives us the system name directly so there is no need to grep the path.
#
# This runs BEFORE main is backgrounded, and synchronously, because ES-DE waits
# on this script and then launches the emulator immediately. Handled inside the
# backgrounded main() instead, the quit and the settle would still be in flight
# when VPinball starts, and pixelweb would still hold the tty.
if [ "$3" = "$VPINBALL_SYSTEM" ]; then
  pc_call_sync "attract/stop"
  pc_call_sync "quit"
  sleep "$VPINBALL_USB_SETTLE"  # Allow PixelWeb to fully release USB and device to re-enumerate before VPinball connects
  exit 0
fi

main "$@" >> /dev/null 2>/dev/null &
exit 0
