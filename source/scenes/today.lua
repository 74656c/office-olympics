-- The scoreboard: how everyone did in Today's Shift, and your own total if
-- you've played it. Left and right go through the shifts you've finished. You
-- get here from the menu, or by finishing a shift.
local gfx <const> = playdate.graphics
local medals = gfx.imagetable.new("images/medal")
local S <const> = Strings.today

TodayScene = {}
TodayScene.__index = TodayScene

-- row is the menu line to go back to
function TodayScene.new(row)
    Online.refresh()
    return setmetatable({ t = 0, row = row, back = 0 }, TodayScene) -- back: 0 is today's board, 1 your latest shift
end

function TodayScene:update(dt)
    self.t = self.t + dt
    local back = self.back
    if playdate.buttonJustPressed(playdate.kButtonLeft) then back = math.min(#History, back + 1)
    elseif playdate.buttonJustPressed(playdate.kButtonRight) then back = math.max(0, back - 1) end
    if back ~= self.back then
        self.back = back
        Sfx.play("menuMove")
    elseif self.t > 0.3 and (playdate.buttonJustPressed(playdate.kButtonA) or playdate.buttonJustPressed(playdate.kButtonB)) then
        Sfx.play("menuMove")
        Game.title(self.row)
    end
end

-- Names can be 20 letters, which is too wide if they're wide ones
local function fit(name, width)
    if Fonts.small:getTextWidth(name) <= width then return name end
    while #name > 1 and Fonts.small:getTextWidth(name .. "...") > width do name = name:sub(1, -2) end
    return name .. "..."
end

local function drawBoard()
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
    if Online.state == "ready" and #Online.scores > 0 then
        -- The top ten, and you as well if you're further down
        for i = 1, math.min(11, #Online.scores) do
            local s, y = Online.scores[i], 43 + (i - 1) * 17
            text(Fonts.small, s.rank, 196, y, "right")
            text(Fonts.small, fit(s.player, 366 - Fonts.small:getTextWidth(tostring(s.value)) - 204), 204, y)
            text(Fonts.small, s.value, 384, y, "right")
        end
    else
        local words = Online.state == "loading" and S.loading or Online.state == "ready" and S.empty or S.offline
        text(Fonts.small, words, 274, 126, "center")
    end
end

local function drawPast(shift)
    text(Fonts.big, shift.total, 78, 38, "center")
    if shift.rank then text(Fonts.small, string.format(S.rank, shift.rank), 78, 88, "center") end
    medals:getImage(Game.grade(shift.total / (1000 * #shift.scores))):draw(38, 108)
    for i, score in ipairs(shift.scores) do
        local class, y = Schedule.classes[shift.events[i]], 48 + (i - 1) * 20
        text(Fonts.small, class and class.name or shift.events[i], 168, y)
        text(Fonts.small, score, 380, y, "right")
    end
end

function TodayScene:draw()
    local shift = History[#History + 1 - self.back] -- nothing for today's board
    gfx.setColor(gfx.kColorBlack)
    gfx.fillRect(0, 0, 400, 30)
    local title = S.title
    if shift then
        title = string.format(S.date, shift.day % 100, S.months[shift.day // 100 % 100], shift.day // 10000)
    end
    text(Fonts.body, title, 16, 6, "left", true)
    text(Fonts.small, S.back, 388, 9, "right", true)
    if self.back < #History then text(Fonts.small, S.older, 240, 9, "right", true) end
    if self.back > 0 then text(Fonts.small, S.newer, 254, 9, "left", true) end
    panel(156, 38, 236, 194)
    if shift then drawPast(shift) else drawBoard() end
end
