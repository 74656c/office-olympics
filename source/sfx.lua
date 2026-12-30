-- Every sound in the game, one line each. Change them here.
--
-- TO USE A SOUND FILE INSTEAD OF A GENERATED SOUND
--   1. Put a .wav in source/sounds (tools/add-sound.sh converts anything)
--   2. Add file = "its-name" to that sound's line:
--
--        trip = { file = "trip", volume = 0.8, wave = "noise", pitch = 120, length = 0.1 },
--
--   To go back, delete the file = part. The generated version stays as the
--   backup: if the file can't be loaded, you hear that instead, and the
--   Simulator's console says why.
--
-- volume  0 to 1, for files and generated sounds alike
-- wave    "square", "triangle" or "noise"
-- pitch   in Hz, higher = higher
-- length  in seconds
-- notes   a little tune: { start time, pitch, length }, ...

local FANFARE = { { 0, 392, .12 }, { .15, 523, .12 }, { .3, 659, .12 }, { .45, 784, .3 }, { .8, 659, .12 }, { .95, 784, .6 } }
local SAD = { { 0, 392, .25 }, { .3, 370, .25 }, { .6, 349, .25 }, { .9, 330, .7 } }

Sounds = {
    -- Menus and the day
    menuMove = { volume = 0.15, wave = "square", pitch = 440, length = 0.03 },
    menuSelect = { volume = 0.2, wave = "square", pitch = 660, length = 0.06 },
    clockTick = { volume = 0.15, wave = "noise", pitch = 2000, length = 0.01 },
    stamp = { volume = 0.5, wave = "noise", pitch = 120, length = 0.1 },
    gradeBest = { volume = 0.5, wave = "triangle", notes = FANFARE }, -- Exceeds Expectations
    gradeWorst = { volume = 0.5, wave = "triangle", notes = SAD },    -- See Me
    dayGood = { volume = 0.5, wave = "triangle", notes = FANFARE },   -- 5:00, with a medal
    dayBad = { volume = 0.5, wave = "triangle", notes = SAD },        -- 5:00, with the mug

    resetGrind = { volume = 0.15, wave = "noise", pitch = 420, length = 0.05 }, -- shredding your scores
    resetDone = { volume = 0.5, wave = "square", notes = { { 0, 220, .1 }, { .12, 147, .1 }, { .24, 82, .3 } } },

    -- Elevator
    runStart = { volume = 0.2, wave = "square", pitch = 660, length = 0.06 },
    footstep = { volume = 0.12, wave = "noise", pitch = 300, length = 0.02 },
    jump = { volume = 0.3, wave = "triangle", pitch = 520, length = 0.12 },
    jumpLand = { volume = 0.15, wave = "noise", pitch = 2000, length = 0.01 },
    trip = { volume = 0.5, wave = "noise", pitch = 120, length = 0.1 },
    dive = { volume = 0.4, wave = "noise", pitch = 600, length = 0.25 },
    hitDoorframe = { volume = 0.5, wave = "noise", pitch = 120, length = 0.1 },
    elevatorDing = { volume = 0.6, wave = "triangle", pitch = 1568, length = 0.5 },
    missedElevator = { volume = 0.5, wave = "triangle", notes = SAD },

    -- Hat Trick
    hatSwing = { volume = 0.15, wave = "noise", pitch = 700, length = 0.08 },  -- once a turn, if it's quick
    coatSwing = { volume = 0.25, wave = "noise", pitch = 260, length = 0.14 },
    hatThrow = { volume = 0.4, wave = "noise", pitch = 600, length = 0.25 },
    hatLand = { volume = 0.5, wave = "triangle", pitch = 1047, length = 0.2 },
    hatPerfect = { volume = 0.6, wave = "triangle", notes = { { 0, 1047, .1 }, { .12, 1568, .4 } } },
    hatFloor = { volume = 0.5, wave = "noise", pitch = 120, length = 0.1 },
    hatOnCoworker = { volume = 0.4, wave = "triangle", notes = { { 0, 523, .1 }, { .14, 392, .2 } } },
    coatOnCoworker = { volume = 0.5, wave = "noise", pitch = 200, length = 0.25 },
    umbrellaPop = { volume = 0.5, wave = "square", notes = { { 0, 200, .04 }, { .06, 700, .06 } } },

    -- Coffee Carry
    coffeeStep = { volume = 0.1, wave = "noise", pitch = 250, length = 0.02 },
    coffeeSpill = { volume = 0.25, wave = "noise", pitch = 1400, length = 0.05 }, -- repeats while spilling
    -- The things that make you jump, and the quiet warning before each one
    warnPhone = { volume = 0.2, wave = "square", pitch = 90, length = 0.25 },
    warnDoor = { volume = 0.2, wave = "triangle", notes = { { 0, 300, .1 }, { .12, 330, .1 }, { .24, 370, .15 } } },
    warnSneeze = { volume = 0.25, wave = "triangle", notes = { { 0, 500, .1 }, { .3, 600, .12 } } },
    warnPrinter = { volume = 0.15, wave = "noise", pitch = 500, length = 0.4 },
    warnFax = { volume = 0.2, wave = "square", notes = { { 0, 700, .06 }, { .12, 1200, .06 }, { .24, 850, .06 }, { .36, 1350, .06 } } }, -- dialing
    warnElevator = { volume = 0.35, wave = "triangle", notes = { { 0, 110, .3 }, { .3, 123, .3 }, { .6, 139, .4 } } }, -- rising hum
    startlePhone = { file="phonering", volume = 0.6, wave = "square", notes = { { 0, 1300, .05 }, { .07, 1600, .05 }, { .14, 1300, .05 }, { .21, 1600, .05 }, { .28, 1300, .05 }, { .35, 1600, .05 } } },
    startleDoor = { volume = 0.8, wave = "noise", pitch = 90, length = 0.2 },
    startleSneeze = { file="sneeze", volume = 0.6, wave = "noise", pitch = 1800, length = 0.25 },
    startlePrinter = { volume = 0.6, wave = "square", pitch = 60, length = 0.4 },
    startleFax = { file="fax", volume = 0.5, wave = "square", notes = { { 0, 2100, .12 }, { .13, 1100, .05 }, { .19, 2400, .05 }, { .25, 1300, .05 }, { .31, 2600, .05 }, { .37, 1700, .15 } } },
    startleElevator = { volume = 0.9, wave = "triangle", pitch = 2093, length = 0.6 },
    coffeeDelivered = { volume = 0.6, wave = "triangle", pitch = 1568, length = 0.5 },
    coffeeRuined = { volume = 0.5, wave = "triangle", notes = SAD },

    -- Perfect Pour
    pourGlug = { volume = 0.2, wave = "triangle", pitch = 180, length = 0.05 }, -- repeats while pouring
    pourGood = { volume = 0.6, wave = "triangle", pitch = 1568, length = 0.5 },
    pourBad = { volume = 0.4, wave = "square", pitch = 110, length = 0.4 },
    pourOverflow = { volume = 0.5, wave = "noise", pitch = 800, length = 0.4 },

    -- Water Cooler
    coolerHeave = { volume = 0.2, wave = "triangle", pitch = 130, length = 0.05 }, -- every press
    coolerThrow = { volume = 0.3, wave = "noise", pitch = 400, length = 0.2 },
    coolerBigThrow = { volume = 0.5, wave = "triangle", notes = { { 0, 262, .06 }, { .07, 392, .06 }, { .14, 784, .2 } } },
    coolerTurn = { volume = 0.3, wave = "triangle", pitch = 880, length = 0.06 },  -- each full turn
    coolerSlam = { volume = 0.7, wave = "noise", pitch = 90, length = 0.2 },
    coolerFlood = { volume = 0.6, wave = "noise", pitch = 900, length = 0.9 },
    coolerDrop = { volume = 0.6, wave = "noise", pitch = 110, length = 0.25 },
    coolerClap = { volume = 0.35, wave = "noise", pitch = 1700, length = 0.04 },   -- just the one

    -- Microwave
    microwaveOpen = { volume = 0.6, wave = "triangle", pitch = 1568, length = 0.5 },
    microwaveBeep = { volume = 0.5, wave = "square", pitch = 988, length = 0.9 },
    displayBuzz = { volume = 0.25, wave = "square", pitch = 70, length = 0.05 }, -- each time it cuts out

    -- Pencil Sharpening
    pencilGrind = { volume = 0.15, wave = "noise", pitch = 900, length = 0.04 },  -- repeats as you crank
    pencilCreak = { volume = 0.3, wave = "square", pitch = 140, length = 0.03 },  -- repeats when it's about to snap
    pencilSnap = { volume = 0.7, wave = "noise", pitch = 1500, length = 0.08 },
    pencilSharp = { volume = 0.5, wave = "triangle", pitch = 1568, length = 0.2 },  -- each one finished
    pencilTimeUp = { volume = 0.5, wave = "triangle", notes = { { 0, 784, .12 }, { .15, 1047, .3 } } },
    pencilNone = { volume = 0.4, wave = "square", pitch = 110, length = 0.4 },      -- time's up, none done

    -- Stamp Duty: your own stamping
    stampPerfect = { volume = 0.6, wave = "noise", pitch = 140, length = 0.07 },
    stampGood = { volume = 0.4, wave = "noise", pitch = 320, length = 0.06 },
    stampMiss = { volume = 0.35, wave = "square", pitch = 95, length = 0.14 },
    stampDone = { volume = 0.5, wave = "triangle", notes = FANFARE },
    stampDoneBadly = { volume = 0.5, wave = "triangle", notes = SAD },
    -- Stamp Duty: the band. Keep these short, one note each (no notes = {}),
    -- because they're played bang on the beat. The tune is in events/stamp.lua
    beatStamp = { volume = 0.55, wave = "triangle", pitch = 65, length = 0.08 },
    beatStaple = { volume = 0.3, wave = "noise", pitch = 1100, length = 0.05 },
    beatType = { volume = 0.1, wave = "noise", pitch = 3200, length = 0.015 },
    beatTypeBell = { volume = 0.2, wave = "triangle", pitch = 2093, length = 0.15 },
    beatCopierLow = { volume = 0.22, wave = "square", pitch = 98, length = 0.1 },
    beatCopierMid = { volume = 0.22, wave = "square", pitch = 117, length = 0.1 },
    beatCopierHigh = { volume = 0.2, wave = "square", pitch = 147, length = 0.1 },
    beatPhone1 = { volume = 0.2, wave = "triangle", pitch = 784, length = 0.1 },
    beatPhone2 = { volume = 0.2, wave = "triangle", pitch = 932, length = 0.1 },
    beatPhone3 = { volume = 0.2, wave = "triangle", pitch = 698, length = 0.1 },

    -- Printer Error. Keep these short: the microphone can hear them
    printerError = { volume = 0.3, wave = "square", pitch = 740, length = 0.06 },
    printerPage = { volume = 0.3, wave = "noise", pitch = 1200, length = 0.12 },
    printerJam = { volume = 0.5, wave = "square", notes = { { 0, 196, .12 }, { .14, 139, .25 } } },
    printerDone = { volume = 0.5, wave = "triangle", notes = FANFARE },
    printerDoneBadly = { volume = 0.5, wave = "triangle", notes = SAD },

    -- Home Time
    homeStep = { volume = 0.1, wave = "noise", pitch = 300, length = 0.02 },
    homeRattle = { volume = 0.2, wave = "noise", notes = { { 0, 1800, .03 }, { .08, 1800, .03 }, { .16, 1800, .03 }, { .24, 1800, .03 } } },
    homeFling = { volume = 0.35, wave = "triangle", notes = { { 0, 400, .06 }, { .06, 700, .06 }, { .12, 1100, .1 } } },
    homePop = { volume = 0.4, wave = "noise", pitch = 900, length = 0.08 },    -- the umbrella opens
    homeSnap = { volume = 0.5, wave = "square", pitch = 240, length = 0.05 },  -- and shuts
    homeCatch = { volume = 0.5, wave = "triangle", pitch = 1047, length = 0.2 },
    homePerfect = { volume = 0.6, wave = "triangle", notes = { { 0, 1047, .1 }, { .12, 1568, .4 } } },
    homeFloor = { volume = 0.4, wave = "noise", pitch = 150, length = 0.12 },
    homeStick = { volume = 0.4, wave = "square", notes = { { 0, 180, .05 }, { .08, 150, .05 }, { .16, 130, .1 } } },
    homeDone = { volume = 0.5, wave = "triangle", notes = FANFARE },
    homeDoneBadly = { volume = 0.5, wave = "triangle", notes = SAD },

    -- Hot Soup
    soupScoop = { volume = 0.15, wave = "triangle", pitch = 330, length = 0.05 },
    soupSlurp = { volume = 0.35, wave = "noise", pitch = 900, length = 0.2 },
    soupHot = { volume = 0.35, wave = "square", pitch = 294, length = 0.1 },
    soupBurn = { volume = 0.5, wave = "square", notes = { { 0, 784, .08 }, { .1, 880, .08 }, { .2, 784, .2 } } },
    soupSplat = { volume = 0.5, wave = "noise", pitch = 300, length = 0.2 },
    soupDone = { volume = 0.5, wave = "triangle", notes = FANFARE },
    soupDoneBadly = { volume = 0.5, wave = "triangle", notes = SAD },

    -- Shred of Evidence
    shredGrind = { volume = 0.12, wave = "noise", pitch = 420, length = 0.04 },
    shredPage = { volume = 0.2, wave = "triangle", pitch = 880, length = 0.05 },
    shredGroan = { volume = 0.25, wave = "square", pitch = 62, length = 0.08 },
    shredBite = { volume = 0.5, wave = "square", notes = { { 0, 659, .06 }, { .08, 659, .06 }, { .16, 659, .1 } } }, -- it's eating the good one
    shredSpotless = { volume = 0.5, wave = "triangle", notes = { { 0, 659, .06 }, { .07, 988, .06 }, { .14, 1319, .15 } } },
    shredBitten = { volume = 0.4, wave = "triangle", notes = { { 0, 523, .06 }, { .07, 659, .1 } } },
    shredOops = { volume = 0.4, wave = "square", pitch = 175, length = 0.15 },
    shredLost = { volume = 0.5, wave = "square", notes = { { 0, 330, .1 }, { .12, 262, .1 }, { .24, 196, .25 } } },
    shredTie = { volume = 0.5, wave = "square", notes = { { 0, 587, .08 }, { .1, 440, .08 }, { .2, 587, .08 } } },
    shredTieSafe = { volume = 0.4, wave = "triangle", notes = { { 0, 392, .08 }, { .1, 523, .12 } } },
    shredGulp = { volume = 0.5, wave = "square", notes = { { 0, 220, .1 }, { .12, 147, .1 }, { .24, 82, .3 } } },
    shredDone = { volume = 0.5, wave = "triangle", notes = FANFARE },
    shredDoneBadly = { volume = 0.5, wave = "triangle", notes = SAD },

    -- Paper Plane
    planeThrow = { volume = 0.4, wave = "noise", pitch = 600, length = 0.25 },
    ventLift = { volume = 0.3, wave = "triangle", pitch = 520, length = 0.12 },
    hitCeiling = { volume = 0.5, wave = "noise", pitch = 120, length = 0.1 },
    planeLand = { volume = 0.5, wave = "noise", pitch = 120, length = 0.1 },

    -- Paper Ball
    ballAim = { volume = 0.2, wave = "square", pitch = 520, length = 0.04 },
    ballCharge = { volume = 0.12, wave = "triangle", pitch = 260, length = 0.04 }, -- repeats while you hold
    ballThrow = { volume = 0.3, wave = "noise", pitch = 700, length = 0.12 },
    ballLine = { volume = 0.15, wave = "square", pitch = 440, length = 0.03 }, -- stepping over a line
    ballRim = { volume = 0.4, wave = "square", pitch = 420, length = 0.05 },
    ballWall = { volume = 0.35, wave = "noise", pitch = 250, length = 0.06 },
    ballFloor = { volume = 0.2, wave = "noise", pitch = 400, length = 0.04 },
    ballSwish = { volume = 0.6, wave = "triangle", notes = { { 0, 1047, .1 }, { .12, 1568, .4 } } },
    ballIn = { volume = 0.5, wave = "triangle", pitch = 1047, length = 0.2 },
    ballMiss = { volume = 0.35, wave = "triangle", notes = { { 0, 330, .1 }, { .14, 247, .2 } } },
    ballBlocked = { volume = 0.6, wave = "noise", pitch = 180, length = 0.12 },
    ballBuzzer = { volume = 0.4, wave = "square", pitch = 110, length = 0.4 },

    -- Vending Machine
    vendingStomp = { volume = 0.7, wave = "noise", pitch = 75, length = 0.2 },     -- the sumo opening
    vendingSalt = { volume = 0.25, wave = "noise", pitch = 2600, length = 0.25 },
    vendingShove = { volume = 0.35, wave = "noise", pitch = 220, length = 0.08 },
    vendingShoveWeak = { volume = 0.12, wave = "noise", pitch = 500, length = 0.04 }, -- shoved again too soon
    vendingThud = { volume = 0.35, wave = "triangle", pitch = 70, length = 0.08 },   -- each time it rocks upright
    vendingRattle = { volume = 0.12, wave = "noise", pitch = 2200, length = 0.03 },
    vendingGroan = { volume = 0.35, wave = "square", pitch = 55, length = 0.25 },    -- about to go
    vendingBrace = { volume = 0.45, wave = "square", notes = { { 0, 110, .06 }, { .07, 82, .12 } } },
    vendingSlam = { volume = 0.8, wave = "noise", pitch = 80, length = 0.25 },       -- saved it
    vendingSnack1 = { volume = 0.35, wave = "triangle", pitch = 523, length = 0.08 },
    vendingSnack2 = { volume = 0.4, wave = "triangle", pitch = 784, length = 0.1 },
    vendingSnack3 = { volume = 0.5, wave = "triangle", notes = { { 0, 1047, .07 }, { .08, 1568, .15 } } },
    vendingHum = { volume = 0.25, wave = "square", pitch = 65, length = 0.8 },       -- it is about to kick
    vendingKick = { volume = 0.6, wave = "noise", pitch = 130, length = 0.12 },
    vendingFall = { volume = 0.4, wave = "triangle", notes = { { 0, 330, .2 }, { .2, 262, .2 }, { .4, 196, .3 } } },
    vendingCrash = { volume = 0.9, wave = "noise", pitch = 60, length = 0.5 },
    vendingTimeUp = { volume = 0.5, wave = "triangle", notes = { { 0, 784, .12 }, { .15, 1047, .3 } } },

    -- Chair Sprint
    chairKick = { volume = 0.35, wave = "noise", pitch = 420, length = 0.12 },
    chairKickWeak = { volume = 0.12, wave = "noise", pitch = 700, length = 0.04 }, -- kicked again too soon
    chairBump = { volume = 0.25, wave = "noise", pitch = 160, length = 0.05 },     -- the walls
    chairCrash = { volume = 0.6, wave = "noise", pitch = 90, length = 0.2 },
    chairHitPerson = { volume = 0.5, wave = "square", notes = { { 0, 300, .06 }, { .08, 220, .12 } } },
    chairNewFloor = { volume = 0.3, wave = "triangle", notes = { { 0, 523, .06 }, { .08, 659, .08 } } },
    chairFinish = { volume = 0.5, wave = "triangle", notes = FANFARE },
    chairTooLate = { volume = 0.5, wave = "triangle", notes = SAD },
}

-- The machinery. Nothing below here needs editing to change a sound. ----

local snd <const> = playdate.sound

local function newSynth(wave)
    local synth
    if wave == "square" then
        synth = snd.synth.new(snd.kWaveSquare)
        synth:setADSR(0, 0.05, 0.6, 0.05)
    elseif wave == "triangle" then
        synth = snd.synth.new(snd.kWaveTriangle)
        synth:setADSR(0, 0.08, 0.5, 0.1)
    else
        synth = snd.synth.new(snd.kWaveNoise)
        synth:setADSR(0, 0.1, 0.2, 0.1)
    end
    return synth
end

local synths = { square = newSynth("square"), triangle = newSynth("triangle"), noise = newSynth("noise") }
local booked = {}  -- sound name -> a synth of its own, for Sfx.playAt

local players = {} -- sound name -> loaded file
local queue = {}   -- tune notes waiting to play

-- Load the files up front, so nothing stutters mid-game
for name, s in pairs(Sounds) do
    if s.file then
        local path = "sounds/" .. s.file:gsub("%.%w+$", "") -- "trip.wav" works too
        local player, problem = snd.sampleplayer.new(path)
        if player then
            player:setVolume(s.volume or 1)
            players[name] = player
        else
            print("SOUND NOT LOADED: " .. name .. " (" .. path .. ") " .. tostring(problem))
        end
    end
end

Sfx = {}

function Sfx.play(name)
    local s = Sounds[name]
    if not s then error("There is no sound called " .. tostring(name) .. " in sfx.lua") end
    if players[name] then
        players[name]:play()
    elseif s.notes then
        queue = {}
        for i, n in ipairs(s.notes) do
            queue[i] = { wait = n[1], pitch = n[2], length = n[3], sound = s }
        end
    elseif s.wave then
        synths[s.wave]:playNote(s.pitch, s.volume, s.length)
    end
end

-- Book a sound for an exact moment on the sound chip's clock, for music. Each
-- one has its own synth, because a synth can only have one note waiting.
function Sfx.playAt(name, when)
    local s = Sounds[name]
    if not s then error("There is no sound called " .. tostring(name) .. " in sfx.lua") end
    if players[name] then
        players[name]:playAt(when)
    else
        booked[name] = booked[name] or newSynth(s.wave)
        booked[name]:playNote(s.pitch, s.volume, s.length, when)
    end
end

function Sfx.update(dt)
    for i = #queue, 1, -1 do
        local n = queue[i]
        n.wait = n.wait - dt
        if n.wait <= 0 then
            synths[n.sound.wave]:playNote(n.pitch, n.sound.volume, n.length)
            table.remove(queue, i)
        end
    end
end

-- Cut off tunes and files that are still playing
function Sfx.hush()
    queue = {}
    for _, player in pairs(players) do player:stop() end
end
