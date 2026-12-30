-- The workday, hour by hour. 9:00 and 5:00 are the same every day; the hours
-- between pick one of their events.
-- An event joins the game when its file calls Schedule.register(id, class).
-- Until then its slot is skipped, and the clock spins straight past it.
-- style = the control used, so the picker can avoid repeats back to back.
Schedule = {}

Schedule.slots = {
    { hour = 9,  events = { { id = "hat", style = "crank" } } },
    { hour = 10, events = { { id = "coffee", style = "tilt" },      { id = "pour", style = "crank" } } },
    { hour = 11, events = { { id = "cooler", style = "mash" },      { id = "printer", style = "mix" } } },
    { hour = 12, events = { { id = "microwave", style = "timing" }, { id = "soup", style = "blow" } } },
    { hour = 1,  events = { { id = "pencil", style = "crank" },     { id = "stamp", style = "rhythm" } } },
    { hour = 2,  events = { { id = "plane", style = "crank" },      { id = "ball", style = "aim" } } },
    { hour = 3,  events = { { id = "shredder", style = "crank" },   { id = "vending", style = "dpad" } } },
    { hour = 4,  events = { { id = "chair", style = "crank" },      { id = "elevator", style = "mash" } } },
    { hour = 5,  events = { { id = "home", style = "tilt" } } },
}

Schedule.classes = {}

function Schedule.register(id, class)
    class.id = id
    Schedule.classes[id] = class
end

-- Every finished event in clock order, for the practice menu
function Schedule.built()
    local list = {}
    for _, slot in ipairs(Schedule.slots) do
        for _, e in ipairs(slot.events) do
            if Schedule.classes[e.id] then
                list[#list + 1] = { hour = slot.hour, class = Schedule.classes[e.id] }
            end
        end
    end
    return list
end

-- One event per slot: random, but not the same control style twice running
-- unless there is no other choice.
function Schedule.pick(rng)
    local day, lastStyle = {}, nil
    for _, slot in ipairs(Schedule.slots) do
        local ready, fresh = {}, {}
        for _, e in ipairs(slot.events) do
            if Schedule.classes[e.id] then
                ready[#ready + 1] = e
                if e.style ~= lastStyle then fresh[#fresh + 1] = e end
            end
        end
        local pool = #fresh > 0 and fresh or ready
        if #pool > 0 then
            local e = pool[rng:int(1, #pool)]
            day[#day + 1] = { hour = slot.hour, class = Schedule.classes[e.id] }
            -- 9:00 never changes, so counting it would mean the same 10:00 every day
            if slot.hour ~= 9 then lastStyle = e.style end
        end
    end
    return day
end
