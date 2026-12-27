-- Title card for an event. The first time you meet an event it shows how to
-- play and waits. After that it just flashes the name; B brings the help back.
local gfx <const> = playdate.graphics
local FLASH <const> = 1.3 -- seconds the short version stays up

IntroScene = {}
IntroScene.__index = IntroScene

function IntroScene.new(entry)
    local self = setmetatable({ entry = entry, t = 0 }, IntroScene)
    self.badge = gfx.image.new("images/badge-" .. entry.class.id)
    self.full = not Save.seen[entry.class.id]
    return self
end

function IntroScene:needsCrank()
    return self.entry.class.crank and playdate.isCrankDocked()
end

function IntroScene:update(dt)
    self.t = self.t + dt
    if not self.full and playdate.buttonJustPressed(playdate.kButtonB) then
        self.full = true
        Sfx.play("menuMove")
        return
    end
    if self:needsCrank() then return end
    local pressed = self.t > 0.3 and playdate.buttonJustPressed(playdate.kButtonA)
    if pressed or (not self.full and self.t > FLASH) then
        if self.full then Save.markSeen(self.entry.class.id) end
        Sfx.play("menuSelect")
        Game.playEvent(self.entry)
    end
end

function IntroScene:draw()
    local class = self.entry.class
    gfx.setColor(gfx.kColorBlack)
    gfx.fillRect(0, 0, 400, 58)
    text(Fonts.big, class.name, 200, 4, "center", true)
    -- The badge slides in from the left
    local slide = clamp(self.t / 0.25, 0, 1)
    local restX = self.full and 16 or 134
    self.badge:draw(round(-140 + (restX + 140) * slide), 70)
    if self.full then
        for i, line in ipairs(class.help) do
            text(Fonts.body, line, 164, 76 + (i - 1) * 27)
        end
    end
    if self:needsCrank() then
        banner(Strings.intro.crank, self.full and 274 or 200, 207)
    elseif self.full then
        text(Fonts.body, Strings.intro.start, 384, 212, "right")
    else
        text(Fonts.small, Strings.intro.help, 384, 218, "right")
    end
end
