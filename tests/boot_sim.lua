-- ZeD-Loadouts/tests/boot_sim.lua  (Nov 23 2026, when Loadouts left ZeD-GUI for this add-on)
-- The add-on's seven files loaded as the game loads them, on stubs of the game, with ZeD-GUI's real add-on API
-- (ZeD_AddonAPI.lua, AddonOptions.lua) beside them, then the game's OnGameBoot:
--   READY     with ZeD-GUI 1.0's API: every file loads, the options are made under the add-on's own owner
--             (ZeDLoadouts: loadouts Off, restock Casual), and the add-on registers each of its parts on ZeD's
--             plug-in points: the Equip tab's section (with its takeover), the doll's overlay, the Character wheel's
--             slice, the Journal's page, the item card's mark, section and generations, the pixel icons' warm-up and
--             their marks' colors (the plus blue, the minus red), the rows in ZeD setup's Additions group and the
--             two preset joins.
--   NO ZED    no ZeD-GUI API (ZeD missing, or older than 1.0): no file does anything, no option is made, nothing is
--             registered, and the console says so once.
--   BUILT IN  a ZeD build with the API that still has Loadouts built in (its own Loadouts switch): the same.
--   SOURCE    each of the six feature files starts with the check (Options.lua's ready) before anything else, and
--             asks for its siblings by the add-on's paths (ZeDLoadouts/...), never ZeD's old ones.
-- Run from the add-on's folder:  lua51 tests/boot_sim.lua   (ZED_ROOT: ZeD-GUI's folder; else ../ZeD-UI beside it)
-- It prints FAIL lines and a last line "boot_sim: N checks, M failed", and exits 1 if any failed.

local ADDON = string.gsub(arg and arg[0] or "", "tests[/\\]boot_sim%.lua$", "")
local ZED = os.getenv("ZED_ROOT")
ZED = ZED and (string.gsub(ZED, "[/\\]+$", "") .. "/") or (ADDON .. "../ZeD-UI/")
local LD = ADDON .. "42/media/lua/client/ZeDLoadouts/"

local checks, failed = 0, 0
local function check(name, ok, detail)
    checks = checks + 1
    if not ok then
        failed = failed + 1
        print("FAIL " .. name .. (detail ~= nil and (" (" .. tostring(detail) .. ")") or ""))
    end
end
local function section(s) print("-- " .. s) end
local function readFile(p)
    local f = io.open(p, "rb")
    if not f then return nil end
    local s = f:read("*a")
    f:close()
    return (string.gsub(s, "\r\n", "\n"))
end

local FILES = { "Options.lua", "ZeD_EquipLoadout.lua", "ZeD_JournalLists.lua", "ZeD_Lists.lua", "ZeD_ListsMenu.lua",
                "ZeD_Restock.lua", "ZeD_RestockLine.lua" }   -- (the game loads a folder's files in name order)
-- ZeD's files the add-on asks for that this sim loads for real; every other require is the game's or ZeD's drawing
local ZED_REAL = { ["ZeD/ZeD_AddonAPI"] = ZED .. "42/media/lua/client/ZeD/ZeD_AddonAPI.lua" }

-- ---------------------------------------------------------------------------
-- A WORLD: the game's globals as stubs. Anything this sim does not name reads as a harmless stub (a table that
-- answers every field and every call with itself), so the files' top-level code runs as in the game.
-- ---------------------------------------------------------------------------
local stub
stub = setmetatable({}, { __index = function() return stub end, __call = function() return stub end,
    __newindex = function() end })
local PRINTED, BOOT, OPTS
local function world(withZeD, builtIn)
    PRINTED, BOOT, OPTS = {}, {}, {}
    for k in pairs(package.loaded) do if k:find("ZeD", 1, true) then package.loaded[k] = nil end end
    local G = {}
    G.print = function(s) PRINTED[#PRINTED + 1] = tostring(s) end
    G.Events = setmetatable({}, { __index = function(t, k)
        local e = { Add = function(fn) if k == "OnGameBoot" then BOOT[#BOOT + 1] = fn end end, Remove = function() end }
        rawset(t, k, e)
        return e
    end })
    G.getText = function(k) return k end
    G.getTextOrNull = function() return nil end
    G.isClient = function() return false end
    G.getFileReader = function() return nil end
    -- the game's mod options (vanilla PZAPI/ModOptions.lua's shape)
    local function newOpts(id)
        local o = { id = id, data = {}, dict = {} }
        function o:addComboBox(oid)
            local c = { id = oid, type = "combobox", values = {}, selected = 1 }
            function c:addItem(n, sel) self.values[#self.values + 1] = n; if sel then self.selected = #self.values end end
            function c:getValue() return self.selected end
            function c:setValue(v) self.selected = v end
            self.data[#self.data + 1] = c
            self.dict[oid] = c
            return c
        end
        return o
    end
    G.PZAPI = { ModOptions = { create = function(_, id) local o = newOpts(id); OPTS[id] = o; return o end,
        getOptions = function(_, id) return OPTS[id] end } }
    -- (a name of ZeD's or the add-on's reads nil until a file sets it: their "X = X or {}" must make a table)
    local env = setmetatable(G, { __index = function(_, k)
        if type(k) == "string" and k:sub(1, 3) == "ZeD" then return nil end
        local v = _G[k]
        if v ~= nil and (type(v) == "function" or type(v) == "table") then return v end
        return stub
    end })
    G._G = G
    local function loadInto(path, name)
        local src = readFile(path)
        check(name .. " found", src ~= nil, path)
        if not src then return end
        local f, err = loadstring(src, "@" .. name)
        check(name .. " parses", f ~= nil, err)
        if not f then return end
        setfenv(f, env)
        local ok, e = pcall(f)
        check(name .. " runs at load", ok, e)
    end
    local loaded = {}
    G.require = function(name)
        if loaded[name] then return end
        loaded[name] = true
        local own = name:match("^ZeDLoadouts/(.+)$")
        if own then loadInto(LD .. own .. ".lua", own .. ".lua"); return end
        if withZeD and ZED_REAL[name] then loadInto(ZED_REAL[name], name .. ".lua") end
    end
    if withZeD then
        -- ZeD-GUI loads first (the add-on's mod.info requires it): its add-on API, its options' list (shared), and
        -- the registries the add-on calls, each recording what it was given
        G.ZeD = {}
        G.require("ZeD/ZeD_AddonAPI")
        loadInto(ZED .. "42/media/lua/shared/ZeD/AddonOptions.lua", "AddonOptions.lua")
        local Z = G.ZeD
        Z.tr = function(k) return k end
        -- builtIn: a ZeD build from before the split, its Settings.lua still making the Loadouts switch
        if builtIn then Z.Settings = { loadoutsOption = { getValue = function() return 2 end } } end
        Z.REG = {}
        local function rec(where) return function(...) local a = { ... }; Z.REG[#Z.REG + 1] = { where = where, args = a } end end
        Z.EquipmentTab = { addSection = rec("EquipmentTab.addSection") }
        Z.EquipDoll = { addOverlay = rec("EquipDoll.addOverlay") }
        Z.JournalTab = { addPage = rec("JournalTab.addPage") }
        Z.DpadWheels = { addSlice = rec("DpadWheels.addSlice"), MAX_INNER = 8 }
        Z.ItemCard = { addMark = rec("ItemCard.addMark"), addSection = rec("ItemCard.addSection"), addGen = rec("ItemCard.addGen") }
        Z.PxIconMark = {}
        Z.PxIcon = { has = function() return true end, tex = function() return nil end, warmed = {},
            addWarm = function(ids) for _, id in ipairs(ids) do Z.PxIcon.warmed[id] = true end end,
            addMark = function(id, c) Z.PxIconMark[id] = Z.PxIconMark[id] or c; return true end }
    end
    for _, f in ipairs(FILES) do G.require("ZeDLoadouts/" .. f:gsub("%.lua$", "")) end
    for _, fn in ipairs(BOOT) do
        local ok, e = pcall(fn)
        check("an OnGameBoot handler runs", ok, e)
    end
    return G
end
local function registered(G, where, id)
    for _, r in ipairs(G.ZeD.REG or {}) do
        if r.where == where and (id == nil or r.args[1] == id or r.args[2] == id) then return r end
    end
    return nil
end

-- ===========================================================================
section("READY: ZeD-GUI 1.0's add-on API")
-- ===========================================================================
do
    local G = world(true)
    check("ready() says yes", G.ZeDLoadouts and G.ZeDLoadouts.ready() == true)
    local o = OPTS.ZeDLoadouts
    check("the options are the add-on's own (owner ZeDLoadouts)", o ~= nil)
    check("no options under ZeD's owner", OPTS.ZeD_UI == nil)
    if o then
        check("loadouts: Off, On; Off for a new player", o.dict.loadouts and #o.dict.loadouts.values == 2 and o.dict.loadouts:getValue() == 1)
        check("restock: Hardcore, Casual, Accessible; Casual for a new player",
            o.dict.restock and o.dict.restock.values[1] == "UI_ZeD_Settings_RestockHardcore" and o.dict.restock:getValue() == 2)
        check("loadoutsOn reads it", G.ZeDLoadouts.loadoutsOn() == false)
        o.dict.loadouts:setValue(2)
        check("... and follows it", G.ZeDLoadouts.loadoutsOn() == true and G.ZeD.Lists.on() == true)
        o.dict.loadouts:setValue(1)
        check("ZeD.Lists.on() is the add-on's switch", G.ZeD.Lists.on() == false)
        o.dict.restock:setValue(3)
        check("Restock's way is the add-on's option", G.ZeD.Restock.mode() == "accessible")
    end
    local Opt = G.ZeD.Options
    local rows = Opt and Opt.rowAdds and Opt.rowAdds[1]
    check("the rows go into ZeD setup's Additions, after Hidden facts", rows and rows.owner == "ZeDLoadouts"
        and rows.into == "UI_ZeD_Options_ZedAdditions" and rows.afterRow == "hiddenFacts")
    check("Restock shows only while Loadouts is on", rows and rows.rows[2] and rows.rows[2][1] == "restock" and rows.rows[2].showIf == "loadouts")
    check("the rows' names and help are ZeD.tr keys", rows and rows.rows[1].nameKey == "UI_ZeD_Settings_Loadouts"
        and rows.rows[2].tipKey == "UI_ZeD_Settings_RestockTip")
    local joins = {}
    for _, j in ipairs(Opt and Opt.presetJoins or {}) do joins[j.owner .. "." .. j.id] = j end
    local jl, jr = joins["ZeDLoadouts.loadouts"], joins["ZeDLoadouts.restock"]
    check("loadouts joins the presets as before (Vanilla off, Plus on, Accessible on; on for an existing player)",
        jl and jl.presets[1] == 1 and jl.presets[2] == 2 and jl.presets[3] == 2 and jl.wasOn == 2)
    check("restock joins the presets as before (Vanilla leaves it, Plus Casual, Accessible Accessible)",
        jr and jr.presets[1] == nil and jr.presets[2] == 2 and jr.presets[3] == 3 and jr.wasOn == nil)
    check("Equip tab: the Loadouts section, with its takeover", (function()
        local r = registered(G, "EquipmentTab.addSection", "loadouts")
        return r and type(r.args[2].takeover) == "function" and type(r.args[2].draw) == "function" end)())
    check("Doll: the missing pieces' overlay", registered(G, "EquipDoll.addOverlay", "loadouts") ~= nil)
    check("Wheel: the Loadouts slice on the Character wheel", (function()
        local r = registered(G, "DpadWheels.addSlice")
        return r and r.args[1] == "character" and r.args[2] == "loadouts" end)())
    check("Journal: the Loadouts page", (function()
        local r = registered(G, "JournalTab.addPage", "loadouts")
        return r and r.args[2].key == "UI_ZeD_Journal_TabLoadouts" end)())
    check("Card: the Lists mark", (function()
        local r = registered(G, "ItemCard.addMark", "lists")
        return r and r.args[2].icon == "loadout" and r.args[2].label == "UI_ZeD_Lists_Lists" end)())
    check("Card: the In lists section", registered(G, "ItemCard.addSection", "lists") ~= nil)
    check("Card: the lists' generation and the switch", registered(G, "ItemCard.addGen", "lists") ~= nil
        and registered(G, "ItemCard.addGen", "lists.on") ~= nil)
    local W = G.ZeD.PxIcon.warmed
    check("Icons: the six warmed with ZeD's", W.outfit and W.outfit_add and W.outfit_remove and W.loadout and W.loadout_add and W.loadout_remove)
    local M = G.ZeD.PxIconMark
    check("Icons: the plus blue, the minus red", M.outfit_add == "blue" and M.loadout_add == "blue" and M.outfit_remove == "red"
        and M.loadout_remove == "red")
    check("nothing said about a missing ZeD", #PRINTED == 0, table.concat(PRINTED, " / "))
end

-- ===========================================================================
section("NO ZED: no ZeD-GUI add-on API")
-- ===========================================================================
do
    local G = world(false)
    check("ready() says no", G.ZeDLoadouts and G.ZeDLoadouts.ready() == false)
    check("no option made", next(OPTS) == nil)
    check("no part of the feature defined", rawget(G, "ZeD") == nil or (G.ZeD.Lists == nil and G.ZeD.Restock == nil
        and G.ZeD.EquipLoadout == nil and G.ZeD.JournalLists == nil and G.ZeD.ListsUI == nil))
    check("no OnGameBoot work left behind but the options' own try", #BOOT <= 1, #BOOT)
    local said = 0
    for _, l in ipairs(PRINTED) do if l:find("needs ZeD-GUI 1.0", 1, true) then said = said + 1 end end
    check("the console says so once", said == 1, said)
end

-- ===========================================================================
section("BUILT IN: a ZeD build that still has Loadouts")
-- ===========================================================================
do
    local G = world(true, true)
    check("ready() says no", G.ZeDLoadouts and G.ZeDLoadouts.ready() == false)
    check("no option made under the add-on's owner", OPTS.ZeDLoadouts == nil)
    check("nothing registered", #(G.ZeD.REG or {}) == 0, #(G.ZeD.REG or {}))
    local said = 0
    for _, l in ipairs(PRINTED) do if l:find("still has Loadouts built in", 1, true) then said = said + 1 end end
    check("the console says so once", said == 1, said)
end

-- ===========================================================================
section("SOURCE")
-- ===========================================================================
for _, f in ipairs(FILES) do
    if f ~= "Options.lua" then
        local src = readFile(LD .. f) or ""
        local code = src:gsub("%-%-[^\n]*", "")
        local first = code:match("^%s*(require%s*\"[^\"]+\")")
        check(f .. ": the check comes first", first == 'require "ZeDLoadouts/Options"' and code:find('require "ZeDLoadouts/Options"\nif not ZeDLoadouts.ready() then return end', 1, true) ~= nil, first)
        check(f .. ": no sibling asked for by ZeD's old path", not code:find('require "ZeD/ZeD_Lists', 1, true)
            and not code:find('require "ZeD/ZeD_Restock', 1, true) and not code:find('require "ZeD/ZeD_EquipLoadout', 1, true)
            and not code:find('require "ZeD/ZeD_JournalLists', 1, true))
        check(f .. ": no ZeD.Settings read (the options are the add-on's)", not code:find("ZeD.Settings", 1, true))
        check(f .. ": ASCII only", not src:find("[\128-\255]"))
    end
end
for _, f in ipairs({ "ZeD_EquipLoadout.lua", "ZeD_JournalLists.lua", "ZeD_ListsMenu.lua" }) do
    check(f .. " registers on OnGameBoot", (readFile(LD .. f) or ""):find("Events.OnGameBoot.Add(", 1, true) ~= nil)
end

print("boot_sim: " .. checks .. " checks, " .. failed .. " failed")
if failed > 0 then os.exit(1) end
