-- Dungeon runs, whichever guide is on: what a run was worth in reputation, and the clock of the 45-minute Baron run.
local _, ns = ...
local STRATHOLME, BARON, LIMIT = 329, 484, 45 * 60 -- map, boss encounter, seconds
-- The Baron's Ultimatum, on everyone in the group from the moment the Gauntlet Gate opens. The first is the full 45 minutes.
local ULTIMATUM = { 27861, 27863, 27864, 27865 }
local KEEP = 5             -- runs to remember per faction
local TRACKED = { 529, 2740 } -- factions that dungeon enemies give reputation with: Argent Dawn, Kirin Tor
local ONCE = { [8945] = { 529, 400 } } -- quests handed in inside, paid only once: not part of what a run is worth

local function plain(value)
    if value == nil or (issecretvalue and issecretvalue(value)) then return nil end
    return value
end
local function standing(faction)
    local data = C_Reputation.GetFactionDataByID(faction)
    return data and plain(data.currentStanding), data and data.name
end

-- Reputation per run -------------------------------------------------------------------------------------

local function finish(run)
    for _, faction in ipairs(TRACKED) do
        local now, name = standing(faction)
        local before = run.rep[faction]
        local gained = now and before and now - before - (run.once and run.once[faction] or 0) or 0
        if gained > 0 then
            ns.db.runs = ns.db.runs or {}
            local list = ns.db.runs[faction] or {}
            ns.db.runs[faction] = list
            table.insert(list, 1, { name = run.name, rep = gained, at = before })
            list[KEEP + 1] = nil
            local more
            for _, one in ipairs(ns.members or {}) do if one.ran then more = more or one.ran(faction) end end
            ns.Print(("+%d %s from %s.%s"):format(gained, name or "reputation", run.name, more and " " .. more or ""))
        end
    end
end

local function track()
    local name, kind, _, _, _, _, _, id = GetInstanceInfo()
    local inside = (kind == "party" or kind == "raid") and id
    if not inside and UnitIsDeadOrGhost("player") then return end -- running back after a death
    local run = ns.db.run
    if run and (type(run.rep) ~= "table" or run.id ~= inside) then
        if type(run.rep) == "table" then finish(run) end
        ns.db.run = nil
    end
    if inside and not ns.db.run then
        run = { id = inside, name = name, rep = {} }
        for _, faction in ipairs(TRACKED) do run.rep[faction] = standing(faction) end
        ns.db.run = run
    end
end

-- The last run with a faction, and what a normal one gives: the middle one of the last few, so a run that fell apart does
-- not count. From Revered on ordinary enemies pay nothing, so runs from before then say nothing any more.
function ns.LastRun(faction, revered)
    local list = {}
    for _, run in ipairs(ns.db.runs and ns.db.runs[faction] or {}) do
        if ((run.at or 0) >= 21000) == (revered or false) then list[#list + 1] = run end
    end
    if #list == 0 then return nil end
    local sorted = {}
    for i, run in ipairs(list) do sorted[i] = run.rep end
    table.sort(sorted, function(a, b) return a > b end)
    return list[1], sorted[math.ceil(#sorted / 2)], #list
end

function ns.RunEvent(event, arg)
    if event == "PLAYER_ENTERING_WORLD" then
        local last = ns.db.lastRun -- up to beta2 only the last run was kept, and beta1 only knew the Argent Dawn
        if last then
            ns.db.runs = ns.db.runs or {}
            local faction = last.faction or 529
            ns.db.runs[faction] = ns.db.runs[faction] or { { name = last.name, rep = last.rep } }
            ns.db.lastRun = nil
        end
        track()
    elseif event == "QUEST_TURNED_IN" and ONCE[arg] and ns.db.run then
        local faction, rep = ONCE[arg][1], ONCE[arg][2]
        ns.db.run.once = ns.db.run.once or {}
        ns.db.run.once[faction] = (ns.db.run.once[faction] or 0) + rep
    end
end

-- The Baron's clock ------------------------------------------------------------------------------------

local clock, ticker
local function stop()
    ns.db.baronDone, ns.db.baron = ns.db.baron, nil -- the effect stays on you after the kill and must not start it again
    if ticker then ticker:Cancel() ticker = nil end
    if clock then clock:Hide() end
end

-- Runs on real time, so it goes on through deaths, reloads and lost connections, as the Baron's own does.
local function draw()
    local ends, hud = ns.db.baron, AttunePathTracker
    if not ends or not hud then return end
    local left = ends - GetServerTime()
    if left < -60 then stop() return end
    if not clock then
        clock = CreateFrame("Frame", "AttunePathTimer", hud, "BackdropTemplate")
        clock:SetSize(hud:GetWidth(), 24)
        ns.Panel(clock, 0.8)
        clock.label = clock:CreateFontString(nil, "OVERLAY", "GameFontNormal")
        clock.label:SetPoint("LEFT", 8, 0)
        clock.time = clock:CreateFontString(nil, "OVERLAY", "GameFontNormal")
        clock.time:SetPoint("RIGHT", -8, 0)
    end
    local _, _, _, _, _, _, _, map = GetInstanceInfo()
    clock:SetShown(not ns.db.noClock and (map == STRATHOLME or UnitIsDeadOrGhost("player")) or false)
    clock:ClearAllPoints()
    local top, screen = hud:GetTop(), UIParent:GetHeight()
    if top and screen and top + 28 > screen / hud:GetScale() then clock:SetPoint("TOPLEFT", hud, "BOTTOMLEFT", 0, -3)
    else clock:SetPoint("BOTTOMLEFT", hud, "TOPLEFT", 0, 3) end
    local colour = left <= 300 and "ffff4040" or left <= 600 and "ffff9040" or "ffffd100"
    clock.label:SetText(left > 0 and "Time to save Ysida" or "Too late for Ysida")
    clock.time:SetText(("|c%s%d:%02d|r"):format(colour, math.max(0, math.floor(left / 60)), math.max(0, left) % 60))
end
local function run()
    if not ns.db.baron then return end
    ticker = ticker or C_Timer.NewTicker(1, draw)
    draw()
end
function ns.DrawClock() if ns.db.baron then draw() end end

-- Starts the clock from what the game says is left; without that, only the full 45 minutes are certain.
local function look()
    local _, _, _, _, _, _, _, map = GetInstanceInfo()
    if map ~= STRATHOLME then return end
    for i, id in ipairs(ULTIMATUM) do
        local ok, aura = pcall(C_UnitAuras.GetPlayerAuraBySpellID, id) -- hidden from addons in combat
        aura = ok and plain(aura)
        if aura then
            local expires = plain(aura.expirationTime)
            local left = expires and expires > 0 and math.floor(expires - GetTime() + 0.5) or nil
            local over = ns.db.baronDone
            if not left and i == 1 and not ns.db.baron and not (over and GetServerTime() < over) then left = LIMIT end
            local ends = left and GetServerTime() + left
            if left and left > 0 and not (over and math.abs(ends - over) <= 5) then
                if not ns.db.baron or math.abs(ends - ns.db.baron) > 2 then
                    if not ns.db.baron then ns.Print("the Baron's 45 minutes have started.") end
                    ns.db.baron = ends
                end
                run()
            end
            return
        end
    end
end

-- /ap baron: by hand, for when the clock did not start by itself.
function ns.ToggleClock()
    if ns.db.baron then
        stop()
        ns.Print("Baron clock stopped.")
    else
        ns.db.baron = GetServerTime() + LIMIT
        run()
        ns.Print("Baron clock started: 45 minutes. It shows in Stratholme. /ap baron again stops it.")
    end
end

local events = CreateFrame("Frame")
events:SetScript("OnEvent", function(_, event, id, _, _, _, success)
    if not ns.db then return end
    if event == "ENCOUNTER_END" then
        if plain(id) == BARON and plain(success) == 1 and ns.db.baron then
            local left = ns.db.baron - GetServerTime()
            if left > 0 then ns.Print(("Baron down with %d:%02d left. Free Ysida before you leave."):format(math.floor(left / 60), left % 60)) end
            stop()
        end
        return
    end
    if event == "PLAYER_ENTERING_WORLD" then run() end
    look()
end)
events:RegisterEvent("PLAYER_ENTERING_WORLD")
events:RegisterEvent("PLAYER_REGEN_ENABLED")
events:RegisterEvent("ENCOUNTER_END")
events:RegisterUnitEvent("UNIT_AURA", "player")
