local addonName, ns = ...

-- translations: the client language until the saved choice is applied at login
ns.clientLocale = GetLocale()
ns.ApplyLanguage(ns.clientLocale)

---------------------------------------------------------------------------
-- Identity
---------------------------------------------------------------------------
ns.name = addonName
do
    local GetMeta = (C_AddOns and C_AddOns.GetAddOnMetadata) or GetAddOnMetadata
    local ok, v = false, nil
    if GetMeta then ok, v = pcall(GetMeta, addonName, "Version") end
    ns.version = (ok and type(v) == "string" and v ~= "") and v or "2.6.2"
end
ns.API_VERSION = 1

-- Named constants (no magic numbers scattered across files)
ns.BUTTON_DEFAULT        = { point = "BOTTOMLEFT", x = 4, y = 165 }
ns.MINIMAP_BUTTON_HALF   = 16
ns.MINIMAP_DEFAULT_ANGLE = 220
ns.FADE_TICK             = 0.016

---------------------------------------------------------------------------
-- Client detection
--
-- The interface number is the only reliable way to tell the client lines
-- apart: 11xxx Classic Era, 16xxx Forever, 2xxxx Burning Crusade, 3xxxx Wrath,
-- 4xxxx Cataclysm, 5xxxx Mists, 1xxxxx Midnight. Nothing is assumed from the
-- flavour alone: every optional system is probed and recorded in ns.caps.
---------------------------------------------------------------------------
local clientVersion, clientBuild, _, clientToc = GetBuildInfo()
clientToc = tonumber(clientToc) or 0

ns.clientVersion = clientVersion or "?"
ns.clientBuild   = clientBuild or "?"
ns.tocVersion    = clientToc
ns.isEra         = clientToc >= 11000 and clientToc < 16000
ns.isForever     = clientToc >= 16000 and clientToc < 20000
ns.isRetail      = clientToc >= 90000

ns.clientFlavor =
       (ns.isForever and "Forever")
    or (ns.isEra and "Classic Era")
    or (clientToc >= 20000 and clientToc < 30000 and "Burning Crusade")
    or (clientToc >= 30000 and clientToc < 40000 and "Wrath")
    or (clientToc >= 40000 and clientToc < 50000 and "Cataclysm")
    or (clientToc >= 50000 and clientToc < 60000 and "Mists")
    or (ns.isRetail and "Midnight")
    or "Unknown"
ns.clientLabel = ns.clientFlavor .. " " .. ns.clientVersion .. " (" .. clientToc .. ")"

-- Optional game systems. Event-backed ones are filled in at login; nil means
-- "not probed yet" and is treated as available.
ns.caps = {}
ns.caps.scenario = not (ns.isEra or ns.isForever)
    and ((C_Scenario ~= nil) or (GetNumScenarios ~= nil))

function ns.HasSpecProfiles()
    if type(GetSpecialization) ~= "function" then return false end
    if type(GetNumSpecializations) == "function" then
        local ok, n = pcall(GetNumSpecializations)
        if ok and type(n) == "number" then return n > 0 end
    end
    return true
end

function ns.NumChatWindows()
    return NUM_CHAT_WINDOWS or 10
end

---------------------------------------------------------------------------
-- Small utilities
---------------------------------------------------------------------------
-- Midnight (12.x) hands addons "secret" strings for some chat in instances.
-- Concatenating, comparing or searching them raises an error, so every code
-- path that touches message text asks first.
local issecret = issecretvalue
function ns.IsSecret(v)
    if issecret then
        local ok, r = pcall(issecret, v)
        return ok and r and true or false
    end
    return false
end

-- Case conversion that also knows the letters of the supported languages.
-- string.upper / string.lower only touch ASCII, so "Überblick" became
-- "üBERBLICK" and a keyword "ärger" did not match "Ärger". Covers Latin-1
-- accents (de, fr, es, it) and Cyrillic (ru); anything else is left alone.
function ns.Upper(s)
    s = tostring(s or "")
    if not s:find("[\128-\255]") then return s:upper() end   -- plain ASCII
    -- With accented letters present only convert ASCII runs: depending on the
    -- C locale, upper() may also rewrite the bytes of multi-byte characters.
    s = s:gsub("[a-z]+", string.upper)
    s = s:gsub("\195([\160-\190])", function(c)
        if c == "\183" then return nil end            -- division sign
        return "\195" .. string.char(c:byte() - 32)
    end)
    s = s:gsub("\208([\176-\191])", function(c) return "\208" .. string.char(c:byte() - 32) end)
    s = s:gsub("\209([\128-\143])", function(c) return "\208" .. string.char(c:byte() + 32) end)
    s = s:gsub("\209\145", "\208\129")
    return s
end

function ns.Lower(s)
    s = tostring(s or "")
    if not s:find("[\128-\255]") then return s:lower() end   -- plain ASCII
    s = s:gsub("[A-Z]+", string.lower)
    s = s:gsub("\195([\128-\158])", function(c)
        if c == "\151" then return nil end            -- multiplication sign
        return "\195" .. string.char(c:byte() + 32)
    end)
    s = s:gsub("\208([\144-\159])", function(c) return "\208" .. string.char(c:byte() + 32) end)
    s = s:gsub("\208([\160-\175])", function(c) return "\209" .. string.char(c:byte() - 32) end)
    s = s:gsub("\208\129", "\209\145")
    return s
end

-- Cut a string to at most n characters. string.sub counts bytes, so on
-- Cyrillic / Chinese / accented text it cut characters in half and left
-- broken glyphs behind.
function ns.Trunc(s, n)
    s = tostring(s or "")
    if #s <= n then return s end            -- n bytes is never more than n characters
    local len, i, count = #s, 1, 0
    while i <= len do
        local b = s:byte(i)
        if count == n then return s:sub(1, i - 1) end
        count = count + 1
        i = i + ((b >= 240 and 4) or (b >= 224 and 3) or (b >= 192 and 2) or 1)
    end
    return s
end

function ns.Copy(v, depth)
    if type(v) ~= "table" then return v end
    depth = (depth or 0) + 1
    if depth > 8 then return nil end
    local t = {}
    for k, x in pairs(v) do t[k] = ns.Copy(x, depth) end
    return t
end

function ns.Count(t)
    local n = 0
    for _ in pairs(t) do n = n + 1 end
    return n
end

function ns.SortedKeys(t)
    local out = {}
    for k in pairs(t) do out[#out + 1] = k end
    table.sort(out, function(a, b) return tostring(a) < tostring(b) end)
    return out
end

function ns.Clamp(v, lo, hi)
    if v < lo then return lo elseif v > hi then return hi end
    return v
end

function ns.Lerp(a, b, t) return a + (b - a) * t end

function ns.FormatDuration(sec)
    sec = math.floor(tonumber(sec) or 0)
    if sec < 60 then return sec .. "s" end
    if sec < 3600 then
        return math.floor(sec / 60) .. "m " .. (sec % 60) .. "s"
    end
    return math.floor(sec / 3600) .. "h " .. math.floor((sec % 3600) / 60) .. "m"
end

-- "Name-Realm" -> "Name" (own realm and connected realms are dropped)
function ns.ShortName(name)
    if type(name) ~= "string" then return name end
    if Ambiguate then
        local ok, r = pcall(Ambiguate, name, "none")
        if ok and r then return r end
    end
    return (name:gsub("%-.*$", ""))
end

-- Human readable names for hide reasons / visibility locks (looked up when
-- needed, so a language change applies at once).
local REASON_KEY = {
    combat = "Combat", instance = "Instances", inactivity = "Inactivity",
    alwayshidden = "Always hidden", alwaysshown = "Always shown",
    cinematic = "Cinematics", petbattle = "Pet battles", vehicle = "Vehicles",
}
function ns.ReasonLabel(reason)
    reason = tostring(reason)
    local id = reason:match("^rule:(%d+)$")
    if id then return ns.L["Rule"] .. " #" .. id end
    id = reason:match("^lock:rule:(%d+)$")
    if id then return ns.L["Rule"] .. " #" .. id end
    local key = REASON_KEY[reason]
    return key and ns.L[key] or reason
end

-- Labels of everything currently keeping the chat hidden.
function ns.ActiveReasonLabels()
    local out = {}
    for r in pairs(ns._hideReasons or {}) do out[#out + 1] = ns.ReasonLabel(r) end
    table.sort(out)
    return out
end

-- Accent colour used in chat output; the UI theme keeps it current.
ns.accentHex = "FF2DD4BF"
function ns.Print(msg)
    print("|c" .. ns.accentHex .. "HideChat|r: " .. tostring(msg))
end

-- Errors raised by our own code are collected for /hc debug instead of being
-- spammed into the chat window; the first one is shown so nothing is silent.
ns.errors = {}
function ns.ReportError(where, err)
    local list = ns.errors
    list[#list + 1] = { t = time and time() or 0, where = where, err = tostring(err) }
    if #list > 25 then table.remove(list, 1) end
    if not ns._errorShown then
        ns._errorShown = true
        print("|cFFFF5555HideChat error in " .. tostring(where) .. ":|r " .. tostring(err))
        print("|cFFFF5555HideChat:|r " .. "(/hc debug lists further errors)")
    end
end

function ns.SafeCall(where, fn, ...)
    local ok, err = pcall(fn, ...)
    if not ok then ns.ReportError(where, err) end
    return ok, err
end

-- Shorthand: set a solid-colour texture.
-- Accepts (tex, r, g, b [,a])  OR  (tex, {r,g,b} [,a]).
-- Auto-detects whether the client needs CreateColor (12.0+) or raw values.
do
    local needsColorMixin
    function ns.sct(tex, r, g, b, a)
        if type(r) == "table" then a, r, g, b = g, r[1], r[2], r[3] end
        a = a or 1
        if needsColorMixin == nil then
            needsColorMixin = not pcall(tex.SetColorTexture, tex, r, g, b, a)
            if needsColorMixin then
                tex:SetColorTexture(CreateColor(r, g, b, a))
            end
            return
        end
        if needsColorMixin then
            tex:SetColorTexture(CreateColor(r, g, b, a))
        else
            tex:SetColorTexture(r, g, b, a)
        end
    end
end

function ns.EaseInOutSine(t)
    return -(math.cos(math.pi * t) - 1) / 2
end

-- Third-party chat addons we know how to work around.
function ns.DetectChatAddons()
    local found = {}
    local isLoaded = (C_AddOns and C_AddOns.IsAddOnLoaded) or IsAddOnLoaded
    if isLoaded then
        for _, n in ipairs({ "Prat-3.0", "Chattynator" }) do
            local ok, loaded = pcall(isLoaded, n)
            if ok and loaded then found[#found + 1] = n end
        end
    end
    if _G["ElvUI"]      then found[#found + 1] = "ElvUI" end
    if _G["GlassFrame"] then found[#found + 1] = "Glass" end
    return found
end

-- Selectable alert sounds (SOUNDKIT name, fallback id)
ns.SOUND_CHOICES = {
    { "tell",  "TELL_MESSAGE", 3081 },
    { "raid",  "RAID_WARNING", 8959 },
    { "toast", "UI_BNET_TOAST", 18019 },
    { "ping",  "MAP_PING", 3175 },
}

function ns.PlaySoundKey(key)
    if key == "off" then return end
    for _, c in ipairs(ns.SOUND_CHOICES) do
        if c[1] == key then
            local id = (SOUNDKIT and SOUNDKIT[c[2]]) or c[3]
            pcall(PlaySound, id, "Master")
            return
        end
    end
end

-- kind: "mention" uses the keyword sound, everything else the alert sound.
function ns.PlayAlertSound(kind)
    local key = (kind == "mention") and HideChatDB.mentionSound or HideChatDB.alertSound
    ns.PlaySoundKey(key or "tell")
end

-- "22:00-06:00" -> true / false while inside / outside the window (wraps over
-- midnight, local time); nil when the text is not a valid window.
function ns.TimeInWindow(text)
    if type(text) ~= "string" then return nil end
    local h1, m1, h2, m2 = text:match("^%s*(%d+):?(%d*)%s*%-%s*(%d+):?(%d*)%s*$")
    if not h1 then return nil end
    local s = tonumber(h1) * 60 + (tonumber(m1) or 0)
    local e = tonumber(h2) * 60 + (tonumber(m2) or 0)
    if s >= 1440 or e >= 1440 then return nil end
    if s == e then return false end
    local now = tonumber(date("%H")) * 60 + tonumber(date("%M"))
    if s < e then return now >= s and now < e end
    return now >= s or now < e
end

-- Do not disturb: switched on by hand or by the quiet-hours window.
function ns.IsDND()
    local db = HideChatDB
    if not db then return false end
    if db.dnd then return true end
    local sched = db.dndSchedule
    return sched ~= nil and sched ~= "" and ns.TimeInWindow(sched) == true
end

---------------------------------------------------------------------------
-- Interface language
---------------------------------------------------------------------------
-- (code, name shown in the list). Names stay in Latin letters on purpose: the
-- standard fonts of many clients have no Cyrillic / Chinese glyphs.
ns.LANGUAGES = {
    { "enUS", "English" },
    { "deDE", "Deutsch" },
    { "frFR", "Francais" },
    { "esES", "Espanol" },
    { "itIT", "Italiano" },
    { "ptBR", "Portugues (Brasil)" },
    { "koKR", "Korean" },
    { "ruRU", "Russian" },
    { "zhCN", "Chinese (Simplified)" },
    { "zhTW", "Chinese (Traditional)" },
}

local function KnownLanguage(code)
    code = ns.LocaleAlias[code] or code
    for _, e in ipairs(ns.LANGUAGES) do if e[1] == code then return code end end
end

-- "auto" -> the client language (English when it has no translation)
function ns.GetLanguageSetting()
    local l = HideChatDB and HideChatDB.language
    if l and KnownLanguage(l) then return KnownLanguage(l) end
    return "auto"
end

function ns.EffectiveLanguage()
    local l = ns.GetLanguageSetting()
    if l ~= "auto" then return l end
    return KnownLanguage(ns.clientLocale) or "enUS"
end

-- Applied at login, before the UI is built.
function ns.ApplySavedLanguage()
    local l = ns.GetLanguageSetting()
    if l ~= "auto" and l ~= (ns.LocaleAlias[ns.clientLocale] or ns.clientLocale) then
        ns.ApplyLanguage(l)
    end
end

-- Stores the choice; the interface needs a reload to pick it up everywhere.
function ns.SetLanguage(code)
    if code == "auto" or not KnownLanguage(code) then HideChatDB.language = nil
    else HideChatDB.language = KnownLanguage(code) end
    if ns.EffectiveLanguage() ~= ns.activeLanguage then
        StaticPopup_Show("HIDECHAT_RELOAD")
    end
end
