-- ZeD-Loadouts/42/media/lua/client/ZeDLoadouts/ZeD_RestockLine.lua
-- ============================================================================
-- THE RESTOCK'S STEP OVER THE HEAD - client; the run itself is ZeD_Restock.lua,
-- this only says where it is.
--
-- While a Casual or Accessible restock (or unpack) runs, its step shows in the
-- thought bubble over the character's head, the one that already shows the
-- action (ZeD-GUI's ZeD.ActionBar.addLine): under the running action's name, the
-- last notice ("Bandage x2 from the Bathroom Cabinet") or, walking, "Walking to
-- 2 of 3, 0:40 left"; between actions, "Restock" over that line. At the end the
-- same bubble says "Restock done" (or the stop's reason) for a moment. The full
-- to-do stays on the loadout's Journal page. Stopping is the game's way: walk,
-- or press any pad button (Casual then waits, Accessible stops; ZeD_Restock.lua).
-- (Hermit, Nov 28 2026: this replaces the to-do pinned at the screen's left edge,
-- the one panel ZeD put in the middle of the screen's side.)
-- ============================================================================

-- (ZeD-GUI: Loadouts, an add-on since 1.0) nothing in this file runs without ZeD-GUI 1.0's add-on API:
-- Options.lua's ready() says so once in the console and the file stops here
require "ZeDLoadouts/Options"
if not ZeDLoadouts.ready() then return end

require "ZeD/ZeD_ActionBar"
require "ZeDLoadouts/ZeD_Restock"

ZeD = ZeD or {}
ZeD.RestockLine = ZeD.RestockLine or {}
local RL = ZeD.RestockLine
local R = ZeD.Restock

RL.LINGER_MS = 3000   -- after the run: how long its end stays in the bubble

local STOP_KEY = { zombie = "UI_ZeD_Restock_StoppedZombie", hurt = "UI_ZeD_Restock_StoppedHurt", key = "UI_ZeD_Restock_StoppedKey",
                   user = "UI_ZeD_Restock_StoppedUser", error = "UI_ZeD_Restock_StoppedError",
                   full = "UI_ZeD_Restock_StoppedFull", stuck = "UI_ZeD_Restock_StoppedStuck" }

-- the run's own words use " | " between parts; the bubble's face reads a comma better
local function commas(s) return (tostring(s or ""):gsub(" | ", ", ")) end

--- The bubble's line for player pn: { head, line, tone } or nil (no Casual / Accessible run, or its end gone by).
function RL.line(pn)
    if not (ZeD.Lists and ZeD.Lists.on()) then return nil end   -- (Loadouts and outfits off: Options.lua)
    local run = R.runs[pn]
    if not (run and (run.mode == "casual" or run.mode == "accessible")) then return nil end
    local p = getSpecificPlayer(pn)
    if not p then return nil end
    local unpack = run.kind == "unpack"
    local head = ZeD.tr(unpack and "UI_ZeD_EqBar_Unpack" or "UI_ZeD_EqBar_Restock")
    if run.done then
        local t = getTimestampMs() - (run.doneMs or 0)
        if t < 0 or t > RL.LINGER_MS then return nil end
        if run.stopped then return { head = head, line = ZeD.tr(STOP_KEY[run.stopped] or STOP_KEY.user), tone = "dim" } end
        return { head = ZeD.tr(unpack and "UI_ZeD_Restock_DoneUnpack" or "UI_ZeD_Restock_Done"), line = "", tone = "good" }
    end
    if run.mode == "accessible" then
        local at, n, left = R.progress(p, run)
        if at then return { head = head, line = commas(ZeD.tr("UI_ZeD_Restock_Walking", at, n, R.timeText(left))) } end
        return { head = head, line = ZeD.tr("UI_ZeD_Restock_Taking") }
    end
    return { head = head, line = commas(run.notice or ZeD.tr("UI_ZeD_Restock_Waiting")) }
end

--- True when ZeD-GUI draws the line (its add-on point is there): the run's notices then stay out of the over-head
--- notes, which would say the same thing twice (ZeD_Restock.lua's notice).
function RL.shown()
    return ZeD.ActionBar ~= nil and ZeD.ActionBar.addLine ~= nil
end

-- through ZeD.RestockLine, so a reloaded file swaps in the new code
if RL.shown() then ZeD.ActionBar.addLine("restock", function(pn) return ZeD.RestockLine.line(pn) end) end
