-- Builds the route for the faction you are after. Every step belongs to a group of quests; Guide.lua leaves out the
-- groups you do not need for your goal, worst value first.
local _, ns = ...

-- Quests of Mount Hyjal, which the core's shared route brings along: { reputation, required level }
local HYJAL = { [92169] = { 150, 54 }, [92833] = { 150, 54 }, [93521] = { 50, 57 }, [93848] = { 150, 54 }, [99670] = { 150, 54 },
    [93314] = { 200, 60 }, [99600] = { 200, 60 }, [99602] = { 200, 60 }, [97267] = { 1500, 60 } }

function ns.Worth(id)
    if HYJAL[id] then return HYJAL[id][1] end
    return ns.quests[id] and ns.quests[id][3] or 0
end

-- Groups per faction, best value for the time first.
ns.groups = {
    [529] = { "everlook", "stratholme", "scholomance", "camp", "darrowshire", "old" },
    [576] = { "furbolgs", "azshara", "ursolan", "firewater", "blackmaw" },
    [59] = { "thorium" },
    [2765] = { "hyjal", "summit" },
    [2819] = { "barrow" },
}

function ns.BuildRoute(id, side)
    local horde = side == "Horde"
    local stops, stop, group = {}, nil, nil
    local function S(order, title, tip)
        stop = { order = order, title = title, tip = tip, steps = {} }
        stops[#stops + 1] = stop
    end
    local function add(at, text, s)
        s.c, s.at, s.text, s.group, s.late = "rep", at, text, group, s.late or 1
        -- The level all of its quests need.
        for _, q in ipairs({ s.a or 0, s.t or 0, s.o or 0 }) do
            if type(q) == "table" then q = q[1] end
            local level = ns.quests[q] and ns.quests[q][2] or HYJAL[q] and HYJAL[q][2] or q > 0 and ns.faction_by[id].level or 0
            s.level = math.max(s.level or 0, level)
        end
        stop.steps[#stop.steps + 1] = s
    end
    local function plus(q) return ns.Worth(q) > 0 and (" (+%d)"):format(ns.Worth(q)) or "" end
    local function who(place) return place[4]:match("^[^,]+") end
    local function A(q, text) -- accept
        local quest = ns.quests[q]
        add(quest[4] or quest[5], text or ("%s: accept %s%s"):format(who(quest[4]), quest[1], plus(q)), { a = q })
    end
    local function D(q, text) -- hand in
        local quest = ns.quests[q]
        add(quest[5], text or ("%s: turn in %s%s"):format(who(quest[5]), quest[1], plus(q)), { t = q })
    end
    local function N(t, a, text) -- hand in and accept the next
        add(ns.quests[t][5], text or ("%s: turn in %s%s, accept %s"):format(who(ns.quests[t][5]), ns.quests[t][1], plus(t), ns.quests[a][1]),
            { t = t, a = a })
    end
    local function O(q, text, map, x, y, name) add(type(map) == "table" and map or { map, x, y, name }, text, { o = q }) end
    -- One step per way to fill the gap, hidden while quests and bags are enough.
    local function fill(order)
        local f = ns.faction_by[id]
        S(order, f.name .. ": the rest", "What the quests leave over. The Ways to earn page has the hand-ins and tips.")
        group = nil
        for i, way in ipairs(f.fill) do
            add(ns.places[way[6]], way[5], { key = "reach:" .. id .. ":" .. i, fill = way, level = f.level, par = true,
                done = function() return ns.RepWith(id) >= math.min(way[2], ns.target) end,
                count = function() return ("%d/%d %s"):format(ns.RepWith(id), math.min(way[2], ns.target),
                    ns.StandingName(math.min(way[2], ns.target))) end })
        end
    end

    if id == 529 then
        local lhc = horde and 120 or 140
        local run = horde and 250 or 200 -- the Baron run of the Tier 0.5 guide
        group = "everlook"
        S(horde and 110 or 130, "Winterspring: Everlook")
        A(6030) A(horde and 6029 or 6028)
        S(lhc, "Light's Hope Chapel", "Everything for Stratholme and Scholomance starts here, so take it all at once.")
        D(6030, "Hand in the book from Everlook to Duke Nicholas Zverenhoff (+50)")
        group = "stratholme"
        add(ns.places.duke, "Get the Argent Dawn Commission and wear it for all undead from now on", { a = { 5503, 5401, 5405 } })
        A(5251) A(5212) A(5243)
        group = "scholomance"
        A(5529)
        group = "camp"
        S(lhc + 2, horde and "The Bulwark" or "Chillwind Camp", "No group needed, apart from Araj. Four cauldrons in a loop, each a "
            .. "kill and a click, then a short trip back.")
        if horde then
            A(5096) O(5096, "Destroy the Scarlet command tent and plant the banner, between Felstone Field and Dalson's Tears", 1422, 40.6, 52.0,
                "Scarlet base camp, Western Plaguelands")
            N(5096, 5228) A(5098) N(5228, 5229)
        else
            A(5092) O(5092, "Kill 10 Skeletal Flayers and 10 Slavering Ghouls in Sorrow Hill", 1422, 48.0, 80.0, "Sorrow Hill")
            N(5092, 5215) A(5097) N(5215, 5216)
        end
        local cauldrons = horde and { { 5229, 5230 }, { 5231, 5232 }, { 5233, 5234 }, { 5235, 5236 } }
            or { { 5216, 5217 }, { 5219, 5220 }, { 5222, 5223 }, { 5225, 5226 } }
        for i, pair in ipairs(cauldrons) do
            local field = ns.quests[pair[1]][1]:gsub("^Target: ", "")
            N(pair[1], pair[2], ("%s: kill the Cauldron Lord for the key, then use the cauldron: turn in%s and accept"):format(field, plus(pair[1])))
            if cauldrons[i + 1] then N(pair[2], cauldrons[i + 1][1]) else D(pair[2]) end
        end
        local mission, towers, araj = horde and 5238 or 5237, horde and 5098 or 5097, horde and 105 or 211
        A(mission) D(mission)
        O(towers, "Mark the four towers in Andorhal with the Beacon Torch, from their doorways", 1422, 44.0, 69.0, "Andorhal")
        N(towers, araj)
        O(araj, "Kill Araj the Summoner in the middle of Andorhal (elite, bring help) and take the shard", 1422, 45.3, 69.2, "Andorhal")
        D(araj)
        group = "everlook"
        D(horde and 6029 or 6028)

        group = "darrowshire"
        S(lhc + 4, "Darrowshire", "Solo, but with travel between the two Plaguelands. The battle at the end is easier with a friend.")
        A(6021) O(6021, "Kill Zaeldarr the Outcast in the Undercroft crypt", 1423, 23.1, 72.6, "The Undercroft") D(6021)
        A(5149) O(5149, "Find Pamela's Doll: its three parts are in the houses of Darrowshire", 1423, 31.2, 78.0, "Darrowshire")
        N(5149, 5152) N(5152, 5153) N(5153, 5154)
        O(5154, "Take the Annals of Darrowshire from the town hall of Andorhal", 1422, 44.0, 69.0, "Andorhal")
        N(5154, 5210) N(5210, 5181) A(5168)
        O(5181, "Find the Skull of Horgus and the Shattered Sword of Marduk", 1423, nil, nil, "Eastern Plaguelands")
        O(5168, "Find Davil's Libram and Redpath's Shield", 1422, nil, nil, "Western Plaguelands")
        D(5168) N(5181, 5206)
        O(5206, "Collect 5 Resonating Skulls and the Mystic Crystal", 1423, nil, nil, "Eastern Plaguelands")
        N(5206, 5941) N(5941, 5721)
        O(5721, "Place the bundle in Darrowshire. Keep Davil and Captain Redpath alive, then beat Redpath the Corrupted", 1423, 31.2, 78.0,
            "Darrowshire")
        N(5721, 5942) D(5942)

        group = "stratholme"
        S(run - 4, "Stratholme: Living side", "Do this side first: it opens Above and Beyond, so your Baron run counts for that too.")
        O(5251, "Kill Archivist Galford and burn the Scarlet Archive. Also kill Balnazzar and keep his head", ns.places.stratholme)
        O(5243, "5 Stratholme Holy Water from the supply crates", ns.places.stratholme)
        O(5212, "20 Plagued Flesh Samples, either side", ns.places.stratholme)
        S(run - 2, "Light's Hope Chapel: after the Living side")
        D(5251) D(5243) N(5212, 5213)
        A(5262, "Use the Head of Balnazzar to accept The Truth Comes Crashing Down (+150)")
        N(5262, 5263)
        S(run, "Stratholme: Undead side", "The best place to farm reputation as well.")
        O(5213, "Find the Scourge Data in the ziggurats", ns.places.stratholme)
        O(5263, "Kill Baron Rivendare and take his head", ns.places.stratholme)
        S(run + 2, "Light's Hope Chapel: after the Undead side")
        D(5213) N(5263, 5264) N(5264, 5265)
        D(5265, "Open the Argent Hold, the chest beside Lord Tyrosus (+200)")
        group = "scholomance"
        S(run + 3, "Scholomance", "After the hatchling quest, hatchlings can drop Healthy Dragon Scales, worth 50 each.")
        O(5529, "Kill 20 Plagued Hatchlings", ns.places.scholomance)
        D(5529)

        group = "old"
        S(horde and 315 or 245, "Old low-level quests", "Quick at your level. They may pay less than shown, because they are far "
            .. "below you: the guide counts on a fifth.")
        if horde then
            A(96895) N(96895, 96897) A(96898)
            O(96897, "Kill 8 Dark Neophytes and 8 Dark Enforcers", 1420, nil, nil, "Tirisfal Glades")
            O(96898, "Gather 12 Necrotic Crystal Fragments", 1420, nil, nil, "Tirisfal Glades")
            D(96897) D(96898) A(96899) N(96899, 96896)
            O(96896, "Listen to Danitha Morr and Leonid Barthalomew", ns.quests[96896][5])
            N(96896, 98545) D(98545)
        end
        A(5741) O(5741, "Get the Sceptre of Light from the Burning Blade Seer in his tower", 1443, 55.2, 30.2, "Thunder Axe Fortress, Desolace")
        N(5741, 6027)
        O(6027, "Summon Lord Kragaru at the Serpent Statue and take the Book of the Ancients", 1443, nil, nil, "Desolace")
        D(6027)
        fill(326)
    elseif id == 576 then
        local w = horde and 110 or 130 -- Winterspring in the shared order
        group = "furbolgs"
        S(w - 0.4, "Southern Felwood: Deadwood furbolgs")
        A(8460) O(8460, "Kill 6 Deadwood Warriors, 6 Pathfinders and 6 Gardeners. Keep the feathers", 1448, 48.8, 91.0, "Deadwood Village")
        N(8460, 8462)
        S(w - 0.2, "Northern Felwood: Timbermaw Hold", "Deadwood Ritual Totems drop here. Once you may enter the Hold, they start a quest.")
        D(8462) A(8461)
        O(8461, "Kill 6 Deadwood Den Watchers, 6 Avengers and 6 Shamans. Keep the feathers", ns.places.deadwood)
        N(8461, 8465)
        add(ns.quests[8470][5], "Deadwood Ritual Totem, if one dropped: take it to Kernda in the Hold (+150)", { t = 8470, opt = true })
        S(w, "Winterspring: Winterfall furbolgs", "Go through Timbermaw Hold.")
        D(8465) A(8464)
        O(8464, "Kill 8 Winterfall Shaman, 8 Den Watchers and 8 Ursa. Keep the beads", 1452, 66.1, 35.5, "Winterfall Village")
        D(8464)
        add(ns.quests[8471][5], "Winterfall Ritual Totem, if one dropped: take it to Kernda in the Hold (+150)", { t = 8471, opt = true })
        group = "azshara"
        S(w + 0.1, "Azshara: Ekkal")
        A(86746) O(86746, "Kill 5 Legashi Satyr, 5 Rogues and 5 Hellcallers. Keep the horns", ns.places.legashi)
        D(86746)
        group = nil
        S(w + 0.2, "Timbermaw Hold: reach Neutral", "Ursolan only talks to you from Neutral.")
        add(ns.places.deadwood, "Kill Deadwood furbolgs and hand in feathers until you are Neutral", { key = "reach:576:neutral", neutral = true,
            level = 45, par = true, done = function() return ns.RepWith(576) >= 0 end, count = function() return ns.RepWith(576) .. " of 0" end })
        group = "ursolan"
        S(w + 0.3, "Azshara: Ursolan", "Two chains that run side by side: Rageroar's scouts and Bramblesnap's cure.")
        A(86752) N(86752, 86791) N(86791, 86777) A(86792)
        O(86777, "Kill Master Feardred and take his amulet", 1447, 61.7, 25.4, "Legashi Stronghold")
        O(86792, "Kill 6 Legashi Hellraisers, 4 Soulstealers and 2 Blackguards", 1447, 62.7, 17.9, "Legashi Stronghold")
        A(86796) O(86796, "Escort Graal out of Legashi Stronghold", 1447, 62.7, 17.9, "Legashi Stronghold")
        D(86796) D(86792) D(86777) A(86797) N(86797, 86798)
        group = "firewater"
        A(86799) N(86799, 86804) N(86804, 86925)
        O(86925, "Loot a Legashi Firewater Recipe from the satyrs", ns.places.legashi)
        N(86925, 86926) O(86926, "Get 5 Satyrweed and a Fel Mote around the cauldron", ns.places.legashi)
        N(86926, 86927) N(86927, 86812)
        O(86812, "Weaken a Mosshoof Courser or Thunderhead Skystormer and use the tincture on it, 3 times", 1447, nil, nil, "Azshara")
        N(86812, 86813) O(86813, "Give Bramblesnap's Panacea to Furze", 1447, 45.3, 22.3, "Furze, Azshara") D(86813)
        group = "ursolan"
        S(w + 0.4, "Timbermaw Hold: Chieftain Bloodmaw")
        N(86798, 87346) O(87346, "Kill Chieftain Bloodmaw and take his mace", 1448, 62.8, 7.7, "Felpaw Village")
        N(87346, 86814)
        S(w + 0.5, "Azshara: Prince Halanox")
        O(86814, "Plant the war banner at Legashi Stronghold and kill Prince Halanox", 1447, 66.8, 18.8, "Legashi Stronghold")
        D(86814)
        group = "blackmaw"
        S(w + 0.6, "Azshara: Blackmaw Hold", "Dungeon: bring a group. Take every quest first, so that one run does them all.")
        A(97327) A(92069) A(92066) A(92065)
        local hold = { 1447, 37.0, 30.0, "Blackmaw Hold, Azshara" }
        O(97327, "Collect 5 Blackmaw Pouches", hold)
        O(92066, "Find the Totem of Ursoc and the Totem of Ursol", hold)
        O(92069, "Get the Claws of the Great Bear and the Tusks of the Unbroken", hold)
        O(92065, "Kill Varrox Bleakhoof and take his head", hold)
        D(92065) D(92066) D(97327) D(92069)
        add(ns.quests[92070][5], "Feathered Charm Necklace, if one dropped: take it to Unele (+100)", { t = 92070, opt = true })
        fill(326)
    elseif id == 59 then
        group = "thorium"
        S(horde and 62 or 92, "Searing Gorge: Thorium Point", "Seven of these end in or beside the Cauldron, so do them in one trip.")
        A(7701) A(7728) A(7729) A(7722) A(7723) A(7724) A(7727)
        O(7723, "Kill 20 Heavy War Golems around the Cauldron", 1427, 32.5, 52.6, "The Cauldron")
        O(7724, "Kill 20 Searing Lava Spiders", 1427, 28.3, 55.2, "Searing Gorge")
        O(7729, "Kill 15 Dark Iron Taskmasters and 15 Slavers", 1427, 46.3, 48.9, "The Cauldron")
        O(7728, "Smithing Tuyere from Dark Iron Steamsmiths, Lookout's Spyglass from Dark Iron Lookouts", 1427, 40.0, 48.3, "Searing Gorge")
        O(7727, "Kill 20 Incendosaurs in the Slag Pit. Keep the scales", ns.places.incendosaur)
        O(7701, "Kill Overseer Maltorius in the Slag Pit", 1427, 40.8, 35.9, "The Slag Pit")
        O(7722, "Take the Secret Plans: Fiery Flux beside him", 1427, 40.8, 35.9, "The Slag Pit")
        A(7704, "Take Chambermaid Pillaclencher's Pillow in the Slag Pit and use it: Look at the Size of It! (+100)")
        D(7704) D(7701) D(7728) D(7729) D(7723) D(7724) D(7727) D(7722)
        fill(326)
    elseif id == 2765 then
        local function R(at, text, s) add(ns.places[at], text, s) end
        group = "hyjal"
        ns.HyjalChain(S, R, horde and 112 or 132)
        group = "summit"
        S(530, "Hyjal Summit", "20 players, no attunement, weekly lockout.")
        ns.HyjalSummit(R)
        fill(540)
    elseif id == 2819 then
        group = "barrow"
        S(520, "The Barrow Deeps", "10 players, no attunement, weekly lockout.")
        add(ns.places.thera, "Bring the Unsullied Owl Statuette to Thera Duskwhisper if you find it (+1500)", { t = 97267, opt = true })
        fill(540)
    end
    return stops
end
