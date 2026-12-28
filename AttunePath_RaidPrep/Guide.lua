-- Registers the guide and draws its tabs: Enchants, Consumables, Resistance, Raids.
local _, ns = ...
local TICK, OPEN = ns.TICK, ns.OPEN
local GREY, GOLD, GREEN = "|cff9d9d9d", "|cffffd100", "|cff40ff40"

function ns.NameOf(id) return ns.ItemName(id, ns.itemNames[id]) end
local function nameOf(token)
    local arcanum = ns.arcanums[token]
    if arcanum then return ns.NameOf(arcanum.item) .. (arcanum.stat and (" (" .. arcanum.stat .. ")") or ""), arcanum.item end
    local kind, id = tostring(token):match("^([si])(%d+)$")
    id = tonumber(id or token)
    if kind == "s" then return ns.spellNames[id] or ("spell " .. id) end
    return ns.NameOf(id), id
end

-- Enchant lines that fit what you wear: one weapon line for two-handers, the others for one-handers.
local function enchantLines()
    local weapon, hasTwo, hasOne = ns.Worn(16), false, false
    for _, line in ipairs(ns.spec.enchants) do
        if line.name == "2H weapon" then hasTwo = true
        elseif line.slot == 16 then hasOne = true end
    end
    local lines = {}
    for _, line in ipairs(ns.spec.enchants) do
        local wrong = false
        if weapon and line.name == "2H weapon" then wrong = not weapon.two and hasOne
        elseif weapon and weapon.two and (line.slot == 16 or line.slot == 17) then wrong = hasTwo end
        if not wrong then lines[#lines + 1] = { line = line, worn = ns.Worn(line.slot) } end
    end
    return lines
end
-- needed: leave out the helm and legs of specs whose best enchant there is an arcanum. Those are optional.
function ns.EnchantCount(needed)
    local have, all = 0, 0
    for _, l in ipairs(enchantLines()) do
        if l.worn and not (needed and ns.arcanums[l.line[1]]) then
            all = all + 1
            if l.worn.enchanted then have = have + 1 end
        end
    end
    return have, math.max(1, all)
end

local ALL = { Elixirs = true, Extra = true } -- these stack: bring every one. Of the rest, any one will do.
local OPTIONAL = { Extra = true, Explosives = true, Drink = true, ["Blasted Lands"] = true }
local function carried(line)
    local have = 0
    for _, id in ipairs(line) do if ns.Count(id) > 0 then have = have + 1 end end
    return have, ALL[line.name] and #line or 1
end
function ns.ConsumableCount()
    local have, all = 0, 0
    for _, line in ipairs(ns.spec.use) do
        if not OPTIONAL[line.name] then
            all = all + 1
            local got, want = carried(line)
            if got >= want then have = have + 1 end
        end
    end
    return have, all
end

local function raid() return ns.Goal("raid", "raid", "all") end
local function brooch() return raid() == "all" or raid() == "barrow" end
local function rebuild() ns.Activate(ns.guide.id) end
local function drawSpec(list)
    list:Add("Spec: " .. GOLD .. ns.spec.name .. "|r" .. (ns.spec.guessed and GREY .. "  " .. (ns.spec.unknown and "(pick yours)" or "(from your talents)") .. "|r" or ""), 0, nil,
        "GameFontNormal")
    for _, s in ipairs(ns.specs[ns.class]) do
        if s[1] ~= ns.spec.id then
            list:Add(GREY .. "Switch to|r " .. s[2], 12, { tip = "Click to use the " .. s[2] .. " lists", click = function()
                ns.db.spec = s[1]
                rebuild()
            end })
        end
    end
    list.y = list.y + 8
end

local function drawEnchants(list)
    drawSpec(list)
    local have, all = ns.EnchantCount()
    list:Add(("Enchanted: %s%d of %d|r pieces you wear. The game only shows that a piece is enchanted, so check by eye that it is "
        .. "the right one."):format(have >= all and GREEN or GOLD, have, all), 0)
    list.y = list.y + 6
    for _, l in ipairs(enchantLines()) do
        local names, item = {}, nil
        for i, token in ipairs(l.line) do
            local name, id = nameOf(token)
            if i == 1 then item = id end
            names[i] = i == 1 and name or (GREY .. "or " .. name .. "|r")
        end
        local note = not l.worn and GREY .. "  (nothing equipped)|r" or ""
        list:Add((l.worn and l.worn.enchanted and TICK or OPEN) .. GOLD .. l.line.name .. "|r  " .. table.concat(names, "  ") .. note,
            0, item and ns.ItemData(item) or nil, "GameFontHighlight")
    end
    list.y = list.y + 8
    list:Add("The arcanums for helm and legs are optional: their steps are at the end of the Route. Everything else: an enchanter, or the Auction House for armor "
        .. "kits. Rings and trinkets cannot be enchanted.", 0)
end

-- Where the odd ones come from: { text, place }
local sources = {
    [8410] = { "3 Snickerfang Jowls, 2 Blasted Boar Lungs, 1 Scorpok Pincer", "drazial" },
    [8411] = { "3 Blasted Boar Lungs, 2 Scorpok Pincers, 1 Basilisk Brain", "drazial" },
    [8412] = { "3 Scorpok Pincers, 2 Vulture Gizzards, 1 Blasted Boar Lung", "drazial" },
    [8423] = { "10 Basilisk Brains, 2 Vulture Gizzards", "lynnore" },
    [8424] = { "10 Vulture Gizzards, 2 Snickerfang Jowls", "lynnore" },
    [12451] = { "3 Winterfall E'ko, from the furbolgs", "mauari" },
    [12460] = { "3 Frostmaul E'ko, from the giants", "mauari" },
}
local natural = { [274273] = true, [274274] = true, [274275] = true, [274276] = true }
local kindNote = {
    Flask = "one at a time, 2 hours, stays through death", Elixirs = "all stack: bring each", ["Crit elixir"] = "only one counts, "
        .. "take the cheapest", Food = "any one", Drink = "one, on top of food", Weapon = "any one", Potion = "shared 2 minute "
        .. "cooldown", Rune = "their own 2 minute cooldown, apart from potions", Extra = "stack with everything above",
    ["Blasted Lands"] = "only one works at a time", Explosives = "shared 1 minute cooldown", Ammo = "any one",
}
-- Cheap and always useful first, flasks last. A kind's missing items: all of them if they stack, else its first choice.
local PRIORITY = { "Food", "Weapon", "Main hand", "Off-hand", "Ammo", "Potion", "Elixirs", "Crit elixir", "Rune", "Flask" }
function ns.BuyFirst()
    local list = {}
    for _, kind in ipairs(PRIORITY) do
        for _, line in ipairs(ns.spec.use) do
            if line.name == kind then
                local got, want = carried(line)
                if got < want then
                    if ALL[kind] then
                        for _, id in ipairs(line) do if ns.Count(id) == 0 then list[#list + 1] = { id, kind } end end
                    else list[#list + 1] = { line[1], kind } end
                end
            end
        end
    end
    return list
end

local function drawConsumables(list)
    drawSpec(list)
    local first = ns.BuyFirst()
    if #first == 0 then list:Add(TICK .. "You carry something of every kind that matters.", 0, nil, "GameFontNormal")
    else
        list:Add("Buy these first" .. (#first > 5 and (GREY .. "  5 of " .. #first .. " missing|r") or ""), 0, nil, "GameFontNormal")
        for i = 1, math.min(5, #first) do
            local id, kind = first[i][1], first[i][2]
            local bank, price = ns.Count(id, true), ns.Price(id)
            list:Add(("%d. %s  %s%s%s%s|r"):format(i, ns.NameOf(id), GREY, kind, bank > 0 and (", " .. bank .. " in your bank") or "",
                price and (", " .. ns.Money(price)) or ""), 12,
                ns.ItemData(id), "GameFontHighlight")
        end
    end
    list.y = list.y + 8
    list:Add("Counts are your bags, with your bank in brackets.", 0)
    list.y = list.y + 6
    for _, line in ipairs(ns.spec.use) do
        local got, want = carried(line)
        list:Add((got >= want and TICK or OPEN) .. line.name .. (kindNote[line.name] and ("  " .. GREY .. kindNote[line.name] .. "|r")
            or ""), 0, nil, "GameFontNormal")
        for _, id in ipairs(line) do
            local bags = ns.Count(id)
            local bank = ns.Count(id, true) - bags
            local data, source = ns.ItemData(id), sources[id]
            local text = ("%s%d|r%s  %s"):format(bags > 0 and GREEN or GREY, bags, bank > 0 and (GREY .. " (" .. bank .. ")|r") or "",
                ns.NameOf(id))
            if natural[id] then text = text .. GREY .. "  only in Hyjal Summit and the Barrow Deeps|r" end
            if source then
                text = text .. GREY .. "  " .. source[1] .. ". Click: waypoint|r"
                data.click = function() ns.SetWaypoint({ at = ns.places[source[2]] }, true) end
            end
            list:Add(text, 18, data)
        end
        list.y = list.y + 4
    end
    list:Add(GREY .. "A plain stat elixir does not add to the matching class buff: Intellect with Arcane Intellect, Spirit with Divine "
        .. "Spirit.|r", 0)
end

local function drawResist(list)
    local school = ns.schools[1]
    for _, s in ipairs(ns.schools) do if s[1] == ns.db.school then school = s end end
    list:Add("Your resistances now. Click one to see gear for it.", 0)
    for _, s in ipairs(ns.schools) do
        local _, total = 0, nil
        if UnitResistance then _, total = UnitResistance("player", s[3]) end
        list:Add((s == school and TICK or OPEN) .. s[2] .. "  " .. GOLD .. (total or "?") .. "|r", 8, { tip = "Show " .. s[2]
            .. " gear", click = function() ns.db.school = s[1] ns.UpdateUI() end }, "GameFontHighlight")
    end
    list.y = list.y + 8
    list:Add("Onyxia: bring fire resistance. Blizzard advises it but gives no number, and your tanks and healers need it most. For Hyjal "
        .. "Summit and the Barrow Deeps I found no advice to build a resistance set, so wear your normal gear there.", 0)
    list:Add("For everyone, on top of gear: " .. ns.NameOf(school[4]) .. ", " .. ns.NameOf(13513) .. " (+25 to all), a Greater "
        .. "Resistance cloak enchant (+5 to all).", 0)
    list.y = list.y + 8
    list:Add(school[2] .. " resistance gear you can wear, best first", 0, nil, "GameFontNormal")
    local index, armor, none = 0, ns.armor[ns.class], true
    for i, s in ipairs(ns.schools) do if s == school then index = 4 + i end end
    for _, slot in ipairs(ns.resistSlots) do
        local fits = {}
        for _, g in ipairs(ns.resistGear) do
            local wearable = g[4] == 0 or (g[4] == 6 and ns.shields[ns.class]) or g[4] <= armor
            if g[3] == slot and g[index] > 0 and wearable then fits[#fits + 1] = g end
        end
        table.sort(fits, function(a, b)
            if a[index] ~= b[index] then return a[index] > b[index] end
            if a[4] ~= b[4] then return a[4] > b[4] end
            return a[1] < b[1]
        end)
        for i = 1, math.min(3, #fits) do
            local g = fits[i]
            none = false
            list:Add(("%s%s%s|r  %s  %s+%d|r  %s%s|r"):format(ns.Count(g[1], true) > 0 and TICK or OPEN, "|cffb0a890", slot,
                ns.ItemName(g[1], g[2]), GOLD, g[index], GREY, g[10]), 0, ns.ItemData(g[1]), "GameFontHighlight")
        end
    end
    if none then list:Add("Nothing with 15 or more for your class.", 0) end
end

local STANDING = { { 42000, "Exalted" }, { 21000, "Revered" }, { 9000, "Honored" }, { 3000, "Friendly" }, { 0, "Neutral" } }
local function standing(faction)
    local rep, above = ns.RepWith(faction), nil
    for _, s in ipairs(STANDING) do
        if rep >= s[1] then return s[2] .. (above and (", %d to %s"):format(above[1] - rep, above[2]) or "") end
        above = s
    end
    return "below Neutral"
end
local function lockout(name)
    for i = 1, GetNumSavedInstances and GetNumSavedInstances() or 0 do
        local saved, _, reset, _, locked = GetSavedInstanceInfo(i)
        if saved == name and locked then return ("saved, resets in %d days %d hours"):format(math.floor(reset / 86400),
            math.floor(reset % 86400 / 3600)) end
    end
end
local function drawRaids(list)
    local function raid(name, at, size, lines)
        local lock = lockout(name) or lockout("The " .. name)
        list:Add(name .. "  " .. GREY .. size .. "|r" .. (lock and ("  |cffff9040" .. lock .. "|r") or ""), 0, { tip = "Click: waypoint "
            .. "to the entrance", click = function() ns.SetWaypoint({ at = ns.places[at] }, true) end }, "GameFontNormal")
        for _, line in ipairs(lines) do list:Add(line, 12) end
        ns.NeedRollLine(list, 12, "raid", name)
        list.y = list.y + 8
    end
    raid("Onyxia's Lair", "onyxia", "40 players, level 60", {
        (ns.Count(16309) > 0 and TICK or OPEN) .. "Drakefire Amulet in your bags" .. (ns.Count(16309) == 0 and ns.Count(16309, true) > 0
            and " |cffff6060(it is in your bank)|r" or ""),
        "Fire resistance helps, tanks and healers first.",
    })
    raid("Barrow Deeps", "barrow", "10 players, level 60, no attunement", {
        "The Watchers: " .. GOLD .. standing(ns.WATCHERS) .. "|r",
        "Trash gives about 20 each until Friendly, then nothing. Bosses always give 700, so do trash first.",
        "A second entrance is on Mount Hyjal at 70, 62. The later bosses need the Brooch of the Wardens.",
        "Rings from Nelanna Keeneye at every standing from Friendly up.",
    })
    raid("Hyjal Summit", "summit", "20 players, level 60, no attunement", {
        "Guardians of Hyjal: " .. GOLD .. standing(ns.HYJAL) .. "|r",
        "Trash gives 10 to 50 each until Friendly, bosses 250. The Mount Hyjal quest chain is the best start.",
        "At Friendly: raid flask recipes for alchemists, Tier 1 leg recipes for crafters.",
    })
    list:Add("Molten Core  " .. GREY .. "not open|r", 0, nil, "GameFontNormal")
    list:Add("Molten Core is not in WoW: Forever yet and Blizzard has given no date, so there is no attunement to do. The old quest is in "
        .. "the game's data but not available.", 12)
end

-- Which reputations stop you from getting somewhere, and which only sell extras.
local ARGENT, HONORED = 529, 9000
local function drawReps(list)
    local function need(name, faction, goal, done, reason, how)
        done = done or ns.RepWith(faction) >= goal
        list:Add((done and TICK or OPEN) .. name, 0, nil, "GameFontHighlight",
            { right = done and "|cff6fbf6fdone|r" or GOLD .. standing(faction) .. "|r" })
        list:Add(reason, 18)
        if not done then list:Add(GREY .. how .. "|r", 18) end
        list.y = list.y + 6
    end
    list:Add("Needed: these two block something", 0, nil, "GameFontNormal")
    need("Argent Dawn, Honored", ARGENT, HONORED, ns.Count(22014, true) > 0 or ns.QuestDone(8961),
        "Only for the Tier 0.5 set: it lets you buy the Hallowed Brazier (120g). Not doing that set? Then skip this.",
        "Stratholme and Scholomance, wearing the Argent Dawn Commission. The Tier 0.5 guide has the fastest order.")
    need("The Watchers, Honored", ns.WATCHERS, HONORED, ns.QuestDone(96266),
        "Only for the last three bosses of the Barrow Deeps: it sells the Intricate Filigree (200g) for the Brooch of the "
            .. "Wardens. The first five bosses need nothing.",
        "Comes from raiding, not farming: trash to Friendly first, then 700 a boss. About two weekly clears.")
    list:Add("Comes by itself: do not farm it", 0, nil, "GameFontNormal")
    list:Add("- Guardians of Hyjal: Friendly opens crafting recipes. The Hyjal quests and raid trash take you there.", 0)
    list:Add("- Your home city: Honored makes epic riding 100g cheaper. Most characters have it from leveling quests.", 0)
    list.y = list.y + 6
    list:Add("Skip, unless you want what they sell", 0, nil, "GameFontNormal")
    list:Add("- Timbermaw Hold and Thorium Brotherhood: recipes. For an enchant you only need an enchanter who knows it.", 0)
    list:Add("- Cenarion Circle, Hydraxian Waterlords, Barkskin Burrow: nothing in these guides needs them.", 0)
    list.y = list.y + 6
    list:Add(GREY .. "Onyxia's Lair, Hyjal Summit and the Onyxia attunement need no reputation at all.|r", 0)
end

local function needs()
    local list = {}
    for _, one in ipairs(ns.plan) do
        local made = one.missing()
        local function add(id, each) list[#list + 1] = { id, each * made, one.name .. ", optional", made == 0, name = ns.itemNames[id],
            opt = true } end
        add(one.arcanum.libram, 1)
        for _, m in ipairs(one.arcanum.mats) do add(m[1], m[2]) end
    end
    for _, m in ipairs(brooch() and { { 12360, 2 }, { 16203, 1 }, { 277153, 1 } } or {}) do
        list[#list + 1] = { m[1], m[2], "Brooch of the Wardens", ns.QuestDone(96266), name = ns.itemNames[m[1]] }
    end
    return list
end
local function gold()
    local list = {}
    for _, one in ipairs(ns.plan) do
        if one.arcanum.gold then
            local made = one.missing()
            list[#list + 1] = { one.arcanum.gold * math.max(1, made), "for " .. one.name .. ", optional", made == 0, opt = true }
        end
    end
    if brooch() then list[#list + 1] = { 200, "for the Intricate Filigree (Brooch of the Wardens)", ns.QuestDone(96266) or ns.Count(277153, true) > 0 } end
    return list
end

-- Which raids you can still do this week.
local function tracker(list)
    if UnitLevel("player") < 60 then return end
    local free = {}
    if ns.Count(16309, true) > 0 and not lockout("Onyxia's Lair") then free[#free + 1] = "Onyxia" end
    if not lockout("The Barrow Deeps") and not lockout("Barrow Deeps") then free[#free + 1] = "Barrow Deeps" end
    if not lockout("Hyjal Summit") then free[#free + 1] = "Hyjal Summit" end
    list:Add(GOLD .. "Raids open to you:|r " .. (#free > 0 and table.concat(free, ", ") or "all done this week"), 0,
        { tip = "Click for entrances, reputation and lockouts.", click = function() ns.ShowTab("raids") end })
end

ns.RegisterGuide({
    id = "raid",
    title = "Raid prep",
    places = ns.places,
    chains = { { id = "raid", label = "RAID", name = "Raid prep", color = "ffff8c5a" } },
    build = function(faction)
        ns.spec = ns.Spec()
        return ns.BuildRoute(faction)
    end,
    enter = function()
        if RequestRaidInfo then RequestRaidInfo() end -- lockouts
        for id in pairs(ns.itemNames) do C_Item.RequestLoadItemDataByID(id) end
    end,
    -- Talents can load after login, and change later.
    refresh = function() if ns.spec.unknown and ns.Spec().id ~= ns.spec.id then rebuild() end end,
    event = function(event)
        if event == "PLAYER_ENTERING_WORLD" and RequestRaidInfo then RequestRaidInfo() end
        if event == "PLAYER_ENTERING_WORLD" and ns.spec.guessed and ns.Spec().id ~= ns.spec.id then rebuild() end
    end,
    hidden = function(step)
        if step.raid and raid() ~= "all" and step.raid ~= raid() then return true end
        return step.hide ~= nil and step.hide()
    end,
    goals = {
        { id = "raid", label = "Goal", default = "all", options = {
            { "all", "Every raid" }, { "onyxia", "Onyxia's Lair", "40 players" }, { "barrow", "The Barrow Deeps", "10 players" },
            { "hyjal", "Hyjal Summit", "20 players" },
        } },
        { id = "spec", label = "Spec", options = function()
            local list = {}
            for _, s in ipairs(ns.specs[ns.class]) do list[#list + 1] = { s[1], s[2] } end
            return list
        end, get = function() return ns.spec.id end, set = function(id)
            ns.db.spec = id
            rebuild()
        end },
    },
    overview = function(list)
        local function line(text, tab, have, all)
            list:Add((have >= all and TICK or OPEN) .. ("%s: |cffffd100%d of %d|r"):format(text, have, all), 8,
                { tip = "Click: open the list", click = function() ns.ShowTab(tab) end }, "GameFontHighlight")
        end
        line("Enchanted pieces", "enchants", ns.EnchantCount())
        line("Consumables in your bags", "consumables", ns.ConsumableCount())
    end,
    canAccept = ns.CanAccept,
    info = function(step) return step.info and ns.NameOf(step.info) or nil end,
    needs = needs,
    gold = gold,
    tracker = tracker,
    tooltip = function(id)
        for _, n in ipairs(needs()) do
            if n[1] == id and not n[4] then return ("%s needs %d (you have %d)"):format(n[3], n[2], ns.Count(id, true)) end
        end
        for _, line in ipairs(ns.spec.use) do
            for _, one in ipairs(line) do if one == id then return "Raid consumable for " .. ns.spec.name .. " (" .. line.name .. ")" end end
        end
    end,
    tabs = {
        { id = "enchants", label = "Enchants", draw = drawEnchants },
        { id = "consumables", label = "Consumables", draw = drawConsumables },
        { id = "resist", label = "Resistance", draw = drawResist },
        { id = "raids", label = "Raids", draw = drawRaids },
        { id = "reps", label = "Reputation", draw = drawReps },
    },
    finished = "Ready to raid. Good luck!",
})
