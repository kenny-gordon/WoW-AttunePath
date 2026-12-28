-- Raid prep: arcanums, Mount Hyjal, the two raid reputations, then a live check before each raid.
-- S(order, title, tip, shared title): the same timetable as the other shared guides, so the Dire Maul, Plaguelands and
-- Blackrock steps land in trips you make anyway. Step fields: see README.md in the core folder.
local _, ns = ...

-- key = { uiMapID, x, y, name }. No x/y means "anywhere in the zone".
ns.places = {
    elven     = { 1444, 74.4, 44.0, "Sage Korolusk, Camp Mojache" },
    elvenA    = { 1444, 31.7, 43.5, "Scholar Runethorn, Feathermoon Stronghold" },
    diremaul  = { 1444, 59.2, 45.1, "Dire Maul, Feralas" },
    plagued   = { 1422, 42.0, 69.0, "Undead around Andorhal, Western Plaguelands" },
    mathredis = { 1428, 65.0, 23.6, "Mathredis Firestar, Flame Crest" },
    brm       = { 1428, 29.4, 38.3, "Blackrock Mountain entrance" },
    hyjal     = { 2482, nil, nil, "Mount Hyjal" },
    thera     = { 1452, 53.0, 40.4, "Thera Duskwhisper, Winterspring" },
    nelanna   = { 1452, 53.0, 40.3, "Nelanna Keeneye, Winterspring" },
    barrow    = { 1452, 49.7, 47.1, "The Barrow Deeps entrance, Winterspring" },
    onyxia    = { 1445, 56.0, 71.0, "Onyxia's Lair, Dustwallow Marsh" },
    drazial   = { 1419, 50.6, 14.2, "Bloodmage Drazial, Blasted Lands" },
    lynnore   = { 1419, 50.6, 14.3, "Bloodmage Lynnore, Blasted Lands" },
    mauari    = { 1452, 61.9, 38.3, "Witch Doctor Mau'ari, Everlook" },
}
for key, place in pairs(AttunePath.hyjalPlaces) do ns.places[key] = place end

ns.HYJAL, ns.WATCHERS = 2765, 2819
local FRIENDLY = 3000 -- counted from the start of Neutral

-- The arcanums this spec puts on helm and legs: { arcanum, slots = { 1, 7 } }. Armor kits on the legs do not count.
function ns.ArcanumPlan(spec)
    local plan, by = {}, {}
    for _, line in ipairs(spec.enchants) do
        local arcanum = (line.slot == 1 or line.slot == 7) and ns.arcanums[line[1]]
        if arcanum then
            local one = by[arcanum]
            if not one then
                one = { arcanum = arcanum, slots = {} }
                by[arcanum], plan[#plan + 1] = one, one
            end
            one.slots[#one.slots + 1] = line.slot
        end
    end
    for _, one in ipairs(plan) do
        -- How many are still to be made: slots without any enchant, minus arcanums already in your bags.
        function one.open()
            local open = 0
            for _, slot in ipairs(one.slots) do
                local worn = ns.Worn(slot)
                if not worn or not worn.enchanted then open = open + 1 end
            end
            return open
        end
        function one.missing() return math.max(0, one.open() - ns.Count(one.arcanum.item, true)) end
        one.name = ns.NameOf(one.arcanum.item) .. (one.arcanum.stat and (" (" .. one.arcanum.stat .. ")") or "")
    end
    return plan
end

function ns.BuildRoute(faction)
    local horde = faction == "Horde"
    local spec = ns.Spec()
    local plan = ns.ArcanumPlan(spec)
    ns.plan = plan
    local stops, stop, raid = {}, nil, nil -- raid: the steps from here on are only for this one
    local function S(order, title, tip, shared)
        stop = { order = order, title = title, tip = tip, shared = shared, steps = {}, raid = raid }
        stops[#stops + 1] = stop
    end
    local function R(at, text, s)
        s.c, s.at, s.text, s.late, s.raid = "raid", at, text, 3, raid
        stop.steps[#stop.steps + 1] = s
    end
    -- "Carry this many", counted down by arcanums made or already worn.
    local function need(at, one, item, each, text)
        local function amount() return each * one.missing() end
        R(at, text, { key = "need:" .. item .. ":" .. one.arcanum.item, info = item,
            done = function() return ns.Count(item, true) >= amount() end,
            count = function() return ns.Count(item, true) .. "/" .. amount() end })
    end
    local function materials(at, one)
        for _, m in ipairs(one.arcanum.mats) do
            need(at, one, m[1], m[2], ("%s, %d per arcanum"):format(ns.NameOf(m[1]), m[2]))
        end
    end
    local function handIn(at, one, who, after)
        local gold = one.arcanum.gold
        R(at, ("Trade the libram and materials%s to %s for %s"):format(gold and (" and " .. gold .. "g") or "", who, one.name),
            { key = "make:" .. one.arcanum.item, after = after, done = function() return one.missing() == 0 end,
                need = function()
                    local n, items = one.missing(), { { one.arcanum.libram, one.missing() } }
                    for _, m in ipairs(one.arcanum.mats) do items[#items + 1] = { m[1], m[2] * n } end
                    return { items = items, gold = (gold or 0) * n }
                end })
        R(at, "Use it on your " .. (#one.slots == 2 and "helm and legs" or one.slots[1] == 1 and "helm" or "legs"),
            { key = "wear:" .. one.arcanum.item, done = function() return one.open() == 0 end,
                count = function() return (#one.slots - one.open()) .. "/" .. #one.slots end })
    end

    -- Arcanums: optional, so they come after everything else and never become the current step. ------------------------------------------------------------------------------------------
    local lydros, firestar = {}, {}
    for _, one in ipairs(plan) do
        local list = one.arcanum.lydros and lydros or firestar
        list[#list + 1] = one
    end
    -- What a list of arcanums is good for, e.g. "+8 Stamina on your helm".
    local function gives(list)
        local parts = {}
        for _, one in ipairs(list) do
            parts[#parts + 1] = one.arcanum.gives .. " on your " .. (#one.slots == 2 and "helm and legs, each" or one.slots[1] == 1 and "helm" or "legs")
        end
        return "Gives " .. table.concat(parts, ", ") .. ". You lose it when you replace the piece, "
            .. "so wait for one you will keep. "
    end
    local function optional(first)
        for i = first, #stops do
            stops[i].extra = true
            for _, step in ipairs(stops[i].steps) do step.opt = true end
        end
    end
    local firstOptional = #stops + 1
    local legends = horde and 7481 or 7482
    if #lydros > 0 then
        local elven, who = horde and "elven" or "elvenA", horde and "Sage Korolusk" or "Scholar Runethorn"
        local function made() -- the quest only matters until the arcanums are done
            if ns.QuestOn(legends) then return false end
            for _, one in ipairs(lydros) do if one.missing() > 0 then return false end end
            return true
        end
        S(600, "Helm and leg enchants: Elven Legends", gives(lydros) .. "Opens the arcanum hand-ins in Dire Maul.")
        R(elven, "Accept Elven Legends from " .. who, { a = legends, hide = made })
        S(610, "Helm and leg enchants: Dire Maul librams", "Librams drop from the ogres and satyrs here, and sell on the Auction "
            .. "House.")
        R("diremaul", "Find the Skeletal Remains of Telmius Dreamseeker, by the library", { o = legends, hide = made })
        for _, one in ipairs(lydros) do need("diremaul", one, one.arcanum.libram, 1, ns.NameOf(one.arcanum.libram)) end
        S(620, "Helm and leg enchants: trade in Dire Maul")
        R(elven, "Turn in Elven Legends to " .. who, { t = legends, hide = made })
        for _, one in ipairs(lydros) do
            materials("diremaul", one)
            handIn("diremaul", one, "Lorekeeper Lydros in the Dire Maul library", { legends })
        end
    end
    if #firestar > 0 then
        S(630, "Helm and leg enchants: Plaguelands librams", gives(firestar))
        for _, one in ipairs(firestar) do
            need("plagued", one, one.arcanum.libram, 1, ns.NameOf(one.arcanum.libram)
                .. " from the skeletons and ghouls around Andorhal, or the Auction House")
        end
        S(640, "Helm and leg enchants: trade in Burning Steppes", "Black Diamonds drop in Blackrock Depths and Blackrock Spire. "
            .. "The plants grow in Felwood.")
        for _, one in ipairs(firestar) do
            materials("brm", one)
            handIn("mathredis", one, "Mathredis Firestar", nil)
        end
    end
    optional(firstOptional)

    -- Mount Hyjal ---------------------------------------------------------------------------------------
    local h = horde and 112 or 132 -- straight after Winterspring
    raid = "hyjal"
    ns.HyjalChain(S, R, h)

    -- Before you go in ----------------------------------------------------------------------------------
    raid = nil
    S(500, "Ready to raid?", "These follow your gear and bags, so they open again when something runs out.")
    local function check(id, text, tab, count)
        R(nil, text, { key = "check:" .. id, tab = tab, notNearby = true,
            done = function() local have, all = count() return have >= all end,
            count = function() local have, all = count() return have .. "/" .. all end })
    end
    check("enchants", "Every slot enchanted, apart from the optional arcanums", "enchants",
        function() return ns.EnchantCount(true) end)
    check("consumables", "Consumables for " .. spec.name .. " in your bags", "consumables", ns.ConsumableCount)

    raid = "onyxia"
    S(510, "Onyxia's Lair", "40 players, weekly lockout. She breathes fire: this is the one raid where Blizzard itself tells you "
        .. "to bring fire resistance.")
    R("onyxia", "Drakefire Amulet in your bags. No amulet, no entry (see the Onyxia attunement guide)", { key = "raid:amulet",
        info = 16309, done = function() return ns.Count(16309) > 0 end })
    R("onyxia", "Greater Fire Protection Potion", { key = "raid:firepot", info = 13457, opt = true,
        done = function() return ns.Count(13457) > 0 end })
    raid = "barrow"
    S(520, "The Barrow Deeps", "10 players, no attunement, weekly lockout. Five bosses are open to everyone, the rest need "
        .. "the Brooch of the Wardens.")
    local function rep(faction, name, at, text)
        R(at, text, { key = "rep:" .. faction, done = function() return ns.RepWith(faction) >= FRIENDLY end,
            count = function() return math.max(0, math.min(FRIENDLY, ns.RepWith(faction))) .. "/" .. FRIENDLY .. " " .. name end })
    end
    rep(ns.WATCHERS, "The Watchers", "barrow", "Clear trash to Friendly with The Watchers before you kill bosses: trash stops "
        .. "giving reputation there, bosses do not")
    R("thera", "Bring the Unsullied Owl Statuette to Thera Duskwhisper if you find it (+1500)", { t = 97267, opt = true })
    R("thera", "Join 5 fragments into the Corrupted Gemstone and take it to Thera", { t = 96265 })
    R("thera", "Accept Secret of the Barrow Deeps, part two", { a = 96266, after = { 96265 } })
    R("thera", "2 Arcanite Bars, 1 Greater Eternal Essence and 1 Intricate Filigree (200g from Nelanna Keeneye beside her, at "
        .. "Honored)", { o = 96266, need = function()
            if ns.Count(277153, true) > 0 then return nil end
            return { rep = { ns.WATCHERS, 9000, "Honored with The Watchers" }, gold = 200 }
        end })
    R("thera", "Turn in for the Brooch of the Wardens", { t = 96266 })
    raid = "hyjal"
    S(530, "Hyjal Summit", "20 players, no attunement, weekly lockout. Flasks made from the raid's own recipes work here and in "
        .. "the Barrow Deeps.")
    rep(ns.HYJAL, "Guardians", "summit", "Clear trash to Friendly with the Guardians of Hyjal before you kill bosses")
    ns.HyjalSummit(R)
    R("aisarra", "Friendly with the Guardians: alchemists get the raid flask recipes from A Useful Concoction",
        { a = 96404, friendly = true, opt = true })
    R("aisarra", "Friendly with the Guardians: crafters get the Tier 1 leg recipes from Friendly Advice",
        { a = 96344, friendly = true, opt = true })
    return stops
end

-- Quests that only appear at Friendly.
function ns.CanAccept(step)
    if step.friendly and ns.RepWith(ns.HYJAL) < FRIENDLY then return false, "needs Friendly" end
    return true
end
