-- THE PERFECT POUR: crank to tip the pot, stop at the line. Three mugs.
-- The coffee already in the air keeps falling after you stop.
local gfx <const> = playdate.graphics
local S <const> = Strings.pour

Pour = {
    name = S.name,
    crank = true,
    help = S.help,
}
Pour.__index = Pour

local background = gfx.image.new("images/coffee-bar")
local pots = gfx.imagetable.new("images/pot")

-- Tuning --------------------------------------------------------------
local MUGS <const> = 3
local TIME <const> = 10        -- seconds for each mug
local CRANK <const> = 0.25     -- pot degrees per crank degree
local STARTS <const> = 25      -- pot angle where coffee starts to flow
local MOST <const> = 75        -- furthest the pot tips
local FLOW <const> = 0.6       -- mugs per second at full tip
local FALL <const> = 0.28      -- seconds for coffee to reach the mug
local PERFECT <const> = 0.012  -- this close to the line is worth 1000
local WORTHLESS <const> = 0.18 -- this far off is worth nothing (1 = a whole mug)
local LINE_LOW <const>, LINE_HIGH <const> = 0.62, 0.86
------------------------------------------------------------------------

local MUG_X <const> = 262              -- middle of the mug, and of the stream
local TOP <const>, BOTTOM <const> = 104, 198
local HEIGHT <const> = BOTTOM - TOP

-- Half the mug's width at height h (0 bottom, 1 rim)
local SHAPES = {
    function() return 48 end,                                              -- plain mug
    function(h) return h < 0.35 and 54 or 54 - 34 * math.min(1, (h - 0.35) / 0.35) end, -- flask: fills faster near the top
    function() return 44 end,                                              -- plain, but the pot sputters
}

function Pour.new(rng)
    local self = setmetatable({ rng = rng, mug = 0, results = {} }, Pour)
    self:startMug()
    return self
end

function Pour:startMug()
    self.mug = self.mug + 1
    self.shape = SHAPES[self.mug]
    self.line = self.rng:range(LINE_LOW, LINE_HIGH)
    self.state, self.t, self.left = "ready", 0, TIME
    self.level, self.angle, self.still = 0, 0, 0
    self.falling = {} -- coffee in the air: { age, amount }
    self.poured = false
    self.sputter, self.sputterTime, self.glug = 1, 0, 0
end

function Pour:finish()
    local off = math.abs(self.level - self.line)
    local x = clamp((off - PERFECT) / (WORTHLESS - PERFECT), 0, 1)
    if self.level >= 1 then
        self.points, self.message = 0, S.overflow
        Sfx.play("pourOverflow")
    else
        self.points = round(1000 * (1 - x) ^ 1.5)
        if self.points >= 950 then
            self.message = S.perfect
        else
            self.message = self.level > self.line and S.tooMuch or S.tooLittle
        end
        Sfx.play(self.points >= 400 and "pourGood" or "pourBad")
    end
    self.results[self.mug] = self.points
    self.state, self.t = "done", 0
end

function Pour:update(dt)
    self.t = self.t + dt
    local crank = playdate.getCrankChange()
    if self.state == "ready" then
        if self.t > 0.7 then self.state = "pouring" end
        return
    end
    if self.state == "done" then
        self.angle = self.angle * math.max(0, 1 - 8 * dt) -- the pot swings back up
        if self.t > 2 or (self.t > 0.6 and playdate.buttonJustPressed(playdate.kButtonA)) then
            if self.mug < MUGS then
                self:startMug()
            else
                local sum = 0
                for _, r in ipairs(self.results) do sum = sum + r end
                Game.eventDone(Pour, sum / MUGS, string.format(S.note, math.max(table.unpack(self.results))))
            end
        end
        return
    end

    self.left = math.max(0, self.left - dt)
    self.angle = clamp(self.angle + crank * CRANK, 0, MOST)
    if self.left == 0 then self.angle = math.min(self.angle, STARTS) end -- time's up: stop pouring

    local flow = clamp((self.angle - STARTS) / (MOST - STARTS), 0, 1) ^ 1.2 * FLOW
    if self.mug == 3 then
        self.sputterTime = self.sputterTime - dt
        if self.sputterTime <= 0 then
            self.sputterTime = self.rng:range(0.15, 0.45)
            self.sputter = self.rng:next() < 0.35 and 0.15 or self.rng:range(0.8, 1.9)
        end
        flow = flow * self.sputter
    end
    if flow > 0 then
        self.falling[#self.falling + 1] = { 0, flow * dt }
        self.poured = true
        self.glug = self.glug - dt
        if self.glug <= 0 then
            self.glug = 0.16
            Sfx.play("pourGlug")
        end
    end
    for i = #self.falling, 1, -1 do
        local f = self.falling[i]
        f[1] = f[1] + dt
        if f[1] >= FALL then
            self.level = self.level + f[2] * 48 / self.shape(self.level)
            table.remove(self.falling, i)
        end
    end

    if self.level >= 1 then
        self.level = 1
        self:finish()
        return
    end
    -- Done once the pot is up and the last drop has landed
    if self.angle <= STARTS and #self.falling == 0 then
        self.still = self.still + dt
        if (self.poured and self.still > 0.6) or self.left == 0 then self:finish() end
    else
        self.still = 0
    end
end

function Pour:draw()
    background:draw(0, 0)

    -- Mug: white glass, coffee, then the outline
    gfx.setColor(gfx.kColorWhite)
    for y = TOP, BOTTOM - 2, 2 do
        local w = round(self.shape((BOTTOM - y) / HEIGHT))
        gfx.fillRect(MUG_X - w, y, w * 2, 2)
    end
    gfx.setColor(gfx.kColorBlack)
    local surface = BOTTOM - round(self.level * HEIGHT)
    for y = BOTTOM - 1, surface, -1 do
        local w = round(self.shape((BOTTOM - y) / HEIGHT))
        gfx.fillRect(MUG_X - w, y, w * 2, 1)
    end
    for y = TOP - 2, BOTTOM - 2, 2 do
        local w = round(self.shape((BOTTOM - y) / HEIGHT))
        gfx.fillRect(MUG_X - w - 4, y, 4, 4)
        gfx.fillRect(MUG_X + w, y, 4, 4)
    end
    local base = round(self.shape(0))
    gfx.fillRect(MUG_X - base - 4, BOTTOM, base * 2 + 8, 5)

    -- The coffee in the air, stretching as it falls
    local tipped = clamp(self.angle / STARTS, 0, 1)
    local tipX, tipY = MUG_X - round(60 * (1 - tipped)), 66 - round(18 * (1 - tipped))
    local function fallY(age)
        local p = clamp(age / FALL, 0, 1)
        return tipY + (surface - tipY) * p * p
    end
    for _, f in ipairs(self.falling) do
        local w = clamp(round(f[2] * 700), 3, 9)
        local y1, y2 = fallY(f[1] - 0.025), fallY(f[1] + 0.012)
        gfx.fillRect(MUG_X - w // 2, round(y1), w, math.max(2, round(y2 - y1)))
    end

    -- Target line: dashes that show on both glass and coffee, and an arrow
    local lineY = BOTTOM - round(self.line * HEIGHT)
    local w = round(self.shape(self.line))
    for x = MUG_X - w, MUG_X + w - 6, 12 do
        gfx.setColor(gfx.kColorWhite)
        gfx.fillRect(x, lineY - 2, 8, 5)
        gfx.setColor(gfx.kColorBlack)
        gfx.fillRect(x + 1, lineY - 1, 6, 3)
    end
    local ax = MUG_X + w + 8
    gfx.setColor(gfx.kColorWhite)
    gfx.fillTriangle(ax - 3, lineY, ax + 16, lineY - 11, ax + 16, lineY + 11)
    gfx.setColor(gfx.kColorBlack)
    gfx.fillTriangle(ax, lineY, ax + 14, lineY - 8, ax + 14, lineY + 8)

    -- The pot turns about its spout, so the stream stays over the mug
    local frame = round(self.angle / 5)
    local a = math.rad(frame * 5)
    local sx = 46 * math.cos(a) + 40 * math.sin(a)
    local sy = 46 * math.sin(a) - 40 * math.cos(a)
    pots:getImage(frame + 1):draw(round(tipX - sx) - 85, round(tipY - sy) - 85)

    for i = 1, MUGS do
        local x = 10 + (i - 1) * 64
        panel(x, 210, 60, 27, 5)
        text(Fonts.body, self.results[i] or (i == self.mug and "..." or "-"), x + 30, 214, "center")
    end
    panel(334, 210, 60, 27, 5)
    text(Fonts.body, string.format(S.timer, self.left), 364, 214, "center")
    if self.state == "done" then
        banner(string.format(self.message, self.points), 200, 8)
    elseif self.t < 2.2 or not self.poured then
        banner(S.rounds[self.mug], 200, 8)
    end
end

Schedule.register("pour", Pour)
