-- Builds the route for the faction you are after. Every step belongs to a group of quests; Guide.lua leaves out the
-- groups you do not need for your goal, worst value first.
local _, ns = ...
local FRIENDLY = 3000

-- Quests of Mount Hyjal, which the core's shared route brings along: { reputation, required level }
local HYJAL = { [92169] = { 150, 54 }, [92833] = { 150, 54 }, [93521] = { 50, 57 }, [93848] = { 150, 54 }, [99670] = { 150, 54 },
    [93314] = { 200, 60 }, [99600] = { 200, 60 }, [99602] = { 200, 60 }, [97267] = { 1500, 60 } }

function ns.Worth(id)
    if type(id) == "table" then id = id[1] end -- either of two versions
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
    [2586] = { "camp" }, [2587] = { "camp" },
    [2747] = { "burrow", "hyjal", "bonding" },
    [2740] = { "dalaran", "motes", "orphan" },
    [2758] = { "nightclaw" },
}

function ns.BuildRoute(id, side)
    local horde = side == "Horde"
    local stops, stop, group, optional = {}, nil, nil, nil
    local function S(order, title, tip)
        stop = { order = order, title = title, tip = tip, steps = {}, extra = optional }
        stops[#stops + 1] = stop
    end
    local function add(at, text, s)
        s.c, s.at, s.text, s.group, s.late, s.opt = "rep", at, text, group, s.late or 1, s.opt or optional
        -- The level all of its quests need.
        for _, q in ipairs({ s.a or 0, s.t or 0, s.o or 0 }) do
            if type(q) == "table" then q = q[1] end
            local level = ns.quests[q] and ns.quests[q][2] or HYJAL[q] and HYJAL[q][2] or q > 0 and ns.faction_by[id].level or 0
            s.level = math.max(s.level or 0, level)
        end
        stop.steps[#stop.steps + 1] = s
        return s
    end
    local function plus(q) return ns.Worth(q) > 0 and (" (+%d)"):format(ns.Worth(q)) or "" end
    local function who(place) return place[4]:match("^[^,]+") end
    local function A(q, text) -- accept
        local quest = ns.quests[type(q) == "table" and q[1] or q]
        return add(quest[4] or quest[5], text or ("%s: accept %s%s"):format(who(quest[4]), quest[1], plus(q)), { a = q, use = quest[9] })
    end
    local function D(q, text) -- hand in
        local quest = ns.quests[type(q) == "table" and q[1] or q]
        add(quest[5], text or ("%s: turn in %s%s"):format(who(quest[5]), quest[1], plus(q)), { t = q })
    end
    local function N(t, a, text) -- hand in and accept the next
        add(ns.quests[t][5], text or ("%s: turn in %s%s, accept %s"):format(who(ns.quests[t][5]), ns.quests[t][1], plus(t), ns.quests[a][1]),
            { t = t, a = a })
    end
    -- Go on with hand-ins until a standing opens the next quest.
    local function reach(value, at, text)
        local before = group
        group = nil
        add(at, text, { key = "reach:" .. id .. ":" .. (value == 0 and "neutral" or value), reach = value, level = ns.faction_by[id].level, par = true,
            done = function() return ns.RepWith(id) >= value end, count = function() return ns.RepWith(id) .. " of " .. value end })
        group = before
    end
    local function O(q, text, map, x, y, name) return add(type(map) == "table" and map or { map, x, y, name }, text, { o = q }) end
    -- One step per way to fill the gap, hidden while quests and bags are enough.
    local function fill(order)
        local f = ns.faction_by[id]
        S(order, f.name .. ": the rest", "What the quests leave over. The Ways to earn page has the hand-ins and tips.")
        group = nil
        for i, way in ipairs(f.fill) do
            add(ns.places[way[6]], way[5], { key = "reach:" .. id .. ":" .. i, fill = way, tab = f.writs and "repways" or nil, level = f.level, par = true,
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
        S(run, "Stratholme: Undead side", "The best place to farm reputation as well: about 900 to 1,000 for a full run. Be at the Baron within 45 minutes of opening "
            .. "the Gauntlet Gate and free Ysida, for +150 every time.")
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
        S(w + 0.2, "Timbermaw Hold: reach Neutral", "Ursolan only talks to you from Neutral.")
        reach(0, ns.places.deadwood, "Kill Deadwood furbolgs and hand in feathers until you are Neutral")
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
    elseif id == 2586 or id == 2587 then
        group = "camp"
        local label, hired, special = horde and 98248 or 98247, horde and 100361 or 100360, horde and 100363 or 100362
        local clerk = ns.quests[hired][4]
        S(322, horde and "The Barrens: the supply camp" or "Redridge: the supply camp", "Neutral to Honored in one evening. The Auction House "
            .. "has everything: 4 Waylaid Crates with something to fill them, and 3 Craftsman's Writs with their items.")
        A(label, "Buy or loot a Waylaid Crate and fill it: right-click it, then click one full bundle in your bags. Use the Shipping Label "
            .. "you get").use = horde and 280180 or 280179
        N(label, hired)
        O(hired, "Fill 3 more Waylaid Crates and hand them in", clerk)
        N(hired, special)
        add({ 1431, 81.8, 19.8, "Kzixx, Duskwood" }, "Deliver 3 Craftsman's Writs. Kzixx takes four of the easy ones: Dark Leather Tunic, Minor "
            .. "Recombobulator, Small Silk Pack, Shadow Protection Potion", { o = special })
        D(special)
        fill(326)
    elseif id == 2747 then
        local w = horde and 116 or 136 -- after the Hyjal chain in the shared order
        group = "burrow"
        S(w + 0.1, "Mount Hyjal: Barkskin Burrow", "Far southwest corner. You start at Hostile, but the furbolgs of the burrow let you in.")
        A(93952) O(93952, "Kill 9 Deadwood Den Guardians. Keep all beads from now on", 2482, 24.0, 70.0, "Deadwood Den, Mount Hyjal")
        N(93952, 92111) N(92111, 93831)
        O(93831, "Gather 30 Bear Berries around the burrow", 2482, nil, nil, "Mount Hyjal")
        N(93831, 91697) O(91697, "Speak to Elder Pinespeaker and Elder Mistpaw at the campfire", ns.quests[91697][5]) D(91697)
        S(w + 0.2, "Barkskin Burrow: around the burrow", "Take every quest here at once. The next stop is one trip through Deadwood Den for six of them.")
        A(93826) A(95107) A(95108) A(93833) A(93834) A(93825) A(93828) A(93830)
        O(93834, "Gather 10 Burrow Beetle Bits. They drop slowly, so kill every beetle you pass", 2482, 21.7, 78.4, "Barkskin Burrow")
        O(93828, "Gather 10 Dried Hanging Herbs", ns.quests[93828][5])
        O(93825, "Gather 12 Moonveil Moss. It grows on tree trunks, not on the ground", 2482, nil, nil, "around Barkskin Burrow")
        O(93833, "Collect 5 Intact Owl Bodies from Hyjal Owls", 2482, nil, nil, "Mount Hyjal")
        O(93830, "Fill the waterskin at the pond outside Deadwood Den", 2482, nil, nil, "the pond outside Deadwood Den")
        D(93834) D(93825) D(93828) D(93833)
        N(93830, 95273, "Fennar Mossmane: turn in Water of Hyjal (+325), accept the second part (+350)")
        S(w + 0.3, "Mount Hyjal: Deadwood Den", "The pool at the bottom has a level 59 elite. The rest can be done alone.")
        O(93826, "Kill 8 Deadwood Totemics and 8 Deadwood Fel-Tenders", ns.places.den)
        A(91698, "Barkskin Matriarch, in the cage: accept Barkskin Breakout")
        O(91698, "Get the Deadwood Key from a Deadwood Warden", 2482, 30.2, 58.0, "Deadwood Wardens")
        O(95108, "Kill 2 Deadwood Death Mystics and destroy 2 Deadwood Cauldrons", 2482, 29.0, 58.5, "the chieftain's camp, Deadwood Den")
        O(95107, "Kill Chieftain Deeproar and take his staff", 2482, 29.0, 58.5, "the chieftain's camp, Deadwood Den")
        O(95273, "Empty the Purification Tonic in the pool at the bottom of the den", 2482, 32.1, 60.8, "the pool in Deadwood Den")
        N(91698, 91696) O(91696, "Lead the Matriarch out of the den. Clear the way first", 2482, 31.5, 58.6, "Deadwood Den")
        D(91696)
        S(w + 0.4, "Barkskin Burrow: hand in")
        D(93826) D(95107) D(95108)
        D(95273, "Fennar Mossmane: turn in the second Water of Hyjal (+350)")
        reach(0, ns.places.den, "Hand Brerufa beads until you are Neutral, 8 for 150")
        A(94504) D(94504)
        group = "hyjal"
        A(93827) A(93832)
        S(w + 0.5, "Mount Hyjal: harpies and gargoyles", "One loop through the middle and the north.")
        O(93827, "Collect 16 Enchanted Harpy Amulets from the Wormwing harpies", 2482, 47.7, 59.4, "Wormwing harpy nests")
        O(93832, "Destroy 6 Eternal Sentries in the ruined Alliance base in upper Hyjal", 2482, nil, nil, "upper Mount Hyjal")
        if horde then A(96830) D(96830) end
        D(93827) D(93832)
        group = "bonding"
        S(w + 0.6, "Barkskin Burrow: Friendly", "Elder Pinespeaker has one more quest for you then, worth 200.")
        reach(FRIENDLY, ns.places.den, "Kill furbolgs in Deadwood Den and hand Brerufa their beads until you are Friendly, 8 for 150")
        A(96666) D(96666)
        fill(326)
    elseif id == 2740 then
        group = "dalaran"
        S(322, "Southshore")
        A(92432)
        S(322.1, "City of Dalaran: the dungeon", "Level 28 to 33, five players. The gate and Archmage Modera's image are on the west wall, by the lake.")
        D(92432) A(92458, "Image of Archmage Modera: ask for the key and accept Heart of Disruption (+100)") A(92457)
        O(92457, "Kill 8 Seeking Remnants, 8 Saturated Remnants and 8 Mana Echoes. It can take a second run", ns.places.dalaran)
        O(92458, "Kill the Shade of the Archmage, the last boss, and take the Arcane Mote", ns.places.dalaran)
        N(92458, 92459) D(92457)
        S(322.2, "Dalaran", "Walk in from Hillsbrad through the city gate. Set your hearthstone at the inn.")
        D(92459)
        group = "motes"
        A(96603)
        group = "orphan"
        A(96797)
        S(322.3, "Blasted Lands: Nethergarde Keep", "Five short quests of 100 each. Bring a friend for the escort if you are below 55.")
        N(96797, 96798) N(96798, 96811)
        O(96811, "Escort Sergeant Danneth out of the caves", ns.quests[96811][4])
        N(96811, 96799) N(96799, 96812)
        group = "motes"
        S(322.4, "Motes of Unstable Magic", "Any dungeon you were going to run anyway will do, from level 50 on.")
        O(96603, "Use the Arcane Censer, then loot 10 motes from casters, elites and bosses of level 50 and up", 1435, 69.9, 53.6,
            "The Sunken Temple, or Blackmaw Hold, Scholomance, Stratholme").use = 275730
        S(322.5, "Dalaran: hand in")
        D(96603)
        group = "orphan"
        D(96812)
        group = nil
        fill(326)
        -- Each of these is a whole dungeon for less than a City of Dalaran run pays, so they are extras.
        optional = true
        S(327, "Kirin Tor: quests for other dungeons", "Worth it only if you run these dungeons anyway: a City of Dalaran run pays about 1,000.")
        local function errand(q, text, map, x, y, name) A(q) O(q, text, map, x, y, name) D(q) end
        errand(96800, "Take The Lost Magic of the Runemasters, the book beside Arcanist Doan", 1420, 82.6, 33.8, "Scarlet Monastery, Library")
        errand(97130, "Take the Ancient Gurubashi Idol from Deathless Marrow", 1434, 21.2, 27.8, "The Drowned City, Stranglethorn")
        errand(96773, "Take the Coldbringer's Eye. All of you have about 30 seconds to loot it", 1413, 49.0, 93.9, "Razorfen Downs")
        errand(96771, "Kill Zalfan Moonshadow", 2548, 37.5, 37.3, "Krol'dok Stronghold, Riverglades")
        errand(96770, "Kill Witch Doctor Zum'rah and take his head", 1446, 38.7, 20.1, "Zul'Farrak")
        errand(96609, "Loot 10 Silvermoon Shimmerwine from the blood elves", 1447, 57.4, 28.5, "Blood elves, Azshara")
        errand(96772, "Take Zarla's Journal from Blazeroar", 1445, 75.3, 14.1, "Alcaz Prison, Dustwallow Marsh")
        errand(97173, "Take the Blackmaw Ritual Totem from Elder Shaman Bloodmane", 1447, 38.6, 33.2, "Blackmaw Hold, Azshara")
        optional = nil
    elseif id == 2758 then
        group = "nightclaw"
        S(322, "Zephras Isle: Elegael Thornpaw", "Alliance: the Skycutter from the north side of Dalaran. Horde: the one from Skywatcher Plateau in "
            .. "Mulgore. Then northeast to Shadowgale Forest.")
        A({ 94493, 94484 }) D({ 94493, 94484 }) A(94487) A(94486) A(94485) A(93165)
        S(322.1, "Shadowgale Forest", "All four lie around the cave.")
        O(94487, "Collect 10 Bloody Heirlooms from Al'Aketh Footsoldiers and Stormchasers", 2521, 63.5, 37.4, "Al'Aketh camp beside the cave")
        O(93165, "Collect 5 Al'Aketh Cultist's Ears from the same cultists", 2521, 63.5, 37.4, "Al'Aketh camp beside the cave")
        O(94485, "Pick 8 Lady's Tear Moss from the tree trunks", 2521, 60.3, 38.9, "Shadowgale Forest")
        O(94486, "Collect 20 feathers from Shadowgale Shrieklings", 2521, nil, nil, "Shadowgale Forest")
        D(93165) D(94485) D(94486) D(94487) A(94489) A(94488)
        S(322.2, "Nightfang Den")
        O(94489, "Heal 7 druids in the den and find Jorel Windsinger", 2521, 64.5, 34.7, "Nightfang Den")
        O(94488, "Kill Commander Haalien and take his head. Loot the Ripped Missive as well: it starts two more quests", 2521, 65.5, 36.3,
            "Commander Haalien")
        A(94490, "Use the Ripped Missive from Commander Haalien (+500)")
        D(94489) D(94488) N(94490, 94491)
        S(322.3, "Valanaar")
        D(94491)
        fill(326)
    end
    return stops
end
