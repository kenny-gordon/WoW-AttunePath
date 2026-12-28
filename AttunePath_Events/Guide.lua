-- Seasonal events: shows the one that is on now, else prepares for the next.
local _, ns = ...
local GOLD, GREY, GREEN = "|cffffd100", "|cff9d9d9d", "|cff40ff40"

-- Darkmoon Faire hand-ins, five tiers per person: { quest, item, amount, name }. Each gives 250 reputation too.
local TIERS = { { 1, 1, 500 }, { 10, 4, 1100 }, { 20, 8, 1700 }, { 30, 12, 2500 }, { 40, 20, 5999 } } -- level, tickets, reputation cap
local handins = {
    { "kerri", "Kerri Hicks (Blacksmithing)", { { 7889, 3240, 10, "Coarse Weightstone" } }, { { 7890, 3486, 7, "Heavy Grinding Stone" } },
        { { 7891, 3835, 3, "Green Iron Bracers" } }, { { 7892, 7945, 3, "Big Black Mace" } }, { { 7893, 12644, 8, "Dense Grinding Stone" } } },
    { "chronos", "Chronos (Leatherworking)", { { 7881, 2309, 3, "Embossed Leather Boots" } }, { { 7882, 2314, 3, "Toughened Leather Armor" } },
        { { 7883, 5739, 3, "Barbaric Harness" } }, { { 7884, 8185, 1, "Turtle Scale Leggings" } }, { { 7885, 15564, 8, "Rugged Armor Kit" } } },
    { "rinling", "Rinling (Engineering)", { { 7894, 4363, 3, "Copper Modulator" } }, { { 7895, 4375, 7, "Whirring Bronze Gizmo" } },
        { { 7896, 9313, 36, "Green Firework" } }, { { 7897, 11590, 6, "Mechanical Repair Kit" } }, { { 7898, 15994, 6, "Thorium Widget" } } },
    { "yebb", "Yebb Neblegear (drops from animals)", { { 7899, 5134, 5, "Small Furry Paw" } }, { { 7900, 11407, 5, "Torn Bear Pelt" } },
        { { 7901, 4582, 5, "Soft Bushy Tail" } }, { { 7902, 5117, 5, "Vibrant Plume" } },
        { { 7903, 11404, 10, "Evil Bat Eye" }, { 8222, 19933, 10, "Glowing Scorpid Blood" } } },
}
ns.handins = handins
ns.decks = { { 7907, 19228, "Beasts Deck" }, { 7927, 19277, "Portals Deck" }, { 7928, 19257, "Warlords Deck" }, { 7929, 19267, "Elementals Deck" } }
local byItem = {}
for _, who in ipairs(handins) do
    for tier = 1, 5 do for _, h in ipairs(who[tier + 2]) do byItem[h[2]] = { h[3], TIERS[tier][2], who[2] } end end
end

local function rep()
    local data = C_Reputation.GetFactionDataByID(909)
    return data and data.currentStanding or 0
end
local function open(tier) return UnitLevel("player") >= TIERS[tier][1] and rep() < TIERS[tier][3] end
-- Tickets from what you carry now, for the tiers still open to you.
function ns.TicketsReady()
    local sum = 0
    for _, who in ipairs(handins) do
        for tier = 1, 5 do
            if open(tier) then
                for _, h in ipairs(who[tier + 2]) do sum = sum + math.floor(ns.Count(h[2]) / h[3]) * TIERS[tier][2] end
            end
        end
    end
    return sum
end

local function faireAt()
    for _, one in ipairs(ns.Upcoming(ns.Now())) do if one.event.id == "faire" then return one.where end end
end
local function drawTickets(list)
    list:Add("You have " .. GOLD .. ns.Count(19182, true) .. "|r tickets, and hand-ins for " .. GOLD .. ns.TicketsReady() .. "|r more in your bags.", 0, nil, "GameFontNormal")
    list:Add("Hand-ins repeat. Each also gives 250 reputation, and the small ones stop once your reputation is high enough.", 0)
    for _, who in ipairs(handins) do
        list.y = list.y + 6
        list:Add(who[2], 0, { tip = "Click: waypoint", click = function() ns.SetWaypoint({ at = ns.FairePlace(faireAt(), who[1]) }, true) end }, "GameFontNormal")
        for tier = 1, 5 do
            for _, h in ipairs(who[tier + 2]) do
                local have, price = ns.Count(h[2], true), ns.Price(h[2])
                local can = open(tier)
                list:Add(("%s%d/%d|r %s  %s%d ticket%s%s%s|r"):format(not can and GREY or have >= h[3] and GREEN or "|cffffffff", have, h[3], ns.ItemName(h[2], h[4]),
                    GREY, TIERS[tier][2], TIERS[tier][2] == 1 and "" or "s", price and ", " .. ns.Money(math.floor(price * h[3] / TIERS[tier][2])) .. " per ticket" or "",
                    can and "" or UnitLevel("player") < TIERS[tier][1] and ", from level " .. TIERS[tier][1] or ", done: your reputation is too high"), 12, ns.ItemData(h[2]))
            end
        end
    end
    list.y = list.y + 8
    list:Add("Prizes", 0, nil, "GameFontNormal")
    for _, line in ipairs({ "5 tickets: Minor Darkmoon Prize", "12 tickets: Lesser Darkmoon Prize", "40 tickets: Greater Darkmoon Prize",
        "50 tickets: Darkmoon Storage Box, a 14-slot bag", "1200 tickets: the amulet or the orb" }) do list:Add("- " .. line, 0) end
    list.y = list.y + 8
    list:Add("Sayge's buffs: first answer, second answer", 0, nil, "GameFontNormal")
    for _, b in ipairs({ { "Damage", 1, 1 }, { "Resistances", 1, 2 }, { "Armor", 1, 3 }, { "Spirit", 2, 1 }, { "Intellect", 2, 2 }, { "Stamina", 3, 1 },
        { "Strength", 3, 2 }, { "Agility", 3, 3 } }) do list:Add(("%s%s|r  %d, then %d"):format(GOLD, b[1], b[2], b[3]), 12) end
end

local current, upcoming, shown
local function look()
    current, upcoming = ns.PickEvent(ns.Now())
    return current.event.id .. (current.on and ":on:" or ":soon:") .. math.floor(current.from) .. ":" .. select(3, ns.DateOf(ns.Now()))
end
local function rebuild() ns.Activate("events") end

local function span(one)
    if one.event.id == "fishing" then return ns.DateText(one.from) .. ", 14:00 to 16:00" end
    -- An event that ends at midnight has its last full day before that.
    local last = one.to == math.floor(one.to) and one.to - 1 or one.to
    return math.floor(one.from) == math.floor(last) and ns.DateText(one.from) or ns.DateText(one.from) .. " to " .. ns.DateText(last)
end

local function drawCalendar(list)
    list:Add("Now showing: " .. GOLD .. current.event.name .. "|r" .. (ns.db.event and GREY .. " (your pick)|r" or ""), 0, nil, "GameFontNormal")
    if ns.db.event then
        list:Add("Back to the event that is on now", 12, { tip = "Click to let the guide choose again", click = function() ns.db.event = nil rebuild() end })
    end
    list.y = list.y + 6
    for _, one in ipairs(upcoming) do
        local e = one.event
        list:Add((one.on and GREEN .. "On now|r  " or "") .. (e.guide and GOLD or "|cffcccccc") .. e.name .. "|r  " .. span(one)
            .. (one.where and " in " .. ns.faire[one.where].name or ""), 0, e.guide and { tip = "Click to show this guide", click = function()
                ns.db.event = { id = e.id, to = one.to }
                rebuild()
                ns.ShowTab("route")
            end } or nil, "GameFontHighlight")
        list:Add(GREY .. (e.sure or "Dates from the in-game calendar. No steps yet: Forever's version has not been seen.") .. "|r", 12)
        list.y = list.y + 3
    end
    list.y = list.y + 6
    list:Add("Children's Week is not in the calendar yet. Only Winter Veil has dates from Blizzard, so check the in-game calendar before you plan around another one.", 0)
end

ns.RegisterGuide({
    id = "events",
    title = "Seasonal events",
    places = ns.places,
    chains = { { id = "events", label = "EVENT", name = "Seasonal events", color = "ff66ccff" } },
    build = function(faction)
        shown = look()
        return ns.BuildEvent(current, faction)
    end,
    -- An event can start, end or change while you play.
    refresh = function() if look() ~= shown then rebuild() end end,
    -- Events come back, so a manual tick only counts for this time.
    key = function(step)
        local function id(q) return type(q) == "table" and q[1] or q or 0 end
        return table.concat({ "events", math.floor(current.from), step.key or 0, id(step.a), id(step.t), id(step.o), step.i and step.i[1] or 0 }, ":")
    end,
    goals = { { id = "event", label = "Event", get = function() return ns.db.event and ns.db.event.id or "auto" end, options = function()
        local list, seen = { { "auto", "Whatever is on now, or comes next" } }, {}
        for _, one in ipairs(upcoming) do
            if one.event.guide and not seen[one.event.id] then
                seen[one.event.id] = true
                list[#list + 1] = { one.event.id, one.event.name, one.on and "on now" or span(one) }
            end
        end
        return list
    end, set = function(id)
        ns.db.event = nil
        for i = #upcoming, 1, -1 do
            if upcoming[i].event.id == id then ns.db.event = { id = id, to = upcoming[i].to } end
        end
        rebuild()
    end } },
    hidden = function(step) return step.hide ~= nil and step.hide() end,
    tracker = function(list)
        local function row(text) list:Add(text, 0, { tip = "Click for the calendar", click = function() ns.ShowTab("calendar") end }) end
        local now = ns.Now()
        row(GOLD .. current.event.name .. ":|r " .. (current.on and "until " .. span(current):gsub("^.* to ", "") or "starts " .. span(current):gsub(" to .*$", "")))
        for _, one in ipairs(upcoming) do
            if one ~= current and one.event.guide and (one.on or (one.event.id == "fishing" and math.floor(one.from) == math.floor(now))) then
                row(GREY .. (one.on and "Also on now: " or "Today at 14:00: ") .. one.event.name .. "|r")
            end
        end
    end,
    progress = function() return current and GOLD .. current.event.name .. "|r" or nil end,
    tooltip = function(id)
        local h = byItem[id]
        if h then return ("Darkmoon Faire: %d for %d ticket%s"):format(h[1], h[2], h[2] == 1 and "" or "s") end
    end,
    tabs = {
        { id = "calendar", label = "Calendar", draw = drawCalendar },
        { id = "tickets", label = "Tickets", draw = drawTickets },
    },
    finished = "Done with this event. The Calendar tab shows the next one.",
})
