-- The Overview page, the same for every guide: what to do now, what you are waiting for, and per guide its goal,
-- how far along it is and what comes next. A guide adds goals (see ns.Goal) and overview(list) for lines of its own.
local ADDON, ns = ...
local TICK, OPEN = ns.TICK, ns.OPEN
local GREY, GOLD, ORANGE = "|cff9d9d9d", "|cffffd100", "|cffff9040"

-- Goals -----------------------------------------------------------------------------------------------------
-- guide.goals = { { id = "stage", label = "Goal", default = 4, options = { { value, text, note } } or a function, ... } }
-- A goal of its own kind can bring get() and set(value) instead of using the saved ones.

function ns.Goal(guide, id, default)
    local value = (ns.db.goals[guide] or {})[id]
    if value == nil then return default end
    return value
end
function ns.SetGoal(guide, id, value)
    ns.db.goals[guide] = ns.db.goals[guide] or {}
    ns.db.goals[guide][id] = value
    ns.Activate(ns.guide.id) -- the route can be another one now
    ns.UpdateUI()
end

-- Opens the Reputation guide on a faction, next to the guides showing when it is one of them.
function ns.PlanReputation(faction, standing)
    if not ns.Available("rep") then ns.Print("turn on the Reputation guide first (/ap guides).") return end
    local goals = ns.db.goals.rep or {}
    ns.db.goals.rep = goals
    goals.faction = faction
    if standing then goals["to" .. faction] = standing end
    local inside = false
    for _, one in ipairs(ns.members or {}) do inside = inside or one.id == "rep" end
    ns.Activate(inside and ns.guide.id or "rep")
    ns.ShowTab("overview")
end

local changing -- the goal whose choices are open: guide id .. goal id
local function drawGoal(list, guide, goal)
    local key = guide.id .. goal.id
    local options = type(goal.options) == "function" and goal.options() or goal.options
    local value
    if goal.get then value = goal.get() else value = ns.Goal(guide.id, goal.id, goal.default) end
    local text = "not picked yet"
    for _, o in ipairs(options) do if o[1] == value then text = o[2] end end
    local open = changing == key
    list:Add(goal.label .. ":  " .. GOLD .. text .. "|r", 8, { tip = "Click to pick another one", click = function()
        changing = not open and key or nil
        ns.UpdateUI()
    end }, "GameFontHighlight", { right = "|cff8fb4d8" .. (open and "close" or "change") .. "|r" })
    if not open then return end
    for _, o in ipairs(options) do
        list:Add((o[1] == value and TICK or OPEN) .. o[2] .. (o[3] and "  " .. GREY .. o[3] .. "|r" or ""), 24, { tip = "Click to pick this",
            click = function()
                changing = nil
                if goal.set then
                    goal.set(o[1])
                    ns.UpdateUI()
                else ns.SetGoal(guide.id, goal.id, o[1]) end
            end })
    end
    list.y = list.y + 4
end

-- The page --------------------------------------------------------------------------------------------------

local function finished(guide) return type(guide.finished) == "function" and guide.finished() or guide.finished end
ns.Finished = finished

local function openStop(view)
    return function()
        ns.open[view.stop] = true
        ns.ShowTab("route")
    end
end

function ns.DrawOverview(list)
    local state = ns.state
    if not state then return end
    local current = state.current
    list:Add("Do this now", 0, nil, "GameFontNormal")
    if current then
        ns.AddStep(list, current, 0)
        list:Add(GREY .. "Stop " .. (current.view.number or 0) .. " of " .. state.main .. ": " .. current.view.stop.title .. "|r", 18,
            { tip = "Click: see it in the route", click = openStop(current.view) })
    else
        list:Add(finished(ns.guide) or "Everything is done. Grats!", 0)
    end
    list.y = list.y + 6

    -- Steps you could do if you had something you lack, or once something else is ready.
    if #state.blocked > 0 then
        list:Add("Waiting for", 0, nil, "GameFontNormal")
        for i = 1, math.min(5, #state.blocked) do
            local row = state.blocked[i]
            list:Add("- " .. ORANGE .. (row.missing and ns.Names(row.missing) or row.wait) .. "|r  " .. GREY .. row.view.stop.title .. "|r", 0,
                { tip = row.step.text .. "\n|cff9d9d9dClick: see it in the route|r", click = openStop(row.view) })
        end
        if #state.blocked > 5 then list:Add(GREY .. #state.blocked - 5 .. " more|r", 18) end
        list.y = list.y + 6
    end

    list:Add(#ns.members > 1 and "Your guides" or "Your goal", 0, nil, "GameFontNormal")
    for _, guide in ipairs(ns.members) do
        local pack = ns.Pack(guide.id)
        local done, total, nextRow, optional = 0, 0, nil, 0
        for _, c in ipairs(guide.chains) do done, total = done + (state.done[c.id] or 0), total + (state.total[c.id] or 0) end
        for _, view in ipairs(state.stops) do
            for _, row in ipairs(view.steps) do
                if row.step.g == guide then
                    if row.can and not row.step.opt and not nextRow then nextRow = row end
                    if row.step.opt and not row.done and view.extra then optional = optional + 1 end
                end
            end
        end
        local sub
        if guide.progress then sub = guide.progress(state)
        elseif done >= total then sub = "|cff6fbf6f" .. (finished(guide) or "Done.") .. "|r"
        elseif nextRow then sub = "Next: " .. nextRow.view.stop.title
        else sub = "Nothing to do here until something above is ready" end
        list:Add(guide.title, 0, { tip = "Click: open the route", click = function() ns.ShowTab("route") end }, "GameFontNormal", {
            card = true, icon = pack and pack.icon or ns.ICON, sub = "|cffa8a6a0" .. (sub or "") .. "|r",
            right = guide.progress and "" or done >= total and "|cff6fbf6fdone|r" or ("|cff9d9d9d%d of %d steps|r"):format(done, total) })
        for _, goal in ipairs(guide.goals or {}) do drawGoal(list, guide, goal) end
        if guide.overview then guide.overview(list) end
        if optional > 0 then
            list:Add("|cff8fb4d8" .. optional .. " optional steps, at the end of the route|r", 8, { tip = "You can skip these.",
                click = function() ns.ShowTab("route") end })
        end
        list.y = list.y + 8
    end
end
