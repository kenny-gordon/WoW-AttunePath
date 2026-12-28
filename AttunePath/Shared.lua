-- Routes that more than one guide uses. S(order, title, tip) starts a stop, R(place, text, step) adds a step to it.
local _, ns = ...

ns.hyjalPlaces = {
    velician  = { 2482, 36.7, 78.3, "Velician, Mount Hyjal" },
    crow      = { 2482, 48.3, 85.7, "Curious Crow, Mount Hyjal" },
    ketharas  = { 2482, 73.3, 81.9, "Ketharas, Mount Hyjal" },
    omnuron   = { 2482, 54.3, 64.0, "Skylord Omnuron, Shrine of Aviana" },
    jewel     = { 2482, 47.7, 59.4, "The Jewel of the Horizon, Wormwing harpy nests" },
    jereman   = { 2482, 41.2, 45.2, "Jereman, Cradle of Tranquility" },
    marrosis  = { 2482, 27.1, 50.0, "Marrosis, Mount Hyjal" },
    ravener   = { 2482, 27.0, 53.6, "Fleshflayer Raveners, Mount Hyjal" },
    renalard  = { 2482, 60.0, 49.4, "Renalard, Mount Hyjal" },
    azgalor   = { 2482, 49.2, 34.2, "Azgalor's Remains, Dae'gun" },
    tiala     = { 2482, 68.9, 50.6, "Tiala Whitemane, Summit of Eternity" },
    vehan     = { 2482, 75.6, 35.0, "Ve'han Talongrasp, Summit of Eternity" },
    notes     = { 2482, 76.9, 35.4, "Bookshelf, Summit of Eternity" },
    aisarra   = { 2482, 71.1, 51.2, "Aisarra Nightmeadow, Summit of Eternity" },
    summit    = { 2482, 89.7, 32.6, "Hyjal Summit entrance, Mount Hyjal" },
    dendrite  = { 1450, 56.2, 30.6, "Dendrite Starblaze, Nighthaven" },
    orokai    = { 1450, 41.5, 43.6, "Orokai, Moonglade" },
}

-- Mount Hyjal, from The Dying God to the Summit of Eternity. Takes four orders, starting at h.
function ns.HyjalChain(S, R, h)
    S(h, "Mount Hyjal: The Dying God", "Learn the flight path on the way: Fayran Elthas, 68.6, 44.1. This chain can be done "
        .. "alone and gives the first Guardians of Hyjal reputation.")
    R("velician", "Accept The Dying God from Velician", { a = 96321, par = true })
    R("crow", "Curious Crow: turn in, accept An Oldstone But An Old Friend", { t = 96321, a = 96131 })
    R("ketharas", "Ketharas: turn in, accept Aid from Moonglade", { t = 96131, a = 92612 })
    S(h + 1, "Moonglade")
    R("dendrite", "Dendrite Starblaze: turn in, accept The Ancient, Orokai", { t = 92612, a = 96209 })
    R("orokai", "Orokai: turn in, accept Stolen Power", { t = 96209, a = 95006 })
    R("orokai", "Speak with Orokai again and hear them out", { o = 95006 })
    R("dendrite", "Dendrite: turn in, accept The Pact", { t = 95006, a = 93773 })
    S(h + 2, "Mount Hyjal: the Wild Gods", "One loop: Ketharas, the shrine, the crow, Jereman, Marrosis, Dae'gun, Renalard, "
        .. "back to Ketharas.")
    R("ketharas", "Ketharas: turn in The Pact, accept Taking to New Heights", { t = 93773, a = 92171 })
    R("ketharas", "Ketharas: accept The Capricious Corvid", { a = 96930, after = { 93773 } })
    R("omnuron", "Skylord Omnuron: turn in, accept A Bit of the Sky", { t = 92171, a = 92500 })
    R("jewel", "Take the Jewel of the Horizon from the harpy nests", { o = 92500 })
    R("crow", "Curious Crow: turn in, accept Heading Up the Mountain", { t = 96930, a = 96931 })
    R("jereman", "Touch the Crow Effigy on the bridge to call Jereman. Turn in, accept The Balance of Life and Death",
        { t = 96931, a = 96939 })
    R("jereman", "Jereman: accept A Clever Creature", { a = 96964, after = { 96931 } })
    R("marrosis", "Marrosis: turn in, accept Stolen Life", { t = 96939, a = 92317 })
    R("ravener", "Loot a Drop of Stolen Life from the raveners beside Marrosis", { o = 92317 })
    R("renalard", "Renalard: turn in, accept Ashes of the Legion Ascent", { t = 96964, a = 92335 })
    R("azgalor", "Take Azgalor's Ashes in the ruins of Dae'gun", { o = 92335 })
    R("ketharas", "Ketharas: turn in Stolen Life", { t = 92317 })
    R("ketharas", "Ketharas: turn in Ashes of the Legion Ascent", { t = 92335 })
    R("ketharas", "Ketharas: turn in A Bit of the Sky", { t = 92500 })
    R("ketharas", "Ketharas: accept The Staff of the Mountain", { a = 90647, after = { 92317, 92335, 92500 } })
    S(h + 3, "Mount Hyjal: Summit of Eternity")
    R("tiala", "Tiala Whitemane: turn in, accept Paying Back the Pact", { t = 90647, a = 92169 })
    R("tiala", "Use the Staff of the Mountain on 10 of the Blackthorne Pact, then kill them", { o = 92169 })
    R("tiala", "Tiala: turn in, accept Ve'han's Fall", { t = 92169, a = 92833 })
    R("vehan", "Use the Staff on Ve'han Talongrasp, then kill him", { o = 92833 })
    R("notes", "Accept Challenger of the Gods from the bookshelf beside Ve'han", { a = 93521, after = { 92169 } })
    R("tiala", "Tiala: turn in Ve'han's Fall, accept Return to Jereman", { t = 92833, a = 99670 })
    R("tiala", "Tiala: accept Work Well Done", { a = 93848, after = { 92833 } })
    R("tiala", "Tiala: turn in Challenger of the Gods", { t = 93521 })
    R("jereman", "Turn in Return to Jereman", { t = 99670 })
    R("ketharas", "Turn in Work Well Done to Ketharas", { t = 93848 })
end

-- The three quests inside Hyjal Summit.
function ns.HyjalSummit(R)
    R("summit", "Inside, Jereman: accept The Gods of the Summit (+200)", { a = 93314, par = true })
    R("summit", "Explore the Verdant Labyrinth, the Undergrove and the Southern Peaks", { o = 93314 })
    R("summit", "Jereman: turn in, accept The Darkness Below (+200)", { t = 93314, a = 99600 })
    R("summit", "Go down into the depths below Hyjal", { o = 99600 })
    R("summit", "Jereman: turn in, accept The Wild King Must Die (+200)", { t = 99600, a = 99602 })
    R("summit", "Kill the Wild King", { o = 99602 })
    R("summit", "Turn in The Wild King Must Die", { t = 99602 })
end
