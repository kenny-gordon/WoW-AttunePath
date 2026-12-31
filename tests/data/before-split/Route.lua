-- The attunement guide before it became two guides. Its steps must all still be there.
-- The route: an ordered list of stops, each with ordered steps.
-- Step fields:
--   c   "ony" or "t05"
--   at  place key
--   t   quest to turn in,  a  quest to accept (one step can do both)
--   o   quest whose objectives must be complete
--   i   { itemID, amount }, done once carried, or once quest `q` is complete
--   q   quest that makes this step pointless when complete
-- A quest may be a list of alternatives: any one of them counts.
--   par can be done before the earlier steps of its chain
--   opt helpful but never blocks the route
local _, ns = ...

function ns.BuildRoute(faction, class)
    local horde = faction == "Horde"
    local mine = ns.classQuests[faction] and ns.classQuests[faction][class]
    if not mine then return {} end
    local brac, belt, boots, helm = mine[1], mine[2], mine[3], mine[4]
    local home = horde and "mokvar" or "deliana"
    local boss = horde and "Mokvar" or "Deliana"
    local stops, stop = {}, nil

    local function S(title, tip)
        stop = { title = title, tip = tip, steps = {} }
        stops[#stops + 1] = stop
    end
    local function add(c, at, text, s)
        s.c, s.at, s.text = c, at, text
        stop.steps[#stop.steps + 1] = s
    end
    local function T(...) add("t05", ...) end
    local function O(...) add("ony", ...) end

    -- Pieces used by both factions -----------------------------------------------------------------
    local function ash()
        T("steppes", "Loot 25 Volcanic Ash from the ash piles around the zone", { i = { 22338, 25 }, q = 8921 })
    end
    local function scorched()
        T("southwind", "12 Scorched Ectoplasm: drop the Distiller, kill Tortured Druids and Sentinels beside it",
            { i = { 21937, 12 }, q = 8924 })
    end
    local function frozen()
        T("keltheril", "12 Frozen Ectoplasm: Anguished and Suffering Highborne, beside the Distiller",
            { i = { 21936, 12 }, q = 8924 })
        T("viel", "Buy the Fel Elemental Rod from Vi'el now (40g). Saves a whole trip back",
            { i = { 21939, 1 }, q = 8928, par = true })
        T("gregor", "Rep: accept Duke Nicholas Zverenhoff in Everlook (+50, handed in at your next stop)",
            { a = 6030, par = true, opt = true })
    end
    local function stable()
        T("corin", "12 Stable Ectoplasm: banshees and shades, beside the Distiller", { i = { 21935, 12 }, q = 8924 })
        T("duke", "Rep: turn in Duke Nicholas Zverenhoff (+50)", { t = 6030, par = true, opt = true })
        T("duke", "Rep: get the Argent Dawn Commission and wear it for all undead from now on",
            { a = { 5503, 5401, 5405 }, par = true, opt = true })
        T("duke", "Rep: accept The Archivist (Stratholme, Living side, starts a 750 rep chain)",
            { a = 5251, par = true, opt = true })
        T("betina", "Rep: accept The Flesh Does Not Lie (Stratholme, +100)", { a = 5212, par = true, opt = true })
        T("leonid", "Rep: accept Houses of the Holy (Stratholme, +100)", { a = 5243, par = true, opt = true })
        T("lighthope", "Buy the Hallowed Brazier now if you are Honored (120g). Needed in Stage 4, see the Rep tab",
            { i = { 22014, 1 }, q = 8961, par = true, opt = true })
    end
    local function stratholme()
        S("Stratholme: 45-minute Baron", "Bring 3 Dark Iron Bar, 20 Enchanted Leather, 3 Mooncloth, 4 Cured Rugged "
            .. "Hide so you can hand in everything at the gate in one visit. The Baron also drops your Tier 0 legs. "
            .. "Rep: wear the Commission, and clear the Living side first if you can, so the Baron also counts for "
            .. "Above and Beyond.")
        T("anthion", "Use the Ghost Revealer at the main gate. Turn in to Anthion, accept Dead Man's Plea",
            { t = horde and 8930 or 8929, a = 8945 })
        T("anthion", "Undead side: kill Baron Rivendare within 45 minutes of opening the gate", { o = 8945 })
        T("anthion", "Talk to Ysida in the Baron's room before you leave: turn in, accept Proof of Life",
            { t = 8945, a = 8946 })
        T("anthion", "Anthion: turn in Proof of Life, accept Strange Request", { t = 8946, a = 8947 })
        T("anthion", "Anthion: hand over the leather, cloth, bars and hides, accept Old Friend", { t = 8947, a = 8948 })
    end
    local function diremaul()
        S("Dire Maul: all in one visit", "Order: East (key), North (ogres, library), West (ghosts), library again. "
            .. "Bring 4 Dark Rune and 8 Large Brilliant Shard.")
        T("diremaul", "East: chase Pusillin for the Crescent Key (skip if someone in the group can open the doors)",
            { i = { 18249, 1 }, q = 8950, par = true, opt = true })
        T("diremaul", "Library: turn in to Falrin Treeshaper, accept Falrin's Vendetta", { t = 8948, a = 8949 })
        T("diremaul", "North: 25 Ogre Warbeads (Blackrock Spire ogres drop them too)", { o = 8949 })
        T("diremaul", "Library: turn in Vendetta, accept Instigator's Enchantment", { t = 8949, a = 8950 })
        T("diremaul", "West: Jeering Spectre's Essence from the ghosts", { i = { 22224, 1 }, q = 8950 })
        T("diremaul", "Library: turn in with the runes and shards, accept The Challenge", { t = 8950, a = 9015 })
    end
    local function challenge()
        S("Blackrock Depths: The Challenge", "Full group. Theldren's team ignores threat: plan crowd control. "
            .. "Everyone on the quest should do it in the same run.")
        T("brm", "Ring of Law: place the Banner of Provocation as soon as you enter the arena, beat Theldren's team, "
            .. "loot the Top Piece", { o = 9015 })
    end
    local function parting()
        S("Back to Anthion")
        T("anthion", "Anthion: turn in The Challenge, accept Parting Words", { t = 9015, a = boots })
    end

    if horde then
        S("Orgrimmar: start Tier 0.5", "Buy your Tier 0 bracers (BoE) first. Set your hearthstone here.")
        T(home, "Accept An Earnest Proposition from Mokvar", { a = brac })
        S("Silithus: venom")
        T("silithus", "15 Silithus Venom Samples from scorpids and spiders", { i = { 22381, 15 }, q = brac })
        S("Orgrimmar: bracers")
        T(home, "Hand in bracers, 15 samples and 20g. Tier 0.5 bracers! Accept A Supernatural Device",
            { t = brac, a = 8923 })
        S("Gadgetzan: Mux")
        T("mux", "Turn in the Sealed Venom Container, accept The Ectoplasmic Distiller", { t = 8923, a = 8921 })
        S("Kargath")
        O("goretooth", "Warlord Goretooth: do Blood and Thunder if offered, then accept Warlord's Command",
            { a = 4903 })
        S("Burning Steppes and Lower Blackrock Spire", "One trip for both chains. LBRS also drops several Tier 0 pieces: "
            .. "check the Gear tab.")
        ash()
        O("brm", "LBRS: kill Omokk, Voone and Wyrmthalak, and loot the Important Blackrock Documents (on the floor by "
            .. "Omokk, Voone, Wyrmthalak or Urok's tribute pile)", { o = 4903 })
        S("Kargath: turn in")
        O("goretooth", "Turn in Warlord's Command, accept Eitrigg's Wisdom", { t = 4903, a = 4941 })
        S("Orgrimmar: Thrall")
        O("eitrigg", "Speak with Eitrigg", { o = 4941 })
        O("thrall", "Turn in to Thrall, accept For The Horde!", { t = 4941, a = 4974 })
        S("Gadgetzan: Distiller", "Bring 1 Delicate Arcanite Converter, 4 Greater Eternal Essence, 10 Stonescale Oil, "
            .. "25 Volcanic Ash and 40g.")
        T("mux", "Hand in the materials and 40g, accept Hunting for Ectoplasm", { t = 8921, a = 8924 })
        S("Silithus: ectoplasm", "Each Distiller use burns one Goblin Rocket Fuel. You get 8; carry spares.")
        scorched()
        S("Winterspring: ectoplasm and rod")
        frozen()
        S("Eastern Plaguelands: ectoplasm")
        stable()
        S("Upper Blackrock Spire: Rend", "Someone in the group needs a Seal of Ascension.")
        O("brm", "Kill Warchief Rend Blackhand and loot his head", { o = 4974 })
        S("Orgrimmar: Thrall again")
        O("thrall", "Turn in the head, accept What the Wind Carries", { t = 4974, a = 6566 })
        O("thrall", "Listen to Thrall, turn in, accept The Champion of the Horde", { t = 6566, a = 6567 })
        S("Desolace: Rexxar", "Rexxar walks from the Stonetalon border south to the Twin Colossals in Feralas. "
            .. "Start at the Colossals and ride north so you cannot miss him.")
        O("rexxar", "Find Rexxar: turn in, accept The Testament of Rexxar", { t = 6567, a = 6568 })
        S("Gadgetzan: ectoplasm")
        T("mux", "Turn in all 36 ectoplasm, accept A Portable Power Source", { t = 8924, a = 8925 })
        S("Western Plaguelands: Myranda")
        O("myranda", "Turn in the Testament, accept Oculus Illusions", { t = 6568, a = 6569 })
        S("Burning Steppes and Upper Blackrock Spire")
        T("bokk", "Kill Magma Lord Bokk, loot the Magma Core", { o = 8925 })
        O("brm", "UBRS: 20 Black Dragonspawn Eyes from the black dragonkin", { o = 6569 })
        S("Western Plaguelands: Myranda again")
        O("myranda", "Turn in the eyes, accept Emberstrife", { t = 6569, a = 6570 })
        S("Dustwallow Marsh: Emberstrife", "Use the Amulet of Draconic Subversion inside the den before you talk to him.")
        O("ember", "Turn in to Emberstrife, accept The Test of Skulls, Chronalis", { t = 6570, a = 6584 })
        O("ember", "Accept The Test of Skulls, Scryer", { a = 6582 })
        O("ember", "Accept The Test of Skulls, Somnus", { a = 6583 })
        S("Tanaris: Mux and Chronalis", "Group up for the dragon.")
        T("mux", "Turn in the Magma Core, accept A Shifty Merchant", { t = 8925, a = 8928 })
        T("mux", "Turn in the Fel Elemental Rod straight away, accept Return to Mokvar", { t = 8928, a = 8978 })
        O("chronalis", "Kill Chronalis outside the Caverns of Time", { o = 6584 })
        S("Winterspring: Scryer")
        O("mazthoril", "Kill Scryer, deep in the Mazthoril cave (near 53, 56)", { o = 6582 })
        S("Orgrimmar: belt and gloves")
        T(home, "Turn in the Ghost Revealer quest (keep the item), accept Just Compensation", { t = 8978, a = belt })
        T(home, "Hand in belt and gloves for Tier 0.5, accept In Search of Anthion", { t = belt, a = 8930 })
        S("Swamp of Sorrows: Somnus")
        O("somnus", "Kill Somnus, who roams the southeast", { o = 6583 })
        stratholme()
        S("Dustwallow Marsh: three skulls")
        O("ember", "Turn in Chronalis' skull", { t = 6584 })
        O("ember", "Turn in Scryer's skull", { t = 6582 })
        O("ember", "Turn in Somnus' skull, accept The Test of Skulls, Axtroz", { t = 6583, a = 6585 })
        diremaul()
        S("Wetlands: Axtroz")
        O("axtroz", "Kill Axtroz on the road to Grim Batol", { o = 6585 })
        challenge()
        parting()
        S("Orgrimmar: boots, legs, shoulders")
        T(home, "Hand in boots, legs and shoulders for Tier 0.5, accept Bodley's Unfortunate Fate",
            { t = boots, a = { 8960, 9032 } })
        S("Dustwallow Marsh and Desolace")
        O("ember", "Turn in Axtroz' skull, accept Ascension...", { t = 6585, a = 6601 })
        O("rexxar", "Find Rexxar: turn in, accept Blood of the Black Dragon Champion", { t = 6601, a = 6602 })
    else
        S("Ironforge: start Tier 0.5", "Buy your Tier 0 bracers (BoE) first. Set your hearthstone here.")
        T(home, "Accept An Earnest Proposition from Deliana", { a = brac })
        S("Burning Steppes: Dragonkin Menace", "Bring a friend or two: most of the dragonkin are elite.")
        O("helendis", "Accept Dragonkin Menace", { a = 4182 })
        O("dragonkin", "Kill 15 Broodlings, 10 Dragonspawn, 4 Wyrmkin, 1 Drake in the east of the zone", { o = 4182 })
        O("helendis", "Turn in, accept The True Masters", { t = 4182, a = 4183 })
        S("Lakeshire, Stormwind, Lakeshire", "Pure travel: fly every leg.")
        O("solomon", "Turn in to Solomon, accept the next part", { t = 4183, a = 4184 })
        O("bolvar", "Turn in to Bolvar, accept the next part", { t = 4184, a = 4185 })
        O("katrana", "Speak with Lady Katrana Prestor beside him", { o = 4185 })
        O("bolvar", "Turn in to Bolvar, accept the next part", { t = 4185, a = 4186 })
        O("solomon", "Turn in to Solomon, accept the next part", { t = 4186, a = 4223 })
        S("Burning Steppes: Ragged John")
        O("maxwell", "Turn in to Marshal Maxwell, accept the next part", { t = 4223, a = 4224 })
        O("john", "Speak with Ragged John in his cave", { o = 4224 })
        O("maxwell", "Turn in to Maxwell, accept Marshal Windsor", { t = 4224, a = 4241 })
        S("Blackrock Depths: quick visit", "Only run to the Detention Block, to the right soon after the entrance. "
            .. "Do not clear the dungeon: you come back for the bosses.")
        O("brm", "Find Marshal Windsor in his cell: turn in, accept Abandoned Hope", { t = 4241, a = 4242 })
        O("maxwell", "Turn in to Maxwell. This unlocks the note drop", { t = 4242 })
        O("brm", "Kill Quarry Slaves outside the dungeon (soloable) until A Crumpled Up Note drops, then right-click it",
            { a = 4264 })
        S("Winterspring: blood")
        T("frostsaber", "15 Winterspring Blood Samples from the beasts (frostsabers, bears)",
            { i = { 21928, 15 }, q = brac })
        S("Ironforge: bracers")
        T(home, "Hand in bracers, 15 samples and 20g. Tier 0.5 bracers! Accept A Supernatural Device",
            { t = brac, a = 8922 })
        S("Gadgetzan: Mux")
        T("mux", "Turn in the Sealed Blood Container, accept The Ectoplasmic Distiller", { t = 8922, a = 8921 })
        S("Burning Steppes and Blackrock Depths", "One trip for both chains. Everyone in the group should be on A "
            .. "Crumpled Up Note, so the whole group can do the escort once.")
        ash()
        O("brm", "Windsor's cell: turn in the note, accept A Shred of Hope", { t = 4264, a = 4282 })
        O("brm", "Kill General Angerforge and Golem Lord Argelmach, loot Windsor's information from each", { o = 4282 })
        O("brm", "Back at the cell: turn in, accept Jail Break! once the whole group is ready", { t = 4282, a = 4322 })
        O("brm", "Escort Windsor out alive", { o = 4322 })
        O("maxwell", "Turn in to Maxwell, accept Stormwind Rendezvous", { t = 4322, a = 6402 })
        S("Stormwind: The Great Masquerade")
        O("rowe", "Talk to Squire Rowe to call Windsor. Turn in, accept The Great Masquerade",
            { t = 6402, a = { 6403, 99435 } })
        O("bolvar", "Follow Windsor to the Keep. In the fight, let the guards do the work but tag the dragonkin",
            { o = { 6403, 99435 } })
        O("bolvar", "Turn in to Bolvar, accept The Dragon's Eye", { t = { 6403, 99435 }, a = 6501 })
        S("Gadgetzan: Distiller", "Bring 1 Delicate Arcanite Converter, 4 Greater Eternal Essence, 10 Stonescale Oil, "
            .. "25 Volcanic Ash and 40g.")
        T("mux", "Hand in the materials and 40g, accept Hunting for Ectoplasm", { t = 8921, a = 8924 })
        S("Silithus: ectoplasm", "Each Distiller use burns one Goblin Rocket Fuel. You get 8; carry spares.")
        scorched()
        S("Winterspring: ectoplasm, rod and Haleh", "Winterspring stealth potions (repeatable quest in Everlook) get you "
            .. "through the elite cave quickly.")
        frozen()
        O("mazthoril", "Run through Mazthoril to the floor rune at 52.8, 55.8. It teleports you to Haleh: turn in, "
            .. "accept Drakefire Amulet", { t = 6501, a = 6502 })
        S("Eastern Plaguelands: ectoplasm")
        stable()
        S("Gadgetzan: ectoplasm")
        T("mux", "Turn in all 36 ectoplasm, accept A Portable Power Source", { t = 8924, a = 8925 })
        S("Burning Steppes and Upper Blackrock Spire", "Someone in the group needs a Seal of Ascension. Drakkisath also "
            .. "drops your Tier 0 chest.")
        T("bokk", "Kill Magma Lord Bokk, loot the Magma Core", { o = 8925 })
        O("brm", "UBRS: kill General Drakkisath, loot the Blood of the Black Dragon Champion", { o = 6502 })
        S("Gadgetzan: finish with Mux")
        T("mux", "Turn in the Magma Core, accept A Shifty Merchant", { t = 8925, a = 8928 })
        T("mux", "Turn in the Fel Elemental Rod straight away, accept Return to Deliana", { t = 8928, a = 8977 })
        S("Winterspring: ONYXIA ATTUNED")
        O("mazthoril", "Back to Haleh through the rune: turn in for the Drakefire Amulet", { t = 6502 })
        S("Ironforge: belt and gloves", "Hearth here from Winterspring.")
        T(home, "Turn in the Ghost Revealer quest (keep the item), accept Just Compensation", { t = 8977, a = belt })
        T(home, "Hand in belt and gloves for Tier 0.5, accept In Search of Anthion", { t = belt, a = 8929 })
        stratholme()
        diremaul()
        challenge()
        parting()
        S("Ironforge: boots, legs, shoulders")
        T(home, "Hand in boots, legs and shoulders for Tier 0.5, accept Bodley's Unfortunate Fate",
            { t = boots, a = 8960 })
    end

    -- Stage 4 --------------------------------------------------------------------------------------
    local r1, r2 = ns.relics[ns.classRelics[class][1]], ns.relics[ns.classRelics[class][2]]
    S("Blackrock Mountain: Bodley")
    T("bodley", "Use the Ghost Revealer outside Blackrock Spire. Turn in, accept Three Kings of Flame",
        { t = horde and { 8960, 9032 } or 8960, a = 8961 })
    S("Three Kings of Flame", horde and "One UBRS run covers Emberseer and Drakkisath (attunement blood)."
        or "All three bosses are around Blackrock Mountain, so do them in one evening.")
    T("asharell", "Kill Executor Asharell with a full group: Ash of Asharell", { i = { 279415, 1 }, q = 8961 })
    T("brm", "Blackrock Depths: Lord Incendius drops the Incendicite", { i = { 21987, 1 }, q = 8961 })
    T("brm", "UBRS: Pyroguard Emberseer drops the Ember", { i = { 21988, 1 }, q = 8961 })
    if horde then O("brm", "UBRS: kill General Drakkisath, loot the Blood", { o = 6602 }) end
    T("lighthope", "Hallowed Brazier, if you could not buy it earlier (120g, needs Argent Dawn Honored: see the Rep tab)",
        { i = { 22014, 1 }, q = 8961 })
    T("bodley", "Turn in all four to Bodley, accept Components of Importance", { t = 8961, a = r1.first })
    if horde then
        S("Desolace: ONYXIA ATTUNED")
        O("rexxar", "Find Rexxar: turn in the Blood for the Drakefire Amulet", { t = 6602 })
    end
    S("First relic: " .. r1.relic)
    T(r1.place, r1.relic .. " from " .. r1.source, { i = { r1.item, 1 }, q = r1.first })
    T("bodley", "Turn in to Bodley, accept The Left Piece", { t = r1.first, a = r1.left })
    S("Summon " .. r1.boss)
    T(r1.bossPlace, "Use the Brazier of Beckoning in " .. r1.room .. ". Kill, loot the Left Piece", { o = r1.left })
    T("bodley", "Turn in to Bodley, accept I See Alcaz Island", { t = r1.left, a = 8970 })
    S("Alcaz Island", "Elite naga: bring help. The baskets on the island can hold up to 3 each.")
    T("alcaz", "20 Bloodkelp from naga and baskets", { i = { 22094, 20 }, q = 8970 })
    T("bodley", "Turn in to Bodley, accept More Components", { t = 8970, a = r2.second })
    S("Second relic: " .. r2.relic)
    T(r2.place, r2.relic .. " from " .. r2.source, { i = { r2.item, 1 }, q = r2.second })
    T("bodley", "Turn in to Bodley, accept The Right Piece", { t = r2.second, a = r2.right })
    S("Summon " .. r2.boss)
    T(r2.bossPlace, "Use the Brazier of Beckoning in " .. r2.room .. ". Kill, loot the Right Piece", { o = r2.right })
    T("bodley", "Turn in to Bodley, accept Final Preparations", { t = r2.right, a = 8994 })
    S("Blackrock Spire: bracers")
    T("brm", "40 Blackrock Bracers from the orcs in LBRS and UBRS", { i = { 22138, 40 }, q = 8994 })
    T("bodley", "Turn in with 1 Flask of Supreme Power, accept Mea Culpa, Lord Valthalak", { t = 8994, a = 8995 })
    S("Upper Blackrock Spire: Lord Valthalak", "Drain his mana, spread ranged out, kill adds at once, and save big "
        .. "cooldowns for phase 2.")
    T("brm", "Summon Valthalak in The Beast's room, kill him, then use the Amulet on his corpse", { o = 8995 })
    T("brm", "Turn in to his spirit before you leave, accept Return to Bodley", { t = 8995, a = 8996 })
    T("bodley", "Turn in to Bodley, accept Back to the Beginning", { t = 8996, a = horde and 8998 or 8997 })
    S((horde and "Orgrimmar" or "Ironforge") .. ": TIER 0.5 COMPLETE")
    T(home, "Turn in to " .. boss .. ", accept Saving the Best for Last", { t = horde and 8998 or 8997, a = helm })
    T(home, "Hand in helm and chest", { t = helm })
    return stops
end
