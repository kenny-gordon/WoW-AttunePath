-- Argent Dawn reputation: the only rep gate in the chain (Honored, for the Hallowed Brazier).
-- Reputation values are base amounts, before racial or Legacy bonuses.
local _, ns = ...
local FACTION, HONORED, BRAZIER = 529, 9000, 22014
ns.honored = { FACTION, HONORED, "Honored with the Argent Dawn" }
local STANDINGS = { "Hated", "Hostile", "Unfriendly", "Neutral", "Friendly", "Honored", "Revered", "Exalted" }

for key, place in pairs({
    duke     = { 1423, 71.6, 50.1, "Duke Nicholas Zverenhoff, Light's Hope Chapel" },
    betina   = { 1423, 71.7, 49.9, "Betina Bigglezink, Light's Hope Chapel" },
    leonid   = { 1423, 71.9, 48.3, "Leonid Barthalomew, Light's Hope Chapel" },
    tyrosus  = { 1423, 71.9, 48.4, "Lord Maxwell Tyrosus, Light's Hope Chapel" },
    alen     = { 1423, 69.9, 53.7, "Caretaker Alen, Light's Hope Chapel" },
    carlin   = { 1423, 71.7, 50.0, "Carlin Redpath, Light's Hope Chapel" },
    pamela   = { 1423, 31.2, 78.0, "Pamela Redpath, Darrowshire" },
    chromie  = { 1422, 39.5, 66.8, "Chromie, Andorhal" },
    gregor   = { 1452, 61.4, 39.0, "Gregor Greystone, Everlook" },
    tinkee   = { 1428, 65.2, 24.0, "Tinkee Steamboil, Flame Crest" },
    ashlam   = { 1422, 42.7, 84.0, "Commander Ashlam Valorfist, Chillwind Camp" },
    macdonnell = { 1422, 43.0, 84.5, "High Priestess MacDonnell, Chillwind Camp" },
    pureheart = { 1422, 43.0, 83.6, "Argent Officer Pureheart, Chillwind Camp" },
    derrington = { 1420, 83.1, 68.9, "High Executor Derrington, The Bulwark" },
    vandis   = { 1420, 83.0, 71.9, "Shadow Priestess Vandis, The Bulwark" },
    garush   = { 1420, 83.2, 68.5, "Argent Officer Garush, The Bulwark" },
}) do ns.places[key] = place end

-- Scourgestones and friends: { item, name, needed per hand-in, rep per hand-in, where, note }
-- Stones count 50: 25 for the hand-in and 25 for using the Valor Token it gives.
ns.repItems = {
    { 12843, "Corruptor's Scourgestone", 1, 50, "duke", "dungeon bosses" },
    { 12841, "Invader's Scourgestone", 10, 50, "duke", "dungeon trash" },
    { 12840, "Minion's Scourgestone", 20, 50, "duke", "weaker undead outdoors" },
    { 13920, "Healthy Dragon Scale", 1, 50, "betina", "Scholomance hatchlings, after Plagued Hatchlings" },
    { 12844, "Argent Dawn Valor Token", 1, 25, nil, "use it from your bags" },
}

-- Best return for the time first. Each quest: { questID, rep, place, text }
function ns.BuildRepPlan(faction)
    local h = faction == "Horde"
    local camp, lead, priest = h and "The Bulwark" or "Chillwind Camp", h and "derrington" or "ashlam",
        h and "vandis" or "macdonnell"
    local function q(horde, alliance) return h and horde or alliance end
    return {
        { "1. Already on your route", "Costs you almost no extra time.", {
            { { 5401, 5503, 5405 }, 10, "duke", "Argent Dawn Commission. Wear the trinket whenever you kill undead: no "
                .. "trinket, no Scourgestones" },
            { 6030, 50, "gregor", "Duke Nicholas Zverenhoff: pick up in Everlook, hand in at Light's Hope" },
            { q(6029, 6028), 50, "gregor", "The Everlook Report: pick up in Everlook, hand in at " .. camp },
            { 8945, 400, "anthion", "Dead Man's Plea, the 45-minute Baron run. The biggest single reward here" },
        } },
        { "2. Stratholme", "Best value. Do the Living side first: it opens Above and Beyond, so the Baron counts "
            .. "for that too. The Undead side is also the best place to farm kills.", {
            { 5212, 100, "betina", "The Flesh Does Not Lie: 20 Plagued Flesh Samples, either side" },
            { 5243, 100, "leonid", "Houses of the Holy: 5 Holy Water from the supply crates" },
            { 5251, 150, "duke", "The Archivist: kill Galford and burn the archive, Living side" },
            { 5262, 150, "duke", "The Truth Comes Crashing Down: Balnazzar's head, Living side" },
            { 5263, 150, "duke", "Above and Beyond: Baron Rivendare's head, Undead side" },
            { 5264, 100, "duke", "Lord Maxwell Tyrosus: a few steps' walk" },
            { 5265, 200, "tyrosus", "The Argent Hold: open the chest beside him" },
            { 5213, 100, "betina", "The Active Agent: Scourge Data in the ziggurats, Undead side" },
        } },
        { "3. Scholomance", "Take Plagued Hatchlings before your first run. After it, hatchlings can drop Healthy "
            .. "Dragon Scales, worth 50 each.", {
            { 5529, 100, "betina", "Plagued Hatchlings: kill 20" },
        } },
        { "4. Solo: " .. camp, "No group needed. Four cauldrons in a loop, each a kill and a click, then a short trip "
            .. "back. Start with " .. q("Scarlet Diversions", "Clear the Way") .. " to open them.", {
            { q(5229, 5216), 100, priest, "Target: Felstone Field" },
            { q(5230, 5217), 50, priest, "Return with the Felstone bottle" },
            { q(5231, 5219), 100, priest, "Target: Dalson's Tears" },
            { q(5232, 5220), 50, priest, "Return with the Dalson's bottle" },
            { q(5233, 5222), 100, priest, "Target: Writhing Haunt" },
            { q(5234, 5223), 50, priest, "Return with the Writhing Haunt bottle" },
            { q(5235, 5225), 100, priest, "Target: Gahrron's Withering" },
            { q(5236, 5226), 50, priest, "Return with the Gahrron's bottle" },
            { q(5238, 5237), 200, lead, "Mission Accomplished!: free, once all four are done" },
            { q(105, 211), 150, lead, "Alas, Andorhal: kill Araj the Summoner (elite, bring help). Follows All Along the "
                .. "Watchtowers" },
        } },
        { "5. Solo: Darrowshire", "Longer, with some travel. Starts with Pamela's Doll.", {
            { 6021, 75, "alen", "Zaeldarr the Outcast: quick, in the Undercroft crypt" },
            { 5210, 50, "chromie", "Brother Carlin (after Pamela's Doll, Auntie Marlene, A Strange Historian, The Annals)" },
            { 5181, 100, "carlin", "Villains of Darrowshire" },
            { 5206, 100, "carlin", "Marauders of Darrowshire (also needs Heroes of Darrowshire)" },
            { 5942, 200, "pamela", "Hidden Treasures, after The Battle of Darrowshire" },
        } },
        { "6. Only if you still need it", "Long chain from Tinkee Steamboil, starting with Broodling Essence. Needs the "
            .. "Rookery in Upper Blackrock Spire, which you visit anyway.", {
            { 5522, 75, "tinkee", "Leonid Barthalomew, after Egg Freezing and Egg Collection" },
            { 5531, 25, "leonid", "Betina Bigglezink" },
            { 4771, 200, "betina", "Dawn's Gambit: use it in Scholomance and defeat Vectus" },
        } },
    }
end

-- Everything the display needs. `rep` is counted from the start of Neutral.
function ns.RepState()
    local data = C_Reputation.GetFactionDataByID(FACTION)
    local rep = data and data.currentStanding or 0
    local state = { rep = rep, standing = STANDINGS[data and data.reaction or 4] or "Neutral",
        left = math.max(0, HONORED - rep), bags = 0, quests = 0 }
    for _, i in ipairs(ns.repItems) do state.bags = state.bags + math.floor(ns.Count(i[1], true) / i[3]) * i[4] end
    for _, section in ipairs(ns.repPlan) do
        for _, quest in ipairs(section[3]) do
            if not ns.QuestDone(quest[1]) then state.quests = state.quests + quest[2] end
        end
    end
    state.bought = ns.Count(BRAZIER, true) > 0 or ns.QuestDone(8961)
    state.needed = state.left > 0 and not state.bought
    return state
end

-- Measures what a dungeon run was really worth, bonuses included.
function ns.TrackRun()
    local data = C_Reputation.GetFactionDataByID(FACTION)
    if not data or not data.currentStanding then return end
    local name, kind, _, _, _, _, _, id = GetInstanceInfo()
    local inside = kind == "party" and id
    if not inside and UnitIsDeadOrGhost("player") then return end -- running back after a death
    local run = ns.db.run
    if run and run.id ~= inside then
        local gained = data.currentStanding - run.rep
        if gained > 0 then
            ns.db.lastRun = { name = run.name, rep = gained }
            if data.currentStanding < HONORED then
                ns.Print(("+%d Argent Dawn from %s. About %d more like that to Honored."):format(gained, run.name,
                    math.ceil((HONORED - data.currentStanding) / gained)))
            end
        end
        ns.db.run = nil
    end
    if inside and not ns.db.run then ns.db.run = { id = inside, name = name, rep = data.currentStanding } end
end

function ns.WearingCommission()
    for _, trinket in ipairs({ 12846, 13209, 19812 }) do
        if C_Item.IsEquippedItem(trinket) then return true end
    end
    return false
end
