-- Leveling 1-60: turns the generated route into guide stops and drops quests that stopped being worth it.
local _, ns = ...
setmetatable(ns, { __index = AttunePath }) -- the core's helpers (ns.QuestDone, ns.Refresh, ...)

-- After an update the game only finds new files when it is started again. Until then there are no class quests.
ns.classQuests, ns.classChains = ns.classQuests or {}, ns.classChains or {}
local MAX = 60
local function target() return ns.Goal("level", "level", MAX) end
local RACE = { Alliance = 1, Horde = 2 } -- fallback when a race has no route of its own
local quests, planned                    -- quest table; quest id -> true when the route has it, or the quest it is a version of
local level, dropped = 1, {}             -- both refreshed at the start of every evaluation

-- What a quest pays at your level, from the client's own rule: full until five levels above it, then
-- falling to half.
local function xpFor(quest)
    return math.floor(quest[3] * math.min(10, math.max(5, 2 * (quest[2] - level) + 20)) / 10)
end
ns.XPFor = function(id) return quests[id] and xpFor(quests[id]) end

local names = {}
local function mapName(map)
    if not names[map] then
        local info = C_Map.GetMapInfo(map)
        names[map] = info and info.name or "the next zone"
    end
    return names[map]
end

-- Building ----------------------------------------------------------------------------------------------

local VERB = { kill = "Kill %s", talk = "Talk to %s", buy = "Buy %s", go = "%s", escort = "Escort: %s", use = "Get %s" }
local function objectiveText(o, quest)
    local kind, name, mob = o[1], o[2], o[6]
    if not name then return "Do " .. quest[1] end
    if kind == "loot" then return mob and ("Loot %s from %s"):format(name, mob) or ("Loot " .. name) end
    return VERB[kind]:format(name)
end

local function questStep(kind, id, index)
    local quest = quests[id]
    local step = { c = "lvl", quest = id }
    if kind == "a" then
        step.a, step.at, step.key = id, quest[5], id
        step.text = ("Accept %s: %s"):format(quest[1], quest[5][4])
    elseif kind == "t" then
        step.t, step.at, step.key = id, quest[6], id
        step.text = ("Hand in %s: %s"):format(quest[1], quest[6][4])
    else
        local o = quest[7][index]
        step.o, step.key = id, id .. "." .. index
        step.part = #quest[7] > 1 and o[2] or nil
        step.at = { o[3], o[4], o[5], (o[2] or quest[1]) .. ", " .. mapName(o[3]) }
        step.text = objectiveText(o, quest) .. " |cff9d9d9d- " .. quest[1] .. "|r"
    end
    return step
end

-- The best dungeons for a level range, for the gaps where quests alone are not enough.
local function dungeonsFor(from)
    local list = {}
    for _, d in ipairs(ns.dungeons) do
        local ours = 0
        for _, q in ipairs(d[7]) do if (not q[5] or q[5] == ns.faction) and q[3] <= from then ours = ours + 1 end end
        if from >= d[2] and from <= d[3] and ours > 0 then list[#list + 1] = d[1] end
    end
    return list
end

local function gapStop(from, to)
    local list = dungeonsFor(from)
    local tip = "Good solo quests run short here. "
    if #list > 0 then
        tip = tip .. "Best filler: one run with its quests of " .. table.concat(list, ", ") .. " (see the Dungeons tab). "
            .. "Alone: kill quick, non-elite mobs from your level up to two above it."
    else
        tip = tip .. "Kill quick, non-elite mobs from your level up to two above it near your next stop."
    end
    return { title = ("Reach level %d"):format(to), tip = tip, from = from, to = to, steps = {
        { c = "lvl", lvl = to, key = "lvl" .. to, text = "Reach level " .. to, at = { 0, nil, nil, "wherever mobs match your level" } },
    } }
end

-- The Cozy Sleeping Bag chain pays about a level's worth of XP and has no kills. Never blocks the route.
local function sleepingBag(faction)
    local function step(kind, id, text, map, x, y, name)
        return { c = "lvl", opt = true, quest = id, key = id, [kind] = id, text = text, at = { map, x, y, name } }
    end
    local west = { 1436, 37.4, 50.7, "Burned-Out Remains, Westfall" }
    local barrens = { 1413, 46.4, 73.9, "Burned-Out Remains, The Barrens" }
    local first, second, id = west, barrens, 79008
    if faction == "Horde" then first, second, id = barrens, west, 79007 end
    local function at(kind, quest, text, place) return step(kind, quest, text, place[1], place[2], place[3], place[4]) end
    return { title = "Cozy Sleeping Bag", from = 14, to = MAX, extra = true,
        tip = "Six clicks across the world, no kills: about 10,900 XP in all, and a bag that gives up to +3% XP for two hours. "
            .. "Do not travel for it. Pick up each part when the route brings you there (it shows in the tracker).",
        steps = {
            at("a", id, "Read the note at the burned camp", first),
            at("t", id, "Hand in at the other burned camp", second),
            at("a", 79192, "Accept Stepping Stones from the nailed plank", second),
            step("t", 79192, "Hand in Stepping Stones at the camp (path starts at 50.9, 52.3)", 1442, 40.7, 52.6, "Pocket Litter, Stonetalon"),
            step("a", 79980, "Accept Scramble", 1442, 40.7, 52.6, "Pocket Litter, Stonetalon"),
            step("t", 79980, "Hand in Scramble (jump down to the ledge)", 1442, 39.6, 49.8, "Mound of Dirt, Stonetalon"),
            step("a", 79974, "Accept Wet Job", 1442, 39.6, 49.8, "Mound of Dirt, Stonetalon"),
            step("t", 79974, "Hand in Wet Job on the dam", 1432, 49.4, 12.9, "Carved Figurine, Loch Modan"),
            step("a", 79975, "Accept Eagle's Fist", 1432, 49.4, 12.9, "Carved Figurine, Loch Modan"),
            step("t", 79975, "Hand in Eagle's Fist on Thoradin's Wall (jumping puzzle)", 1417, 22.5, 24.1, "Messenger Bag, Thoradin's Wall"),
            step("a", 79976, "Accept This Must Be The Place", 1417, 22.5, 24.1, "Messenger Bag, Thoradin's Wall"),
            step("t", 79976, "Take the sleeping bag", 1417, 22.5, 24.1, "Rolled-Up Satchel, Thoradin's Wall"),
        } }
end

-- Class quests: what your class learns from quests (pets, forms, totems, stances ...) and its good gear quests. One optional
-- stop for each, only for your class and race.
local CLASS_VERB = { tame = "Use the Taming Rod on a %s", heal = "Heal %s, then cast Power Word: Fortitude on them", ["do"] = "%s", go = "%s",
    kill = "Kill %s", talk = "Talk to %s", buy = "Get %s", use = "Get %s" }
local function classStep(kind, id, index)
    local quest = quests[id]
    local step = { c = "lvl", opt = true, quest = id, class = true, key = id, use = quest.use }
    local place = kind == "a" and quest[5] or quest[6]
    if kind == "a" then
        step.a, step.use = quest.ids or id, nil
        step.text = ("Accept %s: %s"):format(quest[1], place[4])
    elseif kind == "t" then
        step.t = quest.ids or id
        step.text = quest.how or ("Hand in %s: %s"):format(quest[1], place[4])
    else
        local o = quest[7][index]
        local text = o[1] == "loot" and (o[6] and "Loot %s from " .. o[6] or "Loot %s") or CLASS_VERB[o[1]]
        step.o, step.key = id, id .. "." .. index
        if #quest[7] > 1 and o[1] ~= "do" then step.part = o[2]:gsub("^%d+ ", ""):gsub(" %(.*", ""):gsub("s$", "") end
        step.text = text:format(o[2]) .. " |cff9d9d9d- " .. quest[1] .. "|r"
        place = { o[3], o[4], o[5], o[3] == 0 and "no fixed place" or quest[1] .. ", " .. mapName(o[3]) }
    end
    step.at = place
    return step
end

local function classStops(race)
    local stops = {}
    for _, chain in ipairs(ns.classChains[ns.class] or {}) do
        local mine = false
        for _, one in ipairs(chain[4]) do mine = mine or one == race end
        if mine then
            local first = ns.classQuests[chain[5][1]][4]
            local stop = { title = ("Class quest: %s  |cff9d9d9dfrom level %d|r"):format(chain[1], first), tip = chain[2],
                from = first, to = MAX, extra = true, class = chain[1], gear = chain[3], steps = {} }
            for _, id in ipairs(chain[5]) do
                local quest = ns.classQuests[id]
                quests[id], planned[id] = quest, true
                for _, version in ipairs(quest.ids or {}) do planned[version] = id end
                stop.steps[#stop.steps + 1] = classStep("a", id)
                for index in ipairs(quest[7]) do stop.steps[#stop.steps + 1] = classStep("o", id, index) end
                stop.steps[#stop.steps + 1] = classStep("t", id)
            end
            stops[#stops + 1] = stop
        end
    end
    return stops
end

local function build(faction)
    local data = (faction == "Horde" and ns.dataHorde or ns.dataAlliance)()
    local _, _, race = UnitRace("player")
    local route = data.routes[race] or data.routes[RACE[faction]]
    quests, planned = data.quests, {}
    for _, id in ipairs({ 79007, 79008, 79192, 79974, 79975, 79976, 79980 }) do planned[id] = true end
    local stops, bag = classStops(race), false
    for _, line in ipairs(route) do
        local from, to = line:match("^G;(%d+);(%d+)$")
        local stop
        if from then
            stop = gapStop(tonumber(from), tonumber(to))
        else
            local map, first, last, travel, flights, list = line:match("^(%d+);(%d+);(%d+);([^;]*);([^;]*);(.*)$")
            stop = { from = tonumber(first), to = tonumber(last), steps = {} }
            stop.title = ("%s  |cff9d9d9d%s|r"):format(mapName(tonumber(map)),
                first == last and first or (first .. "-" .. last))
            local tip = {}
            if travel ~= "" then tip[#tip + 1] = travel:sub(1, 1):upper() .. travel:sub(2) .. "." end
            if flights ~= "" then tip[#tip + 1] = "Take the new flight path: " .. flights .. "." end
            stop.tip = #tip > 0 and table.concat(tip, " ") or nil
            for kind, id, index in list:gmatch("(%a)(%d+)%.?(%d*)") do
                id = tonumber(id)
                planned[id] = true
                stop.steps[#stop.steps + 1] = questStep(kind, id, tonumber(index))
            end
        end
        if not bag and stop.from >= 14 then
            bag = true
            stops[#stops + 1] = sleepingBag(faction)
        end
        stops[#stops + 1] = stop
    end
    -- The stop a quest is accepted at decides when it is outdated.
    for _, stop in ipairs(stops) do
        for _, step in ipairs(stop.steps) do
            if step.a and not step.class and quests[step.a] then quests[step.a].stop = stop end
        end
    end
    return stops
end

-- Which quests are still worth it ----------------------------------------------------------------------

local function any(list, test)
    for _, id in ipairs(list) do if test(id) then return true end end
    return false
end
local isDropped
local function open(id) return ns.QuestDone(id) or (planned[id] and not isDropped(id)) end

-- A class quest stays, whatever your level: what it teaches is worth it. Only gear gets too old. When a later quest of the chain
-- is under way, the earlier ones are behind you.
local function classDropped(id, quest)
    local function under(one) return ns.QuestDone(one) or ns.QuestOn(one) end
    return ns.db.skip[id] or (quest.last and level > quest.last) or (quest.after and any(quest.after, under))
        or (quest[8] and not any(quest[8], open))
        or (quest[9] and any(quest[9], function(one) return not open(one) end))
        or (quest[10] and any(quest[10], under)) or false
end

function isDropped(id)
    if type(planned[id]) == "number" then id = planned[id] end -- a version of a class quest
    local known = dropped[id]
    if known ~= nil then return known end
    dropped[id] = false -- also stops a loop in the data
    local quest, result = quests[id], false
    local ids = quest and quest.ids or id
    if ns.QuestDone(ids) or ns.QuestOn(ids) then return false end
    if quest and quest == ns.classQuests[id] then result = classDropped(id, quest)
    elseif ns.db.skip[id] then result = true
    elseif quest then
        local over = level - quest[2]
        result = level >= target() or over > 9 or (quest.stop and level > quest.stop.to + 2 and over > 4)
            or (quest[8] and not any(quest[8], open))
            or (quest[9] and any(quest[9], function(one) return not open(one) end))
            or (quest[10] and any(quest[10], function(one) return ns.QuestDone(one) or ns.QuestOn(one) end))
            or false
    end
    dropped[id] = result
    return result
end

local function hidden(step, stop)
    if stop.from >= target() and not stop.extra and not (step.quest and ns.QuestOn(step.quest)) then return true end
    if step.lvl or ns.db.skip[step.key] then return false end
    return isDropped(step.quest)
end

local BAG = { [79192] = { 79007, 79008 }, [79980] = { 79192 }, [79974] = { 79980 }, [79975] = { 79974 }, [79976] = { 79975 } }
local function canAccept(step)
    local quest = quests[step.quest]
    if not quest then -- the sleeping bag chain
        return level >= 14 and (not BAG[step.a] or any(BAG[step.a], ns.QuestDone))
    end
    if quest[8] and not any(quest[8], ns.QuestDone) then return false end
    if quest[9] and any(quest[9], function(id) return not ns.QuestDone(id) end) then return false end
    if quest[4] > level then return false, "needs level " .. quest[4] end
    return true
end

-- XP tracking ----------------------------------------------------------------------------------------------

local lastXP, lastMax, gained, started
local function trackXP()
    local xp, max = UnitXP("player"), UnitXPMax("player")
    if not xp or not max or max == 0 then return end
    if not started then started, gained = GetTime(), 0
    elseif max ~= lastMax and xp < lastXP then gained = gained + (lastMax - lastXP) + xp
    elseif xp > lastXP then gained = gained + xp - lastXP end
    lastXP, lastMax = xp, max
end

local function comma(n)
    local text = tostring(math.floor(n))
    while true do
        local new, count = text:gsub("^(%d+)(%d%d%d)", "%1,%2")
        text = new
        if count == 0 then return text end
    end
end

-- A class quest that teaches something and can go on now.
local function classLine(list)
    for _, view in ipairs(ns.state and ns.state.stops or {}) do
        if view.stop.class and not view.stop.gear then
            for _, row in ipairs(view.steps) do
                if row.can then
                    list:Add(("|cffffd100Class quest:|r %s"):format(view.stop.class), 0, { tip = row.step.text .. "\n" .. view.stop.tip
                        .. "\n|cff9d9d9dClick: waypoint. All steps are at the end of the Route tab.|r",
                        click = function() ns.SetWaypoint(row.step, true) end })
                    return
                end
            end
        end
    end
end

local function tracker(list)
    classLine(list)
    if level >= MAX or not lastMax then return end
    local parts = { ("Level %d, %d%%"):format(level, math.floor(100 * lastXP / lastMax)) }
    local time = GetTime() - started
    if time > 300 and gained > 0 then parts[#parts + 1] = comma(gained / time * 3600) .. " XP/hour" end
    local rested = GetXPExhaustion() or 0
    if rested > 0 then parts[#parts + 1] = ("%d%% rested"):format(math.floor(100 * rested / lastMax)) end
    list:Add("|cffffd100XP:|r " .. table.concat(parts, ", "), 0, { tip = "XP per hour is measured since you logged in.\nClick for speed tips.",
        click = function() ns.ShowTab("tips") end })
    local ready = 0
    for i = 1, C_QuestLog.GetNumQuestLogEntries() do
        local info = C_QuestLog.GetInfo(i)
        if info and not info.isHeader and C_QuestLog.IsComplete(info.questID) then
            local quest = quests[info.questID]
            ready = ready + (quest and xpFor(quest) or 0)
        end
    end
    if ready > 0 then
        list:Add(("Ready to hand in: %s XP%s"):format(comma(ready),
            lastXP + ready >= lastMax and "  |cff40ff40enough for the next level|r" or ""), 4)
    end
end

-- Tabs ---------------------------------------------------------------------------------------------------------

local function placeRow(place) -- { map, x, y, name }
    return { tip = ("%s (%.1f, %.1f)\n|cff9d9d9dClick: waypoint|r"):format(place[4], place[2], place[3]),
        click = function() ns.SetWaypoint({ at = place }, true) end }
end

-- Versions of one quest. You can only do one of them, so they are one line.
local versions = {}
for _, group in ipairs({ { 2951, 4601, 4602, 2952, 4605, 4606 }, { 96376, 96377, 96379 } }) do
    for _, id in ipairs(group) do versions[id] = group end
end

local function drawDungeons(list)
    list:Add("Dungeon quests pay far more than the kills, so go once with every quest in hand and rarely repeat. "
        .. "Bring the quests marked with the most XP first. Click a line for a waypoint.", 0)
    list.y = list.y + 6
    for _, d in ipairs(ns.dungeons) do
        local rows, left, listed = {}, 0, {}
        for _, q in ipairs(d[7]) do
            local group = versions[q[1]] or q[1]
            if (not q[5] or q[5] == ns.faction) and not listed[group] then
                listed[group] = true
                rows[#rows + 1] = q
                if not ns.QuestDone(group) then left = left + 1 end
            end
        end
        if #rows > 0 then
            local fits = level >= d[2] and level <= d[3]
            local colour = left == 0 and "ff6f9f6f" or fits and "ffffc83d" or "ff9d9d9d"
            list:Add(("|c%s%s  %d-%d%s|r"):format(colour, d[1], d[2], d[3], fits and "  (your level)" or ""), 0,
                placeRow({ d[4], d[5], d[6], d[1] .. " entrance" }), "GameFontNormal")
            if fits then
                for _, q in ipairs(rows) do
                    local done = ns.QuestDone(versions[q[1]] or q[1])
                    local place = q[6]
                    list:Add(("%s%s%s%s%s"):format(done and ns.TICK or ns.OPEN, q[2],
                        q[4] and ("  |cffffd100" .. comma(q[4]) .. " XP|r") or "",
                        q[3] > level and ("  |cffff9040needs level " .. q[3] .. "|r") or "",
                        place and ("  |cff9d9d9d" .. place[4] .. "|r") or "  |cff9d9d9ddrops or starts inside|r"), 18,
                        place and placeRow(place) or nil)
                end
            end
            list.y = list.y + 4
        end
    end
end

local TIPS = {
    { "How the route saves time", {
        "It takes quests that sit close together, and leaves out elites, long detours and quests that pay little for the time.",
        "Quests pay full XP until you are five levels above them, then lose a fifth per level down to half. The guide drops the "
            .. "outdated ones by itself, so being ahead of the plan is fine.",
        "Accept everything at a hub before you leave it, and do steps in the zone together. Quests on your log that can be done "
            .. "here show in the tracker.",
    } },
    { "Travel", {
        "Set your hearthstone at the hub where you will hand in, use it when the bag of finished quests is full, and set it again "
            .. "at the next long stay.",
        "Click every flight master you pass. While flying, Request Stop drops you at the next flight point on the way.",
        "Boats and zeppelins come every three to five minutes. Use the wait for bandages, cooking and vendors.",
    } },
    { "XP bonuses", {
        "Log out in an inn or city. Rested XP doubles XP from kills, not from quests, so spend it where the route has the most kills.",
        "Eat cooked food. Well Fed adds a little kill XP.",
        "Camping: a Leatherworker's Camp Tent gives rested XP, up to 5% of a level. Sit at any player's campsite you pass.",
        "The Cozy Sleeping Bag chain (level 14) is in the route as an extra. Lie in the bag for up to +3% XP.",
    } },
    { "Class quests", {
        "What your class learns from quests is at the end of the route, with the optional steps: pets, forms, totems, demons, stances "
            .. "and mounts, and the better weapons and robes. The tracker says when one is ready.",
    } },
    { "Killing faster", {
        "Fight mobs from two below to two above your level. Above that you miss more and each kill takes longer than its XP is worth.",
        "Buy or craft a weapon upgrade before anything else. Wand users: buy a wand early.",
        "Pull the next mob while the last one is dying, and drink or bandage only when you must.",
        "Train only the skills you use. You want 100 gold at level 40 for riding. The first mount is free.",
        "Paladins and Warlocks get their level 40 mount and riding from a class quest.",
    } },
    { "Groups and dungeons", {
        "Collect all of a dungeon's quests, run it once, then go back to the route. See the Dungeons tab.",
        "A partner speeds up kill quests. Pick up quests together before you travel.",
    } },
}
local function drawTips(list)
    for _, section in ipairs(TIPS) do
        list:Add(section[1], 0, nil, "GameFontNormal")
        for _, line in ipairs(section[2]) do list:Add("- " .. line, 8) end
        list.y = list.y + 6
    end
    list:Add("Worth a group at 36-45", 0, nil, "GameFontNormal")
    list:Add("- Bloodmaster's Ring in the Riverglades: a run of arena fights, each paying about as much as a dungeon quest. "
        .. "Takes a group and a small gold fee.", 8, placeRow({ 2548, 65.6, 21.4, "Bloodmaster's Ring, Riverglades" }))
end

local function info(step)
    local quest = quests[step.quest]
    if not quest then return end
    if quest[3] <= 0 then return ("Level %d class quest"):format(quest[2]) end
    return ("Level %d quest, %s XP for you"):format(quest[2], comma(xpFor(quest)))
end

ns.RegisterGuide({
    id = "level",
    title = "Leveling 1-60",
    chains = { { id = "lvl", label = "LVL", name = "Leveling", color = "ffffc83d" } },
    folded = true,
    build = build,
    enter = trackXP,
    begin = function() level, dropped = UnitLevel("player"), {} end,
    key = function(step) return step.key end,
    hidden = hidden,
    canAccept = canAccept,
    notNearby = function(step) return step.lvl or (step.a and not step.opt) end,
    info = info,
    event = function(event) if event == "PLAYER_XP_UPDATE" or event == "PLAYER_LEVEL_UP" then trackXP() end end,
    progress = function(state)
        local current = state.current and state.current.view
        return ("|cffffc83dLevel %d%s|r"):format(level, current and (", stop %d of %d"):format(current.number, state.main) or "")
    end,
    tracker = tracker,
    finished = function()
        if target() < MAX then return ("Level %d reached. Pick a higher goal in the Overview to go on."):format(target()) end
        return "Level 60. Grats! Type /ap together for Onyxia, Tier 0.5 and Raid prep in one route."
    end,
    goals = { { id = "level", label = "Goal", default = MAX, options = {
        { 20, "Level 20" }, { 30, "Level 30" }, { 40, "Level 40", "riding, and heavier armor for some classes" }, { 50, "Level 50" },
        { MAX, "Level 60", "the whole route" },
    } } },
    tabs = {
        { id = "dungeons", label = "Dungeons", draw = drawDungeons },
        { id = "tips", label = "Speed tips", draw = drawTips },
    },
})
