# 9 to 5 Games (first build)

Playdate game in Lua. Working title.

## Run it
1. Install the Playdate SDK: https://play.date/dev/
2. In this folder: `pdc source NineToFive.pdx` (if `pdc` isn't found, use the full path to it in the SDK's `bin` folder)
3. Open `NineToFive.pdx` in the Playdate Simulator

Before you share a build, set `author` and `bundleID` in `source/pdxinfo`.

## Where things are
| File | What it does |
|---|---|
| `source/strings.lua` | Every word on screen: names, banners, jokes, grades |
| `source/sfx.lua` | Every sound, one line each: generated, or a file from `source/sounds` |
| `tools/add-sound.sh` | Converts a downloaded sound for the Playdate |
| `source/schedule.lua` | What can happen at each hour, and the random picker |
| `source/game.lua` | Moves through the day; grade cutoffs |
| `source/events/` | One file per event, with tuning numbers at the top |
| `source/scenes/` | Title, arcade list, clock, how-to card, result card, medal ceremony |
| `source/images/` | All art, black and white PNGs. Repaint freely; keep names and sizes |
| `art/make_art.py` | Redraws every image (needs Python and Pillow; overwrites hand edits) |

## Add an event
1. Create `source/events/coffee.lua`, with a table that has:
   - `name`, and `help` (up to 4 short lines), taken from a new section in `strings.lua`; add `crank = true` if it needs the crank
   - `new(rng)`, `update(dt)`, `draw()`
2. When it ends, call `Game.eventDone(Coffee, score, "Short result")`, score 0 to 1000
3. End the file with `Schedule.register("coffee", Coffee)` (ids are in `schedule.lua`)
4. Add `import "events/coffee"` to `main.lua`
5. Add a 132 x 132 `source/images/badge-coffee.png`

Use the `rng` passed in, not `math.random`, for anything that affects difficulty,
so Today's Shift is the same for everyone.

Fonts: Jersey and Lilita One, SIL Open Font License (see `art/fonts`).
