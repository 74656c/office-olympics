-- Scores, written to the Playdate whenever something changes.
Save = playdate.datastore.read("scores") or {}
Save.events = Save.events or {} -- event id -> best score, from Today's Shift and Arcade
Save.seen = Save.seen or {}     -- event id -> true once its how-to card was read
Save.bestShift = Save.bestShift or 0
-- Save.today is the latest Today's Shift: { day, scores for each event finished,
-- started = how many were begun, total once it's over, posted once it's online }

local function store() playdate.datastore.write(Save, "scores") end

-- Every shift you've finished, oldest first: { day, total, scores and events in
-- order, rank if we know it }. It has its own file because it keeps growing,
-- and it's only written once or twice a day
History = playdate.datastore.read("history") or {}
local KEEP <const> = 400 -- days

local function storeHistory() playdate.datastore.write(History, "history") end

-- Every best score, and your history. The how-to cards you've read stay read, and today's shift
-- stays played: otherwise this would be a way to have another go
function Save.reset()
    Save.events, Save.bestShift = {}, 0
    store()
    History = {}
    storeHistory()
end

-- The day changes at midnight GMT, like Panic's daily scoreboards
function Save.date()
    local t = playdate.getGMTTime()
    return t.year * 10000 + t.month * 100 + t.day
end

-- Seconds until the next shift
function Save.untilTomorrow()
    local t = playdate.getGMTTime()
    return 86400 - t.hour * 3600 - t.minute * 60 - t.second
end

function Save.markSeen(id)
    if Save.seen[id] then return end
    Save.seen[id] = true
    store()
end

-- Returns true when the score is a new record.
function Save.event(id, score)
    if score <= (Save.events[id] or 0) then return false end
    Save.events[id] = score
    store()
    return true
end

-- Today's Shift: one go a day ------------------------------------------

-- Today's, if you've begun it
function Save.shift()
    return Save.today and Save.today.day == Save.date() and Save.today or nil
end

function Save.beginShift()
    Save.today = { day = Save.date(), scores = {}, started = 0 }
    store()
    return Save.today
end

-- From here on the event counts, even if you quit it
function Save.beginEvent(index)
    Save.today.started = index
    store()
end

function Save.finishEvent(score)
    Save.today.scores[#Save.today.scores + 1] = score
    store()
end

-- events is the id of each one. Returns true when it's your best shift ever
function Save.finishShift(total, events)
    Save.today.total = total
    local last = History[#History]
    if last and last.day == Save.today.day then table.remove(History) end -- played again while testing
    History[#History + 1] = { day = Save.today.day, total = total, scores = Save.today.scores, events = events }
    if #History > KEEP then table.remove(History, 1) end
    storeHistory()
    local record = total > Save.bestShift
    if record then Save.bestShift = total end
    store()
    return record
end

-- result is what the scoreboard sent back. There's no rank if it was offline
function Save.posted(shift, result)
    shift.posted = true
    if result and result.player then Save.player = result.player end
    store()
    if result and result.rank then Save.rank(result.rank) end
end

-- Your place today, as of now
function Save.rank(rank)
    local last = History[#History]
    if last and last.day == Save.date() and last.rank ~= rank then
        last.rank = rank
        storeHistory()
    end
end

-- For testing in the Simulator
function Save.forgetToday()
    Save.today = nil
    store()
end
