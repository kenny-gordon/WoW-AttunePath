-- Enchants and consumables per spec, from Wowhead's WoW: Forever guides (December 2026).
-- Enchants: "Slot=best,alternative;..." with s = spell, i = item, or an arcanum from ns.arcanums.
-- Consumables: "Kind=ids". Elixirs and Extra stack with each other, so bring them all. Of the other kinds, one is enough.
local _, ns = ...
setmetatable(ns, { __index = AttunePath }) -- the core's helpers

-- item = the finished arcanum, gives = its bonus (item tooltips, December 2026), libram, quest, mats = { itemID, amount }
local rapidity = { item = 18329, gives = "+1% haste", libram = 18332, quest = 7483, mats = { { 18335, 1 }, { 14344, 2 }, { 12938, 2 } } }
local focus = { item = 18330, gives = "+8 spell damage and healing", libram = 18333, quest = 7484, mats = { { 18335, 1 }, { 14344, 4 }, { 12753, 2 } } }
local function voracity(item, stat)
    return { item = item, stat = stat, gives = "+8 " .. stat, libram = 11737, quest = 4484, gold = 30, mats = { { 11754, 1 }, { 11951, 4 }, { 11563, 4 } } }
end
ns.arcanums = {
    rap = rapidity, foc = focus,
    vstr = voracity(11645, "Strength"), vsta = voracity(11646, "Stamina"), vagi = voracity(11647, "Agility"),
    vspi = voracity(11649, "Spirit"),
    con = { item = 11642, gives = "+150 health", libram = 11733, quest = 4481, gold = 30,
        mats = { { 11754, 1 }, { 8411, 1 }, { 11952, 4 } } },
}
ns.arcanums.rap.lydros, ns.arcanums.foc.lydros = true, true

local CRIT = "Crit elixir=250337,13452,250338,250348,250351;"
local RUNE = "Rune=20520,12662;"
local hunterGear = "Neck=s1249059;Cloak=s1219587;Chest=s20025;Wrists=s1248599;Boots=s20023;Ranged=i279272;2H weapon=s27837;"
local hunterUse = "Flask=274274,13511;Blasted Lands=8412;Food=250069,250072;Extra=12217;Potion=250943,13444;Rune=12662,20520;"
    .. "Explosives=18588,10646;Ammo=274387,274388;"
local mageGear = "Head=foc;Legs=foc;Neck=s1249057;Wrists=s1220624;2H weapon=s1219580;1H weapon=s1248805;Off-hand=s1219579;"
local mageUse = "Flask=13512;Elixirs=13454,250341,250329;" .. CRIT .. "Food=13933,13935;Weapon=20750;Potion=13444,250937;"
    .. "Rune=20520,12662,8008;"
local priestGear = "Head=vspi,foc;Legs=vspi,foc;Neck=s1249058;Cloak=s20014;Chest=s20025;Wrists=s23802,s1248498;Gloves=s13948;"
    .. "Boots=s1328948;2H weapon=s1248757,s1248636;1H weapon=s1248757;"
local priestUse = "Flask=13511,274274;Elixirs=250333,250341;Crit elixir=250348;Food=249870,249876;Drink=18284;Weapon=20747,20746;"
    .. "Potion=13444;" .. RUNE
local rogueGear = "Head=vagi,rap;Legs=vagi,rap;Neck=s1249059;Cloak=s1219587;Chest=s20025;Wrists=s1248599;Gloves=s20012;"
    .. "Boots=s1328948,s20023;Main hand=s20034;Off-hand=s23800"
local rogueUse = "Flask=274275,274274,13510;Elixirs=13452,12451,12460,250329;Blasted Lands=8412,8410;Food=13932,13934,250069,250072;"
    .. "Extra=12217;Potion=250943;Rune=7676;Explosives=260814,18641,10646;"
local lockGear = "Legs=foc;Neck=s1249057;Cloak=s20015,s20014;Chest=i252487,s20028;Wrists=s1220624;Boots=s1328948,i252487;"
    .. "2H weapon=s1219580;1H weapon=s1248805,s22749;Off-hand=s1219577;"
local lockUse = "Flask=13512;" .. CRIT .. "Food=13935,13933;Potion=250937,13444;Rune=9421,12662,20520;Blasted Lands=8423;"
local healUse = "Flask=13511,274274;Elixirs=250333,250341,250329;Crit elixir=250348,250338,250337;Food=249870,249876;Drink=18284,21151;"
    .. "Weapon=20747,20750;Potion=13444;Blasted Lands=8424,8423;" .. RUNE

-- In talent tree order; feral has a tank and a damage list. { id, name, talent tree, enchants, consumables, page }
ns.specs = {
    DRUID = {
        { "balance", "Balance", 1, "Head=foc;Legs=foc;Neck=s1249057;Chest=i252487;Wrists=s1220624;Gloves=s1213626,s1248645;"
            .. "Boots=i252487;2H weapon=s1219580,s1248607;1H weapon=s1248805",
            "Flask=13512,274274;Elixirs=13454,250343,250341;Crit elixir=250337,250338;Food=13935;Weapon=20750;"
            .. "Potion=250937,13444;" .. RUNE, "druid/balance:dps" },
        { "feral", "Feral damage", 2, "Head=vagi,rap;Legs=vagi;Neck=s1249059;Shoulders=i18182,i18172;Cloak=s1219587;Chest=s20025;"
            .. "Wrists=s1248599;Gloves=s20012;Boots=s20023;2H weapon=s20030",
            "Elixirs=13452,12451,12460,250341,250329;Blasted Lands=8412,8410;Food=250072,250069;Extra=12217;Drink=18284,21151;"
            .. "Weapon=12643,12404;Potion=13442,13444;Rune=7676,12662", "druid/feral:dps" },
        { "bear", "Feral tank", 2, "Head=vsta,vstr;Legs=i15564,vstr;Neck=s1249060,s1249019;Shoulders=i18182;Cloak=s20015,s1219587;"
            .. "Chest=i15564,s20026;Wrists=s1248665,s20011;Gloves=i15564,s1248640;Boots=i15564,s1328948;"
            .. "2H weapon=s1248760,s20034",
            "Flask=13510,274275;Elixirs=12451,13452,12460,250329,250341;Blasted Lands=8411;Food=250081,250068,250070;"
            .. "Extra=12217,9088;Drink=21151,18269;Weapon=12643,12404;Potion=13455,13442;Rune=9421", "druid/feral:tank" },
        { "resto", "Restoration", 3, "Head=vspi,foc;Legs=vspi,foc;Neck=s1249058;Cloak=s20014;Chest=s20025;Wrists=s23802,s1248498;"
            .. "Gloves=s1254770;Boots=s1328948;2H weapon=s1248757,s1248636;1H weapon=s1248757;Off-hand=s1219578,s1219579",
            healUse, "druid/restoration:healer" },
    },
    HUNTER = {
        { "bm", "Beast Mastery", 1, "Head=rap;Legs=rap;Gloves=s20012;" .. hunterGear,
            "Elixirs=13452,12460,250341,250335;Weapon=20747;" .. hunterUse, "hunter/beast-mastery:dps" },
        { "mm", "Marksmanship", 2, "Head=vagi;Legs=vagi;Gloves=s20012;" .. hunterGear,
            "Elixirs=13452,12460,250341,250335;Weapon=20747;" .. hunterUse, "hunter/marksmanship:dps" },
        { "sv", "Survival", 3, "Head=rap;Legs=rap;Gloves=s13948;Main hand=s13898;Off-hand=s23800;" .. hunterGear,
            "Elixirs=13452,9206,12460,250341,250335;Weapon=18262;" .. hunterUse, "hunter/survival:dps" },
    },
    MAGE = {
        { "arcane", "Arcane", 1, mageGear .. "Chest=i252487,s20028;Gloves=i252487,s1213626,s13948;Boots=i252487,s1328948",
            mageUse .. "Blasted Lands=8423;Extra=277502,277493,10305", "mage/arcane:dps" },
        { "fire", "Fire", 2, mageGear .. "Chest=i252487;Gloves=i252487,s13948;Boots=i252487,s1328948",
            mageUse .. "Blasted Lands=8423;Extra=6373,277500,277493,10305", "mage/fire:dps" },
        { "frost", "Frost", 3, mageGear .. "Chest=s20028;Gloves=s13948;Boots=s1328948",
            mageUse .. "Extra=277501,277493,10305", "mage/frost:dps" },
    },
    PALADIN = {
        { "holy", "Holy", 1, "Head=foc;Legs=foc;Neck=s1249058;Cloak=s20014;Chest=s20028,i252487;Wrists=s23802,s1248498;"
            .. "Gloves=i252487,s13948;Boots=i252487;2H weapon=s1248636;1H weapon=s1248805;Off-hand=s1219579",
            "Flask=13511;Elixirs=250333,250341;Crit elixir=250337;Food=249870;Weapon=20747;Potion=13444;" .. RUNE,
            "paladin/holy:healer" },
        { "prot", "Protection", 2, "Head=vsta,foc;Legs=vsta,foc;Neck=s1249060,s1249057;Shoulders=i18182,i18172;"
            .. "Cloak=s1219587,s20015;Chest=s20026,i252487;Wrists=s1248665,i273606;Gloves=i15564,s1213622;"
            .. "Boots=s20020,i252487,s1328948;1H weapon=s23800,s1248760,s20034;Shield=s20017,i12645",
            "Flask=13510,13512,274275;Elixirs=13454,21546,12451,13452,12460,250329,250341;Blasted Lands=8411;"
            .. "Food=250081,13933,13935;Extra=12217,9088;Drink=21151,18269;Weapon=3829,3824;Potion=13455,13444;Rune=9421,20520",
            "paladin/protection:tank" },
        { "ret", "Retribution", 3, "Head=rap,foc;Legs=rap,foc;Neck=s1249057,s1249019;Cloak=s1219587;Chest=s20025;"
            .. "Wrists=s1220624,s20010;Gloves=s1213622,s13948;Boots=s20023;2H weapon=s20034,s1219580",
            "Flask=13512;Elixirs=21546,13454,13452,250329,12451,12460;Blasted Lands=8410;Food=13933,13935;Extra=12217;"
            .. "Drink=21151,18269;Weapon=3824,20749;Potion=250937,13444;" .. RUNE, "paladin/retribution:dps" },
    },
    PRIEST = {
        { "disc", "Discipline", 1, priestGear .. "Off-hand=s1219579", priestUse, "priest/discipline:healer" },
        { "holy", "Holy", 2, priestGear .. "Off-hand=s1219578,s1219579", priestUse, "priest/holy:healer" },
        { "shadow", "Shadow", 3, "Head=foc;Legs=foc;Neck=s1249057;Shoulders=i18173;Cloak=s20014;Chest=i252487;Wrists=s1220624;"
            .. "Gloves=i252487;Boots=i252487,s1328948;2H weapon=s1219580;1H weapon=s1248757,s22749;Off-hand=s1219579",
            "Flask=13512;Elixirs=13454,9264,250341,250335;Crit elixir=250337;Food=13933,13935;Weapon=20750;"
            .. "Potion=250937,13444;Explosives=18641,260814;" .. RUNE, "priest/shadow:dps" },
    },
    ROGUE = {
        { "assa", "Assassination", 1, rogueGear, rogueUse .. "Main hand=8928;Off-hand=8985", "rogue/assassination:dps" },
        { "combat", "Combat", 2, rogueGear, rogueUse .. "Main hand=8928;Off-hand=8985", "rogue/combat:dps" },
        { "sub", "Subtlety", 3, rogueGear, rogueUse .. "Main hand=8985;Off-hand=8928", "rogue/subtlety:dps" },
    },
    SHAMAN = {
        { "ele", "Elemental", 1, "Head=rap;Legs=rap;Neck=s1249057;Chest=s1254966;Wrists=s1220624;Gloves=s1248645,s13948;"
            .. "Boots=s1254966,s1328948;2H weapon=s1219580;1H weapon=s1248805;Off-hand=s1219579",
            "Flask=13512;Elixirs=13454,250343,6373,250341;Blasted Lands=8423;Food=13935,13933;Weapon=20750;"
            .. "Potion=250937,13444;Rune=12662", "shaman/elemental:dps" },
        { "enh", "Enhancement", 2, "Head=rap;Legs=rap;Neck=s1249019;Cloak=s1219587;Chest=s20025;Wrists=s20010,s1220624;"
            .. "Gloves=s1248640;Boots=s20023,s1328948;2H weapon=s20034,s1219580;1H weapon=s20034",
            "Flask=13512;Elixirs=13452,12451,13454,250329,250341,12460;Blasted Lands=8410;Food=250067;"
            .. "Extra=12217,250343,6373,9264;Weapon=18262;Potion=13444;Rune=12662,20520", "shaman/enhancement:dps" },
        { "resto", "Restoration", 3, "Head=foc;Legs=foc;Neck=s1249058;Cloak=s20014;Chest=s20025;Wrists=s23802,s1248498;"
            .. "Gloves=s1254770;Boots=s1328948;2H weapon=s1248636;1H weapon=s1248757;Off-hand=s1219579", healUse,
            "shaman/restoration:healer" },
    },
    WARLOCK = {
        { "affli", "Affliction", 1, "Head=foc;Gloves=i252487;" .. lockGear, "Elixirs=13454,9264,250341,250329;"
            .. "Weapon=20750,13603;" .. lockUse, "warlock/affliction:dps" },
        { "demo", "Demonology", 2, "Head=foc,rap;Gloves=s13948,i252487;" .. lockGear, "Elixirs=13454,9264,6373,250341,250329;"
            .. "Weapon=20750,13603,13701;" .. lockUse, "warlock/demonology:dps" },
        { "destro", "Destruction", 3, "Head=foc,rap;Gloves=s13948,i252487;" .. lockGear, "Elixirs=13454,9264,6373,250341,250329;"
            .. "Weapon=20750,13701;" .. lockUse, "warlock/destruction:dps" },
    },
    WARRIOR = {
        { "arms", "Arms", 1, "Head=rap,vstr;Legs=rap,vstr;Neck=s1249019;Shoulders=i18182,i18172;Cloak=s1219587;Chest=s20025;"
            .. "Wrists=s20010;Gloves=s1248640,s20013;Boots=s1328948,s20023;2H weapon=s20034,s20030",
            "Flask=13510;Elixirs=12451,13452,12460,250329,247755;Blasted Lands=8410,8412;Food=20452,250070,250071;Extra=12217;"
            .. "Drink=21151,18269;Weapon=12643,12404;Potion=13442,250943;Rune=9421,11951;Explosives=10646,18641",
            "warrior/arms:dps" },
        { "fury", "Fury", 2, "Head=rap;Legs=rap;Neck=s1249019;Shoulders=i18182;Cloak=s1219587;Chest=s20025;Wrists=s20010;"
            .. "Gloves=s20013;Boots=s1328948;Main hand=s20034;Off-hand=s20034",
            "Flask=274274;Elixirs=12451,13452,12460,250329,247755;Blasted Lands=8410;Food=20452,250071,250070;Extra=12217;"
            .. "Weapon=18262;Potion=13442;Rune=11951;Explosives=18641,10646", "warrior/fury:dps" },
        { "prot", "Protection", 3, "Head=con,vstr;Legs=i279258,vstr;Neck=s1249060,s1249019;Shoulders=i18182,i18172;"
            .. "Cloak=s1219587,s20015;Chest=i279258,s20025;Wrists=s20011,s20010;Gloves=i279258,s1248640;Boots=i279258,s1328948;"
            .. "1H weapon=s23800,s20034;Shield=s1219581,i12645",
            "Flask=13510,274275;Elixirs=12451,13452,12460,250329,3826;Blasted Lands=8411;Food=250081,250068,250070;"
            .. "Extra=12217,9088;Drink=21151,18269;Weapon=18262;Potion=13455,13442;Rune=9421", "warrior/protection:tank" },
    },
}

local SLOTS = { Head = 1, Neck = 2, Shoulders = 3, Chest = 5, Legs = 7, Boots = 8, Wrists = 9, Gloves = 10, Cloak = 15,
    ["2H weapon"] = 16, ["1H weapon"] = 16, ["Main hand"] = 16, ["Off-hand"] = 17, Shield = 17, Ranged = 18 }

-- "Slot=a,b;Slot=c" into { { name, { a, b } }, ... }
local function parse(text)
    local list = {}
    for name, ids in text:gmatch("([^=;]+)=([^;]+)") do
        local line = { name = name, slot = SLOTS[name] }
        for id in ids:gmatch("[^,]+") do line[#line + 1] = tonumber(id) or id end
        list[#list + 1] = line
    end
    return list
end

-- Points spent per talent tree. nil when the game does not say (yet).
local function talentTree()
    local ok, tree = pcall(function()
        local config = C_ClassTalents.GetActiveConfigID()
        local id = config and C_Traits.GetConfigInfo(config).treeIDs[1]
        if not id then return nil end
        local groups, spent = {}, {}
        for _, g in ipairs(C_Traits.GetGroupDisplayInfoByTreeID(id)) do groups[#groups + 1] = g end
        table.sort(groups, function(a, b) return a.orderIndex < b.orderIndex end)
        local index = {}
        for i, g in ipairs(groups) do index[g.groupID], spent[i] = i, 0 end
        for _, node in ipairs(C_Traits.GetTreeNodes(id)) do
            local info = C_Traits.GetNodeInfo(config, node)
            for _, g in ipairs(info and info.groupIDs or {}) do
                if index[g] then spent[index[g]] = spent[index[g]] + (info.ranksPurchased or 0) break end
            end
        end
        local best
        for i, n in ipairs(spent) do if n > 0 and (not best or n > spent[best]) then best = i end end
        return best
    end)
    return ok and tree or nil
end

-- The chosen spec, else the one your talents point to, else the first.
function ns.Spec()
    local list = ns.specs[ns.class]
    local pick, guessed, unknown
    for _, s in ipairs(list) do if s[1] == ns.db.spec then pick = s end end
    if not pick then
        local tree = talentTree()
        guessed, unknown = true, tree == nil
        for _, s in ipairs(list) do if not pick and s[3] == tree then pick = s end end
        pick = pick or list[1]
    end
    return { id = pick[1], name = pick[2], guessed = guessed, unknown = unknown, enchants = parse(pick[4]), use = parse(pick[5]), page = pick[6] }
end

-- Gear in a slot: nil when empty, else whether it is enchanted and whether it is two-handed.
function ns.Worn(slot)
    local link = GetInventoryItemLink("player", slot)
    if not link then return nil end
    local enchant = tonumber(link:match("item:%d+:(%d+)"))
    local _, _, _, where = C_Item.GetItemInfoInstant(link)
    return { enchanted = enchant ~= nil and enchant ~= 0, two = where == "INVTYPE_2HWEAPON" }
end
