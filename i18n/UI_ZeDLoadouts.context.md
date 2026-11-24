# ZeD-GUI: Loadouts translation context

The notes for translators that ZeD-GUI kept in its own `ZeDUI/i18n/UI_ZeD.context.md` for these keys, moved here with
the keys (1.0, Nov 23 2026). The rules of ZeD's file hold: keep `%1` to `%4` and markup like `<LINE>`; **Max** is the
most characters that fit, "-" no fixed limit; sentence case, as ZeD writes it.

The keys live in `42/media/lua/shared/Translate/<LANG>/UI.json` of this add-on (the same key names they had in ZeD).
A key with no row here has no notes yet: its English and the file that draws it say where it shows.

## Lists (the Journal's loadouts and outfits)

| Key | English | Where it shows | Max |
|---|---|---|---|
| `UI_ZeD_Lists_EmptySec` | `Nothing here yet. Add what you carry, or open an item's menu: Save to loadout.` | Character window, Journal tab, Lists: the one dim line in a loadout's empty section. After the colon, the item menu's option as `UI_ZeD_Lists_SaveToLoadout` has it. No mouse words: a controller opens the item's menu too | - |
| `UI_ZeD_Lists_EmptyWorn` | `Nothing here yet. Add what you wear, or open a piece's menu: Save to outfit.` | Character window, Journal tab, Lists: the one dim line in an outfit's empty section. After the colon, the menu's option as `UI_ZeD_Lists_SaveToOutfit` has it. No mouse words | - |
