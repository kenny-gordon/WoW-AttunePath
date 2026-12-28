-- Registers the guide: tabs, tracker line, tooltip notes.
local _, ns = ...
local TICK, OPEN = ns.TICK, ns.OPEN

local STAGE = { [8921] = 2, [8947] = 3, [8950] = 3, [8994] = 4 } -- the stage each hand-in belongs to
local function stage() return ns.Goal("t05", "stage", 4) end
local function needs()
    local list = {}
    for _, m in ipairs(ns.materials) do
        if STAGE[m[4]] <= stage() then list[#list + 1] = { m[1], m[2], "Tier 0.5 " .. m[5]:gsub("^S", "s"), ns.QuestDone(m[4]), name = m[3] } end
    end
    return list
end
local function gold()
    local list, all = {}, {
        { 20, "with the bracers", ns.QuestDone(ns.classQuests[ns.faction][ns.class][1]) },
        { 40, "to Mux with the Distiller materials", ns.QuestDone(8921) },
        { 40, "for the Fel Elemental Rod", ns.QuestDone(8928) or ns.Count(21939, true) > 0 },
        { 120, "for the Hallowed Brazier", ns.QuestDone(8961) or ns.Count(22014, true) > 0 },
    }
    for i, want in ipairs({ 1, 2, 2, 4 }) do if want <= stage() then list[#list + 1] = all[i] end end
    return list
end
local function also()
    return {
        { not ns.rep.needed, "Honored with the Argent Dawn, for the Hallowed Brazier (see the Argent Dawn page)" },
        { ns.QuestDone(8924), "Spare Goblin Rocket Fuel for the Distiller (you are given 8)" },
        { ns.QuestDone(8961), "Seal of Ascension on one person in the group, to open Upper Blackrock Spire" },
    }
end

local function drawGear(list)
    list:Add("Handing a piece in destroys it. Pick the reward version for your spec with care.", 0)
    list.y = list.y + 6
    local mine = ns.classQuests[ns.faction][ns.class]
    for _, g in ipairs(ns.tier0[ns.class]) do
        local slot, id, source, stage = g[1], g[2], g[3], g[4]
        local used, have = ns.QuestDone(mine[stage]), ns.Count(id, true) > 0
        list:Add(("%s|cffb0a890%s|r  %s  %s"):format((used or have) and TICK or OPEN, slot, ns.ItemName(id),
            used and "|cff6f9f6fupgraded|r" or have and "|cff6f9f6fowned|r" or ("|cffffd100" .. source .. "|r")), 0,
            ns.ItemData(id), "GameFontHighlight")
        list:Add(("|cff9d9d9dNeeded for stage %d|r"):format(stage), 22)
    end
end

local function drawRep(list)
    local rep = ns.rep
    list:Add(("Argent Dawn: |cffffd100%s|r"):format(rep.standing), 0, nil, "GameFontNormal")
    if rep.needed then
        list:Add("|cffa8a6a0Only the Hallowed Brazier for Tier 0.5 needs this. Without that set you can skip this reputation.|r", 0)
    end
    if rep.bought then
        list:Add(TICK .. "You have the Hallowed Brazier. No more reputation needed.", 0)
    elseif rep.left == 0 then
        list:Add(TICK .. "Honored! Buy the Hallowed Brazier (120g) from Miranda Breechlock at Light's Hope Chapel.", 0,
            { tip = "Click: waypoint", click = function() ns.SetWaypoint({ at = ns.places.lighthope }, true) end })
    else
        list:Add(("|cffffd100%d|r to Honored, needed for the Hallowed Brazier. Quests left below: %d. In your bags and "
            .. "bank: %d."):format(rep.left, rep.quests, rep.bags), 0)
        if rep.bags >= rep.left then
            list:Add("|cff40ff40You are carrying enough. Hand in your stones and use the tokens.|r", 0)
        end
        if not ns.WearingCommission() then
            list:Add("|cffff6060You are not wearing the Argent Dawn Commission. Put it on to kill undead.|r", 0)
        end
    end
    local last = ns.db.lastRun
    if last then
        list:Add(("Last run: |cffffd100+%d|r from %s%s"):format(last.rep, last.name, rep.needed
            and (", so about %d more"):format(math.ceil(rep.left / last.rep)) or ""), 0)
    end
    list.y = list.y + 8
    ns.NeedRollLine(list, 0, "faction", "Argent Dawn")
    list:Add("How to get there fast", 0, nil, "GameFontNormal")
    for _, line in ipairs({
        "Farm Stratholme Undead side or Scholomance: about 5 per trash kill, 25 per boss, 50 for the Baron and Ras "
            .. "Frostwhisper. Dungeon trash keeps giving rep all through Honored.",
        "Outdoor undead stop giving rep at Friendly, so do not grind them after that.",
        "Hand in Scourgestones as you go. Saving them only pays off if you want Revered or Exalted.",
        "Each stone hand-in gives a Valor Token. Use it for another 25.",
        "You need Stratholme and Scholomance for the Tier 0.5 chain anyway, so get the quests first and let both count.",
    }) do list:Add("- " .. line, 0) end
    list.y = list.y + 8
    list:Add("Repeatable hand-ins", 0, nil, "GameFontNormal")
    for _, i in ipairs(ns.repItems) do
        local have = ns.Count(i[1], true)
        local data = ns.ItemData(i[1])
        if i[5] then data.click = function() ns.SetWaypoint({ at = ns.places[i[5]] }, true) end end
        list:Add(("%s  |c%s%d/%d|r  |cffffd100+%d|r  |cff9d9d9d%s|r"):format(ns.ItemName(i[1], i[2]),
            have >= i[3] and "ff40ff40" or "ffffffff", have, i[3], i[4], i[6]), 0, data)
    end
    list.y = list.y + 8
    for _, section in ipairs(ns.repPlan) do
        local left = 0
        for _, q in ipairs(section[3]) do if not ns.QuestDone(q[1]) then left = left + q[2] end end
        list:Add(("%s  |cffffd100%s|r"):format(section[1], left > 0 and ("+" .. left) or "done"), 0, nil, "GameFontNormal")
        if left > 0 then list:Add("|cffb0a890" .. section[2] .. "|r", 8) end
        for _, q in ipairs(section[3]) do
            local done, place = ns.QuestDone(q[1]), ns.places[q[3]]
            local note = not done and (ns.QuestReady(q[1]) and " |cff40ff40(ready to hand in)|r"
                or ns.QuestOn(q[1]) and " |cff9d9d9d(in your log)|r") or ""
            list:Add(done and (TICK .. "|cff7f7f7f" .. q[4] .. "|r")
                or ("%s|cffffd100+%d|r  %s%s"):format(OPEN, q[2], q[4], note), 8, {
                tip = ("%s (%.1f, %.1f)\n|cff9d9d9dClick: waypoint|r"):format(place[4], place[2], place[3]),
                click = function() ns.SetWaypoint({ at = place }, true) end })
        end
        list.y = list.y + 6
    end
    list:Add("|cff9d9d9dAmounts are base values, before racial and Legacy bonuses.|r", 0)
end

-- Marks items the chain still needs, so nobody sells or disenchants them by accident.
local function tooltip(id)
    for _, m in ipairs(ns.materials) do
        if m[1] == id and not ns.QuestDone(m[4]) then
            return ("Tier 0.5 needs %d (you have %d)"):format(m[2], ns.Count(id, true))
        end
    end
    for _, g in ipairs(ns.tier0[ns.class]) do
        if g[2] == id and not ns.QuestDone(ns.classQuests[ns.faction][ns.class][g[4]]) then
            return ("Keep: handed in at Tier 0.5 stage %d"):format(g[4])
        end
    end
    if ns.rep and ns.rep.needed then
        for _, i in ipairs(ns.repItems) do
            if i[1] == id then return ("+%d Argent Dawn per %d"):format(i[4], i[3]) end
        end
    end
end

local function tracker(list)
    if not ns.rep.needed then return end
    local ready = ns.rep.bags >= ns.rep.left
    list:Add(("|cffffd100Argent Dawn:|r %s, %s"):format(ns.rep.standing, ready
        and "|cff40ff40hand in your Scourgestones for Honored!|r" or ("%d to Honored"):format(ns.rep.left)), 0,
        { tip = "Honored is needed for the Hallowed Brazier.\nClick for the fastest ways to get there.",
            click = function() ns.ShowTab("rep") end })
end

ns.RegisterGuide({
    id = "t05",
    title = "Tier 0.5 set",
    short = "Tier 0.5",
    places = ns.places,
    chains = {
        { id = "t05", label = "T0.5", name = "Tier 0.5", color = "ff5cb8ff" },
    },
    build = ns.BuildRoute,
    hidden = function(step) return step.stage > stage() end,
    goals = { { id = "stage", label = "Goal", default = 4, options = {
        { 1, "Bracers", "stage 1, solo" }, { 2, "Belt and gloves", "stage 2" }, { 3, "Boots, legs and shoulders", "stage 3, dungeon groups" },
        { 4, "The full set", "stage 4, needs Honored with the Argent Dawn" },
    } } },
    finished = function()
        if stage() < 4 then return "Stage " .. stage() .. " is done. Pick a further goal in the Overview to go on." end
        return "Tier 0.5 complete. Grats!"
    end,
    overview = function(list)
        local have, want = 0, 0
        for _, g in ipairs(ns.tier0[ns.class]) do
            if g[4] <= stage() then
                want = want + 1
                if ns.Count(g[2], true) > 0 or ns.QuestDone(ns.classQuests[ns.faction][ns.class][g[4]]) then have = have + 1 end
            end
        end
        list:Add(("Tier 0 pieces: |cffffd100%d of %d|r"):format(have, want), 8, { tip = "Click: where each piece drops",
            click = function() ns.ShowTab("gear") end }, "GameFontHighlight")
    end,
    enter = function()
        ns.repPlan = ns.BuildRepPlan(ns.faction)
        for _, m in ipairs(ns.materials) do C_Item.RequestLoadItemDataByID(m[1]) end
        for _, g in ipairs(ns.tier0[ns.class]) do C_Item.RequestLoadItemDataByID(g[2]) end
    end,
    refresh = function() ns.rep = ns.RepState() end,
    event = function(event) if event == "PLAYER_ENTERING_WORLD" then ns.TrackRun() end end,
    tooltip = tooltip,
    tracker = tracker,
    needs = needs,
    gold = gold,
    also = also,
    tabs = {
        { id = "gear", label = "Tier 0 gear", draw = drawGear },
        { id = "rep", label = "Argent Dawn", draw = drawRep },
    },
})
