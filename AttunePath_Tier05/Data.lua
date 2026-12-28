-- Static data: places, class quest variants, Tier 0 pieces, materials.
-- Quest IDs are the Forever (1.60.1) ones; several differ from Classic Era.
local _, ns = ...
setmetatable(ns, { __index = AttunePath }) -- the core's helpers (ns.QuestDone, ns.Count, ...)

-- key = { uiMapID, x, y, name }. No x/y means "anywhere in the zone".
ns.places = {
    deliana   = { 1455, 43.6, 52.7, "Deliana, Ironforge" },
    mokvar    = { 1454, 35.0, 38.3, "Mokvar, Orgrimmar" },
    brm       = { 1428, 29.4, 38.3, "Blackrock Mountain entrance" },
    bodley    = { 1415, 48.9, 63.9, "Bodley, outside Blackrock Spire" },
    steppes   = { 1428, nil, nil, "Burning Steppes" },
    bokk      = { 1428, 36.8, 56.8, "Magma Lord Bokk, Burning Steppes" },
    asharell  = { 1428, 72.9, 67.6, "Executor Asharell, Burning Steppes" },
    mux       = { 1446, 52.5, 27.2, "Mux Manascrambler, Gadgetzan" },
    frostsaber= { 1452, 54.9, 13.5, "Frostsabers, north Winterspring" },
    keltheril = { 1452, 52.0, 44.0, "Lake Kel'Theril, Winterspring" },
    viel      = { 1452, 58.8, 78.4, "Vi'el, Darkwhisper Gorge" },
    frostmaul = { 1452, 62.0, 69.0, "Frostwhisper Gorge, Winterspring" },
    silithus  = { 1451, nil, nil, "Silithus" },
    southwind = { 1451, 62.7, 52.5, "Southwind Village, Silithus" },
    regal     = { 1451, 61.0, 78.8, "Hive'Regal, Silithus" },
    corin     = { 1423, 52.5, 58.0, "Corin's Crossing, Eastern Plaguelands" },
    lighthope = { 1423, 71.8, 50.3, "Miranda Breechlock, Light's Hope Chapel" },
    duke     = { 1423, 71.6, 50.1, "Duke Nicholas Zverenhoff, Light's Hope Chapel" },
    betina   = { 1423, 71.7, 49.9, "Betina Bigglezink, Light's Hope Chapel" },
    leonid   = { 1423, 71.9, 48.3, "Leonid Barthalomew, Light's Hope Chapel" },
    gregor   = { 1452, 61.4, 39.0, "Gregor Greystone, Everlook" },
    anthion   = { 1423, 26.1, 11.3, "Anthion Harmon, Stratholme main gate" },
    tyr       = { 1423, 76.0, 72.0, "Tyr's Hand, Eastern Plaguelands" },
    diremaul  = { 1444, 59.2, 45.1, "Dire Maul, Feralas" },
    scholo    = { 1422, 69.7, 73.2, "Scholomance, Western Plaguelands" },
    purgation = { 1424, 15.6, 79.5, "Purgation Isle, Hillsbrad" },
    alcaz     = { 1445, 75.6, 18.0, "Alcaz Island, Dustwallow Marsh" },
}

-- Turn-in quests that differ by class: bracers, belt+gloves, boots+legs+shoulders, helm+chest.
ns.classQuests = {
    Alliance = {
        DRUID   = { 84147, 84163, 84179, 84195 }, HUNTER  = { 84148, 84164, 84180, 84196 },
        MAGE    = { 84149, 84165, 84181, 84197 }, PALADIN = { 84150, 84166, 84182, 84198 },
        PRIEST  = { 84151, 84167, 84183, 84199 }, ROGUE   = { 84152, 84168, 84184, 84200 },
        WARLOCK = { 84153, 84169, 84185, 84201 }, WARRIOR = { 84154, 84170, 84186, 84202 },
        SHAMAN  = { 97447, 97448, 97449, 97450 },
    },
    Horde = {
        DRUID   = { 84155, 84171, 84187, 84203 }, HUNTER  = { 84156, 84172, 84188, 84204 },
        MAGE    = { 84157, 84173, 84189, 84205 }, PRIEST  = { 84158, 84174, 84190, 84206 },
        ROGUE   = { 84159, 84175, 84191, 84207 }, SHAMAN  = { 84160, 84176, 84192, 84208 },
        WARLOCK = { 84161, 84177, 84193, 84209 }, WARRIOR = { 84162, 84178, 84194, 84210 },
        PALADIN = { 97411, 97412, 97413, 97414 },
    },
}

-- Stage 4 relics and the boss each one leads to.
-- first/second are the relic quests, left/right the matching boss quests.
ns.relics = {
    mor = { item = 22226, relic = "Druidical Remains", place = "regal", source = "elite silithids in Hive'Regal",
        boss = "Mor Grayhoof", room = "War Master Voone's room, Lower Blackrock Spire", bossPlace = "brm",
        first = 8962, left = 8966, second = 8986, right = 8989 },
    isalien = { item = 22227, relic = "Starbreeze Village Relic", place = "frostmaul", source = "Frostmaul Giants",
        boss = "Isalien", room = "Alzzin the Wildshaper's room, Dire Maul East", bossPlace = "diremaul",
        first = 8963, left = 8967, second = 8985, right = 8990 },
    jarien = { item = 22228, relic = "Brilliant Sword of Zealotry", place = "tyr", source = "Scarlet Praetorians",
        boss = "Jarien and Sothos", room = "Balnazzar's room, Stratholme (Living)", bossPlace = "anthion",
        first = 8964, left = 8968, second = 8987, right = 8991 },
    kormok = { item = 22229, relic = "Soul Ashes of the Banished", place = "purgation", source = "the ghosts",
        boss = "Kormok", room = "Ras Frostwhisper's room, Scholomance", bossPlace = "scholo",
        first = 8965, left = 8969, second = 8988, right = 8992 },
}
ns.classRelics = {
    DRUID = { "isalien", "mor" }, HUNTER = { "jarien", "kormok" }, MAGE = { "mor", "jarien" },
    PALADIN = { "kormok", "mor" }, PRIEST = { "kormok", "jarien" }, ROGUE = { "jarien", "isalien" },
    SHAMAN = { "kormok", "mor" }, WARLOCK = { "isalien", "kormok" }, WARRIOR = { "mor", "isalien" },
}

local GANDLING, BARON, DRAKK = "Darkmaster Gandling, Scholomance", "Baron Rivendare, Stratholme (Undead)",
    "General Drakkisath, UBRS"
local BOE = "BoE: Auction House"
local function set(...) -- wrist, waist, hands, feet, legs, shoulders, head, chest; then the three sources that vary
    local a = { ... }
    local hands = a[9] and (BOE .. ", or " .. a[9]) or BOE
    return {
        { "Wrist", a[1], BOE, 1 }, { "Waist", a[2], BOE, 2 }, { "Hands", a[3], hands, 2 },
        { "Feet", a[4], a[10], 3 }, { "Legs", a[5], BARON, 3 }, { "Shoulders", a[6], a[11], 3 },
        { "Head", a[7], GANDLING, 4 }, { "Chest", a[8], DRAKK, 4 },
    }
end
ns.tier0 = {
    DRUID = set(16714, 16716, 16717, 16715, 16719, 16718, 16720, 16706, "The Unforgiven, Stratholme (Living)",
        "Mother Smolderweb, LBRS", "Gizrul the Slavener, LBRS"),
    HUNTER = set(16681, 16680, 16676, 16675, 16678, 16679, 16677, 16674, "War Master Voone, LBRS",
        "Nerub'enkan, Stratholme (Undead)", "Overlord Wyrmthalak, LBRS"),
    MAGE = set(16683, 16685, 16684, 16682, 16687, 16689, 16686, 16688, nil,
        "Hearthsinger Forresten, Stratholme (Living)", "Ras Frostwhisper, Scholomance"),
    PALADIN = set(16722, 16723, 16724, 16725, 16728, 16729, 16727, 16726, "Timmy the Cruel, Stratholme (Living)",
        "Balnazzar, Stratholme (Living)", "The Beast, UBRS"),
    PRIEST = set(16697, 16696, 16692, 16691, 16694, 16695, 16693, 16690, "Archivist Galford, Stratholme (Living)",
        "Maleki the Pallid, Stratholme (Undead)", "Solakar Flamewreath, UBRS"),
    ROGUE = set(16710, 16713, 16712, 16711, 16709, 16708, 16707, 16721, "Shadow Hunter Vosh'gajin, LBRS",
        "Rattlegore, Scholomance", "Cannon Master Willey, Stratholme (Living)"),
    SHAMAN = set(16671, 16673, 16672, 16670, 16668, 16669, 16667, 16666, "Pyroguard Emberseer, UBRS",
        "Highlord Omokk, LBRS", "Gyth, UBRS"),
    WARLOCK = set(16703, 16702, 16705, 16704, 16699, 16701, 16698, 16700, nil,
        "Baroness Anastari, Stratholme (Undead)", "Jandice Barov, Scholomance"),
    WARRIOR = set(16735, 16736, 16737, 16734, 16732, 16733, 16731, 16730, "Ramstein the Gorger, Stratholme (Undead)",
        "Kirtonos the Herald, Scholomance", "Warchief Rend Blackhand, UBRS"),
}

-- { itemID, amount, fallback name, quest that consumes it, note }
ns.materials = {
    { 16006, 1, "Delicate Arcanite Converter", 8921, "Stage 2, Mux. Needs Arcanite (cooldown): buy early" },
    { 16203, 4, "Greater Eternal Essence", 8921, "Stage 2, Mux" },
    { 13423, 10, "Stonescale Oil", 8921, "Stage 2, Mux" },
    { 11371, 3, "Dark Iron Bar", 8947, "Stage 3, Anthion" },
    { 12810, 20, "Enchanted Leather", 8947, "Stage 3, Anthion" },
    { 14342, 3, "Mooncloth", 8947, "Stage 3, Anthion. Cooldown item: buy early" },
    { 15407, 4, "Cured Rugged Hide", 8947, "Stage 3, Anthion. Cooldown item: buy early" },
    { 20520, 4, "Dark Rune", 8950, "Stage 3, Falrin" },
    { 14344, 8, "Large Brilliant Shard", 8950, "Stage 3, Falrin" },
    { 13512, 1, "Flask of Supreme Power", 8994, "Stage 4, Bodley" },
}

-- English names, for as long as the game has not loaded an item's own name yet.
for id, name in pairs({
    [16666] = "Vest of Elements",
    [16667] = "Coif of Elements",
    [16668] = "Kilt of Elements",
    [16669] = "Pauldrons of Elements",
    [16670] = "Boots of Elements",
    [16671] = "Bindings of Elements",
    [16672] = "Gauntlets of Elements",
    [16673] = "Cord of Elements",
    [16674] = "Beaststalker's Tunic",
    [16675] = "Beaststalker's Boots",
    [16676] = "Beaststalker's Gloves",
    [16677] = "Beaststalker's Cap",
    [16678] = "Beaststalker's Pants",
    [16679] = "Beaststalker's Mantle",
    [16680] = "Beaststalker's Belt",
    [16681] = "Beaststalker's Bindings",
    [16682] = "Magister's Boots",
    [16683] = "Magister's Bindings",
    [16684] = "Magister's Gloves",
    [16685] = "Magister's Belt",
    [16686] = "Magister's Crown",
    [16687] = "Magister's Leggings",
    [16688] = "Magister's Robes",
    [16689] = "Magister's Mantle",
    [16690] = "Devout Robe",
    [16691] = "Devout Sandals",
    [16692] = "Devout Gloves",
    [16693] = "Devout Crown",
    [16694] = "Devout Skirt",
    [16695] = "Devout Mantle",
    [16696] = "Devout Belt",
    [16697] = "Devout Bracers",
    [16698] = "Dreadmist Mask",
    [16699] = "Dreadmist Leggings",
    [16700] = "Dreadmist Robe",
    [16701] = "Dreadmist Mantle",
    [16702] = "Dreadmist Belt",
    [16703] = "Dreadmist Bracers",
    [16704] = "Dreadmist Sandals",
    [16705] = "Dreadmist Wraps",
    [16706] = "Wildheart Vest",
    [16707] = "Shadowcraft Cap",
    [16708] = "Shadowcraft Spaulders",
    [16709] = "Shadowcraft Pants",
    [16710] = "Shadowcraft Bracers",
    [16711] = "Shadowcraft Boots",
    [16712] = "Shadowcraft Gloves",
    [16713] = "Shadowcraft Belt",
    [16714] = "Wildheart Bracers",
    [16715] = "Wildheart Boots",
    [16716] = "Wildheart Belt",
    [16717] = "Wildheart Gloves",
    [16718] = "Wildheart Spaulders",
    [16719] = "Wildheart Kilt",
    [16720] = "Wildheart Cowl",
    [16721] = "Shadowcraft Tunic",
    [16722] = "Lightforge Bracers",
    [16723] = "Lightforge Belt",
    [16724] = "Lightforge Gauntlets",
    [16725] = "Lightforge Boots",
    [16726] = "Lightforge Breastplate",
    [16727] = "Lightforge Helm",
    [16728] = "Lightforge Legplates",
    [16729] = "Lightforge Spaulders",
    [16730] = "Breastplate of Valor",
    [16731] = "Helm of Valor",
    [16732] = "Legplates of Valor",
    [16733] = "Spaulders of Valor",
    [16734] = "Boots of Valor",
    [16735] = "Bracers of Valor",
    [16736] = "Belt of Valor",
    [16737] = "Gauntlets of Valor",
}) do ns.names[id] = name end

ns.honored = { 529, 9000, "Honored with the Argent Dawn" }
