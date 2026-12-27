-- PAPER PLANE: flick the crank to throw, then keep correcting the nose as
-- the air pushes it around.
-- Best of three. Nose too high and it stalls. Floor vents blow it upward.
-- Distances are in metres.
local gfx <const> = playdate.graphics
local S <const> = Strings.plane

Plane = {
    name = S.name,
    crank = true, -- the intro card asks for the crank to be out
    help = S.help,
}
Plane.__index = Plane

local far = gfx.image.new("images/office-far")
local cubicles = gfx.image.new("images/cubicles")
local ventImage = gfx.image.new("images/vent")
local planes = gfx.imagetable.new("images/plane")
local thrower = gfx.imagetable.new("images/thrower")

-- Tuning --------------------------------------------------------------
local THROWS <const> = 3
local FULL_MARKS <const> = 85        -- metres for 1000 points
local GRAVITY <const> = 9.8
local LIFT <const> = 0.42            -- more lift = slower, floatier flight
local DRAG <const> = 0.012           -- more drag = shorter flights
local LIFT_DRAG <const> = 0.030      -- extra drag from pulling up
local STALL <const> = 14             -- degrees of nose-up before lift collapses
local SLOW <const>, FAST <const> = 6, 13 -- throw speeds
local FLICK <const>, HARD_FLICK <const> = 250, 1400 -- crank degrees per second
local TRIM <const> = 0.35            -- nose degrees per crank degree
local DRIFT <const> = 9              -- how hard the air pushes the nose, degrees/second
local CEILING <const> = 5.4
local VENT_POWER <const> = 16        -- upward push right above a vent
------------------------------------------------------------------------

local PX <const> = 36                -- pixels per metre
local FLOOR <const> = 218            -- floor line on screen
local HAND <const> = 1.7             -- release height

function Plane.new(rng)
    local self = setmetatable({ throw = 0, results = {}, best = 0, t = 0 }, Plane)
    -- Same vents for all three throws, so you can learn the room
    self.vents = {}
    local x = rng:range(12, 18)
    while x < 150 do
        self.vents[#self.vents + 1] = x
        x = x + rng:range(11, 19)
    end
    self.air = rng:int(1, 60000)
    self:startThrow()
    return self
end

function Plane:startThrow()
    self.throw = self.throw + 1
    self.state, self.t, self.peak = "ready", 0, 0
    self.x, self.y, self.vx, self.vy, self.nose = 0, HAND, 0, 0, 8
    self.camera = 0
    self.stalled, self.lifting = false, false
    self.gusts, self.drift, self.gustTime = Rng.new(self.air + self.throw), 0, 0.6
end

function Plane:launch(power)
    local speed = SLOW + (FAST - SLOW) * power
    local a = math.rad(self.nose)
    self.vx, self.vy = speed * math.cos(a), speed * math.sin(a)
    self.state, self.t = "flying", 0
    Sfx.play("planeThrow")
end

function Plane:fly(dt)
    -- Every second or so the air starts pushing the nose a new way
    self.gustTime = self.gustTime - dt
    if self.gustTime <= 0 then
        self.gustTime = self.gusts:range(0.8, 1.6)
        local push = self.gusts:range(0.5, 1) * DRIFT
        self.drift = self.gusts:next() < 0.5 and -push or push
    end
    self.nose = clamp(self.nose + self.drift * dt, -50, 50)

    local speed = math.sqrt(self.vx * self.vx + self.vy * self.vy)
    local path = math.deg(math.atan(self.vy, self.vx))
    local attack = self.nose - path -- angle between the nose and the airflow

    local cl = attack / STALL
    self.stalled = attack > STALL
    if self.stalled then
        cl = math.max(0.25, 1 - (attack - STALL) / 12)
    end
    cl = math.max(cl, -1)

    -- Lift pushes at right angles to travel, drag pushes straight back
    local lift = LIFT * speed * cl
    local drag = speed * (DRAG + LIFT_DRAG * cl * cl + (self.stalled and 0.12 or 0))
    local ax = -lift * self.vy - drag * self.vx
    local ay = lift * self.vx - drag * self.vy - GRAVITY

    local wasLifting = self.lifting
    self.lifting = false
    for _, v in ipairs(self.vents) do
        if math.abs(self.x - v) < 1.1 and self.y < 4 then
            ay = ay + VENT_POWER * (1 - self.y / 4)
            self.lifting = true
        end
    end
    if self.lifting and not wasLifting then Sfx.play("ventLift") end

    self.vx, self.vy = self.vx + ax * dt, self.vy + ay * dt
    self.x, self.y = self.x + self.vx * dt, self.y + self.vy * dt

    if self.y > CEILING then -- scrape the ceiling, lose speed
        self.y = CEILING
        self.vy = -0.5
        self.vx = self.vx * 0.8
        Sfx.play("hitCeiling")
    end
end

function Plane:land()
    self.y = 0
    self.state, self.t = "landed", 0
    local d = math.max(0, self.x)
    self.results[self.throw] = d
    self.newBest = d > self.best
    self.best = math.max(self.best, d)
    Sfx.play("planeLand")
end

function Plane:update(dt)
    self.t = self.t + dt
    local crank = playdate.getCrankChange()
    if self.state == "ready" then
        if self.t > 0.4 then
            local rate = dt > 0 and math.abs(crank) / dt or 0
            if self.windup then
                -- Take the fastest moment in the 0.15s after a flick begins
                self.peak = math.max(self.peak, rate)
                self.windup = self.windup - dt
                if self.windup <= 0 then
                    self.windup = nil
                    self:launch(clamp((self.peak - FLICK) / (HARD_FLICK - FLICK), 0, 1))
                end
            elseif rate > FLICK then
                self.peak, self.windup = rate, 0.15
            elseif playdate.buttonJustPressed(playdate.kButtonA) then
                self:launch(0.6) -- a safe, average throw
            end
        end
    elseif self.state == "flying" then
        -- Ignore the tail end of the flick, then the crank steers the nose
        if self.t > 0.35 then
            self.nose = clamp(self.nose - crank * TRIM, -50, 50)
        end
        -- Two small steps per frame keep the physics steady
        for _ = 1, 2 do
            self:fly(dt / 2)
            if self.y <= 0 then
                self:land()
                break
            end
        end
    elseif self.t > 2.4 or (self.t > 0.6 and playdate.buttonJustPressed(playdate.kButtonA)) then
        if self.throw < THROWS then
            self:startThrow()
        else
            Game.eventDone(Plane, 1000 * self.best / FULL_MARKS, string.format(S.note, self.best))
        end
    end
    -- Camera keeps the plane left of centre, so you can see what's coming
    local target = math.max(0, self.x * PX - 70)
    self.camera = self.camera + (target - self.camera) * math.min(1, dt * 12)
end

local function tile(image, width, offset, y)
    for x = -(offset % width), 400, width do image:draw(x, y) end
end

function Plane:draw()
    local cam = round(self.camera)
    tile(far, 400, round(cam * 0.3), 0)
    tile(cubicles, 480, round(cam * 0.6), 122)
    gfx.setColor(gfx.kColorWhite)
    gfx.fillRect(0, FLOOR, 400, 240 - FLOOR)
    gfx.setColor(gfx.kColorBlack)
    gfx.fillRect(0, FLOOR, 400, 2)

    local ox = 60 - cam -- screen x of the throwing line
    gfx.fillRect(ox, FLOOR, 3, 22)
    local firstMark = math.max(1, (cam - 60) // (PX * 5))
    for i = firstMark, firstMark + 3 do
        local x = ox + i * 5 * PX
        gfx.fillRect(x, FLOOR, 2, 8)
        text(Fonts.small, string.format(S.floorMark, i * 5), x + 5, FLOOR + 7)
    end
    if self.best > 0 then -- flag at today's best
        local x = round(ox + self.best * PX)
        gfx.fillRect(x, FLOOR - 26, 2, 26)
        gfx.fillTriangle(x, FLOOR - 26, x + 14, FLOOR - 20, x, FLOOR - 14)
    end
    for _, v in ipairs(self.vents) do
        local x = round(ox + v * PX)
        if x > -40 and x < 440 then
            ventImage:draw(x - 22, FLOOR - 11)
            for i = 0, 2 do -- rising air
                local rise = (self.t * 60 + i * 30) % 90
                local ax = x - 14 + i * 14
                local ay = FLOOR - 24 - rise
                gfx.setColor(gfx.kColorWhite)
                gfx.fillTriangle(ax - 9, ay + 11, ax, ay - 5, ax + 9, ay + 11)
                gfx.setColor(gfx.kColorBlack)
                gfx.fillTriangle(ax - 5, ay + 8, ax, ay, ax + 5, ay + 8)
            end
        end
    end

    if ox > -80 then
        local pose = self.state == "ready" and 1 or (self.state == "flying" and self.t < 0.4 and 2 or 3)
        thrower:getImage(pose):draw(ox - 48, FLOOR - 80)
    end

    -- The plane: in his hand, then in the air
    local sx, sy = round(ox + self.x * PX), round(FLOOR - 4 - self.y * PX)
    if self.state == "ready" then
        sx, sy = ox - 36, FLOOR - 54
    elseif self.stalled then
        sy = sy + math.random(-1, 1)
    end
    local nose = self.state == "landed" and -10 or self.nose
    planes:getImage(round(nose / 10) + 10):draw(sx - 24, sy - 24)

    -- Readouts
    panel(6, 24, 96, 28, 5)
    text(Fonts.body, string.format(S.distance, math.max(0, self.x)), 54, 29, "center")
    for i = 1, THROWS do
        local x = 394 - (THROWS - i + 1) * 58
        panel(x, 24, 54, 28, 5)
        text(Fonts.body, self.results[i] and string.format("%.0f", self.results[i]) or (i == self.throw and "..." or "-"), x + 27, 29, "center")
    end
    if self.state == "ready" then
        banner(string.format(S.ready, self.throw), 200, 62)
    elseif self.state == "flying" and self.stalled then
        banner(S.stall, 200, 62)
    elseif self.state == "landed" then
        banner(string.format(self.newBest and S.landedBest or S.landed, self.results[self.throw]), 200, 62)
    end
end

Schedule.register("plane", Plane)
