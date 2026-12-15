# GatherMate2 Map Filter

A button on the world map for [GatherMate2](https://www.curseforge.com/wow/addons/gathermate2)'s icons:

- **Right-click** shows or hides all GatherMate2 icons on the world map.
- **Left-click** opens a menu: the same switch on top, then a submenu per profession
  (Herbalism, Mining, Fishing, Treasure, ...) with a count of the nodes that show. In a
  submenu, **Select All** shows or hides the whole profession at once, and every node can be
  ticked on or off by itself.

![The world map with GatherMate2's herb and ore icons, the map button in the row of world map buttons, and its menu: World Map Icons, then Herbalism, Mining, Fishing and Treasure each with a count; the Mining submenu open with Select All and a box per node, the three lowest veins unticked.](media/menu.svg)

The button sits in the row of world map buttons that other addons share through
Krowi_WorldMapButtons, so it does not overlap them. Its icon is greyed while the icons are off.

> [!NOTE]
> **Inspiration:** GatherMate2 World Map Toggle, which didn't work on Classic for me. This is my
> own take, with Krowi's world map buttons and a filter per node.

For Classic Era and WoW: Forever. Requires GatherMate2.

## How it works

Everything the menu changes is a GatherMate2 setting of the active profile, the same ones its
Filters page (`/gathermate` → Filters) writes: `showWorldMap`, and `filter[nodeType][nodeID]`. After
each change it sends `GatherMate2ConfigChanged`, the message GatherMate2's own options send, so its
map icons redraw at once and the Filters page agrees with the menu.

The professions and node names are read from that Filters page (the AceConfig table `GM2/Filter`),
not rebuilt here: GatherMate2 already leaves out what a client does not have (gas clouds on
Classic Era, archaeology before Cataclysm) and translates the names. The list is read once, the
first time the menu opens.

Krowi_WorldMapButtons is embedded through the `.pkgmeta` externals; Ace3 comes with GatherMate2.

With _DebugLog installed, `Debug.lua` logs what the button and menu change in a tab of its own under
`/dl`.

## Development

`tests/setup-lua.ps1` installs Lua 5.1, busted, luacov and StyLua into `.lua\`. Then:

```
.lua\bin\lua.exe tests\check.lua          lint, then the tests with the coverage check
.lua\bin\lua.exe tests\check.lua test     the tests only
.lua\bin\lua.exe tests\check.lua format   format with StyLua
```

The tests run the addon in a simulated client (`tests/wow.lua`) and need 100% line coverage; the
lint needs WoW Lua LS at 100% type coverage. `Libs\` is not in git: for a local copy, take
Krowi_WorldMapButtons at the commit in `.pkgmeta`.
