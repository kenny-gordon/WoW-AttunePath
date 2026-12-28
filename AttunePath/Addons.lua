-- Links to other addons. Each one only works while that addon is there and only uses the calls it offers to others,
-- so AttunePath runs the same without them.
local ADDON, ns = ...

-- Questie: shows the spots of one quest on the map ("focus"), as its own tracker button does.
local function questie()
    local api = type(Questie) == "table" and Questie.API
    return type(api) == "table" and api.SetFocusQuest and api.ClearFocusQuest and api or nil
end
function ns.HasQuestie() return questie() ~= nil end

local function questOnLog(step)
    for _, q in ipairs({ step.o or false, step.q or false, step.t or false }) do
        for _, id in ipairs(type(q) == "table" and q or { q or nil }) do
            if type(id) == "number" and ns.QuestOn(id) then return id end
        end
    end
end

-- Ends our own focus only. One the player set in Questie stays.
local function unfocus(api)
    if not ns.db.focus then return end
    local char = Questie.db and Questie.db.char
    if char and char.TrackerFocus == ns.db.focus then pcall(api.ClearFocusQuest) end
    ns.db.focus = nil
end

function ns.FocusInQuestie(step)
    local api, quest = questie(), questOnLog(step)
    if not api or not api.isReady or not quest then return false end
    local ok, focused = pcall(api.SetFocusQuest, quest)
    if not (ok and focused) then return false end
    ns.db.focus = quest
    return true
end

-- Called on every refresh: follows the current step if that is turned on, and drops the focus of a step that is over.
local followed, tries = nil, 0
function ns.FollowInQuestie(step)
    local api = questie()
    if not api or not api.isReady then return end
    if step ~= followed then
        followed, tries = step, 0
        if not (ns.db.questie and step and questOnLog(step) == ns.db.focus) then unfocus(api) end
    end
    -- Questie may need a moment for a quest that was just accepted.
    if ns.db.questie and step and not ns.db.focus and tries < 5 and questOnLog(step) then
        tries = tries + 1
        ns.FocusInQuestie(step)
    end
end
function ns.SetFollowQuestie(on)
    local api = questie()
    ns.db.questie, tries = on or nil, 0
    if not on and api and api.isReady then unfocus(api) end
    ns.UpdateUI()
    ns.Refresh()
end

-- NeedRoll: opens its window on an item, quest, raid or faction. Its calls return false when they have no such page.
local function open(call, ...)
    if type(call) ~= "function" then return false end
    local ok, shown = pcall(call, ...)
    return ok and shown == true
end
function ns.HasNeedRoll() return type(NeedRoll_ShowItem) == "function" end
function ns.ItemInNeedRoll(id)
    if not open(NeedRoll_ShowItem, id) then ns.Print("NeedRoll does not list where " .. ns.ItemName(id) .. " comes from.") end
end
function ns.StepInNeedRoll(step)
    for _, q in ipairs({ step.o or false, step.q or false, step.t or false, step.a or false }) do
        for _, id in ipairs(type(q) == "table" and q or { q or nil }) do
            if type(id) == "number" and open(NeedRoll_ShowQuest, id) then return end
        end
    end
    local item = step.i and step.i[1] or (type(step.info) == "number" and step.info)
    if item and open(NeedRoll_ShowItem, item) then return end
    ns.Print("NeedRoll has no page for this step.")
end
-- Clickable line for a list: the loot of a raid or the rewards of a faction.
function ns.NeedRollLine(list, indent, kind, name)
    if not ns.HasNeedRoll() then return end
    list:Add("|cffffd100" .. (kind == "faction" and "Rewards" or "Loot") .. " in NeedRoll|r", indent, { tip = "Opens NeedRoll on " .. name,
        click = function()
            local call
            if kind == "faction" then call = NeedRoll_ShowFaction else call = NeedRoll_ShowLoot end
            if not open(call, name) then ns.Print("NeedRoll has no page for " .. name .. ".") end
        end })
end

-- Auctionator: the price at the last auction house scan, in copper, or nil.
local function auctionator()
    local api = type(Auctionator) == "table" and type(Auctionator.API) == "table" and Auctionator.API.v1
    return type(api) == "table" and api.GetAuctionPriceByItemID or nil
end
function ns.HasAuctionator() return auctionator() ~= nil end
function ns.Price(id)
    local call = auctionator()
    if not call then return nil end
    local ok, price = pcall(call, ADDON, id)
    return ok and type(price) == "number" and price > 0 and price or nil
end
function ns.Money(copper)
    if copper >= 10000 then
        local silver = math.floor(copper / 100) % 100
        return math.floor(copper / 10000) .. "g" .. (copper < 100000 and silver > 0 and " " .. silver .. "s" or "")
    end
    return copper >= 100 and math.floor(copper / 100) .. "s" or math.floor(copper) .. "c"
end
