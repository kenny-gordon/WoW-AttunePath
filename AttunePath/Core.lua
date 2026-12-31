-- Guide packs, progress tracking, step selection, waypoints, slash commands.
-- See README.md for how to write a guide pack.
local ADDON, ns = ...
AttunePath = ns
ns.ICON = "Interface\\Icons\\INV_Jewelry_Talisman_11"
ns.guides = {}         -- loaded guides by id
-- Quests handed in this session, before the server flag catches up: until the next weekly reset, when a weekly quest is open again.
local turnedIn = {}
local function weeklyReset()
    local ok, seconds = pcall(function() return C_DateAndTime.GetSecondsUntilWeeklyReset() end)
    return ok and type(seconds) == "number" and GetServerTime() + seconds or math.huge
end

local function any(quest, test)
    if type(quest) ~= "table" then return quest ~= nil and test(quest) end
    for _, id in ipairs(quest) do if test(id) then return true end end
    return false
end
local function flagged(id)
    if turnedIn[id] and GetServerTime() < turnedIn[id] then return true end
    return C_QuestLog.IsQuestFlaggedCompleted(id) or false
end
local function onLog(id) return C_QuestLog.IsOnQuest(id) or false end
local function ready(id) return onLog(id) and C_QuestLog.IsComplete(id) or false end
function ns.QuestDone(q) return any(q, flagged) end
function ns.QuestOn(q) return any(q, onLog) end
function ns.QuestReady(q) return any(q, ready) end
function ns.Count(item, bank) return C_Item.GetItemCount(item, bank or false) or 0 end
-- Reputation, counted from the start of Neutral. "Friendly, 2300 to Honored" for the text.
function ns.RepWith(faction)
    local data = C_Reputation.GetFactionDataByID(faction)
    return data and data.currentStanding or 0
end
function ns.Thousands(n)
    n = math.floor(n)
    return n >= 1000 and ("%d,%03d"):format(math.floor(n / 1000), n % 1000) or tostring(n)
end
local STANDING = { { 42000, "Exalted" }, { 21000, "Revered" }, { 9000, "Honored" }, { 3000, "Friendly" }, { 0, "Neutral" } }
function ns.Standing(faction)
    local rep, above = ns.RepWith(faction), nil
    for _, s in ipairs(STANDING) do
        if rep >= s[1] then return s[2] .. (above and (", %s to %s"):format(ns.Thousands(above[1] - rep), above[2]) or "") end
        above = s
    end
    return ("Below Neutral by %s"):format(ns.Thousands(-rep))
end
ns.names = {} -- item names the guides bring along, used until the game has loaded its own
function ns.Print(text) print("|cffffc83dAttunePath|r: " .. text) end

-- Guide packs -----------------------------------------------------------------------------------------

function ns.RegisterGuide(guide) ns.guides[guide.id] = guide end

-- Every installed pack, found by its X-AttunePath-Guide line, loaded or not. Unticked in the AddOns list = left out.
local function enabled(folder)
    local state = C_AddOns.GetAddOnEnableState
    return not state or state(folder, UnitName("player")) ~= 0
end
function ns.Packs()
    if ns.packs then return ns.packs end
    ns.packs = {}
    for i = 1, C_AddOns.GetNumAddOns() do
        local id = C_AddOns.GetAddOnMetadata(i, "X-AttunePath-Guide")
        if id and id ~= "" and enabled((C_AddOns.GetAddOnInfo(i))) then
            ns.packs[#ns.packs + 1] = {
                id = id, folder = C_AddOns.GetAddOnInfo(i),
                title = C_AddOns.GetAddOnMetadata(i, "X-AttunePath-Title") or id,
                levels = C_AddOns.GetAddOnMetadata(i, "X-AttunePath-Levels") or "",
                notes = C_AddOns.GetAddOnMetadata(i, "Notes") or "",
                icon = C_AddOns.GetAddOnMetadata(i, "IconTexture"),
                order = tonumber((C_AddOns.GetAddOnMetadata(i, "X-AttunePath-Order"))),
                shared = (C_AddOns.GetAddOnMetadata(i, "X-AttunePath-Shared") or "") ~= "",
                commands = " " .. (C_AddOns.GetAddOnMetadata(i, "X-AttunePath-Commands") or "") .. " ",
            }
        end
    end
    table.sort(ns.packs, function(a, b)
        local x, y = a.order or tonumber(a.levels:match("^%d+")) or 0, b.order or tonumber(b.levels:match("^%d+")) or 0
        if x ~= y then return x < y end
        return a.title < b.title
    end)
    return ns.packs
end
function ns.Pack(id)
    for _, pack in ipairs(ns.Packs()) do if pack.id == id then return pack end end
end

-- Guides can also be turned off in the Guides tab. Picking one again turns it back on.
function ns.IsOff(id) return ns.db.off[id] == true end

-- Shared guides run over the same ground. "together" is all of them that are on, as one route.
local TOGETHER = "together"
ns.TOGETHER = TOGETHER
function ns.SharedPacks()
    local list = {}
    for _, pack in ipairs(ns.Packs()) do if pack.shared and not ns.IsOff(pack.id) then list[#list + 1] = pack end end
    return list
end
local function available(id)
    if id == TOGETHER then return #ns.SharedPacks() > 1 end
    return id ~= nil and ns.Pack(id) ~= nil and not ns.IsOff(id)
end
ns.Available = available

local function firstPack()
    if UnitLevel("player") < 55 and available("level") then return "level" end
    if available(TOGETHER) then return TOGETHER end
    local shared = ns.SharedPacks()[1]
    if shared then return shared.id end
    for _, pack in ipairs(ns.Packs()) do if not ns.IsOff(pack.id) then return pack.id end end
end
function ns.TurnOff(id)
    if not ns.Pack(id) then return end
    local together = ns.guide and ns.guide.id == TOGETHER and ns.Pack(id).shared
    ns.db.off[id] = true
    if together or (ns.guide and ns.guide.id == id) then
        local other = together and available(TOGETHER) and TOGETHER or together and (ns.SharedPacks()[1] or {}).id
            or firstPack()
        if other then ns.Activate(other) return end
        ns.ResetWaypoint()
        ns.guide, ns.members, ns.route, ns.state, ns.db.guide = nil, nil, nil, nil, nil
    end
    ns.UpdateUI()
end

-- Loads a pack and builds its route. Every step remembers its guide (step.g).
local function load(pack)
    if not ns.guides[pack.id] then
        local ok, reason = C_AddOns.LoadAddOn(pack.folder)
        if not ns.guides[pack.id] then
            ns.Print(("could not load %s%s. Check that it is enabled in the AddOns list."):format(pack.title,
                not ok and reason and (" (" .. tostring(reason) .. ")") or ""))
            return nil
        end
    end
    local guide = ns.guides[pack.id]
    local route = guide.build(ns.faction, ns.class)
    if not route or (#route == 0 and not guide.mayBeEmpty) then
        ns.Print(pack.title .. " has no route for this character.")
        return nil
    end
    if route[1] and route[1].order then table.sort(route, function(a, b) return a.order < b.order end) end
    guide.items = {} -- quest -> the steps that collect items for it, so its hand-in can check them again
    for _, stop in ipairs(route) do
        for _, step in ipairs(stop.steps) do
            step.g = guide
            if step.i and (not step.opt or step.later) then
                guide.items[step.q] = guide.items[step.q] or {}
                table.insert(guide.items[step.q], step)
            end
        end
    end
    return guide, route
end

-- One route out of several. Stops with the same `order` are the same trip and become one stop; inside it,
-- steps go by `late` (0 when left out), then in the order they were written.
local function join(routes)
    local stops, at, count = {}, {}, 0
    for _, route in ipairs(routes) do
        for i, stop in ipairs(route) do
            local order = stop.order or i
            local one = at[order]
            if not one then
                one = { order = order, title = stop.shared or stop.title, named = stop.shared ~= nil, tips = {}, steps = {}, from = 0, extra = true }
                at[order], stops[#stops + 1] = one, one
            elseif stop.shared then
                if not one.named then one.title, one.named = stop.shared, true end
            elseif not one.named then
                one.title = one.title .. " + " .. stop.title
            end
            one.from = one.from + 1
            one.extra = one.extra and stop.extra
            one.alone = one.alone or stop.title
            if stop.tip then one.tips[#one.tips + 1] = stop.tip end
            for _, step in ipairs(stop.steps) do
                count = count + 1
                step.n = count
                one.steps[#one.steps + 1] = step
            end
        end
    end
    table.sort(stops, function(a, b) return a.order < b.order end)
    for _, stop in ipairs(stops) do
        if stop.from == 1 then stop.title = stop.alone else table.insert(stop.tips, 1, "One trip for more than one guide.") end
        stop.tip = #stop.tips > 0 and table.concat(stop.tips, " ") or nil
        table.sort(stop.steps, function(a, b)
            if (a.late or 0) ~= (b.late or 0) then return (a.late or 0) < (b.late or 0) end
            return a.n < b.n
        end)
    end
    return stops
end

local function together()
    local guide, members, routes = { id = TOGETHER, title = "Together", chains = {}, tabs = {} }, {}, {}
    for _, pack in ipairs(ns.SharedPacks()) do
        local one, route = load(pack)
        if one then
            members[#members + 1], routes[#routes + 1] = one, route
            for _, c in ipairs(one.chains) do guide.chains[#guide.chains + 1] = c end
            for _, t in ipairs(one.tabs or {}) do
                t.group = one.short or one.title
                guide.tabs[#guide.tabs + 1] = t
            end
        end
    end
    if #members == 0 then return nil end
    return guide, join(routes), members
end

local findTwins
function ns.Activate(id)
    if not id then return false end
    local guide, route, members
    ns.wantedId = id -- for a guide that plans differently on its own
    if id == TOGETHER then
        if not available(id) then return false end
        guide, route, members = together()
    else
        local pack = ns.Pack(id)
        if not pack then return false end
        ns.db.off[id] = nil
        guide, route = load(pack)
        members = { guide }
        for _, t in ipairs(guide and guide.tabs or {}) do t.group = "Reference" end
    end
    if not guide then return false end
    ns.guide, ns.route, ns.members, ns.open, ns.state = guide, route, members, {}, nil
    findTwins()
    ns.tabs = {}
    for _, one in ipairs(members) do
        if one.needs and #ns.tabs == 0 then ns.tabs[1] = { id = "shopping", label = "Shopping", draw = ns.DrawShopping } end
    end
    for _, t in ipairs(guide.tabs or {}) do ns.tabs[#ns.tabs + 1] = t end
    if ns.started and ns.db.guide ~= id then ns.db.picked = true end -- the player's own choice, kept at any level
    ns.db.guide = id
    ns.ResetWaypoint()
    for _, one in ipairs(members) do if one.enter then one.enter() end end
    ns.Refresh()
    return true
end

-- Steps -------------------------------------------------------------------------------------------------

function ns.Place(step)
    if type(step.at) == "table" then return step.at end
    return step.g and step.g.places and step.g.places[step.at]
end

local function key(step)
    if step.g.key then return step.g.key(step) end
    if step.done then return step.key end
    local function id(q) return type(q) == "table" and q[1] or q or 0 end
    return table.concat({ id(step.t), id(step.a), id(step.o), step.i and step.i[1] or 0 }, ":")
end

-- One objective of a quest, recognised by its name in the quest log text. "Murloc" is also in "Murloc
-- Hunter slain: 0/7", so the closest text wins, and of two equal ones the unfinished one.
local function ownObjective(quest, part)
    if type(quest) ~= "number" or not onLog(quest) then return nil end
    part = part:lower()
    local best, size
    for _, objective in ipairs(C_QuestLog.GetQuestObjectives(quest) or {}) do
        if objective.text and objective.text:lower():find(part, 1, true) then
            local length = #objective.text:gsub("%d", "")
            if not best or length < size or (length == size and best.finished) then best, size = objective, length end
        end
    end
    return best
end

-- The same quest step in two guides is shown once: the optional one gives way to the main one, then a guide that `yields`.
function findTwins()
    local first = {}
    for _, stop in ipairs(ns.route) do
        for _, step in ipairs(stop.steps) do
            step.twin, step.stop = nil, stop
            if step.a or step.t or step.o then
                local k = key(step)
                local other = first[k]
                if not other then first[k] = step
                elseif other.g ~= step.g then
                    local mine = (step.opt and 2 or 0) + (step.g.yields and 1 or 0)
                    local its = (other.opt and 2 or 0) + (other.g.yields and 1 or 0)
                    if mine < its then other.twin, first[k] = step, step else step.twin = other end
                end
            end
        end
    end
end
local function hidden(step, stop)
    if step.g.hidden and step.g.hidden(step, stop) then return true end
    local twin = step.twin
    return twin ~= nil and not (twin.g.hidden and twin.g.hidden(twin, twin.stop))
end

function ns.IsDone(step)
    if ns.db.skip[key(step)] then return true end
    if step.done then return step.done() end
    if step.lvl then return UnitLevel("player") >= step.lvl end
    if step.a then return ns.QuestOn(step.a) or ns.QuestDone(step.a) end
    if step.t then return ns.QuestDone(step.t) end
    if step.o then
        if ns.QuestDone(step.o) or ns.QuestReady(step.o) then return true end
        local own = step.part and ownObjective(step.o, step.part)
        return own and own.finished or false
    end
    return ns.QuestDone(step.q) or ns.QuestReady(step.q) or ns.Count(step.i[1]) >= step.i[2]
end

function ns.ToggleSkip(step)
    local k = key(step)
    ns.db.skip[k] = not ns.db.skip[k] or nil
    ns.Refresh()
end
function ns.IsSkipped(step) return ns.db.skip[key(step)] == true end

-- What you are short of. need = { items = { { id, amount, name } }, gold = 20, rep = { faction, standing, "Honored with X" } },
-- or a function that returns that. Gives nil, or a list of { text, item = , amount = , gold = , rep = }.
local function short(need, items)
    if type(need) == "function" then need = need() end
    local list, seen = {}, {}
    local function item(id, amount, name)
        local have = ns.Count(id)
        if seen[id] or have >= amount or (amount == 1 and C_Item.IsEquippedItem(id)) then return end
        seen[id] = true
        local bank = math.min(amount - have, ns.Count(id, true) - have)
        list[#list + 1] = { (amount > 1 and (amount - have) .. " " or "") .. ns.ItemName(id, name)
            .. (bank > 0 and (amount > 1 and " (" .. bank .. " in your bank)" or " (in your bank)") or ""), item = id, amount = amount }
    end
    for _, i in ipairs(items or {}) do item(i[1], i[2], i[3]) end
    if need then
        for _, i in ipairs(need.items or {}) do item(i[1], i[2], i[3]) end
        if need.rep then
            local data = C_Reputation.GetFactionDataByID(need.rep[1])
            local left = need.rep[2] - (data and data.currentStanding or 0)
            if left > 0 then list[#list + 1] = { ("%s (%d to go)"):format(need.rep[3], left), rep = need.rep } end
        end
        if need.gold and need.gold > 0 and GetMoney() < need.gold * 10000 then
            list[#list + 1] = { ("%dg (you have %s)"):format(need.gold, ns.Money(GetMoney())), gold = need.gold }
        end
    end
    return #list > 0 and list or nil
end

-- What still stops a step you could otherwise do now. Hand-ins also check the items their quest collected on the way,
-- except items you ticked by hand.
function ns.Missing(step)
    local items = {}
    for _, q in ipairs(type(step.t) == "table" and step.t or { step.t }) do
        if ns.QuestOn(q) then
            for _, one in ipairs(step.g.items[q] or {}) do
                if not ns.IsSkipped(one) then items[#items + 1] = { one.i[1], one.i[2] } end
            end
        end
    end
    return short(step.need, items)
end
-- Pieces to hand in that you are still wearing: they have to be in your bags.
local function wearing(step)
    local list = {}
    for _, i in ipairs(step.t and type(step.need) == "table" and step.need.items or {}) do
        if C_Item.IsEquippedItem(i[1]) then list[#list + 1] = ns.ItemName(i[1], i[3]) end
    end
    return #list > 0 and list or nil
end

local function allDone(quests)
    for _, id in ipairs(quests) do if not ns.QuestDone(id) then return false end end
    return true
end

-- Works out the whole state: which steps are done, which can be done now,
-- the current stop, the next step of another chain, and what else can be
-- done on the map the player is on. A step you lack something for is held back: the route goes on with what you can do.
-- Stops marked `extra` are optional as a whole: they go after the main ones.
function ns.Evaluate()
    local guide = ns.guide
    local state = { stops = {}, done = {}, total = {}, nearby = {}, blocked = {} }
    local clear = {} -- every earlier step of the chain is done
    for _, chain in ipairs(guide.chains) do state.done[chain.id], state.total[chain.id], clear[chain.id] = 0, 0, true end
    for _, one in ipairs(ns.members) do if one.begin then one.begin() end end
    local first
    local extraStops = {}
    for _, stop in ipairs(ns.route) do
        local view = { stop = stop, steps = {}, left = 0 }
        for _, step in ipairs(stop.steps) do
            local c, own = step.c, step.g
            if not hidden(step, stop) then
                local done = ns.IsDone(step)
                local can, wait = false, nil
                if done then can = false
                elseif step.lvl then can = true
                elseif step.t then can = ns.QuestOn(step.t) or (step.a ~= nil and ns.QuestDone(step.t))
                elseif step.after and not allDone(step.after) then can = false
                elseif step.done then can = true
                elseif step.o then can = ns.QuestOn(step.o)
                elseif step.i then can = step.par or ns.QuestOn(step.q)
                elseif own.canAccept then can, wait = own.canAccept(step)
                else can = step.par or step.after ~= nil or clear[c] end
                local missing = can and ns.Missing(step) or nil
                local row = { step = step, done = done, can = can and not missing or false, wait = wait, view = view, missing = missing }
                if row.can then
                    row.bring = step.bring and short(step.bring)
                    row.wearing = wearing(step)
                end
                if missing and not step.opt then state.held = state.held or row end
                if not step.opt and not done and (missing or wait) then state.blocked[#state.blocked + 1] = row end
                view.steps[#view.steps + 1] = row
                if not step.opt then state.total[c] = state.total[c] + 1 end
                if done then
                    if not step.opt then state.done[c] = state.done[c] + 1 end
                else
                    if not step.opt then view.left = view.left + 1 end
                    if not step.par then clear[c] = false end
                    first = first or (not step.opt and row) or nil
                    if not step.opt and not state.current then
                        if row.can then state.current = row elseif wait then view.wait = view.wait or row end
                    end
                end
            end
        end
        state.current = state.current or view.wait -- nothing else to do here until then
        if #view.steps > 0 then
            view.extra = stop.extra
            local list = stop.extra and extraStops or state.stops
            list[#list + 1] = view
            view.number = #list
        end
    end
    state.main, state.extra = #state.stops, #extraStops
    for _, view in ipairs(extraStops) do state.stops[#state.stops + 1] = view end
    state.current = state.current or state.held or first
    if state.current then
        local here = C_Map.GetBestMapForUnit("player")
        local extras = {}
        for _, view in ipairs(state.stops) do
            if view ~= state.current.view then
                for _, row in ipairs(view.steps) do
                    if row.can then
                        if not state.other and not row.step.opt and row.step.c ~= state.current.step.c then state.other = row end
                        local place = ns.Place(row.step)
                        if here and place and place[1] == here and not (row.step.g.notNearby and row.step.g.notNearby(row.step)) then
                            local list = row.step.opt and extras or state.nearby
                            list[#list + 1] = row
                        end
                    end
                end
            end
        end
        for _, row in ipairs(extras) do state.nearby[#state.nearby + 1] = row end
    end
    return state
end

-- Live progress, e.g. "7/15", or the quest's unfinished objectives.
function ns.Progress(step)
    if step.count then return step.count() end
    if step.i then
        return step.i[2] > 1 and ("%d/%d"):format(math.min(ns.Count(step.i[1]), step.i[2]), step.i[2]) or nil
    end
    if not step.o then return nil end
    local id = step.o
    if type(id) == "table" then
        for _, one in ipairs(step.o) do if onLog(one) then id = one end end
        if type(id) == "table" then id = id[1] end
    end
    if not onLog(id) then return nil end
    local own = step.part and ownObjective(id, step.part)
    if own then return own.text:match("%d+/%d+") end
    local parts = {}
    for _, objective in ipairs(C_QuestLog.GetQuestObjectives(id) or {}) do
        if not objective.finished and objective.text and objective.text ~= "" then
            parts[#parts + 1] = objective.text
        end
    end
    return (#parts > 0 and table.concat(parts, "; ")) or nil
end

-- Waypoints ------------------------------------------------------------------------------------------

local waypoint, waypointAt, autoStep, lastStep
local function clearWaypoint()
    if type(waypoint) == "table" and TomTom and TomTom.RemoveWaypoint then
        pcall(TomTom.RemoveWaypoint, TomTom, waypoint)
    end
    waypoint, waypointAt = nil, nil
end
function ns.ResetWaypoint()
    clearWaypoint()
    autoStep, lastStep = nil, nil
end

function ns.SetWaypoint(step, manual)
    if manual and step and step.tab then ns.ShowTab(step.tab) return end
    local place = step and ns.Place(step)
    if waypointAt == place and not manual then return end
    clearWaypoint()
    if not place then
        if manual then ns.Print(step and "this step has no fixed spot." or "there is no step to point at right now.") end
        return
    end
    waypointAt = place
    if not place[2] then
        -- Spot unknown: the game's own quest tracking may know the area.
        if manual and ns.FocusInQuestie(step) then ns.Print("anywhere in " .. place[4] .. ". Questie shows the spots on your map.")
        elseif type(step.o) == "number" and onLog(step.o) then C_SuperTrack.SetSuperTrackedQuestID(step.o)
        elseif manual then ns.Print("anywhere in " .. place[4] .. ".") end
        return
    end
    local map, x, y = place[1], place[2] / 100, place[3] / 100
    if TomTom and TomTom.AddWaypoint then
        local ok, uid = pcall(TomTom.AddWaypoint, TomTom, map, x, y,
            { title = place[4], from = ADDON, persistent = false, silent = true, crazy = true })
        if ok and uid then waypoint = uid return end
    end
    if C_Map.CanSetUserWaypointOnMap(map) then
        C_Map.SetUserWaypoint(UiMapPoint.CreateFromCoordinates(map, x, y))
        C_SuperTrack.SetSuperTrackedUserWaypoint(true)
    elseif manual then
        ns.Print(("%s: %.1f, %.1f"):format(place[4], place[2], place[3]))
    end
end

-- Shopping -------------------------------------------------------------------------------------------

-- What the guides showing still need, added up per item, so a stack two guides want is not counted twice.
-- A guide's needs() returns { { id, amount, note, done, opt = not required } }. must = the part that is required.
function ns.Needs()
    local list, by = {}, {}
    for _, one in ipairs(ns.members or {}) do
        for _, n in ipairs(one.needs and one.needs() or {}) do
            local item = by[n[1]]
            if not item then
                item = { id = n[1], need = 0, must = 0, notes = {}, name = n.name }
                by[n[1]], list[#list + 1] = item, item
            end
            if not n[4] then
                item.need = item.need + n[2]
                if not n.opt then item.must = item.must + n[2] end
                item.notes[#item.notes + 1] = { n[2], n[3] }
            end
        end
    end
    return list, by
end

-- Refresh ------------------------------------------------------------------------------------------------

local queued
local waiting = setmetatable({}, { __mode = "k" }) -- steps held back at the last look
function ns.Refresh()
    if queued or not ns.route then return end
    queued = true
    C_Timer.After(0.2, function()
        queued = false
        if not ns.guide then return end -- turned off meanwhile
        for _, one in ipairs(ns.members) do if one.refresh then one.refresh() end end
        ns.state = ns.Evaluate()
        -- Only when the step changes, so a waypoint you clicked yourself stays.
        local current = ns.state.current
        local step = ns.db.auto and current and not current.missing and current.step or nil
        for _, view in ipairs(ns.state.stops) do
            for _, row in ipairs(view.steps) do
                if row.can and waiting[row.step] then ns.Print("|cff40ff40you have everything for:|r " .. row.step.text) end
                waiting[row.step] = row.missing and not row.step.opt or nil
            end
        end
        local before = lastStep
        lastStep = ns.state.current and ns.state.current.step
        if before and before ~= lastStep and before.i and ns.IsDone(before) and not ns.IsSkipped(before) then
            ns.Print("|cff40ff40done:|r " .. before.text)
        end
        ns.FollowInQuestie(lastStep) -- before the waypoint, so the arrow points at the waypoint
        if step ~= autoStep then
            autoStep = step
            if ns.db.auto then ns.SetWaypoint(step) end
        end
        ns.UpdateUI()
    end)
end

-- The game loads the name of an item you have not seen yet only when asked. Ask once, and draw again when it is there.
local asked, awaited = {}, {}
function ns.WantName(id)
    if asked[id] then return end
    asked[id], awaited[id] = true, true
    C_Item.RequestLoadItemDataByID(id)
end

-- Tooltip notes from the guides showing, e.g. "keep this item".
local function hookTooltips()
    if not (TooltipDataProcessor and Enum and Enum.TooltipDataType) then return end
    TooltipDataProcessor.AddTooltipPostCall(Enum.TooltipDataType.Item, function(tooltip, data)
        if tooltip ~= GameTooltip or not data or (issecretvalue and issecretvalue(data.id)) or type(data.id) ~= "number"
            or not ns.guide then return end
        for _, one in ipairs(ns.members) do
            local note = one.tooltip and one.tooltip(data.id)
            if note then tooltip:AddLine("|cffffc83dAttunePath:|r " .. note, 1, 1, 1, true) end
        end
    end)
end

local function start()
    local _, class = UnitClass("player")
    ns.class, ns.faction = class, UnitFactionGroup("player")
    ns.BuildUI()
    hookTooltips()
    local wanted = ns.db.guide
    if not available(wanted) then wanted = firstPack() end
    -- The first version saved the endgame guides for every character, so a low one may have them without picking them.
    if wanted == TOGETHER and not ns.db.picked and firstPack() == "level" then
        wanted = "level"
        ns.Print("showing the Leveling guide, because you are level " .. UnitLevel("player") .. ". /ap together goes back.")
    end
    if not wanted then
        if #ns.Packs() == 0 then ns.Print("no guide packs found. Install or enable one in the AddOns list.") end
        ns.UpdateUI()
        return
    end
    ns.Activate(wanted)
    ns.started = true
    if not ns.db.welcomed then
        ns.db.welcomed = true
        ns.Print("/ap opens the guide, /ap guides switches to another one. Drag the tracker to move it.")
    end
end

local events = CreateFrame("Frame")
events:SetScript("OnEvent", function(_, event, arg)
    if event == "PLAYER_REGEN_DISABLED" or event == "PLAYER_REGEN_ENABLED" then
        ns.SetFighting(event == "PLAYER_REGEN_DISABLED")
        return
    end
    if event == "ITEM_DATA_LOAD_RESULT" then
        if awaited[arg] then
            awaited[arg] = nil
            ns.Refresh()
        end
        return
    end
    if event == "ADDON_LOADED" then
        if arg ~= ADDON then return end
        AttunePathDB = AttunePathDB or {}
        ns.db = AttunePathDB
        ns.db.skip = ns.db.skip or {}
        ns.db.off = ns.db.off or {}
        ns.db.goals = ns.db.goals or {}
        -- Before 2.1, Onyxia and Tier 0.5 were one guide ("attune") with a filter.
        local filter = ns.db.chains or (ns.db.filter and ns.db.filter.attune)
        if ns.db.guide == "attune" or ns.db.chains then
            ns.db.guide = (filter == "ony" or filter == "t05") and filter or TOGETHER
        end
        if ns.db.off.attune then ns.db.off.ony, ns.db.off.t05, ns.db.off.attune = true, true, nil end
        ns.db.chains, ns.db.filter = nil, nil
        if ns.db.auto == nil then ns.db.auto = true end
        if ns.db.hud == nil then ns.db.hud = true end
    elseif event == "PLAYER_LOGIN" then
        start()
    else
        if event == "QUEST_TURNED_IN" and arg then turnedIn[arg] = weeklyReset() end
        ns.RunEvent(event, arg)
        if event == "PLAYER_LEVEL_UP" and arg == 55 and #ns.SharedPacks() > 0 and ns.guide and ns.guide.id == "level" then
            ns.Print("level 55! The endgame guides can start alongside leveling: /ap together. Back with /ap level.")
        end
        for _, one in ipairs(ns.members or {}) do if one.event then one.event(event, arg) end end
        ns.Refresh()
    end
end)
for _, event in ipairs({ "ADDON_LOADED", "PLAYER_LOGIN", "QUEST_ACCEPTED", "QUEST_REMOVED", "QUEST_TURNED_IN",
    "QUEST_LOG_UPDATE", "BAG_UPDATE_DELAYED", "ZONE_CHANGED_NEW_AREA", "UPDATE_FACTION", "PLAYER_LEVEL_UP",
    "PLAYER_XP_UPDATE", "PLAYER_ENTERING_WORLD", "PLAYER_EQUIPMENT_CHANGED", "PLAYER_MONEY", "ITEM_DATA_LOAD_RESULT",
    "PLAYER_REGEN_DISABLED", "PLAYER_REGEN_ENABLED" }) do
    events:RegisterEvent(event)
end

-- Settings, shared by the Options tab and the slash commands.
function ns.SetOption(name, value)
    ns.db[name] = value
    ns.UpdateUI()
    ns.Refresh()
end
function ns.ClearTicks()
    ns.db.skip = {}
    ns.UpdateUI()
    ns.Refresh()
end

local function command(text, again)
    if text == "" then ns.ToggleWindow() return end
    if text == "guides" or text == "guide" then ns.ShowTab("guides") return end
    if text == "options" or text == "option" or text == "config" then ns.ShowTab("options") return end
    text = text:match("^guide%s+(%S+)$") or text
    if text == "reps" or text == "reputation" then text = "rep" end
    if text == TOGETHER or text == "both" or text == "attune" then
        if ns.Activate(available(TOGETHER) and TOGETHER or (ns.SharedPacks()[1] or {}).id) then
            ns.Print("now showing " .. ns.guide.title .. ".")
        else ns.Print("turn on Onyxia, Tier 0.5, Raid prep or Reputation first (/ap guides).") end
        return
    end
    local pack = ns.Pack(text)
    if pack then
        if ns.Activate(pack.id) then ns.Print("now showing " .. pack.title .. ".") end
        return
    end
    if text == "hud" then
        ns.SetOption("hud", not ns.db.hud)
        ns.Print("tracker " .. (ns.db.hud and "shown." or "hidden. /ap hud or the Options tab brings it back."))
        return
    elseif text == "baron" then ns.ToggleClock() return
    elseif text == "way" then ns.SetWaypoint(ns.state and ns.state.current and ns.state.current.step, true) return
    elseif text == "auto" then
        ns.SetOption("auto", not ns.db.auto)
        ns.Print("automatic waypoints " .. (ns.db.auto and "on." or "off."))
        return
    elseif text == "lock" then
        ns.SetOption("lock", not ns.db.lock or nil)
        ns.Print("tracker " .. (ns.db.lock and "locked." or "unlocked."))
        return
    elseif text:match("^scale") then
        local size = tonumber(text:match("^scale%s+([%d%.]+)$"))
        if size and size >= 0.5 and size <= 2 then
            ns.SetScale(size)
        else
            ns.Print("/ap scale 0.5 to 2, for example /ap scale 0.8")
        end
        return
    elseif text == "reset" then
        ns.ResetPlaces()
        ns.Print("tracker and window are back to normal. To clear the steps you ticked by hand, use /ap options.")
        return
    end
    -- Tabs of the active guide, else of the pack that has them.
    if ns.guide then
        for _, tab in ipairs(ns.tabs) do if tab.id == text then ns.ShowTab(text) return end end
    end
    if not again then
        for _, other in ipairs(ns.Packs()) do
            if text:match("^%w+$") and other.commands:find(" " .. text .. " ", 1, true) and ns.Activate(other.id) then
                command(text, true)
                return
            end
        end
    end
    local names = {}
    if available(TOGETHER) then names[1] = TOGETHER end
    for _, other in ipairs(ns.Packs()) do names[#names + 1] = other.id end
    ns.Print("/ap opens the guide. /ap options has the settings. /ap guides lists the guides" .. (#names > 0 and " (/ap " .. table.concat(names, ", /ap ") .. ")"
        or "") .. ". Also: hud, way, auto, lock, scale 0.8, baron, reset")
end
SLASH_ATTUNEPATH1, SLASH_ATTUNEPATH2 = "/ap", "/attunepath"
SlashCmdList.ATTUNEPATH = function(text)
    if not ns.db or not ns.faction then return end
    command((text or ""):lower():match("^%s*(.-)%s*$"))
end
-- The addon button by the minimap: left opens the window, right shows or hides the tracker.
function AttunePath_OnCompartmentClick(_, mouse)
    if not ns.faction then return end
    if type(mouse) == "table" then mouse = mouse.buttonName end
    if mouse == "RightButton" then ns.SetOption("hud", not ns.db.hud) else ns.ToggleWindow() end
end
function AttunePath_OnCompartmentEnter(_, frame)
    if not ns.faction or type(frame) ~= "table" then return end
    GameTooltip:SetOwner(frame, "ANCHOR_LEFT")
    GameTooltip:SetText(ns.guide and "AttunePath: " .. ns.guide.title or "AttunePath")
    local row = ns.state and ns.state.current
    if row then
        local place = ns.Place(row.step)
        GameTooltip:AddLine(row.step.text, 1, 1, 1, true)
        if place then GameTooltip:AddLine(place[4], 0.7, 0.7, 0.7, true) end
    end
    GameTooltip:AddLine("Click: open the guide. Right-click: show or hide the tracker.", 0.6, 0.6, 0.6, true)
    GameTooltip:Show()
end
function AttunePath_OnCompartmentLeave() GameTooltip:Hide() end

-- Bindings.xml: listed under AddOns in the game's Key Bindings, without a key until you set one.
BINDING_HEADER_ATTUNEPATH = "AttunePath"
BINDING_NAME_ATTUNEPATH_WINDOW = "Open or close the guide"
_G["BINDING_NAME_CLICK AttunePathItem1:LeftButton"] = "Use the first quest item"
_G["BINDING_NAME_CLICK AttunePathItem2:LeftButton"] = "Use the second quest item"
BINDING_NAME_ATTUNEPATH_TRACKER = "Show or hide the tracker"
BINDING_NAME_ATTUNEPATH_WAYPOINT = "Waypoint to the current step"
function AttunePath_OnKey(what)
    if not ns.faction then return end
    if what == "window" then ns.ToggleWindow()
    elseif what == "tracker" then ns.SetOption("hud", not ns.db.hud)
    else ns.SetWaypoint(ns.state and ns.state.current and ns.state.current.step, true) end
end
