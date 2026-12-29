-- HAT TRICK: throw your hat, coat and umbrella at the coat rack. Your arm goes
-- round with the crank, any way on the D-pad lets go. Nothing needs A or B.
-- No gauge: things dangle until you're swinging fast enough to fling them out.
-- Distances are in pixels, angles in degrees with 0 up and 90 right.
local gfx <const> = playdate.graphics
local S <const> = Strings.hat

HatTrick = {
    name = S.name,
    crank = true,
    help = S.help,
}
HatTrick.__index = HatTrick

local background = gfx.image.new("images/hat-hall")
local rackImage = gfx.image.new("images/coat-rack")
local body = gfx.image.new("images/hurler")
local things = gfx.imagetable.new("images/hat-things") -- hat, coat, umbrella: 24 directions each
local openUmbrella = gfx.image.new("images/umbrella-open")
local people = gfx.imagetable.new("images/hat-coworker") -- as normal, then under a coat

-- Tuning --------------------------------------------------------------
-- speed: how fast it leaves your hand. gravity: how fast it drops.
-- heavy: seconds it takes to catch up with your arm
local THROWS = {
    { speed = 275, gravity = 170, heavy = 0.15 }, -- hat
    { speed = 440, gravity = 600, heavy = 1.0 },  -- coat
    { speed = 500, gravity = 1100, heavy = 0.2 }, -- umbrella
}
local FULL_SWING <const> = 370   -- crank degrees per second for a full-strength throw
local HELP <const> = 0.6         -- how much of your aiming error counts (1 = all of it)
local CLEAN <const> = 6          -- this close to the hook is a perfect throw
local CATCH <const> = 26         -- further than this and it misses
local THROW_POINTS <const> = 300 -- a perfect throw
local SCRAPED_ON <const> = 140   -- the least you get for landing one
local BONUS <const> = 100        -- for landing all three
local TIME <const> = 12          -- seconds to let go of each one
local RACK_LOW <const>, RACK_HIGH <const> = 272, 310 -- where the rack can stand
------------------------------------------------------------------------

local HAT <const>, COAT <const>, UMBRELLA <const> = 1, 2, 3
local FLOOR <const> = 216
local SHOULDER_X <const>, SHOULDER_Y <const> = 66, 164
local ARM <const> = 28
-- Where each one belongs, measured from the foot of the rack
local HOOKS = { { -14, 66 }, { -18, 108 }, { -44, 186 } }
local COWORKER_GAP <const> = 58  -- how far past the rack they stand

function HatTrick.new(rng)
    local self = setmetatable({ throw = 0, results = {}, landed = {}, clock = 0 }, HatTrick)
    self.rack = rng:int(RACK_LOW, RACK_HIGH)
    self.coworker = self.rack + COWORKER_GAP
    self:nextThrow()
    return self
end

function HatTrick:nextThrow()
    self.throw = self.throw + 1
    self.kind = THROWS[self.throw]
    self.state, self.t = "swinging", 0
    self.spin, self.turned = 0, 0
end

-- 0-1: how hard it would go right now
function HatTrick:power()
    return math.min(1, math.abs(self.spin) / FULL_SWING)
end

-- Your hand, and where the thing you're holding is. It hangs straight down
-- when still and stretches out as you speed up
function HatTrick:hand()
    local a = math.rad(self.arm or 180)
    local x, y = SHOULDER_X + math.sin(a) * ARM, SHOULDER_Y - math.cos(a) * ARM
    local out = self:power()
    local dx, dy = math.sin(a) * out, -math.cos(a) * out + (1 - out)
    return x, y, math.deg(math.atan(dx, -dy))
end

-- The launch angle nearest to "angle" that would land it, in radians up from
-- flat. If there isn't enough speed to get there, the one that gets closest
local function bestAngle(angle, speed, gravity, dx, dy)
    local v2 = speed * speed
    local root = v2 * v2 - gravity * (gravity * dx * dx + 2 * dy * v2)
    if root < 0 then return math.pi / 4 + math.atan(dy, dx) / 2 end
    root = math.sqrt(root)
    local low, high = math.atan(v2 - root, gravity * dx), math.atan(v2 + root, gravity * dx)
    return math.abs(angle - low) < math.abs(angle - high) and low or high
end

function HatTrick:letGo()
    local kind = self.kind
    local a, way = math.rad(self.arm), self.spin < 0 and -1 or 1
    self.x, self.y, self.facing = self:hand()
    local speed = kind.speed * self:power()
    -- Things fly off at right angles to your arm
    local angle = math.atan(-math.sin(a) * way, math.cos(a) * way)
    local hook = HOOKS[self.throw]
    self.hookX, self.hookY = self.rack + hook[1], hook[2]
    local dx, dy = self.hookX - self.x, self.y - self.hookY
    -- Swinging harder than you need to doesn't overshoot: only timing matters then
    local enough = math.sqrt(kind.gravity * (dy + math.sqrt(dx * dx + dy * dy)))
    speed = math.min(speed, enough * 1.02)
    local best = bestAngle(angle, math.max(1, speed), kind.gravity, dx, dy)
    if math.abs(angle - best) < math.pi / 2 then angle = best + (angle - best) * HELP end
    self.vx, self.vy = math.cos(angle) * speed, -math.sin(angle) * speed
    self.nearest = 999
    self.state, self.t = "flying", 0
    Sfx.play("hatThrow")
end

function HatTrick:done(state, points, words, sound)
    self.state, self.t, self.points = state, 0, points
    self.fromX, self.fromY = self.x, self.y
    self.results[self.throw] = points
    self.message = string.format(words[math.random(#words)], points)
    Sfx.play(sound)
end

function HatTrick:catch()
    local off = clamp((self.nearest - CLEAN) / (CATCH - CLEAN), 0, 1)
    local points = round(THROW_POINTS - (THROW_POINTS - SCRAPED_ON) * off)
    self.landed[self.throw] = true
    self:done("landed", points, off == 0 and S.perfect or S.landed[self.throw], off == 0 and "hatPerfect" or "hatLand")
end

function HatTrick:miss()
    if self.throw == UMBRELLA then
        self:done("floating", 0, S.missed[UMBRELLA], "umbrellaPop")
    elseif self.x > self.rack - 50 then
        self:done("dropping", 0, S.missed[self.throw], self.throw == HAT and "hatOnCoworker" or "coatOnCoworker")
    else
        self:done("floor", 0, S.short, "hatFloor")
    end
end

function HatTrick:fly(dt)
    -- Small steps, so nothing jumps clean over its hook
    for _ = 1, 4 do
        local step = dt / 4
        self.vy = self.vy + self.kind.gravity * step
        self.x, self.y = self.x + self.vx * step, self.y + self.vy * step
        local dx, dy = self.x - self.hookX, self.y - self.hookY
        if self.throw == UMBRELLA then
            -- Has to drop in through the top of the stand
            if self.vy > 0 and dy >= 0 then
                self.nearest = math.abs(dx)
                if self.nearest <= CATCH then self:catch() else self:miss() end
                return
            end
        else
            local away = math.sqrt(dx * dx + dy * dy)
            if away > self.nearest and self.nearest <= CATCH then
                self:catch()
                return
            end
            self.nearest = math.min(self.nearest, away)
        end
        if self.y > FLOOR - 10 or self.x > self.coworker or self.x < -30 then
            self.y = math.min(self.y, FLOOR - 10)
            self:miss()
            return
        end
    end
    if self.throw == UMBRELLA then
        self.facing = math.deg(math.atan(self.vx, -self.vy)) -- nose first
    elseif self.throw == COAT then
        self.facing = self.facing + 500 * dt
    else
        self.facing = 12 * math.sin(self.t * 14)
    end
end

function HatTrick:update(dt)
    self.t, self.clock = self.t + dt, self.clock + dt
    self.arm = playdate.getCrankPosition()
    local change = playdate.getCrankChange()
    if self.blind then self.blind = self.blind + dt end

    if self.state == "swinging" then
        if dt > 0 then
            self.spin = self.spin + (change / dt - self.spin) * math.min(1, dt / self.kind.heavy)
        end
        self.turned = self.turned + math.abs(change)
        if self.turned > 360 then
            self.turned = 0
            if self:power() > 0.5 then Sfx.play(self.throw == COAT and "coatSwing" or "hatSwing") end
        end
        local pressed = playdate.buttonJustPressed(playdate.kButtonUp) or playdate.buttonJustPressed(playdate.kButtonDown)
            or playdate.buttonJustPressed(playdate.kButtonLeft) or playdate.buttonJustPressed(playdate.kButtonRight)
        if pressed and self.t > 0.3 then
            self:letGo()
        elseif self.t > TIME then
            self.x, self.y, self.facing = SHOULDER_X + 14, FLOOR - 12, 180
            self:done("floor", 0, S.tooLate, "hatFloor")
        end
    elseif self.state == "flying" then
        self:fly(dt)
    else
        if self.state == "dropping" and self.t > 0.4 then
            if self.throw == HAT then
                self.wearing = true
            else
                self.blind = self.blind or 0
            end
        end
        local wait = self.landed[self.throw] and 1.5 or 2.2
        if self.t > wait or (self.t > 0.7 and playdate.buttonJustPressed(playdate.kButtonA)) then
            if self.throw < #THROWS then
                self:nextThrow()
            else
                local sum, hung = 0, 0
                for i, points in ipairs(self.results) do
                    sum = sum + points
                    if self.landed[i] then hung = hung + 1 end
                end
                if hung == #THROWS then sum = sum + BONUS end
                Game.eventDone(HatTrick, sum, hung == #THROWS and S.noteAll or string.format(S.note, hung))
            end
        end
    end
end

-- facing: 0 is the right way up for the hat; the way it points for the others
local function drawThing(which, x, y, facing)
    local frame = round(facing / 15) % 24 + 1
    things:getImage((which - 1) * 24 + frame):draw(round(x) - 32, round(y) - 32)
end

function HatTrick:drawCoworker()
    local x = self.coworker
    if self.blind then
        -- Off for a wander, hoping for the best
        x = x - 34 + 34 * math.cos(self.blind * 1.7)
    end
    local bob = self.blind and math.floor(self.blind * 6) % 2 * 2 or 0
    people:getImage(self.blind and 2 or 1):draw(round(x) - 32, FLOOR - 112 - bob)
    if self.wearing then drawThing(HAT, x, FLOOR - 101 - bob, 0) end
    return x
end

-- What's in the air, on its way down, or still in your hand
function HatTrick:drawCurrent()
    local which = self.throw
    if self.state == "swinging" then
        local x, y, facing = self:hand()
        local a, reach = math.rad(facing), which == HAT and 10 or 18
        drawThing(which, x + math.sin(a) * reach, y - math.cos(a) * reach, facing)
        if self:power() > 0.92 then -- whoosh: that's fast enough
            gfx.setColor(gfx.kColorBlack)
            gfx.setLineWidth(2)
            local way = self.spin < 0 and 1 or -1
            for _, r in ipairs({ 48, 58 }) do
                for i = 2, 5 do
                    local b, c = math.rad(self.arm + way * i * 14), math.rad(self.arm + way * (i * 14 + 10))
                    gfx.drawLine(SHOULDER_X + math.sin(b) * r, SHOULDER_Y - math.cos(b) * r,
                        SHOULDER_X + math.sin(c) * r, SHOULDER_Y - math.cos(c) * r)
                end
            end
            gfx.setLineWidth(1)
        end
    elseif self.state == "flying" or self.state == "floor" then
        drawThing(which, self.x, self.y, self.facing)
    elseif self.state == "dropping" and self.t <= 0.4 then
        local p = self.t / 0.4
        drawThing(which, self.fromX + (self.coworker - self.fromX) * p,
            self.fromY + (FLOOR - 101 - self.fromY) * p - math.sin(p * math.pi) * 24, which == HAT and 0 or 180)
    elseif self.state == "floating" then
        openUmbrella:draw(round(self.fromX + self.t * 22 + math.sin(self.t * 5) * 12) - 32, round(self.fromY - 40 - self.t * 75) - 32)
    end
end

-- Things on the rack swing a little when they arrive
function HatTrick:drawLanded(which)
    local hook = HOOKS[which]
    local x, y = self.rack + hook[1], hook[2]
    local sway = 0
    if which == self.throw and self.state == "landed" then
        sway = 30 * math.exp(-3 * self.t) * math.cos(self.t * 14)
    end
    if which == HAT then
        drawThing(HAT, x, y - 4, sway)
    elseif which == COAT then
        local a = math.rad(180 + sway) -- hangs from its collar
        drawThing(COAT, x + math.sin(a) * 22, y - math.cos(a) * 22, 180 + sway)
    else
        drawThing(UMBRELLA, x, y - 2, 180 + sway * 0.4)
    end
end

function HatTrick:draw()
    background:draw(0, 0)
    if self.landed[UMBRELLA] then self:drawLanded(UMBRELLA) end -- behind the front of the stand
    rackImage:draw(self.rack - 64, FLOOR - 168)
    if self.landed[COAT] then self:drawLanded(COAT) end
    if self.landed[HAT] then self:drawLanded(HAT) end
    local cx = self:drawCoworker()

    body:draw(SHOULDER_X - 34, FLOOR - 82)
    local hx, hy = self:hand()
    gfx.setColor(gfx.kColorBlack)
    gfx.setLineWidth(9)
    gfx.drawLine(SHOULDER_X, SHOULDER_Y, hx, hy)
    gfx.fillCircleAtPoint(SHOULDER_X, SHOULDER_Y, 4)
    gfx.setColor(gfx.kColorWhite)
    gfx.setLineWidth(5)
    gfx.drawLine(SHOULDER_X, SHOULDER_Y, hx, hy)
    gfx.setLineWidth(1)
    self:drawCurrent()
    gfx.setColor(gfx.kColorBlack)
    gfx.fillCircleAtPoint(hx, hy, 5)
    gfx.setColor(gfx.kColorWhite)
    gfx.fillCircleAtPoint(hx, hy, 3)

    if self.state == "swinging" then
        if self.t < 2.5 then
            banner(S.ready[self.throw], 170, 8)
        elseif self.t > TIME - 5 then
            banner(string.format(S.hurry, math.ceil(TIME - self.t)), 170, 8)
        end
    elseif self.state ~= "flying" then
        banner(self.message, 170, 8)
        if self.state == "dropping" and self.t > 0.5 then
            banner(S.coworker[self.throw], clamp(round(cx), 340, 350), 62, Fonts.small)
        end
    end
end

Schedule.register("hat", HatTrick)
