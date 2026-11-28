-- ZeD-Loadouts/tests/source_sim.lua  (Nov 23 2026, when Loadouts left ZeD-GUI for this add-on)
-- The checks ZeD-GUI's sims made on the Loadouts files, moved here with the files. Each section names the ZeD sim it
-- came from (ZeDUI/tools/qa/<name>_sim.lua); ZeD's copies now check ZeD alone.
--   EMPTY     (director_review_fixes) the Equip bar's empty line wraps, every word kept, the row as tall as its lines
--   HEADS     (g2_read_marks, g4_character_tabs) the fold and the page's sections are the small mono line, no second
--             title, no band-strip section head
--   NAMES     (loot_l1, L1-7) Restock calls a renamed container by its own name
--   POPUPS    (popups_close) the Journal page's own pop-up list tells ZeD.Popups it was drawn
--   ROWS      (rows178) the Equip bar copies none of ZeD's row heights at load, and no 37 of its own
--   PAGE      (tab_fill) the Journal page: the radio switch, a list open, ready X of Y, the band's three buttons with
--             one default, the standing read on a clock
--   WORDS     (fix_shared_misc) the empty lines name the item's menu, not a mouse button, in all 28 languages; the
--             notes for translators have a row for each
--   ICONS     (menu_marks) ZeD_Lists.lua's L.icon: the shirt on its hanger, the clipboard, their plus and minus; the
--             pictures are in the add-on at every size
--   KEYS      every UI_ZeD_ key the add-on's files name is in the add-on's English or ZeD's; every key of the add-on's
--             English is in each of its 28 languages, with the same %1..%4
-- Run from the add-on's folder:  lua51 tests/source_sim.lua   (ZED_ROOT: ZeD-GUI's folder; else ../ZeD-UI beside it)
-- It prints FAIL lines and a last line "source_sim: N checks, M failed", and exits 1 if any failed.

local ADDON = string.gsub(arg and arg[0] or "", "tests[/\\]source_sim%.lua$", "")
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
-- a top-level function of a file, from its opening text to its first unindented "end"
local function cutFn(src, open)
    local a = src and src:find(open, 1, true)
    if not a then return nil end
    local e = src:find("\nend\n", a, true)
    if not e then return nil end
    return src:sub(a, e + 4)
end
local EL = readFile(LD .. "ZeD_EquipLoadout.lua") or ""
local JL = readFile(LD .. "ZeD_JournalLists.lua") or ""
local RS = readFile(LD .. "ZeD_Restock.lua") or ""
check("the add-on's files found", EL ~= "" and JL ~= "" and RS ~= "", LD)

-- ===========================================================================
section("EMPTY: the empty line wraps (from director_review_fixes)")
-- ===========================================================================
do
    local F1_H = 14
    ZeD = { TM = { getFontHeight = function(_, f) return (f == "F1" and F1_H) or 19 end },
            T = { fontF1 = "F1", px = function(n) return n end } }   -- (the tokens at 1x: a design unit is a pixel)
    local piece = cutFn(EL, "local function wrapEmpty(")
    check("wrapEmpty cut", piece ~= nil)
    if piece then
        ZeD.tr = function(k) return (k == "UI_ZeD_EqBar_EmptyLine") and "lists from the Journal, to restock before you head out" or k end
        ZeD.Atoms = { wrapText = function(text, _, w)
            local out, line = {}, ""
            for word in tostring(text):gmatch("%S+") do
                local try = (line == "") and word or (line .. " " .. word)
                if #try * 8 > w and line ~= "" then out[#out + 1] = line; line = word else line = try end
            end
            if line ~= "" or #out == 0 then out[#out + 1] = line end
            return out
        end }
        local chunk, err = loadstring("local BAR_ROW = 38\nlocal emptyWrap = {}\nlocal function fh(f) return ZeD.TM:getFontHeight(f) end\n"
            .. piece .. "return wrapEmpty\n", "=ZeD_EquipLoadout.lua (cut)")
        check("it loads", chunk ~= nil, err)
        if chunk then
            local okW, wrapEmpty = pcall(chunk)
            check("it runs", okW, wrapEmpty)
            if okW then
                -- the second row at 1080p 1x (the drawer's 460): the line, Restock 0:00, Save
                local empty = { k = "empty", w = 320 }
                local row = { empty, { k = "verb", w = 104, right = true }, { k = "save", w = 52, right = true } }
                local h = wrapEmpty(row, 460)
                local words = table.concat(empty.lines or {}, " ")
                check("every word kept", words == "lists from the Journal, to restock before you head out", words)
                check("more than one line, the row as tall as its lines", #(empty.lines or {}) > 1 and h == math.max(38, #empty.lines * F1_H + 8),
                    #(empty.lines or {}) .. " lines, " .. tostring(h))
                local room = 460 - 16 - 104 - 8 - 52 - 8
                local fits = true
                for _, s in ipairs(empty.lines or {}) do if #s * 8 > room then fits = false end end
                check("each line fits the room the draw gives it", fits)
                local deck = { k = "empty", w = 320 }
                wrapEmpty({ deck, { k = "verb", w = 104, right = true }, { k = "save", w = 52, right = true } }, 340)
                check("at the Deck every word kept", table.concat(deck.lines or {}, " ") == words)
                check("a row with no empty line keeps its height", wrapEmpty({ { k = "ready", w = 80 } }, 460) == 38)
            end
        end
    end
    check("the line is no longer cut", not EL:find('trunc(ZeD.tr("UI_ZeD_EqBar_EmptyLine")', 1, true))
    check("the bar's height sums its rows", EL:find("for _, rh in ipairs(hs) do h = h + rh end", 1, true) ~= nil)
    ZeD = nil
end

-- ===========================================================================
section("HEADS: one section style (from g2_read_marks and g4_character_tabs)")
-- ===========================================================================
do
    check("the Journal page: no drawSectionHeader left", not JL:find("drawSectionHeader", 1, true))
    check("the loadout's sections fold on the small mono line",
        JL:find("M.drawCategoryRow(panel, x, cy, w, label, #sec.lines, not folded, { hover = hover, focus = focusOf(win, id), h = h, inset = T.px(6) })", 1, true) ~= nil)
    local code = EL:gsub("%-%-[^\n]*", "")   -- (comments out: only the code is checked)
    check("the Equip bar: no band-strip section head", not code:find("drawSectionHeader(", 1, true))
    check("the fold is no second title under Equipped", not code:find("drawTabHeader(", 1, true))
    check("the fold's head is the 20u mono line", code:find("local function headH() return ZeD.T.px(20) end", 1, true) ~= nil)
    check("the to-do's sections are the mono line", select(2, code:gsub("drawCategoryRow%(", "")) >= 2)
end

-- ===========================================================================
section("NAMES: a renamed container (from loot_l1, L1-7)")
-- ===========================================================================
do
    local function mkInv(ty)
        local inv = { _ty = ty }
        function inv:getType() return self._ty end
        function inv:getCustomName() return self._custom end
        return inv
    end
    getText = function(k) if k == "IGUI_ContainerTitle_crate" then return "Crate" end return k end
    local code = "R = {}\n" .. (cutFn(RS, "local function call(") or "") .. (cutFn(RS, "local function contName(") or "")
        .. "R.contName = contName\n"
    local f, err = loadstring(code, "=ZeD_Restock.lua (cut)")
    check("Restock's contName loads", f ~= nil, err)
    if f and pcall(f) then
        local c = mkInv("crate")
        local o = { getName = function() return "" end }
        check("Restock: a crate is Crate", R.contName(o, c) == "Crate")
        c._custom = "Tools"
        check("Restock: a renamed crate goes by its name", R.contName(o, c) == "Tools")
    end
    R, getText = nil, nil
end

-- ===========================================================================
section("POPUPS and ROWS (from popups_close and rows178)")
-- ===========================================================================
check("wired: the Journal page's list tells ZeD.Popups", JL:find("ZeD.Popups.shownAt(po.key, panel, JL.shutList", 1, true) ~= nil)
do
    local copy = EL:match("\nlocal [%w_]+%s*=%s*%(?ZeD%.Spacing and ZeD%.Spacing%.tabHeaderH%)?[^\n]*")
              or EL:match("\nlocal [%w_]+%s*=%s*%(?ZeD%.Spacing and ZeD%.Spacing%.colHdrH%)?[^\n]*")
    check("the Equip bar: no copy of ZeD's rows made at load", copy == nil, copy)
    check("the Equip bar: no 37 for row 1", not EL:find("T%.px%(37%)") and not EL:find("tabHeaderH%) or 37%)"))
end

-- ===========================================================================
section("PAGE: the Journal's Loadouts page (from tab_fill)")
-- ===========================================================================
do
    check("the switch is radio buttons", JL:find("A.drawRadio(", 1, true) ~= nil)
    check("no segmented pill left", JL:find("panel:drawRect(sx, y, sw, h, 1, ac.r", 1, true) == nil)
    check("opens on a list", JL:find('L.all(p, "loadout")[1]', 1, true) ~= nil)
    check("ready X of Y in the head", JL:find('"UI_ZeD_EqBar_Ready"', 1, true) ~= nil)
    -- (design review C5: the band's three buttons have exactly one default button, Save loadout)
    local a = JL:find("local BAND_BTNS = {", 1, true)
    local e = a and JL:find("\n}\n", a, true)
    local f = e and loadstring("return " .. JL:sub(a + #"local BAND_BTNS = ", e + 1))
    local ok, btns = false, nil
    if f then ok, btns = pcall(f) end
    local prim, ids = {}, {}
    if ok and type(btns) == "table" then
        for _, d in ipairs(btns) do
            ids[#ids + 1] = d[1]
            if d[4] == "primary" then prim[#prim + 1] = d[1] end
        end
    end
    check("the band: three buttons, exactly one default (primary), Save loadout",
        #ids == 3 and #prim == 1 and prim[1] == "carry" and btns[1][2] == "UI_ZeD_Lists_SaveCarryShort",
        table.concat(ids, ",") .. " / " .. table.concat(prim, ","))
    check("the band: the buttons draw with their variant", JL:find("function() BAND_FN[id](win) end, d[4],", 1, true) ~= nil)
    check("the standing read on a clock", JL:find("now - c.at < 500", 1, true) ~= nil)
end

-- ===========================================================================
section("WORDS: the empty lines name the item's menu (from fix_shared_misc)")
-- ===========================================================================
local LANGS = { "AR", "CA", "CH", "CN", "CS", "DA", "DE", "EN", "ES", "ES_CL", "ES_MX", "FI", "FR", "HU", "ID", "IT", "JP",
                "KO", "NL", "NO", "PL", "PT", "PTBR", "RO", "RU", "TH", "TR", "UA" }
local function tr(root, lang) return readFile(root .. "42/media/lua/shared/Translate/" .. lang .. "/UI.json") end
do
    local MOUSE = { "RMB", "PPM", "\208\159\208\154\208\156", "\229\143\179\233\141\181", "\229\143\179\233\148\174",
                    "\229\143\179\227\130\175\227\131\170\227\131\131\227\130\175", "\236\154\176\237\129\180\235\166\173",
                    "\224\184\132\224\184\165\224\184\180\224\184\129\224\184\130\224\184\167\224\184\178", "sa\196\159 t\196\177k",
                    "clic droit", "Rechtsklick" }
    local bad, missing, noOption = {}, {}, {}
    local function value(s, key) return s:match('"' .. key .. '"%s*:%s*"([^"]*)"') end
    for _, L in ipairs(LANGS) do
        local s = tr(ADDON, L)
        if not s then missing[#missing + 1] = L else
            for _, pair in ipairs({ { "UI_ZeD_Lists_EmptySec", "UI_ZeD_Lists_SaveToLoadout" }, { "UI_ZeD_Lists_EmptyWorn", "UI_ZeD_Lists_SaveToOutfit" } }) do
                local v, opt = value(s, pair[1]), value(s, pair[2])
                if not v then missing[#missing + 1] = L .. ":" .. pair[1] else
                    for _, m in ipairs(MOUSE) do if v:find(m, 1, true) then bad[#bad + 1] = L .. ":" .. pair[1] end end
                    if not (opt and v:find(opt, 1, true)) then noOption[#noOption + 1] = L .. ":" .. pair[1] end
                end
            end
        end
    end
    check("all 28 languages have both lines", #missing == 0, table.concat(missing, " "))
    check("no line names a mouse button (a controller opens the item's menu too)", #bad == 0, table.concat(bad, " "))
    check("each names the menu's option as the language's menu writes it", #noOption == 0, table.concat(noOption, " "))
    local ctx = readFile(ADDON .. "i18n/UI_ZeDLoadouts.context.md") or ""
    check("the add-on's context file has a row for each", ctx:find("`UI_ZeD_Lists_EmptySec`", 1, true) ~= nil and ctx:find("`UI_ZeD_Lists_EmptyWorn`", 1, true) ~= nil)
    local notes = 0
    for _, L in ipairs(LANGS) do
        if L ~= "EN" then
            local n = readFile(ZED .. "ZeDUI/i18n/mt_notes/" .. L .. ".txt") or ""
            if n:find("UI_ZeD_Lists_EmptySec and UI_ZeD_Lists_EmptyWorn reworded", 1, true) then notes = notes + 1 end
        end
    end
    check("each machine draft is labeled in its language's notes (ZeD's mt_notes)", notes == 27, notes)
end

-- ===========================================================================
section("ICONS: the lists' pixel icons (from menu_marks)")
-- ===========================================================================
do
    local stubs = setmetatable({}, { __index = _G })
    stubs.ZeDLoadouts = { ready = function() return true end, loadoutsOn = function() return false end }
    stubs.require = function() end
    stubs.ZeD = { PxIcon = { has = function(id) return id ~= "nope" end } }
    local f, err = loadstring(readFile(LD .. "ZeD_Lists.lua") or "", "=ZeD_Lists.lua")
    check("ZeD_Lists.lua parses", f ~= nil, err)
    local L = nil
    if f then
        setfenv(f, stubs)
        local ok, e = pcall(f)
        check("ZeD_Lists.lua loads on the stubs", ok, e)
        L = stubs.ZeD.Lists
    end
    if L and L.icon then
        check("an outfit is the shirt on its hanger", L.icon("outfit") == "outfit", L.icon("outfit"))
        check("a loadout is the clipboard", L.icon("loadout") == "loadout", L.icon("loadout"))
        check("Save to outfit takes its plus", L.icon("outfit", "add") == "outfit_add")
        check("Save to loadout takes its plus", L.icon("loadout", "add") == "loadout_add")
        check("and the minus is there for a take-out row", L.icon("loadout", "remove") == "loadout_remove")
    end
    local SIZES = { 16, 24, 32, 48 }
    for _, id in ipairs({ "outfit", "loadout", "outfit_add", "loadout_add", "outfit_remove", "loadout_remove" }) do
        for _, sz in ipairs(SIZES) do
            local p = ADDON .. "42/media/textures/ZeD/wheel/" .. sz .. "/zw_" .. id .. ".png"
            check(id .. " is in the add-on at " .. sz, readFile(p) ~= nil)
            if id:find("_") then check(id .. "'s mark is in the add-on at " .. sz, readFile((p:gsub("%.png$", "_mk.png"))) ~= nil) end
            check(id .. " at " .. sz .. " is no longer ZeD's", readFile(ZED .. "42/media/textures/ZeD/wheel/" .. sz .. "/zw_" .. id .. ".png") == nil)
        end
    end
end

-- ===========================================================================
section("KEYS: the add-on's words")
-- ===========================================================================
do
    local function keys(s)
        local out, order = {}, {}
        for k, v in (s or ""):gmatch('"(UI_ZeD_[%w_]+)"%s*:%s*"(.-[^\\])"') do out[k] = v; order[#order + 1] = k end
        return out, order
    end
    local en, enOrder = keys(tr(ADDON, "EN"))
    local zedEn = keys(tr(ZED, "EN"))
    check("the add-on's English has its keys", #enOrder > 150, #enOrder)
    local twice = {}
    for _, k in ipairs(enOrder) do if zedEn[k] then twice[#twice + 1] = k end end
    check("no key in both the add-on's English and ZeD's", #twice == 0, table.concat(twice, " "))
    -- every literal key the add-on's Lua names
    local missing = {}
    for _, f in ipairs({ "Options.lua", "ZeD_EquipLoadout.lua", "ZeD_JournalLists.lua", "ZeD_Lists.lua", "ZeD_ListsMenu.lua",
                         "ZeD_Restock.lua", "ZeD_RestockLine.lua" }) do
        local code = (readFile(LD .. f) or ""):gsub("%-%-[^\n]*", "")
        for k in code:gmatch('"(UI_ZeD_[%w_]+)"') do
            if not en[k] and not zedEn[k] then missing[#missing + 1] = f .. ":" .. k end
        end
    end
    check("every key the add-on's files name is in its English or ZeD's", #missing == 0, table.concat(missing, " "))
    for _, L in ipairs(LANGS) do
        if L ~= "EN" then
            local s = tr(ADDON, L)
            local t = keys(s)
            local miss, ph = {}, {}
            for _, k in ipairs(enOrder) do
                if not t[k] or t[k] == "" then miss[#miss + 1] = k
                else
                    for n in en[k]:gmatch("%%(%d)") do
                        if not t[k]:find("%" .. n, 1, true) then ph[#ph + 1] = k .. ":%" .. n end
                    end
                end
            end
            check(L .. ": every key of the add-on's English", s ~= nil and #miss == 0, table.concat(miss, " "))
            check(L .. ": the same %1..%4", #ph == 0, table.concat(ph, " "))
            check(L .. ": UTF-8 with no BOM, as ZeD's", s and s:sub(1, 3) ~= "\239\187\191")
        end
    end
end

print("source_sim: " .. checks .. " checks, " .. failed .. " failed")
if failed > 0 then os.exit(1) end
