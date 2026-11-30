local addonName, ns = ...
local L = ns.L

---------------------------------------------------------------------------
-- Key binding labels (shown in the Key Bindings UI)
---------------------------------------------------------------------------
local function SetBindingNames()
    BINDING_HEADER_HIDECHAT          = "HideChat"
    BINDING_NAME_HIDECHAT_TOGGLE     = L["Toggle Chat Visibility"]
    BINDING_NAME_HIDECHAT_PEEK       = L["Hold to Peek"]
    BINDING_NAME_HIDECHAT_SCREENSHOT = L["Screenshot without chat"]
    BINDING_NAME_HIDECHAT_MODE       = L["Chat mode"]
    BINDING_NAME_HIDECHAT_LOG        = L["Open message log"]
    BINDING_NAME_HIDECHAT_CONFIG     = L["Open Settings"]
    BINDING_NAME_HIDECHAT_REPLY      = L["Quick reply"]

    BINDING_NAME_HIDECHAT_DND        = L["Do not disturb"]

end
ns.OnLocale(SetBindingNames)

function ns.ToggleDND()
    ns.Set("dnd", not HideChatDB.dnd)
    ns.Print(HideChatDB.dnd and L["Do not disturb is on."] or L["Do not disturb is off."])
end
function HideChat_CycleModeBinding() HideChat_CycleMode() end
function HideChat_ToggleDND()  ns.ToggleDND() end
function HideChat_OpenLog()    ns.ToggleLog() end
function HideChat_OpenConfig() ns.ToggleConfig() end
function HideChat_QuickReply() ns.QuickReply() end

---------------------------------------------------------------------------
-- Addon Compartment (Retail 10.1+ minimap addon menu)
---------------------------------------------------------------------------
function HideChat_OnAddonCompartmentClick(_, buttonName)
    if buttonName == "RightButton" then ns.ToggleConfig() else HideChat_Toggle() end
end

function HideChat_OnAddonCompartmentEnter(_, menuButton)
    local owner = menuButton
    if not owner or not owner.GetBottom then owner = _G["AddonCompartmentFrame"] end
    if not owner or not owner.GetBottom then return end
    GameTooltip:SetOwner(owner, "ANCHOR_RIGHT")
    GameTooltip:AddLine("HideChat", 0, 1, 0)
    GameTooltip:AddLine(" ")
    if ns.isHidden then
        GameTooltip:AddLine(L["Status: Hidden"], 0.9, 0.2, 0.2)
    else
        GameTooltip:AddLine(L["Status: Visible"], 0.2, 0.9, 0.2)
    end
    local n = ns.GetUnread()
    if n > 0 then GameTooltip:AddLine(string.format(L["%d unread"], n), 0.98, 0.75, 0.15) end
    GameTooltip:AddLine(" ")
    GameTooltip:AddLine(L["Left-click: Toggle chat"], 1, 1, 1)
    GameTooltip:AddLine(L["Right-click: Settings"], 1, 1, 1)
    GameTooltip:Show()
end

function HideChat_OnAddonCompartmentLeave() GameTooltip:Hide() end

---------------------------------------------------------------------------
-- LDB launcher - lets broker displays (Titan Panel, ChocolateBar, ...) show
-- HideChat. Purely opportunistic: no library is shipped, so this only
-- registers when another addon already loaded LibDataBroker.
---------------------------------------------------------------------------
local function InitBroker()
    if not LibStub then return end
    local ldb = LibStub("LibDataBroker-1.1", true)
    if not ldb then return end

    local obj = ldb:NewDataObject("HideChat", {
        type  = "launcher",
        icon  = "Interface\\Icons\\INV_Misc_Note_01",
        label = "HideChat",
        OnClick = function(_, button)
            if button == "RightButton" then ns.ToggleConfig()
            elseif IsShiftKeyDown() then ns.ToggleLog()
            else HideChat_Toggle() end
        end,
        OnTooltipShow = function(tt)
            if not tt or not tt.AddLine then return end
            tt:AddLine("HideChat")
            tt:AddLine(" ")
            if ns.isHidden then tt:AddLine(L["Status: Hidden"], 0.9, 0.2, 0.2)
            else tt:AddLine(L["Status: Visible"], 0.2, 0.9, 0.2) end
            local n = ns.GetUnread()
            if n > 0 then tt:AddLine(string.format(L["%d unread"], n), 0.98, 0.75, 0.15) end
            tt:AddLine(" ")
            tt:AddLine(L["Left-click: Toggle chat"], 1, 1, 1)
            tt:AddLine(L["Shift-click: Message log"], 1, 1, 1)
            tt:AddLine(L["Right-click: Settings"], 1, 1, 1)
        end,
    })
    if not obj then return end
    ns._broker = obj
    local function Sync()
        local n = ns.GetUnread()
        obj.text = (ns.isHidden and L["Hidden"] or L["Visible"]) .. (n > 0 and (" (" .. n .. ")") or "")
    end
    Sync()
    ns.RegisterCallback("Broker", "STATE_CHANGED", Sync)
    ns.RegisterCallback("Broker", "UNREAD_CHANGED", Sync)
end

---------------------------------------------------------------------------
-- Diagnostics
---------------------------------------------------------------------------
function ns.BuildReport()
    local out = {}
    local function add(s) out[#out + 1] = s end

    add("HideChat v" .. ns.version .. "  (API " .. ns.API_VERSION .. ", db " .. tostring(HideChatDB.dbVersion) .. ")")
    add("Client: " .. ns.clientLabel .. "  build " .. tostring(ns.clientBuild))
    add("State: " .. (ns.isHidden and "HIDDEN" or "VISIBLE") .. "   Mode: " .. (ns.UseAlphaMethod() and "alpha" or "reparent"))
    local reasons = ns.HideReasonList()
    local locks = {}
    for k in pairs(ns._locks) do locks[#locks + 1] = k end
    table.sort(locks)
    add("Hide reasons: " .. (reasons ~= "" and reasons or "none") .. "   Locks: " .. (#locks > 0 and table.concat(locks, ", ") or "none"))
    add("Flags: fading=" .. tostring(ns._fading or false) .. " mouseover=" .. tostring(ns.mouseoverActive)
        .. " peek=" .. tostring(ns._peekActive) .. " whisper=" .. tostring(ns._hasWhisper or false))

    local unsupported = {}
    for _, c in ipairs({ "cinematic", "petBattle", "vehicle", "encounter", "readyCheck", "scenario", "specSwap" }) do
        if ns.caps[c] == false then unsupported[#unsupported + 1] = c end
    end
    if #unsupported > 0 then add("Unsupported here: " .. table.concat(unsupported, ", ")) end

    local addons = ns.DetectChatAddons()
    add("Chat addons: " .. (#addons > 0 and table.concat(addons, ", ") or "none"))

    local names = ns.GetProfileNames()
    add("Profile: " .. ns.ActiveProfileName() .. "  (" .. #names .. " total: " .. table.concat(names, ", ") .. ")")
    for spec, pName in pairs(HideChatDB.specProfiles) do add("  spec " .. spec .. " -> " .. pName) end

    local elements = ns.GetChatElements()
    add("Managed frames: " .. #elements)
    for i, el in ipairs(elements) do
        local nm = el.GetName and el:GetName() or "?"
        local parent = el.GetParent and el:GetParent()
        local pn = parent and parent.GetName and parent:GetName()
        add(string.format("  %d. %s (a=%.2f shown=%s visible=%s parent=%s)", i, tostring(nm), el:GetAlpha(),
            tostring(el:IsShown()), tostring(el:IsVisible()), tostring(pn or "?")))
    end
    -- What a chat replacement exposes (for bug reports about those addons).
    local present = {}
    for _, name in ipairs({ "ChattynatorHyperlinkHandler", "ChattynatorCopyChatDialog", "ElvUI",
                            "GlassFrame", "LeftChatPanel", "RightChatPanel" }) do
        if _G[name] then present[#present + 1] = name end
    end
    add("Chat addon frames: " .. (#present > 0 and table.concat(present, ", ") or "none")
        .. "   Windows: " .. ns.NumChatWindows())

    add("Rules: " .. #HideChatDB.rules)
    for _, r in ipairs(HideChatDB.rules) do
        add("  #" .. r.id .. " " .. (r.on and "on " or "off") .. (ns.RuleActive(r.id) and " ACTIVE " or " idle   ") .. ns.DescribeRule(r))
    end

    if ns.IsDND() then add("Do not disturb: ON" .. (HideChatDB.dnd and "" or " (quiet hours " .. HideChatDB.dndSchedule .. ")")) end
    add("Log: " .. ns.LogCount() .. " entries, " .. ns.GetUnread() .. " unread")
    local s = ns.GetStats()
    if s then
        add(string.format("Stats (session): hides=%d hiddenFor=%s missed=%d", s.session.hides, ns.FormatDuration(s.session.seconds), s.session.missed))
        add(string.format("Stats (total):   hides=%d hiddenFor=%s missed=%d", s.total.hides, ns.FormatDuration(s.total.seconds), s.total.missed))
    end

    local changed = {}
    for _, k in ipairs(ns.SortedKeys(ns.defaults)) do
        if not ns.IsDefault(k) then
            local v = HideChatDB[k]
            changed[#changed + 1] = k .. "=" .. (type(v) == "table" and ("<table:" .. ns.Count(v) .. ">") or tostring(v))
        end
    end
    add("Changed settings: " .. (#changed > 0 and table.concat(changed, ", ") or "none"))

    if #ns.errors > 0 then
        add("Errors (" .. #ns.errors .. "):")
        for i = math.max(1, #ns.errors - 4), #ns.errors do
            add("  " .. ns.errors[i].where .. ": " .. ns.errors[i].err)
        end
    end

    local seen = {}
    for ev, n in pairs(ns.eventCount) do seen[#seen + 1] = { ev, n } end
    table.sort(seen, function(a, b) return a[2] > b[2] end)
    local top = {}
    for i = 1, math.min(6, #seen) do top[#top + 1] = seen[i][1] .. "=" .. seen[i][2] end
    if #top > 0 then add("Busiest events: " .. table.concat(top, ", ")) end
    return table.concat(out, "\n")
end

function ns.PrintDebug()
    print("|c" .. ns.accentHex .. "--- HideChat Debug ---|r")
    for line in (ns.BuildReport() .. "\n"):gmatch("(.-)\n") do print(line) end
    print("|c" .. ns.accentHex .. "--- End Debug ---|r")
end

---------------------------------------------------------------------------
-- Slash commands
---------------------------------------------------------------------------
local commands, commandOrder = {}, {}

local function Register(names, usage, help, fn)
    local entry = { usage = usage, help = help, fn = fn }
    for _, n in ipairs(names) do commands[n] = entry end
    commandOrder[#commandOrder + 1] = entry
end

function ns.CommandList()
    local out = {}
    for _, c in ipairs(commandOrder) do out[#out + 1] = { usage = c.usage, help = L[c.help] } end
    return out
end

Register({ "show", "on" }, "/hc show", "force state", function() ns.SetMode("show") end)
Register({ "hide", "off" }, "/hc hide", "force state", function() ns.SetMode("hide") end)
Register({ "config", "options", "settings" }, "/hc config [page]", "this panel", function(rest)
    ns.ToggleConfig(rest ~= "" and rest:lower() or nil)
end)
Register({ "auto" }, "/hc auto", "Automatic", function() ns.SetMode("auto") end)
Register({ "mode" }, "/hc mode [show | hide | auto]", "Chat mode", function(rest)
    rest = rest:lower()
    if rest == "show" or rest == "hide" or rest == "auto" then ns.SetMode(rest)
    else ns.Print(L["Chat mode"] .. ": " .. ns.GetMode()) end
end)
Register({ "lang", "language" }, "/hc lang [code | auto]", "language", function(rest)
    rest = rest:gsub("%s+", "")
    if rest == "" then
        local codes = {}
        for _, e in ipairs(ns.LANGUAGES) do codes[#codes + 1] = e[1] end
        ns.Print(L["Interface language"] .. ": " .. ns.GetLanguageSetting() .. "  (" .. table.concat(codes, ", ") .. ", auto)")
    else
        local want = rest:lower()
        for _, e in ipairs(ns.LANGUAGES) do if e[1]:lower() == want then want = e[1] end end
        ns.SetLanguage(want == "auto" and "auto" or want)
    end
end)
Register({ "log" }, "/hc log", "message log", function() ns.ToggleLog() end)
Register({ "dnd" }, "/hc dnd", "do not disturb", function() ns.ToggleDND() end)
Register({ "status" }, "/hc status", "diagnostics", function()
    ns.Print("v" .. ns.version)
    print("  " .. L["Profile:"] .. " " .. ns.ActiveProfileName())
    print("  " .. L["Chat:"] .. " " .. (ns.isHidden and ("|cFFFF4444" .. L["hidden"] .. "|r") or ("|cFF44FF44" .. L["visible"] .. "|r")))
    local labels = ns.ActiveReasonLabels()
    if #labels > 0 then print("  " .. L["Hidden by:"] .. " " .. table.concat(labels, ", ")) end
    print("  " .. L["Mode:"] .. " " .. (ns.UseAlphaMethod() and "alpha" or "reparent"))
    print("  " .. L["Fade:"] .. " " .. (HideChatDB.fade and string.format("%.1fs", HideChatDB.fadeDuration) or L["off"]))
    print("  " .. L["Opacity:"] .. " " .. math.floor((HideChatDB.opacity or 0) * 100) .. "%")
    if HideChatDB.inactivityTimer > 0 then print("  " .. L["Inactivity:"] .. " " .. HideChatDB.inactivityTimer .. "s") end
    if #HideChatDB.rules > 0 then print("  " .. string.format(L["%d rules defined"], #HideChatDB.rules)) end
    if ns.GetUnread() > 0 then print("  " .. string.format(L["%d unread"], ns.GetUnread())) end
    local addons = ns.DetectChatAddons()
    if #addons > 0 then print("  " .. L["Chat addons:"] .. " " .. table.concat(addons, ", ")) end
end)
Register({ "debug" }, "/hc debug", "detailed debug output", function() ns.PrintDebug() end)
Register({ "reasons" }, "/hc reasons", "hide reasons", function()
    local labels = ns.ActiveReasonLabels()
    ns.Print(L["Hidden by:"] .. " " .. (#labels > 0 and table.concat(labels, ", ") or "-"))
end)
Register({ "rules" }, "/hc rules", "list rules", function()
    if #HideChatDB.rules == 0 then ns.Print(L["No rules yet - add one below or start from a template."]); return end
    for _, r in ipairs(HideChatDB.rules) do
        print(string.format("  #%d %s %s %s", r.id, r.on and "[on]" or "[off]", ns.RuleActive(r.id) and "*" or " ", ns.DescribeRule(r)))
    end
end)
Register({ "stats" }, "/hc stats", "statistics", function()
    local s = ns.GetStats()
    if not s then return end
    ns.Print(string.format("%s: %d / %s / %d %s", L["This session"], s.session.hides, ns.FormatDuration(s.session.seconds), s.session.missed, L["Messages missed"]))
    ns.Print(string.format("%s: %d / %s / %d %s", L["All time"], s.total.hides, ns.FormatDuration(s.total.seconds), s.total.missed, L["Messages missed"]))
end)
Register({ "preset" }, "/hc preset [name | undo]", "apply a preset", function(rest)
    rest = rest:lower()
    if rest == "undo" then
        if ns.UndoPreset() then ns.Print(L["Preset undone."]) end
    elseif rest == "" then
        local names = {}
        for _, p in ipairs(ns.PRESETS) do names[#names + 1] = p.key end
        ns.Print(L["Presets"] .. ": " .. table.concat(names, ", "))
    else
        local ok, preset = ns.ApplyPreset(rest)
        if ok then ns.Print(string.format(L["Preset \"%s\" applied."], preset.name))
        else ns.Print(L["Unknown command - use /hc config for the settings."]) end
    end
end)
Register({ "export" }, "/hc export [profile]", "profiles", function(rest)
    ns.ShowExportDialog(rest ~= "" and rest or nil)
end)
Register({ "import" }, "/hc import <string>", "profiles", function(rest)
    if rest ~= "" then ns.ImportProfile(rest) else ns.ShowImportDialog() end
end)
Register({ "reset" }, "/hc reset", "restore defaults", function()
    ns.ResetAllSettings()
    ns.Print(L["Settings reset to defaults."])
end)
Register({ "help", "?" }, "/hc help", "list commands", function()
    ns.Print("v" .. ns.version .. "  -  /hc")
    for _, c in ipairs(ns.CommandList()) do print("  |c" .. ns.accentHex .. c.usage .. "|r  " .. c.help) end
end)

SLASH_HIDECHAT1 = "/hidechat"
SLASH_HIDECHAT2 = "/hc"
SlashCmdList["HIDECHAT"] = function(msg)
    local raw = strtrim(msg or "")       -- case is kept for import strings / profile names
    if raw == "" then HideChat_Toggle(); return end
    local word, rest = raw:match("^(%S+)%s*(.-)$")
    local cmd = commands[word:lower()]
    if cmd then
        cmd.fn(rest or "")
    else
        ns.Print(L["Unknown command - use /hc config for the settings."])
    end
end

---------------------------------------------------------------------------
-- Public API  (HideChatAPI) for other addons and WeakAuras
---------------------------------------------------------------------------
local PUBLIC_CALLBACKS = {
    STATE_CHANGED = true, REASONS_CHANGED = true, UNREAD_CHANGED = true, PROFILE_CHANGED = true,
}

HideChatAPI = {
    version     = ns.version,
    apiVersion  = ns.API_VERSION,
    Toggle      = function() HideChat_Toggle() end,
    Show        = function() ns.SetMode("show") end,
    Hide        = function() ns.SetMode("hide") end,
    SetMode     = function(m) ns.SetMode(m) end,
    GetMode     = function() return ns.GetMode() end,
    IsHidden    = function() return ns.isHidden and true or false end,
    -- Reasons / locks are namespaced so an addon can never release ours.
    HideFor     = function(reason) ns.HideFor("ext:" .. tostring(reason)) end,
    ShowFor     = function(reason) ns.ShowFor("ext:" .. tostring(reason)) end,
    KeepVisible = function(reason) ns.AddLock("ext:" .. tostring(reason)) end,
    ReleaseVisible = function(reason) ns.ReleaseLock("ext:" .. tostring(reason)) end,
    GetUnread   = function() return ns.GetUnread() end,
    OpenLog     = function() ns.OpenLog() end,
    OpenSettings = function(page) ns.OpenConfig(page) end,
    GetProfile  = function() return ns.ActiveProfileName() end,
    ApplyPreset = function(key) return ns.ApplyPreset(key) end,
    RegisterCallback = function(owner, name, fn)
        if not PUBLIC_CALLBACKS[name] or type(fn) ~= "function" then return false end
        ns.RegisterCallback("ext:" .. tostring(owner), name, fn)
        return true
    end,
    UnregisterCallback = function(owner, name)
        ns.UnregisterCallback("ext:" .. tostring(owner), name)
    end,
}

---------------------------------------------------------------------------
-- Bootstrap
---------------------------------------------------------------------------
ns.RegisterEvent("core", "PLAYER_LOGIN", function()
    ns.InitDB()
    ns.ApplySavedLanguage()
    ns.UI.SetAccent(HideChatDB.accentColor or "teal")

    -- Undo any bubble suppression left over from the previous session before
    -- deciding the new state; hiding again re-saves it.
    ns.RestoreChatBubbles()

    ns.CallModules("OnInitialize")
    ns.CallModules("OnEnable")

    ns.PrimeMode()
    C_Timer.After(0.5, function()
        -- Putting the chat back the way it was at logout is not a new hide:
        -- the statistics must not count it.
        ns._restoringLogin = true
        if ns.GetMode() == "auto" then
            if HideChatDB.hidden then ns.HideChat(true) end
        else
            ns.ApplyMode(true)
        end
        ns._restoringLogin = false
    end)

    ns.SafeCall("InitButtons", ns.InitButtons)
    ns.SafeCall("InitOptionsPanel", ns.InitOptionsPanel)
    ns.SafeCall("InitBroker", InitBroker)
    ns.Fire("READY")
end)
