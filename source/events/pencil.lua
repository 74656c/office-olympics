-- PENCIL SHARPENING: sharpen as many as you can before time's up. Crank too
-- fast and the point snaps, and the finer it gets the easier that is, so the
-- trick is to go fast, ease off, then grab the next one.
-- There is no gauge: the pencil rattles and cracks before it goes.
-- Speeds are in crank degrees per second (360 = one turn a second).
local gfx <const> = playdate.graphics
local S <const> = Strings.pencil

Pencil = {
    name = S.name,
    crank = true,
    help = S.help,
}
Pencil.__index = Pencil

local background = gfx.image.new("images/pencil-desk")
local sharpener = gfx.image.new("images/sharpener") -- see-through where the point is

-- Tuning --------------------------------------------------------------
-- Faster than this and it starts to crack: at the start, and when nearly sharp
local LIMIT <const>, FINE_LIMIT <const> = 700, 260
local FINE_FROM <const> = 0.5    -- how sharp it is when the limit starts to drop
local WORK <const> = 1700        -- crank degrees to sharpen one pencil
local TIME <const> = 30          -- seconds in all
local FULL_MARKS <const> = 8     -- this many pencils is worth 1000
local SWAP_TIME <const> = 0.45   -- seconds for the next pencil to slide in
local CURL_SPEED <const> = 270   -- slower than this and there's no shaving
local CURL_GRACE <const> = 0.3   -- seconds you can dip below that
local CRACK <const> = 4        -- how quickly going too fast cracks it
local HEAL <const> = 0.8         -- how quickly it recovers
local SMOOTH <const> = 0.12      -- evens out a lumpy crank hand, in seconds
local SNAP_TIME <const> = 0.8    -- seconds lost to a snap, and you start that pencil again
------------------------------------------------------------------------

local BLADE <const>, MIDDLE <const> = 214, 104 -- where the pencil meets the blade
local HALF <const> = 24          -- half the pencil's thickness
local CONE <const> = 104         -- length of a perfect point
local TRAVEL <const> = 170       -- how far the pencil feeds in over the whole job
local DESK <const> = 198

function Pencil.new()
    return setmetatable({
        state = "ready", t = 0, clock = 0,
        progress = 0, speed = 0, stress = 0, snaps = 0, count = 0,
        curl = 0, slack = 0,   -- seconds of unbroken shaving, and of dawdling
        grind = 0, creak = 0,  -- crank degrees and seconds until the next sound
    }, Pencil)
end

-- The fastest it can take right now
function Pencil:limit()
    local fine = clamp((self.progress - FINE_FROM) / (1 - FINE_FROM), 0, 1)
    return LIMIT + (FINE_LIMIT - LIMIT) * fine
end

function Pencil:say(words)
    self.says, self.sayTime = words[math.random(#words)], 1.1
end

function Pencil:snap()
    self.state, self.t = "snapped", 0
    self.snaps = self.snaps + 1
    self.progress = 0
    self.stress, self.speed, self.curl = 0, 0, 0
    self:say(S.snaps)
    Sfx.play("pencilSnap")
end

function Pencil:nextPencil()
    self.count = self.count + 1
    self.state, self.t = "swapping", 0
    self.fallen = self.curl > 0 and { length = self.curl, t = 0 } or nil
    self.progress, self.speed, self.stress, self.curl = 0, 0, 0, 0
    Sfx.play("pencilSharp")
end

function Pencil:finish()
    -- A half-sharpened pencil still counts for something
    self.points = round(math.min(1000, 1000 * (self.count + self.progress) / FULL_MARKS))
    self.message = string.format(self.count == 1 and S.timeUpOne or S.timeUp, self.count, self.points)
    self.state, self.t, self.stress, self.sayTime = "done", 0, 0, nil
    Sfx.play(self.count > 0 and "pencilTimeUp" or "pencilNone")
end

function Pencil:sharpen(dt)
    local limit = self:limit()
    self.progress = math.min(1, self.progress + self.speed * dt / WORK)

    if self.speed > limit then
        self.stress = self.stress + (self.speed / limit - 1) * CRACK * dt
        self.creak = self.creak - dt
        if self.creak <= 0 then
            self.creak = 0.14
            Sfx.play("pencilCreak")
        end
    else
        self.stress = math.max(0, self.stress - HEAL * dt)
        self.creak = 0
    end

    if self.speed >= CURL_SPEED then
        self.curl, self.slack = self.curl + dt, 0
    elseif self.curl > 0 then
        self.slack = self.slack + dt
        if self.slack > CURL_GRACE then
            self.fallen = { length = self.curl, t = 0 } -- it drops off
            self.curl = 0
        end
    end

    self.grind = self.grind - self.speed * dt
    if self.grind <= 0 then
        self.grind = 60
        if self.stress == 0 then Sfx.play("pencilGrind") end
    end

    if self.stress >= 1 then
        self:snap()
    elseif self.progress >= 1 then
        self:nextPencil()
    end
end

function Pencil:update(dt)
    self.t = self.t + dt
    if self.sayTime then
        self.sayTime = self.sayTime - dt
        if self.sayTime <= 0 then self.sayTime = nil end
    end
    if self.fallen then
        self.fallen.t = self.fallen.t + dt
        if self.fallen.t > 0.6 then self.fallen = nil end
    end
    local turned = math.max(0, playdate.getCrankChange())

    if self.state == "ready" then
        if self.t > 0.7 then self.state, self.t = "sharpening", 0 end
        return
    end
    if self.state == "done" then
        if self.t > 2 or (self.t > 0.6 and playdate.buttonJustPressed(playdate.kButtonA)) then
            Game.eventDone(Pencil, self.points, string.format(S.note, self.count))
        end
        return
    end

    self.clock = self.clock + dt
    if self.state == "swapping" then
        if self.t > SWAP_TIME then self.state, self.t = "sharpening", 0 end
    elseif self.state == "snapped" then
        if self.t > SNAP_TIME then self.state, self.t = "sharpening", 0 end
    elseif dt > 0 then
        self.speed = self.speed + (turned / dt - self.speed) * math.min(1, dt / SMOOTH)
        self:sharpen(dt)
    end
    if self.state ~= "done" and self.clock >= TIME then self:finish() end
end

-- A springy shaving hanging from the blade, piling up along the desk
local function drawCurl(length, top, bottom)
    local px, py
    gfx.setColor(gfx.kColorBlack)
    gfx.setLineWidth(3)
    for i = 0, math.min(90, math.floor(length * 6)) do
        local a = i * 0.8
        local drop = i * 1.3
        local over = math.max(0, top + drop - (bottom - 8)) -- the part lying down
        local x = BLADE + 14 + math.cos(a) * 9 - over * 1.6
        local y = top + drop - over + math.sin(a) * 6
        if px then gfx.drawLine(px, py, x, y) end
        px, py = x, y
    end
    gfx.setLineWidth(1)
end

-- The sharpened end, from the blade to however far the point has got.
-- Everything past WOOD is lead.
local WOOD <const> = 0.7
local function drawPoint(blade, y, progress)
    local length = CONE * (0.3 + 0.7 * progress)
    for x = 0, math.floor(length) do
        local half = math.max(1, round(HALF * (1 - x / CONE)))
        local lead = x >= CONE * WOOD or progress < 0.55 and x >= length - 5
        gfx.setColor(gfx.kColorBlack)
        gfx.fillRect(blade + x, y - half, 1, half * 2)
        if not lead and half > 3 and x < length - 2 then
            gfx.setColor(gfx.kColorWhite)
            gfx.fillRect(blade + x, y - half + 2, 1, half * 2 - 4)
        end
    end
end

function Pencil:drawPencil(y)
    local blade = BLADE -- further left while a new pencil slides in
    if self.state == "swapping" then
        blade = blade - round(180 * (1 - clamp(self.t / SWAP_TIME, 0, 1)))
    end
    local brand = S.brands[self.count % #S.brands + 1]
    -- The barrel feeds in from the left
    local fed = round(self.progress * TRAVEL)
    gfx.setColor(gfx.kColorWhite)
    gfx.fillRect(0, y - HALF, blade, HALF * 2)
    gfx.setPattern(Pattern.light)
    gfx.fillRect(0, y + 8, blade, HALF - 8)
    gfx.setColor(gfx.kColorBlack)
    gfx.fillRect(0, y - HALF, blade, 3)
    gfx.fillRect(0, y + HALF - 3, blade, 3)
    gfx.fillRect(0, y - 9, blade, 2)
    gfx.fillRect(0, y + 7, blade, 2)
    gfx.setColor(gfx.kColorWhite)
    gfx.fillRect(fed + blade - 280, y - 10, Fonts.body:getTextWidth(brand) + 12, 20)
    text(Fonts.body, brand, fed + blade - 274, y - Fonts.body:getHeight() // 2)
    drawPoint(blade, y, self.progress)
    -- Cracks run back from the lead as the strain builds
    if self.stress > 0.1 then
        local tip = blade + CONE * (0.3 + 0.7 * self.progress)
        local reach = (tip - blade - 4) * math.min(1, self.stress)
        gfx.setColor(gfx.kColorBlack)
        gfx.setLineWidth(3)
        for i = 0, 5 do
            local a, b = tip - reach * i / 6, tip - reach * (i + 1) / 6
            local zig = i % 2 == 0 and 5 or -5
            gfx.drawLine(a, y + (i == 0 and 0 or -zig), b, y + zig)
        end
        gfx.setLineWidth(1)
    end
end

function Pencil:draw()
    background:draw(0, 0)
    local shake = 0
    if self.stress > 0 then
        shake = round((math.floor(self.t * 40) % 2 * 2 - 1) * (1 + 4 * math.min(1, self.stress)))
    end
    self:drawPencil(MIDDLE + shake)
    sharpener:draw(BLADE - 14, 40)

    -- The handle, seen edge on, turns with the real crank
    local turn = math.rad(playdate.getCrankPosition())
    local hy = MIDDLE - round(40 * math.cos(turn))
    gfx.setColor(gfx.kColorBlack)
    gfx.setLineWidth(7)
    gfx.drawLine(362, MIDDLE, 362, hy)
    gfx.setLineWidth(1)
    gfx.fillRoundRect(362, hy - 8, 30, 16, 5)
    gfx.setColor(gfx.kColorWhite)
    gfx.fillRect(370, hy - 4, 16, 2)

    if self.curl > 0 then drawCurl(self.curl, 158, DESK) end
    if self.fallen and self.fallen.t < 0.6 then
        drawCurl(math.min(2, self.fallen.length), 158 + self.fallen.t * 160, 300)
    end
    -- Dawdling only makes dust
    if self.state == "sharpening" and self.speed > 40 and self.curl == 0 then
        gfx.setColor(gfx.kColorBlack)
        for i = 0, 4 do
            local fall = (self.t * 1.8 + i * 0.2) % 1
            gfx.fillRect(BLADE + 6 + i * 5, 158 + round(fall * 38), 2, 2)
        end
    end
    -- The point makes its escape
    if self.state == "snapped" then
        local x = BLADE + 80 - self.t * 190
        local y = 74 - self.t * 170 + self.t * self.t * 330
        gfx.setColor(gfx.kColorBlack)
        gfx.fillTriangle(x - 10, y - 8, x - 10, y + 8, x + 16, y + math.sin(self.t * 20) * 12)
    end

    -- The ones you've done, lined up on the desk
    for i = 1, math.min(self.count, 16) do
        local x = i * 19 - 5
        gfx.setColor(gfx.kColorBlack)
        gfx.fillTriangle(x - 2, 217, x + 13, 217, x + 5, 202)
        gfx.fillRect(x - 2, 216, 15, 24)
        gfx.setColor(gfx.kColorWhite)
        gfx.fillTriangle(x + 1, 216, x + 9, 216, x + 5, 209)
        gfx.fillRect(x, 218, 4, 22)
        gfx.fillRect(x + 6, 218, 5, 22)
    end
    panel(334, 210, 60, 27, 5)
    text(Fonts.body, string.format(S.timer, math.max(0, TIME - self.clock)), 364, 214, "center")

    if self.state == "done" then
        banner(self.message, 200, 8)
    elseif self.sayTime then
        banner(self.says, 200, 8)
    elseif self.clock < 2.2 then
        banner(S.ready, 200, 8)
    elseif self.stress > 0.25 then
        banner(S.tooFast, 200, 8)
    elseif self.count == 0 and self.progress > FINE_FROM then
        banner(S.fine, 200, 8)
    end
end

Schedule.register("pencil", Pencil)
