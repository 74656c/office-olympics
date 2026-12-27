local gfx <const> = playdate.graphics
local art = gfx.image.new("images/title")

TitleScene = {}
TitleScene.__index = TitleScene

local MAIN, ABOUT = Strings.title.menu, Strings.title.about

function TitleScene.new()
    return setmetatable({ row = 1, practice = false, events = Schedule.built() }, TitleScene)
end

function TitleScene:update()
    local count = self.practice and #self.events or #MAIN
    if playdate.buttonJustPressed(playdate.kButtonDown) then
        self.row = self.row % count + 1
        Sfx.play("menuMove")
    elseif playdate.buttonJustPressed(playdate.kButtonUp) then
        self.row = (self.row - 2) % count + 1
        Sfx.play("menuMove")
    elseif playdate.buttonJustPressed(playdate.kButtonB) and self.practice then
        self.practice, self.row = false, 3
        Sfx.play("menuMove")
    elseif playdate.buttonJustPressed(playdate.kButtonA) then
        Sfx.play("menuSelect")
        if self.practice then
            Game.startShift("practice", self.events[self.row])
        elseif self.row == 3 then
            self.practice, self.row = true, 1
        else
            Game.startShift(self.row == 1 and "random" or "daily")
        end
    end
end

function TitleScene:draw()
    art:draw(0, 0)
    panel(8, 135, 212, 102)
    -- Show three rows at a time, scrolling once practice has more than three
    local count = self.practice and #self.events or #MAIN
    local first = clamp(self.row - 1, 1, math.max(1, count - 2))
    for i = first, math.min(count, first + 2) do
        local y = 141 + (i - first) * 21
        local label = self.practice and self.events[i].class.name or MAIN[i]
        if i == self.row then
            gfx.setColor(gfx.kColorBlack)
            gfx.fillRoundRect(13, y - 1, 202, 21, 4)
        end
        text(Fonts.body, label, 22, y, "left", i == self.row)
    end
    local best
    if self.practice then
        best = Save.events[self.events[self.row].class.id] or 0
    elseif self.row == 1 then
        best = Save.best
    elseif self.row == 2 then
        best = Save.dailyBest()
    end
    text(Fonts.small, self.practice and Strings.title.back or ABOUT[self.row], 22, 205)
    if best then text(Fonts.small, string.format(Strings.title.best, best), 22, 220) end
end
