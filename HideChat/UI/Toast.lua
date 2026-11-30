local addonName, ns = ...
local L = ns.L
local sct = ns.sct
local UI = ns.UI
local C = UI.C

---------------------------------------------------------------------------
-- Toasts: a small stack of notifications at the top of the screen.
--   state toasts  ("Chat hidden" / "Chat visible") replace each other
--   alert toasts  (incoming messages while the chat is hidden) are clickable:
--                 left-click = reply / open the log, right-click = dismiss
---------------------------------------------------------------------------
local MAX, W, H, GAP = 4, 330, 44, 6
local FADE_IN, FADE_OUT = 0.15, 0.6

local KIND_COLOR = {
    hidden  = { 0.88, 0.40, 0.40 },
    visible = nil,                   -- accent
    alert   = { 1.00, 0.55, 1.00 },
    info    = nil,
}

local pool, active = {}, {}
local driver = CreateFrame("Frame")

local function NewToast()
    local t = CreateFrame("Button", nil, UIParent)
    t:SetSize(W, H)
    t:SetFrameStrata("FULLSCREEN_DIALOG")
    t:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    local bg = t:CreateTexture(nil, "BACKGROUND"); bg:SetAllPoints()
    sct(bg, 0.045, 0.05, 0.065, 0.94)
    t.edges = UI.Border(t, C.hairline, 0.9)
    t.stripe = t:CreateTexture(nil, "ARTWORK")
    t.stripe:SetWidth(3)
    t.stripe:SetPoint("TOPLEFT", 1, -1); t.stripe:SetPoint("BOTTOMLEFT", 1, 1)
    t.title = t:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    t.title:SetPoint("TOPLEFT", 14, -7)
    t.text = t:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    t.text:SetPoint("TOPLEFT", 14, -22)
    t.text:SetWidth(W - 28)
    t.text:SetJustifyH("LEFT")
    t.text:SetWordWrap(false)
    t:SetScript("OnClick", function(self, button)
        if button == "RightButton" then
            self.age = self.life
        elseif self.entry then
            if self.entry.cat == "whisper" or self.entry.cat == "bnet" then
                ns._lastWhisperSender = self.entry.sender or ns._lastWhisperSender
                ns._lastWhisperIsBNet = (self.entry.cat == "bnet")
                ns.QuickReply()
            elseif ns.OpenLog then
                ns.OpenLog()
            end
            self.age = self.life
        end
    end)
    t:Hide()
    return t
end

local function Reflow()
    local base = HideChatDB and HideChatDB.toastOffset or 100
    for i, t in ipairs(active) do
        t.targetY = -base - (i - 1) * (H + GAP)
    end
end

local function OnUpdate(_, dt)
    for i = #active, 1, -1 do
        local t = active[i]
        t.age = t.age + dt
        local a = 1
        if t.age < FADE_IN then a = t.age / FADE_IN
        elseif t.age > t.life - FADE_OUT then a = math.max((t.life - t.age) / FADE_OUT, 0) end
        t:SetAlpha(a)
        t.y = t.y + (t.targetY - t.y) * math.min(dt * 12, 1)
        t:ClearAllPoints()
        t:SetPoint("TOP", UIParent, "TOP", 0, t.y)
        if t.age >= t.life then
            t:Hide()
            t.entry, t.key = nil, nil
            table.remove(active, i)
            pool[#pool + 1] = t
            Reflow()
        end
    end
    if #active == 0 then driver:SetScript("OnUpdate", nil) end
end

local function Spawn(kind, title, text, opts)
    opts = opts or {}
    local t
    -- state toasts replace the previous one instead of stacking
    if opts.key then
        for _, a in ipairs(active) do
            if a.key == opts.key then t = a; break end
        end
    end
    if not t then
        t = table.remove(pool) or NewToast()
        t.y = -(HideChatDB.toastOffset or 100) + 16
        table.insert(active, 1, t)
        if #active > MAX then
            local old = table.remove(active)
            old:Hide(); old.entry, old.key = nil, nil
            pool[#pool + 1] = old
        end
    end
    t.key, t.entry = opts.key, opts.entry
    t.age, t.life = 0, opts.duration or HideChatDB.toastDuration or 2.5
    local col = KIND_COLOR[kind] or C.accent
    sct(t.stripe, col[1], col[2], col[3], 1)
    t.title:SetText(title)
    t.title:SetTextColor(col[1], col[2], col[3])
    t.text:SetText(text or "")
    t:EnableMouse(opts.entry ~= nil)
    t:Show()
    Reflow()
    driver:SetScript("OnUpdate", OnUpdate)
end

-- kind: "hidden" | "visible" | "info"
function ns.Notify(kind, text)
    if not HideChatDB or not HideChatDB.toastEnabled then return end
    Spawn(kind, "HideChat", text, { key = "state" })
end

local function Truncate(s, n)
    if ns.Trunc(s, n) == s then return s end
    return ns.Trunc(s, n - 1) .. "..."
end

-- Incoming message while the chat is hidden.
function ns.ShowAlert(entry)
    local label = ns.CAT_LABEL[entry.cat] or entry.cat
    local who, body
    if entry.secret then
        who, body = "", L["(message not available)"]
    else
        who  = entry.name or ""
        body = entry.text or ""
    end

    if HideChatDB.alertStyle == "screen" then
        if UIErrorsFrame then
            local line = "|cFF" .. ns.CatColorHex(entry.cat) .. "[" .. label .. "] " .. who .. ":|r " .. body
            UIErrorsFrame:AddMessage(line, 1, 1, 1, 1, HideChatDB.alertDuration or 6)
        end
        return
    end

    local title = label .. (who ~= "" and ("  |cFFFFFFFF" .. who .. "|r") or "")
    if entry.hl then title = "|cFFFFD100*|r " .. title end
    local c = ns.CAT_COLOR[entry.cat]
    Spawn("alert", title, Truncate(body, 80), {
        entry = entry, duration = HideChatDB.alertDuration or 6,
    })
    -- tint the stripe with the category colour
    if c and active[1] then
        sct(active[1].stripe, c[1], c[2], c[3], 1)
        active[1].title:SetTextColor(c[1], c[2], c[3])
    end
end

ns.RegisterCallback("Toast", "SETTING_CHANGED", function(key)
    if key == "toastOffset" then Reflow() end
end)
