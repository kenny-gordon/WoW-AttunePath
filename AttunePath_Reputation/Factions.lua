-- The five factions: why you would want them, the ways to earn reputation once the quests are done, and what they sell.
-- Amounts are base values, before racial and Legacy bonuses. `sure = false` marks what the sources do not agree on.
local _, ns = ...
setmetatable(ns, { __index = AttunePath }) -- the core's helpers

local NEUTRAL, FRIENDLY, HONORED, REVERED, EXALTED = 0, 3000, 9000, 21000, 42000

-- fill = { from, up to, each, unit, text, place, remark }: from and up to are standings, each = reputation per unit.
-- hand = the repeatable hand-ins: { item, name, amount, reputation, place, note, from, up to }
-- sells = { standing, { item, name }, ... } or { standing, "text" }
ns.factions = {
    {
        id = 529, name = "Argent Dawn", level = 50, best = HONORED,
        why = "Honored sells the Hallowed Brazier (120g), which the Tier 0.5 set needs. Revered sells the resistance shoulder "
            .. "enchants.",
        skip = "Not doing the Tier 0.5 set? Then nothing in these guides needs it.",
        fill = {
            { NEUTRAL, REVERED, nil, "run", "Run Stratholme or Scholomance wearing the Argent Dawn Commission, and hand in your "
                .. "Scourgestones", "stratholme" },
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
}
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
}
for key, place in pairs(AttunePath.hyjalPlaces) do ns.places[key] = place end
