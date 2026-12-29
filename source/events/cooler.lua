-- WATER COOLER: change the jug. Bash B and A, one per arm, to heave it up and
-- away: the quicker you lift, the higher it goes. In the air it's like a diver:
-- hold A to spin right or B to spin left, let go to straighten out, and land it
-- on the cooler neck down.
-- More turns score more, but only a big throw leaves time for them. Three jugs.
-- Distances are in pixels, angles in degrees with 0 up and 90 right.
local gfx <const> = playdate.graphics
local S <const> = Strings.cooler

Cooler = {
    name = S.name,
    help = S.help,
}
Cooler.__index = Cooler

local background = gfx.image.new("images/cooler-room")
local coolerImage = gfx.image.new("images/cooler")
local jugs = gfx.imagetable.new("images/jug")            -- 36 directions half empty, then 36 full
local lifter = gfx.imagetable.new("images/lifter")       -- calm, straining, cheering, shocked
local people = gfx.imagetable.new("images/cooler-coworker") -- waiting with a cone, one clap
local floater = gfx.image.new("images/cooler-floater")

-- Tuning --------------------------------------------------------------
-- pull: how far one press lifts that arm (1 = all the way up)
-- slide: how fast it slips back, per second. spin: degrees per second, held
-- quick, slow: seconds to lift it for the highest throw, and for the lowest
local JUGS = {
    { pull = 0.17, slide = 0.15, spin = 520, quick = 1.8, slow = 5, sheet = 0 },               -- half empty
    { pull = 0.15, slide = 0.2, spin = 640, quick = 2.2, slow = 6.5, sheet = 1 },              -- full
    { pull = 0.17, slide = 0.32, spin = 580, quick = 2.2, slow = 6.5, sheet = 1, wet = true }, -- wet
}
local UNEVEN <const> = 0.2       -- how far one arm can get ahead of the other
local LIFT_TIME <const> = 9      -- seconds to get it up there
local LOW_AIR <const>, HIGH_AIR <const> = 0.9, 2 -- seconds in the air, for the worst and best throw
local GRAVITY <const> = 700
local DRIFT <const> = 50         -- how fast it still turns once you let go, the way it was going
local PERFECT <const> = 12       -- degrees off six o'clock
local SEATED <const> = 30        -- further off than this and it's crooked
local WORTHLESS <const> = 65     -- and further than this, it's all over the floor
local TURN_POINTS = { 500, 800, 1000 } -- landing it after half a turn, one and a half, two and a half
------------------------------------------------------------------------

local FLOOR <const> = 216
local YOU <const>, COOLER_X <const>, COWORKER_X <const> = 92, 232, 336
local GROUND_Y <const>, TOP_Y <const> = 186, 66 -- middle of the jug, on the floor and overhead
local SEAT_Y <const> = 108                     -- and on the cooler
local STOREY <const> = 150                     -- height of each floor of the building
local CALM <const>, STRAIN <const>, CHEER <const>, SHOCK <const> = 1, 2, 3, 4

function Cooler.new(rng)
    local self = setmetatable({ rng = rng, jug = 0, results = {}, perfects = 0 }, Cooler)
    self:nextJug()
    return self
end

function Cooler:nextJug()
    self.jug = self.jug + 1
    self.kind = JUGS[self.jug]
    self.spin = self.kind.spin * self.rng:range(0.93, 1.07)
    self.angle, self.way, self.turns = 0, 0, 0 -- way: 1 turning right, -1 left
    self.left, self.right = 0, 0
    self.state, self.t, self.lifting = "lifting", 0, 0
    self.outcome = nil
end

function Cooler:finish(outcome, points, message)
    self.state, self.t = "done", 0
    self.outcome, self.message = outcome, message
    self.results[self.jug] = round(points)
end

-- What time the neck is pointing at, like "5:40"
local function clockTime(angle)
    local minutes = round((angle % 360) * 2 / 5) * 5 % 720
    local hour = minutes // 60
    return hour == 0 and 12 or hour, minutes % 60
end

-- Up it goes. A quicker lift gives a higher throw, so more time to turn
function Cooler:heave()
    local kind = self.kind
    self.power = 1 - clamp((self.lifting - kind.quick) / (kind.slow - kind.quick), 0, 1)
    self.air = LOW_AIR + (HIGH_AIR - LOW_AIR) * self.power
    self.rise = (SEAT_Y - TOP_Y) / self.air - GRAVITY * self.air / 2
    self.state, self.t = "flying", 0
    Sfx.play(self.power > 0.6 and "coolerBigThrow" or "coolerThrow")
end

function Cooler:land()
    local off = math.abs(self.angle % 360 - 180)
    local turns = clamp(math.floor(math.abs(self.angle) / 360) + 1, 1, #TURN_POINTS)
    local neat = 1 - clamp((off - PERFECT) / (WORTHLESS - PERFECT), 0, 1)
    if off > PERFECT then neat = 0.9 * neat end -- only perfect gets full marks
    local points = round(TURN_POINTS[turns] * neat)
    local hour, minute = clockTime(self.angle)
    Sfx.play("coolerSlam")
    if off <= PERFECT then
        self.perfects = self.perfects + 1
        self:finish("perfect", points, string.format(S.perfect, S.turns[turns], points))
    elseif off <= SEATED then
        self:finish("seated", points, string.format(S.seated, hour, minute, points))
    elseif off < WORTHLESS then
        self:finish("crooked", points, string.format(S.crooked, hour, minute, points))
    else
        self:finish("flood", 0, string.format(S.flood, hour, minute))
        Sfx.play("coolerFlood")
    end
end

function Cooler:lift(dt)
    self.lifting = self.lifting + dt
    local kind = self.kind
    if playdate.buttonJustPressed(playdate.kButtonB) then
        self.left = math.min(self.left + kind.pull, self.right + UNEVEN, 1)
        Sfx.play("coolerHeave")
    end
    if playdate.buttonJustPressed(playdate.kButtonA) then
        self.right = math.min(self.right + kind.pull, self.left + UNEVEN, 1)
        Sfx.play("coolerHeave")
    end
    if (self.left + self.right) / 2 >= 0.94 then
        self:heave()
        return
    end
    self.left = math.max(0, self.left - kind.slide * dt)
    self.right = math.max(0, self.right - kind.slide * dt)
    if self.lifting > LIFT_TIME then
        self:finish("dropped", 0, S.dropped)
        Sfx.play("coolerDrop")
    end
end

function Cooler:update(dt)
    self.t = self.t + dt
    local a = playdate.buttonJustPressed(playdate.kButtonA)
    if self.state == "lifting" then
        if self.t > 0.3 then self:lift(dt) end
    elseif self.state == "flying" then
        local right, left = playdate.buttonIsPressed(playdate.kButtonA), playdate.buttonIsPressed(playdate.kButtonB)
        self.held = right ~= left -- both at once cancel out
        if self.held then self.way = right and 1 or -1 end
        self.angle = self.angle + self.way * (self.held and self.spin or DRIFT) * dt
        local turns = math.floor(math.abs(self.angle) / 360)
        if turns > self.turns then
            self.turns = turns
            Sfx.play("coolerTurn")
        end
        if self.t >= self.air then self:land() end
    else
        if self.outcome == "perfect" and not self.clapped and self.t > 0.9 then
            self.clapped = true
            Sfx.play("coolerClap") -- one, small, polite
        end
        local wait = self.outcome == "flood" and 3 or 2
        if self.t > wait or (self.t > 0.9 and a) then
            self.clapped = nil
            if self.jug < #JUGS then
                self:nextJug()
            else
                local sum = 0
                for _, points in ipairs(self.results) do sum = sum + points end
                Game.eventDone(Cooler, sum / #JUGS, string.format(S.note, self.perfects))
            end
        end
    end
end

-- Where the jug is in the air. Its speed across is fixed, so it always gets there
function Cooler:flight()
    local t = math.min(self.t, self.air)
    return YOU + (COOLER_X - YOU) * t / self.air, TOP_Y + self.rise * t + GRAVITY * t * t / 2
end

function Cooler:drawJug(x, y, angle)
    local frame = round(angle / 10) % 36 + 1
    jugs:getImage(self.kind.sheet * 36 + frame):draw(round(x) - 42, round(y) - 42)
    if self.kind.wet and self.state ~= "done" then
        gfx.setColor(gfx.kColorBlack)
        for i = 0, 3 do -- drips
            local fall = (self.t * 1.6 + i * 0.27) % 1
            gfx.fillRect(round(x) - 18 + i * 12, round(y) + 26 + round(fall * 26), 2, 5)
        end
    end
end

function Cooler:drawYou(pose, shake)
    lifter:getImage(pose):draw(YOU - 32 + shake, FLOOR - 114)
end

local function drawArm(side, x, y)
    local sx, sy = YOU + side * 15, FLOOR - 62
    for _, pen in ipairs({ { gfx.kColorBlack, 9 }, { gfx.kColorWhite, 5 } }) do
        gfx.setColor(pen[1])
        gfx.setLineWidth(pen[2])
        gfx.drawLine(sx, sy, x, y)
        gfx.fillCircleAtPoint(x, y, pen[2] // 2 + 1)
    end
    gfx.setLineWidth(1)
end

function Cooler:drawFlood()
    -- Up quickly, then slowly down the drain
    local level = 40 * clamp(self.t / 0.6, 0, 1) * (1 - clamp((self.t - 2.2) / 0.8, 0, 1) * 0.8)
    floater:draw(round(COWORKER_X - 60 - math.max(0, self.t - 0.3) * 150), FLOOR - round(level) - 42 + round(math.sin(self.t * 5) * 3))
    for x = 0, 392, 8 do
        local top = FLOOR - round(level + 3 * math.sin(x * 0.06 + self.t * 7))
        gfx.setPattern(Pattern.mid)
        gfx.fillRect(x, top, 8, 240 - top)
        gfx.setColor(gfx.kColorBlack)
        gfx.fillRect(x, top, 8, 2)
    end
end

-- The floors above, for throws that go past the ceiling
local function drawUpstairs(climb)
    gfx.setColor(gfx.kColorBlack)
    for i = 1, climb // STOREY + 1 do
        local y = 40 - i * STOREY + 110 -- the ceiling between one floor and the next
        gfx.setPattern(Pattern.mid)
        gfx.fillRect(0, y, 400, 12)
        gfx.setColor(gfx.kColorBlack)
        gfx.fillRect(0, y - 3, 400, 3)
        gfx.fillRect(0, y + 12, 400, 2)
        if S.floors[i] then text(Fonts.sign, S.floors[i], 24, y - 60) end
    end
end

function Cooler:draw()
    -- Follow a high throw up the building
    local climb = 0
    if self.state == "flying" then
        local _, y = self:flight()
        climb = round(math.max(0, 62 - y))
    end
    gfx.setDrawOffset(0, climb)
    background:draw(0, 0)
    if climb > 0 then drawUpstairs(climb) end
    local state, flood = self.state, self.outcome == "flood"
    local up = (self.left + self.right) / 2

    -- Clap: hands together for a moment, then never again
    local clapping = self.outcome == "perfect" and self.t > 0.9 and self.t < 1.15
    if not flood then people:getImage(clapping and 2 or 1):draw(COWORKER_X - 32, FLOOR - 114) end
    if self.outcome == "perfect" and self.t > 0.9 then
        text(Fonts.small, S.clap, COWORKER_X, 78, "center")
    end
    if state == "done" and (self.outcome == "perfect" or self.outcome == "seated") then
        self:drawJug(COOLER_X, SEAT_Y, 180)
    elseif self.outcome == "crooked" then
        self:drawJug(COOLER_X, SEAT_Y - 4, self.angle)
    end
    coolerImage:draw(COOLER_X - 32, FLOOR - 82)
    if self.outcome == "crooked" then -- it leaks
        gfx.setColor(gfx.kColorBlack)
        for i = 0, 5 do
            local fall = (self.t * 1.5 + i / 6) % 1
            gfx.fillRect(COOLER_X - 34 + i % 2 * 66, 134 + round(fall * 78), 2, 6)
        end
    end

    if state == "lifting" or self.outcome == "dropped" then
        local shake = 0
        if state == "lifting" and up > 0.02 then shake = math.floor(self.t * 25) % 2 end
        self:drawYou(self.outcome == "dropped" and SHOCK or up > 0.02 and STRAIN or CALM, shake)
        local x, y = YOU + shake, GROUND_Y + (TOP_Y - GROUND_Y) * up
        local tilt = (self.left - self.right) * 110
        if self.outcome == "dropped" then x, y, tilt = YOU + 44, GROUND_Y + 8, 90 end
        self:drawJug(x, y, tilt)
        if self.outcome ~= "dropped" then
            local reach = GROUND_Y - TOP_Y
            drawArm(-1, x - 23, round(GROUND_Y + 8 - reach * self.left))
            drawArm(1, x + 23, round(GROUND_Y + 8 - reach * self.right))
        end
    else
        local pose = STRAIN
        if state == "done" then pose = (flood or self.outcome == "crooked") and SHOCK or CHEER end
        self:drawYou(pose, 0)
        drawArm(-1, YOU - 26, FLOOR - 98)
        drawArm(1, YOU + 26, FLOOR - 98)
        if state == "flying" then
            local x, y = self:flight()
            self:drawJug(x, y, self.angle)
            if self.held then -- whirling
                gfx.setColor(gfx.kColorBlack)
                gfx.setLineWidth(2)
                for i = 0, 5 do
                    local a, b = math.rad(self.angle + i * 60), math.rad(self.angle + i * 60 + 24)
                    gfx.drawLine(x + math.sin(a) * 44, y - math.cos(a) * 44, x + math.sin(b) * 44, y - math.cos(b) * 44)
                end
                gfx.setLineWidth(1)
            end
        elseif flood then
            self:drawFlood()
            self:drawJug(COOLER_X + 20 - self.t * 30, FLOOR - 40 + math.sin(self.t * 4) * 3, 90 + math.sin(self.t * 3) * 12)
        end
    end

    gfx.setDrawOffset(0, 0)
    if state == "done" then
        banner(self.message, 200, 8)
    elseif state == "lifting" then
        if self.t < 2 and self.lifting < 2 then
            banner(S.jugs[self.jug], 200, 8)
        elseif math.abs(self.left - self.right) > UNEVEN * 0.85 then
            banner(S.uneven, 200, 8)
        elseif self.lifting > LIFT_TIME - 4 then
            banner(string.format(S.hurry, math.ceil(LIFT_TIME - self.lifting)), 200, 8)
        end
    elseif state == "flying" and self.jug == 1 then
        banner(S.spin, 308, 8)
    end
end

Schedule.register("cooler", Cooler)
