-- ZeD-Loadouts/tests/options_sim.lua  (Nov 23 2026, when Loadouts left ZeD-GUI for this add-on)
-- The add-on's two options on ZeD-GUI's real Settings.lua and AddonOptions.lua, with no game running (the harness is
-- ZeD's plugin_points_sim, small). Before 1.0 ZeD made "loadouts" and "restock" under its own owner (ZeD_UI); now the
-- add-on makes them under ZeDLoadouts, and a player's values must come with them:
--   NEW       a new player: Loadouts Off, Restock Casual; both are additions with the presets they had (Vanilla off,
--             Vanilla Plus on with Casual, Vanilla Accessible on with Accessible); the rows sit in ZeD setup's
--             Additions after Hidden facts, Restock only while Loadouts is on; ZeD makes neither option itself
--   EXISTING  a player who had ZeD saved before the Loadouts switch existed (ZeD's lines, none for it): Loadouts on
--   CARRY     a player who saved them under ZeD_UI: the values carried over once (Off stays Off, a Restock pick stays);
--             a player whose file has the add-on's own lines: nothing carried (those lines win)
--   ORDER     the add-on's file loading before ZeD's Settings.lua: the joins wait for it, the carry runs at OnGameBoot
-- Run from the add-on's folder:  lua51 tests/options_sim.lua   (ZED_ROOT: ZeD-GUI's folder; else ../ZeD-UI beside it)
-- It prints FAIL lines and a last line "options_sim: N checks, M failed", and exits 1 if any failed.

local ADDON = string.gsub(arg and arg[0] or "", "tests[/\\]options_sim%.lua$", "")
local ZED = os.getenv("ZED_ROOT")
ZED = ZED and (string.gsub(ZED, "[/\\]+$", "") .. "/") or (ADDON .. "../ZeD-UI/")

local checks, failed = 0, 0
local function check(name, ok, detail)
    checks = checks + 1
    if not ok then
        failed = failed + 1
        print("FAIL " .. name .. (detail ~= nil and (" (" .. tostring(detail) .. ")") or ""))
    end
end
local function section(s) print("-- " .. s) end
local function noop() end
local function readFile(p)
    local f = io.open(p, "rb")
    if not f then return nil end
    local s = f:read("*a")
    f:close()
    return (string.gsub(s, "\r\n", "\n"))
end
local function run(name, src)
    local f, err = loadstring(src or "", "=" .. name)
    check(name .. " loads", f ~= nil, err)
    if not f then return end
    local ok, e = pcall(f)
    check(name .. " runs", ok, e)
end

local AO_SRC = readFile(ZED .. "42/media/lua/shared/ZeD/AddonOptions.lua")
local SET_SRC = readFile(ZED .. "42/media/lua/client/ZeD/Settings.lua")
local OPT_SRC = readFile(ADDON .. "42/media/lua/client/ZeDLoadouts/Options.lua")
check("ZeD's AddonOptions.lua and Settings.lua found", AO_SRC ~= nil and SET_SRC ~= nil, ZED)
check("the add-on's Options.lua found", OPT_SRC ~= nil)

-- the game, as little as Settings.lua needs
local FILES = {}
function getFileReader(name)
    local s = FILES[name]
    if not s then return nil end
    local lines, i = {}, 0
    for l in (s .. "\n"):gmatch("(.-)\n") do lines[#lines + 1] = l end
    return { readLine = function() i = i + 1; return lines[i] end, close = noop }
end
function getFileWriter() return { write = noop, close = noop } end
getText = function(k) return k end
getTextOrNull = getText
getCore = function() return { getOptionClock24Hour = function() return true end } end
getSpecificPlayer = function() return nil end
getPlayer = getSpecificPlayer
isClient = function() return false end
require = noop
local BOOT = {}
Events = setmetatable({}, { __index = function(t, k)
    local e = { Add = function(fn) if k == "OnGameBoot" then BOOT[#BOOT + 1] = fn end end, Remove = noop }
    rawset(t, k, e)
    return e
end })
local function newOption(id)
    local o = { id = id, values = {}, selected = 1 }
    function o:addItem(name, isDefault)
        self.values[#self.values + 1] = name
        if isDefault then self.selected = #self.values end
    end
    function o:getValue() return self.selected end
    function o:setValue(v) self.selected = v end
    return o
end
local OPTS = {}
local function newOpts()
    local opts = { dict = {} }
    local function add(self, id) local o = newOption(id); self.dict[id] = o; return o end
    return setmetatable(opts, { __index = function(t, k)
        if k == "addComboBox" or k == "addTickBox" or k == "addMultipleTickBox" or k == "addSlider" then return add end
        return noop
    end })
end

-- a game start with this ModOptions.ini: ZeD's files, then the add-on's (addonFirst: the add-on's Options.lua before
-- ZeD's Settings.lua), then OnGameBoot
local function start(ini, addonFirst)
    FILES["ModOptions.ini"] = ini
    OPTS, BOOT = {}, {}
    ZeD = { tr = function(k) return k end, logOnce = noop, API = { VERSION = 1 } }
    ZeDLoadouts = nil
    PZAPI = { ModOptions = { create = function(_, id) local o = newOpts(); OPTS[id] = o; return o end, save = noop, load = noop,
        getOptions = function(_, id) return OPTS[id] end } }
    run("AddonOptions.lua", AO_SRC)
    if addonFirst then run("Options.lua (before Settings)", OPT_SRC) end
    run("Settings.lua", SET_SRC)
    if not addonFirst then run("Options.lua", OPT_SRC) end
    for _, fn in ipairs(BOOT) do pcall(fn) end
    local mine = OPTS.ZeDLoadouts and OPTS.ZeDLoadouts.dict or {}
    return mine.loadouts and mine.loadouts:getValue(), mine.restock and mine.restock:getValue(), mine
end
local function inIds(id)
    for _, k in ipairs(ZeD.Settings and ZeD.Settings.ADDITION_IDS or {}) do if k == id then return true end end
    return false
end

-- ===========================================================================
section("NEW: a new player")
-- ===========================================================================
do
    local lo, rs, mine = start(nil)
    check("Loadouts Off, Restock Casual", lo == 1 and rs == 2, tostring(lo) .. "/" .. tostring(rs))
    check("ZeD makes neither option itself", OPTS.ZeD_UI and OPTS.ZeD_UI.dict.loadouts == nil and OPTS.ZeD_UI.dict.restock == nil)
    check("both are additions, by the add-on's owner", inIds("ZeDLoadouts.loadouts") and inIds("ZeDLoadouts.restock"))
    local P = ZeD.Settings and ZeD.Settings.ADDITION_PRESETS or {}
    check("the presets as before 1.0 (Vanilla off, Plus on with Casual, Accessible on with Accessible)",
        P[1] and P[1]["ZeDLoadouts.loadouts"] == 1 and P[1]["ZeDLoadouts.restock"] == nil and P[2]["ZeDLoadouts.loadouts"] == 2
        and P[2]["ZeDLoadouts.restock"] == 2 and P[3]["ZeDLoadouts.loadouts"] == 2 and P[3]["ZeDLoadouts.restock"] == 3)
    local zo = OPTS.ZeD_UI
    if zo and zo.dict.additionsPreset and mine.loadouts then
        zo.dict.additionsPreset.onChange(nil, 3)
        check("Vanilla Accessible turns Loadouts on with Restock Accessible", mine.loadouts:getValue() == 2 and mine.restock:getValue() == 3)
        zo.dict.additionsPreset.onChange(nil, 1)
        check("Vanilla turns Loadouts off and leaves Restock", mine.loadouts:getValue() == 1 and mine.restock:getValue() == 3)
        if ZeD.Settings.liteAdditions then
            mine.loadouts:setValue(2)
            pcall(ZeD.Settings.liteAdditions)
            check("Lite puts Loadouts off (the Vanilla preset)", mine.loadouts:getValue() == 1)
        end
    end
    local a = ZeD.Options.rowAdds and ZeD.Options.rowAdds[1]
    check("the rows: ZeD setup's Additions, after Hidden facts, Restock only while Loadouts is on", a and a.owner == "ZeDLoadouts"
        and a.into == "UI_ZeD_Options_ZedAdditions" and a.afterRow == "hiddenFacts" and a.rows[2].showIf == "loadouts")
end

-- ===========================================================================
section("EXISTING: a player from before the Loadouts switch")
-- ===========================================================================
do
    local lo = start(table.concat({ "combobox|ZeD_UI|ammoBox|2", "combobox|ZeD_UI|additionsPreset|4" }, "\n"))
    check("starts with Loadouts on (as before 1.0)", lo == 2, lo)
end

-- ===========================================================================
section("CARRY: values saved under ZeD_UI before 1.0")
-- ===========================================================================
do
    local lo, rs = start(table.concat({ "combobox|ZeD_UI|ammoBox|2", "combobox|ZeD_UI|loadouts|1", "combobox|ZeD_UI|restock|3" }, "\n"))
    check("Off saved: stays Off (not the start-on)", lo == 1, lo)
    check("Restock Accessible saved: carried", rs == 3, rs)
    lo, rs = start(table.concat({ "combobox|ZeD_UI|ammoBox|2", "combobox|ZeD_UI|loadouts|2", "combobox|ZeD_UI|restock|1" }, "\n"))
    check("On saved: On; Hardcore saved: Hardcore", lo == 2 and rs == 1, tostring(lo) .. "/" .. tostring(rs))
    -- after the first save the add-on has lines of its own: the old ones are never read again (the game's own load sets
    -- the add-on's values from its lines; here they keep their start, so a carry would show)
    lo, rs = start(table.concat({ "combobox|ZeD_UI|loadouts|2", "combobox|ZeD_UI|restock|1",
                                  "combobox|ZeDLoadouts|loadouts|1", "combobox|ZeDLoadouts|restock|2" }, "\n"))
    check("the add-on's own lines: nothing carried, no start-on", lo == 1 and rs == 2, tostring(lo) .. "/" .. tostring(rs))
    lo = start(table.concat({ "combobox|ZeD_UI|ammoBox|2", "combobox|ZeD_UI|loadouts|" }, "\n"))
    check("a line with no number: not carried (the start-on holds)", lo == 2, lo)
end

-- ===========================================================================
section("ORDER: the add-on's file before ZeD's Settings.lua")
-- ===========================================================================
do
    local lo, rs = start(table.concat({ "combobox|ZeD_UI|ammoBox|2", "combobox|ZeD_UI|loadouts|1", "combobox|ZeD_UI|restock|3" }, "\n"), true)
    check("joined once Settings loads", inIds("ZeDLoadouts.loadouts") and inIds("ZeDLoadouts.restock"))
    check("carried at OnGameBoot, after the start-on", lo == 1 and rs == 3, tostring(lo) .. "/" .. tostring(rs))
end

print("options_sim: " .. checks .. " checks, " .. failed .. " failed")
if failed > 0 then os.exit(1) end
