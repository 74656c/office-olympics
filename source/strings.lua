-- Every word the player sees lives here. Edit, rebuild, done.
--
--   %d    is replaced by a whole number     (score, run number)
--   %.1f  is replaced by a number with one decimal place, %.2f with two
--   Keep those codes in the same order. To print a real % sign, type %%.
--   Use plain keyboard characters only: the fonts have no accents, emoji or
--   curly quotes. Text isn't wrapped, so the notes say roughly what fits.
--
-- Not here: the "9 TO 5 GAMES" logo is artwork (art/make_art.py), and the
-- name in the Playdate's own menu is in source/pdxinfo.

Strings = {}

Strings.title = {
    menu = { "Random Shift", "Today's Shift", "Practice" },             -- 18 letters
    about = { "New every time", "Same for everyone", "Play one event" }, -- 22 letters
    back = "B: back",
    best = "BEST %d",
    quit = "quit shift", -- in the Playdate's system menu
}

-- Shown under the clock before each event, by hour. About 34 letters.
Strings.clock = {
    [9] = "Good morning. Look busy.",
    [10] = "Coffee is not optional.",
    [11] = "This could have been an email.",
    [12] = "Lunch. Defend your leftovers.",
    [1] = "The post-lunch slump.",
    [2] = "Nobody is watching. Probably.",
    [3] = "Something is on fire.",
    [4] = "So close.",
    [5] = "Quitting time!",
}

-- The how-to card before an event
Strings.intro = {
    start = "A to start",
    help = "B: how to play",
    crank = "Unfold the crank",
}

-- The result card after an event
Strings.score = {
    -- Best to worst: 850+, 650+, 400+, below. About 20 letters.
    grades = { "EXCEEDS EXPECTATIONS", "MEETS EXPECTATIONS", "NEEDS IMPROVEMENT", "SEE ME" },
    record = "NEW BEST!",
    next = "A: next",
    again = "A: again",
    menu = "B: menu",
}

-- Five o'clock
Strings.results = {
    -- Best to worst, same cutoffs as the grades. About 34 letters.
    verdicts = { "EMPLOYEE OF THE DAY!", "MEETS EXPECTATIONS", "NEEDS IMPROVEMENT", "SEE ME IN MY OFFICE" },
    total = "TOTAL",
    outOf = "OUT OF %d",
    record = "NEW BEST SHIFT!",
}

-- Events ---------------------------------------------------------------
-- name: about 13 letters. help: up to 4 lines of about 23 letters.
-- note*: the short result on the score card, about 14 letters.

Strings.elevator = {
    name = "ELEVATOR",
    help = { "Mash A to run.", "B jumps the signs.", "B at the line to dive in.", "Beat the doors!" },
    timer = "DOORS %.1f",
    ready = "RUN %d: MASH A!",
    dive = "DIVE! (B)",
    madeIt = "MADE IT! %.2f s  +%d", -- time, points
    missed = "TAKE THE STAIRS.  +%d",
    note = "Best: %.2f s",
    noteMissed = "Took the stairs",
    -- Signs on the lobby wall
    company = "SYNERGY",
    companyLine2 = "SOLUTIONS INC.",
    poster = "HUSTLE",
}

Strings.badge = {
    name = "BADGE SWIPE",
    help = { "Crank to swipe.", "Keep the needle in the", "black zone, all the way", "to the bottom!" },
    rounds = { "SWIPE 1: NICE AND SLOW", "SWIPE 2: FASTER!", "SWIPE 3: IT KEEPS CHANGING" },
    granted = "ACCESS GRANTED  +%d",
    denied = "ACCESS DENIED  +%d",
    -- On the reader's little screen, about 9 letters
    waiting = "SWIPE",
    good = "GOOD...",
    slower = "SLOWER",
    faster = "FASTER",
    great = "WELCOME",
    okay = "FINE.",
    tooFast = "TOO FAST",
    tooSlow = "TOO SLOW",
    -- Printed on the reader and gauge
    side = "SWIPE", -- 5 letters, top to bottom
    slow = "SLOW",
    fast = "FAST",
    note = "You're in.",
    noteFailed = "Call security",
}

Strings.coffee = {
    name = "COFFEE CARRY",
    help = { "Hold A to walk.", "Tilt to level the coffee.", "Hear something? Let go", "of A before you jump!" },
    ready = "HOLD A TO WALK, TILT TO BALANCE",
    -- Things that make you jump: the warning, then the bang. About 8 letters.
    phone = { "bzz bzz", "RING!" },
    door = { "creeeak", "SLAM!" },
    sneeze = { "ah... ah", "ACHOO!" },
    printer = { "whirrr", "CRUNCH!" },
    fax = { "beep boop", "SKREEE!" },
    left = "%d%% LEFT",
    timer = "%.1f s",
    delivered = "DELIVERED!  +%d",
    empty = "ALL OVER THE CARPET.  +%d",
    cold = "IT'S GONE COLD.  +%d",
    note = "%d%% left",
}

Strings.pour = {
    name = "PERFECT POUR",
    help = { "Crank to tip the pot.", "Crank back to stop.", "Fill each mug right", "to the line!" },
    rounds = { "MUG 1: TO THE LINE", "MUG 2: IT GETS NARROW", "MUG 3: SPUTTERY POT" },
    perfect = "PERFECT!  +%d",
    tooMuch = "A BIT MUCH.  +%d",
    tooLittle = "A BIT SHORT.  +%d",
    overflow = "OVERFLOW!  +%d",
    timer = "%.1f",
    note = "Best mug: %d",
}

Strings.microwave = {
    name = "MICROWAVE",
    help = { "Press A to open it just", "before the beep. Closer", "to zero scores more.", "The timer may glitch!" },
    rounds = { "BURRITO 1 OF 3", "BURRITO 2: LOOSE WIRE", "BURRITO 3: BLACKOUT!" },
    opened = "%.2f LEFT  +%d", -- seconds, points
    beeped = "BEEP! EVERYONE HEARD.",
    note = "Best: %.2f s",
    noteFailed = "All beeped!",
    -- The notice on the wall: 3 lines of about 11 letters
    notice = { "YOUR MOTHER", "DOES NOT", "WORK HERE" },
}

Strings.plane = {
    name = "PAPER PLANE",
    help = { "Flick crank to throw.", "Crank back: nose up.", "Forward: nose down.", "Ride vents. Don't stall!" },
    ready = "THROW %d: FLICK THE CRANK!",
    stall = "STALL! NOSE DOWN",
    distance = "%.1f m",
    landed = "%.1f m",
    landedBest = "%.1f m  BEST SO FAR",
    floorMark = "%dm",
    note = "Best: %.1f m",
}
