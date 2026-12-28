-- The Onyxia attunement: ends with the Drakefire Amulet.
-- S(order, title, tip, shared title): guides with the X-AttunePath-Shared toc line keep one timetable, so stops with
-- the same order are the same trip and AttunePath shows them as one. The numbers differ per faction up to 330.
-- Step fields: see README.md in the core folder.
local _, ns = ...

function ns.BuildRoute(faction)
    local horde = faction == "Horde"
    local stops, stop = {}, nil
    local function S(order, title, tip, shared)
        stop = { order = order, title = title, tip = tip, shared = shared, steps = {} }
        stops[#stops + 1] = stop
    end
    local function O(at, text, s)
        s.c, s.at, s.text, s.late = "ony", at, text, 1
        stop.steps[#stop.steps + 1] = s
    end

    if horde then
        S(50, "Kargath")
        O("goretooth", "Warlord Goretooth: do Blood and Thunder if offered, then accept Warlord's Command",
            { a = 4903 })
        S(60, "Lower Blackrock Spire: documents", nil, "Burning Steppes and Lower Blackrock Spire")
        O("brm", "LBRS: kill Omokk, Voone and Wyrmthalak, and loot the Important Blackrock Documents (on the floor by "
            .. "Omokk, Voone, Wyrmthalak or Urok's tribute pile)", { o = 4903 })
        S(70, "Kargath: turn in")
        O("goretooth", "Turn in Warlord's Command, accept Eitrigg's Wisdom", { t = 4903, a = 4941 })
        S(80, "Orgrimmar: Thrall")
        O("eitrigg", "Speak with Eitrigg", { o = 4941 })
        O("thrall", "Turn in to Thrall, accept For The Horde!", { t = 4941, a = 4974 })
        S(130, "Upper Blackrock Spire: Rend", "Someone in the group needs a Seal of Ascension.")
        O("brm", "Kill Warchief Rend Blackhand and loot his head", { o = 4974 })
        S(140, "Orgrimmar: Thrall again")
        O("thrall", "Turn in the head, accept What the Wind Carries", { t = 4974, a = 6566 })
        O("thrall", "Listen to Thrall, turn in, accept The Champion of the Horde", { t = 6566, a = 6567 })
        S(150, "Desolace: Rexxar", "Rexxar walks from the Stonetalon border south to the Twin Colossals in Feralas. "
            .. "Start at the Colossals and ride north so you cannot miss him.")
        O("rexxar", "Find Rexxar: turn in, accept The Testament of Rexxar", { t = 6567, a = 6568 })
        S(170, "Western Plaguelands: Myranda")
        O("myranda", "Turn in the Testament, accept Oculus Illusions", { t = 6568, a = 6569 })
        S(180, "Upper Blackrock Spire: dragon eyes", nil, "Burning Steppes and Upper Blackrock Spire")
        O("brm", "UBRS: 20 Black Dragonspawn Eyes from the black dragonkin", { o = 6569 })
        S(190, "Western Plaguelands: Myranda again")
        O("myranda", "Turn in the eyes, accept Emberstrife", { t = 6569, a = 6570 })
        S(200, "Dustwallow Marsh: Emberstrife", "Use the Amulet of Draconic Subversion inside the den before you talk to him.")
        O("ember", "Turn in to Emberstrife, accept The Test of Skulls, Chronalis", { t = 6570, a = 6584 })
        O("ember", "Accept The Test of Skulls, Scryer", { a = 6582 })
        O("ember", "Accept The Test of Skulls, Somnus", { a = 6583 })
        S(210, "Tanaris: Chronalis", "Group up for the dragon.", "Tanaris: Mux and Chronalis")
        O("chronalis", "Kill Chronalis outside the Caverns of Time", { o = 6584 })
        S(220, "Winterspring: Scryer")
        O("mazthoril", "Kill Scryer, deep in the Mazthoril cave (near 53, 56)", { o = 6582 })
        S(240, "Swamp of Sorrows: Somnus")
        O("somnus", "Kill Somnus, who roams the southeast", { o = 6583 })
        S(260, "Dustwallow Marsh: three skulls")
        O("ember", "Turn in Chronalis' skull", { t = 6584 })
        O("ember", "Turn in Scryer's skull", { t = 6582 })
        O("ember", "Turn in Somnus' skull, accept The Test of Skulls, Axtroz", { t = 6583, a = 6585 })
        S(280, "Wetlands: Axtroz")
        O("axtroz", "Kill Axtroz on the road to Grim Batol", { o = 6585 })
        S(320, "Dustwallow Marsh and Desolace")
        O("ember", "Turn in Axtroz' skull, accept Ascension...", { t = 6585, a = 6601 })
        O("rexxar", "Find Rexxar: turn in, accept Blood of the Black Dragon Champion", { t = 6601, a = 6602 })
        S(340, "Upper Blackrock Spire: Drakkisath", "Someone in the group needs a Seal of Ascension.",
            "Three Kings of Flame and Drakkisath")
        O("brm", "UBRS: kill General Drakkisath, loot the Blood", { o = 6602 })
        S(350, "Desolace: ONYXIA ATTUNED")
        O("rexxar", "Find Rexxar: turn in the Blood for the Drakefire Amulet", { t = 6602 })
    else
        S(20, "Burning Steppes: Dragonkin Menace", "Bring a friend or two: most of the dragonkin are elite.")
        O("helendis", "Accept Dragonkin Menace", { a = 4182 })
        O("dragonkin", "Kill 15 Broodlings, 10 Dragonspawn, 4 Wyrmkin, 1 Drake in the east of the zone", { o = 4182 })
        O("helendis", "Turn in, accept The True Masters", { t = 4182, a = 4183 })
        S(30, "Lakeshire, Stormwind, Lakeshire", "Pure travel: fly every leg.")
        O("solomon", "Turn in to Solomon, accept the next part", { t = 4183, a = 4184 })
        O("bolvar", "Turn in to Bolvar, accept the next part", { t = 4184, a = 4185 })
        O("katrana", "Speak with Lady Katrana Prestor beside him", { o = 4185 })
        O("bolvar", "Turn in to Bolvar, accept the next part", { t = 4185, a = 4186 })
        O("solomon", "Turn in to Solomon, accept the next part", { t = 4186, a = 4223 })
        S(40, "Burning Steppes: Ragged John")
        O("maxwell", "Turn in to Marshal Maxwell, accept the next part", { t = 4223, a = 4224 })
        O("john", "Speak with Ragged John in his cave", { o = 4224 })
        O("maxwell", "Turn in to Maxwell, accept Marshal Windsor", { t = 4224, a = 4241 })
        S(50, "Blackrock Depths: quick visit", "Only run to the Detention Block, to the right soon after the entrance. "
            .. "Do not clear the dungeon: you come back for the bosses.")
        O("brm", "Find Marshal Windsor in his cell: turn in, accept Abandoned Hope", { t = 4241, a = 4242 })
        O("maxwell", "Turn in to Maxwell. This unlocks the note drop", { t = 4242 })
        O("brm", "Kill Quarry Slaves outside the dungeon (soloable) until A Crumpled Up Note drops, then right-click it",
            { a = 4264 })
        S(90, "Blackrock Depths: the jail break", "Everyone in the group should be on A Crumpled Up Note, so the whole "
            .. "group can do the escort once.", "Burning Steppes and Blackrock Depths")
        O("brm", "Windsor's cell: turn in the note, accept A Shred of Hope", { t = 4264, a = 4282 })
        O("brm", "Kill General Angerforge and Golem Lord Argelmach, loot Windsor's information from each", { o = 4282 })
        O("brm", "Back at the cell: turn in, accept Jail Break! once the whole group is ready", { t = 4282, a = 4322 })
        O("brm", "Escort Windsor out alive", { o = 4322 })
        O("maxwell", "Turn in to Maxwell, accept Stormwind Rendezvous", { t = 4322, a = 6402 })
        S(100, "Stormwind: The Great Masquerade")
        O("rowe", "Talk to Squire Rowe to call Windsor. Turn in, accept The Great Masquerade",
            { t = 6402, a = { 6403, 99435 } })
        O("bolvar", "Follow Windsor to the Keep. In the fight, let the guards do the work but tag the dragonkin",
            { o = { 6403, 99435 } })
        O("bolvar", "Turn in to Bolvar, accept The Dragon's Eye", { t = { 6403, 99435 }, a = 6501 })
        S(130, "Winterspring: Haleh", "Winterspring stealth potions (repeatable quest in Everlook) get you through "
            .. "the elite cave quickly.", "Winterspring: ectoplasm, rod and Haleh")
        O("mazthoril", "Run through Mazthoril to the floor rune at 52.8, 55.8. It teleports you to Haleh: turn in, "
            .. "accept Drakefire Amulet", { t = 6501, a = 6502 })
        S(160, "Upper Blackrock Spire: Drakkisath", "Someone in the group needs a Seal of Ascension.",
            "Burning Steppes and Upper Blackrock Spire")
        O("brm", "UBRS: kill General Drakkisath, loot the Blood of the Black Dragon Champion", { o = 6502 })
        S(180, "Winterspring: ONYXIA ATTUNED")
        O("mazthoril", "Back to Haleh through the rune: turn in for the Drakefire Amulet", { t = 6502 })
    end
    return stops
end
