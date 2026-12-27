-- BADGE SWIPE: crank the card through the reader at exactly the speed it
-- wants. Three swipes, and the reader gets fussier each time.
-- Speeds are in crank degrees per second (360 = one turn a second).
local gfx <const> = playdate.graphics
local S <const> = Strings.badge

Badge = {
    name = S.name,
    crank = true,
    help = S.help,
}
Badge.__index = Badge

local reader = gfx.image.new("images/reader")
local card = gfx.image.new("images/id-card")

-- Tuning --------------------------------------------------------------
local SWIPES <const> = 3
local SPEEDS = { { 150, 210 }, { 440, 540 }, { 170, 220 } } -- the zone's middle is picked from here
local SPEED_UP <const> = 300   -- swipe 3: the zone climbs this much on the way down
local HALF = { 45, 60, 55 } -- how far the zone reaches either side
local FORGIVE <const> = 60     -- points fade to nothing this far outside the zone
local TIME <const> = 2.6       -- seconds a perfect swipe takes
local GRACE <const> = 0.35     -- time to get up to speed before it counts
local TOP <const> = 720        -- right-hand end of the gauge
local START <const> = 40       -- the swipe begins once you crank this fast
local SMOOTH <const> = 0.1     -- seconds of needle smoothing
------------------------------------------------------------------------

function Badge.new(rng)
    local self = setmetatable({ rng = rng, swipe = 0, results = {} }, Badge)
    self:startSwipe()
    return self
end

function Badge:startSwipe()
    self.swipe = self.swipe + 1
    local range = SPEEDS[self.swipe]
    self.base = self.rng:range(range[1], range[2])
    self.state, self.t, self.speed = "ready", 0, 0
    self.pos = 0                -- 0 top of the slot, 1 bottom
    self.credit, self.counted, self.high, self.low = 0, 0, 0, 0
end

-- Middle of the zone right now
function Badge:target()
    if self.swipe == 3 then return self.base + SPEED_UP * self.pos end
    return self.base
end

-- 1 inside the zone, fading to 0 outside
function Badge:accuracy()
    local off = math.abs(self.speed - self:target()) - HALF[self.swipe]
    return clamp(1 - off / FORGIVE, 0, 1)
end

function Badge:finish()
    local points = self.counted > 0 and round(1000 * self.credit / self.counted) or 0
    self.results[self.swipe] = points
    self.points = points
    self.state, self.t = "done", 0
    if points >= 850 then
        self.message = S.great
    elseif points >= 400 then
        self.message = S.okay
    else
        self.message = self.high > self.low and S.tooFast or S.tooSlow
    end
    if points >= 400 then Sfx.play("accessGranted") else Sfx.play("accessDenied") end
end

function Badge:update(dt)
    self.t = self.t + dt
    -- Either direction is fine, so left-handers can crank their own way
    local raw = dt > 0 and math.abs(playdate.getCrankChange()) / dt or 0
    self.speed = self.speed + (raw - self.speed) * math.min(1, dt / SMOOTH)

    if self.state == "ready" then
        -- Wait for the crank to stop before the next swipe can start
        if self.speed < START then self.armed = true end
        if self.t > 0.8 and self.armed and self.speed > START then
            self.armed = false
            self.state, self.t = "swiping", 0
        end
    elseif self.state == "swiping" then
        -- Travel depends on how close to the right speed you are, so a perfect
        -- swipe always takes TIME seconds whatever the speed
        self.pos = self.pos + self.speed / self:target() * dt / TIME
        if self.t > GRACE then
            self.credit = self.credit + self:accuracy() * dt
            self.counted = self.counted + dt
            if self:accuracy() < 1 then
                if self.speed > self:target() then self.high = self.high + dt else self.low = self.low + dt end
            end
        end
        local tick = math.floor(self.pos * 16)
        if tick ~= self.tick then
            self.tick = tick
            Sfx.play("cardSlide")
        end
        if self.pos >= 1 or self.t > TIME * 3 then
            self.pos = math.min(self.pos, 1)
            if self.counted == 0 then self.high = 1 end -- flew through before it counted
            self:finish()
        end
    elseif self.t > 2 or (self.t > 0.6 and playdate.buttonJustPressed(playdate.kButtonA)) then
        if self.swipe < SWIPES then
            self:startSwipe()
        else
            local sum = 0
            for _, r in ipairs(self.results) do sum = sum + r end
            Game.eventDone(Badge, sum / SWIPES, sum / SWIPES >= 400 and S.note or S.noteFailed)
        end
    end
end

local GX <const>, GY <const>, GR <const> = 288, 158, 92 -- gauge centre and radius

-- Point on the gauge for a speed, r pixels from the centre
local function onGauge(speed, r)
    local a = math.pi * (1 - clamp(speed / TOP, 0, 1))
    return GX + r * math.cos(a), GY - r * math.sin(a)
end

function Badge:drawGauge()
    gfx.setColor(gfx.kColorBlack)
    for s = 0, TOP, 60 do
        local x1, y1 = onGauge(s, GR)
        local x2, y2 = onGauge(s, GR - (s % 180 == 0 and 9 or 5))
        gfx.setLineWidth(2)
        gfx.drawLine(x1, y1, x2, y2)
    end
    -- The zone, as a thick band of short overlapping spokes
    local mid, half = self:target(), HALF[self.swipe]
    gfx.setLineWidth(4)
    for s = mid - half, mid + half, 6 do
        local x1, y1 = onGauge(s, GR - 14)
        local x2, y2 = onGauge(s, GR - 34)
        gfx.drawLine(x1, y1, x2, y2)
    end
    -- Needle: white edge first, so it shows on top of the zone
    local nx, ny = onGauge(self.speed, GR - 8)
    gfx.setColor(gfx.kColorWhite)
    gfx.setLineWidth(7)
    gfx.drawLine(GX, GY, nx, ny)
    gfx.setColor(gfx.kColorBlack)
    gfx.setLineWidth(3)
    gfx.drawLine(GX, GY, nx, ny)
    gfx.setLineWidth(1)
    gfx.fillCircleAtPoint(GX, GY, 8)
    text(Fonts.small, S.slow, 194, 163)
    text(Fonts.small, S.fast, 382, 163, "right")
end

function Badge:draw()
    reader:draw(0, 0)
    for i = 1, #S.side do
        text(Fonts.body, S.side:sub(i, i), 57, 81 + i * 23, "center", true)
    end
    -- The reader's own little screen
    local message = S.waiting
    if self.state == "done" then
        message = self.message
    elseif self.state == "swiping" then
        local off = self.speed - self:target()
        message = self:accuracy() == 1 and S.good or (off > 0 and S.slower or S.faster)
    end
    text(Fonts.body, message, 88, 59, "center")

    -- Card edge sits in the slot and slides down
    local shake = self.state == "swiping" and self:accuracy() == 0 and math.floor(self.t * 30) % 2 * 2 or 0
    card:draw(94 + shake, 88 + round(90 * self.pos))
    self:drawGauge()

    for i = 1, SWIPES do
        local x = 184 + (i - 1) * 70
        panel(x, 200, 66, 28, 5)
        text(Fonts.body, self.results[i] or (i == self.swipe and "..." or "-"), x + 33, 205, "center")
    end
    if self.state == "done" then
        banner(string.format(self.points >= 400 and S.granted or S.denied, self.points), 200, 8)
    else
        banner(S.rounds[self.swipe], 200, 8)
    end
end

Schedule.register("badge", Badge)
