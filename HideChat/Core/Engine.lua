local addonName, ns = ...
local L = ns.L

---------------------------------------------------------------------------
-- Engine: the part that actually hides and shows the chat.
--
-- Two methods (reparent / alpha), fading, hover and peek reveals, and the
-- reason bookkeeping that decides *when* the chat may come back.
---------------------------------------------------------------------------
ns.isHidden        = false
ns.mouseoverActive = false
ns._enterShowed    = false
ns._peekActive     = false

---------------------------------------------------------------------------
-- Automatic hiding is reason-based.
--
-- Several triggers can overlap (combat during a cinematic, a dungeon entered
-- while the inactivity timer already hid the chat, ...). Every trigger adds a
-- reason, the chat stays hidden while any reason is present and only returns
-- once the last one is released.
--
-- Visibility locks are the opposite: while a lock is held, automatic hiding
-- is postponed (reasons keep being tracked, so the chat hides again when the
-- last lock is released and a reason still holds).
---------------------------------------------------------------------------
ns._hideReasons = {}
ns._locks       = {}

function ns.HideFor(reason)
    local isNew = not ns._hideReasons[reason]
    ns._hideReasons[reason] = true
    if isNew then ns.Fire("REASONS_CHANGED", reason, true) end
    if not ns.isHidden and not next(ns._locks) then ns.HideChat(true) end
end

-- Drop a reason without revealing the chat (the matching "restore afterwards"
-- option is switched off).
function ns.ClearHideReason(reason)
    if ns._hideReasons[reason] then
        ns._hideReasons[reason] = nil
        ns.Fire("REASONS_CHANGED", reason, false)
    end
end

-- Release a reason; reveal only when nothing else still wants it hidden.
function ns.ShowFor(reason)
    if not ns._hideReasons[reason] then return end
    ns._hideReasons[reason] = nil
    ns.Fire("REASONS_CHANGED", reason, false)
    if next(ns._hideReasons) then return end
    if ns.WantsHidden() then ns.ShowChat(true) end
end

function ns.ClearHideReasons()
    local keep = ns._hideReasons.alwayshidden and ns.GetMode() == "hide"
    if next(ns._hideReasons) then
        ns._hideReasons = keep and { alwayshidden = true } or {}
        ns.Fire("REASONS_CHANGED")
    end
end

function ns.IsOnlyHideReason(reason)
    if not ns._hideReasons[reason] then return false end
    for k in pairs(ns._hideReasons) do
        if k ~= reason then return false end
    end
    return true
end

function ns.HasHideReasonOtherThan(reason, also)
    for k in pairs(ns._hideReasons) do
        if k ~= reason and k ~= also then return true end
    end
    return false
end

function ns.HideReasonList()
    local t = {}
    for k in pairs(ns._hideReasons) do t[#t + 1] = k end
    table.sort(t)
    return table.concat(t, ", ")
end

function ns.AddLock(name)
    if ns._locks[name] then return end
    ns._locks[name] = true
    ns.Fire("REASONS_CHANGED", "lock:" .. name, true)
    if ns.WantsHidden() and next(ns._hideReasons) and ns.GetMode() ~= "hide" then
        -- Automatically hidden: bring it back, but remember what still holds.
        local saved = ns._hideReasons
        ns.ShowChat(true)
        ns._hideReasons = saved
    end
end

function ns.ReleaseLock(name)
    if not ns._locks[name] then return end
    ns._locks[name] = nil
    ns.Fire("REASONS_CHANGED", "lock:" .. name, false)
    if not next(ns._locks) and not ns.isHidden and next(ns._hideReasons) then
        ns.HideChat(true)
    end
end

function ns.HasLock() return next(ns._locks) ~= nil end

---------------------------------------------------------------------------
-- Shared frame state
---------------------------------------------------------------------------
-- Invisible anchor - anything parented here is invisible & non-interactive
local anchor = CreateFrame("Frame", "HideChatAnchor", UIParent)
anchor:Hide()

local savedParents  = {}
local savedShown    = {}
local alphaBackup   = {}
local suppressAlpha = false
local activeFade    = nil
local hidePending   = false   -- a hide fade is running, the chat is not parked yet
local hiddenAlpha   = nil     -- which method hid the chat: true = alpha, false = reparent

---------------------------------------------------------------------------
-- Third-party chat addon detection
---------------------------------------------------------------------------
-- Chattynator (https://github.com/TheMouseNest/Chattynator) only exposes two
-- named global frames: ChattynatorHyperlinkHandler (parent of the entire
-- anonymous chat frame pool, per Core/Initialize.lua) and
-- ChattynatorCopyChatDialog. Because WoW frame alpha is multiplicative and
-- Hide()/SetParent() cascade to children, toggling just the HyperlinkHandler
-- is sufficient to hide the whole chat UI — no _G prefix scan needed.
local THIRD_PARTY_ROOTS = {
    "ChattynatorHyperlinkHandler", "ChattynatorCopyChatDialog",
    "ElvUI", "GlassFrame",
    "LeftChatPanel", "RightChatPanel",
    "LeftChatToggleButton", "RightChatToggleButton",
    "LeftChatDataPanel", "RightChatDataPanel",
}

-- Which of those frames exist right now, as a string that changes when one
-- appears. knownSignature is what the hide pass last saw.
local knownSignature
local function ThirdPartySignature()
    local s = ""
    for _, name in ipairs(THIRD_PARTY_ROOTS) do s = s .. (_G[name] and "1" or "0") end
    -- Blizzard adds a ChatFrame whenever a temporary window is opened (whisper
    -- tab, pet battle log, ...): the number of windows belongs to it as well.
    return s .. "#" .. ns.NumChatWindows()
end

local function GetThirdPartyFrames()
    local frames = {}

    -- Chattynator
    for _, name in ipairs({
        "ChattynatorHyperlinkHandler",   -- root of chat frame pool
        "ChattynatorCopyChatDialog",     -- separate popup dialog
    }) do
        local f = _G[name]
        if f then frames[#frames + 1] = f end
    end

    -- ElvUI chat panels
    if _G["ElvUI"] then
        for _, name in ipairs({
            "LeftChatPanel", "RightChatPanel",
            "LeftChatToggleButton", "RightChatToggleButton",
            "LeftChatDataPanel", "RightChatDataPanel",
        }) do
            local f = _G[name]
            if f then frames[#frames + 1] = f end
        end
    end

    -- Glass (modern chat overlay)
    if _G["GlassFrame"] then
        frames[#frames + 1] = _G["GlassFrame"]
    end

    return frames
end

---------------------------------------------------------------------------
-- Collect all chat UI elements
---------------------------------------------------------------------------
-- The element list only changes when a setting alters its composition or when
-- another chat addon loads, so it is cached instead of rebuilt on every hide,
-- show, mouse-over and peek.
local elementCache, elementCacheKey

function ns.InvalidateChatElements()
    elementCache, elementCacheKey = nil, nil
end

function ns.GetChatElements()
    local key = (HideChatDB.keepCombatLog and "1" or "0")
             .. (HideChatDB.hideEditBox  and "1" or "0")
    for i = 1, ns.NumChatWindows() do
        key = key .. (ns.IsWindowManaged(i) and "1" or "0")
    end
    -- Another chat addon can create its frames long after ADDON_LOADED (often
    -- on PLAYER_LOGIN). Which of them exist is part of the key, otherwise a
    -- list cached too early would miss them for the rest of the session.
    for _, name in ipairs(THIRD_PARTY_ROOTS) do
        key = key .. (_G[name] and "1" or "0")
    end
    if elementCache and elementCacheKey == key then
        return elementCache
    end

    local elements = {}

    for i = 1, ns.NumChatWindows() do
        local cf = _G["ChatFrame" .. i]
        if cf and ns.IsWindowManaged(i) then
            -- Skip combat log if keepCombatLog is on
            local isCombatLog = (COMBATLOG and cf == COMBATLOG)
                             or (not COMBATLOG and i == 2 and IsCombatLog and IsCombatLog(cf))
            if not (HideChatDB.keepCombatLog and isCombatLog) then
                elements[#elements + 1] = cf
            end
        end
    end

    -- The tab bar belongs to the dock; it follows window 1.
    if GeneralDockManager and ns.IsWindowManaged(1) then
        elements[#elements + 1] = GeneralDockManager
    end

    for _, name in ipairs({
        "ChatFrameMenuButton",
        "ChatFrameChannelButton",
        "QuickJoinToastButton",
        "ChatFrameToggleVoiceDeafenButton",
        "ChatFrameToggleVoiceMuteButton",
    }) do
        local f = _G[name]
        if f then elements[#elements + 1] = f end
    end

    -- Edit boxes (typing area at the bottom)
    if HideChatDB.hideEditBox then
        for i = 1, ns.NumChatWindows() do
            local eb = _G["ChatFrame" .. i .. "EditBox"]
            if eb and ns.IsWindowManaged(i) then elements[#elements + 1] = eb end
        end
    end

    for _, f in ipairs(GetThirdPartyFrames()) do
        elements[#elements + 1] = f
    end

    elementCache, elementCacheKey = elements, key
    return elements
end

---------------------------------------------------------------------------
-- Helper: set alpha on all chat elements (used by mouseover / features)
---------------------------------------------------------------------------
function ns.SetElementsAlpha(alpha, enableMouse)
    suppressAlpha = true
    for _, el in ipairs(ns.GetChatElements()) do
        el:SetAlpha(alpha)
        if enableMouse ~= nil then
            el:EnableMouse(enableMouse)
        end
    end
    suppressAlpha = false
end

---------------------------------------------------------------------------
-- Cancel any running fade
---------------------------------------------------------------------------
local function CancelFade()
    ns._fading = false
    hidePending = false
    if activeFade then
        activeFade:Cancel()
        activeFade = nil
    end
end

---------------------------------------------------------------------------
-- METHOD A - Reparent (default, most robust)
---------------------------------------------------------------------------
-- Since 12.1.0 SetParent raises an error if the object would implicitly gain
-- Forbidden Aspects it does not already have. A single bad frame (usually one
-- injected by another addon) must never abort the whole hide/show pass and
-- leave the chat half-processed, so every reparent is guarded.
local function SafeSetParent(el, parent)
    return pcall(el.SetParent, el, parent)
end
ns.SafeSetParent = SafeSetParent

local function ReparentHide()
    for _, el in ipairs(ns.GetChatElements()) do
        if not savedParents[el] then
            savedParents[el] = el:GetParent()
            savedShown[el]   = el:IsShown()
        end
        SafeSetParent(el, anchor)
    end
end

local function ReparentShow()
    -- Was the Blizzard chat on screen before it was hidden? With a chat
    -- replacement (Chattynator, ...) every ChatFrame is closed for good, and
    -- selecting a dock tab below would bring one back on top of the other chat.
    -- (Any window counts: with another tab selected ChatFrame1 itself is closed.)
    local blizzardChatShown = false
    for i = 1, ns.NumChatWindows() do
        local cf = _G["ChatFrame" .. i]
        if cf and savedShown[cf] then blizzardChatShown = true; break end
    end
    for el, parent in pairs(savedParents) do
        SafeSetParent(el, parent)
        if savedShown[el] then el:Show() end
    end
    savedParents = {}
    savedShown   = {}
    -- Refresh the tab bar. Re-select the tab that is open (not always the
    -- General one - otherwise every hide/show would throw the player off the
    -- Trade or whisper tab they were reading).
    -- FCF_SelectDockFrame can call protected functions; defer if in combat.
    local function SelectTab()
        if not FCF_SelectDockFrame then return end
        local tab = ChatFrame1
        if FCFDock_GetSelectedWindow and GENERAL_CHAT_DOCK then
            local ok, sel = pcall(FCFDock_GetSelectedWindow, GENERAL_CHAT_DOCK)
            if ok and sel then tab = sel end
        end
        if tab then pcall(FCF_SelectDockFrame, tab) end
    end
    if FCF_SelectDockFrame and ChatFrame1 and blizzardChatShown then
        if InCombatLockdown() then
            local ticker
            ticker = C_Timer.NewTicker(0.5, function()
                if not InCombatLockdown() then
                    ticker:Cancel()
                    SelectTab()
                end
            end)
        else
            SelectTab()
        end
    end
end

---------------------------------------------------------------------------
-- METHOD B - Alpha mode (compat with chat addons / opacity > 0)
---------------------------------------------------------------------------
-- Guards our alpha against chat addons that drive SetAlpha themselves
-- (Prat, ElvUI). Installed once per element and kept for the session.
local function InstallAlphaGuard(el)
    if el._hc_hooked then return end
    hooksecurefunc(el, "SetAlpha", function(self, a)
        if suppressAlpha then return end

        -- While a fade runs our animated value has to win. Without this the
        -- other addon overwrites every step, the animation is never seen and
        -- the chat appears to pop between visible and hidden.
        if ns._fading then
            suppressAlpha = true
            self:SetAlpha(ns._fadeAlpha or a)
            suppressAlpha = false
            return
        end

        if ns.isHidden and not ns.mouseoverActive then
            local t = HideChatDB.opacity or 0
            if HideChatDB.alphaMode or t > 0 then
                if alphaBackup[self] then alphaBackup[self].alpha = a end
                if InCombatLockdown() then
                    -- Defer to next frame to break the taint chain
                    C_Timer.After(0, function()
                        if ns.isHidden and not suppressAlpha and not ns.mouseoverActive then
                            suppressAlpha = true
                            self:SetAlpha(t)
                            suppressAlpha = false
                        end
                    end)
                else
                    suppressAlpha = true
                    self:SetAlpha(t)
                    suppressAlpha = false
                end
            end
        end
    end)
    el._hc_hooked = true
end

local function AlphaHide()
    local tgt = HideChatDB.opacity or 0
    for _, el in ipairs(ns.GetChatElements()) do
        if not alphaBackup[el] then
            alphaBackup[el] = { alpha = el:GetAlpha(), mouse = el:IsMouseEnabled() }
        end
        InstallAlphaGuard(el)
        suppressAlpha = true
        el:SetAlpha(tgt)
        suppressAlpha = false
        if tgt == 0 then
            el:EnableMouse(false)
        end
    end
end

local function AlphaShow()
    for el, info in pairs(alphaBackup) do
        suppressAlpha = true
        el:SetAlpha(info.alpha or 1)
        suppressAlpha = false
        el:EnableMouse(info.mouse ~= false)
    end
    alphaBackup = {}
end

-- Determine which method to use based on current settings
local function UseAlphaMethod()
    return HideChatDB.alphaMode or (HideChatDB.opacity or 0) > 0
end

---------------------------------------------------------------------------
-- Fade helper (with easing support)
---------------------------------------------------------------------------
local function Fade(from, to, duration, onDone)
    CancelFade()
    local elements = ns.GetChatElements()

    -- Guard the elements before the first step, so an addon that drives alpha
    -- itself cannot overwrite the animation. AlphaHide would install these too,
    -- but it only runs once the fade has already finished.
    for _, el in ipairs(elements) do InstallAlphaGuard(el) end

    local elapsed = 0
    ns._fading    = true
    ns._fadeAlpha = from

    -- Apply the starting value at once. Otherwise the first step lands a frame
    -- later and the chat flashes at full alpha before fading in.
    suppressAlpha = true
    for _, el in ipairs(elements) do el:SetAlpha(from) end
    suppressAlpha = false

    activeFade = C_Timer.NewTicker(ns.FADE_TICK, function()
        elapsed = elapsed + ns.FADE_TICK
        local p = math.min(elapsed / duration, 1)
        -- Apply easing
        p = ns.EaseInOutSine(p)
        local a = from + (to - from) * p
        ns._fadeAlpha = a
        suppressAlpha = true
        for _, el in ipairs(elements) do el:SetAlpha(a) end
        suppressAlpha = false
        if elapsed >= duration then
            CancelFade()          -- also clears ns._fading
            if onDone then onDone() end
        end
    end)
end

---------------------------------------------------------------------------
-- Scroll chat frames to bottom on unhide
---------------------------------------------------------------------------
local function ScrollChatToRecent()
    if not HideChatDB.scrollToRecent then return end
    for i = 1, ns.NumChatWindows() do
        local cf = _G["ChatFrame" .. i]
        if cf and cf:IsShown() and cf.ScrollToBottom then
            cf:ScrollToBottom()
        end
    end
end

---------------------------------------------------------------------------
-- Mouseover helpers (called from Features.lua)
---------------------------------------------------------------------------
function ns.MouseoverShow()
    ns.mouseoverActive = true
    local target   = HideChatDB.mouseoverOpacity or 0.7
    local dur      = HideChatDB.mouseoverFadeDuration or 0
    local reparent = not UseAlphaMethod()

    if reparent then
        -- Bring the frames back before fading: nothing can animate while they
        -- hang off the hidden anchor.
        -- Only what was visible before: showing the unused chat windows would
        -- open empty tabs.
        for el, parent in pairs(savedParents) do
            SafeSetParent(el, parent)
            if savedShown[el] then el:Show() end
        end
    end

    if dur > 0 then
        -- Start from however visible the chat currently looks.
        local from = reparent and 0 or (HideChatDB.opacity or 0)
        suppressAlpha = true
        for _, el in ipairs(ns.GetChatElements()) do
            pcall(el.EnableMouse, el, true)
        end
        suppressAlpha = false
        Fade(from, target, dur)
    else
        ns.SetElementsAlpha(target, true)
    end
end

function ns.MouseoverHide()
    ns.mouseoverActive = false
    local tgt      = HideChatDB.opacity or 0
    local dur      = HideChatDB.mouseoverFadeDuration or 0
    local reparent = not UseAlphaMethod()

    -- Runs once the chat has faded out (or immediately when fading is off).
    local function finish()
        if reparent then
            for el, _ in pairs(savedParents) do
                SafeSetParent(el, anchor)
                -- The frames are off-screen now, so reset their alpha. Without
                -- this a later unhide without fading would stay dimmed at the
                -- mouse-over value.
                suppressAlpha = true
                el:SetAlpha(1)
                suppressAlpha = false
            end
        else
            ns.SetElementsAlpha(tgt, tgt > 0)
        end
    end

    if dur > 0 then
        local from = HideChatDB.mouseoverOpacity or 0.7
        Fade(from, reparent and 0 or tgt, dur, finish)
    else
        finish()
    end
end

---------------------------------------------------------------------------
-- Chat bubbles (CVar based - the bubbles are not frames we can reparent)
---------------------------------------------------------------------------
-- The backup lives in the saved variables, not in a local: CVars survive a
-- reload, so a reload while the chat is hidden would otherwise leave the
-- bubbles switched off for good.
local function HideChatBubbles()
    if not HideChatDB.hideChatBubbles then return end
    if HideChatDB._bubbleBackup then return end
    local backup = {}
    for _, cv in ipairs({ "chatBubbles", "chatBubblesParty" }) do
        local ok, val = pcall(GetCVar, cv)
        if ok and val then
            backup[cv] = val
            pcall(SetCVar, cv, "0")
        end
    end
    if next(backup) then HideChatDB._bubbleBackup = backup end
end

local function RestoreChatBubbles()
    local backup = HideChatDB._bubbleBackup
    if not backup then return end
    for cv, val in pairs(backup) do
        pcall(SetCVar, cv, val)
    end
    HideChatDB._bubbleBackup = nil
end
ns.RestoreChatBubbles = RestoreChatBubbles

---------------------------------------------------------------------------
-- Public hide / show API
---------------------------------------------------------------------------
function ns.HideChat(silent, instant)
    if ns.isHidden or hidePending then return end
    CancelFade()
    local restored = ns._restoringLogin   -- the login restore, see Core.lua

    local tgt = HideChatDB.opacity or 0

    -- Pre-save alpha state BEFORE fade starts so backup captures
    -- the original alpha (1), not the post-fade value (0).
    if UseAlphaMethod() then
        for _, el in ipairs(ns.GetChatElements()) do
            if not alphaBackup[el] then
                alphaBackup[el] = { alpha = el:GetAlpha(), mouse = el:IsMouseEnabled() }
            end
        end
    end

    local function commit()
        hidePending = false
        hiddenAlpha = UseAlphaMethod() and true or false
        if hiddenAlpha then AlphaHide() else ReparentHide() end
        knownSignature = ThirdPartySignature()
        ns.isHidden = true
        ns.SetQuiet("hidden", true)
        HideChatBubbles()
        if not silent and ns.Notify then ns.Notify("hidden", L["Chat hidden"]) end
        ns.Fire("STATE_CHANGED", true, restored)
    end

    if not instant and HideChatDB.fade and HideChatDB.fadeDuration > 0 then
        Fade(1, tgt, HideChatDB.fadeDuration, commit)
        hidePending = true      -- after Fade(): it starts by cancelling any running fade
    else
        commit()
    end
end

function ns.ShowChat(silent, instant)
    if not ns.isHidden then
        if hidePending then
            -- The chat is still fading out: take it back instead of letting the
            -- fade finish and park it (a short combat would otherwise end with
            -- the chat hidden).
            local from = ns._fadeAlpha or 1
            CancelFade()
            ns.mouseoverActive, ns._peekActive = false, false
            ns.ClearHideReasons()
            local function restore()
                suppressAlpha = true
                for el, info in pairs(alphaBackup) do el:SetAlpha(info.alpha or 1) end
                for _, el in ipairs(ns.GetChatElements()) do
                    if not alphaBackup[el] then el:SetAlpha(1) end
                end
                suppressAlpha = false
                alphaBackup = {}
            end
            if not instant and HideChatDB.fade and HideChatDB.fadeDuration > 0 and from < 1 then
                Fade(from, 1, HideChatDB.fadeDuration, restore)
            else
                restore()
            end
        end
        return
    end
    CancelFade()

    -- Clean up temporary show states. Showing the chat satisfies every pending
    -- auto-hide reason, so none of them may fire a restore later on.
    ns.mouseoverActive = false
    ns._peekActive     = false
    ns.ClearHideReasons()

    if UseAlphaMethod() then AlphaShow() else ReparentShow() end
    ns.isHidden = false
    ns.SetQuiet("hidden", false)
    RestoreChatBubbles()

    local from = HideChatDB.opacity or 0
    if not instant and HideChatDB.fade and HideChatDB.fadeDuration > 0 and from < 1 then
        Fade(from, 1, HideChatDB.fadeDuration)
    elseif not UseAlphaMethod() then
        -- No fade will run. Reparenting alone never touches alpha, so an
        -- interrupted animation (e.g. a mouse-over fade cut short by this
        -- very call) would otherwise leave the chat dimmed.
        suppressAlpha = true
        for _, el in ipairs(ns.GetChatElements()) do el:SetAlpha(1) end
        suppressAlpha = false
    end

    -- Scroll to most recent messages
    ScrollChatToRecent()

    if not silent and ns.Notify then ns.Notify("visible", L["Chat visible"]) end
    ns.Fire("STATE_CHANGED", false)
end

-- Chat mode - what the button, the key and the settings choose:
--   show  - always visible: automatic hiding is postponed (a visibility lock)
--   hide  - always hidden: nothing reveals it on its own (a permanent reason);
--           hover, peek, alerts and typing still work
--   auto  - triggers, rules and timers decide
function ns.GetMode()
    local m = HideChatDB and HideChatDB.chatMode
    if m == "show" or m == "hide" then return m end
    return "auto"
end

function ns.IsPinned() return ns.GetMode() == "show" end

function ns.ApplyMode(silent)
    local mode = ns.GetMode()
    if mode == "show" then
        if ns._hideReasons.alwayshidden then
            ns._hideReasons.alwayshidden = nil
            ns.Fire("REASONS_CHANGED", "alwayshidden", false)
        end
        ns._hideReasons.inactivity = nil
        ns.AddLock("alwaysshown")
        if ns.WantsHidden() then
            local saved = ns._hideReasons
            ns.ShowChat(silent)
            ns._hideReasons = saved
        end
    elseif mode == "hide" then
        ns.ReleaseLock("alwaysshown")
        if not ns._hideReasons.alwayshidden then
            ns._hideReasons.alwayshidden = true
            ns.Fire("REASONS_CHANGED", "alwayshidden", true)
        end
        ns.HideChat(silent)
    else
        ns.ReleaseLock("alwaysshown")
        if ns._hideReasons.alwayshidden then
            ns._hideReasons.alwayshidden = nil
            ns.Fire("REASONS_CHANGED", "alwayshidden", false)
        end
        if ns.ReevaluateTriggers then ns.ReevaluateTriggers() end
        if ns.WantsHidden() and not next(ns._hideReasons) then ns.ShowChat(silent) end
    end
    ns.Fire("MODE_CHANGED", mode)
end

function ns.SetMode(mode)
    if mode ~= "show" and mode ~= "hide" then mode = "auto" end
    if HideChatDB.chatMode == mode then ns.ApplyMode() else ns.Set("chatMode", mode) end
end

local NEXT_MODE = { show = "hide", hide = "auto", auto = "show" }
function ns.CycleMode() ns.SetMode(NEXT_MODE[ns.GetMode()]) end

-- Before the first frame after login: make the mode effective for the
-- triggers (the visual change follows once the chat frames are ready).
function ns.PrimeMode()
    local m = ns.GetMode()
    if m == "show" then ns._locks.alwaysshown = true
    elseif m == "hide" then ns._hideReasons.alwayshidden = true end
end

ns.RegisterCallback("Engine", "SETTING_CHANGED", function(key)
    if key == "chatMode" then ns.ApplyMode() end
    -- "Alpha mode" and "Hidden opacity" decide the hide method. Changed while
    -- the chat is hidden, the frames were parked with the old method: undo
    -- that one, then park them again with the new one (state stays "hidden").
    if (key == "alphaMode" or key == "opacity") and ns.isHidden and hiddenAlpha ~= nil
       and hiddenAlpha ~= UseAlphaMethod() then
        CancelFade()
        ns.mouseoverActive, ns._peekActive = false, false
        if hiddenAlpha then AlphaShow() else ReparentShow() end
        suppressAlpha = true
        for _, el in ipairs(ns.GetChatElements()) do el:SetAlpha(1) end
        suppressAlpha = false
        hiddenAlpha = UseAlphaMethod() and true or false
        if hiddenAlpha then AlphaHide() else ReparentHide() end
    end
end)
ns.RegisterCallback("Engine", "PROFILE_CHANGED", function() ns.ApplyMode(true) end)

-- A chat addon can create its frames after the chat was already hidden at
-- login (Chattynator does, a moment after PLAYER_LOGIN). Those frames were not
-- part of the hide pass, so they would stay on screen: park the newcomers.
function ns.RefreshHiddenElements()
    local sig = ThirdPartySignature()
    if not ns.isHidden then knownSignature = sig; return end
    -- Not while a fade, a hover or a peek has the frames in a temporary state;
    -- the next call tries again.
    if hidePending or ns.mouseoverActive or ns._peekActive then return end
    if sig ~= knownSignature then
        knownSignature = sig
        if hiddenAlpha then AlphaHide() else ReparentHide() end
    end
    -- A window opened or closed while the chat was parked changed its own
    -- shown flag (the parked frame just is not visible). Take that over, or
    -- showing the chat would bring back the state from before.
    if not hiddenAlpha then
        for el in pairs(savedParents) do savedShown[el] = el:IsShown() end
    end
end

local function ScheduleRefresh() C_Timer.After(0.25, ns.RefreshHiddenElements) end
ns.RegisterEvent("engine", "ADDON_LOADED", ScheduleRefresh)
ns.RegisterEvent("engine", "PLAYER_ENTERING_WORLD", ScheduleRefresh)
ns.RegisterEvent("engine", "PLAYER_LOGIN", function()
    -- Windows opened or closed through Blizzard's own functions (a whisper
    -- in its own tab, the "new window" menu entry, closing a tab).
    for _, fname in ipairs({ "FCF_OpenNewWindow", "FCF_OpenTemporaryWindow", "FCF_Close" }) do
        if type(_G[fname]) == "function" then
            hooksecurefunc(fname, function() C_Timer.After(0, ns.RefreshHiddenElements) end)
        end
    end
    -- Chat addons may build their frames on a timer: look once a second for the
    -- first minute (a few global name lookups per second, then it stops).
    local n = 0
    C_Timer.NewTicker(1, function(t)
        n = n + 1
        ns.RefreshHiddenElements()
        if n >= 60 then t:Cancel() end
    end)
end)

-- Quick toggle (key binding, /hc): flips between always shown and always hidden.
function HideChat_Toggle()
    ns._raidAutoShowed = false
    ns._enterShowed = false
    local m = ns.GetMode()
    if m == "show" then ns.SetMode("hide")
    elseif m == "hide" then ns.SetMode("show")
    elseif ns.WantsHidden() then ns.SetMode("show")
    else ns.SetMode("hide") end
end

-- The button: show -> hide -> automatic -> show ...
function HideChat_CycleMode()
    ns._raidAutoShowed = false
    ns._enterShowed = false
    ns.CycleMode()
end

---------------------------------------------------------------------------
-- Hold-to-Peek (show while key held, hide on release)
---------------------------------------------------------------------------
ns._peekActive = false

function HideChat_PeekDown()
    if not ns.isHidden then return end
    ns._peekActive = true
    ns.mouseoverActive = true
    local a = HideChatDB.peekOpacity or 0.85
    if not UseAlphaMethod() then
        for el, parent in pairs(savedParents) do
            SafeSetParent(el, parent)
            el:SetAlpha(a)
            if savedShown[el] then el:Show() end
        end
    else
        ns.SetElementsAlpha(a, true)
    end
end

function HideChat_PeekUp()
    if not ns._peekActive then return end
    ns._peekActive = false
    ns.mouseoverActive = false
    -- Chat was fully shown while peeking (e.g. Enter key, new message) - nothing to restore
    if not ns.isHidden then return end
    local tgt = HideChatDB.opacity or 0
    if not UseAlphaMethod() then
        for el, _ in pairs(savedParents) do
            SafeSetParent(el, anchor)
        end
    else
        ns.SetElementsAlpha(tgt, tgt > 0)
    end
end

---------------------------------------------------------------------------
-- Screenshot without chat (bindable key)
--
-- The default screenshot key is an engine binding that calls the C function
-- directly, so hooking the Lua global Screenshot() never sees it. This key
-- drives the whole sequence itself: hide, capture, restore.
---------------------------------------------------------------------------
function HideChat_Screenshot()
    if not Screenshot then return end

    local wasHidden = ns.isHidden
    if not wasHidden then ns.HideChat(true, true) end

    -- Give the client one frame to render without the chat before capturing.
    C_Timer.After(0, function()
        pcall(Screenshot)
        if not wasHidden then
            C_Timer.After(0.15, function() ns.ShowChat(true, true) end)
        end
    end)
end

---------------------------------------------------------------------------
-- Which chat windows are managed  (windows[i] == false -> left alone)
---------------------------------------------------------------------------
function ns.IsWindowManaged(i)
    local w = HideChatDB and HideChatDB.windows
    return not (w and w[i] == false)
end

---------------------------------------------------------------------------
-- Used when switching profiles: put every frame back exactly as it was,
-- using the method that hid them, without touching the saved state.
---------------------------------------------------------------------------
function ns.ForceVisibleNow()
    local was = ns.isHidden
    local pending = hidePending
    CancelFade()
    if pending and not was then
        -- a hide was still fading out: undo the partial fade
        suppressAlpha = true
        for el, info in pairs(alphaBackup) do el:SetAlpha(info.alpha or 1) end
        for _, el in ipairs(ns.GetChatElements()) do
            if not alphaBackup[el] then el:SetAlpha(1) end
        end
        suppressAlpha = false
        alphaBackup = {}
    end
    if was then
        ns.mouseoverActive = false
        ns._peekActive     = false
        if UseAlphaMethod() then AlphaShow() else ReparentShow() end
        ns.isHidden = false
        if not UseAlphaMethod() then
            -- reparenting never touches alpha, so undo any hover / peek dimming
            suppressAlpha = true
            for _, el in ipairs(ns.GetChatElements()) do el:SetAlpha(1) end
            suppressAlpha = false
        end
        ns.Fire("STATE_CHANGED", false)
    end
    return was
end

function ns.UseAlphaMethod() return UseAlphaMethod() end

---------------------------------------------------------------------------
-- Temporary reveal: show the (still "hidden") chat for a few seconds, e.g. on
-- a keyword hit. The hover logic gets the final say if the cursor is on it.
---------------------------------------------------------------------------
local revealTimer
function ns.TempReveal(seconds)
    if not ns.isHidden or ns._peekActive then return end
    seconds = seconds or 4
    if revealTimer then revealTimer:Cancel(); revealTimer = nil end
    if not ns.mouseoverActive then ns.MouseoverShow() end
    local function expire()
        revealTimer = nil
        if not ns.isHidden or ns._peekActive or not ns.mouseoverActive then return end
        if ns.IsMouseOverChat and ns.IsMouseOverChat() then
            revealTimer = C_Timer.NewTimer(1, expire)
            return
        end
        ns.MouseoverHide()
    end
    revealTimer = C_Timer.NewTimer(seconds, expire)
end

function ns.CancelTempReveal()
    if revealTimer then revealTimer:Cancel(); revealTimer = nil end
end

---------------------------------------------------------------------------
-- Quick reply target (set by the message module)
---------------------------------------------------------------------------
function ns.QuickReply()
    if not ns._lastWhisperSender then
        ns.Print(L["No recent whisper to reply to."])
        return
    end
    ns.ShowChat()
    if not ChatFrame_OpenChat then return end
    -- Battle.net whispers need /bnwhisper - a plain /w never reaches them.
    if ns._lastWhisperIsBNet then
        ChatFrame_OpenChat("/bnwhisper " .. ns._lastWhisperSender .. " ")
    else
        ChatFrame_OpenChat("/w " .. ns._lastWhisperSender .. " ")
    end
end

-- True from the moment a hide starts fading until the chat is parked.
function ns.IsHidePending() return hidePending end
-- "Is the chat hidden or on its way there?"
function ns.WantsHidden() return ns.isHidden or hidePending end
