-- The scoreboard: how everyone did in Today's Shift, and your own total if
-- you've played it. You get here from the menu, or by finishing the shift.
local gfx <const> = playdate.graphics
local S <const> = Strings.today

TodayScene = {}
TodayScene.__index = TodayScene

-- row is the menu line to go back to
function TodayScene.new(row)
    Online.refresh()
    return setmetatable({ t = 0, row = row }, TodayScene)
end

function TodayScene:update(dt)
    self.t = self.t + dt
    if self.t > 0.3 and (playdate.buttonJustPressed(playdate.kButtonA) or playdate.buttonJustPressed(playdate.kButtonB)) then
        Sfx.play("menuMove")
        Game.title(self.row)
    end
end

function TodayScene:draw()
    gfx.setColor(gfx.kColorBlack)
    gfx.fillRect(0, 0, 400, 30)
    text(Fonts.body, S.title, 16, 6, "left", true)
    text(Fonts.small, S.back, 388, 9, "right", true)

    local shift = Save.shift()
    local total = shift and shift.total
    text(Fonts.small, S.yours, 78, 58, "center")
    text(Fonts.big, total or S.unplayed, 78, 74, "center")
    text(Fonts.small, S.best, 78, 126, "center")
    text(Fonts.body, Save.bestShift, 78, 142, "center")
    if total then -- otherwise there's one to play now
        local left = Save.untilTomorrow() // 60
        text(Fonts.small, S.next, 78, 184, "center")
        text(Fonts.body, string.format(S.wait, left // 60, left % 60), 78, 200, "center")
    end

    panel(156, 38, 236, 194)
    if Online.state == "ready" and #Online.scores > 0 then
        -- The top ten, and you as well if you're further down
        for i = 1, math.min(11, #Online.scores) do
            local s, y = Online.scores[i], 43 + (i - 1) * 17
            text(Fonts.small, s.rank, 184, y, "right")
            text(Fonts.small, s.player, 194, y)
            text(Fonts.small, s.value, 384, y, "right")
        end
    else
        local words = Online.state == "loading" and S.loading or Online.state == "ready" and S.empty or S.offline
        text(Fonts.small, words, 274, 126, "center")
    end
end
