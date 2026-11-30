local addonName, ns = ...
local L = ns.L

---------------------------------------------------------------------------
-- Rules: user defined "when <condition> then <action>" triggers.
--
--   hide  - the chat is hidden for as long as the condition holds
--   show  - the chat is revealed once, when the condition becomes true
--   keep  - the chat is kept visible while the condition holds (automatic
--           hiding such as combat or the inactivity timer is postponed)
--
-- Rules run on top of the same reason / lock bookkeeping as the built-in
-- triggers, so they combine with them instead of fighting them.
---------------------------------------------------------------------------
local M = ns.NewModule("Rules")

local function API(name) local f = _G[name]; return type(f) == "function" and f or nil end

local INSTANCE_PARAMS = { "party", "raid", "pvp", "arena", "scenario", "none" }
local INSTANCE_KEY = {
    party = "Dungeons", raid = "Raids", pvp = "PvP", arena = "Arenas",
    scenario = "Scenarios", none = "Open world",
}
local INSTANCE_LABEL = {}

local conditions = {
    combat  = { labelKey = "In combat",
                eval = function() return UnitAffectingCombat("player") end },
    mounted = { labelKey = "Mounted",
                avail = function() return API("IsMounted") end,
                eval = function() return IsMounted() end },
    flying  = { labelKey = "Flying",
                avail = function() return API("IsFlying") end,
                eval = function() return IsFlying() end },
    resting = { labelKey = "In a rested area",
                avail = function() return API("IsResting") end,
                eval = function() return IsResting() end },
    afk     = { labelKey = "Marked as AFK",
                eval = function() return UnitIsAFK("player") end },
    dead    = { labelKey = "Dead or ghost",
                eval = function() return UnitIsDeadOrGhost("player") end },
    solo    = { labelKey = "Not in a group",
                avail = function() return API("IsInGroup") end,
                eval = function() return not IsInGroup() end },
    party   = { labelKey = "In a party",
                avail = function() return API("IsInGroup") end,
                eval = function() return IsInGroup() and not (IsInRaid and IsInRaid()) end },
    raid    = { labelKey = "In a raid group",
                avail = function() return API("IsInRaid") end,
                eval = function() return IsInRaid() end },
    pvp     = { labelKey = "PvP flagged",
                eval = function() return UnitIsPVP("player") end },
    instance = { labelKey = "In instance type", param = "instance",
                 eval = function(p)
                     local inInstance, kind = IsInInstance()
                     if p == "none" then return not inInstance end
                     return inInstance and kind == p
                 end },
    time    = { labelKey = "Time of day", param = "text", hint = "22:00-06:00",
                eval = function(p) return ns.TimeInWindow(p) == true
                end },
    zone    = { labelKey = "Zone name contains", param = "text", hintKey = "zone...",
                eval = function(p)
                    if type(p) ~= "string" or p == "" then return false end
                    local hay = (GetZoneText and GetZoneText() or "") .. " "
                             .. (GetSubZoneText and GetSubZoneText() or "")
                    return ns.Lower(hay):find(ns.Lower(p), 1, true) ~= nil
                end },
}

local CONDITION_ORDER = { "combat", "mounted", "flying", "resting", "afk", "dead",
                          "solo", "party", "raid", "pvp", "instance", "zone", "time" }
local ACTION_ORDER = { "hide", "show", "keep" }
local ACTION_KEY = { hide = "Hide the chat", show = "Show the chat", keep = "Keep the chat visible" }
local ACTION_LABEL = {}

ns.RuleCatalog = {
    conditions = conditions,
    order = CONDITION_ORDER,
    actions = ACTION_ORDER,
    actionLabel = ACTION_LABEL,
    instanceParams = INSTANCE_PARAMS,
    instanceLabel = INSTANCE_LABEL,
    templates = {
        { labelKey = "Hide while mounted",             cond = "mounted",  act = "hide" },
        { labelKey = "Hide while flying",              cond = "flying",   act = "hide" },
        { labelKey = "Stay visible in rested areas",   cond = "resting",  act = "keep" },
        { labelKey = "Show chat when AFK",             cond = "afk",      act = "show" },
        { labelKey = "Hide while in the open world",   cond = "instance", act = "hide", param = "none" },
        { labelKey = "Hide while PvP flagged",         cond = "pvp",      act = "hide" },
    },
}

ns.OnLocale(function()
    for k, key in pairs(INSTANCE_KEY) do INSTANCE_LABEL[k] = L[key] end
    for k, key in pairs(ACTION_KEY) do ACTION_LABEL[k] = L[key] end
    for _, c in pairs(conditions) do
        c.label = L[c.labelKey]
        if c.hintKey then c.hint = L[c.hintKey] end
    end
    for _, t in ipairs(ns.RuleCatalog.templates) do t.label = L[t.labelKey] end
end)

-- Only conditions the running client can evaluate are offered.
function ns.RuleConditionAvailable(key)
    local c = conditions[key]
    if not c then return false end
    return (not c.avail) or (c.avail() ~= nil)
end

---------------------------------------------------------------------------
-- Editing API (used by the Rules page and slash commands)
---------------------------------------------------------------------------
local MAX_RULES = 20

function ns.AddRule(cond, act, param, neg)
    local rules = HideChatDB.rules
    if #rules >= MAX_RULES or not conditions[cond] then return nil end
    local id = 0
    for _, r in ipairs(rules) do if r.id > id then id = r.id end end
    local rule = { id = id + 1, on = true, cond = cond, neg = neg and true or false,
                   act = act or "hide", param = param }
    if conditions[cond].param == "instance" and not param then rule.param = "none" end
    rules[#rules + 1] = rule
    ns.Touch("rules")
    return rule
end

function ns.RemoveRule(id)
    local rules = HideChatDB.rules
    for i, r in ipairs(rules) do
        if r.id == id then table.remove(rules, i); ns.Touch("rules"); return true end
    end
    return false
end

function ns.MoveRule(id, dir)
    local rules = HideChatDB.rules
    for i, r in ipairs(rules) do
        if r.id == id then
            local j = i + dir
            if j < 1 or j > #rules then return false end
            rules[i], rules[j] = rules[j], rules[i]
            ns.Touch("rules")
            return true
        end
    end
    return false
end

function ns.DescribeRule(r)
    local c = conditions[r.cond]
    local text = c and c.label or tostring(r.cond)
    if c and c.param == "instance" then
        text = text .. " " .. (INSTANCE_LABEL[r.param] or "?")
    elseif c and c.param == "text" then
        text = text .. " \"" .. tostring(r.param or "") .. "\""
    end
    if r.neg then text = L["NOT"] .. " " .. text end
    return text .. "  >  " .. (ACTION_LABEL[r.act] or tostring(r.act))
end

-- true / false = the rule currently holds; nil = unknown rule
function ns.RuleActive(id) return M.state[id] and true or false end
M.state = {}

---------------------------------------------------------------------------
-- Evaluation
---------------------------------------------------------------------------
local applied = {}      -- id -> action that is currently in force (hide / keep)
local state = M.state   -- id -> true while the rule's condition holds
local queued, ticker

local POLLED = { mounted = true, flying = true, pvp = true, time = true }

local function Reason(id) return "rule:" .. id end

local function Release(id)
    local act = applied[id]
    applied[id] = nil
    state[id] = nil
    if act == "hide" then ns.ShowFor(Reason(id))
    elseif act == "keep" then ns.ReleaseLock(Reason(id)) end
end

local function Holds(rule)
    local c = conditions[rule.cond]
    if not c then return false end
    local ok, res = pcall(c.eval, rule.param)
    local active = ok and res and true or false
    if rule.neg then active = not active end
    return active
end

local function Evaluate()
    queued = false
    local changed = false
    local seen = {}
    for _, r in ipairs(HideChatDB.rules) do
        local id = r.id
        seen[id] = true
        if r.on then
            -- The action was edited while the rule was in force.
            if applied[id] and applied[id] ~= r.act then Release(id); changed = true end
            local active = Holds(r)
            if active and not state[id] then
                state[id] = true
                changed = true
                if r.act == "hide" then
                    applied[id] = "hide"; ns.HideFor(Reason(id))
                elseif r.act == "keep" then
                    applied[id] = "keep"; ns.AddLock(Reason(id))
                elseif r.act == "show" and ns.WantsHidden() and ns.GetMode() == "auto" then
                    ns.ShowChat(true)
                end
            elseif not active and state[id] then
                Release(id)
                changed = true
            end
        elseif state[id] or applied[id] then
            Release(id)
            changed = true
        end
    end
    for id in pairs(applied) do
        if not seen[id] then Release(id); changed = true end
    end
    for id in pairs(state) do
        if not seen[id] then state[id] = nil; changed = true end
    end
    if changed then ns.Fire("RULES_CHANGED") end
end

local function Queue()
    if queued then return end
    queued = true
    C_Timer.After(0.1, Evaluate)
end

local function UpdatePolling()
    local need = false
    for _, r in ipairs(HideChatDB.rules) do
        if r.on and POLLED[r.cond] then need = true; break end
    end
    if need and not ticker then
        ticker = C_Timer.NewTicker(1, Evaluate)
    elseif not need and ticker then
        ticker:Cancel(); ticker = nil
    end
end

local function ReleaseAll()
    for id in pairs(applied) do Release(id) end
    for id in pairs(state) do state[id] = nil end
end

local EVENTS = {
    "PLAYER_REGEN_DISABLED", "PLAYER_REGEN_ENABLED", "GROUP_ROSTER_UPDATE",
    "PLAYER_ENTERING_WORLD", "ZONE_CHANGED", "ZONE_CHANGED_NEW_AREA", "ZONE_CHANGED_INDOORS",
    "PLAYER_UPDATE_RESTING", "PLAYER_FLAGS_CHANGED", "PLAYER_DEAD", "PLAYER_ALIVE",
    "PLAYER_UNGHOST", "PLAYER_MOUNT_DISPLAY_CHANGED",
}

function M:OnEnable()
    for _, ev in ipairs(EVENTS) do
        M:Event(ev, function(event, unit)
            if event == "PLAYER_FLAGS_CHANGED" and unit ~= "player" then return end
            if #HideChatDB.rules > 0 then Queue() end
        end)
    end
    M:Listen("SETTING_CHANGED", function(key)
        if key == "rules" then UpdatePolling(); Queue() end
    end)
    UpdatePolling()
    Queue()
end

function M:OnProfileChanged()
    ReleaseAll()
    UpdatePolling()
    Queue()
end

function ns.EvaluateRules() Evaluate() end
