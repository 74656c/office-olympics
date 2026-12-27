-- Shared helpers. Each file sets one or two globals; everything else is local.
local gfx <const> = playdate.graphics

Fonts = {
    tiny = gfx.font.new("fonts/tiny"),
    small = gfx.font.new("fonts/small"),
    body = gfx.font.new("fonts/body"),
    big = gfx.font.new("fonts/big"),
    sign = gfx.font.new("fonts/sign"), -- stamps and wall signs
}

-- 8x8 dither patterns. A 0 bit is black.
Pattern = {
    light = { 0xFF, 0xDD, 0xFF, 0x77, 0xFF, 0xDD, 0xFF, 0x77 },
    mid = { 0xAA, 0x55, 0xAA, 0x55, 0xAA, 0x55, 0xAA, 0x55 },
}

function clamp(v, lo, hi)
    return math.max(lo, math.min(hi, v))
end

function round(v)
    return math.floor(v + 0.5)
end

-- align: "left" (default), "center" or "right"
function text(font, str, x, y, align, white)
    str = tostring(str)
    if align == "center" then
        x = x - font:getTextWidth(str) // 2
    elseif align == "right" then
        x = x - font:getTextWidth(str)
    end
    gfx.setImageDrawMode(white and gfx.kDrawModeFillWhite or gfx.kDrawModeCopy)
    font:drawText(str, round(x), round(y))
    gfx.setImageDrawMode(gfx.kDrawModeCopy)
end

-- White box with a black border
function panel(x, y, w, h, radius)
    gfx.setColor(gfx.kColorWhite)
    gfx.fillRoundRect(x, y, w, h, radius or 6)
    gfx.setColor(gfx.kColorBlack)
    gfx.setLineWidth(3)
    gfx.drawRoundRect(x, y, w, h, radius or 6)
    gfx.setLineWidth(1)
end

-- Black strip with white text, sized to fit
function banner(str, cx, y, font)
    font = font or Fonts.body
    local w = font:getTextWidth(str) + 20
    gfx.setColor(gfx.kColorBlack)
    gfx.fillRoundRect(cx - w // 2, y, w, font:getHeight() + 8, 5)
    text(font, str, cx, y + 4, "center", true)
end

-- Rubber stamp, tilted: each letter sits a little higher than the last
function stamp(str, cx, cy)
    local font, tilt <const> = Fonts.sign, 0.05
    local half = font:getTextWidth(str) / 2
    local x = cx - half
    for i = 1, #str do
        local letter = str:sub(i, i)
        local w = font:getTextWidth(letter)
        text(font, letter, x, cy - font:getHeight() / 2 - (x + w / 2 - cx) * tilt)
        x = x + w
    end
    local bx, by = half + 11, 18
    local up = bx * tilt
    gfx.setColor(gfx.kColorBlack)
    gfx.setLineWidth(3)
    gfx.drawLine(cx - bx, cy - by + up, cx + bx, cy - by - up)
    gfx.drawLine(cx - bx, cy + by + up, cx + bx, cy + by - up)
    gfx.drawLine(cx - bx, cy - by + up, cx - bx, cy + by + up)
    gfx.drawLine(cx + bx, cy - by - up, cx + bx, cy + by - up)
    gfx.setLineWidth(1)
end

-- Small repeatable random generator, so a "daily" shift is identical for
-- everyone. Playdate's Lua uses 32-bit numbers, so the values stay small.
Rng = {}
Rng.__index = Rng

function Rng.new(seed)
    local self = setmetatable({ s = seed % 65537 }, Rng)
    for _ = 1, 5 do self:next() end
    return self
end

function Rng:next() -- 0 up to (not including) 1
    self.s = (self.s * 75 + 74) % 65537
    return self.s / 65537
end

function Rng:range(lo, hi)
    return lo + (hi - lo) * self:next()
end

function Rng:int(lo, hi)
    return lo + math.floor(self:next() * (hi - lo + 1))
end
