-- High scores. One small table, written whenever a record falls.
Save = playdate.datastore.read("scores") or {}
Save.events = Save.events or {} -- event id -> best score
Save.seen = Save.seen or {}     -- event id -> true once its how-to card was read
Save.best = Save.best or 0      -- best random shift
Save.daily = Save.daily or { day = 0, best = 0 }

local function store() playdate.datastore.write(Save, "scores") end

function Save.today()
    local t = playdate.getTime()
    return t.year * 10000 + t.month * 100 + t.day
end

function Save.markSeen(id)
    if Save.seen[id] then return end
    Save.seen[id] = true
    store()
end

-- These return true when the score is a new record.
function Save.event(id, score)
    if score <= (Save.events[id] or 0) then return false end
    Save.events[id] = score
    store()
    return true
end

function Save.dailyBest()
    return Save.daily.day == Save.today() and Save.daily.best or 0
end

function Save.shift(mode, total)
    if mode == "daily" then
        if total <= Save.dailyBest() then return false end
        Save.daily = { day = Save.today(), best = total }
    else
        if total <= Save.best then return false end
        Save.best = total
    end
    store()
    return true
end
