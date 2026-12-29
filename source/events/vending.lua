-- VENDING MACHINE: sumo against the snack machine. D-pad left and right shove; going with the sway builds
-- it, going against it kills it. Down braces. Tip it over and you lose half.
-- It fights back: it gets lighter and tippier as it empties, and its compressor
-- kicks.
-- lean is in degrees: 0 upright, positive to the right.
local gfx <const> = playdate.graphics
local S <const> = Strings.vending

Vending = {
    name = S.name,
    help = S.help,
}
Vending.__index = Vending

local you = gfx.imagetable.new("images/lifter") -- calm, straining, cheering, shocked
local sumo = gfx.imagetable.new("images/sumo")  -- squatting, leg up, throwing salt
local background = gfx.image.new("images/snack-room")
local machine = gfx.imagetable.new("images/vending") -- leaning right 0-42, 46-90, then the same leaning left
local snackImages = gfx.imagetable.new("images/snacks") -- chips, candy, honey bun

-- Tuning --------------------------------------------------------------
local TIME <const> = 30
-- Full, then empty: it changes with every snack that falls out
local SWAY = { 4.4, 6.4 }          -- how fast it rocks (higher = quicker, lighter)
local EDGE = { 24, 17 }          -- balanced on its edge: past here it wants to fall
local STOCK <const> = 32         -- snacks until it's empty
local GONE <const> = 1.5         -- this many times past its edge, nothing can save it
local FRICTION <const> = 0.3     -- how fast the sway dies down by itself
local SHOVE <const> = 16         -- speed from one good shove, degrees per second
local RECOVER <const> = 0.35     -- seconds until your next shove is a full one
local SLIP <const> = 0.8         -- how much strength a badly timed shove loses
local BRACE <const> = 2          -- how hard bracing holds it (2 can stop it almost anywhere)
local BRACE_DRAG <const> = 4     -- and how much sway it costs
local SLOW_FROM <const> = 0.88   -- slow motion this close to the edge (1 = on it)
local SLOW <const> = 0.5         -- how slow
local KICK <const> = 15          -- speed from its compressor kicking
local KICK_EVERY = { 4, 7 }      -- seconds between kicks, shortest and longest
local KICK_WARNING <const> = 1   -- seconds of humming first
-- What falls out at the end of each swing: how close to the edge, and its worth
local SNACKS = {
    { near = 0.4, worth = 1 },   -- chips
    { near = 0.64, worth = 2 },  -- candy
    { near = 0.86, worth = 5 },  -- honey bun
}
local FULL_MARKS <const> = 85    -- worth this much for 1000 points
------------------------------------------------------------------------

local FLOOR <const> = 216
local LEFT <const>, RIGHT <const>, HEIGHT <const> = 156, 252, 152
local STOMP <const>, SALT <const>, READY <const> = 0.7, 1.5, 2.4 -- when each bit of the opening starts or ends

function Vending.new(rng)
    local self = setmetatable({
        rng = rng, state = "ready", t = 0, clock = 0,
        lean = 0, speed = 0, since = RECOVER, shoveTime = 1, shoveWay = 1,
        worth = 0, count = 0, drops = {}, rattle = 0, shake = 0,
    }, Vending)
    self:nextKick()
    self:lighten()
    return self
end

function Vending:nextKick()
    self.kickIn = self.rng:range(KICK_EVERY[1], KICK_EVERY[2])
    self.kickWay = self.rng:next() < 0.5 and -1 or 1
end

function Vending:lighten()
    local empty = math.min(1, self.count / STOCK)
    self.sway = SWAY[1] + (SWAY[2] - SWAY[1]) * empty
    self.edge = EDGE[1] + (EDGE[2] - EDGE[1]) * empty
end

-- How close it is to going over: 1 is balanced on its edge
function Vending:near()
    return math.abs(self.lean) / self.edge
end

function Vending:shove(way)
    -- Best as it rocks through upright; further over, your feet slip
    local power = clamp(self.since / RECOVER, 0, 1) ^ 1.5 * (1 - SLIP * clamp((self:near() - 0.25) / 0.4, 0, 1))
    self.speed = self.speed + way * SHOVE * power
    self.since, self.shoveTime, self.shoveWay = 0, 0, way
    Sfx.play(power > 0.7 and "vendingShove" or "vendingShoveWeak")
end

-- The far end of a swing: something might come loose
function Vending:peak()
    local near, got = self:near(), nil
    for i, snack in ipairs(SNACKS) do
        if near >= snack.near then got = i end
    end
    if got then
        self.count, self.worth = self.count + 1, self.worth + SNACKS[got].worth
        self.drops[#self.drops + 1] = { kind = got, t = 0, slot = self.count, from = self:place(39, 22) }
        Sfx.play("vendingSnack" .. got)
        self:lighten()
    end
    self.close = near > SLOW_FROM -- a near thing: it'll slam when it comes back
end

function Vending:rock(dt)
    for _ = 1, 4 do
        local step = dt / 4
        -- Leaning pulls it back upright, less and less, until it's past its edge
        local edge = self.lean / self.edge
        local push = -self.sway * self.sway * self.lean * (1 - edge * edge) - FRICTION * self.speed
        if self.bracing then
            push = push - BRACE_DRAG * self.speed
            -- Dig in while it's going away from you, then let it down gently
            if self.lean * self.speed > 0 or math.abs(edge) > 0.7 then
                push = push - BRACE * self.sway * self.sway * self.edge * clamp(edge * 2, -1, 1)
            end
        end
        local before, wasSpeed = self.lean, self.speed
        self.speed = self.speed + push * step
        self.lean = self.lean + self.speed * step
        if wasSpeed * self.speed < 0 then self:peak() end
        if before * self.lean < 0 then -- back on its feet
            if self.close then
                self.close, self.shake = false, 0.35
                Sfx.play("vendingSlam")
            elseif math.abs(self.speed) > 30 then
                Sfx.play("vendingThud")
            end
        end
    end
end

function Vending:finish(tipped)
    self.bracing = false
    self.state, self.t, self.tipped = "over", 0, tipped
    local points = 1000 * self.worth / FULL_MARKS
    self.points = round(math.min(1000, points) * (tipped and 0.5 or 1))
    self.message = string.format(tipped and S.tipped or S.timeUp, self.points)
    Sfx.play(tipped and "vendingFall" or "vendingTimeUp")
end

function Vending:update(dt)
    self.t = self.t + dt
    self.since, self.shoveTime = self.since + dt, self.shoveTime + dt
    self.shake = math.max(0, self.shake - dt)
    for _, drop in ipairs(self.drops) do drop.t = drop.t + dt end
    local left, right = playdate.buttonJustPressed(playdate.kButtonLeft), playdate.buttonJustPressed(playdate.kButtonRight)

    if self.state == "ready" then
        local was = self.t - dt
        if was < 0.45 and self.t >= 0.45 or was < STOMP + 0.45 and self.t >= STOMP + 0.45 then
            self.shake = 0.2
            Sfx.play("vendingStomp")
        elseif was < SALT + 0.15 and self.t >= SALT + 0.15 then
            Sfx.play("vendingSalt")
        end
        -- Shoving early skips the ceremony
        if self.t > 0.4 and (left or right) or self.t > READY + 5 then self.state, self.t = "sumo", 0 end
    end
    if self.state == "sumo" then
        if left ~= right then self:shove(right and 1 or -1) end
        self.bracing = playdate.buttonIsPressed(playdate.kButtonDown)
        if playdate.buttonJustPressed(playdate.kButtonDown) then Sfx.play("vendingBrace") end
        local near = self:near()
        local slow = near > SLOW_FROM and SLOW or 1
        self.clock = self.clock + dt * slow
        self:rock(dt * slow)
        local before = self.kickIn
        self.kickIn = self.kickIn - dt * slow
        if before > KICK_WARNING and self.kickIn <= KICK_WARNING then
            Sfx.play("vendingHum")
        elseif self.kickIn <= 0 then
            self.speed, self.kicked = self.speed + self.kickWay * KICK, 0.3
            self:nextKick()
            Sfx.play("vendingKick")
        end
        self.kicked = self.kicked and self.kicked > dt and self.kicked - dt or nil
        self.rattle = self.rattle - dt
        if near > 0.55 and self.rattle <= 0 then
            self.rattle = near > SLOW_FROM and 0.3 or 0.12
            Sfx.play(near > SLOW_FROM and "vendingGroan" or "vendingRattle")
        end
        if self:near() > GONE then
            self:finish(true)
        elseif self.clock >= TIME then
            self:finish(false)
        end
    elseif self.state == "over" then
        if self.tipped then
            local way = self.lean < 0 and -1 or 1
            self.speed = self.speed + way * 260 * dt
            if math.abs(self.lean) < 90 then
                self.lean = clamp(self.lean + self.speed * dt, -90, 90)
                if math.abs(self.lean) >= 90 then
                    self.shake = 0.5
                    Sfx.play("vendingCrash")
                end
            end
        else
            self.lean = self.lean * math.max(0, 1 - 5 * dt)
        end
        if self.t > 2.6 or (self.t > 1.2 and playdate.buttonJustPressed(playdate.kButtonA)) then
            Game.eventDone(Vending, self.points, string.format(S.note, self.count))
        end
    end
end

-- The machine pivots on whichever bottom corner it's leaning over
function Vending:place(x, y) -- x from its left side, y up from the floor
    local a = math.rad(self.lean)
    local pivot = self.lean > 0 and RIGHT or LEFT
    local dx = LEFT + x - pivot
    return pivot + dx * math.cos(a) + y * math.sin(a), FLOOR + dx * math.sin(a) - y * math.cos(a)
end

function Vending:box(x, y, w, h, color)
    local ax, ay = self:place(x, y)
    local bx, by = self:place(x + w, y)
    local cx, cy = self:place(x + w, y + h)
    local dx, dy = self:place(x, y + h)
    if type(color) == "table" then gfx.setPattern(color) else gfx.setColor(color) end
    gfx.fillTriangle(ax, ay, bx, by, cx, cy)
    gfx.fillTriangle(ax, ay, cx, cy, dx, dy)
end

function Vending:drawMachine(near)
    local far, frame = math.abs(self.lean), nil
    if far <= 44 then frame = round(math.min(far, 42)) else frame = 42 + clamp(round((far - 42) / 4), 1, 12) end
    local cx, cy = self:place((RIGHT - LEFT) / 2, HEIGHT / 2)
    machine:getImage(frame + (self.lean < 0 and 55 or 0) + 1):draw(round(cx) - 92, round(cy) - 92)

    -- Its light goes as it gets near the edge
    if near > 0.68 and math.floor(self.t * 18) % 3 == 0 then
        self:box(12, 45, 54, 78, gfx.kColorBlack)
        return
    end
    local jiggle = (near > 0.4 or self.kickIn < KICK_WARNING and self.state == "sumo") and math.floor(self.t * 30) % 2 * 2 or 0
    -- The shelves empty from the bottom as it gets lighter
    local left = math.ceil(9 * (1 - math.min(1, self.count / STOCK)))
    for i = 0, left - 1 do
        local x, y = 17 + i % 3 * 16 + jiggle, 100 - i // 3 * 25
        self:box(x, y, 11, 17, gfx.kColorBlack)
        self:box(x + 2, y + (i % 2 == 0 and 5 or 9), 7, 4, gfx.kColorWhite)
    end
end

function Vending:drawYou(near)
    if self.state == "ready" and self.t < READY then
        local frame, x = 1, 92
        if self.t < 0.4 or self.t > STOMP and self.t < STOMP + 0.4 then
            frame = 2 -- leg up...
        elseif self.t > SALT then
            frame = 3
            gfx.setColor(gfx.kColorBlack)
            local t = self.t - SALT - 0.15
            for i = 0, 13 do -- a good pinch of salt
                if t > 0 then
                    local sx, sy = 124 + t * (40 + i * 9), 134 - t * (60 + i * 37 % 90) + t * t * 260
                    if sy < FLOOR then gfx.fillRect(round(sx), round(sy), 3, 3) end
                end
            end
        end
        sumo:getImage(frame):draw(x - 45, FLOOR - 118, self.t < STOMP and gfx.kImageUnflipped or frame == 2 and gfx.kImageFlippedX or gfx.kImageUnflipped)
        return
    end

    local gx, gy = self:place(0, 72)
    local lunge = self.shoveTime < 0.15 and self.shoveWay * 5 or 0
    local x = clamp(round(gx) - 38, 20, 150) + lunge
    if self.tipped and self.lean < -60 then
        -- Under there somewhere
        gfx.setColor(gfx.kColorBlack)
        for i = 0, 1 do gfx.fillRoundRect(LEFT + 2 + i * 3, FLOOR - 22 + i * 12, 22, 10, 5) end
        return
    end
    local pose = self.state == "ready" and 1 or 2
    if near > SLOW_FROM or self.tipped then pose = 4 elseif self.state == "over" then pose = 3 end
    -- Bracing: down low, heels dug in and trembling
    local low = self.bracing and 14 or 0
    if self.bracing then
        x = x + math.floor(self.t * 30) % 2 * 2
        gfx.setColor(gfx.kColorBlack)
        gfx.setLineWidth(3)
        for i = 0, 2 do gfx.drawLine(x - 30 - i * 9, FLOOR - 3, x - 36 - i * 9, FLOOR - 12 + i * 2) end
        gfx.setLineWidth(1)
    end
    gfx.setClipRect(0, 0, 400, FLOOR)
    you:getImage(pose):draw(x - 32, FLOOR - 114 + low)
    gfx.clearClipRect()
    if self.state ~= "over" then
        for i = -1, 1, 2 do
            for _, pen in ipairs({ { gfx.kColorBlack, 9 }, { gfx.kColorWhite, 5 } }) do
                gfx.setColor(pen[1])
                gfx.setLineWidth(pen[2])
                gfx.drawLine(x + 12, FLOOR - 60 + low + i * 4, gx + 3, gy + i * 11)
            end
        end
        gfx.setLineWidth(1)
    end
end

-- Out of the hatch, a bounce, and onto the pile at the front
function Vending:drawSnacks()
    for _, drop in ipairs(self.drops) do
        local row, place = (drop.slot - 1) // 8, (drop.slot - 1) % 8
        local toX, toY = 284 + place * 14 + row % 2 * 7, 226 - row * 9
        local p = math.min(1, drop.t / 0.55)
        local hop = p < 0.7 and math.sin(p / 0.7 * math.pi) * 46 or math.sin((p - 0.7) / 0.3 * math.pi) * 12
        snackImages:getImage(drop.kind):draw(round(drop.from + (toX - drop.from) * p) - 12, round(190 + (toY - 190) * p - hop) - 12)
    end
    for _, drop in ipairs(self.drops) do
        if drop.t < 0.8 then banner(S.snacks[drop.kind], 336, 146 - round(drop.t * 50), Fonts.small) end
    end
end

function Vending:draw()
    local near = self:near()
    local jolt = 0
    if self.shake > 0 then jolt = (math.floor(self.t * 50) % 2 * 2 - 1) * round(self.shake * 12) end
    gfx.setDrawOffset(0, jolt)
    background:draw(0, 0)
    self:drawMachine(near)
    self:drawYou(near)
    self:drawSnacks()
    gfx.setDrawOffset(0, 0)

    -- The compressor: a hum, on the side it's about to kick towards, then the kick
    if self.state == "sumo" and (self.kickIn < KICK_WARNING or self.kicked) then
        local x = self.kicked and 330 or 326 + math.floor(self.t * 30) % 2 * 4
        banner(self.kicked and S.kick or S.hum[self.kickWay < 0 and 1 or 2], x, 40)
    end
    if self.state ~= "ready" then
        panel(334, 6, 60, 27, 5)
        text(Fonts.body, string.format(S.timer, math.max(0, TIME - self.clock)), 364, 10, "center")
        text(Fonts.body, string.format(S.count, self.count), 8, 10)
    end
    if self.state == "ready" then
        if self.t > READY then banner(S.ready, 200, 8) end
    elseif self.state == "over" then
        banner(self.message, 200, 40)
    elseif self.bracing then
        banner(S.bracing, 200, 8)
    elseif near > SLOW_FROM then
        banner(S.brace, 200, 8)
    end
end

Schedule.register("vending", Vending)
