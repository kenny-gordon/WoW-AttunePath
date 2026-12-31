-- Tier 0.5: from the Tier 0 dungeon set to the full upgraded set.
-- S(order, title, tip, shared title): guides with the X-AttunePath-Shared toc line keep one timetable, so stops with
-- the same order are the same trip and AttunePath shows them as one. The numbers differ per faction up to 330.
-- Step fields: see README.md in the core folder.
local _, ns = ...

function ns.BuildRoute(faction, class)
    local horde = faction == "Horde"
    local mine = ns.classQuests[faction] and ns.classQuests[faction][class]
    if not mine then return {} end
    local brac, belt, boots, helm = mine[1], mine[2], mine[3], mine[4]
    local home = horde and "mokvar" or "deliana"
    local boss = horde and "Mokvar" or "Deliana"
    local stops, stop = {}, nil
    local stage = 1 -- which set pieces the steps lead to: 1 bracers, 2 belt and gloves, 3 boots, legs, shoulders, 4 the rest
    -- What the hand-ins take: Tier 0 pieces of a stage, or the materials of a quest.
    local function pieces(stage)
        local list = {}
        for _, g in ipairs(ns.tier0[class]) do if g[4] == stage then list[#list + 1] = { g[2], 1 } end end
        return list
    end
    local function mats(quest)
        local list = {}
        for _, m in ipairs(ns.materials) do if m[4] == quest then list[#list + 1] = { m[1], m[2], m[3] } end end
        return list
    end
    local brazier = { gold = 120, rep = ns.honored }
    local function S(order, title, tip, shared)
        stop = { order = order, title = title, tip = tip, shared = shared, steps = {} }
        stops[#stops + 1] = stop
    end
    local function T(at, text, s)
        s.c, s.at, s.text = "t05", at, text
        s.stage = s.stage or (s.opt and 4) or stage -- the optional ones are for the Brazier
        stop.steps[#stop.steps + 1] = s
    end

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
            { i = { 21939, 1 }, q = 8928, par = true, need = { gold = 40 } })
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
        T("lighthope", "Buy the Hallowed Brazier now if you are Honored (120g). Needed in Stage 4, see the Reputation guide",
            { i = { 22014, 1 }, q = 8961, par = true, opt = true, later = true, need = brazier }) -- needed, but not yet
    end
    local function stratholme(order)
        S(order, "Stratholme: 45-minute Baron", "Bring 3 Dark Iron Bar, 20 Enchanted Leather, 3 Mooncloth, 4 Cured Rugged "
            .. "Hide so you can hand in everything at the gate in one visit. The Baron also drops your Tier 0 legs. "
            .. "Rep: wear the Commission, and clear the Living side first if you can, so the Baron also counts for "
            .. "Above and Beyond.")
        T("anthion", "Use the Ghost Revealer at the main gate. Turn in to Anthion, accept Dead Man's Plea",
            { t = horde and 8930 or 8929, a = 8945, use = 22115, bring = { items = mats(8947) } })
        T("anthion", "Undead side: kill Baron Rivendare within 45 minutes of opening the Gauntlet Gate. The clock is beside the tracker", { o = 8945 })
        T("anthion", "Free Ysida (+150 Argent Dawn), then talk to her before you leave: turn in (+400), accept Proof of Life",
            { t = 8945, a = 8946 })
        T("anthion", "Anthion: turn in Proof of Life, accept Strange Request", { t = 8946, a = 8947 })
        T("anthion", "Anthion: hand over the leather, cloth, bars and hides, accept Old Friend", { t = 8947, a = 8948,
            need = { items = mats(8947) } })
    end
    local function diremaul(order)
        S(order, "Dire Maul: all in one visit", "Order: East (key), North (ogres, library), West (ghosts), library again. "
            .. "Bring 4 Dark Rune and 8 Large Brilliant Shard.")
        T("diremaul", "East: chase Pusillin for the Crescent Key (skip if someone in the group can open the doors)",
            { i = { 18249, 1 }, q = 8950, par = true, opt = true, stage = 3 })
        T("diremaul", "Library: turn in to Falrin Treeshaper, accept Falrin's Vendetta", { t = 8948, a = 8949,
            bring = { items = mats(8950) } })
        T("diremaul", "North: 25 Ogre Warbeads (Blackrock Spire ogres drop them too)", { o = 8949 })
        T("diremaul", "Library: turn in Vendetta, accept Instigator's Enchantment", { t = 8949, a = 8950 })
        T("diremaul", "West: Jeering Spectre's Essence from the ghosts", { i = { 22224, 1 }, q = 8950 })
        T("diremaul", "Library: turn in with the runes and shards, accept The Challenge", { t = 8950, a = 9015,
            need = { items = mats(8950) } })
    end
    local function challenge(order)
        S(order, "Blackrock Depths: The Challenge", "Full group. Theldren's team ignores threat: plan crowd control. "
            .. "Everyone on the quest should do it in the same run.")
        T("brm", "Ring of Law: place the Banner of Provocation as soon as you enter the arena, beat Theldren's team, "
            .. "loot the Top Piece", { o = 9015 })
    end
    local function parting(order)
        S(order, "Back to Anthion")
        T("anthion", "Anthion: turn in The Challenge, accept Parting Words", { t = 9015, a = boots })
    end

    if horde then
        S(10, "Orgrimmar: start Tier 0.5", "Buy your Tier 0 bracers (BoE) first. Set your hearthstone here.")
        T(home, "Accept An Earnest Proposition from Mokvar", { a = brac })
        S(20, "Silithus: venom")
        T("silithus", "15 Silithus Venom Samples from scorpids and spiders", { i = { 22381, 15 }, q = brac })
        S(30, "Orgrimmar: bracers")
        T(home, "Hand in bracers, 15 samples and 20g. Tier 0.5 bracers! Accept A Supernatural Device",
            { t = brac, a = 8923, need = { items = pieces(1), gold = 20 } })
        stage = 2
        S(40, "Gadgetzan: Mux")
        T("mux", "Turn in the Sealed Venom Container, accept The Ectoplasmic Distiller", { t = 8923, a = 8921 })
        S(60, "Burning Steppes: Volcanic Ash", "Lower Blackrock Spire next door drops several Tier 0 pieces: check the "
            .. "Gear tab.")
        ash()
        S(90, "Gadgetzan: Distiller", "Bring 1 Delicate Arcanite Converter, 4 Greater Eternal Essence, 10 Stonescale Oil, "
            .. "25 Volcanic Ash and 40g.")
        T("mux", "Hand in the materials and 40g, accept Hunting for Ectoplasm", { t = 8921, a = 8924,
            need = { items = mats(8921), gold = 40 } })
        S(100, "Silithus: ectoplasm", "Each Distiller use burns one Goblin Rocket Fuel. You get 8; carry spares.")
        scorched()
        S(110, "Winterspring: ectoplasm and rod")
        frozen()
        S(120, "Eastern Plaguelands: ectoplasm")
        stable()
        S(160, "Gadgetzan: ectoplasm")
        T("mux", "Turn in all 36 ectoplasm, accept A Portable Power Source", { t = 8924, a = 8925 })
        S(180, "Burning Steppes: Magma Lord Bokk")
        T("bokk", "Kill Magma Lord Bokk, loot the Magma Core", { o = 8925 })
        S(210, "Gadgetzan: finish with Mux")
        T("mux", "Turn in the Magma Core, accept A Shifty Merchant", { t = 8925, a = 8928 })
        T("mux", "Turn in the Fel Elemental Rod straight away, accept Return to Mokvar", { t = 8928, a = 8978 })
        S(230, "Orgrimmar: belt and gloves")
        T(home, "Turn in the Ghost Revealer quest (keep the item), accept Just Compensation", { t = 8978, a = belt })
        T(home, "Hand in belt and gloves for Tier 0.5, accept In Search of Anthion", { t = belt, a = 8930,
            need = { items = pieces(2) } })
        stage = 3
        stratholme(250)
        diremaul(270)
        challenge(290)
        parting(300)
        S(310, "Orgrimmar: boots, legs, shoulders")
        T(home, "Hand in boots, legs and shoulders for Tier 0.5, accept Bodley's Unfortunate Fate",
            { t = boots, a = { 8960, 9032 }, need = { items = pieces(3) } })
    else
        S(10, "Ironforge: start Tier 0.5", "Buy your Tier 0 bracers (BoE) first. Set your hearthstone here.")
        T(home, "Accept An Earnest Proposition from Deliana", { a = brac })
        S(60, "Winterspring: blood")
        T("frostsaber", "15 Winterspring Blood Samples from the beasts (frostsabers, bears)",
            { i = { 21928, 15 }, q = brac })
        S(70, "Ironforge: bracers")
        T(home, "Hand in bracers, 15 samples and 20g. Tier 0.5 bracers! Accept A Supernatural Device",
            { t = brac, a = 8922, need = { items = pieces(1), gold = 20 } })
        stage = 2
        S(80, "Gadgetzan: Mux")
        T("mux", "Turn in the Sealed Blood Container, accept The Ectoplasmic Distiller", { t = 8922, a = 8921 })
        S(90, "Burning Steppes: Volcanic Ash")
        ash()
        S(110, "Gadgetzan: Distiller", "Bring 1 Delicate Arcanite Converter, 4 Greater Eternal Essence, 10 Stonescale Oil, "
            .. "25 Volcanic Ash and 40g.")
        T("mux", "Hand in the materials and 40g, accept Hunting for Ectoplasm", { t = 8921, a = 8924,
            need = { items = mats(8921), gold = 40 } })
        S(120, "Silithus: ectoplasm", "Each Distiller use burns one Goblin Rocket Fuel. You get 8; carry spares.")
        scorched()
        S(130, "Winterspring: ectoplasm and rod")
        frozen()
        S(140, "Eastern Plaguelands: ectoplasm")
        stable()
        S(150, "Gadgetzan: ectoplasm")
        T("mux", "Turn in all 36 ectoplasm, accept A Portable Power Source", { t = 8924, a = 8925 })
        S(160, "Burning Steppes: Magma Lord Bokk", "General Drakkisath in Upper Blackrock Spire next door drops your "
            .. "Tier 0 chest.")
        T("bokk", "Kill Magma Lord Bokk, loot the Magma Core", { o = 8925 })
        S(170, "Gadgetzan: finish with Mux")
        T("mux", "Turn in the Magma Core, accept A Shifty Merchant", { t = 8925, a = 8928 })
        T("mux", "Turn in the Fel Elemental Rod straight away, accept Return to Deliana", { t = 8928, a = 8977 })
        S(190, "Ironforge: belt and gloves", "Hearth here from Winterspring.")
        T(home, "Turn in the Ghost Revealer quest (keep the item), accept Just Compensation", { t = 8977, a = belt })
        T(home, "Hand in belt and gloves for Tier 0.5, accept In Search of Anthion", { t = belt, a = 8929,
            need = { items = pieces(2) } })
        stage = 3
        stratholme(200)
        diremaul(210)
        challenge(220)
        parting(230)
        S(240, "Ironforge: boots, legs, shoulders")
        T(home, "Hand in boots, legs and shoulders for Tier 0.5, accept Bodley's Unfortunate Fate",
            { t = boots, a = 8960, need = { items = pieces(3) } })
    end

    -- Stage 4 --------------------------------------------------------------------------------------
    local BRAZIERS = { 22049, 22050, 22051, 22052 }
    local r1, r2 = ns.relics[ns.classRelics[class][1]], ns.relics[ns.classRelics[class][2]]
    stage = 4
    S(330, "Blackrock Mountain: Bodley")
    T("bodley", "Use the Ghost Revealer outside Blackrock Spire. Turn in, accept Three Kings of Flame",
        { t = horde and { 8960, 9032 } or 8960, a = 8961, use = 22115 })
    S(340, "Three Kings of Flame", "All three bosses are around Blackrock Mountain, so do them in one evening.")
    T("asharell", "Kill Executor Asharell with a full group: Ash of Asharell", { i = { 279415, 1 }, q = 8961 })
    T("brm", "Blackrock Depths: Lord Incendius drops the Incendicite", { i = { 21987, 1 }, q = 8961 })
    T("brm", "UBRS: Pyroguard Emberseer drops the Ember", { i = { 21988, 1 }, q = 8961 })
    T("lighthope", "Hallowed Brazier, if you could not buy it earlier (120g, needs Argent Dawn Honored: see the Reputation guide)",
        { i = { 22014, 1 }, q = 8961, late = 2, need = brazier })
    T("bodley", "Turn in all four to Bodley, accept Components of Importance", { t = 8961, a = r1.first, late = 2 })
    S(360, "First relic: " .. r1.relic)
    T(r1.place, r1.relic .. " from " .. r1.source, { i = { r1.item, 1 }, q = r1.first })
    T("bodley", "Turn in to Bodley, accept The Left Piece", { t = r1.first, a = r1.left })
    S(370, "Summon " .. r1.boss)
    T(r1.bossPlace, "Use the Brazier of Beckoning in " .. r1.room .. ". Kill, loot the Left Piece", { o = r1.left, use = BRAZIERS })
    T("bodley", "Turn in to Bodley, accept I See Alcaz Island", { t = r1.left, a = 8970 })
    S(380, "Alcaz Island", "Elite naga: bring help. The baskets on the island can hold up to 3 each.")
    T("alcaz", "20 Bloodkelp from naga and baskets", { i = { 22094, 20 }, q = 8970 })
    T("bodley", "Turn in to Bodley, accept More Components", { t = 8970, a = r2.second })
    S(390, "Second relic: " .. r2.relic)
    T(r2.place, r2.relic .. " from " .. r2.source, { i = { r2.item, 1 }, q = r2.second })
    T("bodley", "Turn in to Bodley, accept The Right Piece", { t = r2.second, a = r2.right })
    S(400, "Summon " .. r2.boss)
    T(r2.bossPlace, "Use the Brazier of Beckoning in " .. r2.room .. ". Kill, loot the Right Piece", { o = r2.right, use = BRAZIERS })
    T("bodley", "Turn in to Bodley, accept Final Preparations", { t = r2.right, a = 8994 })
    S(410, "Blackrock Spire: bracers")
    T("brm", "40 Blackrock Bracers from the orcs in LBRS and UBRS", { i = { 22138, 40 }, q = 8994 })
    T("bodley", "Turn in with 1 Flask of Supreme Power, accept Mea Culpa, Lord Valthalak", { t = 8994, a = 8995,
        need = { items = mats(8994) } })
    S(420, "Upper Blackrock Spire: Lord Valthalak", "Drain his mana, spread ranged out, kill adds at once, and save big "
        .. "cooldowns for phase 2.")
    T("brm", "Summon Valthalak in The Beast's room, kill him, then use the Amulet on his corpse", { o = 8995, use = { 22056, 22048 } })
    T("brm", "Turn in to his spirit before you leave, accept Return to Bodley", { t = 8995, a = 8996 })
    T("bodley", "Turn in to Bodley, accept Back to the Beginning", { t = 8996, a = horde and 8998 or 8997 })
    S(430, (horde and "Orgrimmar" or "Ironforge") .. ": TIER 0.5 COMPLETE")
    T(home, "Turn in to " .. boss .. ", accept Saving the Best for Last", { t = horde and 8998 or 8997, a = helm })
    T(home, "Hand in helm and chest", { t = helm, need = { items = pieces(4) } })
    return stops
end
