local addonName, ns = ...

---------------------------------------------------------------------------
-- Stats: how often and how long the chat was hidden, what hid it, and how
-- many messages were missed meanwhile. Shown on the Dashboard.
---------------------------------------------------------------------------
local M = ns.NewModule("Stats")

local session = { hides = 0, seconds = 0, missed = 0, byReason = {}, started = 0 }
local hiddenSince

local function Total()
    local cdb = HideChatCharDB
    if type(cdb.stats) ~= "table" then cdb.stats = {} end
    local s = cdb.stats
    s.hides   = s.hides   or 0
    s.seconds = s.seconds or 0
    s.missed  = s.missed  or 0
    s.since   = s.since   or time()
    if type(s.byReason) ~= "table" then s.byReason = {} end
    return s
end

local function Flush()
    if not hiddenSince then return end
    local now = GetTime()
    local dt = math.max(now - hiddenSince, 0)
    hiddenSince = now
    local s = Total()
    s.seconds = s.seconds + dt
    session.seconds = session.seconds + dt
end

local function Bucket(reason)
    if type(reason) ~= "string" or reason:find("^lock:") then return nil end
    if reason:find("^rule:") then return "rule" end
    return reason
end

function ns.GetStats()
    if not HideChatCharDB then return nil end
    Flush()
    return { total = Total(), session = session }
end

function ns.ResetStats()
    HideChatCharDB.stats = nil
    session.hides, session.seconds, session.missed, session.byReason = 0, 0, 0, {}
    Total()
    ns.Fire("STATS_CHANGED")
end

function M:OnEnable()
    session.started = GetTime()
    Total()

    M:Listen("STATE_CHANGED", function(hidden, restored)
        if not HideChatDB.trackStats then hiddenSince = nil; return end
        local s = Total()
        if hidden then
            -- The hide that only restores the state from the last session is
            -- not counted (the time it stays hidden still is).
            if not restored then
                s.hides = s.hides + 1
                session.hides = session.hides + 1
            end
            hiddenSince = GetTime()
        else
            Flush()
            hiddenSince = nil
        end
        ns.Fire("STATS_CHANGED")
    end)

    M:Listen("REASONS_CHANGED", function(reason, on)
        if not on or not HideChatDB.trackStats then return end
        local b = Bucket(reason)
        if not b then return end
        local s = Total()
        s.byReason[b] = (s.byReason[b] or 0) + 1
        session.byReason[b] = (session.byReason[b] or 0) + 1
    end)

    M:Listen("MESSAGE", function(entry)
        if not entry.alerted or not HideChatDB.trackStats then return end
        local s = Total()
        s.missed = s.missed + 1
        session.missed = session.missed + 1
    end)

    M:Event("PLAYER_LOGOUT", Flush)
end
