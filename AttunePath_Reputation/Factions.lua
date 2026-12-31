-- The factions: why you would want them, the ways to earn reputation once the quests are done, and what they sell.
-- Amounts are base values, before racial and Legacy bonuses. `sure = false` marks what the sources do not agree on.
local _, ns = ...
setmetatable(ns, { __index = AttunePath }) -- the core's helpers

local NEUTRAL, FRIENDLY, HONORED, REVERED, EXALTED = 0, 3000, 9000, 21000, 42000

-- fill = { from, up to, each, unit, text, place, remark }: from and up to are standings, each = reputation per unit.
-- hand = the repeatable hand-ins: { item, name, amount, reputation, place, note, from, up to, quest that opens it }
-- sells = { standing, { item, name }, ... } or { standing, "text" }
-- side = only for that side, max = the highest standing you can reach, writs = has Craftsman's Writs (Writs.lua)
-- The supply factions, one for each side: the same quests, writs and wares at another camp.
local function supply(id, name, side, who)
    return {
        id = id, name = name, level = 10, best = HONORED, side = side, writs = true,
        why = "For crafters: more than 300 recipes, bought with Merchant's Favor. Honored opens the best of them, and three quests "
            .. "take you all the way there.",
        skip = "Nothing in these guides needs it. Crates pay Favor to spend, but no reputation.",
        fill = {
            { NEUTRAL, EXALTED, 225, "writ", "Deliver Craftsman's Writs. Ways to earn lists who takes which, best stops first", who },
        },
        hand = {
            { 262917, "Notarized Shipping Container", 1, 50, who, "An empty Waylaid Crate plus a Forged Delivery Receipt: 15 Favor from "
                .. "the Uncertified Scribe in the camp", FRIENDLY, EXALTED },
        },
        tips = {
            "Shipping Label, You're Hired! and Special Deliveries are worth 9,000 together: Neutral to Honored with 4 crates and 3 writs.",
            "Search the Auction House for Waylaid and Writ. A crate takes one bundle from its list, not all of them, and herb and ore "
                .. "crates are the cheapest to fill.",
            "You do not need the profession for a writ: buy the item. Do not wear it, and do not buy it back from a vendor, or it does "
                .. "not count.",
            "Each writ counts once per character: 175 for a Journeyman's, 225 for an Expert's, 300 for an Artisan's.",
            "Beyond Honored, collect the writs for one stop first and make one trip.",
            "Not certain: the game's data lists 100 less per writ than players report. The guide uses the players' numbers.",
        },
        sells = {
            { FRIENDLY, { 262902, "Forged Delivery Receipt" }, "Most mid-level recipes, 60 to 120 Favor" },
            { HONORED, "The top recipes of every profession, 90 to 360 Favor", { 270888, "Advertising License Application" } },
            { REVERED, "Packmule Treat, a pet, 1,500 Favor" },
            { EXALTED, "Reins of the Pack Kodo, 6,000 Favor, and the faction's tabard, 200 Favor" },
        },
    }
end
ns.factions = {
    {
        id = 529, name = "Argent Dawn", level = 50, best = HONORED,
        why = "Honored sells the Hallowed Brazier (120g), which the Tier 0.5 set needs. Revered sells the resistance shoulder "
            .. "enchants.",
        skip = "Not doing the Tier 0.5 set? Then nothing in these guides needs it.",
        fill = {
            { NEUTRAL, REVERED, 900, "run", "Run Stratholme or Scholomance wearing the Argent Dawn Commission, and hand in your "
                .. "Scourgestones", "stratholme", "if each is a full Undead side with Ysida saved" },
            { REVERED, EXALTED, nil, "run", "Kill dungeon bosses in Stratholme and Scholomance, and hand in your Scourgestones",
                "stratholme" },
        },
        hand = {
            { 12843, "Corruptor's Scourgestone", 1, 50, "duke", "dungeon bosses" },
            { 12841, "Invader's Scourgestone", 10, 50, "duke", "dungeon trash" },
            { 12840, "Minion's Scourgestone", 20, 50, "duke", "weaker undead outdoors" },
            { 13920, "Healthy Dragon Scale", 1, 50, "betina", "Scholomance hatchlings, after Plagued Hatchlings" },
            { 12844, "Argent Dawn Valor Token", 1, 25, nil, "use it from your bags" },
        },
        tips = {
            "Wear the Argent Dawn Commission for every undead kill: no trinket, no Scourgestones.",
            "Stratholme Undead side and Scholomance: about 5 per trash kill, 25 per boss, 50 for the Baron and Ras Frostwhisper.",
            "Save Ysida every time: beat the Baron's 45 minutes and freeing her pays +150, also after the quest. A full run gives "
                .. "about 900 to 1,000 that way. The clock beside the tracker starts at the Gauntlet Gate.",
            "Each stone hand-in gives a Valor Token. Use it for another 25; the amounts below count both.",
            "Outdoor undead stop paying long before the dungeons do, so do not grind them.",
            "Want Revered or Exalted? Save your stones until the dungeon trash stops paying. For Honored, hand them in as you go.",
        },
        more = {
            "Dead Man's Plea, the 45-minute Baron run: +400. Part of the Tier 0.5 guide.",
            "Tinkee Steamboil's egg chain in the Burning Steppes, up to Dawn's Gambit: +300. Long, and needs the Rookery in "
                .. "Upper Blackrock Spire.",
        },
        sells = {
            { HONORED, { 22014, "Hallowed Brazier" }, { 13482, "Recipe: Transmute Air to Fire" },
                { 19446, "Formula: Enchant Bracer - Mana Regeneration" } },
            { REVERED, { 18169, "Flame Mantle of the Dawn" }, { 18170, "Frost Mantle of the Dawn" },
                { 18173, "Shadow Mantle of the Dawn" }, { 19447, "Formula: Enchant Bracer - Healing" } },
            { EXALTED, { 18182, "Chromatic Mantle of the Dawn" } },
        },
    },
    {
        id = 2819, name = "The Watchers", level = 60, best = HONORED,
        why = "Honored sells the Intricate Filigree (200g) for the Brooch of the Wardens, which opens the last three bosses of "
            .. "the Barrow Deeps.",
        skip = "The first five bosses need nothing, and only the raid gives this reputation.",
        fill = {
            { NEUTRAL, FRIENDLY, 20, "trash kill", "Clear Barrow Deeps trash before you kill bosses: trash stops paying at Friendly",
                "barrow" },
            { FRIENDLY, EXALTED, 700, "boss", "Kill Barrow Deeps bosses, 700 each. Weekly lockout", "barrow" },
        },
        hand = {},
        tips = {
            "Do trash first. It pays about 20 each and stops at Friendly, while bosses always pay 700.",
            "The Unsullied Owl Statuette can drop in the raid. Take it to Thera Duskwhisper once: +1500.",
            "Five bosses are open without the Brooch, so a clear is worth about 3,500 after Friendly.",
        },
        sells = {
            { FRIENDLY, "Rings from Nelanna Keeneye in Winterspring, better ones at every standing" },
            { HONORED, { 277153, "Intricate Filigree" } },
        },
    },
    {
        id = 2765, name = "Guardians of Hyjal", level = 54, best = FRIENDLY,
        why = "Friendly opens the raid flask and first Tier 1 recipes for crafters. Revered sells the Rousing Seed Pod (10g).",
        skip = "Hyjal Summit itself needs no reputation. If you raid there, this comes by itself.",
        fill = {
            { NEUTRAL, FRIENDLY, 25, "trash kill", "Clear Hyjal Summit trash before you kill bosses: trash seems to stop paying at "
                .. "Friendly", "summit" },
            { FRIENDLY, EXALTED, 250, "boss", "Kill Hyjal Summit bosses, 250 each. Weekly lockout", "summit" },
        },
        hand = {},
        tips = {
            "The Mount Hyjal quest chain is solo and is worth 650. Three quests inside the raid add 600.",
            "Trash pays 10 to 50 each until Friendly. The 13 bosses pay 250 each, about 3,250 for a full clear.",
        },
        sells = {
            { FRIENDLY, "Raid flask recipes and the first Tier 1 patterns, from Aisarra Nightmeadow" },
            { REVERED, "Rousing Seed Pod, 10g, from Rhylin Stonethorn" },
            { EXALTED, "Guardians of Hyjal tabard, 25g" },
        },
    },
    {
        id = 576, name = "Timbermaw Hold", level = 45, best = REVERED,
        why = "Recipes: Enchant Weapon - Agility at Honored, Timbermaw armor at Honored and Revered. Safe passage through the "
            .. "tunnel to Winterspring from Unfriendly.",
        skip = "No attunement or raid needs it. For one enchant, an enchanter who already knows it is quicker.",
        fill = {
            { -42000, REVERED, 5, "furbolg kill", "Kill Deadwood furbolgs beside Timbermaw Hold (5 each) and hand in their feathers",
                "deadwood", "fewer with the feathers" },
            { REVERED, EXALTED, 20, "Legashi Horn", "Collect Severed Legashi Horns in Azshara and hand them to Ekkal, 100 for 5",
                "legashi" },
        },
        hand = {
            { 21377, "Deadwood Headdress Feather", 5, 50, "nafien", "Deadwood furbolgs, Felwood" },
            { 21383, "Winterfall Spirit Beads", 5, 50, "salfa", "Winterfall furbolgs, Winterspring" },
            { 273050, "Blackmaw Pouch", 5, 100, "ekkal", "Blackmaw Hold, or the Auction House" },
        },
        tips = {
            "Never kill a Timbermaw furbolg: you lose reputation.",
            "Deadwood and Winterfall furbolgs pay 5 each until Revered, and their feathers and beads pay to Exalted.",
            "Horns and pouches pay double: 100 for 5. Horn kills pay nothing themselves, so they are best from Revered on.",
            "Blackmaw Pouches can be sold. If they are cheap on the Auction House, buying them is the fastest way of all.",
            "Not certain: some sites say you start at Unfriendly, others at Hated. The guide goes by what your character shows.",
        },
        sells = {
            { FRIENDLY, { 13484, "Recipe: Transmute Earth to Water" }, { 22392, "Formula: Enchant 2H Weapon - Agility" } },
            { HONORED, { 19445, "Formula: Enchant Weapon - Agility" }, { 16768, "Furbolg Medicine Pouch" },
                { 19202, "Plans: Heavy Timbermaw Belt" }, { 19326, "Pattern: Might of the Timbermaw" } },
            { REVERED, { 19204, "Plans: Heavy Timbermaw Boots" }, { 19327, "Pattern: Timbermaw Brawlers" },
                { 19218, "Pattern: Mantle of the Timbermaw" } },
            { EXALTED, "Defender of the Timbermaw, from a last quest" },
        },
    },
    {
        id = 59, name = "Thorium Brotherhood", level = 45, best = HONORED,
        why = "Dark Iron and fire resistance recipes for blacksmiths, leatherworkers, tailors and enchanters.",
        skip = "Not a crafter? Skip it: nothing in these guides needs it.",
        fill = {
            { NEUTRAL, FRIENDLY, 25, "hand-in", "Collect Incendosaur Scales in the Slag Pit and hand them to Master Smith Burninate",
                "incendosaur" },
            { FRIENDLY, HONORED, 25, "hand-in", "Collect Dark Iron Residue in Blackrock Depths, 4 per hand-in to Master Smith Burninate",
                "brd" },
            { HONORED, EXALTED, 50, "hand-in", "Mine or buy Dark Iron Ore, 10 per hand-in to Lokhtos Darkbargainer", "lokhtos" },
        },
        hand = {
            { 18944, "Incendosaur Scale", 2, 25, "burninate", "Slag Pit. Each hand-in also takes 1 Coal and 4 Iron Bar, 4 "
                .. "Kingsblood or 10 Heavy Leather", NEUTRAL, FRIENDLY },
            { 18945, "Dark Iron Residue", 4, 25, "burninate", "Blackrock Depths", FRIENDLY, HONORED },
            { 11370, "Dark Iron Ore", 10, 50, "lokhtos", "Blackrock Depths veins, or the Auction House", HONORED, EXALTED },
        },
        tips = {
            "The Thorium Point quests come first: they also open the hand-ins at Master Smith Burninate.",
            "This is a long one. Friendly to Honored alone takes 240 hand-ins, or 960 Dark Iron Residue, so buy what you can.",
            "Fiery Core, Lava Core and Core Leather pay more, but they come from Molten Core, which is not open.",
            "Not certain: the game's data suggests Lokhtos takes Dark Iron Ore before Honored. Ask him when you are in "
                .. "Blackrock Depths: 10 ore for 50 beats 4 residue for 25.",
        },
        more = {
            "Blacksmiths with 265 skill: the Imperial Plate quests of Derotain Mudsipper in Gadgetzan are worth 1,150 together.",
        },
        sells = {
            { FRIENDLY, { 19444, "Formula: Enchant Weapon - Strength" }, { 17051, "Plans: Dark Iron Bracers" },
                { 20761, "Recipe: Transmute Elemental Fire" } },
            { HONORED, { 19448, "Formula: Enchant Weapon - Mighty Spirit" }, { 17060, "Plans: Dark Iron Destroyer" },
                { 17059, "Plans: Dark Iron Reaver" }, { 19206, "Plans: Dark Iron Helm" } },
            { REVERED, { 19449, "Formula: Enchant Weapon - Mighty Intellect" }, { 17052, "Plans: Dark Iron Leggings" } },
            { EXALTED, { 19210, "Plans: Ebon Hand" }, { 19211, "Plans: Blackguard" }, { 19212, "Plans: Nightfall" } },
        },
    },
    supply(2586, "Azeroth Commerce Authority", "Alliance", "marcy"),
    supply(2587, "Durotar Supply and Logistics", "Horde", "dokimi"),
    {
        id = 2747, name = "Barkskin Burrow", level = 54, best = HONORED,
        why = "Honored sells the Barkskin Satchel, an 18-slot bag. Revered has level 60 weapons, Exalted the Alchemist's Stone recipe "
            .. "and a trinket.",
        skip = "Got enough bag space? Then nothing in these guides needs it.",
        fill = {
            { -42000, EXALTED, 150, "hand-in", "Kill furbolgs in Deadwood Den and hand their beads to Brerufa, 8 for 150", "den" },
        },
        hand = {
            { 263439, "Deadwood Tribal Beads", 8, 150, "brerufa", "about every second furbolg in Deadwood Den. After Balance Through Strength", nil, nil, 93952 },
        },
        tips = {
            "You start at Hostile, 3,400 below Neutral. The quests carry you past that, to about halfway through Neutral.",
            "Do not hand in every bead: Dala Fairmaw's wares cost beads too. The bag is 15, a weapon 20, the trinket 25.",
            "Farm the south side of Deadwood Den, from 24, 70 to 38, 67. It is thick with furbolgs, and Brerufa is next to it.",
            "The chieftain's camp drops fewer beads, and its furbolgs are tougher. Go there for the quests only.",
            "Beads cannot be traded, so there is nothing to buy. One hand-in takes about 16 kills.",
        },
        sells = {
            { FRIENDLY, { 274415, "Recipe: Sweetpaw Jam" } },
            { HONORED, { 262801, "Barkskin Satchel" }, { 274424, "Formula: Enchant Gloves - Lotus Claw" },
                { 254134, "Pattern: Mooncloth Reagent Bag" } },
            { REVERED, { 274419, "Bear Poking Stick" }, { 274420, "Wisepaw Totem" }, { 274417, "Barkskin Baubles" },
                { 274418, "Burrow Barricade" } },
            { EXALTED, { 13517, "Recipe: Alchemist's Stone" }, { 268873, "Defender of the Barkskin" } },
        },
    },
    {
        id = 2740, name = "Kirin Tor", level = 24, best = FRIENDLY, max = HONORED, side = "Alliance",
        why = "Friendly sells eight Azure recipes, head and shoulders, for blacksmiths, leatherworkers and tailors.",
        skip = "Not a crafter? Skip it. Honored sells nothing, and nothing repeatable goes past it.",
        fill = {
            { NEUTRAL, HONORED - 1, 1000, "run", "Run the City of Dalaran. Its enemies pay until one point short of Honored", "dalaran" },
            { HONORED - 1, HONORED, 150, "hand-in", "Hand 5 Motes of Unstable Magic to Archmage Celindra: the last point needs a hand-in",
                "celindra" },
        },
        hand = {
            { 274964, "Mote of Unstable Magic", 5, 150, "celindra", "enemies of level 50 and up, while the Arcane Censer's buff is on you. "
                .. "After Unstable Magic", NEUTRAL, HONORED, 96603 },
        },
        tips = {
            "A City of Dalaran run pays about 900 to 1,300, more than any quest. At level 60 it is quick.",
            "Only one of the group needs the Dalaran Sewer Key.",
            "Use the Arcane Censer before every dungeon from level 50 on. Its buff lasts 2 hours and ends when you die.",
            "Casters drop motes most often: the Sunken Temple, Blackmaw Hold, Scholomance and Stratholme.",
            "Going for Honored? Keep one quest or mote hand-in for the end, because the dungeon stops one point short.",
            "No flight path goes to Dalaran. Set your hearthstone at its inn while you do this.",
        },
        sells = {
            { FRIENDLY, { 276984, "Plans: Azure Skyforged Helm" }, { 276985, "Plans: Azure Skyforged Pauldrons" },
                { 276986, "Pattern: Azure Gustwoven Hood" }, { 276987, "Pattern: Azure Gustwoven Spaulders" },
                { 276988, "Pattern: Azure Windraveled Cover" }, { 276989, "Pattern: Azure Windraveled Drapes" },
                { 276990, "Pattern: Azure Stormsewn Cowl" }, { 276991, "Pattern: Azure Stormsewn Epaulets" } },
            { EXALTED, { 285327, "Kirin Tor Tabard" } },
        },
    },
    {
        id = 2758, name = "Nightclaw Druids", level = 9, best = REVERED,
        why = "For looks: a squirrel pet at Revered, shoulders and a title at Exalted, and recipes that match the Skyborne armor.",
        skip = "Nothing here makes you stronger. Its quests need an account with the Skyborne.",
        fill = {
            { NEUTRAL, EXALTED, 200, "hand-in", "Kill Al'Aketh cultists at the Shrine of Akir and hand Vayn Moongaze their ears, 5 for 200",
                "akir" },
        },
        hand = {
            { 258771, "Al'Aketh Cultist's Ear", 5, 200, "vayn", "Al'Aketh cultists at the Shrine of Akir and beside the cave. After Mercy "
                .. "Falls on Deaf Ears", nil, nil, 93165 },
        },
        tips = {
            "The quests come first: 5,100 reputation, 2,100 into Friendly. After that it is all ears.",
            "Come back at a high level. The cultists are level 8 to 11, and the hand-in never closes.",
            "The camps at the cave and the Shrine drop an ear about every fifth kill, the southern ones half as often.",
            "The quest text says ten ears, but five are enough.",
            "Getting there: Alliance takes the Skycutter from the north side of Dalaran, Horde the one from Skywatcher Plateau in Mulgore.",
        },
        more = {
            "Skyborne druids: Strength and Mercy and Child of Nature, their level 10 class quests, are worth 100 each.",
        },
        sells = {
            { FRIENDLY, "Cloudy and Azure recipes: wrists, hands, waist and feet, about 10 silver each" },
            { HONORED, "Cloudy and Azure recipes: chest and legs, 13 silver each" },
            { REVERED, { 280347, "Shadowgale Squirrel" } },
            { EXALTED, { 280363, "Nightclaw Mantle" }, "The title: of the Nightclaw" },
        },
    },
}
-- Only the ones your side can earn.
for i = #ns.factions, 1, -1 do
    local side = ns.factions[i].side
    if side and side ~= ns.faction then table.remove(ns.factions, i) end
end
ns.faction_by = {}
for _, f in ipairs(ns.factions) do ns.faction_by[f.id] = f end

ns.places = {
    stratholme = { 1423, 31.0, 17.0, "Stratholme entrance, Eastern Plaguelands" },
    scholomance = { 1422, 69.4, 73.0, "Scholomance entrance, Caer Darrow" },
    duke       = { 1423, 71.6, 50.1, "Duke Nicholas Zverenhoff, Light's Hope Chapel" },
    betina     = { 1423, 71.7, 49.9, "Betina Bigglezink, Light's Hope Chapel" },
    hold       = { 1423, 72.0, 48.4, "The Argent Hold, Light's Hope Chapel" },
    barrow     = { 1452, 49.7, 47.1, "The Barrow Deeps entrance, Winterspring" },
    thera      = { 1452, 53.0, 40.4, "Thera Duskwhisper, Winterspring" },
    nafien     = { 1448, 64.8, 8.1, "Nafien, northern Felwood" },
    salfa      = { 1452, 27.7, 34.5, "Salfa, Winterspring" },
    ekkal      = { 1447, 42.0, 38.9, "Ekkal, Ruins of Eldarath, Azshara" },
    deadwood   = { 1448, 62.6, 8.0, "Deadwood furbolgs, northern Felwood" },
    legashi    = { 1447, 57.4, 21.6, "Legashi Encampment, Azshara" },
    burninate  = { 1427, 38.8, 28.5, "Master Smith Burninate, Thorium Point" },
    incendosaur = { 1427, 48.5, 26.5, "Incendosaurs, the Slag Pit, Searing Gorge" },
    brd        = { 1428, 29.4, 38.3, "Blackrock Depths, Blackrock Mountain" },
    lokhtos    = { 1428, 29.4, 38.3, "Lokhtos Darkbargainer, Grim Guzzler, Blackrock Depths" },
    marcy      = { 1433, 9.7, 70.9, "Marcy Baker, Three Corners, Redridge Mountains" },
    dokimi     = { 1413, 50.1, 29.4, "Dokimi, west of the Crossroads, the Barrens" },
    brerufa    = { 2482, 20.6, 71.7, "Brerufa, Mount Hyjal" },
    den        = { 2482, 26.0, 73.0, "Deadwood Den, south side, Mount Hyjal" },
    dalaran    = { 1416, 8.5, 59.2, "City of Dalaran, sewer gate on the west wall" },
    celindra   = { 1416, 14.2, 60.0, "Archmage Celindra, Violet Citadel, Dalaran" },
    akir       = { 2521, 65.5, 50.4, "Shrine of Akir, Zephras Isle" },
    vayn       = { 2521, 63.8, 36.0, "Vayn Moongaze, Zephras Isle" },
}
for key, place in pairs(AttunePath.hyjalPlaces) do ns.places[key] = place end
