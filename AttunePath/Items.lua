-- Buttons for quest items beside the tracker, as the game's own quest tracker has them: click one to use the item.
-- The game does not let addons change such buttons in combat, so they follow your steps again when the fight is over.
-- They hang on the screen and not on the tracker, or the tracker itself could not change in combat either.
local _, ns = ...
local MOST, SIZE, GAP = 3, 36, 4
local buttons = {}
local shown = 0

-- The item the game ties to a quest in your log.
local function questItem(quest)
    if not GetQuestLogSpecialItemInfo or not ns.QuestOn(quest) then return end
    local index = C_QuestLog.GetLogIndexForQuestID(quest)
    if not index or index <= 0 then return end
    local link, _, _, afterwards = GetQuestLogSpecialItemInfo(index)
    if link and (afterwards or not ns.QuestReady(quest)) then return tonumber(link:match("item:(%d+)")) end
end

-- Items to use for a step that you carry: the ones it names itself (use = id or a list), then those of its quests.
function ns.StepItems(step)
    local list = {}
    local function add(id) if id and ns.Count(id) > 0 then list[#list + 1] = id end end
    for _, id in ipairs(type(step.use) == "table" and step.use or { step.use }) do add(id) end
    for _, field in ipairs({ "o", "t" }) do
        local quests = step[field]
        for _, quest in ipairs(type(quests) == "table" and quests or { quests }) do add(questItem(quest)) end
    end
    return list
end

-- What the tracker is about: the step to do now, the rest of its stop, then what else is in this zone.
local function wanted(state)
    local list, seen = {}, {}
    local function add(row)
        if row.done or not row.can then return end
        for _, id in ipairs(ns.StepItems(row.step)) do
            if not seen[id] and #list < MOST then
                seen[id] = true
                list[#list + 1] = { id, row.step }
            end
        end
    end
    if state.current then
        add(state.current)
        for _, row in ipairs(state.current.view.steps) do add(row) end
    end
    for _, row in ipairs(state.nearby) do add(row) end
    return list
end

local function cooldown(b)
    local get = C_Container and C_Container.GetItemCooldown or C_Item.GetItemCooldown
    if not get then return end
    local start, length = get(b.id)
    if start and length then b.cooldown:SetCooldown(start, length) end
end

local function make(i)
    local b = CreateFrame("Button", "AttunePathItem" .. i, UIParent, "SecureActionButtonTemplate")
    b:SetSize(SIZE, SIZE)
    b:SetFrameStrata("MEDIUM")
    b:RegisterForClicks("AnyUp")
    b:SetAttribute("useOnKeyDown", false)
    b:SetAttribute("type1", "item")
    local back = b:CreateTexture(nil, "BACKGROUND")
    back:SetAllPoints()
    back:SetColorTexture(1, 0.78, 0.24, 1)
    b.icon = b:CreateTexture(nil, "ARTWORK")
    b.icon:SetPoint("TOPLEFT", 1, -1)
    b.icon:SetPoint("BOTTOMRIGHT", -1, 1)
    b.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
    local glow = b:CreateTexture(nil, "HIGHLIGHT")
    glow:SetAllPoints()
    glow:SetColorTexture(1, 1, 1, 0.2)
    b.cooldown = CreateFrame("Cooldown", nil, b, "CooldownFrameTemplate")
    b.cooldown:SetAllPoints(b.icon)
    b.count = b:CreateFontString(nil, "OVERLAY", "NumberFontNormal")
    b.count:SetPoint("BOTTOMRIGHT", -2, 2)
    b:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        GameTooltip:SetItemByID(self.id)
        GameTooltip:AddLine("|cffffc83dAttunePath:|r " .. self.step.text, 1, 1, 1, true)
        GameTooltip:Show()
    end)
    b:SetScript("OnLeave", function() GameTooltip:Hide() end)
    b:Hide()
    return b
end

-- Shows the buttons beside the tracker, on the side that has room. Called whenever the tracker is drawn or moved.
function ns.UpdateItems()
    for i = 1, shown do -- numbers may change at any time
        local b = buttons[i]
        local count = ns.Count(b.id)
        b.count:SetText(count > 1 and count or "")
        cooldown(b)
    end
    if InCombatLockdown() then return end
    local hud = AttunePathTracker
    local list = ns.TrackerWanted() and not ns.db.noItems and ns.guide and ns.state and wanted(ns.state) or {}
    local left, right, top = hud:GetLeft(), hud:GetRight(), hud:GetTop()
    if not (left and right and top) then list = {} end
    shown = #list
    for i = 1, math.max(#list, #buttons) do
        local one = list[i]
        local b = buttons[i] or make(i)
        buttons[i] = b
        if one then
            local scale, down = hud:GetScale(), top - (i - 1) * (SIZE + GAP)
            b.id, b.step = one[1], one[2]
            b:SetAttribute("item1", "item:" .. b.id)
            b.icon:SetTexture(C_Item.GetItemIconByID(b.id))
            local count = ns.Count(b.id)
            b.count:SetText(count > 1 and count or "")
            b:SetScale(scale)
            b:ClearAllPoints()
            if left >= SIZE + GAP then b:SetPoint("TOPRIGHT", UIParent, "BOTTOMLEFT", left - GAP, down)
            else b:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", right + GAP, down) end
            -- "Hide the tracker in combat" goes for the buttons too, and there only the game itself can hide them.
            if ns.db.calm then RegisterStateDriver(b, "visibility", "[combat] hide; show")
            else UnregisterStateDriver(b, "visibility") end
            b:Show()
            cooldown(b)
        else
            UnregisterStateDriver(b, "visibility")
            b:Hide()
        end
    end
end

local events = CreateFrame("Frame")
events:SetScript("OnEvent", function() if ns.db and AttunePathTracker then ns.UpdateItems() end end)
events:RegisterEvent("PLAYER_REGEN_ENABLED")
events:RegisterEvent("BAG_UPDATE_COOLDOWN")
