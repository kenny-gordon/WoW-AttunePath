-- Gold making: the weekly quest and cooldowns first, because they are short, then quests or a farm until your goal.
local _, ns = ...
local TICK, OPEN, GOLD, GREY = ns.TICK, ns.OPEN, "|cffffd100", "|cff9d9d9d"
local places = ns.places

-- Money ------------------------------------------------------------------------------------------------

local money, earned, since = nil, 0, GetTime()
local function readMoney()
    local now = GetMoney()
    if type(now) ~= "number" or (issecretvalue and issecretvalue(now)) then return end
    if money and now > money then earned = earned + now - money end
    money = now
end
local GOALS = { 100, 1000, 2000, 5000 }
local function goal() return ns.db.goal or (UnitLevel("player") < 50 and 100 or 1000) end
local function reached() return money ~= nil and money >= goal() * 10000 end
local function have() return math.floor((money or 0) / 10000) end
local function setGoal(gold)
    ns.db.goal = gold
    ns.UpdateUI()
    ns.Refresh()
end
local function cycleGoal()
    local pick = GOALS[1]
    for i, g in ipairs(GOALS) do if g == goal() then pick = GOALS[i + 1] or GOALS[1] end end
    setGoal(pick)
end

-- Cooldowns: remembered from your own casts, because the game only tells while the profession window is open. ----

local function clock() return GetServerTime() end
local bySpell = {}
for _, c in ipairs(ns.cooldowns) do bySpell[c[2]] = c end
local function known(c)
    if ns.db.made and ns.db.made[c[2]] then return true end
    if c[1] == "salt" then return ns.Count(15846, true) > 0 end
    local ok, has = pcall(IsPlayerSpell, c[2])
    return ok and has == true
end
local function left(group) return math.max(0, (ns.db.ready and ns.db.ready[group] or 0) - clock()) end
local function timeText(seconds)
    if seconds <= 0 then return "|cff40ff40ready|r" end
    local hours = math.ceil(seconds / 3600)
    return hours >= 48 and ("ready in %d days"):format(math.ceil(hours / 24)) or ("ready in %d hours"):format(hours)
end
function ns.Cast(spell)
    local c = bySpell[spell]
    if not c then return end
    ns.db.made, ns.db.ready = ns.db.made or {}, ns.db.ready or {}
    ns.db.made[spell] = true
    ns.db.ready[c[1]] = clock() + c[4] * 3600
    ns.Refresh()
end
-- Profit of one use at your own Auctionator prices after the 5% cut, in copper, or nil.
local function profit(c)
    local sum = ns.Price(c[6])
    if not sum then return nil end
    sum = sum * 0.95
    for _, m in ipairs(c[7]) do
        local price = ns.Price(m[1])
        if not price then return nil end
        sum = sum - price * m[2]
    end
    return math.floor(sum)
end

local frame = CreateFrame("Frame")
frame:RegisterEvent("PLAYER_MONEY")
frame:RegisterUnitEvent("UNIT_SPELLCAST_SUCCEEDED", "player")
frame:SetScript("OnEvent", function(_, event, _, _, spell)
    if event == "PLAYER_MONEY" then
        readMoney()
        if ns.guide and ns.guide.id == "gold" then ns.Refresh() end
    elseif type(spell) == "number" and not (issecretvalue and issecretvalue(spell)) then ns.Cast(spell) end
end)

-- Quests from 48 -----------------------------------------------------------------------------------------

local quests = {}
local function anyDone(list)
    if not list then return true end
    for _, id in ipairs(list) do if ns.QuestDone(id) then return true end end
    return false
end
local function allDone(list)
    for _, id in ipairs(list or {}) do if not ns.QuestDone(id) then return false end end
    return true
end
local function blocked(list)
    for _, id in ipairs(list or {}) do if ns.QuestDone(id) or ns.QuestOn(id) then return true end end
    return false
end
-- { map, open, now = { quests you can take }, active }
local function countQuests()
    local zones, by, total = {}, {}, 0
    local level, side = UnitLevel("player"), ns.faction == "Horde" and "H" or "A"
    for _, q in ipairs(ns.quests) do
        if (q[11] or side) == side and not ns.QuestDone(q[1]) and not blocked(q[10]) then
            local zone = by[q[4]]
            if not zone then
                zone = { map = q[4], open = 0, now = {}, active = 0 }
                by[q[4]], zones[#zones + 1] = zone, zone
            end
            total, zone.open = total + 1, zone.open + 1
            if ns.QuestOn(q[1]) then zone.active = zone.active + 1
            elseif level >= q[3] and anyDone(q[8]) and allDone(q[9]) then zone.now[#zone.now + 1] = q end
        end
    end
    table.sort(zones, function(a, b)
        if #a.now ~= #b.now then return #a.now > #b.now end
        if a.open ~= b.open then return a.open > b.open end
        return a.map < b.map
    end)
    quests = { zones = zones, total = total }
end
local function zoneName(map)
    local info = C_Map.GetMapInfo(map)
    return info and info.name or "Zone " .. map
end

-- Tabs ---------------------------------------------------------------------------------------------------

local function waypoint(at) return function() ns.SetWaypoint({ at = at }, true) end end

local function drawGoal(list)
    list:Add("Goal: " .. GOLD .. goal() .. "g|r  you have " .. GOLD .. have() .. "g|r" .. (reached() and "  |cff40ff40reached|r" or ""), 0,
        { tip = "Click for another goal: 100, 1000, 2000 or 5000 gold", click = cycleGoal }, "GameFontNormal")
    if goal() == 1000 then
        list:Add((ns.class == "PALADIN" or ns.class == "WARLOCK") and "Do not buy epic riding: your level 60 class quest gives the riding and the mount."
            or "Epic riding is 1,000g, or 900g if you are Honored with your home city. Your first epic mount is free from a quest.", 12)
    elseif goal() == 100 then
        list:Add("Riding at 40 is 100g, or 90g if you are Honored. Your first mount is free from a quest.", 12)
    end
    list.y = list.y + 8
end

local function drawFarms(list)
    drawGoal(list)
    list:Add("Timed farms", 0, nil, "GameFontNormal")
    list:Add("Each number is one player's own, on their server, in gold per hour. Use them to pick a spot, not as a promise. If someone is "
        .. "already there, take the next one. Click for a waypoint.", 0)
    list.y = list.y + 4
    local level = UnitLevel("player")
    for _, f in ipairs(ns.farms) do
        local at = { f[3][1], f[3][2], f[3][3], f[1] .. ", " .. f[2] }
        list:Add(("%s%s|r  %s  %s%s|r"):format(GOLD, f[4], f[1], GREY, f[2]), 0, { tip = "Click: waypoint", click = waypoint(at) },
            "GameFontHighlight")
        list:Add(GREY .. "Level " .. f[6] .. "+" .. (level < f[6] and " |cffff6060(you are " .. level .. ")|r" .. GREY or "")
            .. (f[5] and ", with " .. f[5] or "") .. ". Measured: " .. f[7] .. "." .. (f[8] and " " .. f[8] or "") .. "|r", 12)
    end
    list.y = list.y + 8
    list:Add("If you gather", 0, nil, "GameFontNormal")
    for _, line in ipairs(ns.gather) do list:Add("- " .. line, 0) end
end

local function drawQuests(list)
    list:Add("Most quests of level 48 and up pay gold as well as experience, also at 60. Not done yet: " .. GOLD .. quests.total
        .. "|r. Click a zone for a waypoint to the first quest you can take there.", 0)
    list:Add(GREY .. "Only quests you can do alone outdoors. A few pay no gold: repeatable ones, ones with a valuable item, and ones far below you.|r", 0)
    list.y = list.y + 6
    for _, zone in ipairs(quests.zones) do
        local first = zone.now[1]
        list:Add(("%s  %s%d to take now|r%s  %s%d left|r"):format(zoneName(zone.map), #zone.now > 0 and GOLD or GREY, #zone.now,
            zone.active > 0 and ", " .. zone.active .. " in your log" or "", GREY, zone.open), 0, first and {
            tip = first[2] .. "\n" .. first[7], click = waypoint({ first[4], first[5], first[6], first[7] .. ": " .. first[2] }),
        } or nil, "GameFontHighlight")
        for i = 1, math.min(3, #zone.now) do
            local q = zone.now[i]
            list:Add(GREY .. q[2] .. "|r", 14, { tip = q[7], click = waypoint({ q[4], q[5], q[6], q[7] .. ": " .. q[2] }) })
        end
    end
    if #quests.zones == 0 then list:Add(TICK .. "All done.", 0) end
end

local function drawCooldowns(list)
    list:Add("Press these whenever they are ready: a minute of work for steady gold. AttunePath counts from the moment it sees you use one, as long as you opened this guide since you logged in.", 0)
    list.y = list.y + 6
    for _, c in ipairs(ns.cooldowns) do
        local mine, now = known(c), profit(c)
        list:Add(("%s%s|r  %s"):format(mine and "|cffffffff" or "|cff7f7f7f", c[3], mine and timeText(left(c[1]))
            or GREY .. c[5] .. ", you have not used it yet|r"), 0, ns.ItemData(c[6]), "GameFontHighlight")
        local mats = {}
        for i, m in ipairs(c[7]) do mats[i] = m[2] .. " " .. ns.ItemName(m[1]) end
        list:Add(GREY .. table.concat(mats, " and ") .. ". " .. (now and "At your prices: |r" .. (now < 0 and "|cffff6060a loss of " .. ns.Money(-now)
            or GOLD .. "+" .. ns.Money(now)) .. "|r" .. GREY or "About " .. c[8] .. "g per use on 26 December")
            .. ", every " .. (c[4] + 1 >= 48 and math.floor((c[4] + 1) / 24) .. " days" or "day") .. "." .. (c[9] and " " .. c[9] or "") .. "|r", 12,
            c[10] and { tip = "Click: waypoint to a moonwell", click = waypoint(places[ns.faction == "Horde" and "wellH" or "wellA"]) } or nil)
        list.y = list.y + 3
    end
    list.y = list.y + 6
    list:Add("All transmutes share one cooldown. Do not cast Water to Air or Life to Earth: they lost gold on 26 December.", 0)
end

local function drawSelling(list)
    list:Add("Rare gathering finds", 0, nil, "GameFontNormal")
    list:Add("What they sell for differs a lot per realm, from silver to many gold, so check before you go looking. Mister Graphed in the Riverglades sells them for 45g each, which is the most anyone should pay.", 0, { tip = "Click: waypoint", click = waypoint(places.graphed) })
    local worth = 0
    local function row(id, name, top, from)
        local count, price = ns.Count(id, true), ns.Price(id)
        if price then worth = worth + price * count end
        if top or count > 0 then
            list:Add(("%s%d|r  %s%s%s"):format(count > 0 and GOLD or GREY, count, ns.ItemName(id, name), price and "  " .. GOLD .. ns.Money(price)
                .. " each|r" or "", from and "  " .. GREY .. from .. "|r" or ""), 12, ns.ItemData(id))
        end
    end
    for _, s in ipairs(ns.scarce) do row(s[1], s[2], s[3], s[4]) end
    list.y = list.y + 8
    list:Add("In your bags and bank", 0, nil, "GameFontNormal")
    local used = list.used
    for _, s in ipairs(ns.sell) do row(s[1], s[2]) end
    if list.used == used then list:Add("None of the materials that usually sell well.", 12) end
    if worth > 0 then list:Add("Worth about " .. GOLD .. ns.Money(worth) .. "|r at your last Auctionator scan. Check your guides' Shopping tab before you sell what you need.", 0, nil, "GameFontHighlight")
    elseif not ns.HasAuctionator() then list:Add(GREY .. "With Auctionator, this shows your own auction house prices.|r", 0) end
    list.y = list.y + 8
    list:Add("What sells", 0, nil, "GameFontNormal")
    for _, line in ipairs({
        "Herbs, potions and flasks: raiders buy them every week. Herbalism with Alchemy is the pair most guides recommend.",
        "Leather and common ore are oversupplied. Compare the auction price with the vendor price.",
        "Prices tend to hold better on weekdays than in the weekend.",
        "Never buy gold. Blizzard can take it back, suspend you or close your account.",
    }) do list:Add("- " .. line, 0) end
end

local function drawDungeons(list)
    list:Add("This week's quest", 0, nil, "GameFontNormal")
    local active
    for _, w in ipairs(ns.weekly) do if ns.QuestOn(w[1]) or ns.QuestDone(w[1]) then active = w end end
    if active then
        list:Add((ns.QuestDone(active[1]) and TICK or OPEN) .. "In Demand - " .. active[2], 0, nil, "GameFontHighlight")
        for _, i in ipairs(active[3]) do
            list:Add(((ns.QuestDone(active[1]) or ns.Count(i[1]) > 0) and TICK or OPEN) .. i[2] .. "  " .. GREY .. i[3] .. "|r", 12,
                { tip = "Click: waypoint", click = waypoint(places[i[4]]) })
        end
    else
        list:Add("Pix Xizzix in Booty Bay has it, at level 60. It asks for three items from dungeon bosses, and unfinished ones are lost at the "
            .. "weekly reset.", 0, { tip = "Click: waypoint", click = waypoint(places.pix) })
    end
    for _, section in ipairs(ns.dungeonTips) do
        list.y = list.y + 8
        list:Add(section[1], 0, nil, "GameFontNormal")
        for _, line in ipairs(section[2]) do list:Add("- " .. line, 0) end
    end
end

-- Route --------------------------------------------------------------------------------------------------

local function build()
    local route, stop = {}, nil
    local function S(title, tip) stop = { title = title, tip = tip, steps = {} } route[#route + 1] = stop end
    local function add(at, text, step)
        step.c, step.at, step.text = "gold", at, text
        stop.steps[#stop.steps + 1] = step
    end
    local function under(level) return function() return UnitLevel("player") < level end end
    S("Every week: In Demand", "The Undermine Satchel holds 10 to 100 gold of vendor items, about 17 on average. Finish before the weekly reset, or the "
        .. "quest and its items are gone.")
    add("pix", "Accept Show Me the Money! from Pix Xizzix", { a = 83934, par = true, opt = true, hide = under(55) })
    add("pix", "Bring Pix one Tarnished Undermine Real, from a boss in a level 52 or higher dungeon", { t = 83934, opt = true, hide = under(55) })
    local all = {}
    for i, w in ipairs(ns.weekly) do all[i] = w[1] end
    add("pix", "Accept this week's In Demand quest from Pix Xizzix", { a = all, par = true, hide = under(60) })
    for _, w in ipairs(ns.weekly) do
        for _, i in ipairs(w[3]) do
            add(i[4], i[2] .. ": " .. i[3], { i = { i[1], 1 }, q = w[1], hide = function() return not ns.QuestOn(w[1]) end })
        end
    end
    add("pix", "Turn in to Pix Xizzix, then sell what is in the satchel", { t = all, hide = under(60) })
    S("Whenever ready: cooldowns", "Only the ones you know show here. See the Cooldowns tab for what each one earns.")
    local groups = {}
    for _, c in ipairs(ns.cooldowns) do
        if not groups[c[1]] then
            local list = {}
            for _, other in ipairs(ns.cooldowns) do if other[1] == c[1] then list[#list + 1] = other end end
            groups[c[1]] = true
            add(nil, c[1] == "transmute" and "Transmute: pick the one that earns most" or c[1] == "salt" and "Use your Salt Shaker" or "Make Mooncloth at a moonwell", {
                key = "gold:" .. c[1], tab = "cooldowns",
                done = function() return left(c[1]) > 0 end,
                hide = function() for _, one in ipairs(list) do if known(one) then return false end end return true end,
            })
        end
    end
    S("Until your goal: farm or quest", "Quests are the steadiest. Farm when you have no quests left in a zone you like.")
    add(nil, "Pick a farm", { key = "gold:farm", tab = "farms", done = reached, count = function() return have() .. "/" .. goal() .. "g" end })
    add(nil, "Do quests of level 48 and up", { key = "gold:quests", tab = "quests", opt = true, hide = under(48),
        done = function() return quests.total == 0 end, count = function() return quests.total .. " left" end })
    return route
end

local function tracker(list)
    local text = GOLD .. "Gold:|r " .. have() .. " of " .. goal()
    local time = GetTime() - since
    if earned > 0 then
        text = text .. ", earned " .. ns.Money(earned) .. " this session"
        if time > 600 then text = text .. " (" .. ns.Money(math.floor(earned / time * 3600)) .. " per hour)" end
    end
    list:Add(text, 0, { tip = "Click for farms and another goal.", click = function() ns.ShowTab("farms") end })
end

-- A manual tick on the weekly quest lasts until the weekly reset.
local function week()
    local ok, seconds = pcall(C_DateAndTime.GetSecondsUntilWeeklyReset)
    return ok and seconds and math.floor((clock() + seconds + 43200) / 86400) or 0
end
local function key(step)
    if step.done then return step.key end
    local quest = step.a or step.t or step.q
    return ("gold:%d:%s:%s:%s"):format(week(), step.a and "a" or step.t and "t" or "i", type(quest) == "table" and "weekly" or quest, step.i and step.i[1] or 0)
end

ns.RegisterGuide({
    key = key,
    id = "gold",
    title = "Gold making",
    places = places,
    chains = { { id = "gold", label = "GOLD", name = "Gold making", color = "ffffd100" } },
    build = build,
    enter = readMoney,
    refresh = function()
        readMoney()
        countQuests()
    end,
    hidden = function(step) return step.hide ~= nil and step.hide() end,
    goals = { { id = "gold", label = "Goal", options = { { 100, "100 gold", "riding at level 40" }, { 1000, "1,000 gold", "epic riding" },
        { 2000, "2,000 gold" }, { 5000, "5,000 gold" } }, get = goal, set = setGoal } },
    tracker = tracker,
    progress = function() return GOLD .. have() .. " of " .. goal() .. " gold|r" end,
    tooltip = function(id)
        for _, s in ipairs(ns.scarce) do if s[1] == id then
            local price = ns.Price(id)
            return price and "Rare find. " .. ns.Money(price) .. " at your last auction scan." or "Rare find. Check the auction house before you vendor it."
        end end
    end,
    tabs = {
        { id = "farms", label = "Farms", draw = drawFarms },
        { id = "quests", label = "Quests", draw = drawQuests },
        { id = "cooldowns", label = "Cooldowns", draw = drawCooldowns },
        { id = "selling", label = "Selling", draw = drawSelling },
        { id = "golddungeons", label = "Dungeon gold", draw = drawDungeons },
    },
    finished = "Goal reached! Pick a new one in the Overview.",
})
