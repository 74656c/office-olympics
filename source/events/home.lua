-- HOME TIME: 5:00, and the coat rack throws your hat, coat and umbrella back,
-- one at a time. Tilt the Playdate to run underneath. One chance at each, and
-- you go home in whatever you catch. The D-pad runs too, for the Simulator.
local gfx <const> = playdate.graphics
local S <const> = Strings.home

HomeTime = {
    name = S.name,
    help = S.help,
}
HomeTime.__index = HomeTime

local background = gfx.image.new("images/home-hall")
local rack = gfx.image.new("images/coat-rack")
local things = gfx.imagetable.new("images/hat-things") -- hat, coat, umbrella: 24 directions each
local openUmbrella = gfx.image.new("images/umbrella-open")
local covered = gfx.imagetable.new("images/hat-coworker") -- the second one is somebody under a coat
local you = gfx.imagetable.new("images/home-runner") -- 6 poses, for each mix of hat, coat and umbrella
local STAND <const>, HOP <const>, POSES <const> = 5, 6, 6 -- 1 to 4 are the run

-- Tuning --------------------------------------------------------------
local TOP_SPEED <const> = 240    -- pixels a second
local LEVEL <const> = 3          -- tilting less than this many degrees is standing still
local FULL_TILT <const> = 16     -- and this much is flat out
local STEADY <const> = 0.08      -- seconds of smoothing, so shaky hands don't matter
local GRIP <const> = 9           -- how quickly you reach the speed you're asking for; lower slides more
local RATTLE <const> = 0.7       -- seconds of warning before each one
-- catch: how far off you can be, in pixels
local HAT_FLOAT <const>, HAT_CATCH <const> = 3.8, 30          -- seconds it floats down for
local HAT_SWOOP, HAT_PACE <const> = { 60, 85 }, 1.9           -- half the width of its swoops, and how quick they are
local COAT_WAIT <const>, COAT_DROP <const>, COAT_CATCH <const> = 1.0, 0.7, 32 -- out of sight, then falling
local COAT_FAR = { 130, 185 }                                 -- how far you have to run for it
local UMBRELLA_FLOAT = { 2.2, 3.2 }                           -- seconds before it snaps shut
local UMBRELLA_SWAY <const>, UMBRELLA_PACE <const> = 60, 1.9
local UMBRELLA_DROP <const>, UMBRELLA_CATCH <const> = 0.65, 28
local CLEAN <const> = 9          -- this close is a perfect catch
local POINTS <const>, JUST <const>, BONUS <const> = 300, 140, 100 -- perfect, barely, and for all three
------------------------------------------------------------------------

local HAT <const>, COAT <const>, UMBRELLA <const> = 1, 2, 3
local CATCHES = { HAT_CATCH, COAT_CATCH, UMBRELLA_CATCH }
local FLOOR <const> = 216
local HEAD <const> = 132                     -- things are caught at this height
local RACK_X <const>, LEFT <const>, RIGHT <const> = 200, 40, 360
local HOOKS = { { -14, 66 }, { -18, 108 }, { -44, 186 } } -- where each one waits, from the foot of the rack
local RISE <const> = 0.6                     -- seconds from the rack to off the top of the screen
local GONE <const> = -40                     -- off the top

function HomeTime.new(rng)
    playdate.startAccelerometer()
    local self = setmetatable({
        rng = rng, state = "ready", t = 0, clock = 0, x = RACK_X, speed = 0, held = 0, level = 0, steps = 0, way = 1,
        which = 0, wearing = {}, missed = {}, points = 0, caught = 0,
    }, HomeTime)
    return self
end

function HomeTime:nextThing()
    self.which = self.which + 1
    self.state, self.t = "rattling", 0
    Sfx.play("homeRattle")
end

-- Decide where it goes. Nothing lands by the rack, so standing still never works
function HomeTime:launch()
    self.state, self.t = "flying", 0
    local rng, side = self.rng, self.rng:next() < 0.5 and -1 or 1
    if self.which == HAT then
        self.swoop = rng:range(HAT_SWOOP[1], HAT_SWOOP[2])
        self.landX = RACK_X + side * rng:range(60, 150)
        self.swoop = self.swoop * -side -- swoops across the middle
        self.falls, self.lands = RISE, RISE + HAT_FLOAT
    elseif self.which == COAT then
        local far = rng:range(COAT_FAR[1], COAT_FAR[2])
        if self.x + side * far > RIGHT or self.x + side * far < LEFT then side = -side end
        self.landX = clamp(self.x + side * far, LEFT, RIGHT)
        self.falls = RISE + COAT_WAIT
        self.lands = self.falls + COAT_DROP
    else
        self.landX = RACK_X + side * rng:range(50, 85)
        self.falls = RISE + rng:range(UMBRELLA_FLOAT[1], UMBRELLA_FLOAT[2]) -- when it snaps shut
        self.lands = self.falls + UMBRELLA_DROP
    end
    Sfx.play("homeFling")
end

-- Where it is over the floor now, and how high. No height means it's out of sight
function HomeTime:whereabouts()
    local t, x, y = self.t, self.landX, nil
    if self.which == HAT then
        local left = math.max(0, self.lands - math.max(t, RISE))
        x = x + self.swoop * (1 - math.cos(left * HAT_PACE))
        if t >= RISE then y = GONE + (HEAD - GONE) * (t - RISE) / HAT_FLOAT end
    elseif self.which == COAT then
        local down = (t - self.falls) / COAT_DROP
        if down > 0 then y = GONE + (HEAD - GONE) * down * down end
    else
        x = x + UMBRELLA_SWAY * math.sin(math.max(0, self.falls - math.max(t, RISE)) * UMBRELLA_PACE)
        if t >= self.falls then
            local down = (t - self.falls) / UMBRELLA_DROP
            y = 62 + (HEAD - 62) * down * down
        elseif t >= RISE then
            y = GONE + (62 - GONE) * math.min(1, (t - RISE) / 0.7) + 4 * math.sin(t * 5)
        end
    end
    if t < RISE then
        local up, hook = t / RISE, HOOKS[self.which]
        local from = RACK_X + hook[1]
        return from + (x - from) * up * 0.6, hook[2] + (GONE - hook[2]) * up, x
    end
    return x, y, x
end

-- Degrees of tilt, right side down is positive. However you hold it at the
-- start counts as level
function HomeTime:tilt(dt)
    local gx = playdate.readAccelerometer() -- only the first value matters
    local device = math.deg(math.asin(clamp(gx or 0, -1, 1)))
    self.held = self.held + (device - self.held) * math.min(1, dt / STEADY)
    if self.state == "ready" then self.level = clamp(self.held, -15, 15) end
    if playdate.buttonIsPressed(playdate.kButtonLeft) then return -FULL_TILT end
    if playdate.buttonIsPressed(playdate.kButtonRight) then return FULL_TILT end
    return self.held - self.level
end

function HomeTime:run(dt, want)
    self.speed = self.speed + (want - self.speed) * math.min(1, GRIP * dt)
    self.x = self.x + self.speed * dt
    if self.state ~= "leaving" and (self.x < 20 or self.x > 380) then self.x, self.speed = clamp(self.x, 20, 380), 0 end
    if math.abs(self.speed) > 15 then self.way = self.speed < 0 and -1 or 1 end
    local before = math.floor(self.steps)
    self.steps = self.steps + math.abs(self.speed) * dt / 16
    if math.floor(self.steps) // 2 ~= before // 2 then Sfx.play("homeStep") end
end

function HomeTime:land()
    local which, off = self.which, math.abs(self.x - self.landX)
    self.state, self.t, self.under = "landed", 0, false
    if off <= CATCHES[which] then
        local rough = clamp((off - CLEAN) / (CATCHES[which] - CLEAN), 0, 1)
        local points = round(POINTS - (POINTS - JUST) * rough)
        self.wearing[which], self.caught, self.points = true, self.caught + 1, self.points + points
        self.message = string.format(rough == 0 and S.perfect[which] or S.caught[which], points)
        Sfx.play(rough == 0 and "homePerfect" or "homeCatch")
    else
        self.message = S.missed[which]
        if which == COAT and off < 60 then -- nearly: it comes down over your head
            self.under, self.message = true, S.under
        end
        self.missed[which] = self.landX
        Sfx.play(which == UMBRELLA and "homeStick" or "homeFloor")
    end
end

function HomeTime:leave()
    self.state, self.t = "leaving", 0
    if self.caught == 3 then self.points = self.points + BONUS end
    self.message = string.format(S.outfits[self.caught + 1], self.points)
    playdate.stopAccelerometer()
    Sfx.play(self.caught >= 2 and "homeDone" or "homeDoneBadly")
end

function HomeTime:update(dt)
    self.t, self.clock = self.t + dt, self.clock + dt
    if self.state == "leaving" then
        if self.t > 0.7 then self:run(dt, -TOP_SPEED * 0.8) end
        if (self.x < -50 and self.t > 2.2) or (self.t > 0.7 and playdate.buttonJustPressed(playdate.kButtonA)) then
            Game.eventDone(HomeTime, self.points, self.caught == 3 and S.noteAll or string.format(S.note, self.caught))
        end
        return
    end
    local tilt, want = self:tilt(dt), 0
    if self.state == "ready" then
        if self.t > 1.3 then self:nextThing() end
        return
    end
    if self.under and self.t < 1.5 then
        want = 70 * math.sin(self.t * 6) -- you can't see a thing
    elseif math.abs(tilt) > LEVEL then
        want = clamp((math.abs(tilt) - LEVEL) / (FULL_TILT - LEVEL), 0, 1) * (tilt < 0 and -1 or 1) * TOP_SPEED
    end
    self:run(dt, want)
    if self.state == "rattling" then
        if self.t > RATTLE then self:launch() end
    elseif self.state == "flying" then
        if self.which == UMBRELLA and not self.popped and self.t > RISE then
            self.popped = true
            Sfx.play("homePop")
        elseif self.popped and not self.snapped and self.t > self.falls then
            self.snapped = true
            Sfx.play("homeSnap")
        end
        if self.t >= self.lands then self:land() end
    elseif self.t > 1.7 then
        if self.which < UMBRELLA then self:nextThing() else self:leave() end
    end
end

-- facing: 0 is the right way up for the hat; the way it points for the others
local function drawThing(which, x, y, facing)
    things:getImage((which - 1) * 24 + round(facing / 15) % 24 + 1):draw(round(x) - 32, round(y) - 32)
end

function HomeTime:drawFlying()
    local x, y, over = self:whereabouts()
    if self.t > RISE then -- the shadow, growing as it gets closer
        local half = round(8 + 20 * (self.t - RISE) / (self.lands - RISE))
        gfx.setColor(gfx.kColorBlack)
        gfx.fillRect(round(over) - half + 4, FLOOR + 4, 2 * half - 8, 2)
        gfx.fillRect(round(over) - half, FLOOR + 6, 2 * half, 4)
        gfx.fillRect(round(over) - half + 4, FLOOR + 10, 2 * half - 8, 2)
    end
    if not y then return end
    if self.t < RISE then
        drawThing(self.which, x, y, self.which == UMBRELLA and 0 or self.t * 700)
    elseif self.which == HAT then
        drawThing(HAT, x, y, 18 * math.sin(self.t * 4))
    elseif self.which == COAT then
        drawThing(COAT, x, y, 180 + 14 * math.sin(self.t * 20))
    elseif self.t < self.falls then
        -- It shivers just before it snaps shut
        local shiver = self.falls - self.t < 0.35 and math.floor(self.t * 40) % 2 * 6 - 3 or 0
        openUmbrella:draw(round(x) - 32 + shiver, round(y) - 32)
    else
        drawThing(UMBRELLA, x, y, 180)
    end
end

function HomeTime:draw()
    background:draw(0, 0)
    -- What's still on the rack. The next one rattles before it goes
    for which = HAT, UMBRELLA do
        if which > self.which or (which == self.which and self.state == "rattling") then
            local shake = which == self.which and math.floor(self.t * 40) % 2 * 6 - 3 or 0
            local hook = HOOKS[which]
            if which == HAT then drawThing(HAT, RACK_X + hook[1] + shake, hook[2] - 4, 0)
            else drawThing(which, RACK_X + hook[1] + shake, hook[2] + (which == COAT and 22 or -2), 180) end
        end
    end
    rack:draw(RACK_X - 64 + (self.state == "rattling" and math.floor(self.t * 30) % 2 * 2 - 1 or 0), FLOOR - 168)

    -- What you missed, where it fell
    for which, at in pairs(self.missed) do
        local now = which == self.which and self.state == "landed"
        if not (now and self.under and self.t < 1.5) then
            local down = now and not self.under and math.min(1, self.t / 0.15) or 1
            if which == UMBRELLA then -- stuck in the floor, twanging
                drawThing(UMBRELLA, at, HEAD + (FLOOR - 24 - HEAD) * down, 180 + (now and 30 * math.exp(-4 * self.t) * math.sin(self.t * 40) or 0))
            else
                drawThing(which, at, HEAD + (FLOOR - (which == HAT and 10 or 16) - HEAD) * down, which == HAT and 0 or 90)
            end
        end
    end

    local x = round(self.x)
    if self.under and self.state == "landed" and self.t < 1.5 then
        covered:getImage(2):draw(x - 32, FLOOR - 112)
    else
        local pose, up = STAND, 0
        local wearing = (self.wearing[HAT] and 1 or 0) + (self.wearing[COAT] and 2 or 0) + (self.wearing[UMBRELLA] and 4 or 0)
        if self.state == "landed" and self.wearing[self.which] and self.t < 0.45 then
            pose, up = HOP, round(16 * math.sin(self.t / 0.45 * math.pi))
        elseif math.abs(self.speed) > 20 then
            pose = math.floor(self.steps) % 4 + 1
            up = math.floor(self.steps) % 2
        end
        you:getImage(wearing * POSES + pose):draw(x - 45, FLOOR - 108 - up, self.way < 0 and gfx.kImageFlippedX or gfx.kImageUnflipped)
    end
    if self.state == "flying" then self:drawFlying() end

    if self.state == "ready" then banner(S.ready, 200, 8)
    elseif self.state == "rattling" then banner(S.next[self.which], 200, 8)
    elseif self.state == "landed" or self.state == "leaving" then banner(self.message, 200, 8) end
end

Schedule.register("home", HomeTime)
