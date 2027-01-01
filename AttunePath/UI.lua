-- The tracker (small, always on) and the guide window: pages on the left (Route, the active guide's own, Guides, Options),
-- the page itself on the right. Everything is drawn flat, with the few colours below.
local _, ns = ...
local WIDTH, HEIGHT, NAV, HEAD = 760, 580, 150, 50
local PAGE, HUD_WIDTH = WIDTH - NAV - 40, 320
local WHITE = "Interface\\Buttons\\WHITE8X8"
local GOLD, BORDER, RAISED = { 1, 0.78, 0.24 }, { 0.22, 0.22, 0.27 }, { 1, 1, 1, 0.045 }
-- Marks in front of a line. As text they also work in the middle of one; at the start, a list draws its own box.
local TICK, OPEN = "|TInterface\\RaidFrame\\ReadyCheck-Ready:14|t ", "|TInterface\\Buttons\\UI-CheckBox-Up:14|t "
local NOW = "|TInterface\\ChatFrame\\ChatFrameExpandArrow:14|t " -- the step to do now
ns.TICK, ns.OPEN = TICK, OPEN
local marks = { [TICK] = "done", [OPEN] = "open", [NOW] = "now", ["- "] = "dot" }
local hud, window, tab
local currentY = 0 -- where the current stop sits in the Route page
local optionalY = 0 -- and where its optional part starts
tab = "overview"

-- Drawing ----------------------------------------------------------------------------------------------

local function block(parent, layer, colour, alpha)
    local t = parent:CreateTexture(nil, layer)
    t:SetColorTexture(colour[1], colour[2], colour[3], alpha or colour[4] or 1)
    return t
end
local function shade(frame, alpha)
    frame:SetBackdropColor(0.055, 0.058, 0.075, alpha)
    frame:SetBackdropBorderColor(BORDER[1], BORDER[2], BORDER[3], alpha > 0 and 1 or 0)
end
local function panel(frame, alpha)
    frame:SetBackdrop({ bgFile = WHITE, edgeFile = WHITE, edgeSize = 1 })
    shade(frame, alpha)
end
ns.Panel = panel
-- A flat button. b:Caption(text) sets its text, b:Light(on) marks it as chosen.
local function button(parent, width, height, onClick, left)
    local b = CreateFrame("Button", nil, parent)
    b:SetSize(width, height)
    b.back = block(b, "BACKGROUND", RAISED, left and 0 or 0.07)
    b.back:SetAllPoints()
    local glow = block(b, "HIGHLIGHT", { 1, 1, 1 }, 0.07)
    glow:SetAllPoints()
    b.bar = block(b, "ARTWORK", GOLD)
    b.bar:SetPoint("TOPLEFT")
    b.bar:SetPoint("BOTTOMLEFT")
    b.bar:SetWidth(2)
    b.bar:Hide()
    b.caption = b:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
    if left then b.caption:SetPoint("LEFT", 16, 0) else b.caption:SetPoint("CENTER") end
    b:SetScript("OnClick", onClick)
    function b:Caption(text) self.caption:SetText(text) end
    function b:Light(on)
        self.bar:SetShown(on)
        self.back:SetColorTexture(1, 1, 1, on and 0.07 or 0)
        self.caption:SetFontObject(on and "GameFontNormalSmall" or "GameFontHighlightSmall")
    end
    return b
end
-- A thin line that fills up as the guide gets done.
local function progressBar(frame, width)
    local back, fill = block(frame, "ARTWORK", { 1, 1, 1 }, 0.08), block(frame, "OVERLAY", GOLD)
    back:SetSize(width, 2)
    fill:SetHeight(2)
    fill:SetPoint("LEFT", back, "LEFT")
    function back:Fill(part)
        fill:SetShown(part ~= nil and part > 0)
        if part and part > 0 then fill:SetWidth(math.max(1, width * math.min(1, part))) end
    end
    return back
end
-- How much of the route is done, 0 to 1. Guides that never end, such as gold, have no such number.
local function partDone(state)
    if not state or ns.guide.progress then return nil end
    local done, total = 0, 0
    for id, n in pairs(state.total) do done, total = done + state.done[id], total + n end
    return total > 0 and done / total or nil
end
-- Where a frame is, measured from its top left corner, so it grows downwards and does not jump around.
local function cornerOf(frame)
    local left, top = frame:GetLeft(), frame:GetTop()
    if left and top then return { "TOPLEFT", "BOTTOMLEFT", left, top } end
    local point, _, relative, x, y = frame:GetPoint()
    return { point, relative, x, y }
end
local function chain(id)
    for _, c in ipairs(ns.guide.chains) do if c.id == id then return c end end
end
local function tag(step)
    if #ns.guide.chains < 2 then return "" end
    local c = chain(step.c)
    return ("|c%s%s|r  "):format(c.color, c.label)
end
function ns.ItemName(id, fallback)
    local name = C_Item.GetItemNameByID(id)
    if not name then ns.WantName(id) end
    return name or fallback or ns.names[id] or ("item " .. id)
end
function ns.ItemData(id)
    return { item = id, click = function()
        local _, link = C_Item.GetItemInfo(id)
        if link and IsModifiedClick() then HandleModifiedItemClick(link) end
    end }
end

-- A pool of text rows, laid out top to bottom. list:Add(text, indent, data, font, style)
-- data: tip, item, click. A line that starts with a tick, an open box or "- " gets that drawn beside it, so long lines
-- stay lined up. In the window, GameFontNormal without indent is a section title.
-- style: card (raised, for a stop or a guide), right (text at the end), sub (smaller text below), icon, now (highlighted),
-- fold ("+" or "-"), change (a function that gets -0.1 or 0.1 from the - and + buttons).
local function newRow(parent)
    local row = CreateFrame("Button", nil, parent)
    row:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    row.back = block(row, "BACKGROUND", RAISED)
    row.back:SetAllPoints()
    row.edge = block(row, "BORDER", GOLD)
    row.edge:SetPoint("TOPLEFT")
    row.edge:SetPoint("BOTTOMLEFT")
    row.edge:SetWidth(2)
    row.line = block(row, "BORDER", GOLD, 0.25)
    row.line:SetPoint("BOTTOMLEFT")
    row.line:SetPoint("BOTTOMRIGHT")
    row.line:SetHeight(1)
    -- the box in front: a frame, its inside, and a tick
    row.box = block(row, "ARTWORK", { 0.45, 0.45, 0.52 })
    row.box:SetSize(10, 10)
    row.inside = block(row, "OVERLAY", { 0.08, 0.08, 0.1 })
    row.inside:SetSize(8, 8)
    row.inside:SetPoint("CENTER", row.box, "CENTER")
    row.check = row:CreateTexture(nil, "OVERLAY")
    row.check:SetTexture("Interface\\RaidFrame\\ReadyCheck-Ready")
    row.check:SetSize(14, 14)
    row.icon = row:CreateTexture(nil, "ARTWORK")
    row.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
    row.icon:SetSize(32, 32)
    row.fold = row:CreateFontString(nil, "ARTWORK", "GameFontDisable")
    row.right = row:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
    row.right:SetJustifyH("RIGHT")
    row.label = row:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
    row.sub = row:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
    row.sub:SetPoint("TOPLEFT", row.label, "BOTTOMLEFT", 0, -4)
    for _, text in ipairs({ row.label, row.sub }) do
        text:SetJustifyH("LEFT")
        text:SetWordWrap(true)
        text:SetSpacing(2)
    end
    local glow = block(row, "HIGHLIGHT", { 1, 1, 1 }, 0.05)
    glow:SetAllPoints()
    row:SetScript("OnClick", function(self, mouse)
        local d = self.data
        if mouse == "RightButton" and d.item and ns.HasNeedRoll() then ns.ItemInNeedRoll(d.item)
        elseif d.click then d.click(mouse) end
    end)
    row:SetScript("OnEnter", function(self)
        local d = self.data
        if not d.item and not d.tip then return end
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        if d.item then
            GameTooltip:SetItemByID(d.item)
            if ns.HasNeedRoll() then GameTooltip:AddLine("Right-click: where to get it (NeedRoll)", 0.6, 0.6, 0.6) end
        else GameTooltip:SetText(d.tip, 1, 1, 1, 1, true) end
        GameTooltip:Show()
    end)
    row:SetScript("OnLeave", function() GameTooltip:Hide() end)
    return row
end
local function mark(row, kind, x, y)
    local boxed = kind == "open" or kind == "now" or kind == "dot"
    row.box:SetShown(boxed)
    row.inside:SetShown(kind == "open")
    row.check:SetShown(kind == "done")
    row.kind = kind
    if boxed then
        local size = kind == "open" and 10 or kind == "now" and 8 or 4
        row.box:SetSize(size, size)
        row.box:ClearAllPoints()
        row.box:SetPoint("CENTER", row, "TOPLEFT", x + 5, y)
        if kind == "now" then row.box:SetColorTexture(GOLD[1], GOLD[2], GOLD[3], 1)
        else row.box:SetColorTexture(0.45, 0.45, 0.52, 1) end
    end
    row.check:ClearAllPoints()
    row.check:SetPoint("CENTER", row, "TOPLEFT", x + 5, y)
end
local function newList(parent, width, sections)
    local list = { rows = {}, used = 0, y = 0 }
    function list:Begin() self.used, self.y = 0, 0 end
    function list:Add(text, indent, data, font, style)
        style = style or {}
        self.used = self.used + 1
        local row = self.rows[self.used]
        if not row then
            row = newRow(parent)
            self.rows[self.used] = row
        end
        local kind
        for prefix, name in pairs(marks) do
            if text:sub(1, #prefix) == prefix then kind, text = name, text:sub(#prefix + 1) break end
        end
        local section = sections and not style.card and indent == 0 and font == "GameFontNormal"
        if section and self.y > 0 then self.y = self.y + 6 end
        local wide, big = width - indent, font == "GameFontNormal" or font == "GameFontHighlight"
        local x, y, ending = style.card and 10 or style.now and 6 or 0, style.card and 7 or 3, style.card and 10 or 2
        row.data = data or {}
        row.back:SetShown(style.card or style.now or false)
        if style.now then row.back:SetColorTexture(GOLD[1], GOLD[2], GOLD[3], 0.08) else row.back:SetColorTexture(1, 1, 1, 0.045) end
        row.edge:SetShown(style.now or style.lit or false)
        row.line:SetShown(section or false)
        row.icon:SetShown(style.icon ~= nil)
        if style.icon then
            row.icon:SetTexture(style.icon)
            row.icon:SetPoint("TOPLEFT", x, -8)
            row.icon:SetAlpha(style.dim and 0.35 or 1)
            x = x + 44
        end
        row.fold:SetShown(style.fold ~= nil)
        if style.fold then
            row.fold:SetText(style.fold)
            row.fold:SetPoint("TOPLEFT", x, -y)
            x = x + 16
        end
        mark(row, kind, x, -y - (big and 6 or 5))
        if kind then x = x + 18 end
        row.right:SetShown(style.right ~= nil)
        if style.right then
            row.right:SetText(style.right)
            row.right:ClearAllPoints()
            row.right:SetPoint("TOPRIGHT", style.change and -30 or -ending, -y - (big and 1 or 0))
            ending = ending + math.ceil(row.right:GetStringWidth()) + 10
        end
        if style.change and not row.less then
            row.less = button(row, 18, 16, function(self) self:GetParent().change(-0.1) end)
            row.more = button(row, 18, 16, function(self) self:GetParent().change(0.1) end)
            row.less:Caption("-")
            row.more:Caption("+")
            row.more:SetPoint("TOPRIGHT", -2, -2)
            row.less:SetPoint("TOPRIGHT", -78, -2)
        end
        row.change = style.change
        if row.less then
            row.less:SetShown(style.change ~= nil)
            row.more:SetShown(style.change ~= nil)
        end
        if style.change then ending = 106 end
        row.label:SetFontObject(font or "GameFontHighlightSmall")
        row.label:ClearAllPoints()
        row.label:SetPoint("TOPLEFT", x, -y)
        row.label:SetWidth(wide - x - ending)
        row.label:SetText(text)
        local height = math.ceil(row.label:GetStringHeight()) + 2 * y
        row.sub:SetShown(style.sub ~= nil)
        if style.sub then
            row.sub:SetWidth(wide - x - 10)
            row.sub:SetText(style.sub)
            height = height + math.ceil(row.sub:GetStringHeight()) + 4
        end
        if style.icon then height = math.max(height, 48) end
        if section then height = height + 3 end
        row:ClearAllPoints()
        row:SetPoint("TOPLEFT", indent, -self.y)
        row:SetSize(wide, height)
        row:EnableMouse(data ~= nil)
        row:Show()
        self.y = self.y + height + (section and 5 or style.card and 4 or 0)
        return row
    end
    function list:Finish()
        for i = self.used + 1, #self.rows do self.rows[i]:Hide() end
        return self.y
    end
    return list
end

function ns.Names(list)
    local texts = {}
    for i, one in ipairs(list) do texts[i] = type(one) == "table" and one[1] or one end
    return table.concat(texts, ", ")
end
-- plain: under a heading that already says optional
local function stepText(row, plain)
    local step = row.step
    local progress = not row.done and ns.Progress(step)
    local text = step.text .. (progress and (" |cffffd100(" .. progress .. ")|r") or "")
    if row.done then
        return TICK .. "|cff7f7f7f" .. step.text .. (ns.IsSkipped(step) and " (ticked by you)" or "") .. "|r"
    end
    if step.opt and not step.later and not plain then text = text .. " |cff8fb4d8(optional)|r" end
    local function warn(label, list) if list then text = text .. " |cffff9040(" .. label .. ns.Names(list) .. ")|r" end end
    warn("missing: ", row.missing)
    warn("bring for this stop: ", row.bring)
    warn("take off first: ", row.wearing)
    if row.wait then text = text .. " |cffff9040(" .. row.wait .. ")|r" end
    local now = ns.state and ns.state.current == row
    return (now and NOW or OPEN) .. tag(step) .. ((row.can or row.missing) and text or ("|cffa0a0a0" .. text .. "|r"))
end
local function stepData(row)
    local place = ns.Place(row.step)
    local info = row.step.g.info and row.step.g.info(row.step)
    local where = place and place[4] .. (place[2] and (" (%.1f, %.1f)"):format(place[2], place[3]) or "") .. "\n" or ""
    return {
        tip = where .. (info and (info .. "\n") or "") .. "|cff9d9d9d" .. (row.step.tab and "Left-click: open the list" or place and "Left-click: waypoint" or "No fixed spot") .. "\nRight-click: tick or untick by hand"
            .. (ns.HasNeedRoll() and "\nShift-click: look it up in NeedRoll" or "") .. "|r",
        click = function(mouse)
            if mouse == "RightButton" then ns.ToggleSkip(row.step)
            elseif IsShiftKeyDown() and ns.HasNeedRoll() then ns.StepInNeedRoll(row.step)
            else ns.SetWaypoint(row.step, true) end
        end,
    }
end

-- For the Overview page: one step as the route shows it.
function ns.AddStep(list, row, indent)
    list:Add(stepText(row), indent, stepData(row), "GameFontHighlight", ns.state.current == row and { now = true } or nil)
end

-- Tracker ----------------------------------------------------------------------------------------------

function ns.PlaceHUD()
    hud:ClearAllPoints()
    local p = ns.db.point
    hud:SetScale(ns.db.scale or 1)
    if p then hud:SetPoint(p[1], UIParent, p[2], p[3], p[4]) else hud:SetPoint("TOPLEFT", UIParent, "TOPLEFT", 20, -260) end
    shade(hud, ns.db.alpha or 0.8)
end
local function placeWindow()
    window:ClearAllPoints()
    local p = ns.db.window
    window:SetScale(ns.db.windowScale or 1)
    if p then window:SetPoint(p[1], UIParent, p[2], p[3], p[4]) else window:SetPoint("CENTER") end
end
-- Offsets are in the frame's own scale, so they change with it to keep the frame where it is.
local function rescale(name, point, size)
    size = math.floor(math.max(0.5, math.min(2, size)) * 100 + 0.5) / 100
    local p, before = ns.db[point], ns.db[name] or 1
    if p then ns.db[point] = { p[1], p[2], p[3] * before / size, p[4] * before / size } end
    ns.db[name] = size
end
function ns.SetScale(size)
    rescale("scale", "point", size)
    ns.PlaceHUD()
    ns.UpdateUI()
end
function ns.SetWindowScale(size)
    rescale("windowScale", "window", size)
    placeWindow()
    ns.UpdateUI()
end
function ns.ResetPlaces()
    local db = ns.db
    db.point, db.scale, db.lock, db.small, db.alpha, db.window, db.windowScale = nil, nil, nil, nil, nil, nil, nil
    ns.PlaceHUD()
    placeWindow()
    ns.UpdateUI()
end

local function buildHUD()
    hud = CreateFrame("Frame", "AttunePathTracker", UIParent, "BackdropTemplate")
    hud:SetWidth(HUD_WIDTH)
    hud:SetClampedToScreen(true)
    hud:SetMovable(true)
    hud:EnableMouse(true)
    hud:RegisterForDrag("LeftButton")
    hud:SetScript("OnDragStart", function(self) if not ns.db.lock then self:StartMoving() end end)
    hud:SetScript("OnDragStop", function(self)
        self:StopMovingOrSizing()
        ns.db.point = cornerOf(self)
        ns.PlaceHUD()
        ns.UpdateItems()
    end)
    panel(hud, 0.8)
    hud.body = CreateFrame("Frame", nil, hud)
    hud.bar = progressBar(hud, HUD_WIDTH - 2)
    hud.bar:SetPoint("TOPLEFT", 1, -1)
    hud.body:SetPoint("TOPLEFT", 8, -8)
    hud.body:SetSize(HUD_WIDTH - 16, 10)
    hud.list = newList(hud.body, HUD_WIDTH - 16)
    hud.guide = button(hud, 62, 18, function() ns.ToggleWindow() end)
    hud.guide:SetPoint("BOTTOMRIGHT", -8, 8)
    hud.guide:Caption("Guide")
    hud.way = button(hud, 72, 18, function()
        ns.SetWaypoint(ns.state.current and ns.state.current.step, true)
    end)
    hud.way:SetPoint("RIGHT", hud.guide, "LEFT", -4, 0)
    hud.way:Caption("Waypoint")
    hud.size = button(hud, 50, 18, function()
        ns.db.small = not ns.db.small or nil
        ns.UpdateUI()
    end)
    hud.size:SetPoint("BOTTOMLEFT", 8, 8)
    ns.PlaceHUD()
end

local fighting = false
function ns.SetFighting(on)
    fighting = on
    if ns.db and ns.db.calm then ns.UpdateUI() end
end

-- Battlegrounds: nothing of the guides helps there, so the tracker and its item buttons stay away unless you ask for them.
local peek = false -- asked for in this battleground
local function awayHere()
    if ns.db.inBG then return false end
    local _, kind = GetInstanceInfo()
    return kind == "pvp" or kind == "arena"
end
function ns.TrackerWanted()
    if awayHere() then return peek end
    return ns.db.hud or false
end
-- The key, /ap hud and the button by the minimap. In a battleground they bring it back for that one only.
function ns.ToggleTracker()
    if awayHere() then
        peek = not peek
        ns.UpdateUI()
        return peek and "shown for this battleground." or "hidden for this battleground."
    end
    ns.SetOption("hud", not ns.db.hud)
    return ns.db.hud and "shown." or "hidden. /ap hud or the Options tab brings it back."
end
-- After every loading screen.
function ns.EnterWorld()
    peek = false
    if window and awayHere() then window:Hide() end
    ns.UpdateUI()
end

local function drawHUD(state)
    local show = ns.TrackerWanted() and not (ns.db.calm and fighting)
    hud:SetShown(show)
    if not show then return end
    hud.bar:Fill(partDone(state))
    hud.way:SetShown(state.current ~= nil)
    local list, small = hud.list, ns.db.small
    hud.size:Caption(small and "More" or "Less")
    list:Begin()
    if not state.current then
        hud.size:Hide()
        list:Add(ns.Finished(ns.guide) or "Route complete. Grats! You can hide this in Options.", 0,
            { tip = "Click for the list of guides", click = function() ns.ShowTab("guides") end }, "GameFontNormal")
        local left = 0
        for _, view in ipairs(state.stops) do
            for _, row in ipairs(view.steps) do if view.extra and not row.done then left = left + 1 end end
        end
        if left > 0 then
            list:Add(("|cff8fb4d8%d optional steps left|r"):format(left), 0, { tip = "Click to see them", click = function() ns.ShowTab("route") end })
        end
        list.y = list.y + 5
        for _, one in ipairs(ns.members) do if one.tracker then one.tracker(list) end end
    else
        local view = state.current.view
        hud.size:Show()
        if not small then
            local part = partDone(state)
            list:Add("|cff9d9d9d" .. ns.guide.title .. "|r", 0, { tip = "Click to switch to another guide", click = function() ns.ShowTab("guides") end },
                nil, { right = part and ("|cff9d9d9d%d%%|r"):format(math.floor(part * 100)) or nil })
        end
        list:Add(view.stop.title, 0, view.stop.tip and { tip = view.stop.tip } or nil, "GameFontNormal",
            { right = ("|cff9d9d9d%d/%d|r"):format(view.number, state.main) })
        list.y = list.y + 2
        if small then
            list:Add(stepText(state.current), 0, stepData(state.current), nil, { now = true })
            hud:SetHeight(list:Finish() + 44)
            return
        end
        -- Up to five open steps. The one to do now is always there, also when it comes later in the list.
        local shown, more, seen = 0, 0, false
        for _, row in ipairs(view.steps) do
            if not row.done then
                local now = row == state.current
                if now or shown < (seen and 5 or 4) then
                    shown, seen = shown + 1, seen or now
                    list:Add(stepText(row), now and 0 or 6, stepData(row), nil, now and { now = true } or nil)
                else more = more + 1 end
            end
        end
        if more > 0 then
            list:Add(("|cff9d9d9d%d more here|r"):format(more), 24, { tip = "Click for the whole stop", click = function() ns.ShowTab("route") end })
        end
        local listed = {}
        if #state.nearby > 0 then
            list.y = list.y + 5
            list:Add("While you are in this zone", 0, nil, "GameFontNormalSmall")
            for i = 1, math.min(3, #state.nearby) do
                listed[state.nearby[i]] = true
                list:Add(stepText(state.nearby[i]), 6, stepData(state.nearby[i]))
            end
        end
        if state.other and not listed[state.other] then
            list.y = list.y + 5
            list:Add("Other guide, next up", 0, nil, "GameFontNormalSmall")
            list:Add(stepText(state.other), 6, stepData(state.other))
        end
        if state.held and state.held.view ~= view then
            list.y = list.y + 5
            list:Add("Held back: " .. state.held.view.stop.title, 0, nil, "GameFontNormalSmall")
            list:Add("|cffff9040Missing: " .. ns.Names(state.held.missing) .. "|r", 6, { tip = state.held.view.stop.title .. "\n" .. state.held.step.text
                .. "\n|cff9d9d9dClick: see it in the route|r", click = function()
                    ns.open[state.held.view.stop] = true
                    ns.ShowTab("route")
                end })
        end
        list.y = list.y + 5
        for _, one in ipairs(ns.members) do if one.tracker then one.tracker(list) end end
    end
    hud:SetHeight(list:Finish() + 44)
end

-- Guide window -----------------------------------------------------------------------------------------

local function drawRoute(list, state)
    local hide, finished = ns.db.hideDone, 0
    for _, view in ipairs(state.stops) do for _, row in ipairs(view.steps) do if row.done then finished = finished + 1 end end end
    if finished > 0 then
        list:Add(("|cff9d9d9dFinished steps (%d) %s. Click to %s them.|r"):format(finished, hide and "hidden" or "shown", hide and "show" or "hide"), 0,
            { tip = "Hidden steps still count.", click = function() ns.SetOption("hideDone", not hide or nil) end })
        list.y = list.y + 4
    end
    if state.extra > 0 then
        list:Add("|cff8fb4d8Optional steps are in their own part at the end. Click to go there.|r", 0,
            { tip = "You can skip all of them.", click = function() ns.ScrollTo(optionalY) end })
        list.y = list.y + 4
    end
    if not state.current then list:Add(ns.Finished(ns.guide) or "Route complete. Grats!", 0, nil, "GameFontNormal") end
    -- With optional stops there are two headed parts: what you need, then what you can skip.
    local headed, mainDone = nil, 0
    for _, view in ipairs(state.stops) do if not view.extra and view.left == 0 then mainDone = mainDone + 1 end end
    local function heading(extra)
        if state.extra == 0 or headed == extra then return end
        headed = extra
        if extra then
            optionalY = list.y
            list:Add("Optional steps", 0, nil, "GameFontNormal", { right = "|cff8fb4d8skip or do any time|r" })
            list:Add("|cffa8a6a0Nothing in the main steps needs these.|r", 0)
        else
            list:Add("Main steps", 0, nil, "GameFontNormal", { right = ("|cff9d9d9d%d of %d stops done|r"):format(mainDone, state.main) })
        end
        list.y = list.y + 4
    end
    for _, view in ipairs(state.stops) do
        local current = state.current and state.current.view == view
        local all, optional = true, true -- every step is finished; no step is required
        for _, row in ipairs(view.steps) do all, optional = all and row.done, optional and row.step.opt end
        local done, gone = view.left == 0 and (all or not optional), hide and all
        local open = ns.open[view.stop]
        if open == nil then open = current or (not done and not ns.guide.folded and not view.extra) end
        if not gone then heading(view.extra or false) end
        if current then currentY = list.y end
        local colour = done and "ff7f8f7f" or current and "ffffc83d" or "ffe0d8c0"
        if not gone then
            local finished, count = 0, 0
            for _, row in ipairs(view.steps) do
                if view.extra or not row.step.opt then finished, count = finished + (row.done and 1 or 0), count + 1 end
            end
            list:Add(("|c%s%d. %s|r"):format(colour, view.number, view.stop.title), 0, {
                tip = "Click to fold or unfold",
                click = function() ns.open[view.stop] = not open ns.UpdateUI() end,
            }, "GameFontNormal", { card = true, lit = current, fold = open and "-" or "+",
                right = done and "|cff6fbf6fdone|r" or optional and not view.extra and "|cff8fb4d8optional|r" or ("|cff9d9d9d%d/%d|r"):format(finished, count) })
            if open then
                if view.stop.tip then list:Add("|cffa8a6a0" .. view.stop.tip .. "|r", 26) end
                for _, row in ipairs(view.steps) do if not (hide and row.done) then
                    local now = row == state.current
                    list:Add(stepText(row, view.extra), now and 20 or 26, stepData(row), "GameFontHighlight", now and { now = true } or nil)
                end end
            end
            if open then list.y = list.y + 8 end
        end
    end
end

local function buildWindow()
    window = CreateFrame("Frame", "AttunePathWindow", UIParent, "BackdropTemplate")
    window:SetSize(WIDTH, HEIGHT)
    window.view, window.range, window.offset = HEIGHT - HEAD - 24, 0, 0
    window:SetFrameStrata("HIGH")
    window:SetClampedToScreen(true)
    window:SetMovable(true)
    window:EnableMouse(true)
    window:RegisterForDrag("LeftButton")
    window:SetScript("OnDragStart", window.StartMoving)
    window:SetScript("OnDragStop", function(self)
        self:StopMovingOrSizing()
        ns.db.window = cornerOf(self)
        placeWindow()
    end)
    panel(window, 0.97)
    placeWindow()
    window:Hide()
    tinsert(UISpecialFrames, "AttunePathWindow")
    -- the bar across the top
    local head = block(window, "BORDER", RAISED)
    head:SetPoint("TOPLEFT", 1, -1)
    head:SetPoint("TOPRIGHT", -1, -1)
    head:SetHeight(HEAD - 2)
    window.icon = window:CreateTexture(nil, "ARTWORK")
    window.icon:SetSize(30, 30)
    window.icon:SetPoint("TOPLEFT", 10, -10)
    window.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
    window.title = window:CreateFontString(nil, "ARTWORK", "GameFontNormalLarge")
    window.title:SetPoint("TOPLEFT", 50, -9)
    window.progress = window:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
    window.progress:SetPoint("TOPLEFT", 50, -29)
    window.progress:SetJustifyH("LEFT")
    window.progress:SetWordWrap(false)
    window.bar = progressBar(window, WIDTH - 2)
    window.bar:SetPoint("TOPLEFT", 1, -HEAD + 1)
    local close = button(window, 24, 24, function() window:Hide() end)
    close:SetPoint("TOPRIGHT", -12, -12)
    close:Caption("x")
    -- Goes through the guides that share trips: together, then each on its own.
    window.filter = button(window, 150, 24, function()
        local ids = { ns.TOGETHER }
        for _, pack in ipairs(ns.SharedPacks()) do ids[#ids + 1] = pack.id end
        local nextOne = ids[1]
        for i, id in ipairs(ids) do if id == ns.guide.id then nextOne = ids[i + 1] or ids[1] end end
        ns.Activate(nextOne)
    end)
    window.filter:SetPoint("RIGHT", close, "LEFT", -6, 0)

    -- the pages on the left
    local side = block(window, "BORDER", { 0, 0, 0 }, 0.22)
    side:SetPoint("TOPLEFT", 1, -HEAD - 1)
    side:SetPoint("BOTTOMLEFT", 1, 1)
    side:SetWidth(NAV)
    window.tabs = {}
    window.heads = {}
    for i = 1, 6 do
        local head = window:CreateFontString(nil, "ARTWORK", "GameFontNormalSmall")
        head:SetTextColor(0.5, 0.5, 0.56)
        window.heads[i] = head
    end
    for i = 1, 18 do window.tabs[i] = button(window, NAV, 26, function(self) ns.ShowTab(self.id) end, true) end

    window.scroll = CreateFrame("ScrollFrame", nil, window)
    window.scroll:SetPoint("TOPLEFT", NAV + 16, -HEAD - 12)
    window.scroll:SetSize(PAGE, window.view)
    local child = CreateFrame("Frame", nil, window.scroll)
    child:SetSize(PAGE, 10)
    window.scroll:SetScrollChild(child)
    window.child = child
    window.list = newList(child, PAGE, true)
    window.slider = CreateFrame("Slider", nil, window)
    window.slider:SetOrientation("VERTICAL")
    window.slider:SetPoint("TOPRIGHT", -8, -HEAD - 12)
    window.slider:SetSize(6, window.view)
    window.slider:EnableMouse(true)
    block(window.slider, "BACKGROUND", { 1, 1, 1 }, 0.04):SetAllPoints()
    window.thumb = block(window.slider, "ARTWORK", { 0.45, 0.45, 0.52 })
    window.thumb:SetSize(6, 40)
    window.slider:SetThumbTexture(window.thumb)
    window.slider:SetMinMaxValues(0, 0)
    window.slider:SetScript("OnValueChanged", function(_, value)
        window.offset = value
        window.scroll:SetVerticalScroll(value)
    end)
    window:EnableMouseWheel(true)
    window:SetScript("OnMouseWheel", function(_, delta) ns.ScrollTo(window.offset - delta * 50) end)
end
function ns.ScrollTo(y)
    window.offset = math.max(0, math.min(window.range, y))
    window.slider:SetValue(window.offset)
    window.scroll:SetVerticalScroll(window.offset)
end
-- After drawing a page: how far it can scroll, and how long the handle is.
local function fit(height)
    window.child:SetHeight(height)
    window.range = math.max(0, height - window.view)
    window.slider:SetShown(window.range > 0)
    window.thumb:SetHeight(math.max(30, window.view * window.view / math.max(height, window.view)))
    window.slider:SetMinMaxValues(0, window.range)
    ns.ScrollTo(window.offset)
end

-- A guide for a higher level is greyed out and says from which level it is meant. It still opens.
local function startsAt(pack) return tonumber(pack.levels:match("^%d+")) or 1 end
local function drawGuides(list)
    local level = UnitLevel("player")
    local function label(active, off, from)
        if active then return "|cffffc83dshowing now|r" end
        if off then return "|cff9d9d9dturned off|r" end
        return from > level and ("|cffd9874ffrom level %d|r"):format(from) or nil
    end
    local function early(from) return from > level and ("Meant for level %d and up, and you are %d. You can still look. "):format(from, level) or "" end
    list:Add("Click a guide to switch to it. Right-click turns it off. Your progress in every guide is kept.", 0)
    list.y = list.y + 6
    if ns.Available(ns.TOGETHER) then
        local names, starts, active = {}, {}, ns.guide and ns.guide.id == ns.TOGETHER
        for i, pack in ipairs(ns.SharedPacks()) do names[i], starts[i] = pack.title, startsAt(pack) end
        table.sort(starts)
        local from = starts[2] -- it takes two guides to share a trip
        local grey = from > level and not active
        list:Add(grey and "|cff7f7f7fTogether|r" or "Together", 0, {
            tip = early(from) .. "Fewest trips: every stop does the work of all these guides at once.",
            click = function(mouse) if mouse ~= "RightButton" and ns.Activate(ns.TOGETHER) then ns.ShowTab("route") end end,
        }, "GameFontNormal", { card = true, lit = active, icon = ns.ICON, dim = grey, right = label(active, false, from),
            sub = (grey and "|cff6f6f6f" or "|cffa8a6a0") .. "One shared route for " .. table.concat(names, ", ") .. ". Turn one off to leave it out.|r" })
    end
    for _, pack in ipairs(ns.Packs()) do
        local active, off = ns.guide and ns.guide.id == pack.id, ns.IsOff(pack.id)
        local from = startsAt(pack)
        local grey = off or from > level and not active
        list:Add(("%s  |cff%slevel %s|r"):format(grey and ("|cff7f7f7f" .. pack.title .. "|r") or pack.title,
            from > level and "d9874f" or "9d9d9d", pack.levels), 0,
            { tip = early(from) .. (off and "Click to turn it on" or "Click to show it. Right-click to turn it off."), click = function(mouse)
                if mouse == "RightButton" then ns.TurnOff(pack.id)
                elseif ns.Activate(pack.id) then ns.ShowTab("route") end
            end }, "GameFontNormal", { card = true, lit = active, icon = pack.icon or ns.ICON, dim = grey,
                right = label(active, off, from), sub = (grey and "|cff6f6f6f" or "|cffa8a6a0") .. pack.notes .. "|r" })
    end
    if #ns.Packs() == 0 then list:Add("No guide packs are installed or enabled.", 0) end
end

-- One list for every guide showing. Besides needs(), a guide can have gold() -> { { amount, note, done, opt = true } } and
-- also() -> { { done, text } }.
function ns.DrawShopping(list)
    list:Add("Everything still to buy or farm, added up over the guides you have open. Counts include your bank. Shift-click an "
        .. "item to link it.", 0)
    list.y = list.y + 6
    local handed, cost, unpriced, extras = 0, 0, 0, false
    local needs, sorted = ns.Needs(), {}
    local anyExtra, shownPart = false, nil
    for _, item in ipairs(needs) do anyExtra = anyExtra or (item.need > 0 and item.must == 0) end
    for _, optional in ipairs({ false, true }) do
        for _, item in ipairs(needs) do
            if ns.Count(item.id, true) < item.need and (item.must == 0) == optional then sorted[#sorted + 1] = item end
        end
        for _, item in ipairs(needs) do
            if ns.Count(item.id, true) >= item.need and (item.must == 0) == optional then sorted[#sorted + 1] = item end
        end
    end
    for _, item in ipairs(sorted) do
        if item.need == 0 then handed = handed + 1
        else
            if anyExtra and shownPart ~= (item.must == 0) then
                shownPart = item.must == 0
                list.y = list.y + (shownPart and 8 or 0)
                list:Add(shownPart and "Optional" or "Needed for the main steps", 0, nil, "GameFontNormal")
            end
            local have, notes = ns.Count(item.id, true), {}
            for i, n in ipairs(item.notes) do notes[i] = (#item.notes > 1 and n[1] .. " for " or "") .. n[2] end
            local ok = have >= item.need
            local price = not ok and ns.Price(item.id)
            local short = math.max(0, item.must - have)
            extras = extras or not ok and item.need > item.must
            if price then cost = cost + price * short elseif short > 0 then unpriced = unpriced + 1 end
            list:Add(("%s%s  |cff9d9d9d%s%s|r"):format(ok and TICK or OPEN, ns.ItemName(item.id, item.name), table.concat(notes, "; "),
                price and "; " .. ns.Money(price) .. " each" or ""), 0, ns.ItemData(item.id), "GameFontHighlight",
                { right = ("|c%s%d/%d|r"):format(ok and "ff6fbf6f" or "ffffd100", have, item.need) })
        end
    end
    if handed > 0 then list:Add(TICK .. "|cff7f7f7f" .. handed .. " more already handed in or used|r", 0) end
    if cost > 0 then
        list:Add("Buying what is missing" .. (extras and ", without the optional items" or "") .. ": |cffffd100" .. ns.Money(cost) .. "|r at your last Auctionator scan" .. (unpriced > 0
            and ", without " .. unpriced .. " that it has no price for" or ""), 0, nil, "GameFontHighlight")
    end
    local left, fees = 0, false
    for _, one in ipairs(ns.members) do
        for _, g in ipairs(one.gold and one.gold() or {}) do
            if not fees then
                list.y = list.y + 8
                list:Add("Gold", 0, nil, "GameFontNormal")
                fees = true
            end
            if not g[3] and not g.opt then left = left + g[1] end
            list:Add((g[3] and TICK or OPEN) .. g[1] .. "g " .. g[2], 0)
        end
    end
    if fees then list:Add("Still to pay: |cffffd100" .. left .. "g|r", 0, nil, "GameFontHighlight") end
    local titled = false
    for _, one in ipairs(ns.members) do
        for _, line in ipairs(one.also and one.also() or {}) do
            if not titled then
                list.y = list.y + 8
                list:Add("Also useful", 0, nil, "GameFontNormal")
                titled = true
            end
            list:Add((line[1] and TICK or OPEN) .. line[2], 0)
        end
    end
end

-- Every setting in one place. The slash commands do the same things.
local sure -- "clear my ticks" was clicked once
local function drawOptions(list)
    local db = ns.db
    local function heading(text)
        list.y = list.y + 4
        list:Add(text, 0, nil, "GameFontNormal")
    end
    local function switch(text, on, tip, click)
        list:Add((on and TICK or OPEN) .. text, 8, { tip = tip, click = click }, "GameFontHighlight",
            { right = on and "|cff6fbf6fon|r" or "|cff9d9d9doff|r" })
    end
    local function action(text, tip, click) list:Add("|cffffd100" .. text .. "|r", 8, { tip = tip, click = click }, "GameFontHighlight") end

    local function percent(text, value, change)
        list:Add(text, 8, { tip = "Click: more\nRight-click: less", click = function(mouse) change(mouse == "RightButton" and -0.1 or 0.1) end },
            "GameFontHighlight", { change = change, right = ("|cffffd100%d%%|r"):format(math.floor(value * 100 + 0.5)) })
    end

    list:Add("Click a line to change it. Keys for the window, tracker, waypoint and quest items are in the game's Key Bindings, under AddOns.", 0)
    heading("Tracker")
    switch("Show the tracker", db.hud, "The small box with your next steps.", function() ns.SetOption("hud", not db.hud) end)
    switch("Short tracker", db.small, "Only the current step.", function() ns.SetOption("small", not db.small or nil) end)
    switch("Lock the tracker", db.lock, "Locked: it cannot be dragged by accident.", function() ns.SetOption("lock", not db.lock or nil) end)
    switch("Hide the tracker in combat", db.calm, "It comes back when the fight is over.", function() ns.SetOption("calm", not db.calm or nil) end)
    switch("Hide in battlegrounds", not db.inBG, "The tracker and its item buttons come back when you leave. To see them in one battleground only, use the "
        .. "tracker key or /ap hud.", function() ns.SetOption("inBG", not db.inBG or nil) end)
    switch("Quest item buttons", not db.noItems, "Beside the tracker, for steps where you have to use an item. You can set keys for them too.",
        function() ns.SetOption("noItems", not db.noItems or nil) end)
    switch("Baron clock", not db.noClock, "Counts down the 45 minutes in Stratholme, beside the tracker. It starts when the Gauntlet Gate opens. "
        .. "If it does not, type /ap baron.", function() ns.SetOption("noClock", not db.noClock or nil) end)
    percent("Tracker size", db.scale or 1, function(step) ns.SetScale((db.scale or 1) + step) end)
    percent("Tracker background", db.alpha or 0.8, function(step)
        db.alpha = math.floor(math.max(0, math.min(1, (db.alpha or 0.8) + step * 2)) * 100 + 0.5) / 100
        ns.PlaceHUD()
        ns.UpdateUI()
    end)
    heading("Guide window")
    percent("Window size", db.windowScale or 1, function(step) ns.SetWindowScale((db.windowScale or 1) + step) end)
    switch("Hide finished steps", db.hideDone, "In the Route tab. Hidden steps still count.", function() ns.SetOption("hideDone", not db.hideDone or nil) end)
    action("Put the tracker and window back", "Default place, size and background, unlocked.", ns.ResetPlaces)
    heading("Waypoints")
    switch("Set waypoints automatically", db.auto, "Points you to each new step. Off: click a step, or the Waypoint button.",
        function() ns.SetOption("auto", not db.auto) end)
    heading("Other addons")
    if ns.HasQuestie() then
        switch("Follow my step in Questie", db.questie, "Questie shows only the quest of your current step on the map and fades the "
            .. "others. Off: this only happens when you click a step that has no exact spot.",
            function() ns.SetFollowQuestie(not db.questie) end)
    else list:Add("|cff7f7f7fQuestie: not loaded. With it, quest spots show on your map.|r", 8) end
    list:Add(ns.HasNeedRoll() and TICK .. "NeedRoll: right-click an item or shift-click a step to look it up"
        or "|cff7f7f7fNeedRoll: not loaded. With it, you can look up where items come from.|r", 8)
    list:Add(ns.HasAuctionator() and TICK .. "Auctionator: prices from your last scan in the shopping lists"
        or "|cff7f7f7fAuctionator: not loaded. With it, shopping lists show prices.|r", 8)
    heading("Progress")
    local ticks = 0
    for _ in pairs(db.skip) do ticks = ticks + 1 end
    if ticks == 0 then list:Add("You have not ticked any steps by hand.", 8)
    elseif sure then
        action(("Click again to clear %d"):format(ticks), "This cannot be undone. Finished quests stay finished.", function()
            sure = nil
            ns.ClearTicks()
        end)
    else
        action(("Clear the steps you ticked by hand (%d)"):format(ticks), "In every guide. Finished quests stay finished.", function()
            sure = true
            ns.UpdateUI()
        end)
    end
    heading("Guides")
    action("Choose guides", "Switch guides, or turn them on and off.", function() ns.ShowTab("guides") end)
end

local function drawWindow(state)
    if not window:IsShown() then return end
    local guide = ns.guide
    local tabs = { { id = "overview", label = "Overview", draw = ns.DrawOverview }, { id = "route", label = "Route" } }
    for _, t in ipairs(guide and ns.tabs or {}) do tabs[#tabs + 1] = t end
    tabs[#tabs + 1] = { id = "guides", label = "Guides", draw = drawGuides }
    tabs[#tabs + 1] = { id = "options", label = "Options", draw = drawOptions }
    local shown
    for _, t in ipairs(tabs) do if t.id == tab then shown = t end end
    if not shown then shown, tab = tabs[1], "overview" end
    if not guide and (tab == "route" or tab == "overview") then shown, tab = tabs[#tabs - 1], "guides" end
    local y, heads, group = HEAD + 8, 0, nil
    for _, head in ipairs(window.heads) do head:Hide() end
    for i, b in ipairs(window.tabs) do
        local t = tabs[i]
        -- Pages of one kind sit together under a small heading.
        if t and t.group and t.group ~= group then
            heads, group = heads + 1, t.group
            local head = window.heads[heads]
            if head then
                head:ClearAllPoints()
                head:SetPoint("TOPLEFT", 16, -y - 10)
                head:SetText(group)
                head:Show()
                y = y + 26
            end
        end
        b:SetShown(t ~= nil)
        if t then
            b.id = t.id
            b:Caption(t.label)
            b:Light(t.id == tab)
            b:ClearAllPoints()
            -- Guides and Options stay at the bottom.
            if i > #tabs - 2 then b:SetPoint("BOTTOMLEFT", 1, 8 + (#tabs - i) * 27)
            else
                b:SetPoint("TOPLEFT", 1, -y)
                y = y + 27
            end
        end
    end
    window.title:SetText(guide and guide.title or "AttunePath")
    local pack = guide and ns.Pack(guide.id)
    window.icon:SetTexture(pack and pack.icon or ns.ICON)
    local parts = {}
    if state and guide.progress then parts[1] = guide.progress(state)
    elseif state then
        for _, c in ipairs(guide.chains) do
            parts[#parts + 1] = ("|c%s%s %d/%d|r"):format(c.color, c.name, state.done[c.id], state.total[c.id])
        end
    end
    window.progress:SetText(table.concat(parts, "    "))
    window.bar:Fill(partDone(state))
    local shared = guide and ns.Available(ns.TOGETHER) and (guide.id == ns.TOGETHER or ns.Pack(guide.id).shared)
    window.filter:SetShown(shared or false)
    if shared then window.filter:Caption("Show: " .. (guide.short or guide.title)) end
    window.list:Begin()
    if tab == "route" then if state then drawRoute(window.list, state) end else shown.draw(window.list) end
    fit(window.list:Finish() + 10)
end

function ns.ToggleWindow()
    if window:IsShown() then window:Hide() else ns.ShowTab(tab) end
end
function ns.ShowTab(name)
    tab, sure = name, nil
    window:Show()
    ns.UpdateUI()
    -- Open the route at the current stop. The text is only measured a frame later.
    C_Timer.After(0, function()
        ns.ScrollTo(tab == "route" and currentY or 0)
    end)
end
function ns.BuildUI()
    ns.open = {}
    buildHUD()
    buildWindow()
    -- Places saved before 2.5 were not measured from the top left corner.
    C_Timer.After(1, function()
        if ns.db.point and ns.db.point[1] ~= "TOPLEFT" and hud:GetLeft() then
            ns.db.point = cornerOf(hud)
            ns.PlaceHUD()
        end
    end)
end
function ns.UpdateUI()
    if not hud then return end
    if ns.guide and ns.state then drawHUD(ns.state) else hud:Hide() end
    ns.UpdateItems()
    ns.DrawClock()
    drawWindow(ns.state)
end
