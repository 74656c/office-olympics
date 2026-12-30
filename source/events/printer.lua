-- PRINTER ERROR: do what the error says before the printer loses patience.
-- Crank, shake, blow or press A. Every fix prints a page, and the errors come
-- faster and faster. Buttons work too: B to blow, left and right to shake.
local gfx <const> = playdate.graphics
local S <const> = Strings.printer

PrinterError = {
    name = S.name,
    crank = true,
    help = S.help,
}
PrinterError.__index = PrinterError

local background = gfx.image.new("images/printer-room")
local machine = gfx.image.new("images/printer")
local icons = gfx.imagetable.new("images/printer-icon")  -- in the order of the actions below
local you = gfx.imagetable.new("images/stamper-hero")    -- calm, straining, cheering, shocked

-- Tuning --------------------------------------------------------------
local TIME <const> = 25
local FULL_MARKS <const> = 30                -- this many pages is worth 1000
local PATIENCE_START <const>, PATIENCE_END <const> = 3.4, 1.4 -- seconds for each error, first and last
local JAM_TIME <const> = 1
local SETTLE <const> = 0.3                   -- ignore everything this long after an error is dealt with
local SETTLE_MOST <const> = 0.8              -- or this long, if you're still shaking
-- What counts as doing it. Lower is more generous
local CRANK <const> = 150                    -- degrees, either way
local SHAKE_FROM <const> = 0.3               -- g: anything gentler is just holding it
local SHAKE <const> = 0.07                   -- how much shaking it takes
local TAPS <const> = 2                       -- presses of left or right instead
local BLOW_FROM <const> = 0.1                -- mic level above the room's noise
local BLOW <const> = 0.18                    -- seconds
-- What counts as doing the wrong one. Much stricter, so accidents don't jam it
local WRONG_CRANK <const>, WRONG_SHAKE <const>, WRONG_BLOW <const> = 300, 0.3, 0.6
------------------------------------------------------------------------

local TURN <const>, SHAKEN <const>, BREATH <const>, PRESS <const> = 1, 2, 3, 4
local MESSAGES = { S.crank, S.shake, S.blow, S.press }
local DESK <const> = 204

function PrinterError.new(rng)
    playdate.startAccelerometer()
    local self = setmetatable({
        rng = rng, state = "ready", t = 0, clock = 0, pages = 0, jams = 0, asked = 0, settle = 0,
        used = { 0, 0, 0, 0 }, flying = {}, room = 1, mood = 1, moodTime = 0,
    }, PrinterError)
    -- The first four are one of each, in any order
    self.first = { TURN, SHAKEN, BREATH, PRESS }
    for i = 4, 2, -1 do
        local j = rng:int(1, i)
        self.first[i], self.first[j] = self.first[j], self.first[i]
    end
    self:forget()
    return self
end

function PrinterError:forget()
    self.turned, self.shook, self.taps, self.blew = 0, 0, 0, 0
end

function PrinterError:nextError()
    self.asked = self.asked + 1
    local want = self.first[self.asked]
    if not want then
        -- Anything but the last one
        want = (self.want + self.rng:int(1, 3) - 1) % 4 + 1
    end
    self.want = want
    self.used[want] = self.used[want] + 1
    -- Sensible messages first, sillier ones later; then the silly half again
    local list, n = MESSAGES[want], self.used[want]
    if n > #list then
        local half = #list // 2
        n = #list - (n - #list - 1) % half
    end
    self.message = list[n]
    self.state, self.t, self.settle = "error", 0, 0
    self.patience = PATIENCE_START + (PATIENCE_END - PATIENCE_START) * self.clock / TIME
    self:forget()
    Sfx.play("printerError")
end

-- Adds up what the player has done since the last error
function PrinterError:sense(dt)
    self.turned = self.turned + math.abs(playdate.getCrankChange())

    -- Shaking is moving away from wherever it has been held lately
    local x, y, z = playdate.readAccelerometer()
    if x then
        local rest = self.rest or { x, y, z }
        local jolt = math.sqrt((x - rest[1]) ^ 2 + (y - rest[2]) ^ 2 + (z - rest[3]) ^ 2)
        local follow = math.min(1, 4 * dt)
        self.rest = { rest[1] + (x - rest[1]) * follow, rest[2] + (y - rest[2]) * follow, rest[3] + (z - rest[3]) * follow }
        self.jolt = jolt
        self.shook = self.shook + math.max(0, jolt - SHAKE_FROM) * dt
    end
    if playdate.buttonJustPressed(playdate.kButtonLeft) or playdate.buttonJustPressed(playdate.kButtonRight) then
        self.taps = self.taps + 1
    end

    local level = Mic.level()
    if self.state == "ready" then
        self.steady = (self.steady or level) + (level - (self.steady or level)) * 0.1
        if self.t > 0.3 then self.room = math.min(self.room, self.steady) end
    elseif level - self.room > BLOW_FROM then
        self.blew = self.blew + dt
    end
end

function PrinterError:didIt()
    if self.want == TURN then return self.turned > CRANK end
    if self.want == SHAKEN then return self.shook > SHAKE or self.taps >= TAPS end
    if self.want == BREATH then return self.blew > BLOW or playdate.buttonJustPressed(playdate.kButtonB) end
    return playdate.buttonJustPressed(playdate.kButtonA)
end

-- Shaking swings the crank and rustles the mic, and cranking rocks the whole
-- thing, so those never count against you
function PrinterError:didWrong()
    local want = self.want
    if want ~= PRESS and playdate.buttonJustPressed(playdate.kButtonA) then return true end
    if want ~= BREATH and playdate.buttonJustPressed(playdate.kButtonB) then return true end
    if want ~= SHAKEN and self.taps >= TAPS then return true end
    if want == BREATH or want == PRESS then
        if self.turned > WRONG_CRANK or self.shook > WRONG_SHAKE then return true end
    end
    return want == PRESS and self.blew > WRONG_BLOW
end

function PrinterError:fix()
    self.pages = self.pages + 1
    self.flying[#self.flying + 1] = { t = 0 }
    self.mood, self.moodTime = 3, 0.5
    Sfx.play("printerPage")
    self:nextError()
end

function PrinterError:jam(words)
    self.state, self.t, self.jams = "jammed", 0, self.jams + 1
    self.jamWords = words[math.random(#words)]
    self.mood, self.moodTime = 4, JAM_TIME
    Sfx.play("printerJam")
end

function PrinterError:finish()
    playdate.stopAccelerometer()
    Mic.stop()
    self.state, self.t = "done", 0
    self.points = round(math.min(1000, 1000 * self.pages / FULL_MARKS))
    self.mood, self.moodTime = self.points >= 400 and 3 or 4, 99
    self.final = string.format(S.done, self.points)
    Sfx.play(self.points >= 400 and "printerDone" or "printerDoneBadly")
end

function PrinterError:update(dt)
    if not self.started then
        self.started = true
        Mic.start(S.reason)
        return
    end
    self.t = self.t + dt
    self.moodTime = self.moodTime - dt
    if self.moodTime <= 0 then self.mood = 1 end
    for i = #self.flying, 1, -1 do
        self.flying[i].t = self.flying[i].t + dt
        if self.flying[i].t > 0.45 then table.remove(self.flying, i) end
    end
    if self.state == "done" then
        if self.t > 3.4 or (self.t > 1 and playdate.buttonJustPressed(playdate.kButtonA)) then
            Game.eventDone(PrinterError, self.points, string.format(S.note, self.pages))
        end
        return
    end

    self:sense(dt)
    if self.state == "ready" then
        if self.t > 1.4 then self:nextError() end
        return
    end
    self.clock = self.clock + dt
    if self.clock >= TIME then
        self:finish()
    elseif self.state == "jammed" then
        if self.t > JAM_TIME then self:nextError() end
    elseif self.settle then
        -- Let the last action die down before listening for the next
        self.settle = self.settle + dt
        self:forget()
        if self.settle > SETTLE and ((self.jolt or 0) < SHAKE_FROM or self.settle > SETTLE_MOST) then self.settle = nil end
    elseif self:didIt() then
        self:fix()
    elseif self:didWrong() then
        self:jam(S.wrong)
    elseif self.t > self.patience then
        self:jam(S.slow)
    end
end

function PrinterError:drawPile()
    for i = 1, math.min(30, self.pages - #self.flying) do
        local x, y = 316 + i * 7 % 5 - 2, DESK - 2 - i * 3
        gfx.setColor(gfx.kColorWhite)
        gfx.fillRect(x, y, 60, 4)
        gfx.setColor(gfx.kColorBlack)
        gfx.fillRect(x, y, 60, 1)
        gfx.fillRect(x, y, 1, 4)
        gfx.fillRect(x + 59, y, 1, 4)
    end
    for _, page in ipairs(self.flying) do
        local p = page.t / 0.45
        local x, y = round(262 + 54 * p), round(156 - 50 * math.sin(p * math.pi) + (DESK - 40 - 156 - self.pages) * p)
        gfx.setColor(gfx.kColorWhite)
        gfx.fillRect(x, y, 44, 34)
        gfx.setColor(gfx.kColorBlack)
        gfx.setLineWidth(2)
        gfx.drawLine(x, y, x + 44, y)
        gfx.drawLine(x + 44, y, x + 44, y + 34)
        gfx.drawLine(x + 44, y + 34, x, y + 34)
        gfx.drawLine(x, y + 34, x, y)
        for i = 1, 3 do gfx.fillRect(x + 7, y + i * 8, i == 3 and 18 or 30, 2) end
        gfx.setLineWidth(1)
    end
end

-- The printer has a little screen, with a face on it
function PrinterError:drawFace(x, y, cross)
    gfx.setColor(gfx.kColorWhite)
    if self.state == "jammed" then
        gfx.setLineWidth(2)
        for _, ex in ipairs({ x - 11, x + 11 }) do
            gfx.drawLine(ex - 4, y - 7, ex + 4, y + 1)
            gfx.drawLine(ex - 4, y + 1, ex + 4, y - 7)
        end
        gfx.setLineWidth(1)
        gfx.fillRect(x - 8, y + 8, 16, 2)
        return
    end
    gfx.fillCircleAtPoint(x - 11, y - 3, 3)
    gfx.fillCircleAtPoint(x + 11, y - 3, 3)
    gfx.setLineWidth(2)
    if cross then
        gfx.drawLine(x - 17, y - 11, x - 6, y - 7)
        gfx.drawLine(x + 17, y - 11, x + 6, y - 7)
    end
    local curve = self.mood == 3 and 4 or cross and -4 or 0
    gfx.drawLine(x - 8, y + 8, x, y + 8 + curve)
    gfx.drawLine(x, y + 8 + curve, x + 8, y + 8)
    gfx.setLineWidth(1)
end

function PrinterError:drawFinalPage()
    local y = round(240 - 190 * clamp(self.t / 0.35, 0, 1))
    panel(76, y, 248, 200, 2)
    gfx.setColor(gfx.kColorBlack)
    gfx.fillRect(96, y + 24, 208, 3)
    for i, line in ipairs(S.finalPage) do text(Fonts.body, line, 200, y + 18 + i * 28, "center") end
    gfx.setColor(gfx.kColorBlack)
    gfx.fillRect(96, y + 34 + (#S.finalPage + 1) * 28, 208, 3)
end

function PrinterError:draw()
    background:draw(0, 0)
    you:getImage(self.mood):draw(286, 74)
    gfx.setColor(gfx.kColorBlack)
    -- It rattles harder as it loses patience
    local wait = self.state == "error" and self.t / self.patience or 0
    local shake = self.state == "jammed" and 3 or wait > 0.75 and 2 or wait > 0.45 and 1 or 0
    shake = shake * (math.floor(self.t * 30) % 2 * 2 - 1)
    gfx.setPattern(Pattern.light)
    gfx.fillRect(0, DESK, 400, 36)
    gfx.setColor(gfx.kColorBlack)
    gfx.fillRect(0, DESK, 400, 4)
    machine:draw(134 + shake, DESK - 114)
    self:drawFace(200 + shake, DESK - 56, wait > 0.6)
    self:drawPile()

    if self.state == "error" then
        icons:getImage(self.want):draw(14, 82)
        text(Fonts.body, S.actions[self.want], 64, 182, "center")
        local hint = self.want == BREATH and not Mic.on and S.noMic or S.buttons[self.want]
        if hint ~= "" then
            local w = Fonts.small:getTextWidth(hint) + 14
            panel(64 - w // 2, 212, w, 22, 5)
            text(Fonts.small, hint, 64, 216, "center")
        end
    end
    if self.state == "error" or self.state == "jammed" then
        gfx.setColor(gfx.kColorBlack)
        gfx.fillRoundRect(8, 47, 384, 28, 5)
        text(Fonts.body, self.state == "jammed" and self.jamWords or self.message, 200, 51, "center", true)
    end
    text(Fonts.big, string.format(S.count, self.pages), 10, 3)
    panel(334, 6, 60, 27, 5)
    text(Fonts.body, string.format(S.timer, math.max(0, TIME - self.clock)), 364, 10, "center")
    if self.state == "ready" then banner(S.ready, 200, 47) end
    if self.state == "done" then
        self:drawFinalPage()
        banner(self.final, 200, 8)
    end
end

Schedule.register("printer", PrinterError)
