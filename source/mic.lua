-- The microphone, shared by the events you blow in. Only one listens at a time.
local input <const> = playdate.sound.micinput

Mic = { on = false }
local asked = false

-- Call this from update(): the first time, the game waits here while the
-- Playdate asks for permission. Mic.on says whether it worked.
function Mic.start(reason)
    if not asked then
        asked = true
        input.requestAccess(reason)
    end
    Mic.on = input.startListening() and true or false
end

function Mic.stop()
    if Mic.on then input.stopListening() end
    Mic.on = false
end

function Mic.level() -- 0 to 1
    return Mic.on and input.getLevel() or 0
end
