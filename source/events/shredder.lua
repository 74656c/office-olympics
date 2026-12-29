-- SHRED OF EVIDENCE: crank to shred the junk. When something worth saving
-- reaches the teeth, crank backwards to spit it out. Later on there are
-- lookalikes, so read before you crank. Now and then it grabs your tie: crank
-- backwards, quick. Distances are in pixels of paper, also pixels on screen.
local gfx <const> = playdate.graphics
local S <const> = Strings.shredder

Shredder = {
    name = S.name,
    crank = true,
    help = S.help,
}
Shredder.__index = Shredder

local background = gfx.image.new("images/shredder-room")
local machine = gfx.image.new("images/shredder")
local you = gfx.imagetable.new("images/stamper-hero") -- calm, straining, cheering, shocked
local pictures = gfx.imagetable.new("images/keepsake") -- one for each line of S.keep

-- Tuning --------------------------------------------------------------
local TIME <const> = 30
local FEED <const> = 0.28        -- pixels of paper for each degree of crank
local FASTEST <const> = 260      -- pixels a second; cranking harder does no more
local PAGE <const> = 130         -- pixels in a page
local FULL_MARKS <const> = 50    -- this many pages is worth 1000
local FIRST_KEEP <const> = 3     -- the first page worth saving
local APART = { 3, 5 }           -- then one every so many pages, fewest and most
local SNEAKY <const> = 11        -- lookalikes turn up from this page on
local LATE_APART = { 2, 4 }      -- and things worth saving come quicker
local TRICKS <const> = 0.4       -- chance that a junk page is a lookalike
local EARLY <const> = 70         -- you can pull a page out this long before the teeth
local PULL <const> = 60          -- how far to crank back to spit it out
local CLEAN <const> = 12         -- bitten less than this counts as spotless
local GONE <const> = 80          -- bitten more than this and it's lost
local SPOTLESS_WORTH <const>, BITTEN_WORTH <const>, LOST_COST <const> = 2, 1, 3 -- in pages
local TIES = { { 9, 11 }, { 17, 19 }, { 24, 26 } } -- when it goes for your tie, in seconds
local TIE_START <const> = 12     -- how much it gets in the first bite
local TIE_PULL <const> = 0.5     -- tie eaten for each pixel you feed (and freed when you crank back)
local TIE_LENGTH <const> = 62    -- lose this much and it has you
local CHOKE_TIME <const>, CHOKE_COST <const> = 1.8, 2 -- seconds and pages lost when it does
local DROP_TIME <const> = 0.2    -- seconds for the next page to drop into the gap
------------------------------------------------------------------------

local TEETH <const> = 150        -- where the paper goes in
local PAPER <const>, WIDE <const> = 236, 96 -- its middle and width
local BIN_TOP <const>, BIN_FLOOR <const> = 200, 234

-- fed is where the paper is now, eaten is the furthest it has been: cranking
-- backwards brings the paper up again, but not the part that's in ribbons.
function Shredder.new(rng)
    local self = setmetatable({
        rng = rng, state = "ready", t = 0, clock = 0, fed = 0, eaten = 0, speed = 0,
        pages = {}, made = 0, nextKeep = FIRST_KEEP, bonus = 0, junk = 0, saved = 0, lost = 0,
        ties = {}, nextTie = 1, tie = 0, chokes = 0, grind = 0, drop = 0,
    }, Shredder)
    for i, window in ipairs(TIES) do self.ties[i] = rng:range(window[1], window[2]) end
    self:addPages()
    return self
end

-- Page 1 of self.pages is the one at the teeth; it leaves the list once it's done
function Shredder:addPages()
    while #self.pages < 4 do
        self.made = self.made + 1
        local page = { kind = "junk", name = { S.junk[self.made % #S.junk + 1] } }
        if self.made == self.nextKeep then
            local apart = self.made >= SNEAKY and LATE_APART or APART
            self.nextKeep = self.made + self.rng:int(apart[1], apart[2])
            page.kind, page.picture = "keep", self.rng:int(1, #S.keep)
            page.name = S.keep[page.picture]
        elseif self.made >= SNEAKY and self.rng:next() < TRICKS then
            page.kind, page.picture = "trick", self.rng:int(1, #S.tricks)
            page.name = S.tricks[page.picture]
        end
        page.sneaky = self.made == SNEAKY
        self.pages[#self.pages + 1] = page
    end
end

function Shredder:score()
    local page = self.pages[1]
    local part = page.kind ~= "keep" and self.eaten / PAGE or 0
    return math.max(0, self.junk + part + self.bonus)
end

function Shredder:say(words, seconds)
    self.says, self.sayTime = words, seconds or 0.9
end

-- The page you'd be pulling out if you cranked back now: 1, 2 or nothing.
-- fed counts from the bottom of page 1.
function Shredder:pulling()
    if self.pages[1].picture and not self.pages[1].gone then return 1, 0 end
    if self.pages[2].picture and self.eaten > PAGE - EARLY then return 2, PAGE end
end

function Shredder:spitOut(which, edge)
    local page = table.remove(self.pages, which)
    local bite = math.max(0, self.eaten - edge)
    self.eaten = math.min(self.eaten, edge)
    self.fed, self.drop = self.eaten, DROP_TIME
    self.flying = { page = page, bite = bite, t = 0 }
    if page.kind == "trick" then
        self:say(S.oops)
        Sfx.play("shredOops")
    elseif bite <= CLEAN then
        self.bonus, self.saved = self.bonus + SPOTLESS_WORTH, self.saved + 1
        self:say(S.spotless)
        Sfx.play("shredSpotless")
    else
        self.bonus, self.saved = self.bonus + BITTEN_WORTH, self.saved + 1
        self:say(S.bitten)
        Sfx.play("shredBitten")
    end
    self:addPages()
end

-- turned: pixels of paper the crank asks for, backwards is negative
function Shredder:feed(turned)
    if self.tie > 0 then
        self.tie = self.tie + turned * TIE_PULL
        if self.tie <= 0 then
            self.tie = 0
            self:say(S.tieSafe, 0.7)
            Sfx.play("shredTieSafe")
        elseif self.tie >= TIE_LENGTH then
            self.state, self.t, self.speed = "choked", 0, 0
            self.chokes, self.bonus = self.chokes + 1, self.bonus - CHOKE_COST
            self:say(S.choked[math.random(#S.choked)], CHOKE_TIME)
            Sfx.play("shredGulp")
        end
        if turned < 0 or self.state == "choked" then return end
    end

    if turned < 0 then
        local which, edge = self:pulling()
        self.fed = math.max(self.eaten - math.max(PULL, which and self.eaten - edge or 0), self.fed + turned)
        self:growl(-turned)
        if which and self.eaten - self.fed >= PULL - 0.5 and self.fed <= edge + 0.5 then self:spitOut(which, edge) end -- 0.5: rounding
        return
    end

    local page, before = self.pages[1], self.eaten
    self.fed = self.fed + turned
    self.eaten = math.max(self.eaten, self.fed)
    self:growl(turned)
    if page.kind == "keep" and not page.gone then
        if before <= CLEAN and self.eaten > CLEAN then Sfx.play("shredBite") end
        if self.eaten > GONE then
            page.gone, self.lost, self.bonus = true, self.lost + 1, self.bonus - LOST_COST
            self:say(S.gone, 1.1)
            Sfx.play("shredLost")
        end
    end
    if self.eaten >= PAGE then
        self.fed, self.eaten = self.fed - PAGE, self.eaten - PAGE
        table.remove(self.pages, 1)
        if page.kind ~= "keep" then
            self.junk = self.junk + 1
            Sfx.play("shredPage")
        end
        if self.pages[1].sneaky then self.warned = 1.8 end
        self:addPages()
    end
    -- It goes for your tie while there's nothing else to worry about
    if self.ties[self.nextTie] and self.clock > self.ties[self.nextTie] and self.tie == 0
        and not self.pages[1].picture and not self.pages[2].picture then
        self.nextTie, self.tie = self.nextTie + 1, TIE_START
        Sfx.play("shredTie")
    end
end

function Shredder:growl(turned)
    self.grind = self.grind - turned
    if self.grind <= 0 then
        self.grind = 26
        Sfx.play(self.tie > 0 and "shredGroan" or "shredGrind")
    end
end

function Shredder:finish()
    self.state, self.t, self.sayTime = "done", 0, nil
    self.points = round(math.min(1000, 1000 * self:score() / FULL_MARKS))
    self.message = string.format(self.points >= 400 and S.done or S.doneBadly, self.points)
    Sfx.play(self.points >= 400 and "shredDone" or "shredDoneBadly")
end

function Shredder:update(dt)
    self.t = self.t + dt
    for _, timer in ipairs({ "sayTime", "warned" }) do
        if self[timer] then
            self[timer] = self[timer] - dt
            if self[timer] <= 0 then self[timer] = nil end
        end
    end
    if self.flying then
        self.flying.t = self.flying.t + dt
        if self.flying.t > 0.9 then self.flying = nil end
    end
    local change = playdate.getCrankChange()
    if self.state == "ready" then
        if self.t > 0.7 then self.state, self.t = "shredding", 0 end
        return
    end
    if self.state == "done" then
        if self.t > 2.2 or (self.t > 0.7 and playdate.buttonJustPressed(playdate.kButtonA)) then
            Game.eventDone(Shredder, self.points, string.format(S.note, self.saved))
        end
        return
    end

    self.clock = self.clock + dt
    if self.state == "choked" then
        if self.t > CHOKE_TIME then self.state, self.t, self.tie = "shredding", 0, 0 end
    elseif self.drop > 0 then
        self.drop = math.max(0, self.drop - dt)
    elseif dt > 0 then
        local turned = clamp(change * FEED, -FASTEST * dt, FASTEST * dt)
        self.speed = self.speed + (turned / dt - self.speed) * 0.3
        self:feed(turned)
    end
    if self.clock >= TIME then self:finish() end
end

-- One sheet. bottom is its lower edge on screen, x its middle
local function drawPage(page, x, bottom)
    local left = x - WIDE // 2
    gfx.setColor(gfx.kColorWhite)
    gfx.fillRect(left, bottom - PAGE, WIDE, PAGE)
    gfx.setColor(gfx.kColorBlack)
    gfx.fillRect(left, bottom - PAGE, 3, PAGE)
    gfx.fillRect(left + WIDE - 3, bottom - PAGE, 3, PAGE)
    gfx.fillRect(left, bottom - 2, WIDE, 3)
    gfx.fillRect(left, bottom - PAGE - 2, WIDE, 3)
    if page.picture then -- a card with a fancy border: picture above, words below
        gfx.setPattern(Pattern.mid)
        gfx.fillRect(left + 5, bottom - PAGE + 4, WIDE - 10, PAGE - 9)
        gfx.setColor(gfx.kColorWhite)
        gfx.fillRect(left + 10, bottom - PAGE + 9, WIDE - 20, PAGE - 19)
        pictures:getImage(page.picture):draw(x - 32, bottom - PAGE + 14)
        for i, word in ipairs(page.name) do
            text(Fonts.small, word, x, bottom - 30 - (#page.name - i) * 17, "center")
        end
    else
        text(Fonts.small, page.name[1], x, bottom - 26, "center")
        gfx.setColor(gfx.kColorBlack)
        for i = 0, 6 do gfx.fillRect(left + 18, bottom - PAGE + 14 + i * 12, i % 3 == 2 and 36 or 60, 2) end
    end
end

-- White teeth marks along a bitten edge
local function drawBite(x, y)
    for i = 0, 7 do
        local bx = x - WIDE // 2 + i * 12
        gfx.setColor(gfx.kColorWhite)
        gfx.fillTriangle(bx, y + 1, bx + 12, y + 1, bx + 6, y - 9)
        gfx.setColor(gfx.kColorBlack)
        gfx.setLineWidth(2)
        gfx.drawLine(bx, y, bx + 6, y - 9)
        gfx.drawLine(bx + 6, y - 9, bx + 12, y)
    end
    gfx.setLineWidth(1)
end

function Shredder:drawPaper()
    local edge = TEETH - round(self.eaten - self.fed) -- lowest bit that isn't ribbons
    gfx.setClipRect(0, 0, 400, edge)
    for i = #self.pages, 1, -1 do
        local up = self.drop > 0 and self.flying and i >= (self.eaten > 0 and 2 or 1) and self.drop / DROP_TIME * PAGE or 0
        drawPage(self.pages[i], PAPER, TEETH - round((i - 1) * PAGE - self.fed + up))
    end
    gfx.clearClipRect()
    if edge < TEETH then drawBite(PAPER, edge) end
end

-- The tie, sagging from your collar to its tip
local function drawTie(x1, y1, x2, y2, sag)
    for pass = 1, 2 do
        gfx.setColor(pass == 1 and gfx.kColorWhite or gfx.kColorBlack)
        gfx.setLineWidth(pass == 1 and 17 or 12)
        local px, py = x1, y1
        for i = 1, 6 do
            local f = i / 6
            local x, y = x1 + (x2 - x1) * f, y1 + (y2 - y1) * f + sag * math.sin(f * math.pi)
            gfx.drawLine(px, py, x, y)
            px, py = x, y
        end
    end
    gfx.setLineWidth(1)
end

function Shredder:draw()
    background:draw(0, 0)
    local choked = self.state == "choked"
    local caught = self.tie > 0
    local page = self.pages[1]
    local biting = page.kind == "keep" and not page.gone and self.eaten > 0 and self.state == "shredding"
    local shake = (biting or caught) and math.floor(self.t * 30) % 2 * 2 - 1 or 0

    -- You, dragged towards the teeth by your tie
    local pull = choked and 1 or math.min(1, self.tie / TIE_LENGTH)
    local x, y = 22 + round(pull * 56), 56 + round(pull * 12)
    local pose = 1
    if self.state == "done" then pose = self.points >= 400 and 3 or 4
    elseif choked or caught or biting or (page.gone and self.sayTime) then pose = 4
    elseif self.flying then pose = self.flying.page.kind == "keep" and 3 or 2 end
    gfx.setClipRect(0, 0, 400, 196)
    you:getImage(pose):draw(x + (caught and shake or 0), y)
    gfx.clearClipRect()

    self:drawPaper()
    if caught or choked then
        gfx.setColor(gfx.kColorWhite) -- hide the one in the picture
        gfx.fillRect(x + 45, y + 88, 20, 40)
        drawTie(x + 55, y + 80, PAPER - 40, TEETH + 2, (1 - pull) * 26)
    end
    machine:draw(PAPER - 72, TEETH - 6 + shake)

    -- The handle turns with the real crank
    local turn = math.rad(playdate.getCrankPosition())
    local hx, hy = 338 + round(24 * math.sin(turn)), 176 - round(24 * math.cos(turn))
    gfx.setColor(gfx.kColorBlack)
    gfx.fillRect(306, 172, 34, 8)
    gfx.setLineWidth(8)
    gfx.drawLine(338, 176, hx, hy)
    gfx.setLineWidth(1)
    gfx.fillCircleAtPoint(338, 176, 7)
    gfx.fillCircleAtPoint(hx, hy, 9)
    gfx.setColor(gfx.kColorWhite)
    gfx.fillCircleAtPoint(hx, hy, 4)
    if biting or (caught and not choked) then text(Fonts.body, S.back, 352, 120, "center") end

    -- Ribbons falling into the bin, which slowly fills up
    local pile = math.min(26, 1 + self.junk)
    gfx.setColor(gfx.kColorBlack)
    for i = 0, 11 do
        local rx = PAPER - 44 + i * 8
        gfx.fillRect(rx, BIN_FLOOR - pile - (i * 5) % 4, 2, pile + (i * 5) % 4)
        if self.speed > 20 and self.state == "shredding" then
            gfx.fillRect(rx + math.floor(self.eaten / 9 + i) % 3, BIN_TOP, 2, BIN_FLOOR - BIN_TOP - pile)
        end
    end

    -- A page on its way to safety, minus whatever got chewed
    if self.flying then
        local t = self.flying.t
        local fx, fy = round(PAPER + 60 + t * 260), round(TEETH - 8 - t * 260 + t * t * 330)
        gfx.setClipRect(0, 0, 400, math.max(1, fy - round(self.flying.bite)))
        drawPage(self.flying.page, fx, fy)
        gfx.clearClipRect()
        if self.flying.bite > CLEAN then drawBite(fx, fy - round(self.flying.bite)) end
    end

    text(Fonts.big, math.floor(self:score()), 10, 6)
    panel(334, 6, 60, 27, 5)
    text(Fonts.body, string.format(S.timer, math.max(0, TIME - self.clock)), 364, 10, "center")
    if self.state == "done" then
        banner(self.message, 200, 8)
    elseif choked then
        banner(self.says, 200, 8)
    elseif caught then
        banner(S.tie, 200, 8)
    elseif biting then
        banner(string.format(S.biting, table.concat(page.name, " ")), 196, 8, Fonts.small)
    elseif self.sayTime then
        banner(self.says, 200, 8)
    elseif self.clock < 2 then
        banner(S.ready, 200, 8)
    elseif self.warned then
        banner(S.sneaky, 200, 8)
    end
end

Schedule.register("shredder", Shredder)
