# AttunePath

![AttunePath logo](release/logo.png)

Step-by-step guides for World of Warcraft: Forever. AttunePath shows what to do next, ticks steps off as you do them, and sets a
waypoint to the next one. No other addons are required.

| Folder | What it is |
| --- | --- |
| `AttunePath` | The core: tracker, window, waypoints and commands. Needed by every guide. |
| `AttunePath_Leveling` | Leveling 1-60 |
| `AttunePath_Onyxia` | Onyxia attunement |
| `AttunePath_Tier05` | Tier 0.5 set |
| `AttunePath_RaidPrep` | Raid prep |
| `AttunePath_Reputation` | Reputation for nine factions |
| `AttunePath_Gold` | Gold making |
| `AttunePath_Events` | Seasonal events |

## Install

Copy the `AttunePath` folders into `World of Warcraft\_forever_\Interface\AddOns`, restart the game and type `/ap`.

This is a beta: most routes have only been checked by simulation, not played from start to end.

## Tests and releases

`node tests/run.mjs` plays every guide from start to end against a stand-in for the game, for both sides and from different levels.
It needs Node.js and Lua 5.4, and takes about a minute and a half.

To release: set the version in every `.toc`, add its part to the changelog, then push a tag such as `v1.0.0-beta6`. GitHub runs the
tests and, if they pass, makes the release and sends it to CurseForge.

More: [commands and how to write a guide](AttunePath/README.md), [changelog](AttunePath/CHANGELOG.md),
[credits and data sources](AttunePath/CREDITS.md). License: [GPL-3.0](LICENSE).
