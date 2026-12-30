-- Runs one scene at a time and moves the player through the day.
-- A scene is a table with update(dt) and draw().
--   title -> [ clock -> intro -> event -> score ] x events -> results -> today
local gfx <const> = playdate.graphics

Game = { mode = "daily", day = {}, index = 0, scores = {} }

local scene, nextScene
local lastMs = 0

-- Takes effect next frame, so every scene updates before it is first drawn
function Game.go(newScene)
    nextScene = newScene
end

-- Whatever was quit halfway may have left these running
local function tidy()
    playdate.stopAccelerometer()
    Mic.stop()
    Sfx.hush()
end

-- row is the menu line to start on
function Game.title(row)
    tidy()
    Game.go(TitleScene.new(row))
end

function Game.askToReset()
    tidy()
    Game.go(ResetScene.new())
end

-- class is the event you just played, to start the list there
function Game.arcade(class)
    Sfx.hush()
    Game.go(ArcadeScene.new(class))
end

-- mode: "daily" for the whole day, or "arcade" to play one entry from
-- Schedule.built over and over
function Game.startShift(mode, oneEntry)
    Game.mode = mode
    Game.index, Game.scores = 0, {}
    if mode == "daily" then Game.resumeToday() else Game.day = { oneEntry } end
    Game.nextEvent()
end

-- One go a day. If you stopped partway, carry on from there; an event you quit
-- halfway through counts as 0
function Game.resumeToday()
    local shift = Save.shift() or Save.beginShift()
    if shift.started > #shift.scores then Save.finishEvent(0) end
    Game.seed = shift.day
    Game.day = Schedule.pick(Rng.new(Game.seed))
    for i, score in ipairs(shift.scores) do
        Game.scores[i] = { name = Game.day[i].class.name, score = score }
    end
    Game.index = #shift.scores
end

function Game.nextEvent()
    local from = Game.index == 0 and 8.5 or Game.day[Game.index].hour
    Game.index = Game.index + 1
    local entry = Game.day[Game.index]
    if Game.mode ~= "daily" then
        if entry then Game.go(IntroScene.new(entry)) else Game.title() end
    elseif entry then
        Game.go(ClockScene.new(from, entry.hour, function() Game.go(IntroScene.new(entry)) end))
    else -- the last event is at 5:00 already
        Game.go(ResultsScene.new())
    end
end

-- In Today's Shift each event has its own random numbers, set by the date and
-- its place in the day. Sharing them would mean that how you play one event
-- changes the next, and then not everybody gets the same shift
function Game.playEvent(entry)
    local seed = playdate.getCurrentTimeMilliseconds()
    if Game.mode == "daily" then
        seed = Game.seed + Game.index * 1009
        Save.beginEvent(Game.index)
    end
    Game.go(entry.class.new(Rng.new(seed)))
end

-- Arcade only: same event again, straight away
function Game.retry()
    Game.scores = {}
    Game.playEvent(Game.day[1])
end

-- Events call this when they finish. score is 0-1000, note is a short result.
function Game.eventDone(class, score, note)
    score = clamp(round(score), 0, 1000)
    Game.scores[#Game.scores + 1] = { name = class.name, score = score }
    if Game.mode == "daily" then Save.finishEvent(score) end
    Game.go(ScoreScene.new(scene, score, note, Save.event(class.id, score)))
end

function Game.total()
    local t = 0
    for _, s in ipairs(Game.scores) do t = t + s.score end
    return t
end

-- 1 exceeds expectations, 2 meets them, 3 needs improvement, 4 see me.
-- fraction is 0-1 of a perfect score.
function Game.grade(fraction)
    if fraction >= 0.85 then return 1 end
    if fraction >= 0.65 then return 2 end
    if fraction >= 0.4 then return 3 end
    return 4
end

function Game.start()
    local menu = playdate.getSystemMenu()
    menu:addMenuItem(Strings.title.quit, function() Game.title() end)
    menu:addMenuItem(Strings.title.reset, Game.askToReset)
    if playdate.isSimulator then -- play Today's Shift again while testing
        menu:addMenuItem("replay today", function()
            Save.forgetToday()
            Game.title()
        end)
    end
    lastMs = playdate.getCurrentTimeMilliseconds()
    Game.title()
end

function Game.update()
    local now = playdate.getCurrentTimeMilliseconds()
    local dt = math.min((now - lastMs) / 1000, 0.1) -- cap it, so a pause can't skip time
    lastMs = now
    if nextScene then scene, nextScene = nextScene, nil end
    Sfx.update(dt)
    scene:update(dt)
    gfx.clear(gfx.kColorWhite)
    scene:draw()
end
