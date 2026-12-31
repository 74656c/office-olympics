-- Five o'clock: the medal ceremony.
local gfx <const> = playdate.graphics
local medals = gfx.imagetable.new("images/medal")
local hero = gfx.imagetable.new("images/hero")

ResultsScene = {}
ResultsScene.__index = ResultsScene

function ResultsScene.new()
    local self = setmetatable({ t = 0, total = Game.total(), max = 1000 * #Game.day }, ResultsScene)
    self.medal = Game.grade(self.total / self.max)
    local events = {}
    for i, entry in ipairs(Game.day) do events[i] = entry.class.id end
    self.record = Save.finishShift(self.total, events)
    Online.refresh() -- posts it, and has the list ready for the next screen
    if self.medal < 4 then Sfx.play("dayGood") else Sfx.play("dayBad") end
    return self
end

function ResultsScene:update(dt)
    self.t = self.t + dt
    if self.t > 0.5 and playdate.buttonJustPressed(playdate.kButtonA) then Game.go(TodayScene.new()) end
end

function ResultsScene:draw()
    gfx.setColor(gfx.kColorBlack)
    gfx.fillRect(0, 0, 400, 30)
    text(Fonts.body, Strings.results.verdicts[self.medal], 200, 6, "center", true)

    -- Hero, with the medal dropping in beside him
    local bounce = self.medal < 4 and round(math.abs(math.sin(self.t * 5)) * 6) or 0
    hero:getImage(self.medal < 4 and 3 or 1):draw(4, 100 - bounce)
    gfx.fillRect(0, 234, 214, 6)
    medals:getImage(self.medal):draw(122, round(-80 + 150 * clamp(self.t / 0.4, 0, 1)))

    -- Timesheet: the rows squeeze up to fit a full day of nine
    panel(214, 38, 178, 194)
    local row = math.min(17, 138 // #Game.scores)
    for i, s in ipairs(Game.scores) do
        local y = 42 + (i - 1) * row
        text(Fonts.small, s.name, 222, y)
        text(Fonts.small, s.score, 384, y, "right")
    end
    gfx.setColor(gfx.kColorBlack)
    gfx.fillRect(222, 183, 162, 2)
    text(Fonts.body, Strings.results.total, 222, 189)
    text(Fonts.body, self.total, 384, 189, "right")
    text(Fonts.small, self.record and Strings.results.record or string.format(Strings.results.outOf, self.max), 384, 212, "right")
end
