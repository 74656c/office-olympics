-- TEMPORARY: a gallery of every screen in the game, for checking the art and
-- text. Press B on the main menu to open it. Left and right go through the
-- screens, up and down jump to the next group, A lets a screen move, B leaves.
-- To remove it: delete this file, its import in main.lua and the two lines
-- marked "gallery" in scenes/title.lua.
--
-- Each screen is the real one. Events are played very fast by a pretend player
-- up to the moment to show. Nothing here is saved, heard or sent online.
local gfx <const> = playdate.graphics
local A <const>, B <const> = playdate.kButtonA, playdate.kButtonB
local LEFT <const>, RIGHT <const> = playdate.kButtonLeft, playdate.kButtonRight
local STEP <const> = 0.02         -- seconds in each pretend frame
local LABEL_TIME <const> = 1.5    -- how long the name of the screen shows
local REPLAY <const> = 6          -- a moving screen starts again after this
local WAIT <const>, REPEAT <const> = 0.35, 0.12 -- when you hold left or right

-- The pretend player and the pretend world -----------------------------

local pad = {}  -- press, hold: one button each. crank: degrees this frame. at: where the crank is
local ended     -- set when a screen tries to move on to the next one
local clock = 0 -- pretend seconds

local function letGo() pad.press, pad.hold, pad.crank, pad.tilt = nil, nil, 0, 0 end
local function nothing() end

-- What gets swapped while a gallery screen runs: { table, key, pretend value }.
-- Swapping back again keeps the pretend value for next time.
local swaps
local function newWorld()
    letGo()
    pad.at, pad.docked, ended = 0, false, false
    swaps = {
        { playdate, "buttonJustPressed", function(b) return pad.press == b end },
        { playdate, "buttonIsPressed", function(b) return pad.hold == b end },
        { playdate, "getCrankChange", function() return pad.crank, pad.crank end },
        { playdate, "getCrankPosition", function() return pad.at % 360 end },
        { playdate, "isCrankDocked", function() return pad.docked end },
        { playdate, "startAccelerometer", nothing },
        { playdate, "stopAccelerometer", nothing },
        { playdate, "readAccelerometer", function() return pad.tilt, 1, 0 end },
        { playdate.sound, "getCurrentTime", function() return clock end },
        { playdate.datastore, "write", nothing },
        { Mic, "start", nothing }, { Mic, "stop", nothing }, { Mic, "on", false },
        { Mic, "level", function() return 0 end },
        { Sfx, "play", nothing }, { Sfx, "playAt", nothing }, { Sfx, "hush", nothing },
        { Online, "refresh", nothing }, { Online, "state", "failed" }, { Online, "scores", {} },
        { Save, "events", {} }, { Save, "seen", {} }, { Save, "bestShift", 0 }, { Save, "today", nil },
        { Save, "player", nil }, { Save, "date", function() return 20270104 end },
        { _G, "History", {} },
        { Game, "go", function() ended = true end },
        { Game, "mode", "arcade" }, { Game, "day", {} }, { Game, "index", 1 }, { Game, "scores", {} },
    }
end

local function swap()
    for _, s in ipairs(swaps) do s[1][s[2]], s[3] = s[3], s[1][s[2]] end
end

local function step(scene)
    clock = clock + STEP
    pad.at = pad.at + pad.crank
    scene:update(STEP)
end

-- Play until a number of seconds has passed, or until(scene) is true. player
-- sets the pad each frame. Everything is let go afterwards.
local function run(scene, untilWhen, player, limit)
    local t, frame, there = 0, 0, false
    limit = type(untilWhen) == "number" and untilWhen or limit or 60
    while t < limit and not ended do
        letGo()
        frame = frame + 1
        if player then player(scene, frame) end
        step(scene)
        t = t + STEP
        if type(untilWhen) ~= "number" and untilWhen(scene) then
            there = true
            break
        end
    end
    letGo()
    if ended or (type(untilWhen) ~= "number" and not there) then Gallery.unreached = true end
end

local function is(state) return function(e) return e.state == state end end
local function holding(button) return function() pad.hold = button end end
local function cranking(speed) return function() pad.crank = speed end end
-- Presses once every so many frames
local function tapping(button, every) return function(_, n) pad.press = n % every == 1 and button or nil end end

-- Each event's moments: { name, function(event) that gets it there } ---

local moments = {}
local function add(id, name, get, mic)
    moments[id] = moments[id] or {}
    table.insert(moments[id], { name = name, get = get, mic = mic })
end

-- 9:00
local THINGS <const> = { "hat", "coat", "umbrella" }
local function toThrow(e, n)
    for i = 1, n - 1 do e.landed[i], e.results[i] = true, 300 end
    while e.throw < n do e:nextThrow() end
end
for n, thing in ipairs(THINGS) do
    add("hat", thing .. ", ready", function(e) toThrow(e, n) pad.at = 150 run(e, 0.3) end)
    add("hat", thing .. ", full swing", function(e) toThrow(e, n) run(e, 4, cranking(8.6)) end)
    add("hat", thing .. ", flying", function(e)
        toThrow(e, n)
        run(e, function() return e.t > 4 and pad.at % 360 > 306 and pad.at % 360 < 316 end, cranking(8.6))
        e:letGo()
        run(e, 0.25)
    end)
    add("hat", thing .. ", caught", function(e)
        toThrow(e, n)
        e.x, e.y, e.nearest = e.rack, 90, n == 1 and 0 or 20
        e:catch()
        run(e, 0.5)
    end)
    add("hat", thing .. ", missed", function(e)
        toThrow(e, n)
        e.x, e.y, e.facing = e.rack, n == 3 and 170 or 90, 0
        e:miss()
        run(e, n == 3 and 0.7 or 1)
    end)
end
add("hat", "fell short", function(e) e.x, e.y, e.facing = 170, 206, 0 e:miss() run(e, 0.3) end)
add("hat", "running out of time", function(e) pad.at = 150 run(e, 0.1) e.t = 9 run(e, 0.1) end)

-- 10:00
local function steady(e) pad.hold = A e.surface, e.coffee = 0, 1 end
add("coffee", "ready", function(e) run(e, 0.3) end)
add("coffee", "walking", function(e) run(e, 3, steady) end)
add("coffee", "spilling", function(e)
    run(e, function() return e.coffee < 0.75 end, function() pad.hold, pad.tilt = A, 0.5 end)
end)
for kind, noise in ipairs({ "phone", "door", "sneeze", "printer", "fax", "elevator" }) do
    local function set(e) for _, n in ipairs(e.noises) do n.kind = kind end end
    add("coffee", noise .. ", warning", function(e)
        set(e)
        run(e, function() return e.noises[1].time and e.noises[1].time > -0.2 end, steady)
    end)
    add("coffee", noise .. ", bang", function(e)
        set(e)
        run(e, function() return e.noises[1].time and e.noises[1].time > 0.15 end, steady)
    end)
end
add("coffee", "delivered", function(e) run(e, is("over"), steady) run(e, 0.5) end)
add("coffee", "empty mug", function(e) run(e, 1, steady) e.coffee = 0.01 run(e, 0.5) end)
add("coffee", "gone cold", function(e) run(e, 1, steady) e.clock = 999 run(e, 0.5) end)

for n, mug in ipairs({ "mug", "flask", "sputtering pot" }) do
    local function toMug(e) while e.mug < n do e:startMug() end end
    add("pour", mug .. ", ready", function(e) toMug(e) run(e, 0.4) end)
    add("pour", mug .. ", pouring", function(e)
        toMug(e)
        run(e, function() return e.level > 0.4 end, function() pad.crank = e.angle < 55 and 7 or 0 end)
    end)
end
for _, how in ipairs({ { "perfect", 0 }, { "too much", 0.09 }, { "too little", -0.2 }, { "overflow", 1 } }) do
    add("pour", how[1], function(e)
        run(e, 1)
        e.level = math.min(1, e.line + how[2])
        e:finish()
        run(e, 0.5)
    end)
end

-- 11:00
local function toJug(e, n) while e.jug < n do e:nextJug() end end
for n, jug in ipairs({ "half empty", "full", "wet" }) do
    add("cooler", jug .. " jug, ready", function(e) toJug(e, n) run(e, 0.2) end)
    add("cooler", jug .. " jug, lifting", function(e)
        toJug(e, n)
        run(e, 0.4)
        e.left, e.right = 0.6, 0.55
        run(e, 0.04)
    end)
    add("cooler", jug .. " jug, spinning", function(e)
        toJug(e, n)
        e:heave()
        run(e, function() return e.t > e.air * 0.45 end, holding(A))
    end)
end
add("cooler", "uneven", function(e) run(e, 2.5, tapping(B, 7)) end)
add("cooler", "running out of time", function(e) run(e, 6) end)
for _, how in ipairs({ { "perfect", 180 }, { "seated", 200 }, { "crooked", 225 }, { "flood", 300 } }) do
    add("cooler", how[1], function(e) e:heave() e.angle = how[2] e:land() run(e, 0.9) end)
end
add("cooler", "dropped it", function(e) run(e, is("done"), nil, 12) run(e, 0.6) end)

add("printer", "ready", function(e) run(e, 0.4) end, true)
for want, name in ipairs({ "crank", "shake", "blow", "press" }) do
    add("printer", "error: " .. name, function(e) e.first = { want } run(e, is("error"), nil, 5) run(e, 0.3) end, true)
end
add("printer", "error, no microphone", function(e) e.first = { 3 } run(e, is("error"), nil, 5) run(e, 0.3) end)
add("printer", "losing patience", function(e)
    e.first = { 1 }
    run(e, function() return e.state == "error" and e.t > e.patience * 0.85 end)
end, true)
add("printer", "fixed", function(e) run(e, is("error"), nil, 5) e.pages = 9 e:fix() run(e, 0.25) end, true)
add("printer", "jammed, wrong action", function(e) e.first = { 1 } run(e, is("jammed"), tapping(A, 20)) run(e, 0.2) end, true)
add("printer", "jammed, too slow", function(e) run(e, is("jammed")) run(e, 0.2) end, true)
add("printer", "done", function(e) run(e, is("error"), nil, 5) e.pages = 24 e:finish() run(e, 1.5) end, true)
add("printer", "done badly", function(e) run(e, is("error"), nil, 5) e.pages = 4 e:finish() run(e, 1.5) end, true)

-- 12:00
for n = 1, 3 do
    local function toRound(e) while e.round < n do e:startRound() end end
    add("microwave", "round " .. n .. ", ready", function(e) toRound(e) run(e, 0.5) end)
    add("microwave", "round " .. n .. ", cooking", function(e) toRound(e) run(e, 2) end)
end
for n, name in ipairs({ "loose wire", "blackout" }) do
    add("microwave", name .. ", display off", function(e)
        while e.round <= n do e:startRound() end
        run(e, function() return not e:displayOn() end)
    end)
end
add("microwave", "nearly done", function(e) run(e, function() return e.left < 1 end) end)
add("microwave", "just in time", function(e) run(e, function() return e.left < 0.1 end) run(e, STEP, tapping(A, 2)) run(e, 0.4) end)
add("microwave", "too early", function(e) run(e, 2) run(e, STEP, tapping(A, 2)) run(e, 0.4) end)
add("microwave", "beeped", function(e) run(e, is("beeped")) run(e, 0.3) end)

add("soup", "ready", function(e) run(e, 0.4) end, true)
add("soup", "ready, no microphone", function(e) run(e, 0.4) end)
add("soup", "test blow", function(e) e.state, e.t = "testing", -999 e:update(0) end, true)
for n, course in ipairs({ "tomato", "noodles", "chili" }) do
    local function toCourse(e)
        e.clock = ({ 0, 10, 20 })[n]
        e.course = n - 1
        e:scoop()
    end
    add("soup", course, function(e) toCourse(e) run(e, is("blowing")) run(e, 0.2) end)
    add("soup", course .. ", blowing", function(e) toCourse(e) run(e, is("blowing")) run(e, n == 2 and 0.1 or 0.4, holding(B)) end)
    add("soup", course .. ", too hard", function(e)
        toCourse(e)
        run(e, function() return e.full < 0.7 end, holding(B))
    end)
end
for _, how in ipairs({ { "perfect", 0.1 }, { "a bit hot", 0.45 }, { "burned", 0.9 } }) do
    add("soup", "eating, " .. how[1], function(e) run(e, is("blowing")) run(e, 1.8) e.heat = how[2] e:eat() run(e, 0.3) end)
end
for n, mood in ipairs({ "frown", "napkin", "umbrella" }) do
    add("soup", "coworker: " .. mood, function(e)
        run(e, is("blowing"))
        run(e, function() return #e.splats > n * 2 end, function() pad.hold = B e.full = 1 end)
        e.spilled = ({ 0.5, 1.5, 3 })[n]
        run(e, 0.6)
    end)
end
add("soup", "done, nothing spilled", function(e) run(e, is("blowing")) e.eaten, e.spoons = 9, 9 e:finish() run(e, 0.3) end)
add("soup", "done badly", function(e) run(e, is("blowing")) e.eaten, e.spilled = 1, 3 e:finish() run(e, 0.5) end)

-- 1:00
add("pencil", "ready", function(e) run(e, 0.5) end)
add("pencil", "sharpening", function(e) run(e, 2, cranking(6)) end)
add("pencil", "nearly sharp", function(e) run(e, 3.1) e.progress = 0.75 run(e, 0.3, cranking(3)) end)
add("pencil", "too fast", function(e) run(e, 3.1) run(e, function() return e.stress > 0.5 end, cranking(25)) end)
add("pencil", "snapped", function(e) run(e, is("snapped"), cranking(40)) run(e, 0.25) end)
add("pencil", "next pencil", function(e) run(e, 2, cranking(6)) e:nextPencil() run(e, 0.15) end)
add("pencil", "a desk full", function(e) run(e, 3.1) e.count = 12 run(e, 1, cranking(6)) end)
add("pencil", "time's up", function(e) run(e, 2) e.count = 9 e:finish() run(e, 0.5) end)

local STAMPS <const> = { A, B, LEFT, RIGHT }
local function clerk(e) -- stamps everything on the beat, except DO NOT STAMP
    for i = e.next, #e.notes do
        local note = e.notes[i]
        if not note.done then
            if (e.now or 0) + STEP >= note.time and note.button <= 4 then pad.press = STAMPS[note.button] end
            if note.button <= 4 then return end
        end
    end
end
for n, section in ipairs({ "Monday", "Deadline", "Friday" }) do
    add("stamp", section .. " starts", function(e) run(e, function() return (e.now or 0) > e.tempo[n].time + 1 end, clerk) end)
    add("stamp", section, function(e) run(e, function() return (e.now or 0) > e.tempo[n].time + 5 end, clerk) end)
end
add("stamp", "do not stamp", function(e)
    local no
    for _, note in ipairs(e.notes) do no = no or note.button == 5 and note end
    if not no then -- none this time, so make one
        no = e.notes[12]
        no.button = 5
    end
    run(e, function() return (e.now or 0) > no.time - 0.5 end, clerk)
end)
add("stamp", "crooked", function(e)
    run(e, function() return (e.now or 0) > e.notes[3].time + 0.07 end)
    pad.press = STAMPS[e.notes[3].button]
    step(e)
    run(e, 0.15)
end)
add("stamp", "wrong stamp", function(e)
    run(e, function() return (e.now or 0) > e.notes[3].time end)
    pad.press = e.notes[3].button == 1 and B or A
    step(e)
    run(e, 0.15)
end)
add("stamp", "the band nods off", function(e) run(e, 9) end)
add("stamp", "done", function(e) run(e, function() return e.ending and e.ending > 0.5 end, clerk) end)
add("stamp", "done badly", function(e) run(e, function() return e.ending and e.ending > 0.5 end) end)

-- 2:00
local function pilot(e) if e.state == "flying" then pad.crank = clamp((e.nose - 5) / 0.35, -3, 3) end end
add("plane", "ready", function(e) run(e, 0.5) end)
add("plane", "just thrown", function(e) e:launch(1) run(e, 0.2) end)
add("plane", "flying", function(e) e:launch(1) run(e, 1.5, pilot) end)
add("plane", "over a vent", function(e) e:launch(1) run(e, function() return e.lifting end, pilot, 20) end)
add("plane", "stalled", function(e) e:launch(1) run(e, 0.6) run(e, function() return e.stalled and e.t > 0.8 end, cranking(-6), 10) end)
add("plane", "landed", function(e) e:launch(0.4) run(e, is("landed"), pilot) run(e, 0.4) end)
add("plane", "landed, not your best", function(e) e.best = 999 e:launch(0.4) run(e, is("landed"), pilot) run(e, 0.4) end)

local function toShot(e, n) while e.shot < n do e.results[e.shot] = 2 e:nextShot() end end
for n = 1, 5 do
    add("ball", "shot " .. n .. ", ready", function(e) toShot(e, n) run(e, 0.6) end)
end
add("ball", "from the back", function(e) run(e, 2.4, holding(LEFT)) end)
add("ball", "charging", function(e) run(e, is("charging"), tapping(A, 20)) run(e, 0.4, holding(A)) end)
add("ball", "flying", function(e) e.t, e.phase = 1, 0 e:shoot() run(e, 0.25) end)
add("ball", "in the air", function(e) e.t, e.phase = 1, 0 e:shoot() run(e, 0.6) end)
add("ball", "blocker crouches", function(e) toShot(e, 3) run(e, 2.4) e.jumpIn = 0.25 run(e, STEP) end)
add("ball", "blocker jumps", function(e) toShot(e, 3) run(e, 2.4) e.jumpIn = -0.3 run(e, STEP) end)
add("ball", "running out of time", function(e) run(e, function() return e.t > 8 end) end)
add("ball", "too slow", function(e) run(e, is("done")) run(e, 0.3) end)
add("ball", "in, on a streak", function(e)
    toShot(e, 4)
    e.streak, e.inside = 2, true
    e.bx, e.by, e.vx, e.vy = 336, 190, 0, 0
    e:finish(3, { "+%d" })
    run(e, 0.3)
end)
for _, how in ipairs({ { "too short", "short" }, { "too long", "long" }, { "off the rim", "rimOut" }, { "blocked", "blocked" } }) do
    add("ball", how[1], function(e)
        toShot(e, 3)
        e.litter = { { 210, 1 }, { 372, 2 } }
        e.bx, e.by, e.vx, e.vy, e.landed = how[2] == "long" and 370 or 260, 200, 0, 0, true
        e:finish(0, Strings.ball[how[2]])
        run(e, 0.5)
    end)
end

-- 3:00
local function page(e, kind, picture, name) e.pages[1] = { kind = kind, picture = picture, name = name } end
add("shredder", "ready", function(e) run(e, 1) end)
add("shredder", "shredding", function(e) run(e, 3) page(e, "junk", nil, e.pages[1].name) run(e, 0.25, cranking(6)) end)
for i in ipairs(Strings.shredder.keep) do
    local name = table.concat(Strings.shredder.keep[i], " "):lower()
    add("shredder", "keep: " .. name, function(e) run(e, 3) page(e, "keep", i, Strings.shredder.keep[i]) run(e, STEP) end)
    add("shredder", "chewing: " .. name, function(e)
        run(e, 3)
        page(e, "keep", i, Strings.shredder.keep[i])
        run(e, function() return e.eaten > 40 end, cranking(6))
    end)
    if Strings.shredder.tricks[i] then
        add("shredder", "trick: " .. table.concat(Strings.shredder.tricks[i], " "):lower(), function(e)
            run(e, 3)
            page(e, "trick", i, Strings.shredder.tricks[i])
            run(e, STEP)
        end)
    end
end
for _, bite in ipairs({ 6, 45 }) do
    add("shredder", bite == 6 and "saved, spotless" or "saved, chewed", function(e)
        run(e, 3)
        page(e, "keep", 1, Strings.shredder.keep[1])
        run(e, function() return e.eaten >= bite end, cranking(6))
        run(e, function() return e.flying end, cranking(-12))
        run(e, 0.2)
    end)
end
add("shredder", "too late", function(e)
    run(e, 3)
    page(e, "keep", 1, Strings.shredder.keep[1])
    run(e, function() return e.pages[1].gone end, cranking(6))
end)
add("shredder", "lookalikes warning", function(e) run(e, 3) e.warned = 1.8 run(e, 0.1) end)
add("shredder", "got your tie", function(e) run(e, 3) e.tie = 30 run(e, 0.1) end)
add("shredder", "choked", function(e) run(e, 3) e.tie = 55 run(e, is("choked"), cranking(6)) run(e, 0.3) end)
add("shredder", "done", function(e) run(e, 3) e.junk, e.saved, e.bonus = 26, 8, 16 e:finish() run(e, 0.5) end)
add("shredder", "done badly", function(e) run(e, 3) e:finish() run(e, 0.5) end)

for _, at in ipairs({ { "stomp", 0.3 }, { "salt", 1.7 }, { "face-off", 2.8 } }) do
    add("vending", at[1], function(e) run(e, at[2]) end)
end
local function sumo(e, lean, seconds)
    run(e, 0.6)
    e.state, e.t, e.kickIn = "sumo", 1, 5
    e.lean = lean * e.edge
    run(e, seconds or STEP)
end
add("vending", "standing", function(e) sumo(e, 0) end)
add("vending", "shoving", function(e) sumo(e, 0) run(e, STEP, tapping(RIGHT, 5)) run(e, 0.12) end)
add("vending", "leaning left", function(e) sumo(e, -0.6) end)
add("vending", "leaning right", function(e) sumo(e, 0.6) end)
add("vending", "about to tip", function(e) sumo(e, 0.97) end)
add("vending", "bracing", function(e) sumo(e, 0.97) run(e, 0.1, holding(playdate.kButtonDown)) end)
add("vending", "humming", function(e) sumo(e, 0) e.kickIn = 0.6 run(e, STEP) end)
add("vending", "kicks", function(e) sumo(e, 0) e.kickIn = 0.01 run(e, 0.1) end)
add("vending", "snacks", function(e)
    sumo(e, 0)
    e.count, e.worth = 7, 9
    for i = 1, 7 do e.drops[i] = { kind = (i - 1) % 3 + 1, t = i > 4 and (8 - i) * 0.15 or 5, slot = i, from = e:place(39, 22) } end
    run(e, STEP)
end)
add("vending", "tipping over", function(e) sumo(e, 1.2) e:finish(true) run(e, 0.3) end)
add("vending", "tipped over", function(e) sumo(e, 1.2) e:finish(true) run(e, 1.8) end)
add("vending", "time's up", function(e) sumo(e, 0) e.count, e.worth = 7, 9 e:finish(false) run(e, 0.6) end)

-- 4:00
add("chair", "ready", function(e) pad.at = 90 run(e, 0.3) end)
for n, floor in ipairs({ "tiles", "carpet", "wet floor", "ramp" }) do
    local function toFloor(e, further)
        pad.at = 90
        e.state, e.t, e.floor = "rolling", 1, math.max(1, n - 1)
        e.x, e.vx = (n - 1) * 850 + further, 60
        for i = #e.things, 1, -1 do -- clear the way
            if math.abs(e.things[i].x - e.x) < 60 then table.remove(e.things, i) end
        end
        run(e, 0.1)
    end
    add("chair", floor .. " starts", function(e) toFloor(e, 5) end)
    add("chair", floor, function(e) toFloor(e, 420) e.floorTime = nil end)
end
add("chair", "kicking", function(e) pad.at = 90 e.state = "rolling" e:kick() run(e, 0.1) end)
for kind, thing in ipairs({ "plant", "copier", "boxes", "coworker", "boss" }) do
    add("chair", "hit: " .. thing, function(e)
        pad.at, e.state, e.x = 90, "rolling", 100
        local it = { kind = kind, x = 146, y = e.y }
        e.things = { it }
        e:hit(it, -1, 0)
        run(e, 0.15)
    end)
end
add("chair", "made it", function(e) pad.at = 90 e.x, e.vx, e.clock = 3400, 200, 22 e:finish(true) run(e, 0.5) end)
add("chair", "too late", function(e) pad.at = 90 e.x, e.clock = 2300, 40 e:finish(false) run(e, 0.5) end)

for n = 1, 2 do
    add("elevator", "run " .. n .. ", ready", function(e)
        if n == 2 then
            e.results[1], e.best = 640, 640
            e:startRun()
        end
        run(e, 0.5)
    end)
end
local function runner(e, n) -- taps A, and jumps the signs
    pad.press = n % 6 == 1 and A or nil
    for _, s in ipairs(e.signs) do
        if not e.air and s > e.x and s - e.x < e.speed * 0.27 then pad.press = B end
    end
end
add("elevator", "running", function(e) run(e, function() return e.x > 4 end, runner) end)
add("elevator", "jumping", function(e) run(e, function() return e.air and e.air > 0.25 end, runner) end)
add("elevator", "tripping", function(e) run(e, function() return e.trip end, tapping(A, 6)) run(e, 0.15) end)
add("elevator", "dive now", function(e) run(e, function() return e.x > 40 end, runner) end)
local function toLine(e) run(e, function() return e.x > 41.8 end, runner) end
add("elevator", "diving", function(e) toLine(e) run(e, STEP, tapping(B, 5)) run(e, 0.15) end)
add("elevator", "hit the doorframe", function(e) toLine(e) run(e, is("stumbling"), tapping(A, 6)) run(e, 0.15) end)
add("elevator", "made it", function(e) toLine(e) run(e, STEP, tapping(B, 5)) run(e, is("over")) run(e, 0.3) end)
add("elevator", "missed it", function(e) run(e, 3, runner) run(e, is("over")) run(e, 0.6) end)

-- 5:00
local function toThing(e, n)
    e.t, e.which = 2, n - 1
    e:nextThing()
end
add("home", "ready", function(e) run(e, 0.5) end)
for n, thing in ipairs(THINGS) do
    add("home", thing .. ", rattling", function(e) toThing(e, n) run(e, 0.3) end)
    add("home", thing .. ", in the air", function(e) toThing(e, n) run(e, is("flying")) run(e, function() return e.t > e.lands - 1.4 end) end)
    add("home", thing .. ", about to land", function(e) toThing(e, n) run(e, is("flying")) run(e, function() return e.t > e.lands - 0.2 end) end)
    for _, caught in ipairs({ true, false }) do
        add("home", thing .. (caught and ", caught" or ", missed"), function(e)
            toThing(e, n)
            run(e, is("flying"))
            e.x = caught and e.landX or e.landX + (e.landX > 200 and -90 or 90)
            e:land()
            run(e, 0.3)
        end)
    end
end
add("home", "under the coat", function(e)
    toThing(e, 2)
    run(e, is("flying"))
    e.x = e.landX + (e.landX > 200 and -45 or 45)
    e:land()
    run(e, 0.5)
end)
for outfit = 0, 7 do
    local wearing, words = {}, {}
    for n, thing in ipairs(THINGS) do
        if outfit >> (n - 1) & 1 == 1 then
            wearing[n] = true
            words[#words + 1] = thing
        end
    end
    add("home", "leaving with " .. (#words > 0 and table.concat(words, ", ") or "nothing"), function(e)
        e.x, e.which = 300, 3
        for n in pairs(wearing) do e.wearing[n], e.caught, e.points = true, e.caught + 1, e.points + 300 end
        e:leave()
        run(e, 1.1)
    end)
end

-- The list of screens ---------------------------------------------------

local screens = {} -- { group, name, make = function that returns the scene, mic }
local function screen(group, name, make, mic)
    screens[#screens + 1] = { group = group, name = name, make = make, mic = mic }
end

local function shift(total, finished)
    Save.today = { day = 20270104, scores = {}, started = finished, total = total }
    for i = 1, finished do Save.today.scores[i] = 700 end
    Save.bestShift = total or 0
end

local function fullDay(score)
    Game.mode, Game.day, Game.scores = "daily", Schedule.pick(Rng.new(5)), {}
    for i, entry in ipairs(Game.day) do Game.scores[i] = { name = entry.class.name, score = score } end
end

local function list()
    screens = {}
    screen("Menu", "new day", function() return TitleScene.new(1) end)
    screen("Menu", "partway through", function() shift(nil, 4) return TitleScene.new(1) end)
    screen("Menu", "done for today", function() shift(6300, 9) return TitleScene.new(1) end)
    screen("Menu", "arcade", function() return TitleScene.new(2) end)
    screen("Menu", "scoreboard", function() return TitleScene.new(3) end)

    for i, event in ipairs(Schedule.built()) do
        screen("Arcade", event.class.name, function()
            -- One of each grade, then one not played yet
            for n, e in ipairs(Schedule.built()) do Save.events[e.class.id] = ({ 1000, 720, 510, 90 })[n % 5] end
            return ArcadeScene.new(Schedule.built()[i].class)
        end)
    end

    for hour = 1, #Schedule.slots do
        local now = Schedule.slots[hour].hour
        screen("Clock", now .. ":00", function()
            local c = ClockScene.new(hour > 1 and Schedule.slots[hour - 1].hour or 8.5, now, function() ended = true end)
            run(c, 1.2)
            return c
        end)
    end

    for _, event in ipairs(Schedule.built()) do
        local class = event.class
        local function intro(seen, docked)
            return function()
                Save.seen[class.id], pad.docked = seen, docked
                local s = IntroScene.new(event)
                run(s, 0.6)
                return s
            end
        end
        screen(class.name, "how to play", intro(false, false))
        screen(class.name, "short intro", intro(true, false))
        if class.crank then screen(class.name, "crank is folded away", intro(false, true)) end
        for _, m in ipairs(moments[class.id] or {}) do
            screen(class.name, m.name, function()
                local e = class.new(Rng.new(7))
                m.get(e)
                return e
            end, m.mic)
        end
    end

    for _, c in ipairs({ { 930, "arcade", true }, { 720, "arcade" }, { 480, "arcade" }, { 120, "arcade" }, { 930, "daily", true }, { 120, "daily" } }) do
        screen("Result card", (c[2] == "daily" and "today's shift, " or "arcade, ") .. c[1], function()
            Game.mode = c[2]
            local e = Schedule.classes.hat.new(Rng.new(7))
            run(e, 0.2)
            local s = ScoreScene.new(e, c[1], Strings.hat.noteAll, c[3])
            run(s, 0.8)
            return s
        end)
    end

    for i, name in ipairs({ "gold", "silver", "bronze", "mug" }) do
        screen("Five o'clock", name, function()
            fullDay(({ 940, 720, 510, 120 })[i])
            shift(nil, 9)
            Save.bestShift = i == 1 and 0 or 9000
            local s = ResultsScene.new()
            run(s, 1)
            return s
        end)
    end

    local function board(state, scores, total)
        return function()
            if total then shift(total, 9) end
            Online.state, Online.scores = state, scores
            return TodayScene.new()
        end
    end
    local players = {}
    for i = 1, 10 do players[i] = { rank = i, player = ("player%d"):format(i), value = 9000 - i * 210 } end
    players[11] = { rank = 1234, player = "MMMMMMMMMMMMMMMMMMMM", value = 5310 } -- the longest name allowed
    screen("Scoreboard", "not played yet", board("ready", { players[1], players[2] }))
    screen("Scoreboard", "loading", board("loading", {}, 5310))
    screen("Scoreboard", "offline", board("failed", {}, 5310))
    screen("Scoreboard", "nobody yet", board("ready", {}, 5310))
    screen("Scoreboard", "full", board("ready", players, 5310))
    for back = 1, 4 do
        screen("Scoreboard", "past shift " .. back, function()
            for i = 1, 4 do
                fullDay(({ 940, 720, 510, 120 })[5 - i])
                local events, scores = {}, {}
                for n, entry in ipairs(Game.day) do events[n], scores[n] = entry.class.id, Game.scores[n].score end
                History[i] = { day = 20270100 + i, total = Game.total(), scores = scores, events = events, rank = i > 2 and 30 - i * 7 or nil }
            end
            local s = TodayScene.new()
            s.back = back
            return s
        end)
    end

    for _, fed in ipairs({ 0, 0.5, 1 }) do
        screen("Reset scores", fed == 0 and "ready" or fed == 1 and "gone" or "shredding", function()
            local s = ResetScene.new()
            s.fed, s.gone = fed, fed == 1
            return s
        end)
    end
end

-- The gallery itself ----------------------------------------------------

Gallery = { unreached = false } -- unreached: this screen couldn't be shown as planned
Gallery.__index = Gallery

local lastSeen = 1

function Gallery.new()
    list()
    local self = setmetatable({ held = 0 }, Gallery)
    self:show(math.min(lastSeen, #screens))
    return self
end

function Gallery.count() return #screens end

function Gallery:name()
    local s = screens[self.at]
    return string.format("%d/%d %s: %s", self.at, #screens, s.group, s.name)
end

function Gallery:make()
    newWorld()
    Gallery.unreached, self.age = false, 0
    local s = screens[self.at]
    swap()
    Mic.on = s.mic or false
    self.scene = s.make()
    swap()
end

function Gallery:show(at)
    self.at, self.moving, self.label = (at - 1) % #screens + 1, false, LABEL_TIME
    lastSeen = self.at
    self:make()
end

-- To the first screen of the next group, or back to the start of this one and
-- then the one before
function Gallery:jump(way)
    local at = self.at
    local function starts(i) return i == 1 or screens[i].group ~= screens[i - 1].group end
    repeat at = (at - 1 + way) % #screens + 1 until starts(at)
    self:show(at)
end

function Gallery:update(dt)
    self.label = self.label - dt
    local way = playdate.buttonIsPressed(RIGHT) and 1 or playdate.buttonIsPressed(LEFT) and -1 or 0
    self.held = way ~= 0 and self.held + dt or 0
    if playdate.buttonJustPressed(B) then
        Game.title()
        return
    elseif playdate.buttonJustPressed(A) then
        self.moving = not self.moving
    elseif playdate.buttonJustPressed(playdate.kButtonDown) then
        self:jump(1)
    elseif playdate.buttonJustPressed(playdate.kButtonUp) then
        self:jump(-1)
    elseif playdate.buttonJustPressed(RIGHT) or playdate.buttonJustPressed(LEFT) then
        self:show(self.at + (playdate.buttonJustPressed(RIGHT) and 1 or -1))
    elseif self.held > WAIT then
        self.held = self.held - REPEAT
        self:show(self.at + way)
    end
    if self.moving then
        self.age = self.age + dt
        swap()
        letGo()
        step(self.scene)
        swap()
        if ended or self.age > REPLAY then self:make() end
    end
end

function Gallery:draw()
    swap()
    self.scene:draw()
    swap()
    if self.label > 0 then
        gfx.setColor(gfx.kColorWhite)
        gfx.fillRect(0, 220, 400, 20)
        gfx.setColor(gfx.kColorBlack)
        gfx.fillRect(0, 219, 400, 1)
        text(Fonts.small, self:name(), 200, 222, "center")
    end
end
