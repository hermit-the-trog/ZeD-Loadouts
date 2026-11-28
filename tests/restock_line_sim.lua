-- ZeD-Loadouts/tests/restock_line_sim.lua  (Nov 28 2026, Hermit's call: the restock's to-do no longer pins at the
-- screen's left edge; its step shows in the thought bubble over the head, ZeD-GUI's ZeD.ActionBar.addLine)
-- ZeD_RestockLine.lua on stubs, with no game running:
--   HOOK    the file registers "restock" with ZeD's action bar, and nothing when ZeD has no such point
--   OFF     no line for Loadouts off, no run, a Hardcore run, a run whose end has gone by
--   RUN     Casual: the last notice (commas for " | "), else the waiting line; Accessible: "Walking to 2 of 3, ..."
--           from the run's progress, else the taking line; unpack's head is Unpack
--   END     done: "Restock done" (good) for RL.LINGER_MS; stopped: the reason under the head (dim)
--   NOTE    a Casual / Accessible run's notice stays out of the over-head notes once the line is shown
-- Run from the add-on's folder:  lua51 tests/restock_line_sim.lua
local ADDON = string.gsub(arg and arg[0] or "", "tests[/\\]restock_line_sim%.lua$", "")
local LD = ADDON .. "42/media/lua/client/ZeDLoadouts/"
local checks, failed = 0, 0
local function check(name, ok, detail)
    checks = checks + 1
    if not ok then failed = failed + 1; print("FAIL " .. name .. (detail ~= nil and (" (" .. tostring(detail) .. ")") or "")) end
end
local function readFile(p) local f = io.open(p, "rb"); if not f then return nil end; local s = f:read("*a"); f:close(); return (s:gsub("\r\n", "\n")) end
local src = readFile(LD .. "ZeD_RestockLine.lua")
check("ZeD_RestockLine.lua is there", src ~= nil)
check("ZeD_RestockPin.lua is gone", readFile(LD .. "ZeD_RestockPin.lua") == nil)
if not src then print("restock_line_sim: " .. checks .. " checks, " .. failed .. " failed"); os.exit(1) end

local NOW = 50000
function getTimestampMs() return NOW end
local P0 = { name = "p0" }
function getSpecificPlayer(pn) if pn == 0 then return P0 end end
require = function() end
local function load(withPoint)
    ZeDLoadouts = { ready = function() return true end }
    local reg = {}
    ZeD = {
        Lists = { on = function() return ZeD._listsOn end },
        tr = function(k, a, b, c) if k == "UI_ZeD_Restock_Walking" then return ("Walking to %s of %s | %s left"):format(a, b, c) end; return k end,
        Restock = { runs = {}, timeText = function(s) return ("%d:%02d"):format(math.floor(s / 60), s % 60) end,
                    progress = function(p, run) return run._at, run._n, run._left end },
    }
    ZeD._listsOn = true
    if withPoint then ZeD.ActionBar = { addLine = function(id, fn) reg[#reg + 1] = { id = id, fn = fn } end } end
    assert(loadstring(src))()
    return reg
end

-- HOOK
local reg = load(false)
check("HOOK: no action bar point, nothing registered and not shown", #reg == 0 and not ZeD.RestockLine.shown())
reg = load(true)
check("HOOK: registered once as restock", #reg == 1 and reg[1].id == "restock" and ZeD.RestockLine.shown())
local RL, R = ZeD.RestockLine, ZeD.Restock
local function line(pn) return reg[1].fn(pn or 0) end

-- OFF
check("OFF: no run, no line", line() == nil)
R.runs[0] = { mode = "hardcore", kind = "restock" }
check("OFF: a Hardcore run, no line", line() == nil)
R.runs[0] = { mode = "casual", kind = "restock", notice = "Bandage x2 from the Bathroom Cabinet" }
ZeD._listsOn = false
check("OFF: Loadouts off, no line", line() == nil)
ZeD._listsOn = true
check("OFF: another player's run is not this one's", line(1) == nil)

-- RUN
local l = line()
check("RUN: Casual shows the last notice under Restock", l and l.head == "UI_ZeD_EqBar_Restock" and l.line == "Bandage x2 from the Bathroom Cabinet" and l.tone == nil, l and l.line)
R.runs[0].notice = "Bandage x2 from the Cabinet | Pills from the Shelf"
l = line()
check("RUN: the run's | between parts reads as a comma", l and l.line == "Bandage x2 from the Cabinet, Pills from the Shelf", l and l.line)
R.runs[0].notice = nil
l = line()
check("RUN: Casual with no notice yet, the waiting line", l and l.line == "UI_ZeD_Restock_Waiting", l and l.line)
R.runs[0] = { mode = "accessible", kind = "restock", _at = 2, _n = 3, _left = 40 }
l = line()
check("RUN: Accessible walking, the stop and the time left", l and l.line == "Walking to 2 of 3, 0:40 left", l and l.line)
R.runs[0]._at = nil
l = line()
check("RUN: Accessible with no stops, the taking line", l and l.line == "UI_ZeD_Restock_Taking", l and l.line)
R.runs[0] = { mode = "casual", kind = "unpack", notice = "x" }
l = line()
check("RUN: an unpack's head is Unpack", l and l.head == "UI_ZeD_EqBar_Unpack", l and l.head)

-- END
R.runs[0] = { mode = "casual", kind = "restock", done = true, doneMs = NOW - 100 }
l = line()
check("END: done, Restock done in the positive colour", l and l.head == "UI_ZeD_Restock_Done" and l.tone == "good", l and l.head)
R.runs[0].kind = "unpack"
l = line()
check("END: an unpack done says so", l and l.head == "UI_ZeD_Restock_DoneUnpack", l and l.head)
R.runs[0] = { mode = "accessible", kind = "restock", done = true, stopped = "zombie", doneMs = NOW - 100 }
l = line()
check("END: stopped, the reason under the head, dimmed", l and l.head == "UI_ZeD_EqBar_Restock" and l.line == "UI_ZeD_Restock_StoppedZombie" and l.tone == "dim", l and l.line)
R.runs[0].stopped = "odd"
l = line()
check("END: an unknown reason says the player stopped it", l and l.line == "UI_ZeD_Restock_StoppedUser", l and l.line)
NOW = NOW + RL.LINGER_MS + 1
check("END: gone once RL.LINGER_MS has passed", line() == nil)
NOW = 10
check("END: a clock gone back, gone", line() == nil)

-- NOTE (ZeD_Restock.lua's notice)
local rs = readFile(LD .. "ZeD_Restock.lua") or ""
local na = rs:find("local function notice(p, run, text)", 1, true)
local nb = na and rs:find("\nend\n", na, true)
local body = na and rs:sub(na, nb) or ""
local skip = body:find("RL.shown()", 1, true)
local halo = body:find("HaloTextHelper", 1, true)
check("NOTE: the notice skips the over-head note while the line is shown", skip ~= nil and halo ~= nil and skip < halo)
check("NOTE: ... only for Casual and Accessible", body:find('run.mode == "casual" or run.mode == "accessible"', 1, true) ~= nil)

print("restock_line_sim: " .. checks .. " checks, " .. failed .. " failed")
os.exit(failed > 0 and 1 or 0)
