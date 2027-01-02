local gfx <const> = playdate.graphics
local art = gfx.image.new("images/title")

TitleScene = {}
TitleScene.__index = TitleScene

local S <const> = Strings.title
local MENU, ABOUT = S.menu, S.about

function TitleScene.new(row)
    return setmetatable({ row = row or 1 }, TitleScene)
end

function TitleScene:update()
    if playdate.buttonJustPressed(playdate.kButtonDown) then
        self.row = self.row % #MENU + 1
        Sfx.play("menuMove")
    elseif playdate.buttonJustPressed(playdate.kButtonUp) then
        self.row = (self.row - 2) % #MENU + 1
        Sfx.play("menuMove")
    elseif playdate.buttonJustPressed(playdate.kButtonA) then
        Sfx.play("menuSelect")
        local shift = Save.shift()
        if self.row == 2 then Game.arcade()
        elseif self.row == 3 then Game.go(TodayScene.new(3))
        elseif shift and shift.total then Game.go(TodayScene.new())
        else Game.startShift("daily") end
    elseif Gallery and playdate.buttonJustPressed(playdate.kButtonB) then -- gallery
        Game.go(Gallery.new()) -- gallery
    end
end

function TitleScene:draw()
    art:draw(0, 0)
    panel(8, 135, 212, 102)
    for i, label in ipairs(MENU) do
        local y = 141 + (i - 1) * 21
        if i == self.row then
            gfx.setColor(gfx.kColorBlack)
            gfx.fillRoundRect(13, y - 1, 202, 21, 4)
        end
        text(Fonts.body, label, 22, y, "left", i == self.row)
    end
    local about, under = ABOUT[self.row], nil
    if self.row == 1 then
        local shift = Save.shift()
        if shift and shift.total then about, under = S.done, string.format(S.score, shift.total)
        elseif shift then under = string.format(S.partway, #shift.scores)
        else under = S.oneGo end
    end
    text(Fonts.small, about, 22, 205)
    if under then text(Fonts.small, under, 22, 220) end
end
