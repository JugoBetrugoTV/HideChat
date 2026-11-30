local addonName, ns = ...

---------------------------------------------------------------------------
-- Inactivity: hide after N quiet seconds, optionally come back on activity.
--
-- "Activity" is decided per message category (Messages page). The revive only
-- applies to a chat the timer itself hid - a deliberate hide by button, key or
-- command stays hidden, otherwise busy channels would make it impossible to
-- keep the chat away.
--
-- Activity only moves a deadline; a single timer re-arms itself until the
-- deadline has really passed. That keeps busy channels from creating a timer
-- object per message.
---------------------------------------------------------------------------
local M = ns.NewModule("Inactivity")
local handle, deadline

local function Cancel()
    if handle then handle:Cancel(); handle = nil end
end

local function UserIsTyping()
    for i = 1, ns.NumChatWindows() do
        local eb = _G["ChatFrame" .. i .. "EditBox"]
        if eb and eb:HasFocus() then return true end
    end
    return false
end

local Touch

local function OnTimer()
    handle = nil
    if ns.isHidden or ns.GetMode() ~= "auto" then return end
    local remaining = (deadline or 0) - GetTime()
    if remaining > 0.01 then
        handle = C_Timer.NewTimer(remaining, OnTimer)
        return
    end
    if UserIsTyping() then Touch(); return end
    ns.HideFor("inactivity")
end

-- Activity happened (or the timer was just configured): push the deadline back.
Touch = function()
    local delay = HideChatDB.inactivityTimer
    if not delay or delay <= 0 or ns.isHidden or ns.GetMode() ~= "auto" then Cancel(); return end
    deadline = GetTime() + delay
    if not handle then handle = C_Timer.NewTimer(delay, OnTimer) end
end

local function Restart()
    Cancel()
    Touch()
end

function ns.ResetInactivityTimer() Touch() end

function M:OnEnable()
    -- Every chat event counts, including system messages.
    M:Listen("CHAT_ACTIVITY", function(cat)
        local c = HideChatDB.cats[cat]
        if ns.isHidden and HideChatDB.inactivityReshow and c and c.active
           and ns.IsOnlyHideReason("inactivity") and not ns.mouseoverActive then
            ns.ShowChat(true)
        end
        if HideChatDB.inactivityTimer > 0 then Touch() end
    end)

    M:Listen("STATE_CHANGED", function(hidden)
        if hidden then Cancel() else Restart() end
    end)

    M:Listen("SETTING_CHANGED", function(key)
        if key == "inactivityTimer" or key == "chatMode" then Restart() end
    end)

    Restart()
end

function M:OnProfileChanged() Restart() end
