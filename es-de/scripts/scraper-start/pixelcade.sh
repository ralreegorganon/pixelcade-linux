#!/bin/bash
#
# ES-DE scraper-start event, fired when the multi-scraper starts.
#
# $1 = The scraper service (ex. screenscraper, thegamesdb)
# $2 = "automatic" or "interactive"
# $3 = Number of systems
# $4 = Total number of games
#

source "$(dirname "$(dirname "$(readlink -f "$0")")")/pixelcade-common.sh"

main() {
  local message="Scraping ${4} games"
  [ -n "$1" ] && message="Scraping ${4} games from ${1}"
  pc_call "text?t=$(rawurlencode "$message")&ss=1&l=1&scroll=true"
}

main "$@" >> /dev/null 2>/dev/null &
exit 0
