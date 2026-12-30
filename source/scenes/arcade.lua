-- The arcade: every event, with your best score and grade. Pick one to play.
local gfx <const> = playdate.graphics
local S <const> = Strings.arcade

ArcadeScene = {}
ArcadeScene.__index = ArcadeScene

local ROWS <const>, ROW <const>, TOP <const> = 8, 24, 40 -- how many show at once, their height, and the first one
local RIGHT <const> = 248                                -- the list's right edge
local MIDDLE <const> = 329                               -- of the space beside it
local WAIT <const>, REPEAT <const> = 0.35, 0.1           -- seconds, when you hold up or down

-- class is the event you just played, if you're coming back from one
function ArcadeScene.new(class)
    local self = setmetatable({ events = Schedule.built(), row = 1, first = 1, badges = {}, held = 0 }, ArcadeScene)
    for i, event in ipairs(self.events) do
        if event.class == class then self.row = i end
    end
    self:scroll()
    return self
end

-- Keeps a row showing above and below the one you're on
function ArcadeScene:scroll()
    self.first = clamp(self.first, self.row - ROWS + 2, self.row - 1)
    self.first = clamp(self.first, 1, math.max(1, #self.events - ROWS + 1))
end

function ArcadeScene:move(by)
    self.row = (self.row - 1 + by) % #self.events + 1
    self:scroll()
    Sfx.play("menuMove")
end

function ArcadeScene:update(dt)
    local by = playdate.buttonIsPressed(playdate.kButtonDown) and 1 or playdate.buttonIsPressed(playdate.kButtonUp) and -1 or 0
    if playdate.buttonJustPressed(playdate.kButtonDown) then
        self.held = 0
        self:move(1)
    elseif playdate.buttonJustPressed(playdate.kButtonUp) then
        self.held = 0
        self:move(-1)
    elseif by ~= 0 then
        self.held = self.held + dt
        if self.held > WAIT then
            self.held = self.held - REPEAT
            self:move(by)
        end
    elseif playdate.buttonJustPressed(playdate.kButtonB) then
        Sfx.play("menuMove")
        Game.title(2)
    elseif playdate.buttonJustPressed(playdate.kButtonA) then
        Sfx.play("menuSelect")
        Game.startShift("arcade", self.events[self.row])
    end
end

function ArcadeScene:badge(id)
    self.badges[id] = self.badges[id] or gfx.image.new("images/badge-" .. id)
    return self.badges[id]
end

function ArcadeScene:draw()
    gfx.setColor(gfx.kColorBlack)
    gfx.fillRect(0, 0, 400, 30)
    text(Fonts.body, S.title, 16, 6, "left", true)
    text(Fonts.small, S.back, 388, 9, "right", true)

    for i = self.first, math.min(#self.events, self.first + ROWS - 1) do
        local class, y = self.events[i].class, TOP + (i - self.first) * ROW
        local here, best = i == self.row, Save.events[class.id]
        if here then
            gfx.setColor(gfx.kColorBlack)
            gfx.fillRoundRect(8, y - 2, RIGHT - 8, ROW - 1, 4)
        end
        text(Fonts.body, class.name, 16, y + 1, "left", here)
        text(Fonts.small, best or S.unplayed, RIGHT - 8, y + 3, "right", here)
    end
    -- How far down the list you are
    local tall = ROWS * ROW - 4
    local size = math.floor(tall * math.min(1, ROWS / #self.events))
    gfx.setColor(gfx.kColorBlack)
    gfx.fillRect(RIGHT + 6, TOP - 2, 1, tall)
    gfx.fillRect(RIGHT + 4, TOP - 2 + round((tall - size) * (self.first - 1) / math.max(1, #self.events - ROWS)), 5, size)

    local class = self.events[self.row].class
    local best = Save.events[class.id]
    self:badge(class.id):draw(MIDDLE - 66, 35)
    text(Fonts.big, best or S.unplayed, MIDDLE, 166, "center")
    text(Fonts.small, best and S.grades[Game.grade(best / 1000)] or S.notYet, MIDDLE, 219, "center")
end
