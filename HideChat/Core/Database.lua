local addonName, ns = ...
local L = ns.L

---------------------------------------------------------------------------
-- Saved-variable layout
--
--   HideChatDB                account wide
--     profiles[name]          every setting of a profile (the source of truth)
--     <flat setting keys>     live copy of the active profile - all code reads
--                             these (HideChatDB.fade, ...)
--     specProfiles, zoneMemory, buttonPos, configPos, logPos   account wide
--   HideChatCharDB            per character
--     activeProfile, stats, log
--
-- Tables of the active profile are shared by reference with the live copy, so
-- editing HideChatDB.cats.guild.log changes the profile as well. Scalars are
-- written through ns.Set, which updates both places and notifies listeners.
---------------------------------------------------------------------------
local DB_VERSION = 2

local defaults = {
    -- State
    hidden           = false,
    -- Display
    fade             = true,
    fadeDuration     = 1.0,
    alphaMode        = true,
    opacity          = 0,
    mouseoverReveal  = true,
    mouseoverFadeOut = 3,
    mouseoverOpacity = 0.7,
    mouseoverFadeDuration = 0.25,
    peekOpacity      = 0.85,
    colorblind       = false,
    accentColor      = "teal",
    uiScale          = 1.0,
    toastEnabled     = true,
    toastDuration    = 2.5,
    toastOffset      = 100,
    -- Automation
    combat           = true,
    combatRestore    = true,
    inactivityTimer  = 5,
    inactivityReshow = true,
    chatMode         = "auto",
    instanceHide     = true,
    instanceTypes    = { party = true, raid = true, pvp = true, arena = false, scenario = true },
    raidAutoShow     = true,
    screenshotHide   = false,
    hideCinematics   = true,
    hidePetBattle    = false,
    hideVehicle      = false,
    hideChatBubbles  = false,
    zoneMemoryEnabled = false,
    rules            = {},
    -- Messages
    whisperNotify    = true,
    whisperPass      = true,
    whisperSound     = true,
    alertStyle       = "toast",
    alertSound       = "tell",
    mentionSound     = "raid",
    dnd              = false,
    dndSchedule      = "",
    mutedSenders     = {},
    alertDuration    = 6,
    cats = {
        whisper  = { log = true,  alert = true,  active = true  },
        bnet     = { log = true,  alert = true,  active = true  },
        guild    = { log = true,  alert = false, active = true  },
        party    = { log = true,  alert = false, active = true  },
        raid     = { log = true,  alert = false, active = true  },
        instance = { log = true,  alert = false, active = true  },
        say      = { log = false, alert = false, active = true  },
        channel  = { log = false, alert = false, active = true  },
        system   = { log = false, alert = false, active = false },
    },
    keywords          = {},
    keywordOwnName    = true,
    keywordAlert      = true,
    keywordSound      = true,
    keywordReveal     = false,
    keywordRevealTime = 4,
    logEnabled       = true,
    logSize          = 200,
    logPersist       = false,
    logAutoRead      = true,
    -- Windows
    keepCombatLog    = false,
    hideEditBox      = true,     -- the typing area leaves with the chat
    showOnEnter      = true,
    scrollToRecent   = true,
    windows          = {},
    -- Buttons
    showButton       = true,
    lockButton       = false,
    buttonScale      = 1.0,
    buttonOpacity    = 1.0,
    buttonBadge      = true,
    buttonStyle      = "icon",
    buttonIcon       = "note",
    buttonIconCustom = "",
    buttonFadeIdle   = false,
    showMinimap      = true,
    minimapPos       = 220,
    minimapOffset    = 8,
    -- Statistics
    trackStats       = true,
}
ns.defaults = defaults

-- Single source of truth for slider limits (also used to clamp imports).
ns.RANGES = {
    fadeDuration          = { 0.1, 10,  0.1  },
    opacity               = { 0,   1,   0.05 },
    mouseoverFadeOut      = { 0,   15,  1    },
    mouseoverOpacity      = { 0.1, 1,   0.05 },
    mouseoverFadeDuration = { 0,   1,   0.05 },
    peekOpacity           = { 0.1, 1,   0.05 },
    uiScale               = { 0.7, 1.3, 0.05 },
    toastDuration         = { 1,   8,   0.5  },
    toastOffset           = { 20,  400, 10   },
    inactivityTimer       = { 0,   180, 5    },
    alertDuration         = { 2,   15,  1    },
    keywordRevealTime     = { 1,   15,  1    },
    logSize               = { 50,  500, 50   },
    buttonScale           = { 0.6, 2,   0.1  },
    buttonOpacity         = { 0.2, 1,   0.05 },
    minimapOffset         = { 0,   30,  1    },
    minimapPos            = { -360, 720, 0.01 },
}

ns.ENUMS = {
    alertStyle   = { toast = true, screen = true },
    buttonStyle  = { icon = true, pill = true, bubble = true, orb = true },
    buttonIcon   = { note = true, letter = true, book = true, scroll = true, ghost = true, eye = true, bell = true, gear = true },
    chatMode     = { auto = true, show = true, hide = true },
    alertSound   = { tell = true, raid = true, toast = true, ping = true, off = true },
    mentionSound = { tell = true, raid = true, toast = true, ping = true, off = true },
}

ns.CATEGORIES = { "whisper", "bnet", "guild", "party", "raid", "instance", "say", "channel", "system" }

-- Keys that are NOT part of a profile.
local GLOBAL_KEYS = {
    profiles = true, specProfiles = true, zoneMemory = true, buttonPos = true,
    configPos = true, logPos = true, dbVersion = true, _bubbleBackup = true, language = true,
}

local settingKeys = {}
for k in pairs(defaults) do settingKeys[k] = true end
ns.settingKeys = settingKeys

---------------------------------------------------------------------------
-- Helpers
---------------------------------------------------------------------------
local function FillDefaults(target, dflt)
    for k, dv in pairs(dflt) do
        local tv = target[k]
        if tv == nil then
            target[k] = ns.Copy(dv)
        elseif type(dv) == "table" and type(tv) == "table" then
            FillDefaults(tv, dv)
        end
    end
end

local function Equal(a, b)
    if type(a) ~= type(b) then return false end
    if type(a) ~= "table" then return a == b end
    for k, v in pairs(a) do if not Equal(v, b[k]) then return false end end
    for k in pairs(b) do if a[k] == nil then return false end end
    return true
end

function ns.ActiveProfileName()
    return (HideChatCharDB and HideChatCharDB.activeProfile) or "Default"
end

function ns.ActiveProfile()
    return HideChatDB and HideChatDB.profiles and HideChatDB.profiles[ns.ActiveProfileName()]
end

---------------------------------------------------------------------------
-- Reading / writing settings
---------------------------------------------------------------------------
function ns.Set(key, value)
    local db = HideChatDB
    if not db then return end
    if type(value) ~= "table" and db[key] == value then return end
    db[key] = value
    local p = ns.ActiveProfile()
    if p and settingKeys[key] then p[key] = value end
    ns.Fire("SETTING_CHANGED", key, value)
end

-- Same without notifying (state flags, drag updates).
function ns.SetQuiet(key, value)
    local db = HideChatDB
    if not db then return end
    db[key] = value
    local p = ns.ActiveProfile()
    if p and settingKeys[key] then p[key] = value end
end

-- Call after editing a table setting in place.
function ns.Touch(key)
    ns.Fire("SETTING_CHANGED", key, HideChatDB and HideChatDB[key])
end

function ns.IsDefault(key)
    local dv = defaults[key]
    if dv == nil then return true end
    return Equal(HideChatDB[key], dv)
end

function ns.ResetSetting(key)
    if defaults[key] == nil then return end
    ns.Set(key, ns.Copy(defaults[key]))
end

function ns.DefaultOf(key) return defaults[key] end

---------------------------------------------------------------------------
-- Profile application
---------------------------------------------------------------------------
function ns.ApplyProfile(p)
    for k in pairs(settingKeys) do
        local dv = defaults[k]
        local v = p[k]
        if v == nil or type(v) ~= type(dv) then
            v = ns.Copy(dv)
            p[k] = v
        end
        if type(dv) == "table" then FillDefaults(v, dv) end
        HideChatDB[k] = v
    end
end

-- Safety net: scalars are written through ns.Set already, but direct
-- assignments (and anything that slipped past) are flushed here.
function ns.SaveCurrentProfile()
    local p = ns.ActiveProfile()
    if not p then return end
    for k in pairs(settingKeys) do
        local v = HideChatDB[k]
        if v ~= nil then p[k] = v end
    end
end

function ns.InitDB()
    HideChatDB = type(HideChatDB) == "table" and HideChatDB or {}
    HideChatCharDB = type(HideChatCharDB) == "table" and HideChatCharDB or {}
    local db, cdb = HideChatDB, HideChatCharDB

    if type(db.profiles) ~= "table" then db.profiles = {} end
    if type(db.specProfiles) ~= "table" then db.specProfiles = {} end
    if type(db.zoneMemory) ~= "table" then db.zoneMemory = {} end
    if type(db.profileRenames) ~= "table" then db.profileRenames = {} end

    -- A damaged saved-variables file must not break the login.
    for name, p in pairs(db.profiles) do
        if type(name) ~= "string" or type(p) ~= "table" then db.profiles[name] = nil end
    end

    -- Before profiles existed (< 1.4) the flat keys were the whole truth.
    if not next(db.profiles) then
        local p = {}
        for k in pairs(settingKeys) do
            if db[k] ~= nil then p[k] = ns.Copy(db[k]) end
        end
        db.profiles.Default = p
    end

    -- "Default" always exists: it cannot be renamed or deleted and is the
    -- fallback whenever another profile goes away.
    if not db.profiles.Default then db.profiles.Default = {} end

    -- Profiles are shared by every character, the active one is stored per
    -- character. A profile renamed while another character was offline is
    -- found again through the rename list; a deleted one falls back to Default.
    local wanted, hops = cdb.activeProfile, 0
    while type(wanted) == "string" and not db.profiles[wanted] and db.profileRenames[wanted] and hops < 10 do
        wanted, hops = db.profileRenames[wanted], hops + 1
    end
    cdb.activeProfile = (type(wanted) == "string" and db.profiles[wanted]) and wanted or "Default"
    local active = db.profiles[cdb.activeProfile]

    -- 1.x -> 2.x: a profile written by an older version lacks the keys that
    -- were added since. Where the flat copy still carries a user value, keep it.
    if (db.dbVersion or 0) < DB_VERSION then
        for k in pairs(settingKeys) do
            if active[k] == nil and db[k] ~= nil and type(db[k]) == type(defaults[k]) then
                active[k] = ns.Copy(db[k])
            end
        end
    end

    -- Every stored profile is completed against the defaults, so switching to
    -- an old one never produces missing values.
    for _, p in pairs(db.profiles) do
        if type(p) == "table" then
            for k, dv in pairs(defaults) do
                if p[k] == nil or type(p[k]) ~= type(dv) then
                    p[k] = ns.Copy(dv)
                elseif type(dv) == "table" then
                    FillDefaults(p[k], dv)
                end
            end
        end
    end

    ns.ApplyProfile(active)
    db.dbVersion = DB_VERSION
end

---------------------------------------------------------------------------
-- Profile management
---------------------------------------------------------------------------
function ns.GetProfileNames()
    local names = {}
    for k in pairs(HideChatDB.profiles) do names[#names + 1] = k end
    table.sort(names)
    return names
end

local function CleanName(name)
    if type(name) ~= "string" then return nil end
    name = name:gsub("^%s+", ""):gsub("%s+$", "")
    if name == "" then return nil end
    return ns.Trunc(name, 30)
end

-- skipSave: the stored profile was just replaced from outside (import), so the
-- current settings must not be written over it first.
function ns.LoadProfile(name, skipSave)
    local p = HideChatDB.profiles[name]
    if not p then return false end
    if not skipSave then ns.SaveCurrentProfile() end
    if ns.ForceVisibleNow then ns.ForceVisibleNow() end
    HideChatCharDB.activeProfile = name
    ns.ApplyProfile(p)
    if HideChatDB.hidden then ns.HideChat(true, true) end
    if ns.InvalidateChatElements then ns.InvalidateChatElements() end
    ns.Fire("PROFILE_CHANGED", name)
    ns.CallModules("OnProfileChanged", name)
    return true
end

-- fromCurrent = true clones the active profile, otherwise a fresh default one.
function ns.CreateProfile(name, fromCurrent)
    name = CleanName(name)
    if not name then return false end
    if HideChatDB.profiles[name] then
        ns.Print(string.format(L["Profile \"%s\" already exists."], name))
        return false
    end
    local p = {}
    if fromCurrent then
        ns.SaveCurrentProfile()
        for k in pairs(settingKeys) do p[k] = ns.Copy(HideChatDB[k]) end
    end
    p.hidden = false
    HideChatDB.profiles[name] = p
    return ns.LoadProfile(name)
end

function ns.RenameProfile(oldName, newName)
    if oldName == "Default" then
        ns.Print(L["Cannot rename the Default profile."])
        return false
    end
    newName = CleanName(newName)
    if not newName or not HideChatDB.profiles[oldName] then return false end
    if HideChatDB.profiles[newName] then
        ns.Print(string.format(L["Profile \"%s\" already exists."], newName))
        return false
    end
    HideChatDB.profiles[newName] = HideChatDB.profiles[oldName]
    HideChatDB.profiles[oldName] = nil
    if HideChatCharDB.activeProfile == oldName then HideChatCharDB.activeProfile = newName end
    -- Other characters still name the old one: leave a forwarding note.
    local renames = HideChatDB.profileRenames or {}
    HideChatDB.profileRenames = renames
    for from, to in pairs(renames) do
        if to == oldName then renames[from] = newName end
    end
    renames[newName] = nil
    renames[oldName] = newName
    for spec, pName in pairs(HideChatDB.specProfiles) do
        if pName == oldName then HideChatDB.specProfiles[spec] = newName end
    end
    return true
end

function ns.DeleteProfile(name)
    if name == "Default" or not HideChatDB.profiles[name] then return false end
    for spec, pName in pairs(HideChatDB.specProfiles) do
        if pName == name then HideChatDB.specProfiles[spec] = nil end
    end
    if HideChatCharDB.activeProfile == name then
        ns.LoadProfile("Default")
    end
    HideChatDB.profiles[name] = nil
    -- Forwarding notes that led here are void: those characters get Default.
    local renames = HideChatDB.profileRenames
    if renames then
        renames[name] = nil
        for from, to in pairs(renames) do
            if to == name then renames[from] = nil end
        end
    end
    return true
end

---------------------------------------------------------------------------
-- Import / export
---------------------------------------------------------------------------
local VALID_ACT = { hide = true, show = true, keep = true }

-- Reduces arbitrary decoded data to a valid profile table: unknown keys are
-- dropped, types must match the defaults, numbers are clamped, lists are
-- bounded. Returns the clean table and how many keys survived.
function ns.SanitizeProfile(tbl)
    local clean, n = {}, 0
    if type(tbl) ~= "table" then return clean, 0 end

    for k, dv in pairs(defaults) do
        local v = tbl[k]
        if v ~= nil and k ~= "hidden" then
            local ok = false
            if type(dv) == "table" then
                if type(v) == "table" then
                    if k == "instanceTypes" then
                        local t = {}
                        for sub in pairs(dv) do if type(v[sub]) == "boolean" then t[sub] = v[sub] end end
                        v, ok = t, true
                    elseif k == "cats" then
                        local t = {}
                        for _, c in ipairs(ns.CATEGORIES) do
                            local src = v[c]
                            if type(src) == "table" then
                                t[c] = {}
                                for _, f in ipairs({ "log", "alert", "active" }) do
                                    if type(src[f]) == "boolean" then t[c][f] = src[f] end
                                end
                            end
                        end
                        v, ok = t, true
                    elseif k == "keywords" or k == "mutedSenders" then
                        local t = {}
                        for i = 1, math.min(#v, 40) do
                            local w = v[i]
                            if type(w) == "string" then
                                w = ns.Trunc(w:gsub("^%s+", ""):gsub("%s+$", ""), 40)
                                if w ~= "" then t[#t + 1] = w end
                            end
                        end
                        v, ok = t, true
                    elseif k == "windows" then
                        local t = {}
                        for i = 1, ns.NumChatWindows() do
                            if v[i] == false then t[i] = false end
                        end
                        v, ok = t, true
                    elseif k == "rules" then
                        local t = {}
                        local cat = ns.RuleCatalog
                        for i = 1, math.min(#v, 20) do
                            local r = v[i]
                            if type(r) == "table" and type(r.cond) == "string"
                               and cat and cat.conditions[r.cond] and VALID_ACT[r.act] then
                                t[#t + 1] = {
                                    id    = tonumber(r.id) or i,
                                    on    = r.on ~= false,
                                    cond  = r.cond,
                                    neg   = r.neg == true,
                                    param = type(r.param) == "string" and ns.Trunc(r.param, 40) or nil,
                                    act   = r.act,
                                }
                            end
                        end
                        v, ok = t, true
                    end
                end
            elseif type(v) == type(dv) then
                ok = true
                local r = ns.RANGES[k]
                if r and type(v) == "number" then
                    if v ~= v then v = dv else v = ns.Clamp(v, r[1], r[2]) end
                end
                local enum = ns.ENUMS[k]
                if enum and not enum[v] then ok = false end
                if type(v) == "string" then v = v:sub(1, (k == "buttonIconCustom") and 120 or 40) end
            end
            if ok then clean[k] = v; n = n + 1 end
        end
    end
    return clean, n
end

function ns.ExportProfile(name)
    name = name or ns.ActiveProfileName()
    if name == ns.ActiveProfileName() then ns.SaveCurrentProfile() end
    local p = HideChatDB.profiles[name]
    if not p then return nil end
    local copy = ns.Copy(p)
    copy.hidden = nil
    return ns.EncodeExport(copy)
end

function ns.ImportProfile(str, targetName)
    local ok, data = ns.DecodeExport(str)
    if not ok then
        ns.Print(L[data] or data)
        return false
    end
    local clean, n = ns.SanitizeProfile(data)
    if n == 0 then
        ns.Print(L["Import data contains no valid settings."])
        return false
    end
    targetName = CleanName(targetName) or ("Imported " .. date("%H:%M"))
    HideChatDB.profiles[targetName] = clean
    -- complete the imported profile against the defaults
    for k, dv in pairs(defaults) do
        if clean[k] == nil then clean[k] = ns.Copy(dv)
        elseif type(dv) == "table" then FillDefaults(clean[k], dv) end
    end
    clean.hidden = false
    -- Importing over the profile that is in use: the settings are applied now.
    -- Otherwise the running settings would overwrite the import at logout.
    if targetName == ns.ActiveProfileName() then ns.LoadProfile(targetName, true) end
    ns.Print(string.format(L["Profile \"%s\" imported successfully."], targetName))
    return true
end

function ns.ResetAllSettings()
    if ns.isHidden and ns.ShowChat then ns.ShowChat(true, true) end
    for k, dv in pairs(defaults) do ns.SetQuiet(k, ns.Copy(dv)) end
    HideChatDB.specProfiles = {}
    HideChatDB.zoneMemory = {}
    if ns.InvalidateChatElements then ns.InvalidateChatElements() end
    ns.Fire("PROFILE_CHANGED", ns.ActiveProfileName())
    ns.CallModules("OnProfileChanged", ns.ActiveProfileName())
end

---------------------------------------------------------------------------
-- Presets  (partial settings applied on top of the active profile)
---------------------------------------------------------------------------
ns.PRESETS = {
    { key = "immersive", nameKey = "Immersive",
      descKey = "Hides in combat and in instances, returns on mouse-over.",
      values = { combat = true, combatRestore = true, instanceHide = true, opacity = 0,
                 mouseoverReveal = true, inactivityTimer = 15, fade = true, fadeDuration = 1.0 } },
    { key = "raider", nameKey = "Raider",
      descKey = "Quiet in raids and PvP, shows on ready-check, combat log stays.",
      values = { combat = true, combatRestore = true, instanceHide = true, raidAutoShow = true,
                 keepCombatLog = true, opacity = 0, mouseoverReveal = true, inactivityTimer = 0,
                 instanceTypes = { party = false, raid = true, pvp = true, arena = true, scenario = false } } },
    { key = "social", nameKey = "Social",
      descKey = "Never hides on its own and logs every conversation.",
      values = { combat = false, instanceHide = false, inactivityTimer = 0, mouseoverReveal = false,
                 hideCinematics = false, logEnabled = true, whisperPass = true, whisperNotify = true } },
    { key = "minimal", nameKey = "Minimal",
      descKey = "Keeps the chat faintly visible instead of hiding it.",
      values = { combat = false, instanceHide = false, inactivityTimer = 30, opacity = 0.25,
                 mouseoverReveal = true, mouseoverOpacity = 0.9, fade = true, fadeDuration = 0.6 } },
    { key = "streamer", nameKey = "Streamer",
      descKey = "Hides bubbles and the typing area, clean screenshots.",
      values = { hideChatBubbles = true, hideEditBox = true, screenshotHide = true, opacity = 0,
                 combat = true, instanceHide = true, whisperPass = false, whisperSound = false } },
}

ns.OnLocale(function()
    for _, p in ipairs(ns.PRESETS) do
        p.name, p.desc = L[p.nameKey], L[p.descKey]
    end
end)

function ns.FindPreset(key)
    key = tostring(key or ""):lower()
    for _, p in ipairs(ns.PRESETS) do
        if p.key == key or p.name:lower() == key then return p end
    end
end

local undoSnapshot
function ns.HasPresetUndo() return undoSnapshot ~= nil end

function ns.ApplyPreset(key)
    local preset = ns.FindPreset(key)
    if not preset then return false end
    undoSnapshot = { name = preset.name, values = {} }
    for k, v in pairs(preset.values) do
        if settingKeys[k] then
            undoSnapshot.values[k] = ns.Copy(HideChatDB[k])
            ns.Set(k, ns.Copy(v))
        end
    end
    -- Every preset is a set of automatic triggers: with "Show" or "Hide" chosen
    -- as the chat mode none of it would do anything.
    if ns.GetMode() ~= "auto" then
        undoSnapshot.values.chatMode = HideChatDB.chatMode
        ns.Set("chatMode", "auto")
    end
    if ns.InvalidateChatElements then ns.InvalidateChatElements() end
    ns.Fire("PRESET_APPLIED", preset.key)
    return true, preset
end

function ns.UndoPreset()
    if not undoSnapshot then return false end
    for k, v in pairs(undoSnapshot.values) do ns.Set(k, v) end
    undoSnapshot = nil
    if ns.InvalidateChatElements then ns.InvalidateChatElements() end
    ns.Fire("PRESET_APPLIED", nil)
    return true
end
