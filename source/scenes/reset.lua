-- "Reset scores" in the Playdate's menu leads here. Holding A feeds your scores
-- into the shredder; let go before the end and they're safe.
local gfx <const> = playdate.graphics
local shredder = gfx.image.new("images/shredder")
local S <const> = Strings.reset

ResetScene = {}
ResetScene.__index = ResetScene

local HOLD <const> = 1.5               -- seconds of holding A
local TEETH <const>, PAGE <const> = 118, 84 -- where the page goes in, and how tall it is

function ResetScene.new()
    return setmetatable({ fed = 0, grind = 0, t = 0 }, ResetScene)
end

function ResetScene:update(dt)
    self.t = self.t + dt
    if self.gone then
        if self.t > 1.6 then Game.title() end
        return
    end
    if playdate.buttonJustPressed(playdate.kButtonB) then
        Sfx.play("menuMove")
        Game.title()
        return
    end
    -- A has to be pressed here: it may still be down from choosing the menu item
    if playdate.buttonJustPressed(playdate.kButtonA) then self.holding = true end
    if not playdate.buttonIsPressed(playdate.kButtonA) then self.holding = false end
    if not self.holding then
        self.fed = math.max(0, self.fed - dt * 3)
        return
    end
    self.fed = self.fed + dt / HOLD
    self.grind = self.grind - dt
    if self.grind <= 0 then
        self.grind = 0.07
        Sfx.play("resetGrind")
    end
    if self.fed >= 1 then
        self.fed, self.gone, self.t = 1, true, 0
        Save.reset()
        Sfx.play("resetDone")
    end
end

function ResetScene:draw()
    gfx.setColor(gfx.kColorBlack)
    gfx.fillRect(0, 0, 400, 30)
    text(Fonts.body, S.title, 200, 6, "center", true)

    local shake = self.holding and not self.gone and math.floor(self.t * 30) % 2 * 2 - 1 or 0
    local down = round(PAGE * self.fed)
    gfx.setClipRect(0, 30, 400, TEETH - 30)
    if not self.gone then
        panel(152, TEETH - PAGE + down, 96, PAGE + 10, 2)
        for i, line in ipairs(S.page) do
            text(Fonts.small, line, 200, TEETH - PAGE + down + 2 + i * 18, "center")
        end
    end
    gfx.clearClipRect()
    shredder:draw(128, TEETH - 6 + shake)
    gfx.setColor(gfx.kColorBlack)
    if down > 0 then
        for i = 0, 11 do gfx.fillRect(156 + i * 8, TEETH + 47, 2, 1 + math.min(26, down // 3) + i * 5 % 4) end
    end

    if self.gone then
        text(Fonts.body, S.gone, 200, 212, "center")
    else
        text(Fonts.body, S.keep, 16, 212)
        text(Fonts.body, S.erase, 384, 212, "right")
    end
end
