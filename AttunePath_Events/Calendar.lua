-- When each event runs. Days are counted from 1 January 1970, in realm time; a fraction is the time of day.
local _, ns = ...
setmetatable(ns, { __index = AttunePath }) -- the core's helpers

-- Day number of a date (Gregorian calendar).
local function day(y, m, d)
    if m <= 2 then y, m = y - 1, m + 12 end
    return 365 * y + math.floor(y / 4) - math.floor(y / 100) + math.floor(y / 400) + math.floor((153 * (m - 3) + 2) / 5) + d - 719469
end
ns.Day = day
local function weekday(n) return (math.floor(n) + 4) % 7 end -- 0 = Sunday
local function dateOf(n)
    n = math.floor(n)
    local y = 1970 + math.floor(n / 365.2425)
    if day(y + 1, 1, 1) <= n then y = y + 1 elseif day(y, 1, 1) > n then y = y - 1 end
    local m = 12
    while day(y, m, 1) > n do m = m - 1 end
    return y, m, n - day(y, m, 1) + 1
end
ns.DateOf = dateOf
local DAYS = { [0] = "Sun", "Mon", "Tue", "Wed", "Thu", "Fri", "Sat" }
local MONTHS = { "Jan", "Feb", "Mar", "Apr", "May", "Jun", "Jul", "Aug", "Sep", "Oct", "Nov", "Dec" }
function ns.DateText(n)
    local _, m, d = dateOf(n)
    return ("%s %d %s"):format(DAYS[weekday(n)], d, MONTHS[m])
end

function ns.Now()
    local ok, t = pcall(C_DateAndTime.GetCurrentCalendarTime)
    if ok and t and t.year and t.year > 2000 then return day(t.year, t.month, t.monthDay) + (t.hour + t.minute / 60) / 24 end
    return GetServerTime() / 86400
end

-- The Faire opens on a Monday that depends on the weekday of the 1st. Odd months Elwynn Forest, even months Mulgore.
local FAIRE = { [0] = 9, 8, 7, 6, 5, 4, 10 }
local function faire(now)
    local y, m = dateOf(now)
    for _ = 1, 3 do
        local from = day(y, m, FAIRE[weekday(day(y, m, 1))])
        if from + 7 > now then return from, from + 7, m % 2 == 1 and "elwynn" or "mulgore" end
        m = m + 1
        if m > 12 then y, m = y + 1, 1 end
    end
end
local function once(from, to)
    return function(now) if now < to then return from, to end end
end

-- guide = AttunePath has steps for it. sure = how the dates are known.
ns.calendar = {
    { id = "winter", name = "Feast of Winter Veil", guide = true, sure = "Dates announced by Blizzard.", when = function(now)
        local y = dateOf(now)
        if now < day(y, 1, 2) + 0.25 then y = y - 1 end
        return day(y, 12, 15), day(y + 1, 1, 2) + 0.25
    end },
    { id = "faire", name = "Darkmoon Faire", guide = true, sure = "From the in-game calendar, not announced by Blizzard.", when = faire },
    { id = "fishing", name = "Stranglethorn Fishing Extravaganza", guide = true, sure = "Every Sunday from 14:00 to 16:00 realm time.", when = function(now)
        local sunday = math.floor(now) + (7 - weekday(now)) % 7
        if now >= sunday + 16 / 24 then sunday = sunday + 7 end
        return sunday + 14 / 24, sunday + 16 / 24
    end },
    { id = "lunar", name = "Lunar Festival", guide = true,
        sure = "Dates from the in-game calendar. The quests are the ones from Classic, so they may differ in Forever.",
        when = once(day(2027, 2, 2), day(2027, 2, 16)) },
    { id = "love", name = "Love is in the Air", when = once(day(2027, 2, 11), day(2027, 2, 16)) },
    { id = "noble", name = "Noblegarden", when = once(day(2027, 3, 29), day(2027, 3, 30)) },
    { id = "midsummer", name = "Midsummer Fire Festival", when = once(day(2027, 6, 21), day(2027, 7, 5)) },
    { id = "harvest", name = "Harvest Festival", when = once(day(2027, 9, 11), day(2027, 9, 18)) },
    { id = "hallow", name = "Hallow's End", when = once(day(2027, 10, 18), day(2027, 11, 2)) },
}

-- Every event with its next (or current) dates, soonest first: { event, from, to, on, where }
function ns.Upcoming(now)
    local list = {}
    for i, e in ipairs(ns.calendar) do
        local from, to, where = e.when(now)
        if from then list[#list + 1] = { event = e, from = from, to = to, on = now >= from, where = where, n = i } end
    end
    table.sort(list, function(a, b)
        if a.on ~= b.on then return a.on end
        local x, y = a.on and a.to or a.from, b.on and b.to or b.from
        if x ~= y then return x < y end
        return a.n < b.n
    end)
    return list
end
-- The event to show: your own pick while it lasts, else the one that is on and ends first, else the next one.
-- The weekly fishing contest is never picked for you; the tracker mentions it on Sundays.
function ns.PickEvent(now)
    local list = ns.Upcoming(now)
    local pick = ns.db.event
    if pick then
        for _, one in ipairs(list) do if one.event.id == pick.id and one.to == pick.to then return one, list end end
        ns.db.event = nil
    end
    for _, one in ipairs(list) do if one.event.guide and one.event.id ~= "fishing" then return one, list end end
end
