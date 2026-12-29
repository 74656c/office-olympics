-- PAPER BALL: a three-point contest with the office trash can. The aiming arc
-- swings up and down: press A to stop it, hold for power, let go to shoot. No
-- gauge: the arc stretches. D-pad moves you: farther is worth more. A desk fan
-- pushes the ball about, and somebody starts blocking. Last ball is double.
-- Distances are in pixels, angles in degrees up from flat.
local gfx <const> = playdate.graphics
local S <const> = Strings.ball

PaperBall = {
    name = S.name,
    help = S.help,
}
PaperBall.__index = PaperBall

local background = gfx.image.new("images/ball-room")
local thrower = gfx.imagetable.new("images/thrower")      -- wind up, throw, watch
local balls = gfx.imagetable.new("images/paper-ball")     -- three ways round, then three for the last one
local canImage = gfx.image.new("images/trash-can")
local fan = gfx.imagetable.new("images/desk-fan")         -- off, then blades one way and the other
local blocker = gfx.imagetable.new("images/blocker")      -- standing, crouching, jumping

-- Tuning --------------------------------------------------------------
-- wind: how hard the fan can push, lowest and highest. swing: seconds for the
-- aim to go up and down once
local SHOTS = {
    { wind = { 0, 0 }, swing = 2.6 },
    { wind = { 18, 30 }, swing = 2.5 },
    { wind = { 10, 20 }, swing = 2.4, block = true },
    { wind = { 26, 42 }, swing = 2.3, block = true },
    { wind = { 20, 42 }, swing = 2.2, block = true, double = true },
}
local GRAVITY <const> = 420
local LOW <const>, HIGH <const> = 38, 82 -- how far the aim swings
local SOFT <const>, HARD <const> = 200, 420 -- throwing speed: a tap, and full power
local CHARGE = { 1.9, 1 }        -- seconds to full power, up close and at the back; then it sinks again
local STREAK <const>, STREAK_MOST <const> = 2, 6 -- extra points for each basket in a row before this one, up to
local SHOWN <const> = 0.35       -- power the arc is drawn with before you press
local PREVIEW <const> = 0.4      -- how much of its flight the arc shows you
local SHOT_CLOCK <const> = 10     -- seconds for each ball
local WALK <const> = 100         -- pixels per second
local NEAREST <const>, FARTHEST <const> = 172, 26 -- where you can stand
local LINES = { 128, 74 }        -- left of the first line is worth 2, left of the second 3
local HURRY = { 0.8, 1.35 }      -- how much quicker the aim swings: up close, and right at the back
local BOUNCE <const> = 0.5       -- speed kept after hitting something
local JUMP <const>, JUMP_TIME <const> = 52, 0.65 -- the blocker: height, and seconds in the air
local JUMP_EVERY = { 1.5, 2 }    -- seconds from one jump to the next
local CROUCH <const> = 0.35      -- seconds of warning before a jump
------------------------------------------------------------------------

local FLOOR <const> = 216
local CAN_X <const>, RIM_Y <const>, RIM <const> = 336, 168, 17 -- middle of the can, its top, half its width
local WALL <const>, BLOCK_X <const>, BALL_R <const> = 392, 258, 6
local FULL_MARKS <const> = 28 -- points for 1000. Five in a row from the back is 42
local CURVE <const> = 0.6     -- under 1 is kinder to scores in the middle

function PaperBall.new(rng)
    local self = setmetatable({ rng = rng, shot = 0, x = 120, won = 0, made = 0, streak = 0, results = {}, litter = {}, t = 0, jumpIn = 1.2, jump = 0 }, PaperBall)
    self:nextShot()
    return self
end

function PaperBall:nextShot()
    self.shot = self.shot + 1
    self.kind = SHOTS[self.shot]
    self.state, self.t = "aiming", 0
    self.wind = self.rng:range(self.kind.wind[1], self.kind.wind[2]) * (self.rng:next() < 0.5 and -1 or 1)
    self.held, self.tick = 0, 0
    self.phase = self.rng:range(0, 6.28)
    self.banked, self.touched, self.message = false, false, nil
end

-- How fast the aim is swinging: it's harder to hold steady from the back
function PaperBall:pace()
    return 2 * math.pi / self.kind.swing * (HURRY[1] + (HURRY[2] - HURRY[1]) * self:back())
end

function PaperBall:back() -- 0 up close, 1 at the back
    return (NEAREST - self.x) / (NEAREST - FARTHEST)
end

-- Power builds quicker from the back too, so it's harder to get just right
function PaperBall:chargeTime()
    return CHARGE[1] + (CHARGE[2] - CHARGE[1]) * self:back()
end

-- What a basket from this zone (1, 2 or 3) pays right now
function PaperBall:pays(zone)
    local points = zone + math.min(STREAK_MOST, self.streak * STREAK)
    return self.kind.double and points * 2 or points
end

function PaperBall:worth()
    return self:pays(self.x < LINES[2] and 3 or self.x < LINES[1] and 2 or 1)
end

function PaperBall:hand()
    return self.x + 24, FLOOR - 62
end

function PaperBall:angle()
    return (LOW + HIGH) / 2 + (HIGH - LOW) / 2 * math.sin(self.phase)
end

-- How hard you'd throw if you let go now. Hold too long and your arm tires
function PaperBall:power()
    local full = SHOWN
    if self.state == "charging" then
        full = self.held / self:chargeTime() % 2
        if full > 1 then full = 2 - full end
    end
    return SOFT + (HARD - SOFT) * full
end

function PaperBall:shoot()
    local a, v = math.rad(self:angle()), self:power()
    self.bx, self.by = self:hand()
    self.vx, self.vy = math.cos(a) * v, -math.sin(a) * v
    self.stake = self:worth()
    self.state, self.t = "flying", 0
    Sfx.play("ballThrow")
end

function PaperBall:finish(points, words, sound)
    self.state, self.t = "done", 0
    self.results[self.shot] = points
    if points > 0 then
        self.won, self.made, self.streak = self.won + points, self.made + 1, self.streak + 1
    else
        self.streak = 0
    end
    self.message = string.format(words[math.random(#words)], points)
    Sfx.play(sound)
end

-- Bounce off a point, like one side of the rim
function PaperBall:hitPoint(px, py, r)
    local dx, dy = self.bx - px, self.by - py
    local d = math.sqrt(dx * dx + dy * dy)
    if d >= BALL_R + r or d == 0 then return end
    local nx, ny = dx / d, dy / d
    self.bx, self.by = px + nx * (BALL_R + r), py + ny * (BALL_R + r)
    local into = self.vx * nx + self.vy * ny
    if into < 0 then
        self.vx, self.vy = self.vx - (1 + BOUNCE) * into * nx, self.vy - (1 + BOUNCE) * into * ny
        self.touched = true
        if into < -30 then Sfx.play("ballRim") end
    end
end

function PaperBall:fly(dt)
    for _ = 1, 4 do
        local step = dt / 4
        if self.state == "flying" and not self.landed then self.vx = self.vx + self.wind * step end
        self.vy = self.vy + GRAVITY * step
        self.bx, self.by = self.bx + self.vx * step, self.by + self.vy * step

        if self.bx > WALL - BALL_R and self.vx > 0 then
            self.bx, self.vx, self.banked = WALL - BALL_R, -self.vx * BOUNCE, true
            Sfx.play("ballWall")
        end
        if self.by > RIM_Y - 12 then
            self:hitPoint(CAN_X - RIM, RIM_Y, 2)
            self:hitPoint(CAN_X + RIM, RIM_Y, 2)
            local off = self.bx - CAN_X
            if self.by > RIM_Y + 5 and math.abs(off) < RIM and self.state == "flying" then
                local words = self.banked and S.bank or self.touched and S.rattled or S.swish
                self:finish(self.stake, words, (self.banked or not self.touched) and "ballSwish" or "ballIn")
                self.inside = true
                return
            elseif self.by > RIM_Y and math.abs(off) >= RIM and math.abs(off) < RIM + BALL_R then
                -- The outside of the can
                local side = off < 0 and -1 or 1
                self.bx = CAN_X + side * (RIM + BALL_R)
                if self.vx * side < 0 then self.vx = -self.vx * BOUNCE end
            end
        end
        if self.by > FLOOR - BALL_R then
            self.by = FLOOR - BALL_R
            if self.vy > 60 then Sfx.play("ballFloor") end
            self.vy, self.vx, self.landed = -self.vy * 0.35, self.vx * 0.6, true
            if self.state == "flying" then
                self:finish(0, self.touched and S.rimOut or self.bx < CAN_X and S.short or S.long, "ballMiss")
            end
        end
    end
    if self.state == "flying" and self.kind.block and math.abs(self.bx - BLOCK_X) < 20 and self.by > FLOOR - 108 - self.jump then
        self.vx, self.vy = -90, 40
        self:finish(0, S.blocked, "ballBlocked")
    end
end

function PaperBall:update(dt)
    self.t = self.t + dt
    if self.kind.block then
        self.jumpIn = self.jumpIn - dt
        if self.jumpIn <= -JUMP_TIME then
            self.jumpIn = self.rng:range(JUMP_EVERY[1], JUMP_EVERY[2]) - JUMP_TIME
        end
        self.jump = self.jumpIn < 0 and JUMP * math.sin(-self.jumpIn / JUMP_TIME * math.pi) or 0
    end

    local waiting = self.state == "aiming" or self.state == "charging"
    if waiting and self.t > SHOT_CLOCK then
        self.bx, self.by = self:hand()
        self.vx, self.vy, self.landed = 20, 0, true
        self:finish(0, S.tooSlow, "ballBuzzer")
    elseif self.state == "aiming" then
        local way = (playdate.buttonIsPressed(playdate.kButtonRight) and 1 or 0) - (playdate.buttonIsPressed(playdate.kButtonLeft) and 1 or 0)
        self.walking = way ~= 0
        local before = self:worth()
        self.phase = self.phase + self:pace() * dt
        self.x = clamp(self.x + way * WALK * dt, FARTHEST, NEAREST)
        if self:worth() ~= before then Sfx.play("ballLine") end
        if self.t > 0.3 and playdate.buttonJustPressed(playdate.kButtonA) then
            self.state, self.walking = "charging", false
            Sfx.play("ballAim")
        end
    elseif self.state == "charging" then
        if playdate.buttonIsPressed(playdate.kButtonA) then
            self.held, self.tick = self.held + dt, self.tick - dt
            if self.tick <= 0 then
                self.tick = 0.14
                Sfx.play("ballCharge")
            end
        else
            self:shoot()
        end

    elseif self.state == "flying" then
        self:fly(dt)
    else
        if self.inside then -- drops to the bottom
            self.vx, self.by = 0, math.min(FLOOR - 12, self.by + 160 * dt)
        else
            self:fly(dt)
        end
        if self.t > 1.6 or (self.t > 0.5 and playdate.buttonJustPressed(playdate.kButtonA)) then
            if not self.inside then self.litter[#self.litter + 1] = { round(self.bx), self.shot % 3 + 1 } end
            self.inside, self.landed = false, false
            if self.shot < #SHOTS then
                self:nextShot()
            else
                Game.eventDone(PaperBall, 1000 * (self.won / FULL_MARKS) ^ CURVE, string.format(S.note, self.made))
            end
        end
    end
end

-- Paper strips tied to the fan: which way they stream and how far shows the wind
function PaperBall:drawFan()
    local x, y = 176, 62
    local strength = math.abs(self.wind) / 42
    local frame = strength > 0 and 2 + math.floor(self.t * 24) % 2 or 1
    fan:getImage(frame):draw(x - 24, y - 24)
    local way = self.wind < 0 and -1 or 1
    gfx.setColor(gfx.kColorBlack)
    gfx.setLineWidth(3)
    for i = -1, 1 do
        local px, py = x + way * 20, y + i * 10
        for j = 1, 5 do
            -- Hanging down when it's still, straight out in a gale
            local lift = math.min(1, strength * 1.15)
            local flap = strength * 5 * math.sin(self.t * 22 - j * 1.1 + i)
            local nx, ny = px + way * (2 + 9 * lift), py + 9 * (1 - lift) + flap * j / 5
            gfx.drawLine(px, py, nx, ny)
            px, py = nx, ny
        end
    end
    gfx.setLineWidth(1)
end

function PaperBall:drawAim()
    local hx, hy = self:hand()
    local a, v = math.rad(self:angle()), self:power()
    local vx, vy = math.cos(a) * v, math.sin(a) * v
    local seconds = 2 * vy / GRAVITY * PREVIEW
    for i = 1, 9 do
        local t = seconds * i / 9
        local x, y = hx + vx * t, hy - vy * t + GRAVITY * t * t / 2
        gfx.setColor(gfx.kColorWhite)
        gfx.fillCircleAtPoint(x, y, 5)
        gfx.setColor(gfx.kColorBlack)
        gfx.fillCircleAtPoint(x, y, i == 9 and 4 or 3)
    end
end

function PaperBall:drawBall(x, y, turn)
    balls:getImage(turn % 3 + (self.kind.double and 4 or 1)):draw(round(x) - 10, round(y) - 10)
end

function PaperBall:draw()
    background:draw(0, 0)
    self:drawFan()
    -- Tape on the floor
    gfx.setColor(gfx.kColorBlack)
    for _, x in ipairs(LINES) do gfx.fillRect(x + 8, FLOOR, 5, 24) end
    for i, x in ipairs({ 164, 101, 42 }) do
        text(Fonts.body, self:pays(i), x + 8, FLOOR + 3, "center")
    end
    for _, bit in ipairs(self.litter) do balls:getImage(bit[2]):draw(bit[1] - 10, FLOOR - 15) end

    if self.kind.block then
        local frame = self.jump > 0 and 3 or self.jumpIn < CROUCH and self.jumpIn >= 0 and 2 or 1
        blocker:getImage(frame):draw(BLOCK_X - 32, FLOOR - 134 - round(self.jump))
    end

    local waiting = self.state == "aiming" or self.state == "charging"
    local bob = self.walking and self.state == "aiming" and math.floor(self.t * 10) % 2 * 2 or 0
    thrower:getImage(waiting and 1 or self.t < 0.3 and self.state == "flying" and 2 or 3):draw(round(self.x) - 35, FLOOR - 82 - bob)

    if waiting then
        self:drawAim()
        self:drawBall(self.x - 26, FLOOR - 52 - bob, 0)
    else
        self:drawBall(self.bx, self.by, math.floor(self.bx / 14))
    end
    canImage:draw(CAN_X - 24, RIM_Y - 4)

    -- One mark for each ball: what it scored, or a cross
    for i = 1, #SHOTS do
        local x, result = 18 + (i - 1) * 26, self.results[i]
        gfx.setColor(gfx.kColorBlack)
        gfx.fillCircleAtPoint(x, 18, 12)
        if result and result > 0 then
            text(Fonts.body, result, x, 7, "center", true)
        else
            gfx.setColor(gfx.kColorWhite)
            gfx.fillCircleAtPoint(x, 18, result and 3 or 9)
        end
    end
    if waiting and SHOT_CLOCK - self.t < 4 then
        panel(352, 6, 40, 27, 5)
        text(Fonts.body, math.ceil(SHOT_CLOCK - self.t), 372, 10, "center")
    end
    if self.state == "done" then
        banner(self.message, 262, 6)
        if self.streak > 1 then banner(string.format(S.streak, self.streak), 262, 36, Fonts.small) end
    elseif self.state == "aiming" and self.t < 2.2 then
        banner(S.ready[self.shot], 262, 6)
    end
end

Schedule.register("ball", PaperBall)
