-- MICROWAVE STOP: open the door as close to zero as you dare.
-- Three burritos: the display works on the first, flashes on the second and
-- blacks out for a second on the third. Let it beep and you score 0.
local gfx <const> = playdate.graphics
local S <const> = Strings.microwave

Microwave = {
    name = S.name,
    help = S.help,
}
Microwave.__index = Microwave

local background = gfx.image.new("images/breakroom")
local burrito = gfx.imagetable.new("images/burrito")
local hero = gfx.imagetable.new("images/hero")

-- Tuning --------------------------------------------------------------
local ROUNDS <const> = 3
local FLASH_FROM <const> = 3 -- round 2: starts flashing with this many seconds left
local FLASH_ON <const>, FLASH_OFF <const> = 0.16, 0.2
local WARN <const> = 0.5     -- round 3: flickers this long before the blackout
local DARK <const> = 1       -- round 3: length of the blackout
local BACK_MIN <const>, BACK_MAX <const> = 0.35, 0.8 -- time left when it comes back
local PERFECT <const> = 0.05 -- this close or closer is worth the full 1000
local WORTHLESS <const> = 2  -- this early or earlier is worth nothing
------------------------------------------------------------------------

function Microwave.new(rng)
    local self = setmetatable({ rng = rng, round = 0, results = {} }, Microwave)
    self:startRound()
    return self
end

function Microwave:startRound()
    self.round = self.round + 1
    self.left = self.rng:range(5, 8)
    self.back = self.rng:range(BACK_MIN, BACK_MAX)
    self.lit = true
    self.state, self.t, self.spin = "ready", 0, 0
end

-- Is the timer readable right now?
function Microwave:displayOn()
    if self.state ~= "cooking" then return true end
    if self.round == 2 and self.left < FLASH_FROM then
        return (FLASH_FROM - self.left) % (FLASH_ON + FLASH_OFF) >= FLASH_OFF
    elseif self.round == 3 then
        local untilDark = self.left - self.back - DARK
        if untilDark > 0 and untilDark < WARN then return untilDark % 0.12 < 0.06 end
        return untilDark > 0 or self.left <= self.back
    end
    return true
end

function Microwave.points(left)
    local x = clamp((left - PERFECT) / (WORTHLESS - PERFECT), 0, 1)
    return round(1000 * (1 - x) ^ 2)
end

function Microwave:finish(state, points)
    self.state, self.t = state, 0
    self.results[self.round] = points
    self.gained = points
end

function Microwave:update(dt)
    self.t = self.t + dt
    if self.state == "ready" then
        if self.t > 1 then self.state, self.t = "cooking", 0 end
    elseif self.state == "cooking" then
        self.left = self.left - dt
        self.spin = self.spin + dt * 5
        local lit = self:displayOn()
        if self.lit and not lit then Sfx.play("displayBuzz") end
        self.lit = lit
        if self.left <= 0 then
            self.left = 0
            self:finish("beeped", 0)
            Sfx.play("microwaveBeep")
        elseif playdate.buttonJustPressed(playdate.kButtonA) then
            self.closest = math.min(self.closest or 99, math.floor(self.left * 100) / 100)
            self:finish("opened", Microwave.points(self.left))
            Sfx.play("microwaveOpen")
        end
    elseif self.t > 2.2 or (self.t > 0.6 and playdate.buttonJustPressed(playdate.kButtonA)) then
        if self.round < ROUNDS then
            self:startRound()
        else
            local sum = 0
            for _, r in ipairs(self.results) do sum = sum + r end
            Game.eventDone(Microwave, sum / ROUNDS, self.closest and string.format(S.note, self.closest) or S.noteFailed)
        end
    end
end

-- Seven-segment digits: top, top-left, top-right, middle, low-left, low-right, bottom
local SEGMENTS = { [0] = "1110111", "0010010", "1011101", "1011011", "0111010", "1101011", "1101111", "1010010", "1111111", "1111011" }
local BOXES = { { 2, 0, 8, 3 }, { 0, 2, 3, 9 }, { 9, 2, 3, 9 }, { 2, 10, 8, 3 }, { 0, 12, 3, 9 }, { 9, 12, 3, 9 }, { 2, 20, 8, 3 } }

local function digit(n, x, y)
    for i, b in ipairs(BOXES) do
        if SEGMENTS[n]:sub(i, i) == "1" then gfx.fillRect(x + b[1], y + b[2], b[3], b[4]) end
    end
end

function Microwave:drawDisplay()
    gfx.setColor(gfx.kColorWhite)
    if not self:displayOn() then
        -- A lone blinking dot shows it's still running
        if math.floor(self.t * 4) % 2 == 0 then gfx.fillRect(219, 80, 3, 3) end
        return
    end
    local h = math.floor(self.left * 100) -- hundredths, rounded down
    digit(h // 100 % 10, 194, 59)
    gfx.fillRect(211, 79, 3, 3)
    digit(h // 10 % 10, 218, 59)
    digit(h % 10, 234, 59)
end

function Microwave:draw()
    background:draw(0, 0)
    for i, line in ipairs(S.notice) do text(Fonts.tiny, line, 334, 11 + i * 12, "center") end
    local open = self.state == "opened"
    if self.state ~= "ready" then
        -- The light is on (or the door is open), so the food shows
        gfx.setColor(gfx.kColorWhite)
        gfx.fillRoundRect(32, 62, 125, 107, 6)
        if not open then
            gfx.setPattern(Pattern.light)
            gfx.fillRoundRect(32, 62, 125, 107, 6)
        end
    end
    burrito:getImage(math.floor(self.spin) % 8 + 1):draw(39, 110)
    if open then -- steam
        gfx.setColor(gfx.kColorBlack)
        gfx.setLineWidth(3)
        for i = 0, 2 do
            local x, px, py = 70 + i * 24, nil, nil
            for y = 0, 30, 5 do
                local sx = x + 4 * math.sin(y * 0.25 + self.t * 6 + i)
                if px then gfx.drawLine(px, py, sx, 104 - y) end
                px, py = sx, 104 - y
            end
        end
        gfx.setLineWidth(1)
    end
    self:drawDisplay()

    -- The hero sweats more as time runs out
    local pose, shake = 1, 0
    if self.state == "cooking" and self.left < 3 then
        pose = 2
        shake = math.floor(self.t * 20) % 2 * 2 - 1
    elseif open then
        pose = self.gained >= 400 and 3 or 1
    elseif self.state == "beeped" then
        pose = 4
    end
    gfx.setClipRect(0, 0, 400, 197)
    hero:getImage(pose):draw(279 + shake, 66)
    gfx.clearClipRect()

    -- Tray of results along the counter
    for i = 1, ROUNDS do
        panel(10 + (i - 1) * 84, 212, 78, 24, 4)
        text(Fonts.body, self.results[i] or (i == self.round and "..." or "-"), 49 + (i - 1) * 84, 215, "center")
    end

    if self.state == "ready" then
        banner(S.rounds[self.round], 138, 10)
    elseif open then
        banner(string.format(S.opened, math.floor(self.left * 100) / 100, self.gained), 138, 10)
    elseif self.state == "beeped" then
        banner(S.beeped, 138, 10)
    end
end

Schedule.register("microwave", Microwave)
