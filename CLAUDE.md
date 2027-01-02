# 9 to 5 Games

A Playdate game in Lua: a Track & Field style decathlon of mundane office
events. One shift runs 9am to 5pm, one event per hour, nine in all, roughly six
to seven minutes. The joke is treating office chores with total Olympic seriousness.

"9 to 5 Games" is a working title. Avoid "Olympics" in the name (trademark).

This file was written on 27 Dec 2026, at version 13, as a handoff from a chat
with Claude. **If it disagrees with the code, trust the code**: Tel may have
edited text, sounds or tuning since. `README.md` covers the file layout.

## The goal is Playdate's Catalog
Panic doesn't accept generative AI for art, audio, music, text or dialog (since April
2026). AI help with code is allowed, but the game's page will say so.
https://help.play.date/catalog-developer/ai-disclosure/
- **Tel is redoing the text and images.** So don't write jokes or draw art for them. If a
  feature needs either, use a plain placeholder and say so.
- Everything in `source/images`, `strings.lua` and the tunes in `sfx.lua` was made with
  Claude, so it all needs replacing, sounds included. So do the fonts' glyph sheets need a
  check: the fonts themselves are open source.
- Scoreboards only work once the game is in Catalog. Then: make a daily board with the ID
  `today`, highest first (Panic has to switch on daily boards), set a short `bundleID`,
  and test with a build copied over USB.

## Working with Tel
- Experienced web and mobile developer, new to the Playdate. Has a real one.
- Likes to play a build, react, then adjust. Small steps, then test.
- Wants text and sounds easy to change by hand. Keep them in `strings.lua` and
  `sfx.lua`, never inline.
- `strings.lua`, `sfx.lua` and `source/sounds` may hold Tel's own edits. Edit
  in place; never regenerate them.

## Build and run
    ~/Developer/PlaydateSDK/bin/pdc source NineToFive.pdx
    open NineToFive.pdx

If nothing seems to start, check that the Simulator isn't paused.

**On the Playdate:** Tel uses the Simulator's Upload Game to Device, which works
now. Open the new build in the Simulator first. If it gets stuck on "waiting for
playdate disk" (it has before): on the Playdate, Settings > System > Reboot to
Data Disk, then

    rm -rf /Volumes/PLAYDATE/Games/NineToFive.pdx
    cp -R NineToFive.pdx /Volumes/PLAYDATE/Games/
    diskutil eject /Volumes/PLAYDATE

Always run the real `pdc` after a change. Until now the code was only tested
against a homemade stub, because the SDK wasn't available in that chat.

## Status: 16 events built
| Hour | Built | Still to build |
|---|---|---|
| 9 | Hat Trick (`hat`), every day | |
| 10 | Coffee Carry (`coffee`), Perfect Pour (`pour`) | |
| 11 | Water Cooler (`cooler`), Printer Error (`printer`) | |
| 12 | Microwave (`microwave`), Hot Soup (`soup`) | |
| 1 | Pencil Sharpening (`pencil`), Stamp Duty (`stamp`) | |
| 2 | Paper Plane (`plane`), Paper Ball (`ball`) | |
| 3 | Vending Machine (`vending`), Shred of Evidence (`shredder`) | |
| 4 | Chair Sprint (`chair`), Elevator Dash (`elevator`) | |
| 5 | Home Time (`home`), every day | |

Hours with nothing built are skipped, and the clock spins past them. The
README has the steps for adding an event.

### Ideas for the rest (loose, not agreed in detail)
- Tel likes the physical ones best (tilting, blowing), and six events already use the crank.

`images/coworker` (a friendly one and the boss, waist up) is unused for now.

## Design rules
- Every event is a boring office action turned into a sport.
- When an event uses the crank, it should match the real motion. Pencil Sharpening
  works because the crank IS the sharpener handle.
- Don't make the player watch a gauge. Show it in the scene instead.
- The office is slightly retro: fax, Rolodex, paper-cone water cooler.
- Every event uses a different physical action, not just a different picture.
- Never need A or B while cranking: they're all on the right-hand side. Pair the
  crank with the D-pad instead, which is under the left thumb.
- 20 to 40 seconds per event. Scores are always 0 to 1000, so days compare.
- 9:00 is always Hat Trick and 5:00 is always Home Time, where the coat rack throws it all
  back. The hours between have two events each, picked at random, never the same `style` twice running
  where avoidable. That is why each event has a `style` in `schedule.lua`.
- The menu has **Today's Shift** (the whole day), **Arcade** (any one event, over and
  over) and **Scoreboard** (today's online scores). The first two share one best score for each event. Tel dropped Random Shift, and Practice,
  which was only Arcade without the score. "Reset scores" is in the Playdate's system menu,
  which has room for one more item. 
- **Today's Shift is one go a day.** Quit between events and you carry on where you were;
  quit during one and it scores 0. It's seeded by the date (GMT, like Panic's daily
  boards) and the same for everyone, so use the `rng` passed to `new(rng)` for anything
  affecting difficulty, and `math.random` only for decoration. The Simulator's menu has
  "replay today" for testing. Finished shifts are kept in `History` (its own file), and
  left and right on the scoreboard go through them: Panic's boards have no history. A finished shift goes to the online board in `online.lua`.
- Later rounds change the rules, not just the speed (flashing timer, narrow
  mug, sputtering pot), and a banner says so. A surprise with no explanation
  reads as a bug: that happened with the microwave's timer.
- Failing should be funny.

### Decided, don't bring back
- Judges holding score cards: an extra screen repeating the score.
- Numbered medals after each event: a "2" looked like second place. Events get
  a rubber-stamped grade (850 / 650 / 400 cutoffs). Medals are only at 5:00.
- "Clock In" as a menu name: unclear.
- Coworkers bumping you in Coffee Carry: replaced by noises that startle you.
- Water Cooler with a pause at the top, A to flip and A to slam: how fast you
  bashed didn't matter, and the jug flew to the cooler by itself. No skill in it.
- Pencil Sharpening as three pencils with a rule each (nobody has seen a knot on a
  pencil), or as one long pencil. Now it's as many as you can in 30 seconds.
- Shredder Hurdles, flicking clips off the paper with the D-pad: they didn't look
  right and the mechanic was off. Now it's only the crank, forwards and backwards.
- Fridge Heist (sneak to the fridge, freeze when a coworker looks up): Tel tried a
  prototype and the concept didn't work. Dropped for now, and never committed.
- Buzzword Bingo: Tel doesn't want it.
- Home Time as a 30-second stream of hats, coats and bowling balls: it should be one hat,
  one coat, one umbrella, one chance at each, and you wear what you catch.
- Badge Swipe, in any form (needle gauge, secret speeds, a coworker giving orders):
  swiping a card isn't a turning motion, and it was fiddly. It's in git history.

## Lessons learned
- **Tilt:** `readAccelerometer()` gives gravity's direction, so x is positive
  with the right side down. Don't map tilt straight to an angle: on real
  hardware that made Coffee Carry unplayable, because it copies every wobble.
  Tilt sets a *rate*, smoothed, measured from how it was held at the start.
- **Test players must be imperfect.** Bots with steady hands hid that problem.
  Add shake and about 0.4s of reaction lag, and compare with a player who
  ignores the mechanic: doing nothing must score worst.
- **Bitmap fonts:** the space character takes the first cell of the font image.
  Leaving it out shifts every letter by one.
- **Fonts are plain ASCII** and text doesn't wrap. Help lines fit about 236 px.
- **Scene changes** through `Game.go` take effect next frame, so a scene always
  updates before it draws.
- **Rhythm:** time it from `playdate.sound.getCurrentTime()`, and book the music
  with `Sfx.playAt`. A synth holds one waiting note, so each sound has its own.
- **Microphone:** use `Mic` in `mic.lua`. `getLevel()` also hears the game's own speaker, so ignore it briefly after
  a sound. Measure the room's noise first, and always offer a button instead. Stop listening
  when the event ends or is quit.
- **Numbers are 32-bit** on the Playdate, floats and integers. `Rng` keeps its
  values small for that reason.

## Art
1-bit, 400 x 240, chunky outlines, dither for gray. `python3 art/make_art.py`
(needs Pillow) redraws **every** image and overwrites hand-painted changes, so
check `git status` first. The hero has a tuft of hair, round glasses and a tie.

## Sound
One line per sound in `sfx.lua`, generated unless it has `file = "name"`.
`sh tools/add-sound.sh <download> <name>` converts a file (mono, 44.1 kHz, IMA
ADPCM). Give each moment its own sound name; don't share one between events.

## Test bots
`tools/test` holds a Python stand-in for the Playdate that runs the real Lua and
can save screenshots. Handy for balance and for catching crashes. It is not the
real thing: it only knows the API calls used so far, and raises an error on any
other, so add new ones to `playdate_stub.py` after checking the official docs.

    cd tools/test
    python3 -m venv .venv && .venv/bin/pip install lupa pillow
    .venv/bin/python play_shifts.py      # six full shifts, screens in out/shift.png
    .venv/bin/python play_shifts.py 2 1  # or just 2, from seed 1: run a few at once
    .venv/bin/python balance_coffee.py   # shaky-handed coffee players

Also `balance_9am.py`, `balance_10am.py`, `balance_plane.py`,
`balance_chair.py`, `balance_pencil.py`, `balance_hat.py`, `balance_cooler.py`, `balance_vending.py`, `balance_ball.py`, `balance_stamp.py`, `balance_shredder.py`, `balance_soup.py`, `balance_home.py`, `balance_printer.py`, `check_menu.py` (what each mode saves), `check_text.py` (do the how-to
lines fit?) and `check_microwave.py`. When you add an event, teach `play_shifts.py` to play it.

Also `check_gallery.py`, which opens every screen in the gallery and saves them as contact
sheets in `out/gallery-N.png`.

## The gallery (temporary)
Press B on the main menu to go through every screen, frozen, for checking art and text.
It's `source/gallery.lua`, where each event has a list of moments. Add some when you add or
change an event. **Remove it before release**: the file says how.

## Waiting on Tel
- Printer Error: do shakes and blows register on the real Playdate, and does one ever set
  off the next error or jam it by accident? The thresholds are at the top of `printer.lua`.
- Home Time: the running by tilt is ok, but the three single catches are new. Is each one
  fair, and is there time to reach the coat?
- Hot Soup: Tel loved the blowing in the rough version, with the limit (`tooHard`) at 0.30.
  Since then a test blow sets it at the first round after the game starts. Does that still
  feel right, and do the noodles and chili play fair?
- Coffee Carry after the tilt rebuild and the startle noises (phone, door,
  sneeze, printer, fax, elevator): does it feel good on the real Playdate?
- Paper Plane and Perfect Pour on a real crank: no feedback yet.
- Chair Sprint on a real crank: is steering and kicking at once comfortable?
- Pencil Sharpening on a real crank: is it clear when to ease
  off, from the rattle and the shape of the point?
- Vending Machine: Tel was happy with the shove. Check the finished art and the
  sumo opening, and that it runs smoothly on the device.
- Stamp Duty: do stamps feel on the beat on the real device? If everyone comes out
  late or early, change `LATENCY`. Is the office-noise music any good?
- Shred of Evidence: is there time to read the pages, do the lookalikes fool you, and
  do you crank back for the tie without thinking?
- Paper Ball: is hold-for-power better than just timing the angle, can you read the
  wind from the strips, and does the streak bonus (shown in the floor numbers) ever
  make you step forward to play it safe?
- Water Cooler is better after its rework, but Tel may revisit it once all the
  games are in.
- Real sound files. Best first picks: the coffee startles, `microwaveBeep`,
  `elevatorDing`, `stamp`, `trip`.
- Before release: final name (the logo is artwork, plus `source/pdxinfo`),
  `author` and `bundleID` in `pdxinfo`, and a check for similar games.
