#!/bin/bash
#
# ES-DE scraper-end event, fired when the multi-scraper finishes or is stopped.
#
# $1 = Number of scraped games
# $2 = Number of skipped games
# $3 = "finished" or "stopped"
#

source "$(dirname "$(dirname "$(readlink -f "$0")")")/pixelcade-common.sh"

main() {
  pc_call "text?t=$(rawurlencode "Scraping ${3:-done} - ${1:-0} scraped ${2:-0} skipped")&ss=1&l=1&scroll=true"
}

main "$@" >> /dev/null 2>/dev/null &
exit 0
