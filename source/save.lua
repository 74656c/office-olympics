-- Scores, written to the Playdate whenever something changes.
Save = playdate.datastore.read("scores") or {}
Save.events = Save.events or {} -- event id -> best score, from Today's Shift and Arcade
Save.seen = Save.seen or {}     -- event id -> true once its how-to card was read
Save.bestShift = Save.bestShift or 0
-- Save.today is the latest Today's Shift: { day, scores for each event finished,
-- started = how many were begun, total once it's over, posted once it's online }

local function store() playdate.datastore.write(Save, "scores") end

-- Every best score. The how-to cards you've read stay read, and today's shift
-- stays played: otherwise this would be a way to have another go
function Save.reset()
    Save.events, Save.bestShift = {}, 0
    store()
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

-- Returns true when it's your best shift ever
function Save.finishShift(total)
    Save.today.total = total
    local record = total > Save.bestShift
    if record then Save.bestShift = total end
    store()
    return record
end

function Save.posted(shift)
    shift.posted = true
    store()
end

-- For testing in the Simulator
function Save.forgetToday()
    Save.today = nil
    store()
end
