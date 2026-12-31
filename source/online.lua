-- Today's Shift on Panic's online scoreboard. That only works for games in
-- Catalog; anywhere else every call comes back as an error, and the game just
-- does without. Fetching can take ten seconds or more, so nothing waits for it.
-- https://help.play.date/catalog-developer/scoreboard-api/
Online = { state = "none", scores = {} } -- "none", "loading", "ready" or "failed"

local BOARD <const> = "today" -- the board's ID on Panic's site: a daily one, highest first

local function fetch()
    playdate.scoreboards.getScores(BOARD, function(status, result)
        if status.code == "OK" and result and result.scores then
            Online.state, Online.scores = "ready", result.scores
            for _, s in ipairs(result.scores) do
                if s.player == Save.player then Save.rank(s.rank) end
            end
        else
            Online.state = "failed"
        end
    end)
end

-- Post today's score if it hasn't been yet, then get the list. One call at a
-- time: the next has to wait for the last one's answer
function Online.refresh()
    if Online.state == "loading" then return end
    if not playdate.scoreboards then
        Online.state = "failed"
        return
    end
    Online.state = "loading"
    local shift = Save.shift()
    if shift and shift.total and shift.total > 0 and not shift.posted then
        playdate.scoreboards.addScore(BOARD, shift.total, function(status, result)
            -- Without Wi-Fi this is still OK: the Playdate sends it later
            if status.code == "OK" then Save.posted(shift, result) end
            fetch()
        end)
    else
        fetch()
    end
end
