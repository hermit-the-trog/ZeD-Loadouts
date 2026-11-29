-- ZeD-Loadouts/42/media/lua/client/ZeDLoadouts/ZeD_RestockLine.lua
-- ============================================================================
-- THE RESTOCK'S STEP OVER THE HEAD - client; the run itself is ZeD_Restock.lua,
-- this only says where it is.
--
-- While a Casual or Accessible restock (or unpack) runs, its step shows in the
-- thought bubble over the character's head, the one that already shows the
-- action (ZeD-GUI's ZeD.ActionBar.addLine): under the running action's name, the
-- next item, where it is and the count ("Screwdriver, Crate, 1 of 3") or, walking,
-- "Walking to 2 of 3, 0:40 left"; between actions, "Restock" over that line. Done,
-- a small bubble with a green check (ZeD.Bubbles.noteIcon) and the line goes;
-- stopped, the stop's reason in the bubble for a moment. The full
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

-- The next thing on the to-do, where it is and how far along: "Screwdriver, Crate, 1 of 3" (Hermit, Nov 28 2026: the
-- line names the item; the mode's own description read as help text). The plan is read once a second at most (it scans
-- the containers), kept on the run. The count is the run's own: the most lines it has had still to do, less those left.
RL.NEXT_MS = 1000
-- a list line's words: its own name, else the game's name for its type ({ type = "Base.Twine" } has no name; QA FM)
function RL.nameOf(ln)
    if not ln then return "?" end
    if ln.name and ln.name ~= "" then return ln.name end
    local ft = ln.type
    if ft and getItemNameFromFullType then
        local ok, nm = pcall(getItemNameFromFullType, ft)
        if ok and nm and nm ~= "" then return nm end
    end
    return ft or "?"
end
local NEXT_STATES = { take = true, fill = true, far = true, ask = true, put = true, pick = true }
function RL.next(p, run)
    local now = getTimestampMs()
    local c = run._rlNext
    if c and now >= c.ms and now - c.ms < RL.NEXT_MS then return c.text end
    local left, first = 0, nil
    if run.kind == "unpack" then
        local ok, up = pcall(R.unpackPlan, p)
        for _, e in ipairs(ok and up and up.loot or {}) do
            if NEXT_STATES[e.state] then
                left = left + 1
                if not first then first = { name = R.call(e.item, "getDisplayName") or "?", where = e.dest and e.dest.name or "" } end
            end
        end
    else
        local ok, plan = pcall(R.plan, p, {})
        for _, row in ipairs(ok and plan and plan.rows or {}) do
            if NEXT_STATES[row.state] then
                left = left + 1
                if not first then first = { name = RL.nameOf(row.line), where = row.where or "" } end
            end
        end
    end
    local text = nil
    if first then
        run._rlMost = math.max(run._rlMost or 0, left)
        local at = run._rlMost - left + 1
        text = first.name .. ((first.where ~= "") and (", " .. first.where) or "") .. ", " .. ZeD.tr("UI_ZeD_Line_Count", at, run._rlMost)
    end
    run._rlNext = { ms = now, text = text }
    return text
end

--- The run is done (Hermit, Nov 28 2026: "just a check, a green check, in a smaller bubble"): the check over player
--- pn's head, once per run. Casual and Accessible only, as the line.
function RL.done(pn, run)
    if not run or run._rlChecked or not (run.mode == "casual" or run.mode == "accessible") then return end
    run._rlChecked = true
    local Bb = ZeD.Bubbles
    if Bb and Bb.noteIcon then pcall(Bb.noteIcon, pn, "check") end
    RL.clearEnd(pn)
end

-- (Hermit, Nov 28 2026: "The check is enough. The check says done. It doesn't need to say done, done.") the last
-- action's own DONE bubble goes with the check: dropped when the check goes up, and again each frame for a moment after
-- (the action's end can land a frame later than the run's)
RL.CLEAR_MS = 1500
function RL.clearEnd(pn)
    local AB = ZeD.ActionBar
    if AB and AB.clearEnd then pcall(AB.clearEnd, pn) end
end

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
        -- done: a small bubble with a green check (RL.done, put up by the run's end in ZeD_Restock.lua; here too in
        -- case it was missed), in place of "Restock done" in the thought bubble; the thought bubble's line goes
        RL.done(pn, run)
        if not run.stopped and t <= RL.CLEAR_MS then RL.clearEnd(pn) end
        return nil
    end
    if run.mode == "accessible" then
        local at, n, left = R.progress(p, run)
        if at then return { head = head, line = commas(ZeD.tr("UI_ZeD_Restock_Walking", at, n, R.timeText(left))) } end
    end
    -- the next item; with nothing left to name, the last notice, else the mode's own line
    local nx = RL.next(p, run)
    if nx then return { head = head, line = nx } end
    if run.notice then return { head = head, line = commas(run.notice) } end
    return { head = head, line = ZeD.tr(run.mode == "accessible" and "UI_ZeD_Restock_Taking" or "UI_ZeD_Restock_Waiting") }
end

--- True when ZeD-GUI draws the line (its add-on point is there): the run's notices then stay out of the over-head
--- notes, which would say the same thing twice (ZeD_Restock.lua's notice).
function RL.shown()
    return ZeD.ActionBar ~= nil and ZeD.ActionBar.addLine ~= nil
end

-- through ZeD.RestockLine, so a reloaded file swaps in the new code
if RL.shown() then ZeD.ActionBar.addLine("restock", function(pn) return ZeD.RestockLine.line(pn) end) end
