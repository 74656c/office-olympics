-- Runs one scene at a time and moves the player through the day.
-- A scene is a table with update(dt) and draw().
--   title -> [ clock -> intro -> event -> score ] x events -> clock -> results
local gfx <const> = playdate.graphics

Game = { mode = "random", day = {}, index = 0, scores = {} }

local scene, nextScene
local lastMs = 0

-- Takes effect next frame, so every scene updates before it is first drawn
function Game.go(newScene)
    nextScene = newScene
end

function Game.title()
    playdate.stopAccelerometer() -- in case Coffee Carry or Home Time was quit halfway
    Mic.stop() -- or Hot Soup, or Printer Error
    Sfx.hush()
    Game.go(TitleScene.new())
end

-- mode: "random", "daily" or "practice" (which needs one entry from Schedule.built)
function Game.startShift(mode, practiceEntry)
    local seed = mode == "daily" and Save.today() or playdate.getCurrentTimeMilliseconds()
    Game.mode = mode
    Game.rng = Rng.new(seed)
    Game.day = practiceEntry and { practiceEntry } or Schedule.pick(Game.rng)
    Game.index, Game.scores = 0, {}
    Game.nextEvent()
end

function Game.nextEvent()
    local from = Game.index == 0 and 8.5 or Game.day[Game.index].hour
    Game.index = Game.index + 1
    local entry = Game.day[Game.index]
    if Game.mode == "practice" then
        if entry then Game.go(IntroScene.new(entry)) else Game.title() end
    elseif entry then
        Game.go(ClockScene.new(from, entry.hour, function() Game.go(IntroScene.new(entry)) end))
    else -- the last event is at 5:00 already
        Game.go(ResultsScene.new())
    end
end

function Game.playEvent(entry)
    Game.go(entry.class.new(Game.rng))
end

-- Practice only: same event again, straight away
function Game.retry()
    Game.scores = {}
    Game.playEvent(Game.day[1])
end

-- Events call this when they finish. score is 0-1000, note is a short result.
function Game.eventDone(class, score, note)
    score = clamp(round(score), 0, 1000)
    Game.scores[#Game.scores + 1] = { name = class.name, score = score }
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
    playdate.getSystemMenu():addMenuItem(Strings.title.quit, Game.title)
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
