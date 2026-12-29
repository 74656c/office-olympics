-- STAMP DUTY: forms slide in on the beat, and you stamp each one as it crosses
-- the line. The form shows the button. Some say do not stamp. Three sections,
-- each quicker than the last.
-- Everything is timed by the sound chip's own clock, so the forms can't drift
-- away from the music. Times are in seconds, places in the song in beats.
local gfx <const> = playdate.graphics
local S <const> = Strings.stamp

StampDuty = {
    name = S.name,
    help = S.help,
}
StampDuty.__index = StampDuty

local background = gfx.image.new("images/stamp-desk")
local you = gfx.imagetable.new("images/stamper-hero") -- calm, straining, cheering, shocked; no arms
local stampImage = gfx.image.new("images/rubber-stamp")
local forms = gfx.imagetable.new("images/form")       -- A, B, left, right, do not stamp
local band = gfx.imagetable.new("images/office-band") -- stamp, typewriter, copier, phone: playing, then asleep

-- Tuning --------------------------------------------------------------
-- Forms in a bar: one letter for each half beat. x is a form, - is a gap.
-- buttons: how many kinds can turn up. no: chance of a DO NOT STAMP
local SECTIONS = {
    { bpm = 100, bars = 4, buttons = 2, no = 0, forms = { "x---x---", "x-x-x---", "x---x-x-" } },
    { bpm = 122, bars = 5, buttons = 4, no = 0.16, forms = { "x-x-x-x-", "x-x-xxx-", "x---x-x-", "xxx-x-x-" } },
    { bpm = 142, bars = 6, buttons = 4, no = 0.18, forms = { "x-xxx-x-", "xxx-x-x-", "x-x-xxx-", "x-x-x-x-", "xxx-xxx-" } },
}
local LEAD_IN <const> = 4        -- beats before each section
local PERFECT <const> = 0.055    -- seconds early or late
local GOOD <const> = 0.125       -- and still counts, but crooked
local LATENCY <const> = 0        -- seconds. Raise it if everyone stamps late, lower it if early
local GOOD_WORTH <const> = 0.6   -- of a perfect one
local WASTE <const> = 0.35       -- forms' worth lost by stamping the bare desk
local STREAK_SHARE <const> = 0.2 -- how much of the score is your longest streak
local BRING_BACK <const> = 6     -- in a row to wake up a sleeping sound
local AHEAD <const> = 0.12       -- seconds ahead the music is booked
-- The music: two bars of half beats, a sound from sfx.lua for each letter.
-- The first one never stops, so there's always a beat to follow
local BAND = {
    { "S---T---S---T---", S = "beatStamp", T = "beatStaple" },
    { "k-kkk-kkk-kkk-kd", k = "beatType", d = "beatTypeBell" },
    { "l--ll-h-m--mm-h-", l = "beatCopierLow", m = "beatCopierMid", h = "beatCopierHigh" },
    { "--r---q---r-p-q-", r = "beatPhone1", q = "beatPhone2", p = "beatPhone3" },
}
------------------------------------------------------------------------

local LINE <const> = 142         -- forms get stamped here
local LANE_Y <const> = 190       -- middle of the forms
local PER_BEAT <const> = 112     -- pixels a form slides in a beat
local BUTTONS <const> = { playdate.kButtonA, playdate.kButtonB, playdate.kButtonLeft, playdate.kButtonRight }
local NO <const> = 5
local RIGHT_HAND = { true, true, false, false } -- which thumb presses each button

function StampDuty.new(rng)
    local self = setmetatable({
        t = 0, notes = {}, tempo = {}, next = 1, booked = 0, awake = #BAND, ending = nil,
        streak = 0, best = 0, clean = 0, score = 0, total = 0, press = 9, crooked = 0,
    }, StampDuty)
    -- Work out when every half beat falls, then put forms on them
    local time, slot, last = 0, 0, 1
    for number, section in ipairs(SECTIONS) do
        local half = 30 / section.bpm
        self.tempo[number] = { slot = slot, time = time, half = half }
        slot, time = slot + LEAD_IN * 2, time + LEAD_IN * 2 * half
        for bar = 1, section.bars do
            local pattern = section.forms[rng:int(1, #section.forms)]
            for i = 1, 8 do
                if pattern:sub(i, i) == "x" then
                    local button = rng:int(1, section.buttons)
                    -- Two close together: the same button again, or the other thumb
                    local close = i > 1 and pattern:sub(i - 1, i - 1) == "x"
                    if close and button ~= last and RIGHT_HAND[button] == RIGHT_HAND[last] then
                        button = section.buttons > 2 and (button + 1) % 4 + 1 or last
                    end
                    last = button
                    local no = not close and bar > 1 and rng:next() < section.no
                    self.notes[#self.notes + 1] = { time = time, button = no and NO or button, speed = PER_BEAT / half / 2 }
                    if not no then self.total = self.total + 1 end
                end
                slot, time = slot + 1, time + half
            end
        end
    end
    self.length, self.slots = time, slot
    return self
end

-- Seconds since the music started
function StampDuty:clock()
    local now = playdate.sound.getCurrentTime()
    if not self.start then self.start = now + 0.3 end
    -- The sound clock runs on while the game is paused, so skip the gap
    if self.lastTime and now - self.lastTime > 0.25 then
        self.start = self.start + now - self.lastTime
    end
    self.lastTime = now
    return now - self.start
end

function StampDuty:slotTime(slot)
    local part = self.tempo[1]
    for _, tempo in ipairs(self.tempo) do
        if slot >= tempo.slot then part = tempo end
    end
    return part.time + (slot - part.slot) * part.half
end

-- Book the next few notes with the sound chip, just before they're due
function StampDuty:playBand(now)
    while self.booked < self.slots and self:slotTime(self.booked) < now + AHEAD do
        local when = self:slotTime(self.booked)
        if when > now - 0.05 then
            for i = 1, self.awake do
                local part = BAND[i]
                local place = self.booked % #part[1] + 1
                local name = part[part[1]:sub(place, place)]
                if name then Sfx.playAt(name, self.start + when) end
            end
        end
        self.booked = self.booked + 1
    end
end

function StampDuty:say(words, kind)
    self.says, self.sayTime, self.kind = words, 0.55, kind
end

function StampDuty:hit(note, off)
    note.done, note.stamped = true, true
    local perfect = math.abs(off) <= PERFECT
    note.crooked = not perfect and (off < 0 and -1 or 1) or 0
    self.score = self.score + (perfect and 1 or GOOD_WORTH)
    self.streak = self.streak + 1
    self.best = math.max(self.best, self.streak)
    self.clean = self.clean + 1
    if self.clean >= BRING_BACK and self.awake < #BAND then
        self.awake, self.clean = self.awake + 1, 0
    end
    self:say(perfect and S.perfect or off < 0 and S.early or S.late, "good")
    Sfx.play(perfect and "stampPerfect" or "stampGood")
end

-- Anything wrong ends the streak and sends one of the sounds to sleep
function StampDuty:miss(words)
    self.streak, self.clean = 0, 0
    self.awake = math.max(1, self.awake - 1)
    self:say(words, "bad")
    Sfx.play("stampMiss")
end

function StampDuty:stampWith(button, now)
    self.press = 0
    -- The nearest form that hasn't been dealt with
    local note, off
    for i = self.next, #self.notes do
        local n = self.notes[i]
        if n.time - now > GOOD then break end
        if not n.done and math.abs(now - n.time) <= GOOD and (not off or math.abs(now - n.time) < math.abs(off)) then
            note, off = n, now - n.time
        end
    end
    if not note then
        self.score = self.score - WASTE
        self:miss(S.nothing)
    elseif note.button == button then
        self:hit(note, off)
    else
        note.done, note.spoiled = true, true
        if note.button == NO then self.score = self.score - 1 end
        self:miss(note.button == NO and S.forbidden or S.wrong)
    end
end

function StampDuty:finish()
    self.ending = 0
    local neat = math.max(0, self.score) / self.total
    self.points = round(1000 * ((1 - STREAK_SHARE) * neat + STREAK_SHARE * self.best / self.total))
    self.message = string.format(self.points >= 650 and S.done or S.doneBadly, self.points)
    Sfx.play(self.points >= 650 and "stampDone" or "stampDoneBadly")
end

function StampDuty:update(dt)
    self.t, self.press = self.t + dt, self.press + dt
    if self.sayTime then
        self.sayTime = self.sayTime - dt
        if self.sayTime <= 0 then self.sayTime = nil end
    end
    local now = self:clock()
    self.now = now
    if self.ending then
        self.ending = self.ending + dt
        if self.ending > 2.4 or (self.ending > 0.8 and playdate.buttonJustPressed(playdate.kButtonA)) then
            Game.eventDone(StampDuty, self.points, string.format(S.note, self.best))
        end
        return
    end

    self:playBand(now)
    local heard = now - LATENCY
    if now > self.notes[1].time - 1 then -- no harm in tapping along before the first one
        for i, button in ipairs(BUTTONS) do
            if playdate.buttonJustPressed(button) then self:stampWith(i, heard) end
        end
    end
    -- Forms that got away
    while self.next <= #self.notes and heard - self.notes[self.next].time > GOOD do
        local note = self.notes[self.next]
        if not note.done then
            note.done = true
            if note.button ~= NO then self:miss(S.missed) end
        end
        self.next = self.next + 1
    end
    if now > self.length + 0.2 then self:finish() end
end

-- The word a stamp leaves behind. Off the beat, it goes on crooked
local function drawMark(words, x, y, crooked)
    local font = Fonts.tiny
    local width = font:getTextWidth(words)
    local slope = crooked * 0.35
    local left = x - width / 2
    gfx.setColor(gfx.kColorWhite)
    for i = 0, 5 do
        gfx.fillRect(left - 3 + (width + 6) * i / 6, y - 9 + (i - 2.5) * width / 6 * slope, width / 6 + 2, 18)
    end
    gfx.setColor(gfx.kColorBlack)
    gfx.setLineWidth(2)
    local x1, x2, up = left - 4, left + width + 4, (width / 2 + 4) * slope
    gfx.drawLine(x1, y - 9 - up, x2, y - 9 + up)
    gfx.drawLine(x1, y + 9 - up, x2, y + 9 + up)
    gfx.drawLine(x1, y - 9 - up, x1, y + 9 - up)
    gfx.drawLine(x2, y - 9 + up, x2, y + 9 + up)
    gfx.setLineWidth(1)
    for i = 1, #words do
        local letter = words:sub(i, i)
        text(font, letter, left, y - font:getHeight() / 2 + (left - x) * slope)
        left = left + font:getTextWidth(letter)
    end
end

function StampDuty:section()
    local current = 1
    for i, tempo in ipairs(self.tempo) do
        if (self.now or 0) >= tempo.time then current = i end
    end
    return current, self.tempo[current]
end

function StampDuty:draw()
    background:draw(0, 0)
    local now = self.now or 0
    local number, tempo = self:section()
    local beat = math.max(0, now - tempo.time) / (tempo.half * 2)
    local pulse = 1 - beat % 1 -- 1 on the beat, falling to 0

    -- The band on the shelf: each hops on the beat, and nods off when it's dropped
    for i = 1, #BAND do
        local awake = i <= self.awake
        local hop = awake and not self.ending and math.floor(beat) % 2 == i % 2 and round(5 * math.max(0, pulse - 0.4)) or 0
        band:getImage(i + (awake and 0 or #BAND)):draw(208 + (i - 1) * 47, 66 - hop)
    end

    local pose = 1
    if self.ending then pose = self.points >= 650 and 3 or 4
    elseif self.sayTime and self.kind == "bad" then pose = 4
    elseif self.streak >= 10 then pose = 3
    elseif number == #SECTIONS then pose = 2 end
    gfx.setClipRect(0, 0, 400, 146)
    you:getImage(pose):draw(44, 14 + round(pulse * 2))
    gfx.clearClipRect()

    -- Where to stamp
    gfx.setColor(gfx.kColorBlack)
    gfx.setLineWidth(pulse > 0.7 and 5 or 3)
    gfx.drawRoundRect(LINE - 29, LANE_Y - 37, 58, 74, 6)
    gfx.setLineWidth(1)

    for _, note in ipairs(self.notes) do
        local x = LINE + (note.time + LATENCY - now) * note.speed
        if x > -40 and x < 440 then
            local ix = round(x)
            forms:getImage(note.button):draw(ix - 24, LANE_Y - 32)
            if note.stamped then
                drawMark(S.marks[note.button], ix, LANE_Y + 8, note.crooked)
            elseif note.spoiled then
                for grow = 2, 0, -2 do -- a big blot, edged in white
                    gfx.setColor(grow > 0 and gfx.kColorWhite or gfx.kColorBlack)
                    gfx.fillCircleAtPoint(ix, LANE_Y + 6, 13 + grow)
                    gfx.fillCircleAtPoint(ix + 14, LANE_Y + 18, 5 + grow)
                    gfx.fillCircleAtPoint(ix - 15, LANE_Y - 7, 4 + grow)
                end
            end
        end
    end

    -- Your stamping arm: down hard, and slowly back up
    local down = self.press < 0.07 and 1 or math.max(0, 1 - (self.press - 0.07) / 0.15)
    local sy = 104 + round(down * 52)
    gfx.setColor(gfx.kColorBlack)
    gfx.setLineWidth(15)
    gfx.drawLine(126, 104, LINE + 4, sy)
    gfx.setColor(gfx.kColorWhite)
    gfx.setLineWidth(9)
    gfx.drawLine(126, 104, LINE + 4, sy)
    gfx.setLineWidth(1)
    stampImage:draw(LINE - 24, sy - 10)

    if self.ending then
        banner(self.message, 200, 8)
    else
        local into = now - tempo.time
        if into < LEAD_IN * tempo.half * 2 then
            banner(S.sections[number], 200, 8)
        elseif self.streak >= 5 then
            text(Fonts.body, string.format(S.streak, self.streak), 392, 10, "right")
        end
        if self.sayTime then banner(self.says, 296, 122, Fonts.small) end
    end
end

Schedule.register("stamp", StampDuty)
