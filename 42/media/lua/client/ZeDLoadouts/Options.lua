-- ZeD-Loadouts/42/media/lua/client/ZeDLoadouts/Options.lua
-- ============================================================================
-- ZeD-GUI: LOADOUTS. The add-on's check on ZeD, and its two options. Client.
-- Pure ASCII.
--
-- THE CHECK. Every file of the add-on starts with
--     require "ZeDLoadouts/Options"
--     if not ZeDLoadouts.ready() then return end
-- ready() is true when ZeD-GUI 1.0's add-on API is there (ZeD.API.VERSION 1 or
-- later, ZeD's ZeD_AddonAPI.lua). Without it (ZeD missing, or a ZeD older than
-- 1.0, which still had Loadouts built in) the add-on does nothing at all, and
-- says so once in the console.
--
-- THE OPTIONS, made with the game's PZAPI.ModOptions under the add-on's own id
-- "ZeDLoadouts" (they save in Zomboid/Lua/ModOptions.ini like any mod's):
--   loadouts   Off (the default) / On: the one switch for all of it. Off hides
--              the Equip tab's fold and to-do, the Journal page, the item
--              card's Lists mark, the right-click rows, the Loadouts ring and
--              Restock; the saved lists stay with the character.
--   restock    Hardcore / Casual (the default) / Accessible: how Restock and
--              Unpack go (ZeD_Restock.lua reads it each time).
-- A combo is saved as its item's POSITION: the items only ever grow at the end.
--
-- ZeD shows them in its Additions group (ZeD.Options.addRows, after Hidden
-- facts; Restock only while Loadouts is on) and joins both to its Additions
-- preset (ZeD.Options.joinPreset). Both were ZeD's own options (owner ZeD_UI)
-- before 1.0: a player's saved values are carried over once (carry, below).
-- ============================================================================

require "PZAPI/ModOptions"
require "ZeD/ZeD_AddonAPI"
require "ZeD/Tr"

ZeDLoadouts = ZeDLoadouts or {}
local LO = ZeDLoadouts

LO.OWNER = "ZeDLoadouts"      -- the PZAPI.ModOptions id (and mod.info id)
LO.NAME = "ZeD-GUI: Loadouts" -- the Mods page's heading: the mod's name, not translated

-- one line in the console, the first time the add-on finds it cannot run
local function tell(why)
    if LO._told then return end
    LO._told = true
    print("[ZeD-GUI: Loadouts] " .. why .. ": the add-on is off")
end

--- True when ZeD-GUI's add-on API (version 1 or later) is loaded and ZeD no longer has Loadouts built in.
--- Otherwise false, and one line in the console the first time it is asked.
function LO.ready()
    if not (ZeD and ZeD.API and (ZeD.API.VERSION or 0) >= 1) then
        tell("needs ZeD-GUI 1.0 or later (its add-on API was not found)")
        return false
    end
    -- a ZeD build from before the split still makes its own Loadouts switch (Settings.lua's loadoutsOption) and
    -- loads its own copy of these files: two copies would both register, so this one stays out
    if ZeD.Settings and ZeD.Settings.loadoutsOption then
        tell("this ZeD-GUI build still has Loadouts built in")
        return false
    end
    return true
end

-- ---------------------------------------------------------------------------
-- THE OPTIONS (made at file load, so they exist on the main menu)
-- ---------------------------------------------------------------------------
if LO.ready() and not LO.opts then
    local opts = PZAPI.ModOptions:create(LO.OWNER, LO.NAME)
    LO.opts = opts

    -- Loadouts and outfits: item 1 Off (the default), item 2 On (what ZeD setup's checkbox expects)
    local loadouts = opts:addComboBox("loadouts", ZeD.tr("UI_ZeD_Settings_Loadouts"), ZeD.tr("UI_ZeD_Settings_LoadoutsTip"))
    loadouts:addItem(getText("UI_Off"), true)    -- default
    loadouts:addItem(getText("UI_On"), false)
    LO.loadoutsOption = loadouts

    -- Restock: Hardcore takes from what is in reach now, Casual (the default) as containers come into reach,
    -- Accessible walks the building for you
    local restock = opts:addComboBox("restock", ZeD.tr("UI_ZeD_Settings_Restock"), ZeD.tr("UI_ZeD_Settings_RestockTip"))
    restock:addItem(ZeD.tr("UI_ZeD_Settings_RestockHardcore"), false)
    restock:addItem(ZeD.tr("UI_ZeD_Settings_RestockCasual"), true)    -- default
    restock:addItem(ZeD.tr("UI_ZeD_Settings_RestockAccessible"), false)
    LO.restockOption = restock

    -- On ZeD setup: in ZeD's Additions group after Hidden facts. Restock shows only while Loadouts is on. The names
    -- and help are drawn through ZeD.tr each frame (nameKey, tipKey), so the test language reaches them.
    if ZeD.Options and ZeD.Options.addRows and ZeD.Options.joinPreset then
        ZeD.Options.addRows { owner = LO.OWNER, into = "UI_ZeD_Options_ZedAdditions", afterRow = "hiddenFacts",
            rows = {
                { "loadouts", "onoff", default = 1, nameKey = "UI_ZeD_Settings_Loadouts", tipKey = "UI_ZeD_Settings_LoadoutsTip" },
                { "restock", "radio", default = 2, showIf = "loadouts",
                  nameKey = "UI_ZeD_Settings_Restock", tipKey = "UI_ZeD_Settings_RestockTip" },
            } }
        -- the Additions preset: Vanilla leaves Loadouts off, Vanilla Plus turns it on with Restock Casual, Vanilla
        -- Accessible with Restock Accessible. wasOn: a player who had ZeD's options saved before the Loadouts switch
        -- existed starts with it on, as before 1.0.
        ZeD.Options.joinPreset { owner = LO.OWNER, id = "loadouts", presets = { 1, 2, 2 }, wasOn = 2 }
        -- (Vanilla leaves Restock as it is: it does nothing while Loadouts is off)
        ZeD.Options.joinPreset { owner = LO.OWNER, id = "restock", presets = { nil, 2, 3 } }
    end
end

--- Loadouts and outfits on? Every surface asks as it draws, so a change applies at once.
function LO.loadoutsOn()
    local o = LO.loadoutsOption
    return o ~= nil and (o:getValue() or 1) == 2
end

-- ---------------------------------------------------------------------------
-- THE CARRY: the values a player saved while the two options were ZeD's own (owner ZeD_UI, before 1.0) become the
-- add-on's, once. Only while the add-on has no saved line of its own for the option; after the next save it has
-- one, and the old line is never read again. Runs after the preset join above (its wasOn is only the start for a
-- player with no old value). ZeD.Settings.savedValue reads ModOptions.ini as the game started.
-- ---------------------------------------------------------------------------
function LO.carry()
    if LO._carried or not LO.opts then return end
    local S = ZeD and ZeD.Settings
    if not (S and S.savedValue) then return end   -- (ZeD's Settings.lua not loaded yet: OnGameBoot tries again)
    LO._carried = true
    for _, id in ipairs({ "loadouts", "restock" }) do
        local o = LO.opts.dict and LO.opts.dict[id]
        local old = S.savedValue("ZeD_UI", id)   -- (a number, false for a line with no number, nil for none)
        if type(old) ~= "number" then old = nil end
        if o and S.savedValue(LO.OWNER, id) == nil and old and o.values and o.values[old] then
            o:setValue(old)
        end
    end
end
LO.carry()                                       -- ZeD loads first (mod.info requires it), so normally now
if Events and Events.OnGameBoot then Events.OnGameBoot.Add(LO.carry) end   -- and once more, in case

return LO
