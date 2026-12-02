local addonName, ns = ...

---------------------------------------------------------------------------
-- Typing while hidden: Enter reveals the chat, it hides again after the
-- message went out (or the edit box was dismissed).
---------------------------------------------------------------------------
local M = ns.NewModule("EditBox")

function M:OnEnable()
    -- Track whether chat was shown by Enter key (so we can re-hide on focus lost)
    ns._enterShowed = false
    -- Track whether a message was sent (Enter pressed) vs cancelled (Escape)
    ns._messageSent = false
    -- Track whether the user typed anything (see the OnTextChanged hook below)
    ns._typed       = false
    -- Active hide timer (so incoming echo can extend it)
    local hideTimer = nil

    local function CancelHideTimer()
        if hideTimer then hideTimer:Cancel(); hideTimer = nil end
    end

    -- Schedule the auto-hide. Duration depends on whether a message was sent.
    local function ScheduleHide(duration)
        CancelHideTimer()
        hideTimer = C_Timer.NewTimer(duration, function()
            hideTimer = nil
            if not ns.isHidden and not ns._enterShowed then
                ns.HideChat(true)
            end
        end)
    end

    -- The "classic" chat style keeps the typing area on screen all the time.
    local function IsClassicStyle(eb)
        local style = eb.chatStyle
        if not style and GetCVar then
            local ok, v = pcall(GetCVar, "chatStyle")
            style = ok and v or nil
        end
        return style == "classic"
    end

    -- Typing is blocked while hidden. Taking the focus away makes Blizzard's own
    -- focus-lost handler close the box as well, so it has to be put back:
    --  * "Hide typing area" off: at once - the box stays on screen, only inert.
    --  * "Hide typing area" on:  when the chat is shown again.
    local function BlockTyping(eb)
        local wasShown = eb:IsShown()
        if eb:HasFocus() then eb:ClearFocus() end
        if not wasShown or not IsClassicStyle(eb) then return end
        if HideChatDB.hideEditBox then
            eb._hc_blocked = true
            eb:Hide()
        elseif not eb:IsShown() then
            eb:Show()
        end
    end

    local function RestoreBlocked()
        for i = 1, ns.NumChatWindows() do
            local eb = _G["ChatFrame" .. i .. "EditBox"]
            if eb and eb._hc_blocked then
                eb._hc_blocked = nil
                eb:Show()
            end
        end
    end

    -- Shared handler: show chat when edit box gains focus while hidden
    local function HandleEditFocus()
        if not ns.WantsHidden() then return false end
        if HideChatDB.showOnEnter then
            ns._enterShowed = true
            ns._messageSent = false
            ns._typed       = false
            CancelHideTimer()
            -- Show instantly (no fade) so user can see chat while typing
            ns.ShowChat(true, true)
            return true
        end
        return false
    end

    -- Re-hide chat when edit box loses focus (sent message or pressed Escape)
    local function HandleEditFocusLost()
        if not ns._enterShowed then return end
        if ns.isHidden then return end
        ns._enterShowed = false
        -- Blizzard's OnEnterPressed handler sends the text, clears the edit box
        -- and drops focus *before* our HookScript runs - so at this point
        -- GetText() is already empty and _messageSent is not set yet. Defer the
        -- decision by one frame so those hooks have had their turn.
        C_Timer.After(0, function()
            if ns.isHidden or ns._enterShowed then return end
            local sent = ns._messageSent or ns._typed
            ns._messageSent = false
            ns._typed       = false
            -- Always hidden: nothing else will hide it again, so do it here.
            if ns.GetMode() == "hide" then
                ScheduleHide(sent and 3 or 0.2)
                return
            end
            -- Something was actually sent (message, command, item link): treat it
            -- like any other new message and keep the chat readable.
            if sent and HideChatDB.inactivityReshow then
                CancelHideTimer()
                if ns.ResetInactivityTimer then ns.ResetInactivityTimer() end
                return
            end
            -- Bare Enter / Escape without sending anything: this was only a peek.
            ScheduleHide(0.2)
        end)
    end

    -- Hook the chat opener. 12.x moved it to ChatFrameUtil and keeps the old
    -- global as an alias that points at the original function, so both are
    -- hooked; the second call within the same frame is ignored.
    local lastOpen = 0
    local function OpenChatHook(text, chatFrame)
        local now = GetTime()
        if now == lastOpen then return end
        lastOpen = now
        do
            if HandleEditFocus() then
                -- Re-open chat input; ns.isHidden is now false so the hook won't recurse.
                -- Hand over what the key asked for ("/" opens the box with a slash in
                -- it, a reply starts with "/w name "), or the text would be lost.
                if type(text) ~= "string" or ns.IsSecret(text) then text = "" end
                C_Timer.After(0, function()
                    local open = (ChatFrameUtil and ChatFrameUtil.OpenChat) or ChatFrame_OpenChat
                    if open then pcall(open, text, chatFrame) end
                end)
                return
            end
            -- showOnEnter is off: block typing while hidden
            if ns.isHidden then
                for i = 1, ns.NumChatWindows() do
                    local eb = _G["ChatFrame" .. i .. "EditBox"]
                    if eb and eb:HasFocus() then BlockTyping(eb) end
                end
            end
        end
    end
    if ChatFrameUtil and ChatFrameUtil.OpenChat then
        hooksecurefunc(ChatFrameUtil, "OpenChat", OpenChatHook)
    end
    if ChatFrame_OpenChat then
        hooksecurefunc("ChatFrame_OpenChat", OpenChatHook)
    end

    -- Hook an edit box: focus + enter-pressed detection (once per box)
    local function HookEditBox(eb)
        if not eb or eb._hc_hooked then return end
        eb._hc_hooked = true
        do
            eb:HookScript("OnEditFocusGained", function()
                if not ns.WantsHidden() then return end
                if HideChatDB.showOnEnter then
                    HandleEditFocus()
                else
                    -- Block typing while hidden
                    BlockTyping(eb)
                end
            end)
            eb:HookScript("OnEditFocusLost", HandleEditFocusLost)
            -- OnEnterPressed fires when user sends a message (not on Escape).
            -- Blizzard usually clears the text before this runs, so it is only a
            -- secondary signal - OnTextChanged below is the reliable one.
            eb:HookScript("OnEnterPressed", function(self)
                if self:GetText() and self:GetText() ~= "" then
                    ns._messageSent = true
                end
            end)
            -- Records that the user actually typed something this session.
            eb:HookScript("OnTextChanged", function(self)
                local t = self:GetText()
                if t and t ~= "" then ns._typed = true end
            end)
            -- Escape discards the input: it was only a peek after all.
            eb:HookScript("OnEscapePressed", function()
                ns._typed       = false
                ns._messageSent = false
            end)
        end
    end

    local function HookAllEditBoxes()
        for i = 1, ns.NumChatWindows() do
            HookEditBox(_G["ChatFrame" .. i .. "EditBox"])
        end
    end
    HookAllEditBoxes()

    -- Windows created later (a whisper in its own tab, a new window) get their
    -- own edit box; without this hook it would not react while the chat is hidden.
    for _, fname in ipairs({ "FCF_OpenNewWindow", "FCF_OpenTemporaryWindow" }) do
        if type(_G[fname]) == "function" then
            hooksecurefunc(fname, function() C_Timer.After(0, HookAllEditBoxes) end)
        end
    end

    M:Listen("STATE_CHANGED", function(hidden)
        if not hidden then RestoreBlocked() end
    end)

    -- The player's own message arriving means it was displayed: hide soon.
    M:Listen("CHAT_ACTIVITY", function(_, own)
        if own and hideTimer then ScheduleHide(0.5) end
    end)
end
