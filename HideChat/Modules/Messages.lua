local addonName, ns = ...
local L = ns.L

---------------------------------------------------------------------------
-- Messages: the single place that listens to chat traffic.
--
--   * classifies every chat event into a category
--   * keeps a bounded log (ring buffer) of the categories the user wants
--   * detects keyword / own-name mentions
--   * raises alerts while the chat is hidden (toast, sound, blink, unread)
--   * tells the other modules about chat activity (inactivity timer, typing)
--
-- Everything that touches message text is guarded: on 12.x the game may hand
-- addons "secret" strings that raise an error when compared or concatenated.
---------------------------------------------------------------------------
local M = ns.NewModule("Messages")

local EVENT_CAT = {
    CHAT_MSG_WHISPER = "whisper",       CHAT_MSG_WHISPER_INFORM = "whisper",
    CHAT_MSG_BN_WHISPER = "bnet",       CHAT_MSG_BN_WHISPER_INFORM = "bnet",
    CHAT_MSG_GUILD = "guild",           CHAT_MSG_OFFICER = "guild",
    CHAT_MSG_PARTY = "party",           CHAT_MSG_PARTY_LEADER = "party",
    CHAT_MSG_RAID = "raid",             CHAT_MSG_RAID_LEADER = "raid",
    CHAT_MSG_RAID_WARNING = "raid",
    CHAT_MSG_INSTANCE_CHAT = "instance", CHAT_MSG_INSTANCE_CHAT_LEADER = "instance",
    CHAT_MSG_SAY = "say",               CHAT_MSG_YELL = "say",
    CHAT_MSG_EMOTE = "say",             CHAT_MSG_TEXT_EMOTE = "say",
    CHAT_MSG_CHANNEL = "channel",       CHAT_MSG_COMMUNITIES_CHANNEL = "channel",
    CHAT_MSG_SYSTEM = "system",
}

local CAT_KEY = {
    whisper = "Whispers",  bnet = "Battle.net",  guild = "Guild",
    party = "Party",       raid = "Raid",        instance = "Instance",
    say = "Say / Yell",    channel = "Channels", system = "System",
}
ns.CAT_LABEL = {}
ns.OnLocale(function()
    for cat, key in pairs(CAT_KEY) do ns.CAT_LABEL[cat] = L[key] end
end)
ns.CAT_COLOR = {
    whisper = { 1.00, 0.50, 1.00 }, bnet = { 0.00, 0.66, 1.00 }, guild = { 0.25, 1.00, 0.25 },
    party = { 0.67, 0.67, 1.00 },   raid = { 1.00, 0.50, 0.00 }, instance = { 1.00, 0.60, 0.20 },
    say = { 1.00, 1.00, 1.00 },     channel = { 1.00, 0.75, 0.75 }, system = { 1.00, 0.85, 0.20 },
}
function ns.CatColorHex(cat)
    local c = ns.CAT_COLOR[cat] or { 1, 1, 1 }
    return string.format("%02x%02x%02x", c[1] * 255, c[2] * 255, c[3] * 255)
end

---------------------------------------------------------------------------
-- Log (ring buffer)
---------------------------------------------------------------------------
local buf, head, tail = {}, 1, 0
local unread, nextId = 0, 0
local playerName

local function Trim()
    local cap = (HideChatDB and HideChatDB.logSize) or 200
    while tail - head + 1 > cap do
        buf[head] = nil
        head = head + 1
    end
end

local function Push(entry)
    tail = tail + 1
    buf[tail] = entry
    Trim()
end

function ns.LogEntries(filter)
    local out = {}
    for i = head, tail do
        local e = buf[i]
        if e and (not filter or filter(e)) then out[#out + 1] = e end
    end
    return out
end

function ns.LogCount() return math.max(tail - head + 1, 0) end

function ns.ClearLog()
    buf, head, tail = {}, 1, 0
    ns.MarkRead()
    ns.Fire("LOG_CHANGED")
end

function ns.GetUnread() return unread end

function ns.MarkRead()
    for i = head, tail do
        local e = buf[i]
        if e then e.unread = nil end
    end
    if unread ~= 0 then
        unread = 0
        ns.Fire("UNREAD_CHANGED", 0)
    end
end

local function BumpUnread(entry)
    unread = unread + 1
    entry.unread = true
    ns.Fire("UNREAD_CHANGED", unread)
end

---------------------------------------------------------------------------
-- Keywords
---------------------------------------------------------------------------
local kwCache
local function Keywords()
    if kwCache then return kwCache end
    local list = {}
    if HideChatDB.keywordOwnName and playerName and playerName ~= "" then
        list[#list + 1] = ns.Lower(playerName)
    end
    for _, w in ipairs(HideChatDB.keywords) do
        local s = ns.Lower(w)
        if s ~= "" then list[#list + 1] = s end
    end
    kwCache = list
    return list
end

local function IsMuted(sender)
    if not sender then return false end
    local list = HideChatDB.mutedSenders
    if not list or #list == 0 then return false end
    local short = ns.Lower(ns.ShortName(sender))
    for i = 1, #list do
        local m = ns.Lower(list[i])
        if m == short or m == ns.Lower(sender) then return true end
    end
    return false
end

local function MatchKeywords(text)
    local list = Keywords()
    if #list == 0 then return false end
    local low = ns.Lower(text)
    for i = 1, #list do
        if low:find(list[i], 1, true) then return true end
    end
    return false
end

---------------------------------------------------------------------------
-- Alerts while hidden
---------------------------------------------------------------------------
local function Alert(entry, cfg)
    local cat = entry.cat
    local attention = (cat == "whisper" or cat == "bnet" or entry.hl)

    BumpUnread(entry)
    entry.alerted = true

    if cat == "whisper" or cat == "bnet" then
        ns._hasWhisper = true
    end

    -- Do not disturb: still counted and logged, but silent and invisible.
    local visible = not ns.mouseoverActive and not ns.IsDND()
    if visible then
        if HideChatDB.whisperPass and ns.ShowAlert and ((cfg and cfg.alert) or (entry.hl and HideChatDB.keywordAlert)) then
            ns.ShowAlert(entry)
        end
        if entry.hl and HideChatDB.keywordSound then
            ns.PlayAlertSound("mention")
        elseif cfg and cfg.alert and HideChatDB.whisperSound then
            ns.PlayAlertSound("alert")
        end
    end

    if ns.IsDND() then return end
    if attention and HideChatDB.whisperNotify and ns.StartBlink then ns.StartBlink() end
    if entry.hl and HideChatDB.keywordReveal then
        ns.TempReveal(HideChatDB.keywordRevealTime)
    end
end

---------------------------------------------------------------------------
-- Event handler
---------------------------------------------------------------------------
local function OnChat(event, text, sender, _, channelName, _, _, _, _, channelBase)
    local cat = EVENT_CAT[event]
    if not cat then return end

    local secret = ns.IsSecret(text) or ns.IsSecret(sender)
    local own = false
    if not secret then
        if event:sub(-7) == "_INFORM" then
            own = true
        elseif type(sender) == "string" and sender ~= "" and playerName
               and ns.ShortName(sender) == playerName then
            own = true
        end
    end

    ns.Fire("CHAT_ACTIVITY", cat, own)

    local cfg = HideChatDB.cats[cat]
    if not cfg then return end

    local hl = false
    if not secret and not own and cat ~= "system" and type(text) == "string" then
        hl = MatchKeywords(text)
    end
    local wantLog   = HideChatDB.logEnabled and cfg.log
    -- muted senders are still logged, but never alert or count as unread
    local muted = (not own) and not secret and IsMuted(type(sender) == "string" and sender or nil)
    local wantAlert = (not own) and not muted and (cfg.alert or hl)
    if not wantLog and not wantAlert then return end

    nextId = nextId + 1
    local entry = {
        id = nextId, t = GetTime(), ts = time(), cat = cat, own = own, hl = hl,
        secret = secret or nil,
    }
    if not secret then
        entry.sender  = (type(sender) == "string") and sender or nil
        entry.name    = entry.sender and ns.ShortName(entry.sender) or nil
        entry.text    = (type(text) == "string") and text or nil
        if cat == "channel" then
            entry.channel = (type(channelBase) == "string" and channelBase ~= "") and channelBase
                            or (type(channelName) == "string" and channelName) or nil
        end
    end

    if wantLog then
        Push(entry)
        ns.Fire("LOG_CHANGED")
    end

    if not own and (cat == "whisper" or cat == "bnet") and entry.sender then
        ns._lastWhisperSender = entry.sender
        ns._lastWhisperIsBNet = (cat == "bnet")
    end

    if wantAlert and ns.isHidden then
        Alert(entry, cfg)
    end

    ns.Fire("MESSAGE", entry)
end

---------------------------------------------------------------------------
-- Persistence (opt-in: whispers on disk are a privacy decision)
---------------------------------------------------------------------------
local PERSIST_MAX = 100

local function SaveLog()
    if not HideChatCharDB then return end
    if not HideChatDB.logPersist then
        HideChatCharDB.log = nil
        return
    end
    local out, list = {}, ns.LogEntries()
    for i = math.max(1, #list - PERSIST_MAX + 1), #list do
        local e = list[i]
        if not e.secret then
            out[#out + 1] = { ts = e.ts, cat = e.cat, sender = e.sender, text = e.text,
                              own = e.own or nil, hl = e.hl or nil, channel = e.channel }
        end
    end
    HideChatCharDB.log = out
end

local function LoadLog()
    local saved = HideChatCharDB.log
    if type(saved) ~= "table" or not HideChatDB.logPersist then return end
    for _, e in ipairs(saved) do
        if type(e) == "table" and ns.CAT_LABEL[e.cat] then
            nextId = nextId + 1
            Push({ id = nextId, t = 0, ts = tonumber(e.ts) or 0, cat = e.cat,
                   sender = type(e.sender) == "string" and e.sender or nil,
                   name = type(e.sender) == "string" and ns.ShortName(e.sender) or nil,
                   text = type(e.text) == "string" and e.text or nil,
                   own = e.own, hl = e.hl, old = true,
                   channel = type(e.channel) == "string" and e.channel or nil })
        end
    end
end

---------------------------------------------------------------------------
function M:OnEnable()
    playerName = UnitName and UnitName("player") or nil
    LoadLog()

    for event in pairs(EVENT_CAT) do M:Event(event, OnChat) end
    M:Event("PLAYER_LOGOUT", SaveLog)

    M:Listen("SETTING_CHANGED", function(key)
        if key == "keywords" or key == "keywordOwnName" then kwCache = nil end
        if key == "logSize" then Trim(); ns.Fire("LOG_CHANGED") end
    end)

    -- Looking at the chat means the missed messages are no longer missed.
    M:Listen("STATE_CHANGED", function(hidden)
        if not hidden then
            ns._hasWhisper = false
            if HideChatDB.logAutoRead then ns.MarkRead() end
        end
    end)
end

function M:OnProfileChanged()
    kwCache = nil
    Trim()
end
