# Pixelcade for ES-DE

Custom event scripts that drive a Pixelcade LED marquee from
[ES-DE](https://es-de.org/) (EmulationStation Desktop Edition).

ES-DE shares its ancestry with the EmulationStation used by Batocera and
RetroPie, so these are close cousins of `batocera/scripts` and
`retropie/scripts`, but the event names, the argument order and the blocking
behaviour all differ. See [Differences from Batocera](#differences-from-batocera).

## Install

Copy the `scripts` folder into the ES-DE application data directory and make
everything executable:

```bash
cp -r es-de/scripts ~/ES-DE/
find ~/ES-DE/scripts -type f -name '*.sh' -exec chmod +x {} \;
```

The application data directory is `~/ES-DE` on Linux, unless you have set
`ESDE_APPDATA_DIR`, in which case use that instead.

## Enable the events in ES-DE

Custom event scripts are **off by default**. In ES-DE:

- **Main menu → Other settings → Enable custom event scripts** — required, nothing
  runs without it.
- **Main menu → Other settings → Browsing custom events** — additionally required
  for the `game-select` and `system-select` events, i.e. for the marquee to
  follow you as you browse. ES-DE warns that this fires very frequently; these
  scripts return immediately and do their work in the background, so that is
  handled.

Both correspond to `CustomEventScripts` and `CustomEventScriptsBrowsing` in
`~/ES-DE/settings/es_settings.xml`.

## What each script does

| Event | Behaviour |
| --- | --- |
| `startup` | Stops attract mode, shows the ES-DE console marquee |
| `game-select` | Shows the game marquee as you browse the gamelist |
| `system-select` | Shows the console marquee as you browse systems |
| `game-start` | Stops attract mode, scrolls the title or high scores, then shows the game marquee |
| `game-end` | Restarts pixelweb if a game (Visual Pinball) took over the display |
| `screensaver-start` | Starts attract mode with `nointerrupt` |
| `screensaver-end` | Stops attract mode |
| `screensaver-game-select` | Marquee follows the screensaver's random game |
| `quit` | Scrolls "Bye" |
| `reboot` / `poweroff` / `suspend` | Short message, blanks the marquee on suspend |
| `scraper-start` / `scraper-end` | Scrolls scrape progress and a summary |

Tunables live at the top of each script under a
`# These are parameters you can customize` banner, plus the shared settings in
`scripts/pixelcade-common.sh`.

`scripts/pixelcade-common.sh` deliberately sits one level *above* the event
directories. ES-DE only scans `scripts/<eventName>/` and executes every file it
finds there, so a shared helper must not live inside one.

## High scores

`game-start` scrolls MAME/FBNeo high scores using
[openhi2txt](https://github.com/inigomonyota/openhi2txt), a C++ reimplementation
of hi2txt. Set `DISPLAYHIGHSCORES=no` in
`scripts/game-start/pixelcade.sh` to turn it off.

It needs two things, and silently falls back to just showing the marquee if
either is missing:

1. **The binary.** `OPENHI2TXT_BIN` at the top of the script, or leave it blank
   to autodetect in this order: `$PATH`, `~/pixelcade/bin/openhi2txt` (where the
   installer puts it), `/usr/local/bin/openhi2txt`,
   `~/code/openhi2txt/build/linux-ninja/openhi2txt`.
2. **The XML definitions zip.** `HI2TXT_DEFS`, default
   `~/pixelcade/hi2txt/hi2txt.zip`. This repo ships a copy at `hi2txt/hi2txt.zip`.

`.hi` files are looked up as `<dir>/<romname>.hi`, trying the directory mapped
from the ES-DE system name first and then walking `HI_SEARCH_DIRS` in order.
The defaults cover RetroArch's FBNeo and MAME cores and standalone MAME; edit
the array to add your own.

Two openhi2txt behaviours the script relies on, both worth knowing if you change
this code:

- **The CLI exits 0 even on failure.** Success is "stdout is not empty", never
  the exit status.
- **Name fields are fixed width and are not trimmed**, and can contain spaces
  (`© CAPCOM`). The output is parsed line by line and right trimmed rather than
  word split.

## Differences from Batocera

If you are porting changes back and forth with `batocera/scripts`:

| Batocera | ES-DE | Argument change |
| --- | --- | --- |
| `game-selected` | `game-select` | `(system, rompath, name, reason)` → `(rompath, name, system, system full name)` |
| `system-selected` | `system-select` | `(system)` → `(system, system full name, system rom path)` |
| `game-start` | `game-start` | `(rompath, romname, title)` → `(rompath, display name, system, system full name)` |
| `game-end` | `game-end` | same four arguments as `game-start` |
| `quit` | `quit` | `(reboot\|shutdown)` → no arguments, `reboot` and `poweroff` are separate events fired *in addition to* `quit` |
| `screensaver-stop` | `screensaver-end` | renamed, now `(cancel\|game-jump\|game-start)` |
| `achievements` | — | no equivalent event in ES-DE |

Three ES-DE behaviours that will bite you if you copy a Batocera script over
unchanged:

1. **ES-DE blocks its UI until the script exits.** Every script here defines a
   `main()` and backgrounds it (`main "$@" >> /dev/null 2>/dev/null &`), which is
   the pattern the ES-DE documentation recommends. Curl calls also carry a
   `--max-time` so a hung Pixelcade can never stall the frontend.
2. **`game-start` and `game-end` receive a backslash escaped rom path.**
   `Ms. Pac-Man.zip` arrives as `Ms.\ Pac-Man.zip`, so it must be run through
   `pc_unescape` before taking the basename. `game-select`, `system-select` and
   `screensaver-game-select` pass the path unescaped — do not unescape those.
3. **`game-select` fires with all parameters blank** when fast scrolling starts,
   as a signal that you are scrolling. Blank arguments are ignored rather than
   displayed as an error.

## Troubleshooting

Run any script by hand, the arguments are exactly what ES-DE passes:

```bash
~/ES-DE/scripts/game-start/pixelcade.sh '/roms/fbneo/1942.zip' '1942' 'fbneo' 'FinalBurn Neo'
~/ES-DE/scripts/system-select/pixelcade.sh 'nes' 'Nintendo Entertainment System' '/roms/nes'
```

Or watch ES-DE dispatch them:

```bash
es-de --debug
tail -f ~/ES-DE/logs/es_log.txt | grep -E 'fireEvent|Executing'
```

You should see a `Scripting::fireEvent(): game-start ...` line immediately
followed by an `Executing: .../pixelcade.sh ...` line. If you see the first
without the second, the script is not executable.
