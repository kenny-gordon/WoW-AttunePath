-- The steps of each event. S starts a stop, add writes a step; see README.md in the core folder for the fields.
local _, ns = ...

local IF, SW, ORG, TB, UC = 1455, 1453, 1454, 1456, 1458
ns.places = {
    wulmort   = { IF, 33.7, 67.2, "Wulmort Jinglepocket, Ironforge" },
    fatherA   = { IF, 33.2, 65.4, "Greatfather Winter, Ironforge" },
    goli      = { IF, 30.3, 59.4, "Goli Krumn, Ironforge" },
    karnik    = { IF, 77.5, 11.8, "Historian Karnik, Ironforge" },
    magni     = { IF, 39.1, 56.2, "King Magni Bronzebeard, Ironforge" },
    treeA     = { IF, 33.8, 65.9, "The tree in Ironforge" },
    hollyA    = { SW, 62.1, 69.5, "Holly Preserver, Stormwind" },
    operator  = { 1426, 53.2, 35.6, "Wonderform Operator, outside Ironforge" },
    allison   = { SW, 60.4, 75.3, "Innkeeper Allison, Stormwind" },
    kaymard   = { ORG, 53.3, 66.5, "Kaymard Copperpinch, Orgrimmar" },
    fatherH   = { ORG, 52.5, 69.2, "Great-father Winter, Orgrimmar" },
    furmund   = { ORG, 50.9, 65.3, "Furmund, Orgrimmar" },
    sagorne   = { ORG, 38.7, 35.9, "Sagorne Creststrider, Orgrimmar" },
    cairne    = { TB, 60.3, 51.7, "Cairne Bloodhoof, Thunder Bluff" },
    treeH     = { ORG, 52.4, 69.4, "The tree in Orgrimmar" },
    operatorH = { 1411, 50.0, 13.6, "Wonderform Operator, outside Orgrimmar" },
    hollyH    = { UC, 67.3, 38.0, "Holly Preserver, Undercity" },
    pala      = { TB, 45.8, 64.7, "Innkeeper Pala, Thunder Bluff" },
    snowman   = { 1416, 35.4, 72.5, "Strange Snowman, Alterac Mountains" },
    greench   = { 1416, 37.3, 71.2, "The Abominable Greench, Alterac Mountains" },
    metzen    = { 1427, 68.7, 34.3, "Metzen, Searing Gorge" },
    melnan    = { IF, 29.7, 75.3, "Melnan Darkstone, Ironforge" },
    kruban    = { ORG, 49.5, 60.3, "Kruban Darkblade, Orgrimmar" },
    emissary  = { SW, 61.7, 75.7, "Lunar Festival Emissary, Stormwind" },
    harbA     = { SW, 37.7, 65.6, "Lunar Festival Harbinger, Stormwind" },
    herald    = { ORG, 51.0, 70.5, "Lunar Festival Herald, Orgrimmar" },
    harbH     = { ORG, 41.7, 32.0, "Lunar Festival Harbinger, Orgrimmar" },
    valadar   = { 1450, 53.7, 35.3, "Valadar Starsong, Nighthaven" },
    omen      = { 1450, 63.4, 62.4, "Lake Elune'ara, Moonglade" },
    riggle    = { 1434, 27.4, 76.9, "Riggle Bassbait, Booty Bay" },
    jang      = { 1434, 26.7, 76.4, "Jang, Booty Bay" },
    flipfin   = { 1434, 27.7, 76.9, "\"Flipfin\", Booty Bay" },
    stvcoast  = { 1434, nil, nil, "the Stranglethorn coast" },
}
-- The Darkmoon Faire's people, by where it is.
ns.faire = {
    elwynn = { name = "Elwynn Forest", gelvas = { 1429, 41.5, 68.9 }, sayge = { 1429, 42.1, 69.0 }, kerri = { 1429, 40.5, 69.9 },
        chronos = { 1429, 43.6, 70.8 }, yebb = { 1429, 40.2, 69.5 }, rinling = { 1429, 41.7, 70.7 }, paleo = { 1429, 41.3, 70.1 } },
    mulgore = { name = "Mulgore", gelvas = { 1412, 38.2, 44.7 }, sayge = { 1412, 37.8, 45.2 }, kerri = { 1412, 38.6, 46.4 },
        chronos = { 1412, 37.2, 42.5 }, yebb = { 1412, 38.4, 46.2 }, rinling = { 1412, 38.0, 44.3 }, paleo = { 1412, 37.4, 45.0 } },
}
ns.faireNames = { gelvas = "Gelvas Grimegate", sayge = "Sayge", kerri = "Kerri Hicks", chronos = "Chronos", yebb = "Yebb Neblegear", rinling = "Rinling",
    paleo = "Professor Thaddeus Paleo" }
function ns.FairePlace(where, who)
    local side = ns.faire[where or "elwynn"]
    local p = side[who]
    return { p[1], p[2], p[3], ns.faireNames[who] .. ", Darkmoon Faire in " .. side.name }
end

local function under(level) return function() return UnitLevel("player") < level end end
local function never() return false end
-- Holds the rest of the route back until the event starts.
local function wait(add, one, where)
    add(nil, "Wait until it starts on " .. ns.DateText(one.from) .. (where or ""), { key = one.event.id .. ":wait", tab = "calendar", done = never })
end

local build = {}

function build.winter(S, add, one, horde)
    local _, month, monthDay = ns.DateOf(ns.Now())
    local presents = one.on and (month == 1 or monthDay >= 25)
    local tree = horde and "treeH" or "treeA"
    local father, vendor = horde and "fatherH" or "fatherA", horde and "kaymard" or "wulmort"
    local city = horde and "Orgrimmar" or "Ironforge"
    if not one.on then
        S("Not yet", "The steps below are for when the event starts.")
        wait(add, one)
    end
    S("Presents under the tree", "In " .. city .. ", from 25 December until the event ends. They can hold recipes, a pet and toys. Do these first: they only take a minute.")
    local soon = presents and "" or " (from 25 December)"
    for _, p in ipairs({ { { 8767, 8788 }, "A Gently Shaken Gift", 1 }, { 8744, "A Carefully Wrapped Present", 1 }, { 8803, "A Festive Gift", 10 },
        { 8768, "A Gaily Wrapped Present", 20 }, { 8769, "A Ticking Present", 40 } }) do
        add(tree, "Open " .. p[2] .. soon, { a = p[1], par = presents,
            hide = function() return (one.on and not presents) or UnitLevel("player") < p[3] end })
    end
    S("Greatfather Winter in " .. city, "Buy the Gingerbread Cookie recipe and Holiday Spices from the Smokywood Pastures vendor next to him. Cooking is all you need.")
    local q = horde and { hello = { 6961, 7021, 7024 }, reason = 6964, feast = 7061, treats = 6962, stolen = 6963, mean = 6983, thanks = 6984, metzen = 8746,
            hero = 8799, year = 8861 }
        or { hello = { 7022, 7023 }, reason = 7062, feast = 7063, treats = 7025, stolen = 7042, mean = 7043, thanks = 7045, metzen = 8762,
            hero = 8763, year = 8860 }
    local ten, thirty, forty = under(10), under(30), under(40)
    add(vendor, "Accept Greatfather Winter is Here!", { a = q.hello, par = one.on, hide = ten })
    add(vendor, "Accept Stolen Winter Veil Treats", { a = q.stolen, par = one.on, hide = thirty })
    add(vendor, "Accept Metzen the Reindeer. Keep the pouch and the notes in your bags", { a = q.metzen, par = one.on, hide = forty })
    add(father, "Turn in Greatfather Winter is Here!", { t = q.hello, hide = ten })
    add(father, "Accept Treats for Greatfather Winter", { a = q.treats, par = one.on, hide = ten })
    add(vendor, "Bake 5 Gingerbread Cookies: one Small Egg and one Holiday Spices each", { i = { 17197, 5 }, q = q.treats, hide = ten })
    add(father, "Get an Ice Cold Milk from an innkeeper", { i = { 1179, 1 }, q = q.treats, hide = ten })
    add(father, "Turn in Treats for Greatfather Winter", { t = q.treats, hide = ten })
    S("The history lesson", "Two short talks for easy experience.")
    add(horde and "furmund" or "goli", "Accept The Reason for the Season", { a = q.reason, par = one.on, hide = ten })
    add(horde and "sagorne" or "karnik", "Turn in The Reason for the Season", { t = q.reason, hide = ten })
    add(horde and "sagorne" or "karnik", "Accept The Feast of Winter Veil", { a = q.feast, after = { q.reason }, hide = ten })
    add(horde and "cairne" or "magni", "Turn in The Feast of Winter Veil to " .. (horde and "Cairne in Thunder Bluff" or "King Magni"), { t = q.feast, hide = ten })
    S("Alterac: the stolen treats", "The Abominable Greench is a level 36 elite. Below about 45, bring a friend. He walks around, and other players want him too.")
    add("snowman", "Turn in Stolen Winter Veil Treats to the Strange Snowman", { t = q.stolen, hide = thirty })
    add("snowman", "Accept You're a Mean One...", { a = q.mean, after = { q.stolen }, hide = thirty })
    add("greench", "Get the Stolen Treats from the Abominable Greench", { i = { 17662, 1 }, q = q.mean, hide = thirty })
    S("Free Metzen", "He is in one of two camps, in Searing Gorge or in Tanaris. Read the notes for the clue, or check the closer one first.")
    add("metzen", "Use the reindeer dust on Metzen: Searing Gorge, or Tanaris at 73, 48", { o = q.metzen, hide = forty })
    S("Back to " .. city, "The last two rewards come in gift boxes.")
    add(vendor, "Turn in You're a Mean One...", { t = q.mean, hide = thirty })
    add(vendor, "Accept A Smokywood Pastures' Thank You!", { a = q.thanks, after = { q.mean }, hide = thirty })
    add(vendor, "Turn in Metzen the Reindeer", { t = q.metzen, hide = forty })
    add(father, "Turn in A Smokywood Pastures' Thank You!", { t = q.thanks, hide = thirty })
    add(vendor, "Accept The Hero of the Day. It costs 5 gold and a Deeprock Salt for 5 holly, so only for fun", { a = q.hero, after = { q.metzen }, opt = true, hide = forty })
    add(horde and "hollyH" or "hollyA", "Use the Holly Preserver with one Deeprock Salt and 5 gold", { t = q.hero, opt = true, need = { items = { { 8150, 1, "Deeprock Salt" } }, gold = 5 }, hide = forty })
    S("New Year", "Only on 31 December and 1 January.")
    local newYear = one.on and ((month == 12 and monthDay == 31) or (month == 1 and monthDay == 1))
    add(horde and "operatorH" or "operator", "Accept New Year Celebrations! from a Wonderform Operator (31 December and 1 January)", { a = q.year, par = newYear, opt = true })
    add(horde and "pala" or "allison", "Turn in New Year Celebrations! to Innkeeper " .. (horde and "Pala" or "Allison"), { t = q.year, opt = true })
end

function build.faire(S, add, one, horde)
    local at = function(who) return ns.FairePlace(one.where, who) end
    S("Before you go", "Tickets come from hand-ins you can collect any day. The Tickets tab counts what is in your bags.")
    add(nil, "Collect hand-in items for tickets", { key = "faire:collect", tab = "tickets", opt = true, done = never,
        count = function() return ns.TicketsReady() .. " tickets ready" end })
    if not one.on then wait(add, one, " in " .. ns.faire[one.where].name) end
    S("Darkmoon Faire, " .. ns.faire[one.where].name, "Sayge's buff lasts 2 hours, and you can get a new one after 4. It does not work in raids.")
    add(horde and "kruban" or "melnan", "Accept The Darkmoon Faire on your way", { a = horde and 7926 or 7905, par = one.on, hide = under(6) })
    add(at("gelvas"), "Turn in The Darkmoon Faire to Gelvas Grimegate for tickets", { t = horde and 7926 or 7905, hide = under(6) })
    add(at("sayge"), "Get a buff from Sayge. The answers are in the Tickets tab", { key = "faire:sayge", opt = true, done = never })
    add(at("kerri"), "Hand in what you collected", { key = "faire:tickets", tab = "tickets", opt = true, done = never,
        count = function() return ns.TicketsReady() .. " tickets ready" end })
    for _, d in ipairs(ns.decks) do
        local function without() return ns.Count(d[2], true) == 0 and not ns.QuestOn(d[1]) end
        add(at("paleo"), "Right-click your " .. d[3] .. " to start its quest", { a = d[1], par = one.on, opt = true, use = d[2], hide = without })
        add(at("paleo"), "Turn in your " .. d[3] .. " to Professor Paleo", { t = d[1], opt = true, hide = without })
    end
end

function build.fishing(S, add, one)
    S("Before 14:00", "Set your hearthstone to Booty Bay. Bring lures and, if you can, water walking and swim speed. Put your fishing pole on a hotkey.")
    add("riggle", "Be on the coast by 14:00, with your hearthstone set to Booty Bay", { key = "fishing:wait", done = function() return ns.Now() >= one.from end })
    S("The contest", "Only schools of Speckled Tastyfish along the Stranglethorn coast count. The first 250 finishers win, often within about 20 minutes.")
    add("stvcoast", "Fish 40 Speckled Tastyfish from the schools", { i = { 19807, 40 }, q = 8193, par = one.on })
    add("riggle", "Hearth to Booty Bay and hand them to Riggle Bassbait", { a = 8193, par = one.on and ns.Count(19807) >= 40 })
    S("Also worth a trip", "The rare fish come from the same schools and do not depend on being fast.")
    for _, f in ipairs({ { 97065, 19805, "Keefer's Angelfish" }, { 97066, 19803, "Brownell's Blue Striped Racer" }, { 97067, 19806, "Dezian Queenfish" } }) do
        add("flipfin", "Bring " .. f[3] .. " to \"Flipfin\"", { a = f[1], par = one.on, opt = true, hide = function() return ns.Count(f[2]) == 0 end })
    end
    add("jang", "Swap leftover Tastyfish with Jang for bags of coins", { key = "fishing:jang", opt = true, done = never,
        hide = function() return ns.Count(19807) == 0 end })
end

function build.lunar(S, add, one, horde)
    if not one.on then
        S("Not yet", "This route is the Classic version of the festival. It may differ in Forever.")
        wait(add, one)
    end
    local hello = horde and { 8873, 8874, 8875 } or { 8870, 8871, 8872 }
    local harbinger = horde and "harbH" or "harbA"
    S("Lunar Festival: start", "Expected from Classic. The Invitation takes you to Moonglade and back.")
    add(horde and "herald" or "emissary", "Accept The Lunar Festival", { a = hello, par = one.on })
    add(harbinger, "Turn in The Lunar Festival", { t = hello })
    add(harbinger, "Accept Lunar Fireworks", { a = 8867, par = one.on })
    add(harbinger, "Launch 8 Lunar Fireworks and 2 Cluster Fireworks at the launchers nearby", { o = 8867 })
    add(harbinger, "Turn in Lunar Fireworks", { t = 8867 })
    add(harbinger, "Accept Valadar Starsong", { a = 8883, after = { 8867 } })
    S("Moonglade", "Omen is a raid boss: join a group at the lake after dark, or skip him.")
    add("valadar", "Use the Invitation in the moonlight, then turn in to Valadar Starsong", { t = 8883, use = 21711 })
    add("valadar", "Accept Elune's Blessing", { a = 8868, par = one.on, opt = true, hide = under(40) })
    add("omen", "Defeat Omen with a group", { o = 8868, opt = true, hide = under(40) })
    add("valadar", "Turn in Elune's Blessing", { t = 8868, opt = true, hide = under(40) })
    local zone
    for _, e in ipairs(ns.elders[horde and "Horde" or "Alliance"]) do
        if not e.enemy and e[6] ~= zone then
            zone = e[6]
            S("Elders: " .. zone, "Each elder gives a Coin of Ancestry.")
        elseif e.enemy and zone ~= "enemy" then
            zone = "enemy"
            S("Elders in enemy cities", "Guards attack you. Skip these unless you want them all.")
        end
        add({ e[3], e[4], e[5], e[2] .. ", " .. e[6] }, "Talk to " .. e[2], { a = e[1], par = one.on, opt = e.enemy })
    end
    S("Elders in dungeons", "Pick these up when you run the dungeon anyway.")
    for _, e in ipairs(ns.dungeonElders) do
        add({ e[3], e[4], e[5], e[6] .. " entrance" }, "Talk to " .. e[2] .. " in " .. e[6], { a = e[1], par = one.on, opt = true, hide = under(45) })
    end
end

function ns.BuildEvent(one, faction)
    local route, stop = {}, nil
    local function S(title, tip) stop = { title = title, tip = tip, steps = {} } route[#route + 1] = stop end
    local function add(at, text, step)
        step.c, step.at, step.text = "events", at, text
        stop.steps[#stop.steps + 1] = step
    end
    build[one.event.id](S, add, one, faction == "Horde")
    return route
end
