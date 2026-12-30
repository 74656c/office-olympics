-- Result card: drops onto the finished event, then gets stamped with a grade.
local gfx <const> = playdate.graphics

ScoreScene = {}
ScoreScene.__index = ScoreScene

local X <const>, Y <const>, W <const>, H <const> = 56, 50, 288, 144
local STAMP_AT <const> = 0.45 -- seconds until the stamp lands

-- backdrop is the event that just ended; it is still drawn, but frozen
function ScoreScene.new(backdrop, score, note, record)
    local self = setmetatable({ backdrop = backdrop, score = score, note = note, record = record, t = 0 }, ScoreScene)
    self.grade = Game.grade(score / 1000)
    return self
end

function ScoreScene:update(dt)
    self.t = self.t + dt
    if not self.stamped and self.t >= STAMP_AT then
        self.stamped = true
        Sfx.play("stamp")
        if self.grade == 1 then Sfx.play("gradeBest") elseif self.grade == 4 then Sfx.play("gradeWorst") end
    end
    if self.t < 0.3 then return end
    if playdate.buttonJustPressed(playdate.kButtonA) then
        Sfx.hush()
        if Game.mode ~= "daily" then Game.retry() else Game.nextEvent() end
    elseif Game.mode ~= "daily" and playdate.buttonJustPressed(playdate.kButtonB) then
        Game.arcade(Game.day[1].class)
    end
end

function ScoreScene:draw()
    self.backdrop:draw()
    local y = round(-H + (Y + H) * clamp(self.t / 0.2, 0, 1))
    -- The card jolts as the stamp hits
    if self.stamped and self.t < STAMP_AT + 0.06 then y = y + 3 end
    panel(X, y, W, H, 8)
    text(Fonts.big, self.score, X + 14, y + 5)
    text(Fonts.body, self.note, X + W - 14, y + 11, "right")
    if self.record then text(Fonts.small, Strings.score.record, X + W - 14, y + 35, "right") end
    if self.stamped then stamp(Strings.score.grades[self.grade], X + W // 2, y + 85) end
    gfx.setColor(gfx.kColorBlack)
    if Game.mode ~= "daily" then
        text(Fonts.small, Strings.score.menu, X + 14, y + 122)
        text(Fonts.small, Strings.score.again, X + W - 14, y + 122, "right")
    else
        text(Fonts.small, Strings.score.next, X + W - 14, y + 122, "right")
    end
end
