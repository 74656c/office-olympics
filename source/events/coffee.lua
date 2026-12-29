-- COFFEE CARRY: hold A to walk a very full mug back to your desk. Walking
-- makes the coffee creep up one side; tilt the other way to ease it back.
-- Office noises make you jump: stop walking before they go off.
-- The D-pad tilts too, for testing in the Simulator.
local gfx <const> = playdate.graphics
local S <const> = Strings.coffee

Coffee = {
    name = S.name,
    help = S.help,
}
Coffee.__index = Coffee

local far = gfx.image.new("images/office-far")
local cubicles = gfx.image.new("images/cubicles")
local mug = gfx.image.new("images/glass-mug")
local pictures = gfx.imagetable.new("images/startle")
local burst = gfx.image.new("images/burst")

-- Same order as the pictures. words = { warning, bang }
local STARTLES = {
    { words = S.phone, warn = "warnPhone", bang = "startlePhone" },
    { words = S.door, warn = "warnDoor", bang = "startleDoor" },
    { words = S.sneeze, warn = "warnSneeze", bang = "startleSneeze" },
    { words = S.printer, warn = "warnPrinter", bang = "startlePrinter" },
    { words = S.fax, warn = "warnFax", bang = "startleFax" },
    { words = S.elevator, warn = "warnElevator", bang = "startleElevator" },
}

-- Tuning --------------------------------------------------------------
local LENGTH <const> = 40       -- metres to your desk
local WALK <const> = 2.4        -- top speed, metres per second
local CREEP <const> = 14         -- how fast walking tips the coffee, degrees per second
local TILT_POWER <const> = 1.5  -- how strongly tilting brings it back
local STEADY <const> = 0.1      -- seconds of smoothing, so shaky hands don't slosh it
local SETTLE <const> = 0.3      -- how much it levels itself while you walk...
local SETTLE_STILL <const> = 2  -- ...and while you stand still
local CHANGE_MIN <const>, CHANGE_MAX <const> = 1.6, 2.8 -- seconds before it creeps a new way
local SPILL <const> = 0.045     -- coffee lost per second for each pixel over the rim
local JUMP <const> = 100        -- how hard you jump at a noise, degrees per second...
local JUMP_TIME <const> = 0.25  -- ...for this long
local JUMP_STILL <const> = 0.15 -- how much of that you get when standing still
local WARNING <const> = 1.2     -- seconds of warning before the bang
local GAP_MIN <const>, GAP_MAX <const> = 7, 10 -- metres between noises
local FAST_TIME <const> = 19    -- arrive by now for full time points
local COLD_TIME <const> = 40    -- coffee is cold: the walk ends
local HALF_MUG <const> = 0.5    -- this much coffee or less is worth nothing
local TIME_SHARE <const> = 0.4  -- how much of the score depends on time
------------------------------------------------------------------------

local MUG_X <const>, MUG_Y <const> = 121, 70 -- where the mug is drawn
local INNER_X <const>, INNER_Y <const> = 24, 8 -- the inside, within the picture
local INNER_W <const>, INNER_H <const> = 110, 110
local FULL_LEVEL <const> = 97   -- coffee height at the start, in pixels

function Coffee.new(rng)
    playdate.startAccelerometer()
    local self = setmetatable({
        rng = rng, state = "ready", t = 0, clock = 0,
        x = 0, speed = 0, coffee = 1,
        surface = 0, swing = 0,        -- slope of the coffee, and how fast it's changing
        lean = 0, leanTo = 0, leanTime = 0,
        held = 0, level = 0,           -- how the Playdate is tilted now, and at the start
        jolt = 0,                      -- how much the hand is shaking from a fright
        pad = 0, drops = {}, stride = 0,
    }, Coffee)
    -- Noises wait at fixed spots along the way, never the same one twice running
    self.noises = {}
    local at, kind = rng:range(7, 9), rng:int(1, #STARTLES)
    while at < LENGTH - 4 do
        self.noises[#self.noises + 1] = { at = at, kind = kind, side = rng:next() < 0.5 and -1 or 1 }
        at = at + rng:range(GAP_MIN, GAP_MAX)
        kind = (kind + rng:int(1, #STARTLES - 1) - 1) % #STARTLES + 1
    end
    return self
end

-- Degrees the player is tilting. Positive = right side down.
function Coffee:tilt(dt)
    local gx = playdate.readAccelerometer() -- only the first value matters
    local device = math.deg(math.asin(clamp(gx or 0, -1, 1)))
    self.held = self.held + (device - self.held) * math.min(1, dt / STEADY)
    -- However you were holding it when you set off counts as level
    if self.state == "ready" then self.level = clamp(self.held, -15, 15) end
    if playdate.buttonIsPressed(playdate.kButtonLeft) then
        self.pad = math.max(-30, self.pad - 70 * dt)
    elseif playdate.buttonIsPressed(playdate.kButtonRight) then
        self.pad = math.min(30, self.pad + 70 * dt)
    else
        self.pad = self.pad * math.max(0, 1 - 6 * dt)
    end
    return clamp(self.held - self.level + self.pad, -40, 40)
end

function Coffee:walk(dt)
    self.clock = self.clock + dt
    if playdate.buttonIsPressed(playdate.kButtonA) then
        self.speed = math.min(WALK, self.speed + 2.5 * dt)
    else
        self.speed = math.max(0, self.speed - 4 * dt)
    end
    self.x = self.x + self.speed * dt
    local pace = self.speed / WALK

    -- Every second or so, walking pushes the coffee a new way
    self.leanTime = self.leanTime - dt * (0.3 + 0.7 * pace)
    if self.leanTime <= 0 then
        self.leanTime = self.rng:range(CHANGE_MIN, CHANGE_MAX)
        local side = self.leanTo > 0 and -1 or 1
        if self.rng:next() < 0.25 then side = -side end
        self.leanTo = side * self.rng:range(0.6, 1) * CREEP
    end

    local push = self.leanTo * pace
    for _, n in ipairs(self.noises) do
        if not n.time and self.x > n.at then
            n.time = -WARNING
            Sfx.play(STARTLES[n.kind].warn)
        elseif n.time then
            local before = n.time
            n.time = n.time + dt
            if before < 0 and n.time >= 0 then
                -- Bang! You flinch away from it. Standing still, you barely move
                n.fright = JUMP_STILL + (1 - JUMP_STILL) * pace
                self.jolt = n.fright
                Sfx.play(STARTLES[n.kind].bang)
            end
        end
    end
    self.lean = self.lean + (push - self.lean) * math.min(1, dt * 5)

    local stride = math.floor(self.x / 0.75)
    if stride ~= self.stride then
        self.stride = stride
        Sfx.play("coffeeStep")
    end
end

-- The coffee swings toward wherever gravity and walking send it
function Coffee:slosh(dt, tilt)
    -- Tilt nudges the coffee instead of setting its angle: that keeps it
    -- steady in real, wobbly hands
    local settle = SETTLE + (SETTLE_STILL - SETTLE) * (1 - self.speed / WALK)
    local rate = self.lean + tilt * TILT_POWER - self.surface * settle
    self.swing = self.swing + (rate - self.swing) * math.min(1, dt * 8)
    local jump = 0
    for _, n in ipairs(self.noises) do
        if n.fright and n.time < JUMP_TIME then jump = jump - n.side * JUMP * n.fright end
    end
    self.surface = clamp(self.surface + (self.swing + jump) * dt, -45, 45)

    local edge = self.coffee * FULL_LEVEL + math.tan(math.rad(math.abs(self.surface))) * INNER_W / 2
    local over = edge - INNER_H
    if over > 0 and self.coffee > 0 then
        self.coffee = math.max(0, self.coffee - over * SPILL * dt)
        self.dripTime = (self.dripTime or 0) - dt
        if self.dripTime <= 0 then
            self.dripTime = 0.07
            local side = self.surface > 0 and 1 or -1
            self.drops[#self.drops + 1] = {
                x = 200 + side * (INNER_W / 2 + 4), y = MUG_Y + INNER_Y - 2,
                vx = side * math.random(20, 90), vy = -math.random(30, 110),
            }
            self.spillSound = (self.spillSound or 0) - 1
            if self.spillSound <= 0 then
                self.spillSound = 4
                Sfx.play("coffeeSpill")
            end
        end
    end
end

function Coffee:finish(message)
    self.state, self.t = "over", 0
    local late = clamp((self.clock - FAST_TIME) / (COLD_TIME - FAST_TIME), 0, 1)
    self.points = round(1000 * clamp((self.coffee - HALF_MUG) / (1 - HALF_MUG), 0, 1) * (1 - TIME_SHARE * late))
    if self.x < LENGTH then self.points = round(self.points * self.x / LENGTH) end
    self.message = string.format(message, self.points)
end

function Coffee:update(dt)
    self.t = self.t + dt
    self.jolt = math.max(0, self.jolt - dt * 3)
    local tilt = self:tilt(dt)
    if self.state == "ready" then
        if self.t > 0.6 and playdate.buttonIsPressed(playdate.kButtonA) then self.state = "walking" end
    elseif self.state == "walking" then
        self:walk(dt)
        if self.x >= LENGTH then
            self:finish(S.delivered)
            Sfx.play("coffeeDelivered")
        elseif self.coffee < 0.03 then
            self:finish(S.empty)
            Sfx.play("coffeeRuined")
        elseif self.clock > COLD_TIME then
            self:finish(S.cold)
            Sfx.play("coffeeRuined")
        end
    else
        self.speed = 0
        self.lean = self.lean * math.max(0, 1 - 5 * dt)
        if self.t > 2.4 or (self.t > 0.8 and playdate.buttonJustPressed(playdate.kButtonA)) then
            playdate.stopAccelerometer()
            Game.eventDone(Coffee, self.points, string.format(S.note, round(self.coffee * 100)))
        end
    end
    -- Nothing spills before the walk starts, however the Playdate is held
    if self.state == "walking" then
        self:slosh(dt, tilt)
    else
        self.surface = self.surface * math.max(0, 1 - 4 * dt)
        self.swing = 0
    end

    for i = #self.drops, 1, -1 do
        local d = self.drops[i]
        d.vy = d.vy + 500 * dt
        d.x, d.y = d.x + d.vx * dt, d.y + d.vy * dt
        if d.y > 240 then table.remove(self.drops, i) end
    end
end

function Coffee:drawMug(x, y)
    gfx.setColor(gfx.kColorWhite)
    gfx.fillRect(x + INNER_X, y + INNER_Y, INNER_W, INNER_H)
    gfx.setColor(gfx.kColorBlack)
    local slope = math.tan(math.rad(self.surface))
    local level = self.coffee * FULL_LEVEL
    for cx = 0, INNER_W - 2, 2 do
        local ripple = self.speed * 0.6 * math.sin(cx * 0.16 + self.t * 14)
        local h = round(clamp(level + slope * (cx - INNER_W / 2) + ripple, 0, INNER_H))
        gfx.fillRect(x + INNER_X + cx, y + INNER_Y + INNER_H - h, 2, h)
    end
    mug:draw(x, y)
end

-- The culprit slides in at the side, rattles, then goes off
function Coffee:drawNoise(n)
    if not n.time or n.time > 0.9 then return end
    local banged = n.time >= 0
    local slide = clamp((n.time + WARNING) / 0.2, 0, 1)
    if n.time > 0.7 then slide = 1 - (n.time - 0.7) / 0.2 end
    local cx = 200 + n.side * round(134 + 110 * (1 - slide))
    local rattle = math.floor(self.t * 25) % 2 * (banged and 4 or 2)
    pictures:getImage(n.kind):draw(cx - 38 + rattle, 132)
    local words = STARTLES[n.kind].words
    if banged then
        burst:draw(cx - 70, 44)
        text(Fonts.sign, words[2], cx, 74, "center")
    else
        local w = Fonts.small:getTextWidth(words[1]) + 14
        panel(cx - w // 2, 106, w, 21, 6)
        text(Fonts.small, words[1], cx, 109, "center")
    end
end

function Coffee:draw()
    local cam = round(self.x * 70)
    for x = -(round(cam * 0.5) % 400), 400, 400 do far:draw(x, 0) end
    for x = -(cam % 480), 400, 480 do cubicles:draw(x, 122) end
    gfx.setColor(gfx.kColorWhite)
    gfx.fillRect(0, 212, 400, 28)
    gfx.setColor(gfx.kColorBlack)
    gfx.fillRect(0, 212, 400, 2)

    local bob = round(3 * math.abs(math.sin(self.x / 0.75 * math.pi)))
    local shake = round(self.jolt * 6 * math.sin(self.t * 60))
    self:drawMug(MUG_X + shake, MUG_Y - bob - round(self.jolt * 10))
    for _, n in ipairs(self.noises) do self:drawNoise(n) end
    gfx.setColor(gfx.kColorBlack)
    for _, d in ipairs(self.drops) do gfx.fillCircleAtPoint(d.x, d.y, 3) end

    -- How far to go
    gfx.setColor(gfx.kColorWhite)
    gfx.fillRect(0, 214, 400, 26)
    gfx.setColor(gfx.kColorBlack)
    gfx.fillRect(20, 226, 360, 3)
    gfx.fillRect(374, 217, 16, 20)
    gfx.fillCircleAtPoint(20 + round(350 * clamp(self.x / LENGTH, 0, 1)), 227, 7)
    for _, n in ipairs(self.noises) do gfx.fillRect(20 + round(350 * n.at / LENGTH), 220, 2, 7) end

    panel(6, 2, 118, 27, 5)
    text(Fonts.body, string.format(S.left, round(self.coffee * 100)), 65, 6, "center")
    panel(320, 2, 74, 27, 5)
    text(Fonts.body, string.format(S.timer, self.clock), 357, 6, "center")
    if self.state == "ready" then
        banner(S.ready, 200, 36)
    elseif self.state == "over" then
        banner(self.message, 200, 36)
    end
end

Schedule.register("coffee", Coffee)
