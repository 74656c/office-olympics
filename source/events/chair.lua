-- CHAIR SPRINT: ride an office chair to the exit, seen from above. The crank
-- spins the chair, the D-pad kicks off the way it's facing. Left thumb on the
-- D-pad, right hand on the crank: nothing here needs A or B.
-- Distances are in pixels, angles in degrees with 0 up and 90 right.
local gfx <const> = playdate.graphics
local S <const> = Strings.chair

Chair = {
    name = S.name,
    crank = true,
    help = S.help,
}
Chair.__index = Chair

local chairs = gfx.imagetable.new("images/chair")       -- 24 directions sitting, then 24 kicking
local things = gfx.imagetable.new("images/chair-things") -- same order as THINGS
local wetSign = gfx.image.new("images/wet-floor")

-- Tuning --------------------------------------------------------------
local STRETCH <const> = 850      -- length of each kind of floor
-- glide: seconds the chair keeps its speed for, roughly. pull: downhill push.
-- gap: distance between obstacles, shortest and longest
local FLOORS = {
    { name = "tiles", glide = 1.2, pull = 0, gap = { 300, 360 } },
    { name = "carpet", glide = 0.75, pull = 0, gap = { 280, 340 } },
    { name = "wet", glide = 3, pull = 0, gap = { 320, 380 } },
    { name = "ramp", glide = 2, pull = 110, gap = { 340, 400 } },
}
local KICK <const> = 130         -- speed gained from a full kick
local RECOVER <const> = 0.7      -- seconds until the next kick is a full one
local TOP <const> = 300          -- fastest the chair can go
local BOUNCE <const> = 0.45      -- speed kept when you hit something
local DIZZY <const> = 0.55       -- seconds of spinning after a crash, with no kicking
local WALKERS_FROM <const> = 2   -- people wander about from this floor onward
local FAST_TIME <const> = 22     -- finish by now for 1000 points
local SLOW_TIME <const> = 40     -- time's up
local FINISH_POINTS <const> = 300 -- the least you get for reaching the exit
------------------------------------------------------------------------

local LENGTH <const> = STRETCH * #FLOORS
local TOP_WALL <const>, BOTTOM_WALL <const> = 34, 232 -- edges of the corridor
local LANES = { 68, 133, 198 }
local CHAIR_R <const> = 17       -- against the walls
local NEAR_MISS <const> = 4      -- obstacles forgive this much of a clip
local CHAIR_X <const> = 90       -- where the chair sits on screen
-- What's in the way: size, and which words it says when you hit it
local THINGS = {
    { r = 20, words = S.crash.plant },
    { r = 23, words = S.crash.copier },
    { r = 22, words = S.crash.boxes },
    { r = 18, words = S.crash.coworker },
    { r = 18, words = S.crash.boss },
}

function Chair.new(rng)
    local self = setmetatable({
        state = "ready", t = 0, clock = 0,
        x = 0, y = LANES[2], vx = 0, vy = 0, angle = 90,
        since = RECOVER, kickTime = 1, dizzy = 0,
        floor = 1, things = {},
    }, Chair)
    -- Rows of obstacles, each with one clear lane, never the same one twice running.
    -- The first floor is a warm-up, with a single thing in each row
    local x, clear = 380, rng:int(1, 3)
    while x < LENGTH - 160 do
        local floor = clamp(x // STRETCH + 1, 1, #FLOORS)
        clear = (clear + rng:int(1, 2) - 1) % 3 + 1
        if floor >= WALKERS_FROM and rng:next() < 0.35 then
            -- One person wandering from wall to wall
            self.things[#self.things + 1] = { kind = rng:int(4, 5), x = x, y = LANES[2], pace = rng:range(1, 1.5), phase = rng:range(0, 6) }
        else
            local only = floor == 1 and (clear + rng:int(0, 1)) % 3 + 1
            for lane = 1, 3 do
                if lane ~= clear and (not only or lane == only) then
                    self.things[#self.things + 1] = { kind = rng:int(1, 3), x = x + rng:range(-12, 12), y = LANES[lane] }
                end
            end
        end
        local gap = FLOORS[floor].gap
        x = x + rng:range(gap[1], gap[2])
    end
    return self
end

-- 0-1: how strong a kick would be right now
function Chair:power()
    if self.dizzy > 0 then return 0 end
    return clamp(self.since / RECOVER, 0, 1) ^ 1.4
end

function Chair:kick()
    local power = self:power()
    if power == 0 then return end
    local a = math.rad(self.angle)
    self.vx = self.vx + math.sin(a) * KICK * power
    self.vy = self.vy - math.cos(a) * KICK * power
    self.since, self.kickTime = 0, 0
    Sfx.play(power > 0.6 and "chairKick" or "chairKickWeak")
end

function Chair:hit(thing, nx, ny)
    -- Bounce straight off it, always with a bit of a shove
    local into = self.vx * nx + self.vy * ny
    if into < 0 then
        self.vx = (self.vx - 2 * into * nx) * BOUNCE
        self.vy = (self.vy - 2 * into * ny) * BOUNCE
    end
    self.vx, self.vy = self.vx + nx * 40, self.vy + ny * 40
    if self.dizzy <= 0 then
        self.dizzy = DIZZY
        local words = THINGS[thing.kind].words
        thing.says, thing.sayTime = words[math.random(#words)], 1
        Sfx.play(thing.kind >= 4 and "chairHitPerson" or "chairCrash")
    end
end

function Chair:roll(dt)
    local floor = FLOORS[self.floor]
    local keep = math.max(0, 1 - dt / floor.glide)
    self.vx = self.vx * keep + floor.pull * dt
    self.vy = self.vy * keep
    local speed = math.sqrt(self.vx * self.vx + self.vy * self.vy)
    if speed > TOP then
        self.vx, self.vy = self.vx * TOP / speed, self.vy * TOP / speed
    end
    self.x, self.y = self.x + self.vx * dt, self.y + self.vy * dt

    -- Walls just nudge you back
    local low, high = TOP_WALL + CHAIR_R, BOTTOM_WALL - CHAIR_R
    if self.y < low or self.y > high then
        self.y = clamp(self.y, low, high)
        if math.abs(self.vy) > 50 then Sfx.play("chairBump") end
        self.vy = -self.vy * 0.4
    end
    if self.x < 0 then self.x, self.vx = 0, math.abs(self.vx) * 0.4 end

    for _, thing in ipairs(self.things) do
        local dx, dy = self.x - thing.x, self.y - thing.y
        local reach = CHAIR_R - NEAR_MISS + THINGS[thing.kind].r
        if math.abs(dx) < reach and dx * dx + dy * dy < reach * reach then
            local d = math.max(1, math.sqrt(dx * dx + dy * dy))
            self.x, self.y = thing.x + dx / d * reach, clamp(thing.y + dy / d * reach, low, high)
            self:hit(thing, dx / d, dy / d)
        end
    end
end

function Chair:finish(home)
    self.state, self.t = "over", 0
    if home then
        local late = clamp((self.clock - FAST_TIME) / (SLOW_TIME - FAST_TIME), 0, 1)
        self.points = round(1000 - (1000 - FINISH_POINTS) * late)
    else
        self.points = round(FINISH_POINTS * clamp(self.x / LENGTH, 0, 1))
    end
    self.home = home
    self.message = string.format(home and S.finished or S.tooLate, self.points)
    Sfx.play(home and "chairFinish" or "chairTooLate")
end

function Chair:update(dt)
    self.t = self.t + dt
    self.since, self.kickTime = self.since + dt, self.kickTime + dt
    self.dizzy = math.max(0, self.dizzy - dt)
    self.angle = playdate.getCrankPosition() -- the chair points where the crank does
    for _, thing in ipairs(self.things) do
        if thing.pace then
            thing.y = LANES[2] + (LANES[3] - LANES[2]) * math.sin(self.t * thing.pace + thing.phase)
        end
        if thing.sayTime then thing.sayTime = thing.sayTime - dt end
    end

    local kicked = playdate.buttonJustPressed(playdate.kButtonUp) or playdate.buttonJustPressed(playdate.kButtonDown)
        or playdate.buttonJustPressed(playdate.kButtonLeft) or playdate.buttonJustPressed(playdate.kButtonRight)
    if self.state == "ready" then
        if self.t > 0.4 and kicked or self.t > 6 then
            self.state = "rolling"
            if kicked then self:kick() end
        end
    elseif self.state == "rolling" then
        self.clock = self.clock + dt
        if kicked then self:kick() end
        self:roll(dt)
        local floor = clamp(math.floor(self.x / STRETCH) + 1, 1, #FLOORS)
        if floor > self.floor then
            self.floor, self.floorTime = floor, 0
            Sfx.play("chairNewFloor")
        end
        if self.floorTime then self.floorTime = self.floorTime + dt end
        if self.x >= LENGTH then
            self:finish(true)
        elseif self.clock >= SLOW_TIME then
            self:finish(false)
        end
    else
        -- Roll on out of the door
        self.vx, self.vy = self.vx * math.max(0, 1 - dt), self.vy * math.max(0, 1 - 4 * dt)
        self.x = self.x + self.vx * dt
        if self.t > 2.4 or (self.t > 0.8 and playdate.buttonJustPressed(playdate.kButtonA)) then
            Game.eventDone(Chair, self.points, self.home and string.format(S.note, self.clock) or S.noteFailed)
        end
    end
end

-- Each floor has its own look, so you can see a change coming
function Chair:drawFloor(cam)
    local height = BOTTOM_WALL - TOP_WALL
    for i, floor in ipairs(FLOORS) do
        local left = math.max(0, (i - 1) * STRETCH - cam)
        local right = math.min(400, i * STRETCH - cam)
        if i == 1 and cam < 0 then left = 0 end
        if right > left then
            gfx.setClipRect(left, TOP_WALL, right - left, height)
            gfx.setColor(gfx.kColorBlack)
            if floor.name == "tiles" then
                for x = -(cam % 66), 400, 66 do gfx.fillRect(x, TOP_WALL, 1, height) end
                for y = TOP_WALL + 66, BOTTOM_WALL - 1, 66 do gfx.fillRect(left, y, right - left, 1) end
            elseif floor.name == "carpet" then
                gfx.setPattern(Pattern.light)
                gfx.fillRect(left, TOP_WALL, right - left, height)
            elseif floor.name == "wet" then
                gfx.setLineWidth(2)
                for x = -(cam % 90) - 90, 400, 90 do -- shiny streaks
                    gfx.drawLine(x + 40, 60, x + 58, 42)
                    gfx.drawLine(x + 48, 66, x + 72, 42)
                    gfx.drawLine(x, 160, x + 18, 142)
                    gfx.drawLine(x + 60, 222, x + 78, 204)
                    gfx.drawLine(x + 68, 226, x + 90, 204)
                end
            else
                gfx.setLineWidth(3)
                for x = -(cam % 80) - 80, 400, 80 do -- arrows pointing downhill
                    for _, y in ipairs(LANES) do
                        gfx.drawLine(x, y - 14, x + 14, y)
                        gfx.drawLine(x + 14, y, x, y + 14)
                    end
                end
            end
            gfx.setLineWidth(1)
            gfx.clearClipRect()
        end
        if i > 1 and right > 0 and (i - 1) * STRETCH - cam < 400 then
            gfx.setColor(gfx.kColorBlack)
            gfx.fillRect((i - 1) * STRETCH - cam, TOP_WALL, 4, height)
            if floor.name == "wet" then wetSign:draw((i - 1) * STRETCH - cam + 8, TOP_WALL + 4) end
        end
    end
    -- Chequered finish, and the way out
    local fx = LENGTH - cam
    if fx < 400 then
        gfx.setColor(gfx.kColorWhite)
        gfx.fillRect(fx, TOP_WALL, 400 - fx + 20, height)
        gfx.setColor(gfx.kColorBlack)
        for row = 0, 16 do
            gfx.fillRect(fx + row % 2 * 12, TOP_WALL + row * 12, 12, math.min(12, BOTTOM_WALL - TOP_WALL - row * 12))
        end
        for i = 1, #S.exit do
            text(Fonts.big, S.exit:sub(i, i), fx + 90, TOP_WALL - 2 + (i - 1) * 48, "center")
        end
    end
    gfx.setColor(gfx.kColorBlack)
    gfx.fillRect(0, TOP_WALL - 4, 400, 4)
    gfx.fillRect(0, BOTTOM_WALL, 400, 8)
end

-- Which way a kick would send you. It grows back as you recover
function Chair:drawArrow(x, y)
    local a, power = math.rad(self.angle), self:power()
    if power < 0.1 then return end
    local dx, dy = math.sin(a), -math.cos(a)
    local from, to = 34, 38 + 24 * power
    local tx, ty = x + dx * to, y + dy * to
    local function head(size) -- triangle at the tip
        gfx.fillTriangle(tx + dx * size, ty + dy * size, tx - dy * size * 0.8, ty + dx * size * 0.8, tx + dy * size * 0.8, ty - dx * size * 0.8)
    end
    gfx.setColor(gfx.kColorWhite)
    gfx.setLineWidth(9)
    gfx.drawLine(x + dx * from, y + dy * from, tx, ty)
    head(16)
    gfx.setColor(gfx.kColorBlack)
    gfx.setLineWidth(4)
    gfx.drawLine(x + dx * from, y + dy * from, tx, ty)
    head(11)
    gfx.setLineWidth(1)
end

function Chair:draw()
    local cam = round(self.x) - CHAIR_X
    if self.state == "over" and self.home then cam = LENGTH - CHAIR_X end
    self:drawFloor(cam)
    for _, thing in ipairs(self.things) do
        local x = round(thing.x) - cam
        if x > -40 and x < 440 then
            local wobble = thing.sayTime and thing.sayTime > 0.7 and math.floor(self.t * 30) % 2 * 4 - 2 or 0
            things:getImage(thing.kind):draw(x - 32 + wobble, round(thing.y) - 32)
        end
    end

    local x, y = round(self.x) - cam, round(self.y)
    if self.state ~= "over" then self:drawArrow(x, y) end
    -- A crash spins the chair twice round before it settles
    local facing = (self.angle + 720 * (self.dizzy / DIZZY) ^ 2) % 360
    local frame = round(facing / 15) % 24 + 1
    if self.kickTime < 0.25 then frame = frame + 24 end
    chairs:getImage(frame):draw(x - 32, y - 32)

    for _, thing in ipairs(self.things) do
        if thing.sayTime and thing.sayTime > 0 then
            -- On the far side from the chair, so it doesn't cover it
            local ty = round(thing.y) + (self.y < thing.y and 26 or -50)
            banner(thing.says, clamp(round(thing.x) - cam, 60, 340), clamp(ty, TOP_WALL + 2, 206), Fonts.small)
        end
    end

    -- How far to go, or what the floor is about to do to you
    if self.state == "rolling" and self.floorTime and self.floorTime < 1.8 then
        banner(S.floors[self.floor], 155, 1)
    elseif self.state == "over" then
        banner(self.message, 155, 1)
    else
        gfx.setColor(gfx.kColorBlack)
        gfx.fillRect(14, 14, 280, 3)
        for i = 1, #FLOORS - 1 do gfx.fillRect(14 + 280 * i // #FLOORS, 9, 2, 13) end
        gfx.fillRect(290, 6, 12, 19)
        gfx.fillCircleAtPoint(14 + round(280 * clamp(self.x / LENGTH, 0, 1)), 15, 7)
    end
    text(Fonts.body, string.format(S.timer, self.clock), 392, 6, "right")

    if self.state == "ready" then
        banner(S.ready, 200, 44)
    end
end

Schedule.register("chair", Chair)
