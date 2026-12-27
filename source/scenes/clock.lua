-- The wall clock spins from one event to the next.
local gfx <const> = playdate.graphics
local face = gfx.image.new("images/clock")
local CX <const>, CY <const> = 200, 100

ClockScene = {}
ClockScene.__index = ClockScene

local function onDay(hour) return hour < 8 and hour + 12 or hour end

function ClockScene.new(from, to, done)
    return setmetatable({
        from = onDay(from), to = onDay(to), hour = to, done = done, t = 0, lastTick = 0,
    }, ClockScene)
end

function ClockScene:update(dt)
    self.t = self.t + dt
    local p = clamp(self.t / 1, 0, 1)
    p = p * p * (3 - 2 * p) -- ease in and out
    self.now = self.from + (self.to - self.from) * p
    local tick = math.floor(self.now * 4)
    if tick ~= self.lastTick then
        self.lastTick = tick
        Sfx.play("clockTick")
    end
    if self.t > 2 or (self.t > 0.2 and playdate.buttonJustPressed(playdate.kButtonA)) then
        self.done()
    end
end

local function hand(turns, length, width)
    local a = turns * 2 * math.pi
    gfx.setLineWidth(width)
    gfx.drawLine(CX, CY, CX + length * math.sin(a), CY - length * math.cos(a))
end

function ClockScene:draw()
    gfx.setPattern(Pattern.light)
    gfx.fillRect(0, 0, 400, 240)
    face:draw(CX - 86, CY - 86)
    gfx.setColor(gfx.kColorBlack)
    gfx.setLineCapStyle(gfx.kLineCapStyleRound)
    hand(self.now / 12, 36, 7)
    hand(self.now, 58, 4)
    gfx.setLineCapStyle(gfx.kLineCapStyleButt)
    gfx.setLineWidth(1)
    gfx.fillCircleAtPoint(CX, CY, 7)
    if self.t > 0.8 then banner(Strings.clock[self.hour], 200, 200) end
end
