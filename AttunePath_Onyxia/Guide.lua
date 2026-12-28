-- The Onyxia attunement.
local _, ns = ...
setmetatable(ns, { __index = AttunePath }) -- the core's helpers (ns.QuestDone, ns.Count, ...)

-- key = { uiMapID, x, y, name }. No x/y means "anywhere in the zone".
ns.places = {
    helendis  = { 1428, 85.6, 69.0, "Helendis Riverhorn, Morgan's Vigil" },
    maxwell   = { 1428, 84.6, 68.8, "Marshal Maxwell, Morgan's Vigil" },
    dragonkin = { 1428, 88.0, 33.0, "Black dragonkin, Burning Steppes" },
    john      = { 1428, 65.0, 23.6, "Ragged John, Burning Steppes" },
    solomon   = { 1433, 24.8, 44.2, "Magistrate Solomon, Lakeshire" },
    bolvar    = { 1453, 80.0, 38.6, "Highlord Bolvar, Stormwind Keep" },
    katrana   = { 1453, 80.1, 38.2, "Lady Katrana Prestor, Stormwind Keep" },
    rowe      = { 1453, 71.2, 89.0, "Squire Rowe, Stormwind gates" },
    brm       = { 1428, 29.4, 38.3, "Blackrock Mountain entrance" },
    chronalis = { 1446, 64.6, 50.6, "Chronalis, Caverns of Time" },
    mazthoril = { 1452, 57.4, 50.6, "Mazthoril cave entrance, Winterspring" },
    myranda   = { 1422, 50.8, 77.8, "Myranda the Hag, Western Plaguelands" },
    ember     = { 1445, 56.8, 87.4, "Emberstrife, Dustwallow Marsh" },
    goretooth = { 1418, 5.8, 47.6, "Warlord Goretooth, Kargath" },
    eitrigg   = { 1454, 34.6, 38.6, "Eitrigg, Orgrimmar" },
    thrall    = { 1454, 32.0, 37.8, "Thrall, Orgrimmar" },
    rexxar    = { 1443, 55.3, 68.5, "Rexxar's path, Desolace" },
    somnus    = { 1435, 76.0, 66.6, "Somnus, Swamp of Sorrows" },
    axtroz    = { 1437, 81.8, 48.2, "Axtroz, road to Grim Batol, Wetlands" },
}

ns.RegisterGuide({
    id = "ony",
    title = "Onyxia attunement",
    short = "Onyxia",
    places = ns.places,
    chains = { { id = "ony", label = "ONY", name = "Onyxia", color = "ffb48cff" } },
    build = function(faction) return ns.BuildRoute(faction) end,
    finished = "You are attuned to Onyxia. Keep the Drakefire Amulet in your bags. Grats!",
})
