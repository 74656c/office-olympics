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
    menu = { "Today's Shift", "Arcade", "Scoreboard" },       -- 18 letters
    about = { "Same for everyone", "Play any event", "Today's top scores" }, -- 22 letters
    -- Under Today's Shift
    oneGo = "One go a day",
    partway = "Carry on: %d done",
    done = "Done for today",
    score = "SCORE %d",
    -- In the Playdate's system menu
    quit = "quit shift",
    reset = "reset scores",
}

-- The list of every event
Strings.arcade = {
    title = "ARCADE",
    back = "B: back",
    unplayed = "-",
    notYet = "NOT PLAYED YET",
    -- Best to worst: short versions of the grades on the result card. About 15 letters.
    grades = { "EXCEEDS", "MEETS", "NEEDS WORK", "SEE ME" },
}

-- The scoreboard: after Today's Shift, and in the main menu
Strings.today = {
    title = "TODAY'S SHIFT",
    back = "B: back",
    yours = "YOUR SCORE",
    unplayed = "-",
    best = "YOUR BEST EVER",
    next = "NEXT SHIFT IN",
    wait = "%dh %dm",
    loading = "Getting scores...",
    offline = "No online scores",
    empty = "No scores yet",
}

-- After choosing "reset scores"
Strings.reset = {
    title = "SHRED ALL YOUR SCORES?",
    page = { "ALL YOUR", "BEST", "SCORES" }, -- 3 short lines
    keep = "B: keep them",
    erase = "Hold A: shred them",
    gone = "What scores?",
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

Strings.hat = {
    name = "HAT TRICK",
    help = { "Crank to swing it.", "D-pad to let go.", "Swing fast, then time it.", "Hit the coat rack!" },
    ready = { "HAT: SWING, THEN D-PAD", "COAT: HEAVY! KEEP SWINGING", "UMBRELLA: INTO THE STAND" },
    hurry = "LET GO! %d",
    perfect = { "PERFECT!  +%d", "OFFICE GOLD!  +%d" },
    -- One list for each throw: hat, coat, umbrella. Add as many as you like.
    landed = {
        { "ON THE HOOK!  +%d", "HATS OFF!  +%d" },
        { "HUNG UP!  +%d", "IT'S ON!  +%d" },
        { "IN THE STAND!  +%d", "STUCK IT!  +%d" },
    },
    missed = {
        { "SUITS THEM, ACTUALLY.", "WRONG HEAD." },
        { "WHO TURNED OUT THE LIGHTS?", "NOT A COAT RACK." },
        { "AND IT'S GONE.", "GOODBYE, MARY POPPINS." },
    },
    short = { "NOT EVEN CLOSE.", "THE FLOOR IS FINE TOO." },
    tooLate = { "RIGHT ON YOUR FOOT.", "ARM GAVE OUT." },
    coworker = { "Um, thanks?", "Hello? Hello?" }, -- under your hat, under your coat
    note = "Landed %d of 3",
    noteAll = "Hat trick!",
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
    elevator = { "hummmm", "DING!" },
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

Strings.cooler = {
    name = "WATER COOLER",
    help = { "Bash B and A to lift.", "Faster throws it higher!", "Hold A to spin right,", "B left. Land neck down!" },
    jugs = { "JUG 1: HALF EMPTY", "JUG 2: FULL! FASTER SPIN", "JUG 3: IT'S WET! IT SLIPS" },
    uneven = "USE BOTH ARMS! B AND A",
    hurry = "LIFT! %d",
    spin = "B: LEFT  A: RIGHT", -- while the first jug is in the air
    floors = { "2ND FLOOR", "3RD FLOOR", "ROOF" }, -- on the way up, if you throw it that high
    -- Landed neck down, after this many turns
    turns = { "HALF TURN", "1 AND A HALF!", "2 AND A HALF!!" },
    perfect = "SPLASHLESS! %s  +%d",
    -- %d:%02d is where the neck points, as a time. Six o'clock is perfect.
    seated = "%d:%02d. GOOD ENOUGH.  +%d",
    crooked = "%d:%02d. IT DRIPS A BIT.  +%d",
    flood = "%d:%02d. SOMEONE GET A MOP.",
    dropped = "JUST DRINK FROM THE TAP.",
    clap = "clap.",
    note = "Perfect jugs: %d",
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

Strings.soup = {
    name = "HOT SOUP",
    help = { "Blow on your Playdate", "(or hold B) to cool it.", "Too hard and it splats!", "No steam? A to eat." },
    reason = "Blow on your soup to cool it down.", -- when the Playdate asks to use the microphone
    ready = "SHHH... LISTENING",
    noMic = "NO MIC: HOLD B TO BLOW",
    test = "GIVE IT A TEST BLOW",
    courses = { "FIRST: TOMATO", "NOODLES! BLOW GENTLY", "CHILI! KEEP BLOWING" },
    tooHard = "TOO HARD!",
    empty = "THEY'RE WEARING IT.",
    burned = { "HOT HOT HOT!", "MY TONGUE!", "AAAAGH!" },
    hot = "OOF. BIT HOT.",
    perfect = "MMM!",
    count = "%d",
    timer = "%.1f",
    done = "SOUP'S UP!  +%d",
    doneBadly = "LUNCH IS OVER.  +%d",
    note = "Spoonfuls: %d",
}

Strings.pencil = {
    name = "PENCILS",
    help = { "Sharpen all you can!", "Too fast snaps the tip.", "Fine tips snap easily,", "so ease off at the end." },
    ready = "SHARPEN AS MANY AS YOU CAN!",
    fine = "GETTING FINE. EASE OFF...", -- first pencil only, from halfway
    -- Printed on the pencils, in turn. About 8 letters.
    brands = { "No. 2", "HB" },
    tooFast = "TOO FAST!",
    -- When the point snaps. Add as many as you like.
    snaps = { "SNAP!", "SNAP! That was the good one." },
    timeUp = "TIME! %d SHARPENED.  +%d", -- pencils, points
    timeUpOne = "TIME! JUST THE %d.  +%d",
    timer = "%.1f",
    note = "Sharpened: %d",
}

Strings.stamp = {
    name = "STAMP DUTY",
    help = { "Stamp each form on the", "beat, as it hits the box.", "It shows which button.", "DO NOT STAMP? Don't!" },
    sections = { "MONDAY, 9:00", "THE DEADLINE", "FRIDAY, 4:59!" },
    -- What the stamp says, for A, B, left and right. About 8 letters.
    marks = { "APPROVED", "DENIED", "URGENT", "COPIED" },
    perfect = "PERFECT!",
    early = "A BIT EARLY",
    late = "A BIT LATE",
    missed = "MISSED ONE!",
    wrong = "WRONG STAMP!",
    nothing = "THAT'S THE DESK.",
    forbidden = "IT SAID DO NOT!",
    streak = "x%d",
    done = "ALL IN TRIPLICATE!  +%d",
    doneBadly = "REFILE EVERYTHING.  +%d",
    note = "Best run: %d",
}

Strings.plane = {
    name = "PAPER PLANE",
    help = { "Flick crank to throw.", "Crank back: nose up.", "Forward: nose down.", "Ride vents. Don't stall!" },
    ready = "THROW %d: FLICK THE CRANK!",
    stall = "STALL!",
    distance = "%.1f m",
    landed = "%.1f m",
    landedBest = "%.1f m  BEST SO FAR",
    floorMark = "%dm",
    note = "Best: %.1f m",
}

Strings.ball = {
    name = "PAPER BALL",
    help = { "Hold A for power.", "Let go to throw.", "D-pad: farther is worth", "more. Watch the fan!" },
    ready = { "HOLD A, THEN LET GO", "BALL 2: MIND THE FAN", "BALL 3: BLOCKER!", "BALL 4: FAN ON HIGH", "LAST ONE: DOUBLE!" }, -- about 20 letters
    -- How it went in. Add as many as you like to any of these.
    swish = { "SWISH!  +%d", "PURE TRASH!  +%d" },
    bank = { "OFF THE WALL!  +%d", "BANK SHOT!  +%d" },
    rattled = { "IT RATTLES IN!  +%d", "LUCKY!  +%d" },
    streak = "%d IN A ROW!", -- the numbers on the floor go up too
    -- And how it didn't
    rimOut = { "RIMMED OUT!", "SO CLOSE!" },
    short = { "AIR BALL.", "WAY SHORT." },
    long = { "TOO LONG.", "FILE IT UNDER FLOOR." },
    blocked = { "REJECTED!", "NOT IN MY OFFICE!" },
    tooSlow = { "SHOT CLOCK!", "TOO SLOW!" },
    note = "Made %d of 5",
}

Strings.shredder = {
    name = "SHRED OF EVIDENCE",
    help = { "Crank to shred junk.", "Spot a keeper, or your", "tie gets caught? Crank", "back before it's gone!" },
    ready = "SHRED THE JUNK!",
    junk = { "INVOICE", "MEMO", "TOP SECRET", "MEMO 2", "EXPENSES", "PLAN B", "MEMO 3", "MY POEMS" },
    -- Worth saving, one or two short lines each. The lookalikes underneath share
    -- the same pictures, in the same order: money, ticket, photo, heart
    keep = { { "PAYCHECK" }, { "LOTTERY", "TICKET" }, { "BABY", "PHOTO" }, { "LOVE", "LETTER" } },
    tricks = { { "PAY CUT" }, { "PARKING", "TICKET" }, { "BOSS'S", "PHOTO" }, { "HATE", "MAIL" } },
    biting = "NOT THE %s!",
    spotless = "SAVED! SPOTLESS!",
    bitten = "SAVED... MOST OF IT.",
    gone = "IT'S CONFETTI NOW.",
    oops = "THAT WAS JUNK!",
    sneaky = "LOOKALIKES! READ THEM!",
    tie = "YOUR TIE! CRANK BACK!",
    tieSafe = "PHEW.",
    choked = { "GLURK!", "THAT WAS SILK!", "HRRRK!" },
    back = "<< BACK",
    timer = "%.1f",
    done = "NO EVIDENCE!  +%d",
    doneBadly = "THEY'LL FIND IT.  +%d",
    note = "Saved: %d",
}

Strings.vending = {
    name = "SNACK SUMO",
    help = { "D-pad: shove with the", "sway, as it stands up.", "Lean it for good snacks.", "Too far? Hold down!" },
    ready = "SHOVE IT! LEFT, RIGHT, LEFT...",
    brace = "HOLD DOWN!",
    bracing = "HNNNNGH!", -- while you do
    hum = { "< BRRRR", "BRRRR >" }, -- about to kick itself left, or right
    kick = "KA-CHUNK!",
    snacks = { "CHIPS", "CANDY!", "HONEY BUN!!" }, -- small lean, medium, nearly over
    count = "SNACKS %d",
    timer = "%.1f",
    timeUp = "SNACK TIME!  +%d",
    tipped = "TIMBER! HALF POINTS.  +%d",
    note = "Snacks: %d",
}

Strings.printer = {
    name = "PRINTER ERROR",
    help = { "Do what the error says!", "Crank, shake, blow or A.", "Every fix prints a page.", "Get it wrong and it jams." },
    reason = "Blow on the printer to cool it down.", -- when the Playdate asks to use the microphone
    ready = "PRINTING 1 OF 9,999...",
    -- Under the picture: crank, shake, blow, press
    actions = { "CRANK!", "SHAKE!", "BLOW!", "PRESS A!" },
    buttons = { "", "or left, right", "or B", "" },
    noMic = "press B",
    -- The errors, one list for each action. About 30 letters. They're used in
    -- order, so put the sensible ones first and the silly ones last.
    crank = {
        "PAPER JAM", "ROLLER STUCK", "FEED PAPER BY HAND", "PLEASE REWIND TO PAGE 1",
        "WIND UP THE INTERN", "START THE ENGINE", "PRINTER WOULD LIKE A FAX", "CHURN THE BUTTER",
    },
    shake = {
        "TONER LOW", "TONER STUCK", "TONER ASLEEP", "SHAKE WELL BEFORE PRINTING",
        "PAGE WON'T LET GO", "PRINTER HAS NODDED OFF", "INK HAS SEPARATED. SO SAD.", "ONE MARTINI, PLEASE",
    },
    blow = {
        "OVERHEATING", "DUST IN TRAY 2", "CRUMBS DETECTED", "ON FIRE. ONLY A BIT.",
        "SOMETHING IN MY EYE", "IT'S MY BIRTHDAY. CANDLES!", "SOUP DETECTED", "PLAY ME A LITTLE TUNE",
    },
    press = {
        "PRESS OK TO CONTINUE", "ARE YOU SURE?", "ARE YOU REALLY SURE?", "PC LOAD LETTER",
        "ACCEPT ALL COOKIES?", "AGREE TO 94 PAGES OF TERMS", "RATE THIS PRINTER 5 STARS", "SAY SORRY",
    },
    wrong = { "THAT'S NOT IT. JAMMED!", "NOW YOU'VE DONE IT.", "PLEASE DON'T DO THAT." },
    slow = { "TOO SLOW. JAMMED!", "TIMED OUT.", "PRINTER GAVE UP ON YOU." },
    count = "%d",
    timer = "%.1f",
    finalPage = { "REMINDER:", "We are going", "paperless." },
    done = "JOB COMPLETE  +%d",
    note = "Pages: %d",
}

Strings.home = {
    name = "HOME TIME",
    help = { "The rack throws your", "things back! Tilt to run", "and catch them. You get", "one chance at each." },
    ready = "TILT TO RUN!",
    -- One for each: hat, coat, umbrella
    next = { "YOUR HAT...", "YOUR COAT...", "YOUR UMBRELLA..." },
    perfect = { "PERFECT FIT!  +%d", "BOTH SLEEVES!  +%d", "EN GARDE!  +%d" },
    caught = { "HAT'S ON!  +%d", "COAT'S ON!  +%d", "GOT IT!  +%d" },
    missed = { "HAT HAIR IT IS.", "IT'S ONLY MINUS TWO.", "HOPE IT DOESN'T RAIN." },
    under = "WHO TURNED OUT THE LIGHTS?",
    -- On your way out, wearing none, one, two or all three
    outfits = { "SEE YOU TOMORROW. BRRR.  +%d", "CLOSE ENOUGH.  +%d", "LOOKING SHARP!  +%d", "DRESSED FOR SUCCESS!  +%d" },
    note = "Caught %d of 3",
    noteAll = "Fully dressed!",
}

Strings.chair = {
    name = "CHAIR SPRINT",
    help = { "Crank to spin the chair.", "D-pad to kick off.", "Glide between kicks.", "Race to the exit!" },
    ready = "AIM WITH THE CRANK, D-PAD TO KICK",
    -- Shown as you roll onto each kind of floor. The first one isn't shown.
    floors = { "", "CARPET! SLOWS YOU DOWN", "WET FLOOR! NO GRIP", "DOWNHILL! HANG ON" },
    -- What you hear when you hit something. Add as many as you like.
    crash = {
        plant = { "RUSTLE!", "Poor Fern." },
        copier = { "PC LOAD LETTER", "BEEP! JAM!" },
        boxes = { "CRUNCH!", "Fragile..." },
        coworker = { "Hey!", "My coffee!", "Again?!" },
        boss = { "Ahem.", "My office. Now.", "Really?" },
    },
    exit = "EXIT", -- 4 letters, top to bottom, past the finish line
    timer = "%.1f s",
    finished = "FREEDOM!  +%d",
    tooLate = "BACK TO YOUR DESK.  +%d",
    note = "%.1f s",
    noteFailed = "Didn't get out",
}
