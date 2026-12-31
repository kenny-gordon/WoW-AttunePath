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
local function needsRep()
    return stage() == 4 and ns.RepWith(ns.honored[1]) < ns.honored[2] and ns.Count(22014, true) == 0 and not ns.QuestDone(8961)
end
local function also()
    return {
        { not needsRep(), "Honored with the Argent Dawn, for the Hallowed Brazier (see the Reputation guide)" },
        { ns.QuestDone(8924), "Spare Goblin Rocket Fuel for the Distiller (you are given 8)" },
        { ns.QuestDone(8995), "Seal of Ascension on one person in the group, to open Upper Blackrock Spire" },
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
end

-- Honored with the Argent Dawn is the only reputation in the chain. The Reputation guide has its own line for it.
local function argentDawn(list, indent, font)
    list:Add(("|cffffd100Argent Dawn:|r %s"):format(ns.Standing(ns.honored[1])), indent, { tip = "Honored is needed for the "
        .. "Hallowed Brazier.\nClick for the fastest way to get there.", click = function() ns.PlanReputation(ns.honored[1], ns.honored[2]) end }, font)
end
local function tracker(list)
    for _, one in ipairs(ns.members) do if one.id == "rep" then return end end
    if needsRep() then argentDawn(list, 0) end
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
        if needsRep() then argentDawn(list, 8, "GameFontHighlight") end
    end,
    enter = function()
        for _, m in ipairs(ns.materials) do C_Item.RequestLoadItemDataByID(m[1]) end
        for _, g in ipairs(ns.tier0[ns.class]) do C_Item.RequestLoadItemDataByID(g[2]) end
    end,
    tooltip = tooltip,
    tracker = tracker,
    needs = needs,
    gold = gold,
    also = also,
    tabs = {
        { id = "gear", label = "Tier 0 gear", draw = drawGear },
    },
})
