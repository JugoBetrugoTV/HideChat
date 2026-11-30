local addonName, ns = ...

---------------------------------------------------------------------------
-- Mouse-over reveal: fade the chat back in while the cursor is over it.
--
-- One transparent detector covers the dock (plus known third-party panels);
-- every undocked window gets a detector of its own.
---------------------------------------------------------------------------
local M = ns.NewModule("Mouseover")

function M:OnEnable()
    local detector = CreateFrame("Frame", "HideChatMouseoverDetector", UIParent)
    detector:SetFrameStrata("BACKGROUND")
    detector:EnableMouse(false)   -- transparent to clicks

    -- Extra hover zones for undocked chat windows (forward-declared: they are
    -- defined below but already referenced inside UpdateDetectorBounds).
    local extras = {}
    local UpdateExtraDetectors, MouseOverChat

    -- Compute the bounding box that covers ChatFrame1 AND any third-party
    -- chat panels (ElvUI, Chattynator, Glass) so mouseover works everywhere.
    local function UpdateDetectorBounds()
        detector:ClearAllPoints()

        -- Collect all visible chat regions to compute a union rect
        local lo, bo, ri, to  -- screen-space bounds (left, bottom, right, top)

        local function ExpandBounds(f)
            if not f or not f.GetLeft or not f:IsVisible() then return end
            local fl, fb, fr, ft = f:GetLeft(), f:GetBottom(), f:GetRight(), f:GetTop()
            if not fl or not fb or not fr or not ft then return end
            lo = lo and math.min(lo, fl) or fl
            bo = bo and math.min(bo, fb) or fb
            ri = ri and math.max(ri, fr) or fr
            to = to and math.max(to, ft) or ft
        end

        -- Only the dock here. Undocked windows get their own detector below -
        -- a union rect would span everything in between (action bars, centre
        -- of the screen) and reveal the chat far away from any chat window.
        ExpandBounds(ChatFrame1)

        -- Third-party chat panels
        local tp = { "ChattynatorHyperlinkHandler", "LeftChatPanel", "RightChatPanel", "GlassFrame" }
        for _, name in ipairs(tp) do ExpandBounds(_G[name]) end

        if lo and bo and ri and to then
            -- Remember the last good rect: while the chat is hidden every frame
            -- reports invisible, and we must not collapse to the fallback then.
            ns._detectorRect = { lo, bo, ri, to }
        elseif ns._detectorRect then
            lo, bo, ri, to = unpack(ns._detectorRect)
        end

        if lo and bo and ri and to then
            detector:SetPoint("BOTTOMLEFT", UIParent, "BOTTOMLEFT", lo - 10, bo - 10)
            detector:SetPoint("TOPRIGHT", UIParent, "BOTTOMLEFT", ri + 10, to + 10)
        else
            -- Fallback: bottom-left area
            detector:SetPoint("BOTTOMLEFT", UIParent, "BOTTOMLEFT", 0, 0)
            detector:SetSize(440, 200)
        end

        UpdateExtraDetectors()
    end

    -- One detector per undocked chat window, so each keeps its own hover zone.
    -- Frames are created once and reused - WoW frames cannot be destroyed.
    function UpdateExtraDetectors()
        for i = 2, ns.NumChatWindows() do
            local cf = _G["ChatFrame" .. i]
            local d  = extras[i]
            if cf and cf.GetLeft and not cf.isDocked and not cf.minimized then
                local fl, fb, fr, ft = cf:GetLeft(), cf:GetBottom(), cf:GetRight(), cf:GetTop()
                if fl and fb and fr and ft then
                    if not d then
                        d = CreateFrame("Frame", nil, UIParent)
                        d:SetFrameStrata("BACKGROUND")
                        d:EnableMouse(false)
                        extras[i] = d
                    end
                    d:ClearAllPoints()
                    d:SetPoint("BOTTOMLEFT", UIParent, "BOTTOMLEFT", fl - 10, fb - 10)
                    d:SetPoint("TOPRIGHT",   UIParent, "BOTTOMLEFT", fr + 10, ft + 10)
                    d:Show()
                end
                -- No coordinates (chat currently hidden): keep the last rect.
            elseif d then
                d:Hide()   -- docked again or gone
            end
        end
    end

    -- True when the cursor is over the dock or any undocked window.
    function MouseOverChat()
        local tb = _G["HideChatToggleButton"]
        if tb and tb:IsShown() and tb:IsMouseOver() then return false end
        if detector:IsMouseOver() then return true end
        for _, d in pairs(extras) do
            if d:IsShown() and d:IsMouseOver() then return true end
        end
        return false
    end

    ns.IsMouseOverChat = MouseOverChat

    UpdateDetectorBounds()

    -- Moving or resizing a chat window fires several of the hooks below in a
    -- row. Collapse such a burst into a single recalculation on the next frame.
    local boundsQueued = false
    local function QueueBoundsUpdate()
        if boundsQueued then return end
        boundsQueued = true
        C_Timer.After(0, function()
            boundsQueued = false
            UpdateDetectorBounds()
        end)
    end

    -- Re-anchor when any chat window moves or resizes (user drag, undock,
    -- addon repositioning). Undocked windows move independently of ChatFrame1.
    for i = 1, ns.NumChatWindows() do
        local cf = _G["ChatFrame" .. i]
        if cf then
            for _, method in ipairs({ "SetPoint", "SetSize", "SetWidth", "SetHeight" }) do
                if cf[method] then
                    hooksecurefunc(cf, method, QueueBoundsUpdate)
                end
            end
        end
    end
    -- Third-party panels are hooked as soon as they exist. Chat replacements
    -- often create their frames after this module is enabled, so this runs
    -- again whenever another addon loads or the world is entered.
    local hookedPanels = {}
    local function HookThirdPartyPanels()
        local found = false
        for _, name in ipairs({ "ChattynatorHyperlinkHandler", "LeftChatPanel", "RightChatPanel", "GlassFrame" }) do
            local f = _G[name]
            if f and not hookedPanels[name] then
                hookedPanels[name] = true
                found = true
                for _, method in ipairs({ "SetPoint", "SetSize", "SetWidth", "SetHeight" }) do
                    if f[method] then hooksecurefunc(f, method, QueueBoundsUpdate) end
                end
            end
        end
        if found then QueueBoundsUpdate() end
    end
    HookThirdPartyPanels()
    M:Event("ADDON_LOADED", HookThirdPartyPanels)
    M:Event("PLAYER_ENTERING_WORLD", HookThirdPartyPanels)

    local active = false
    local cooldown = 0
    local fadeOutTimer = nil
    local sinceCheck = 0
    local CHECK_INTERVAL = 0.05   -- 20 Hz is indistinguishable from per-frame

    detector:SetScript("OnUpdate", function(self, elapsed)
        cooldown = cooldown - elapsed
        if not ns.isHidden then
            if active then active = false end
            if fadeOutTimer then fadeOutTimer:Cancel(); fadeOutTimer = nil end
            return
        end
        if not HideChatDB.mouseoverReveal then return end
        if cooldown > 0 then return end

        -- Throttle the hover test; it walks every hover zone.
        sinceCheck = sinceCheck + elapsed
        if sinceCheck < CHECK_INTERVAL then return end
        sinceCheck = 0

        if MouseOverChat() then
            -- Back over the chat while the fade-out delay was running: it is
            -- still revealed, so just keep it. Revealing it again would restart
            -- the fade from zero and make it blink.
            if fadeOutTimer then
                fadeOutTimer:Cancel(); fadeOutTimer = nil
                active = true
            end
            if not active then
                -- Don't override combat-hide or instance-hide
                -- An inactivity hide may be peeked at; a real condition (combat,
                -- instance, cinematic, ...) must not be overridden.
                if ns.HasHideReasonOtherThan("inactivity", "alwayshidden") then return end
                active = true
                ns.MouseoverShow()
            end
        else
            if active then
                active = false
                local delay = HideChatDB.mouseoverFadeOut or 0
                if delay > 0 then
                    -- Keep chat visible; hide after delay
                    if not fadeOutTimer then
                        fadeOutTimer = C_Timer.NewTimer(delay, function()
                            fadeOutTimer = nil
                            cooldown = 0.2
                            ns.MouseoverHide()
                        end)
                    end
                else
                    cooldown = 0.2   -- small cooldown to prevent flicker
                    ns.MouseoverHide()
                end
            end
        end
    end)
end
