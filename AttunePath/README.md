# AttunePath

Step-by-step guides for WoW: Forever with automatic tracking and waypoints.

| Folder | What it is |
| --- | --- |
| `AttunePath` | The core: tracker, window, waypoints, commands. Needed by every guide. |
| `AttunePath_Leveling` | Leveling 1-60 |
| `AttunePath_Onyxia` | Onyxia attunement |
| `AttunePath_Tier05` | Tier 0.5 set |
| `AttunePath_RaidPrep` | Raid prep: arcanums, enchants, consumables, resistances |
| `AttunePath_Reputation` | Reputation: five factions. What each is for and how to earn it is in `Factions.lua`, steps in `Route.lua` |
| `AttunePath_Gold` | Gold making: weekly quest, cooldowns, quests that pay gold, farms, selling. Its numbers are in `Data.lua` |
| `AttunePath_Events` | Seasonal events: shows the one that is on now. Dates are in `Calendar.lua`, steps in `Route.lua` |

Commands: `/ap` opens the window, `/ap options` has the settings, `/ap guides` lists the guides, `/ap level`, `/ap ony`, `/ap t05`, `/ap raid`, `/ap rep`, `/ap gold` and `/ap events` switch.
`/ap together` shows Onyxia, Tier 0.5, Raid prep and Reputation as one route with the fewest trips.
Also `hud`, `way`, `auto`, `lock`, `scale 0.8`, and `reset` (tracker and window back to their default place and size).
The game's Key Bindings have keys for the window, the tracker and the waypoint, under AddOns.

To turn a guide off, right-click it on the Guides page, or untick it in WoW's AddOns list.

## Other addons

None are needed. If they are loaded, AttunePath uses them (`Addons.lua`):

- **Questie**: clicking a step without an exact spot shows that quest's spots on the map. Options has a switch to follow
  every step.
- **NeedRoll**: right-click an item to see where it comes from, shift-click a step to look up its quest, and open raid
  loot and faction rewards from their tabs.
- **Auctionator**: prices from your last scan in the shopping lists.
- **TomTom**, or an addon that offers the same calls: waypoints.

## Guides that share trips

Packs with `## X-AttunePath-Shared: 1` in their toc can be shown together. Each of their stops needs an `order` number.
Stops with the same number are the same trip and become one stop, so use the numbers in the existing `Route.lua` files.
The numbers differ per faction up to 330. A stop can have `shared`, a better title for when it is merged. Inside a
merged stop, steps with a higher `late` come later. A quest step that two guides have is shown once: the optional one gives
way to the main one, and a guide with `yields = true` gives way to the others. Routes that two guides use are in `Shared.lua`.

## Pages

Every guide has the same pages: Overview, Route, Shopping (when a guide has `needs`), then its own `tabs` under a heading.
The Overview shows the current step, what you are waiting for and per guide its goals and progress. A guide adds to it with:

- `goals`: `{ { id = "stage", label = "Goal", default = 4, options = { { value, text, note } } } }`. Read the pick with
  `ns.Goal(guideId, goalId, default)` and leave out what it does not need in `hidden(step, stop)`. Bring `get` and `set` to
  keep the choice somewhere else. `options` can be a function.
- `overview(list)`: extra lines.

## Adding a guide

Make a folder next to `AttunePath`, for example `AttunePath_Example`, with two files. Nothing in the core changes.
WoW only finds new folders when it starts, so restart the game after adding one.

`AttunePath_Example.toc`

    ## Interface: 16001
    ## Title: AttunePath: Example
    ## Notes: Shown under the guide's name in the Guides tab.
    ## Dependencies: AttunePath
    ## LoadOnDemand: 1
    ## X-AttunePath-Guide: example
    ## X-AttunePath-Title: Example
    ## X-AttunePath-Levels: 10-60

    Guide.lua

`Guide.lua`

    AttunePath.RegisterGuide({
        id = "example",                -- same as X-AttunePath-Guide
        title = "Example",
        chains = { { id = "main", label = "EX", name = "Example", color = "ffffc83d" } },
        build = function(faction, class)
            return {
                { title = "First stop", tip = "Shown under the title.", steps = {
                    { c = "main", a = 1234, at = { 1453, 50.0, 60.0, "Some NPC, Stormwind" }, text = "Accept the quest" },
                    { c = "main", o = 1234, at = { 1429, 40.0, 50.0, "Wolves, Elwynn" }, text = "Kill wolves" },
                    { c = "main", t = 1234, at = { 1453, 50.0, 60.0, "Some NPC, Stormwind" }, text = "Hand it in" },
                } },
            }
        end,
    })

Step fields: `c` chain, `at` place (`{ uiMapID, x, y, name }` or a key of the guide's `places`), `text`, and one of
`a` accept quest, `t` hand in quest, `o` quest objective (`part` names one of several), `i` item `{ id, count }` for
quest `q`, `lvl` reach a level. A quest can be a list of ids (any of them counts). `par` = can be done at any time,
`need` = items, gold or reputation without which the step is held back (see `short` in `Core.lua`), `bring` = the same, but only
a warning, `opt` = optional, `use` = an item (or list) to click for this step: it gets a button beside the tracker, as items the game ties to a
quest do by themselves, `after` = quests that must be done before this one can be accepted. For anything else, give a step a
`key` (unique name) and `done()`, and if you like `count()` (progress text) or `tab` (opens that tab when clicked).

Optional guide fields: `needs()`, `gold()` and `also()` (fill the Shopping tab, which adds up all open guides), `tabs` (`{ { id, label, draw = function(list) } }`), `tracker(list)`, `tooltip(itemID)`,
`hidden(step, stop)`, `canAccept(step)` (returns can, reason to wait), `begin()`, `refresh()`, `event(name, arg)`,
`enter()`, `key(step)`, `info(step)`, `progress(state)`, `notNearby(step)`, `folded`, `finished`.

## License and credits

GPL-3.0, see `LICENSE.txt`. Sources are in `CREDITS.md`, changes in `CHANGELOG.md`.
