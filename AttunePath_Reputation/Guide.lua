-- Works out the plan for one faction and standing: which quests are worth doing, and what fills the gap.
local _, ns = ...
local TICK, OPEN = ns.TICK, ns.OPEN
local GOLD, GREY, GREEN = "|cffffd100", "|cff9d9d9d", "|cff40ff40"
local ARGENT, WATCHERS, HONORED = 529, 2819, 9000
local STANDINGS = { 3000, 9000, 21000, 42000 }

function ns.StandingName(value)
    return value >= 42000 and "Exalted" or value >= 21000 and "Revered" or value >= 9000 and "Honored" or value >= 3000 and "Friendly"
        or value >= 0 and "Neutral" or "Below Neutral"
end
local thousands = ns.Thousands

-- What to go for ------------------------------------------------------------------------------------------

-- What your other guides still need: faction, reason. Only guides you have on count.
local function wanted()
    if ns.Available("t05") and ns.Goal("t05", "stage", 4) == 4 and ns.RepWith(ARGENT) < HONORED and ns.Count(22014, true) == 0
        and not ns.QuestDone(8961) then return ARGENT, "the Hallowed Brazier for Tier 0.5" end
    local raid = ns.Goal("raid", "raid", "all")
    if ns.Available("raid") and (raid == "all" or raid == "barrow") and UnitLevel("player") >= 60 and ns.RepWith(WATCHERS) < HONORED
        and ns.Count(277153, true) == 0 and not ns.QuestDone(96266) then return WATCHERS, "the Brooch of the Wardens, for the Barrow Deeps" end
end

-- Your pick, else what the other guides need. Next to them it stays out of the way when they need nothing.
local function pick()
    local faction = ns.Goal("rep", "faction", "auto")
    local f = ns.faction_by[faction] -- none for "auto", and for one that only the other side has
    if f then return faction, math.min(ns.Goal("rep", "to" .. faction, f.best), f.max or 42000), nil end
    local id, reason = wanted()
    if id then return id, HONORED, reason end
    if ns.wantedId == ns.TOGETHER then return nil end
    return ARGENT, ns.Goal("rep", "to" .. ARGENT, HONORED), nil
end

-- The plan --------------------------------------------------------------------------------------------------

local active, built -- the faction the plan and the route are for
local function questsLeft()
    local by, level = {}, UnitLevel("player")
    local seen = {}
    for _, stop in ipairs(ns.stops) do
        for _, s in ipairs(stop.steps) do
            if s.group and s.t and not s.opt and s.level <= level and not seen[s.t] and not ns.QuestDone(s.t) then
                seen[s.t] = true
                -- A quest that opens at Friendly is no help in getting there.
                if s.group ~= "bonding" or ns.target > 3000 then
                    by[s.group] = (by[s.group] or 0) + ns.Worth(s.t) * (s.group == "old" and 0.2 or 1)
                end
            end
        end
    end
    return by
end

-- Where to go next with Craftsman's Writs: a finished one in your quest log, then any you hold, then the stop worth most.
local function nextWrit()
    local level, best, most = UnitLevel("player"), nil, 0
    for _, stop in ipairs(ns.writs) do
        local worth = 0
        for i = 2, #stop do
            local w = stop[i]
            if ns.QuestOn(w[1]) then worth = worth + (ns.QuestReady(w[1]) and 1000000 or 10000)
            elseif w[4] <= level and not ns.QuestDone(w[1]) then worth = worth + w[3] end
        end
        if worth > most then best, most = stop[1], worth end
    end
    return best
end

local function makePlan()
    if not active then ns.plan = nil return end
    local f = ns.faction_by[active]
    if f.writs then
        local place = nextWrit()
        for _, stop in ipairs(place and ns.stops or {}) do
            for _, s in ipairs(stop.steps) do
                if s.fill then s.at, s.text = place, "Deliver Craftsman's Writs. Next: " .. place[4] .. ". Ways to earn lists every stop" end
            end
        end
    end
    local rep = ns.RepWith(active)
    local plan = { faction = f, rep = rep, target = ns.target, left = math.max(0, ns.target - rep), quests = 0, bags = 0, use = {}, fill = {} }
    for _, h in ipairs(f.hand) do
        if rep >= (h[7] or -42000) and rep < (h[8] or 42000) and (not h[9] or ns.QuestDone(h[9])) then
            plan.bags = plan.bags + math.floor(ns.Count(h[1], true) / h[3]) * h[4]
        end
    end
    -- Best groups first, until they cover what is left.
    local by, sum = questsLeft(), plan.bags
    for _, group in ipairs(ns.groups[active]) do
        if sum >= plan.left then break end
        plan.use[group] = true
        plan.quests, sum = plan.quests + (by[group] or 0), sum + (by[group] or 0)
    end
    plan.gap = math.max(0, plan.left - sum)
    -- The gap, split over the ways to fill it. Quests come first, so it starts above them.
    local at = plan.target - plan.gap
    for _, way in ipairs(f.fill) do
        local to = math.min(way[2], plan.target)
        if plan.gap > 0 and to > at then
            plan.fill[#plan.fill + 1] = { way, to - at, way[3] and math.ceil((to - at) / way[3]) }
            at = to
        end
    end
    ns.plan = plan
end

local function onLog(s)
    return (s.t and ns.QuestOn(s.t)) or (s.o and ns.QuestOn(s.o)) or false
end
local function hidden(s)
    local plan = ns.plan
    if not plan or s.level > UnitLevel("player") then return true end
    if plan.left == 0 then return not (s.t and ns.QuestReady(s.t)) end
    if s.fill then
        if ns.RepWith(active) >= math.min(s.fill[2], plan.target) then return true end
        for _, one in ipairs(plan.fill) do if one[1] == s.fill then return false end end
        return true
    end
    if s.reach and s.reach >= plan.target then return true end
    return s.group ~= nil and not plan.use[s.group] and not onLog(s)
end

local function canAccept(s)
    local id = type(s.a) == "table" and s.a[1] or s.a
    local quest = id and ns.quests[id]
    if not quest then return true end
    if quest[8] and ns.RepWith(active) < quest[8] then return false end
    for _, q in ipairs(quest[6] or {}) do if not ns.QuestDone(q) then return false end end
    return not quest[7] or ns.QuestDone(quest[7])
end

-- Measures what a dungeon run was really worth, bonuses included.
local function trackRun()
    local data = active and C_Reputation.GetFactionDataByID(active)
    if not data or not data.currentStanding then return end
    local name, kind, _, _, _, _, _, id = GetInstanceInfo()
    local inside = (kind == "party" or kind == "raid") and id
    if not inside and UnitIsDeadOrGhost("player") then return end -- running back after a death
    local run = ns.db.run
    if run and (run.id ~= inside or run.faction ~= active) then
        local gained = data.currentStanding - run.rep
        if gained > 0 and run.faction == active then
            ns.db.lastRun = { name = run.name, rep = gained, faction = active }
            if data.currentStanding < ns.target then
                ns.Print(("+%d %s from %s. About %d more like that to %s."):format(gained, ns.faction_by[active].name, run.name,
                    math.ceil((ns.target - data.currentStanding) / gained), ns.StandingName(ns.target)))
            end
        end
        ns.db.run = nil
    end
    if inside and not ns.db.run then ns.db.run = { id = inside, name = name, rep = data.currentStanding, faction = active } end
end
local function lastRun()
    local last = ns.db.lastRun
    return last and (last.faction or ARGENT) == active and last or nil -- beta1 only measured the Argent Dawn
end

-- "about 3 more runs like your last one" or "about 46 hand-ins"
local function amount(one)
    local way, rep, units = one[1], one[2], one[3]
    if units and not (way[4] == "run" and lastRun()) then return ("about %s %s%s"):format(thousands(units), way[4], units == 1 and "" or way[4] == "boss" and "es" or "s")
        .. (way[7] and ", " .. way[7] or "") end
    local last = lastRun()
    return last and ("about %d runs like your last one"):format(math.ceil(rep / last.rep)) or "dungeon runs: your first one shows how many"
end

-- Pages ----------------------------------------------------------------------------------------------------

local function overview(list)
    local plan = ns.plan
    if not plan then
        list:Add("Your other guides need no more reputation. Pick a faction above if you want one anyway.", 8)
        return
    end
    list:Add(GOLD .. ns.Standing(active) .. "|r", 8, nil, "GameFontHighlight")
    if ns.reason then list:Add("Picked because you need " .. ns.reason .. ".", 8)
    elseif ns.wantedId ~= ns.TOGETHER or plan.left > 0 then list:Add(GREY .. plan.faction.skip .. "|r", 8) end
    if plan.left == 0 then list:Add(TICK .. ns.StandingName(plan.target) .. " reached.", 8) return end
    if UnitLevel("player") < plan.faction.level then
        list:Add("|cffff9040Starts at level " .. plan.faction.level .. ".|r", 8)
        return
    end
    list:Add(("%s to go:"):format(thousands(plan.left)), 8, nil, "GameFontHighlight")
    if plan.bags > 0 then
        list:Add(("%s+%s|r from what you carry"):format(GREEN, thousands(plan.bags)), 20, { tip = "Click: what to hand in, and where",
            click = function() ns.ShowTab("repways") end })
    end
    if plan.quests > 0 then
        list:Add(("%s+%s|r from quests on the route"):format(GOLD, thousands(plan.quests)), 20, { tip = "Click: open the route",
            click = function() ns.ShowTab("route") end })
    end
    for _, one in ipairs(plan.fill) do
        list:Add(("%s+%s|r %s"):format(GOLD, thousands(one[2]), amount(one)), 20, { tip = one[1][5] .. "\n|cff9d9d9dClick: ways to earn|r",
            click = function() ns.ShowTab("repways") end })
    end
end

local function drawStandings(list)
    list:Add("Click a faction to plan it.", 0)
    list.y = list.y + 6
    local need = wanted()
    for _, f in ipairs(ns.factions) do
        list:Add(f.name, 0, { tip = "Click: plan this one", click = function()
            ns.PlanReputation(f.id)
        end }, "GameFontNormal", { card = true, icon = ns.ICON, lit = f.id == active, sub = "|cffa8a6a0" .. ns.Standing(f.id) .. "|r",
            right = f.id == need and "|cffff9040needed|r" or f.id == active and GOLD .. "planned|r" or "" })
        list:Add(f.why, 12)
        list:Add(GREY .. f.skip .. "|r", 12)
        list.y = list.y + 8
    end
    list:Add("Others", 0, nil, "GameFontNormal")
    list:Add("- Your home city: Honored makes epic riding 100g cheaper. Most characters have it from leveling quests.", 0)
    list:Add("- Cenarion Circle, Shen'dralar, Hydraxian Waterlords: nothing in these guides needs them.", 0)
end

local function none(list)
    if active then return false end
    list:Add("Pick a faction first.", 0, { tip = "Click: the factions", click = function() ns.ShowTab("standings") end })
    return true
end

-- Who takes which writ: first the ones in your quest log, then the stops that are worth most to you. Each counts once.
local STOPS = 12
local function drawWrits(list)
    local level, left, stops = UnitLevel("player"), 0, {}
    list:Add("Your writs", 0, nil, "GameFontNormal")
    local carried = 0
    local function row(place, text, right)
        local function go() ns.SetWaypoint({ at = place }, true) end
        list:Add(text, 0, { tip = place[4] .. (" (%.1f, %.1f)"):format(place[2], place[3]) .. "\n|cff9d9d9dClick: waypoint|r", click = go }, nil,
            { right = right })
    end
    for _, stop in ipairs(ns.writs) do
        local worth, names = 0, {}
        for i = 2, #stop do
            local w = stop[i]
            if ns.QuestOn(w[1]) then
                carried = carried + 1
                row(stop[1], (ns.QuestReady(w[1]) and TICK or OPEN) .. w[2] .. "  " .. GREY .. stop[1][4] .. "|r", GOLD .. "+" .. w[3] .. "|r")
            end
            if w[4] <= level and not ns.QuestDone(w[1]) then worth, names[#names + 1], left = worth + w[3], w[2], left + 1 end
        end
        if worth > 0 then stops[#stops + 1] = { stop[1], worth, names, #stops } end
    end
    if carried == 0 then list:Add(GREY .. "None in your quest log. Open a sealed writ and right-click the order to see it here.|r", 0) end
    list.y = list.y + 8
    list:Add("Best stops", 0, nil, "GameFontNormal", { right = GREY .. left .. " writs left at your level|r" })
    table.sort(stops, function(a, b) if a[2] ~= b[2] then return a[2] > b[2] end return a[4] < b[4] end)
    for i = 1, math.min(STOPS, #stops) do
        row(stops[i][1], "- " .. stops[i][1][4], GOLD .. "+" .. thousands(stops[i][2]) .. "|r")
        list:Add(GREY .. table.concat(stops[i][3], ", ") .. "|r", 18)
    end
    list.y = list.y + 8
end

local function drawWays(list)
    if none(list) then return end
    local f = ns.faction_by[active]
    list:Add(f.name .. ": " .. GOLD .. ns.Standing(active) .. "|r", 0)
    local last = lastRun()
    if last then list:Add(("Last run: %s+%d|r from %s"):format(GOLD, last.rep, last.name), 0) end
    list.y = list.y + 8
    list:Add("How to get there fast", 0, nil, "GameFontNormal")
    for _, line in ipairs(f.tips) do list:Add("- " .. line, 0) end
    list.y = list.y + 8
    if #f.hand > 0 then
        list:Add("Repeatable hand-ins", 0, nil, "GameFontNormal")
        local rep = ns.RepWith(active)
        for _, h in ipairs(f.hand) do
            local have, data = ns.Count(h[1], true), ns.ItemData(h[1])
            if h[5] then data.click = function() ns.SetWaypoint({ at = ns.places[h[5]] }, true) end end
            local open = not h[7] or (rep >= h[7] and rep < h[8]) -- quests that open a hand-in are in its note
            list:Add(("%s  |c%s%d/%d|r  %s+%d|r%s"):format(ns.ItemName(h[1], h[2]), have >= h[3] and "ff40ff40" or "ffffffff", have, h[3],
                GOLD, h[4], open and "" or GREY .. "  from " .. ns.StandingName(h[7]) .. " to " .. ns.StandingName(h[8]) .. "|r"), 0, data)
            list:Add(GREY .. h[6] .. "|r", 18)
        end
        list.y = list.y + 8
    end
    if f.writs then drawWrits(list) end
    if f.more then
        list:Add("Not on the route", 0, nil, "GameFontNormal")
        for _, line in ipairs(f.more) do list:Add("- " .. line, 0) end
        list.y = list.y + 8
    end
    list:Add(GREY .. "Amounts are base values, before racial and Legacy bonuses.|r", 0)
end

local function drawRewards(list)
    if none(list) then return end
    local f = ns.faction_by[active]
    list:Add(f.name .. ": " .. GOLD .. ns.Standing(active) .. "|r", 0)
    list.y = list.y + 6
    ns.NeedRollLine(list, 0, "faction", f.name)
    local rep = ns.RepWith(active)
    for _, tier in ipairs(f.sells) do
        list:Add(ns.StandingName(tier[1]), 0, nil, "GameFontNormal")
        for i = 2, #tier do
            local one = tier[i]
            local mark = rep >= tier[1] and TICK or OPEN
            if type(one) == "table" then list:Add(mark .. ns.ItemName(one[1], one[2]), 0, ns.ItemData(one[1]))
            else list:Add(mark .. one, 0) end
        end
        list.y = list.y + 6
    end
    list:Add(GREY .. "The main ones. Some standings come from the original game and can differ in Forever: check the vendor before you "
        .. "farm for one item.|r", 0)
end

-- Registering ----------------------------------------------------------------------------------------------

local function choose()
    active, ns.target, ns.reason = pick()
    ns.target = ns.target or 0
    built = active
end

ns.RegisterGuide({
    id = "rep",
    title = "Reputation",
    chains = { { id = "rep", label = "REP", name = "Reputation", color = "ff7fd6a0" } },
    mayBeEmpty = true, -- next to other guides that need no reputation
    yields = true,     -- a step another guide has too is shown there
    places = ns.places,
    build = function(side)
        choose()
        ns.stops = active and ns.BuildRoute(active, side) or {}
        return ns.stops
    end,
    refresh = function()
        local faction, target, reason = pick()
        if faction ~= built then ns.Activate(ns.guide.id) return end
        ns.target, ns.reason = target or 0, reason
    end,
    begin = makePlan,
    hidden = hidden,
    canAccept = canAccept,
    event = function(event) if event == "PLAYER_ENTERING_WORLD" then trackRun() end end,
    finished = function()
        if not active then return "Your guides need no more reputation. Pick a faction in the Overview to earn one anyway." end
        local plan = ns.plan
        if plan and plan.left > 0 then
            return ("%s starts at level %d."):format(plan.faction.name, plan.faction.level)
        end
        return ("%s with %s. Pick another goal in the Overview to go on."):format(ns.StandingName(ns.target), ns.faction_by[active].name)
    end,
    goals = {
        { id = "faction", label = "Faction", default = "auto", options = function()
            local list = { { "auto", active and ns.Goal("rep", "faction", "auto") == "auto" and "Best for you: " .. ns.faction_by[active].name
                or "Best for you", "what your other guides need" } }
            for _, f in ipairs(ns.factions) do list[#list + 1] = { f.id, f.name, ns.Standing(f.id) } end
            return list
        end },
        { id = "standing", label = "Goal", options = function()
            local list = {}
            local f = ns.faction_by[active]
            for _, value in ipairs(STANDINGS) do
                if not f or value <= (f.max or 42000) then
                    list[#list + 1] = { value, ns.StandingName(value), active and ns.RepWith(active) >= value and "reached"
                        or f and value == f.best and "usually enough" or nil }
                end
            end
            return list
        end, get = function() return ns.target end, set = function(value) if active then ns.PlanReputation(active, value) end end },
    },
    overview = overview,
    tooltip = function(id)
        if not active then return end
        for _, h in ipairs(ns.faction_by[active].hand) do
            if h[1] == id then return ("+%d %s per %d"):format(h[4], ns.faction_by[active].name, h[3]) end
        end
    end,
    tracker = function(list)
        local plan = ns.plan
        if not plan or plan.left == 0 then return end
        list:Add(("%s%s:|r %s"):format(GOLD, plan.faction.name, plan.bags >= plan.left
            and GREEN .. "hand in what you carry for " .. ns.StandingName(plan.target) .. "!|r"
            or ("%s, %s to %s"):format(ns.StandingName(plan.rep), thousands(plan.left), ns.StandingName(plan.target))), 0,
            { tip = "Click for the fastest ways to get there.", click = function() ns.ShowTab("repways") end })
    end,
    tabs = {
        { id = "standings", label = "Factions", draw = drawStandings },
        { id = "repways", label = "Ways to earn", draw = drawWays },
        { id = "rewards", label = "Rewards", draw = drawRewards },
    },
})
