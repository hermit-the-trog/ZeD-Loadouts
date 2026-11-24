# ZeD-GUI: Loadouts

*Nov 23 2026. An add-on for ZeD-GUI 1.0. Until 1.0 this was part of ZeD-GUI itself; the director moved it out so ZeD's
plug-in points ship ready for add-ons, and this add-on is the worked example of them (ZeD-GUI's `docs/ADDON_API.md`).*

## What it is

Loadouts and outfits saved per character: what you carry and what you wear, kept as lists in the character's save
(its mod data, so each player in multiplayer has their own). Where it shows:

- the Equip tab: a Loadouts fold under the doll and the lists, and a to-do of what is missing, in the drawer where the
  item card opens; the doll marks the missing pieces, faint, in their empty slots
- the Journal: a Loadouts page to build and edit the lists
- the item card: a Lists mark, and "In lists" in its body
- the right-click menu: Save to loadout, Save to outfit
- the controller: a Loadouts ring on the Character wheel
- Restock: the lists' things put on you from the containers around you, with the game's own timed actions; Unpack
  puts things back where their kind lives when you are home

Its two options are in ZeD setup's Additions group: Loadouts and outfits (Off for a new player) and Restock (Hardcore,
Casual, Accessible; shown while Loadouts is on). They join ZeD's Additions preset as they did when they were ZeD's.

## The pieces

| File | What it does |
|---|---|
| `42/mod.info` | names the mod, `require=\ZeD_UI` so ZeD-GUI loads first |
| `42/media/lua/client/ZeDLoadouts/Options.lua` | the check on ZeD (`ZeDLoadouts.ready()`), the two options, the carry of a player's values from ZeD's own owner |
| `.../ZeDLoadouts/ZeD_Lists.lua` | the lists' data and rules (`ZeD.Lists`) |
| `.../ZeDLoadouts/ZeD_ListsMenu.lua` | the right-click rows, the item card's mark and section (`ZeD.ListsUI`) |
| `.../ZeDLoadouts/ZeD_EquipLoadout.lua` | the Equip tab's fold and to-do, the doll's marks, the Loadouts ring (`ZeD.EquipLoadout`) |
| `.../ZeDLoadouts/ZeD_JournalLists.lua` | the Journal's Loadouts page (`ZeD.JournalLists`) |
| `.../ZeDLoadouts/ZeD_Restock.lua` | Restock and Unpack (`ZeD.Restock`) |
| `.../ZeDLoadouts/ZeD_RestockPin.lua` | the pinned to-do while a run goes (`ZeD.RestockPin`) |
| `42/media/lua/shared/Translate/<LANG>/UI.json` | every word, in ZeD's 28 languages (the same key names they had in ZeD) |
| `42/media/textures/ZeD/wheel/<size>/zw_<id>.png` | the six pixel icons (outfit, loadout, each with a plus and a minus) and their marks |
| `42/poster.png`, `42/icon.png` | placeholders for the director's art, made from the loadout icon |
| `i18n/UI_ZeDLoadouts.context.md` | notes for translators |
| `tests/` | the tests, run outside the game (below) |
| `tools/wheelpx/` | the icons' drawings and their export, with ZeD's pixel kit |

The Lua sits in `client/ZeDLoadouts/`, not `client/ZeD/`: a file at the same path as one of ZeD's would shadow it or
be shadowed. The module names stay ZeD's (`ZeD.Lists` and the rest), as they were before 1.0, so scripts that drove
the feature still find it.

## How it talks to ZeD

Only through ZeD's add-on API (ZeD-GUI's `docs/ADDON_API.md` has each point): every file starts with

```lua
require "ZeDLoadouts/Options"
if not ZeDLoadouts.ready() then return end   -- ZeD.API.VERSION 1 or later
```

so with ZeD missing, or a ZeD older than 1.0, nothing runs and the console says so once. The parts register on
`OnGameBoot`: `ZeD.EquipmentTab.addSection` (the fold, with the to-do as its takeover), `ZeD.EquipDoll.addOverlay`,
`ZeD.DpadWheels.addSlice`, `ZeD.JournalTab.addPage`, `ZeD.ItemCard.addMark` / `addSection` / `addGen`,
`ZeD.PxIcon.addWarm` / `addMark`. The options use `ZeD.Options.addRows` and `joinPreset` at file load.

The options were ZeD's own (owner `ZeD_UI`) before 1.0. The add-on makes them under its own owner, `ZeDLoadouts`,
with the same ids and items, and carries a player's saved values once: while ModOptions.ini has no line of the
add-on's for an option and has ZeD's, the add-on takes ZeD's (`ZeD.Settings.savedValue`).

## Testing

Lua 5.1, outside the game, against a ZeD-GUI checkout:

```
set ZED_ROOT=<the ZeD-UI folder>      (else ../ZeD-UI beside this folder)
python tests/run_tests.py             every test; or name some: python tests/run_tests.py boot options
lua51 tests/boot_sim.lua              one by hand, from this folder
```

- `boot_sim`: the seven files load on stubs with ZeD's real add-on API, register every part; with no ZeD they do nothing
- `options_sim`: the options on ZeD's real `Settings.lua`: the presets, the start-on, the carry from ZeD's owner
- `source_sim`: the checks ZeD's sims made on these files, and the words in all 28 languages
- `card_lists_sim`: ZeD's item card with the Lists mark registered, frame by frame against the card before the plug-in
  points (needs ZeD's git history)
- `restock_scan_sim`: Restock's building walk against the code before its fix (needs ZeD's git history)

The icons: `python tools/wheelpx/export_lists.py` draws them into `42/media/textures/` (`--check` compares only).
