-- What makes gold, as found in guides from 21 to 28 December 2026. Prices and hotfixes change it, so it is all in one file.
local _, ns = ...
setmetatable(ns, { __index = AttunePath }) -- the core's helpers

ns.places = {
    pix      = { 1434, 28.5, 75.9, "Pix Xizzix, Booty Bay" },
    graphed  = { 2548, 78.2, 51.9, "Mister Graphed, Powderfuse Port, Riverglades" },
    brm      = { 1428, 29.4, 38.3, "Blackrock Mountain entrance" },
    diremaul = { 1444, 59.2, 45.1, "Dire Maul, Feralas" },
    strat    = { 1423, 31.3, 15.7, "Stratholme, Eastern Plaguelands" },
    scholo   = { 1422, 69.7, 73.2, "Scholomance, Western Plaguelands" },
    temple   = { 1435, 69.9, 53.6, "The Sunken Temple, Swamp of Sorrows" },
    blackmaw = { 1447, 38.6, 33.2, "Blackmaw Hold, Azshara" },
    shaper   = { 1449, 48.0, 6.0, "The Shaper's Terrace, Un'Goro Crater" },
    wellA    = { 1453, 35.6, 65.7, "Moonwell in the park, Stormwind" },
    wellH    = { 1440, 60.1, 72.8, "Moonwell, southern Ashenvale" },
    qia      = { 1452, 61.2, 37.2, "Qia, Everlook" },
}

-- The weekly quest comes in four versions, one at a time. { quest, name, { item, name, boss, place } x 3 }
ns.weekly = {
    { 96087, "Plague Records", { { 272023, "Headmaster's Records", "Darkmaster Gandling, Scholomance", "scholo" },
        { 272024, "Grain Shipment Records", "Baron Rivendare, Stratholme undead side", "strat" },
        { 272025, "Dathrohan's Correspondence", "Grand Crusader Dathrohan, Stratholme Scarlet side", "strat" } } },
    { 96088, "Titan Relics", { { 272026, "Ysera's Tear", "Shade of Eranikus, Sunken Temple", "temple" },
        { 272027, "Mark of Xavius", "Varrox Bleakhoof, Blackmaw Hold", "blackmaw" },
        { 272028, "Freya's Sigil", "Nanaya, the Shaper's Terrace", "shaper" } } },
    { 96075, "Blackrock Legal Records", { { 272017, "Nefarian's Remit", "General Drakkisath, Upper Blackrock Spire", "brm" },
        { 272018, "Overseer's License", "Overlord Wyrmthalak, Lower Blackrock Spire", "brm" },
        { 272019, "Bronzebeard Wedding Contract", "Emperor Thaurissan, Blackrock Depths", "brm" } } },
    { 96076, "Ancient Elven Curiosities", { { 272020, "Felvine Seed", "Alzzin the Wildshaper, Dire Maul East", "diremaul" },
        { 272021, "Ancient Memento", "Prince Tortheldrin, Dire Maul West", "diremaul" },
        { 272022, "Earthstone Diamond Pinky Ring", "King Gordok, Dire Maul North", "diremaul" } } },
}

-- { name, zone, place, gold per hour, needs, minimum level, how it was measured, extra }
ns.farms = {
    { "Zul'Mashar trolls", "Eastern Plaguelands", { 1423, 60.6, 13.7 }, "94", nil, 58, "1 hour, before mobs got harder on 1 December",
        "Gear for pulls of 2 or 3." },
    { "Weeping Cave oozes and elementals", "Western Plaguelands", { 1422, 63.9, 36.5 }, "about 100", "Mining", 58,
        "15 hours, 60 to 180 per hour, by a very well geared Paladin", "Pulls of 20 to 25. Expect a lot less in normal gear." },
    { "Toxic Horrors at the green lake", "Felwood", { 1448, 49.8, 24.7 }, "75 to 100", nil, 53, "the player's own estimate, not timed" },
    { "Warpwood Shredders", "Felwood", { 1448, 58.4, 20.4 }, "about 70", nil, 53, "3 hours, about 210 gold of loot",
        "For Living Essence, a 5% drop. Check its price first." },
    { "Fungal Vale and Noxious Glade", "Eastern Plaguelands", { 1423, 34.8, 42.5 }, "67 to 86", "Mining", 58, "two tests",
        "About 40 without Mining. The second camp is at 73, 32." },
    { "Beasts for the buff quests", "Blasted Lands", { 1419 }, "about 75", nil, 50, "average, 50 to 110 per hour" },
    { "Frostmaul giants (elite) and Rich Thorium", "Winterspring", { 1452, 61.9, 68.9 }, "59 to 83", "Mining", 58, "5 hours" },
    { "Frostsabers", "Winterspring", { 1452, 55.5, 13.5 }, "63", "Skinning", 56, "3 hours" },
    { "Legashi satyrs", "Azshara", { 1447, 57.8, 21.5 }, "27 to 63", nil, 52, "2 separate hours", "Felcloth sells to tailors." },
    { "Air elementals during an invasion", "Silithus", { 1451 }, "50", nil, 55, "1 hour", "Only while the invasion is up." },
}
ns.gather = {
    "Mount Hyjal: the most Rich Thorium, and the only zone with Heavy Thorium, Demonsage and Marefoil.",
    "Since 17 December most herb nodes give double. Demonsage, Marefoil and other rare or one-zone herbs do not, so check which herbs still sell.",
    "Mining and Herbalism together in one area keeps nodes coming back while you circle.",
}

-- { item, name, price at Mister Graphed in gold, what it comes from }
ns.scarce = {
    { 249426, "Pitchblende", 45, "Truesilver, Dark Iron and Thorium veins, 3 to 4%" },
    { 249274, "Stranglevine", 45, "Sungrass and every herb above it, 11 to 14%" },
    { 249429, "Pristine Scale", 45, "scaled beasts of level 45 and up, about 1%" },
}
ns.sell = {
    { 12363, "Arcane Crystal" }, { 12360, "Arcanite Bar" }, { 251290, "Legionite Bar" }, { 248819, "Fel Crystal" }, { 14342, "Mooncloth" },
    { 14256, "Felcloth" }, { 15409, "Refined Deeprock Salt" }, { 15407, "Cured Rugged Hide" }, { 13468, "Black Lotus" },
    { 248821, "Demonsage" }, { 248823, "Marefoil" }, { 248815, "Heavy Thorium Ore" }, { 12803, "Living Essence" },
    { 12808, "Essence of Undeath" }, { 7080, "Essence of Water" }, { 7076, "Essence of Earth" },
}

-- { group, spell, name, hours, profession, makes, { { item, amount } }, gold per use on 26 December, note, place }
-- All transmutes share one cooldown, so they are one group.
ns.cooldowns = {
    { "mooncloth", 18560, "Mooncloth", 95, "Tailoring", 14342, { { 14256, 2 } }, 33,
        "Made at a moonwell. The pattern is sold by Qia in Everlook.", "well" },
    { "transmute", 17187, "Transmute: Arcanite", 47, "Alchemy", 12360, { { 12359, 1 }, { 12363, 1 } }, 9 },
    { "transmute", 1317279, "Transmute: Legionite", 47, "Alchemy", 251290, { { 251291, 1 }, { 248819, 1 } }, 8 },
    { "transmute", 17566, "Transmute: Earth to Life", 23, "Alchemy", 12803, { { 7076, 1 } }, 4 },
    { "transmute", 17563, "Transmute: Undeath to Water", 23, "Alchemy", 7080, { { 12808, 1 } }, 3 },
    { "transmute", 17561, "Transmute: Earth to Water", 23, "Alchemy", 7080, { { 7076, 1 } }, 2 },
    { "salt", 19566, "Salt Shaker", 71, "Leatherworking", 15409, { { 8150, 1 } }, 9,
        "One salt and one Rugged Hide cure into two hides, worth a little more than the salt." },
}

ns.dungeonTips = {
    { "With a group", {
        "Bosses in dungeons of level 52 and up give Tarnished Undermine Reals once a day. 5 Reals buy a supply crate worth about 6 gold.",
        "Run the dungeons the weekly quest asks for. Its satchel averages about 17 gold in vendor items: usually 10, rarely 100.",
    } },
    { "Alone at 60", {
        "Zul'Farrak: about 57 to 60 gold an hour in several reports, by selling everything. Sunken Temple, Maraudon and Dire Maul for strong soloers.",
        "You can enter the same dungeon 5 times an hour. If you are faster than that, alternate two.",
        "Time your first hour. If it does not beat an outdoor farm, stop.",
    } },
    { "No longer worth it", {
        "Blackmaw Hold's easy packs: fixed, and Blizzard took the gold back. A farm that looks too good may be a bug.",
        "Shaper's Terrace as a solo Mage, and the solo Rogue tribute run in Dire Maul: players report both stopped working on 21 or 22 December.",
        "Uldaman's Obsidian Sentinel: drops loot again, but it reportedly sells for about half.",
        "Crafting armor to sell to a vendor: prices were cut on 10 November.",
    } },
}

-- English names, for as long as the game has not loaded an item's own name yet.
for id, name in pairs({
    [12359] = "Thorium Bar",
    [12363] = "Arcane Crystal",
    [12808] = "Essence of Undeath",
    [14256] = "Felcloth",
    [248819] = "Fel Crystal",
    [251291] = "Heavy Thorium Bar",
    [7076] = "Essence of Earth",
    [8150] = "Deeprock Salt",
}) do ns.names[id] = name end
