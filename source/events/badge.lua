-- BADGE SWIPE: a finicky card reader, and a coworker telling you how to work
-- it. "You gotta go faster!" "Slow it down." Do what they say and the card
-- slides along; get it wrong and it jams while your points drain away.
-- Speeds are in crank degrees per second (360 = one turn a second).
local gfx <const> = playdate.graphics
local S <const> = Strings.badge

Badge = {
    name = S.name,
    crank = true,
    help = S.help,
}
Badge.__index = Badge

local card = gfx.image.new("images/id-card-big")
local people = gfx.imagetable.new("images/coworker")

-- Tuning --------------------------------------------------------------
-- What you're told to do at each door. One line is picked at random.
-- "slow" and "fast" move the card along, "stop" holds it, "back" pulls it
-- back a little. Always finish on "slow" or "fast".
local DOORS = {
    { { "slow", "fast", "slow" } },
    { { "fast", "slow", "stop", "fast" }, { "slow", "stop", "fast", "slow" }, { "fast", "stop", "slow", "fast" } },
    { { "slow", "fast", "back", "fast", "stop", "slow" }, { "fast", "stop", "slow", "back", "slow", "fast" },
        { "fast", "back", "slow", "fast", "stop", "fast" } },
}
local HELPERS = { 1, 2, 1 }      -- who's helping at each door: 1 friendly, 2 the boss
local STILL <const> = 40         -- slower than this counts as stopped
local SLOW_MAX <const> = 360     -- up to here is slow
local FAST_MIN <const> = 420     -- from here up is fast
-- Seconds you have to do each one for: shortest and longest
local HOLD = { slow = { 1.4, 2.2 }, fast = { 1.2, 1.9 }, stop = { 0.8, 1.2 }, back = { 0.6, 0.9 } }
-- How far the card goes in that time, compared with each other
local TRAVEL = { slow = 1, fast = 1.6, stop = 0, back = -0.6 }
local REACT = { 1, 0.9, 0.8 }    -- seconds to react at each door before it costs you
local FIRST_REACT <const> = 2.5  -- longer for the very first one
local SLIP <const> = 0.2         -- a wobble shorter than this is forgiven
local LOSE <const> = 150         -- points lost per second of doing it wrong
local NAG <const> = 1.6          -- seconds of doing it wrong before they repeat themselves
local HELLO <const> = 1.4        -- seconds for the first line at each door
local SMOOTH <const> = 0.1       -- seconds of crank smoothing
------------------------------------------------------------------------

local START_X <const>, END_X <const> = 6, 244 -- the card, at each end of the slot
local CARD_Y <const>, CARD_W <const>, CARD_H <const> = 150, 150, 100
local READER_Y <const>, READER_H <const> = 104, 56

function Badge.new(rng)
    local self = setmetatable({ rng = rng, door = 0, results = {}, speed = 0, forward = 1 }, Badge)
    self:startDoor()
    return self
end

function Badge:startDoor()
    self.door = self.door + 1
    local list = DOORS[self.door]
    self.steps = {}
    local at = 0
    for i, order in ipairs(list[self.rng:int(1, #list)]) do
        local hold = HOLD[order]
        local step = { order = order, need = self.rng:range(hold[1], hold[2]), from = at }
        at = at + TRAVEL[order]
        step.to = at
        self.steps[i] = step
    end
    self.length = at
    self.state, self.t = "hello", 0
    self.step, self.done, self.pos = 1, 0, 0
    self.points = 1000
    self.jammed = false
    self:say(S.hello[self.door])
end

function Badge:say(line)
    self.line, self.lineTime = line, 0
    Sfx.play("helperTalk")
end

-- lines is a list; picks one that isn't already showing
function Badge:sayOne(lines)
    local i = math.random(#lines)
    if lines[i] == self.line then i = i % #lines + 1 end
    self:say(lines[i])
end

function Badge:startStep(i)
    self.step, self.done = i, 0
    self.since, self.wrong, self.nagTime = 0, 0, 0
    self:sayOne(S.advice[self.steps[i].order])
end

-- Is the player doing what they were just told?
function Badge:obeying(order)
    local speed = math.abs(self.speed)
    if order == "stop" then return speed < STILL end
    if speed < STILL then return false end
    if order == "back" then return self.speed * self.forward < 0 end
    if order == "slow" then return speed <= SLOW_MAX end
    return speed >= FAST_MIN
end

function Badge:finish(opened)
    self.state, self.t, self.jammed = "done", 0, false
    self.opened = opened
    self.points = opened and round(self.points) or 0
    self.results[self.door] = self.points
    self:sayOne(opened and S.goodbye or S.giveUp)
    Sfx.play(opened and "accessGranted" or "accessDenied")
end

function Badge:follow(dt)
    local step = self.steps[self.step]
    self.since = self.since + dt
    if self:obeying(step.order) then
        self.wrong, self.nagTime, self.jammed = 0, 0, false
        -- Either direction is fine for going forward, so left-handers can
        -- crank their own way. "Back" is the opposite of whatever that was
        if step.order == "slow" or step.order == "fast" then self.forward = self.speed > 0 and 1 or -1 end
        self.done = self.done + dt
        local before = self.pos
        self.pos = (step.from + (step.to - step.from) * math.min(1, self.done / step.need)) / self.length
        if math.floor(self.pos * 24) ~= math.floor(before * 24) then Sfx.play("cardSlide") end
        if self.done >= step.need then
            if self.step == #self.steps then self:finish(true) else self:startStep(self.step + 1) end
        end
        return
    end

    self.wrong = self.wrong + dt
    local react = self.door == 1 and self.step == 1 and FIRST_REACT or REACT[self.door]
    self.jammed = self.since > react and self.wrong > SLIP
    if not self.jammed then return end
    self.points = math.max(0, self.points - LOSE * dt)
    self.buzz = (self.buzz or 0) - dt
    if self.buzz <= 0 then
        self.buzz = 0.4
        Sfx.play("cardJam")
    end
    self.nagTime = self.nagTime + dt
    if self.points <= 0 then
        self:finish(false)
    elseif self.nagTime > NAG then
        self.nagTime = 0
        self:sayOne(S.nag[step.order])
    end
end

function Badge:update(dt)
    self.t = self.t + dt
    self.lineTime = self.lineTime + dt
    local change = playdate.getCrankChange() -- only the first value matters
    local raw = dt > 0 and change / dt or 0
    self.speed = self.speed + (raw - self.speed) * math.min(1, dt / SMOOTH)

    if self.state == "hello" then
        if self.t > HELLO then
            self.state, self.t = "swiping", 0
            self:startStep(1)
        end
    elseif self.state == "swiping" then
        self:follow(dt)
    elseif self.t > 1.5 or (self.t > 0.6 and playdate.buttonJustPressed(playdate.kButtonA)) then
        if self.door < #DOORS then
            self:startDoor()
        else
            local sum = 0
            for _, r in ipairs(self.results) do sum = sum + r end
            Game.eventDone(Badge, sum / #DOORS, sum / #DOORS >= 400 and S.note or S.noteFailed)
        end
    end
end

-- Whoever is helping, and what they're saying
function Badge:drawHelper()
    local slide = self.state == "hello" and clamp(self.t / 0.25, 0, 1) or 1
    local bounce = self.lineTime < 0.3 and round(5 * math.sin(self.lineTime / 0.3 * math.pi)) or 0
    gfx.setClipRect(0, 0, 400, READER_Y)
    people:getImage(HELPERS[self.door]):draw(round(-100 + 104 * slide), 10 - bounce)
    gfx.clearClipRect()
    if slide < 1 then return end

    panel(108, 14, 284, 62, 10)
    -- The bubble's tail: black, then a smaller white one to open it up
    gfx.fillTriangle(110, 40, 110, 60, 90, 56)
    gfx.setColor(gfx.kColorWhite)
    gfx.fillTriangle(112, 43, 112, 57, 97, 54)
    gfx.setColor(gfx.kColorBlack)
    local font = Fonts.sign
    if font:getTextWidth(self.line) > 268 then font = Fonts.body end
    text(font, self.line, 250, 45 - font:getHeight() // 2, "center")
end

function Badge:drawReader()
    gfx.setColor(gfx.kColorBlack)
    gfx.fillRect(0, READER_Y, 400, READER_H)
    text(Fonts.body, string.format(S.door, self.door, #DOORS), 14, READER_Y + 18, "left", true)
    gfx.setColor(gfx.kColorWhite)
    gfx.fillRoundRect(124, READER_Y + 9, 264, 36, 5)
    local status = S.ready
    if self.state == "done" then
        status = self.opened and S.granted or S.denied
    elseif self.jammed then
        status = math.floor(self.t * 6) % 2 == 0 and S.jammed or ""
    elseif self.state == "swiping" then
        status = S.reading
    end
    text(Fonts.body, status, 136, READER_Y + 18)
    text(Fonts.sign, round(self.points), 378, READER_Y + 15, "right")
end

function Badge:draw()
    -- Where the card has to end up
    gfx.setPattern(Pattern.mid)
    gfx.fillRoundRect(END_X, CARD_Y, CARD_W, CARD_H, 10)
    gfx.setColor(gfx.kColorWhite)
    gfx.fillRoundRect(END_X + 4, CARD_Y, CARD_W - 8, CARD_H - 4, 8)
    text(Fonts.sign, S.finish, END_X + CARD_W // 2, 188, "center")

    local x = START_X + round((END_X - START_X) * clamp(self.pos, 0, 1))
    if self.jammed then x = x + math.floor(self.t * 30) % 2 * 6 - 3 end
    card:draw(x, CARD_Y)
    -- Arrows from the card to the finish, until the first swipe gets going
    if self.door == 1 and self.pos < 0.05 then
        gfx.setColor(gfx.kColorBlack)
        for i = 0, 2 do
            local ax = 168 + i * 24 + round(self.t * 24) % 8
            gfx.fillTriangle(ax, 188, ax, 212, ax + 14, 200)
        end
    end
    -- The reader covers the top of the card, so it looks like it's in the slot
    self:drawReader()
    self:drawHelper()
end

Schedule.register("badge", Badge)
