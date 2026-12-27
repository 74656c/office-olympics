-- ELEVATOR DASH: mash A to run, B to jump the wet floor signs, and B once
-- more at the line to dive in before the doors shut. Best of two runs.
-- Distances are in metres.
local gfx <const> = playdate.graphics
local S <const> = Strings.elevator

Elevator = {
    name = S.name,
    help = S.help,
}
Elevator.__index = Elevator

local lobby = gfx.image.new("images/lobby")
local front = gfx.image.new("images/lift-front")
local inside = gfx.image.new("images/lift-inside")
local sign = gfx.image.new("images/wet-floor")
local runner = gfx.imagetable.new("images/runner")
local JUMP <const>, DIVE <const>, TRIP <const>, STAND <const> = 5, 6, 7, 8 -- 1 to 4 are the run

-- Tuning --------------------------------------------------------------
local RUNS <const> = 2
local LENGTH <const> = 45      -- lobby length
local SHUT <const> = 11        -- seconds until the doors are shut
local CLOSING <const> = 3.5    -- how long they take to close
local PUSH <const> = 1.2       -- speed gained per tap
local SLOWDOWN <const> = 1     -- higher = harder to keep your speed
local JUMP_TIME <const> = 0.55
local JUMP_HEIGHT <const> = 1.3
local TRIP_TIME <const> = 0.6
local LINE <const> = 2.5       -- dive line, this far from the elevator
local ZONE <const> = 3.5       -- B counts as a dive this close to the line
local DIVE_TIME <const> = 0.4
local STUMBLE <const> = 0.8    -- time lost by running past the line
-- Points: getting in + time to spare + a dive close to the line = 1000
local IN_POINTS <const>, TIME_POINTS <const>, DIVE_POINTS <const> = 250, 450, 300
local FULL_SPARE <const> = 5.2 -- seconds to spare for all the time points
local MISS_POINTS <const> = 200 -- most you can get if the doors shut on you
------------------------------------------------------------------------

local PX <const> = 36
local FLOOR <const> = 206
local SCREEN_X <const> = 110   -- where the runner sits on screen

function Elevator.new(rng)
    local self = setmetatable({ run = 0, results = {}, best = 0 }, Elevator)
    -- Same signs for both runs
    self.signs = {}
    local x = rng:range(9, 12)
    while x < LENGTH - LINE - ZONE - 4 do
        self.signs[#self.signs + 1] = x
        x = x + rng:range(8, 12)
    end
    self:startRun()
    return self
end

function Elevator:startRun()
    self.run = self.run + 1
    self.state, self.t = "ready", 0
    self.clock = 0 -- time since GO
    self.x, self.speed, self.stride = 0, 0, 0
    self.air, self.trip = nil, nil
    self.hit = {}
    self.dive = 0
    self.entered = false
end

function Elevator:gap() -- 1 fully open, 0 shut
    if self.closeAt then return clamp(1 - (self.t - self.closeAt) / 0.4, 0, self.closeGap) end
    return clamp((SHUT - self.clock) / CLOSING, 0, 1)
end

-- message is a format string; the points are always its last value
function Elevator:finish(points, message, ...)
    self.state = "over"
    self.points = round(points)
    local values = { ... }
    values[#values + 1] = self.points
    self.message = string.format(message, table.unpack(values))
    self.results[self.run] = self.points
    self.best = math.max(self.best, self.points)
end

function Elevator:enter()
    local gap = self:gap()
    self.entered = true
    local spare = clamp((SHUT - self.clock) / FULL_SPARE, 0, 1)
    if not self.fastest or self.clock < self.fastest then self.fastest = self.clock end
    self:finish(IN_POINTS + TIME_POINTS * spare + DIVE_POINTS * self.dive,
        S.madeIt, self.clock)
    self.t, self.closeAt, self.closeGap = 0, 0.5, gap
    Sfx.play("elevatorDing")
end

function Elevator:updateRunning(dt)
    local tapped = playdate.buttonJustPressed(playdate.kButtonA)
    local pressedB = playdate.buttonJustPressed(playdate.kButtonB)
    local toLine = LENGTH - LINE - self.x

    if self.trip then
        self.trip = self.trip - dt
        if self.trip <= 0 then self.trip = nil end
    elseif self.air then
        self.air = self.air + dt
        if self.air >= JUMP_TIME then
            self.air = nil
            Sfx.play("jumpLand")
        end
    else
        if tapped then self.speed = self.speed + PUSH end
        if pressedB then
            if toLine < ZONE then
                -- 1 right on the line, 0 at the start of the zone
                self.dive = 1 - clamp(toLine / ZONE, 0, 1)
                self.state, self.t, self.from = "diving", 0, self.x
                Sfx.play("dive")
                return
            end
            self.air = 0
            Sfx.play("jump")
        end
    end

    -- No friction in mid-air
    if not self.air then self.speed = self.speed - self.speed * SLOWDOWN * dt end
    self.x = self.x + self.speed * dt
    local stride = math.floor(self.x * 1.6)
    if stride ~= self.stride and not self.air and not self.trip then
        Sfx.play("footstep")
    end
    self.stride = stride

    for i, s in ipairs(self.signs) do
        if not self.hit[i] and math.abs(self.x - s) < 0.45 and self:height() < 0.4 then
            self.hit[i] = true
            self.speed = self.speed * 0.3
            self.air, self.trip = nil, TRIP_TIME
            Sfx.play("trip")
        end
    end

    if self.x >= LENGTH - LINE then -- ran past the line: he bounces off the frame
        self.dive = 0
        self.state, self.t, self.from = "stumbling", 0, self.x
        Sfx.play("hitDoorframe")
    end
end

function Elevator:height()
    if not self.air then return 0 end
    local p = self.air / JUMP_TIME
    return JUMP_HEIGHT * 4 * p * (1 - p)
end

function Elevator:update(dt)
    self.t = self.t + dt
    if self.state == "ready" then
        if self.t > 1.3 then
            self.state, self.t = "running", 0
            Sfx.play("runStart")
        end
        return
    end
    if self.state == "over" then
        if self.t > 2.4 or (self.t > 1 and playdate.buttonJustPressed(playdate.kButtonB)) then
            self.closeAt = nil
            if self.run < RUNS then
                self:startRun()
            else
                Game.eventDone(Elevator, self.best, self.fastest and string.format(S.note, self.fastest) or S.noteMissed)
            end
        end
        return
    end

    self.clock = self.clock + dt
    if self.clock >= SHUT then
        self:finish(MISS_POINTS * clamp(self.x / LENGTH, 0, 1), S.missed)
        self.t = 0
        Sfx.play("missedElevator")
    elseif self.state == "running" then
        self:updateRunning(dt)
    else
        local time = self.state == "diving" and DIVE_TIME or STUMBLE
        self.x = self.from + (LENGTH - self.from) * clamp(self.t / time, 0, 1)
        if self.t >= time then self:enter() end
    end
end

function Elevator:drawElevator(x)
    -- Back to front: cabin, whoever made it in, doors, frame
    inside:draw(x - 50, FLOOR - 118)
    if self.entered then runner:getImage(STAND):draw(x - 45, FLOOR - 88) end
    local gap = round(50 * self:gap())
    if gap < 50 then
        for _, dx in ipairs({ x - 50, x + gap }) do
            gfx.setColor(gfx.kColorWhite)
            gfx.fillRect(dx, FLOOR - 118, 50 - gap, 118)
            gfx.setPattern(Pattern.light)
            gfx.fillRect(dx, FLOOR - 118, 50 - gap, 118)
        end
        gfx.setColor(gfx.kColorBlack)
        gfx.fillRect(x - gap - 2, FLOOR - 118, 2, 118)
        gfx.fillRect(x + gap, FLOOR - 118, 2, 118)
    end
    front:draw(x - 76, FLOOR - 176)
end

function Elevator:draw()
    -- The camera stops when the elevator is in view
    local cam = round(math.min(self.x, LENGTH - 5) * PX)
    local ox = SCREEN_X - cam
    for x = -(round(cam * 0.7) % 480), 400, 480 do
        lobby:draw(x, 0)
        text(Fonts.sign, S.company, x + 140, 68, "center")
        text(Fonts.small, S.companyLine2, x + 140, 102, "center")
        text(Fonts.small, S.poster, x + 403, 128, "center")
    end
    gfx.setColor(gfx.kColorWhite)
    gfx.fillRect(0, FLOOR, 400, 34)
    gfx.setColor(gfx.kColorBlack)
    gfx.fillRect(0, FLOOR, 400, 2)

    local liftX = ox + LENGTH * PX
    if liftX < 480 then self:drawElevator(liftX) end

    -- Dive line: thickening stripes, then the line itself
    local lineX = round(liftX - LINE * PX)
    if lineX < 520 then
        for i = 1, 4 do
            gfx.fillRect(lineX - round(ZONE * PX * i / 5), FLOOR, 7 - i, 7)
        end
        gfx.fillRect(lineX, FLOOR - 2, 8, 10)
    end

    for i, s in ipairs(self.signs) do
        local x = round(ox + s * PX)
        if x > -40 and x < 440 then
            sign:draw(x - 18 + (self.hit[i] and 44 or 0), FLOOR - 39) -- a hit one gets shoved along
        end
    end

    if not self.entered then
        local pose, y = STAND, FLOOR - 88
        if self.state == "diving" then
            pose = DIVE
            y = y - round(26 * math.sin(math.pi * clamp(self.t / DIVE_TIME, 0, 1)))
        elseif self.trip or self.state == "stumbling" then
            pose = TRIP
        elseif self.air then
            pose = JUMP
            y = y - round(self:height() * PX)
        elseif self.speed > 0.4 and self.state == "running" then
            pose = math.floor(self.x * 3.2) % 4 + 1
        end
        runner:getImage(pose):draw(round(ox + self.x * PX) - 45, y)
    end

    -- How far to go
    gfx.setColor(gfx.kColorBlack)
    gfx.fillRect(20, 226, 360, 3)
    gfx.fillRect(376, 217, 14, 20)
    gfx.fillCircleAtPoint(20 + round(350 * clamp(self.x / LENGTH, 0, 1)), 227, 7)
    for _, s in ipairs(self.signs) do gfx.fillRect(20 + round(350 * s / LENGTH), 220, 2, 7) end

    panel(6, 2, 112, 27, 5)
    text(Fonts.body, string.format(S.timer, math.max(0, SHUT - self.clock)), 62, 6, "center")
    for i = 1, RUNS do
        local x = 394 - (RUNS - i + 1) * 58
        panel(x, 2, 54, 27, 5)
        text(Fonts.body, self.results[i] or (i == self.run and "..." or "-"), x + 27, 6, "center")
    end
    if self.state == "running" and LENGTH - LINE - self.x < ZONE + 1 then
        banner(S.dive, 200, 34)
    elseif self.state == "ready" then
        banner(string.format(S.ready, self.run), 200, 34)
    elseif self.state == "over" then
        banner(self.message, 200, 34)
    end
end

Schedule.register("elevator", Elevator)
