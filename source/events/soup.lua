-- HOT SOUP: blow into the microphone to cool each spoonful, and eat it once it
-- stops steaming. Blow too hard and it splatters a coworker. Three courses:
-- tomato, noodles that fly off easily, and chili that heats up again.
-- Holding B blows too, for anyone who can't or won't.
local gfx <const> = playdate.graphics
local mic <const> = playdate.sound.micinput
local S <const> = Strings.soup

Soup = {
    name = S.name,
    help = S.help,
}
Soup.__index = Soup

local background = gfx.image.new("images/soup-room")
local you = gfx.imagetable.new("images/soup-hero") -- calm, straining, cheering, shocked, blowing
local coworker = gfx.imagetable.new("images/soup-coworker") -- smiling, unimpressed, napkin, fed up
local umbrella = gfx.image.new("images/soup-umbrella")
local spoon = gfx.image.new("images/soup-spoon")
local bowl = gfx.image.new("images/soup-bowl")

-- Tuning --------------------------------------------------------------
-- breath is how hard you're blowing: 0 is not at all, 1 is as hard as the soup
-- can take. Past 1 it splatters.
local tooHard = 0.3              -- mic level above the room's noise that counts as 1. The test blow changes it
local TEST_TIME <const> = 0.6    -- seconds of blowing the test needs
local TEST_WAIT <const> = 5      -- give up on the test after this
local TEST_HEARD <const> = 0.05  -- louder than the room by this much counts as blowing
local HEADROOM <const> = 1.25    -- the limit is this many times your test blow
local LIMITS = { 0.08, 0.8 }     -- but never outside these
local NOISE <const> = 0.02       -- ignore anything this close to the room's noise
local SMOOTH <const> = 12        -- how fast breath follows the mic; lower is steadier but slower
local DEAF <const> = 0.35        -- ignore the mic this long after a sound, so the game can't hear itself
local HOLD_START <const>, HOLD_GROWS <const> = 0.5, 0.55 -- holding B: strength at first, and gained each second
local TIME <const> = 30
local FULL_MARKS <const> = 9     -- this many full spoonfuls is worth 1000
-- at: seconds in. limit: how hard you can blow, against 1 for tomato. heat: how
-- hot a spoonful starts, least and most. reheat: gained each second you don't blow.
local COURSES = {
    { at = 0, limit = 1, heat = { 0.75, 1.0 }, reheat = 0 },      -- tomato
    { at = 9, limit = 0.5,  heat = { 0.8, 1.1 }, reheat = 0 },    -- noodles
    { at = 19, limit = 1, heat = { 1.0, 1.3 }, reheat = 0.25 },   -- chili
}
local REHEAT_WAIT <const> = 0.3  -- time to breathe in before it starts to reheat
local MOODS = { 0.25, 1.2, 2.5 } -- spoonfuls spilled before the coworker frowns, gets a napkin, gets an umbrella
local COOL <const> = 0.45        -- heat lost each second at breath 1
local COOL_ALONE <const> = 0.02  -- and without blowing
local READY <const> = 0.3        -- cool enough: no steam left
local LENIENT <const> = 0.05     -- but this much hotter still counts
local BURN <const> = 0.55        -- hotter than this and you burn your mouth
local SPILL <const> = 1.3        -- how fast soup flies off past breath 1
local SCOOP_TIME <const>, EAT_TIME <const> = 0.5, 0.45
local HOT_TIME <const>, BURN_TIME <const> = 0.9, 1.7 -- longer, if it was too hot
local HOT_WORTH <const> = 0.5    -- of a spoonful
------------------------------------------------------------------------

local TABLE <const> = 192
local SPOON_X <const>, SPOON_Y <const> = 196, 122
local MOUTH_X <const>, MOUTH_Y <const> = 84, 118
local UMBRELLA_X <const> = 262
local listening, asked, tested = false, false, false

function Soup.stopListening()
    if listening then mic.stopListening() end
    listening = false
end

function Soup.new(rng)
    return setmetatable({
        rng = rng, state = "ready", t = 0, clock = 0, breath = 0, level = 0, room = 1, held = 0, deaf = 0,
        heat = 1, full = 1, eaten = 0, spoons = 0, burns = 0, spilled = 0, drops = {}, splats = {}, dropTime = 0,
        course = 0, still = 0, tested = 0, testSum = 0,
    }, Soup)
end

function Soup:listen()
    if not asked then
        asked = true
        mic.requestAccess(S.reason) -- stops here while the Playdate asks, the first time
    end
    listening = mic.startListening() and true or false
end

function Soup:sound(name)
    Sfx.play(name)
    self.deaf = DEAF
end

function Soup:say(words, seconds)
    self.says, self.sayTime = words, seconds or 0.9
end

function Soup:scoop()
    self.state, self.t = "scooping", 0
    local next = COURSES[self.course + 1]
    if next and self.clock >= next.at then
        self.course = self.course + 1
        self:say(S.courses[self.course], 1.8)
    end
    local heat = COURSES[self.course].heat
    self.heat, self.full, self.still = self.rng:range(heat[1], heat[2]), 1, 0
    self.startHeat = self.heat
    Sfx.play("soupScoop")
end

function Soup:measureBreath(dt)
    self.deaf = math.max(0, self.deaf - dt)
    self.level = listening and mic.getLevel() or 0
    local target = 0
    if self.state == "ready" then
        self.steady = (self.steady or self.level) + (self.level - (self.steady or self.level)) * 0.1
        if self.t > 0.3 then self.room = math.min(self.room, self.steady) end
    elseif listening and self.deaf == 0 then
        target = math.max(0, self.level - self.room - NOISE) / tooHard
    end
    if playdate.buttonIsPressed(playdate.kButtonB) then
        self.held = self.held + dt
        target = math.max(target, HOLD_START + HOLD_GROWS * self.held)
    else
        self.held = 0
    end
    if self.course > 0 then target = target / COURSES[self.course].limit end
    self.breath = self.breath + (target - self.breath) * math.min(1, SMOOTH * dt)
end

-- Everyone blows differently, so the first round of the day starts with a test
function Soup:testBlow(dt)
    local loud = self.level - self.room
    if loud > TEST_HEARD then
        self.tested, self.testSum = self.tested + dt, self.testSum + loud * dt
    end
    if self.tested >= TEST_TIME then
        tooHard = clamp((self.testSum / self.tested - NOISE) * HEADROOM, LIMITS[1], LIMITS[2])
    elseif self.t < TEST_WAIT and not playdate.buttonIsPressed(playdate.kButtonB) then
        return
    end
    tested = true
    self:scoop()
end

function Soup:blow(dt)
    local course = COURSES[self.course]
    self.heat = math.max(0, self.heat - (COOL * math.min(1, self.breath) + COOL_ALONE) * dt)
    self.still = self.breath < 0.15 and self.still + dt or 0
    if self.still > REHEAT_WAIT then
        self.heat = math.min(self.startHeat, self.heat + course.reheat * dt)
    end
    if self.breath <= 1 then return end
    local lost = math.min(self.full, math.min(1.5, self.breath - 1) * SPILL * dt)
    self.full, self.spilled = self.full - lost, self.spilled + lost
    self.dropTime = self.dropTime - dt
    if self.dropTime <= 0 then
        self.dropTime = 0.05
        self.drops[#self.drops + 1] = { x = SPOON_X + 30, y = SPOON_Y - 6, vx = 260 + math.random(120), vy = -90 - math.random(110) }
    end
    if self.full <= 0.1 then
        self:say(S.empty)
        self:sound("soupSplat")
        self:scoop()
    end
end

function Soup:eat()
    self.state, self.t = "eating", 0
    if self.heat > BURN then
        self.wait, self.burns = BURN_TIME, self.burns + 1
        self:say(S.burned[math.random(#S.burned)], BURN_TIME)
        self:sound("soupBurn")
    elseif self.heat > READY + LENIENT then
        self.wait, self.eaten, self.spoons = HOT_TIME, self.eaten + self.full * HOT_WORTH, self.spoons + 1
        self:say(S.hot, HOT_TIME)
        self:sound("soupHot")
    else
        self.wait, self.eaten, self.spoons = EAT_TIME, self.eaten + self.full, self.spoons + 1
        if self.full > 0.95 then self:say(S.perfect, 0.7) end
        self:sound("soupSlurp")
    end
end

function Soup:finish()
    Soup.stopListening()
    self.state, self.t, self.sayTime, self.breath = "done", 0, nil, 0
    self.points = round(math.min(1000, 1000 * self.eaten / FULL_MARKS))
    self.message = string.format(self.points >= 400 and S.done or S.doneBadly, self.points)
    Sfx.play(self.points >= 400 and "soupDone" or "soupDoneBadly")
end

-- 1 smiling, 2 unimpressed, 3 napkin, 4 umbrella
function Soup:mood()
    for i = #MOODS, 1, -1 do
        if self.spilled >= MOODS[i] then return i + 1 end
    end
    return 1
end

function Soup:moveDrops(dt)
    for i = #self.drops, 1, -1 do
        local d = self.drops[i]
        d.x, d.y, d.vy = d.x + d.vx * dt, d.y + d.vy * dt, d.vy + 420 * dt
        if self:mood() == 4 and d.vx > 0 and d.x > UMBRELLA_X and d.x < UMBRELLA_X + 20 then
            d.vx = -d.vx * 0.4 -- and straight back at you
        elseif d.x > 322 + d.y % 30 or d.y > TABLE then
            table.remove(self.drops, i)
            if d.y < TABLE and #self.splats < 40 then
                self.splats[#self.splats + 1] = { x = round(d.x), y = round(d.y), r = math.random(2, 5) }
            end
        end
    end
end

function Soup:update(dt)
    if not self.started then
        self.started = true
        self:listen()
        return
    end
    self.t = self.t + dt
    if self.sayTime then
        self.sayTime = self.sayTime - dt
        if self.sayTime <= 0 then self.sayTime = nil end
    end
    self:moveDrops(dt)
    if self.state == "done" then
        if self.t > 2.2 or (self.t > 0.7 and playdate.buttonJustPressed(playdate.kButtonA)) then
            Game.eventDone(Soup, self.points, string.format(S.note, self.spoons))
        end
        return
    end

    self:measureBreath(dt)
    if self.state == "ready" then
        if self.t > 1.2 then
            if listening and not tested then self.state, self.t = "testing", 0 else self:scoop() end
        end
        return
    end
    if self.state == "testing" then
        self:testBlow(dt)
        return
    end
    self.clock = self.clock + dt
    if self.state == "scooping" then
        if self.t > SCOOP_TIME then self.state, self.t = "blowing", 0 end
    elseif self.state == "blowing" then
        self:blow(dt)
        if self.state == "blowing" and playdate.buttonJustPressed(playdate.kButtonA) then self:eat() end
    elseif self.t > self.wait then
        self:scoop()
    end
    if self.clock >= TIME then self:finish() end
end

function Soup:drawSpoon()
    local x, y, full = SPOON_X, SPOON_Y, self.full
    if self.state == "scooping" then
        y = y + round((1 - clamp(self.t / SCOOP_TIME, 0, 1)) * 60)
    elseif self.state == "eating" then
        local there = clamp(self.t / 0.15, 0, 1)
        x, y = x + round((MOUTH_X + 34 - x) * there), y + round((MOUTH_Y - y) * there)
        if there == 1 then full = 0 end
    end
    -- It trembles more the closer you are to blowing it off the spoon
    local wild = self.state == "blowing" and clamp(self.breath, 0, 1.4) or 0
    if self.state == "testing" then
        full, wild = 1, clamp((self.level - self.room) / tooHard, 0, 1)
    end
    spoon:draw(x - 48, y - 4)
    if full > 0 then
        for i = 0, 9 do -- soup, heaped up, with waves running away from you
            local sx = x - 40 + i * 8
            local h = round(14 * full * math.sqrt(math.max(0, 1 - ((i - 4.5) / 5) ^ 2)) + 2 + wild * 4 * math.sin(self.t * 26 - i * 1.3))
            if h > 0 then
                gfx.setColor(gfx.kColorBlack)
                gfx.fillRect(sx, y - h - 2, 8, h + 2)
                if self.course ~= 3 then
                    gfx.setPattern(self.course == 2 and Pattern.light or Pattern.mid)
                    gfx.fillRect(sx, y - h, 8, h)
                end
                if self.course == 2 and i % 2 == 0 then -- noodles dangling over the edge
                    gfx.setColor(gfx.kColorBlack)
                    gfx.setLineWidth(3)
                    local swing = round(wild * 7 + 2 * math.sin(self.t * 9 + i))
                    gfx.drawLine(sx + 4, y - h, sx + 4, y + 10)
                    gfx.drawLine(sx + 4, y + 10, sx + 4 + swing, y + 22 + i % 3 * 3)
                    gfx.setLineWidth(1)
                elseif self.course == 3 and h > 7 then -- beans
                    gfx.setColor(gfx.kColorWhite)
                    gfx.fillCircleAtPoint(sx + 4, y - h + 4, 2)
                end
            end
        end
    end
    -- Steam: fewer wisps as it cools, none when it's ready. Your breath bends it
    if full > 0 and self.heat > READY then
        local wisps = math.ceil(5 * (self.heat - READY) / (1 - READY))
        gfx.setColor(gfx.kColorBlack)
        gfx.setLineWidth(3)
        for i = 1, math.min(6, wisps) do
            local px, py = x + (i - (math.min(6, wisps) + 1) / 2) * 14, y - 22
            for j = 1, 5 do
                local nx = px + math.sin(self.t * 5 + j * 1.4 + i) * 4 + math.min(1.3, self.breath) * 4 * j
                gfx.drawLine(round(px), round(py), round(nx), round(py - 9))
                px, py = nx, py - 9
            end
        end
        gfx.setLineWidth(1)
    end
end

function Soup:draw()
    background:draw(0, 0)

    -- The coworker, wearing whatever you've blown at them. Never spill a drop
    -- and you get a nod at the end
    local mood, nod = self:mood(), 0
    if self.state == "done" and self.spilled == 0 and self.spoons > 0 and self.t < 1.6 then
        nod = round(4 * math.abs(math.sin(self.t * 5)))
    end
    gfx.setClipRect(0, 0, 400, TABLE)
    coworker:getImage(mood):draw(294, 44 + nod)
    gfx.setColor(gfx.kColorBlack)
    for _, s in ipairs(self.splats) do gfx.fillCircleAtPoint(s.x, s.y, s.r) end
    if mood == 4 then umbrella:draw(UMBRELLA_X - 4, 62) end

    local pose = 1
    if self.state == "done" then pose = self.points >= 400 and 3 or 4
    elseif self.state == "eating" then pose = self.wait == EAT_TIME and 3 or (self.wait == BURN_TIME and 4 or 2)
    elseif self.breath > 0.15 and self.state ~= "ready" then pose = 5 end
    local shake = self.state == "eating" and self.wait == BURN_TIME and math.floor(self.t * 30) % 2 * 4 - 2 or 0
    you:getImage(pose):draw(24 + shake, 56)
    gfx.clearClipRect()
    bowl:draw(SPOON_X - 64, TABLE - 22)

    if self.state == "done" then
        banner(self.message, 200, 8)
    elseif self.state ~= "ready" then
        self:drawSpoon()
    end

    -- Your breath, longer and thicker the harder you blow
    if self.state == "blowing" and self.breath > 0.1 then
        local strength = math.min(1.5, self.breath)
        gfx.setColor(gfx.kColorBlack)
        gfx.setLineWidth(strength > 1 and 4 or 2)
        for i = -1, 1 do
            local from = MOUTH_X + 24 + round(self.t * 300 + i * 17) % 20
            gfx.drawLine(from, MOUTH_Y + i * 7, from + round(16 + strength * 30), MOUTH_Y + i * 10)
        end
        gfx.setLineWidth(1)
    end
    gfx.setColor(gfx.kColorBlack)
    for _, d in ipairs(self.drops) do gfx.fillCircleAtPoint(round(d.x), round(d.y), 3) end

    text(Fonts.big, string.format(S.count, self.spoons), 10, 6)
    panel(334, 6, 60, 27, 5)
    text(Fonts.body, string.format(S.timer, math.max(0, TIME - self.clock)), 364, 10, "center")
    if self.state == "ready" then
        banner(listening and S.ready or S.noMic, 200, 8)
    elseif self.state == "testing" then
        banner(S.test, 200, 8)
    elseif self.state ~= "done" then
        if self.breath > 1 and self.state == "blowing" then banner(S.tooHard, 200, 8)
        elseif self.sayTime then banner(self.says, 200, 8) end
    end
end

Schedule.register("soup", Soup)
