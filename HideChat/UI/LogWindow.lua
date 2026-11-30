local addonName, ns = ...
local L = ns.L
local sct = ns.sct
local UI = ns.UI
local C, HEX = UI.C, UI.HEX

---------------------------------------------------------------------------
-- Message log window: everything that was said while the chat was away.
---------------------------------------------------------------------------
local frame, smf, countText, emptyText
local filter = "all"
local query = ""
local dirty = false
local chips = {}

local FILTERS = {
    { "all",     "All" },
    { "whisper", L["Whispers"] },
    { "guild",   L["Guild"] },
    { "group",   L["Group"] },
    { "public",  L["Public"] },
    { "mention", L["Mentions"] },
}

local function Matches(e)
    if query ~= "" then
        local hay = ns.Lower((e.name or "") .. " " .. (e.text or ""))
        if not hay:find(query, 1, true) then return false end
    end
    if filter == "all" then return true end
    local c = e.cat
    if filter == "whisper" then return c == "whisper" or c == "bnet" end
    if filter == "guild"   then return c == "guild" end
    if filter == "group"   then return c == "party" or c == "raid" or c == "instance" end
    if filter == "public"  then return c == "say" or c == "channel" end
    if filter == "mention" then return e.hl and true or false end
    return true
end

local function PlainText(e)
    local who = e.own and L["You"] or (e.name or "")
    local body = e.secret and L["(message not available)"] or (e.text or "")
    local chan = e.channel and (" [" .. e.channel .. "]") or ""
    return "[" .. date("%H:%M:%S", e.ts or 0) .. "] [" .. (ns.CAT_LABEL[e.cat] or e.cat) .. "]" .. chan
        .. (who ~= "" and (" " .. who .. ":") or "") .. " " .. body
end

local function Line(e)
    local col = ns.CatColorHex(e.cat)
    local stamp = "|cFF6B7280" .. date("%H:%M:%S", e.ts or 0) .. "|r"
    local mark = e.unread and "|cFFFF6B6B*|r" or " "
    local tag = "|cFF" .. col .. ns.CAT_LABEL[e.cat] .. (e.channel and (" " .. e.channel) or "") .. "|r"

    local who = ""
    if e.own then
        who = "|cFFB0B8C4" .. L["You"] .. "|r"
    elseif e.name and e.name ~= "" then
        if e.sender then
            who = "|Hhidechat:reply:" .. e.sender .. "|h|cFF" .. col .. e.name .. "|r|h"
        else
            who = "|cFF" .. col .. e.name .. "|r"
        end
    end

    local body
    if e.secret then
        body = "|cFF888888" .. L["(message not available)"] .. "|r"
    elseif e.hl then
        body = "|cFFFFD100" .. (e.text or "") .. "|r"
    else
        body = e.text or ""
    end
    return mark .. stamp .. " " .. tag .. (who ~= "" and (" " .. who .. ":") or "") .. " " .. body
end

local function Render()
    if not frame then return end
    dirty = false
    smf:Clear()
    local list = ns.LogEntries(Matches)
    for _, e in ipairs(list) do smf:AddMessage(Line(e)) end
    smf:ScrollToBottom()
    countText:SetText("|c" .. HEX.dim .. string.format(L["%d messages"], #list) .. "|r")
    if #list == 0 then emptyText:Show() else emptyText:Hide() end
    for _, c in ipairs(chips) do c:Render() end
end

local function Build()
    if frame then return end
    local f = CreateFrame("Frame", "HideChatLogFrame", UIParent)
    f:SetSize(560, 420)
    local pos = HideChatDB.logPos
    if pos and pos.point then f:SetPoint(pos.point, UIParent, pos.point, pos.x, pos.y)
    else f:SetPoint("CENTER", UIParent, "CENTER", 0, 40) end
    f:SetFrameStrata("DIALOG")
    f:SetMovable(true); f:SetClampedToScreen(true); f:EnableMouse(true)
    f:RegisterForDrag("LeftButton")
    f:SetScript("OnDragStart", f.StartMoving)
    f:SetScript("OnDragStop", function(self)
        self:StopMovingOrSizing()
        local pt, _, _, x, y = self:GetPoint()
        HideChatDB.logPos = { point = pt, x = x, y = y }
    end)
    f:Hide()

    local bg = f:CreateTexture(nil, "BACKGROUND", nil, -5); bg:SetAllPoints(); sct(bg, C.bg, 0.97)
    UI.Border(f, C.border, 0.9)

    -- header ---------------------------------------------------------------
    local hdr = f:CreateTexture(nil, "ARTWORK"); hdr:SetHeight(46)
    hdr:SetPoint("TOPLEFT", 1, -1); hdr:SetPoint("TOPRIGHT", -1, -1)
    sct(hdr, C.titleBg, 1)
    local line = f:CreateTexture(nil, "ARTWORK", nil, 2); line:SetHeight(1)
    line:SetPoint("TOPLEFT", hdr, "BOTTOMLEFT"); line:SetPoint("TOPRIGHT", hdr, "BOTTOMRIGHT")
    sct(line, C.border, 1)
    local mark = f:CreateTexture(nil, "OVERLAY"); mark:SetSize(3, 20)
    mark:SetPoint("LEFT", hdr, "LEFT", 16, 0)
    UI.Themed(function() sct(mark, C.accent, 1) end)
    local title = UI.BigText(f, 18); title:SetPoint("LEFT", mark, "RIGHT", 10, 0)
    title:SetText(L["Message log"])
    countText = f:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
    countText:SetPoint("LEFT", title, "RIGHT", 12, -1)

    local close = CreateFrame("Button", nil, f)
    close:SetSize(28, 28); close:SetPoint("TOPRIGHT", -9, -10)
    local chl = close:CreateTexture(nil, "HIGHLIGHT"); chl:SetAllPoints(); sct(chl, C.danger, 0.22)
    local ct = close:CreateFontString(nil, "OVERLAY", "GameFontNormal"); ct:SetPoint("CENTER")
    ct:SetText("|c" .. HEX.dim .. "X|r")
    close:SetScript("OnEnter", function() ct:SetText("|c" .. HEX.danger .. "X|r") end)
    close:SetScript("OnLeave", function() ct:SetText("|c" .. HEX.dim .. "X|r") end)
    close:SetScript("OnClick", function() f:Hide() end)

    -- filter chips ------------------------------------------------------------
    local x = 16
    for _, def in ipairs(FILTERS) do
        local chip = UI.Chip(f, L[def[2]], function() return filter == def[1] end, function()
            filter = def[1]; Render()
        end)
        chip:SetPoint("TOPLEFT", f, "TOPLEFT", x, -58)
        x = x + chip:GetWidth() + 6
        chips[#chips + 1] = chip
    end

    local search = UI.Input(f, 150, 24, L["Search log..."])
    search:SetPoint("TOPRIGHT", -16, -58)
    search.onChange = function(text) query = ns.Lower(text); Render() end

    -- message area -------------------------------------------------------------
    local area = f:CreateTexture(nil, "BACKGROUND")
    area:SetPoint("TOPLEFT", 12, -94); area:SetPoint("BOTTOMRIGHT", -12, 50)
    sct(area, 0.028, 0.031, 0.040, 1)

    smf = CreateFrame("ScrollingMessageFrame", nil, f)
    smf:SetPoint("TOPLEFT", 18, -98); smf:SetPoint("BOTTOMRIGHT", -18, 54)
    smf:SetFontObject("GameFontHighlightSmall")
    smf:SetJustifyH("LEFT")
    smf:SetFading(false)
    smf:SetMaxLines(600)
    smf:SetIndentedWordWrap(true)
    smf:SetHyperlinksEnabled(true)
    smf:EnableMouseWheel(true)
    smf:SetScript("OnMouseWheel", function(self, delta)
        if IsShiftKeyDown() then
            if delta > 0 then self:ScrollToTop() else self:ScrollToBottom() end
        else
            for _ = 1, 3 do if delta > 0 then self:ScrollUp() else self:ScrollDown() end end
        end
    end)
    smf:SetScript("OnHyperlinkClick", function(self, link, text, button)
        local who = link:match("^hidechat:reply:(.+)$")
        if who then
            ns._lastWhisperSender = who
            ns._lastWhisperIsBNet = false
            for _, e in ipairs(ns.LogEntries()) do
                if e.sender == who and e.cat == "bnet" then ns._lastWhisperIsBNet = true; break end
            end
            ns.QuickReply()
        elseif SetItemRef then
            pcall(SetItemRef, link, text, button, self)
        end
    end)

    emptyText = f:CreateFontString(nil, "OVERLAY", "GameFontDisable")
    emptyText:SetPoint("CENTER", area, "CENTER")
    emptyText:SetText(L["Nothing logged yet."])

    -- footer -----------------------------------------------------------------------
    local reply = UI.Button(f, L["Reply"], 90, function() ns.QuickReply() end, "accent")
    reply:SetPoint("BOTTOMLEFT", 16, 12)
    local read = UI.Button(f, L["Mark read"], 100, function() ns.MarkRead(); Render() end)
    read:SetPoint("LEFT", reply, "RIGHT", 6, 0)
    local copy = UI.Button(f, L["Copy"], 80, function()
        local lines = {}
        for _, e in ipairs(ns.LogEntries(Matches)) do lines[#lines + 1] = PlainText(e) end
        UI.ShowText({ title = L["Message log"], text = table.concat(lines, "\n"), readOnly = true })
    end)
    copy:SetPoint("LEFT", read, "RIGHT", 6, 0)
    local clear = UI.Button(f, L["Clear"], 80, function() ns.ClearLog() end, "danger")
    clear:SetPoint("BOTTOMRIGHT", -16, 12)
    local hint = f:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
    hint:SetPoint("BOTTOM", 0, 20)
    hint:SetText("|c" .. HEX.dim3 .. L["Click a name to reply  -  Shift+wheel jumps to top / bottom"] .. "|r")

    -- the window refreshes itself, throttled, only while it is open
    local elapsed = 0
    f:SetScript("OnUpdate", function(_, dt)
        elapsed = elapsed + dt
        if dirty and elapsed > 0.2 then elapsed = 0; Render() end
    end)
    f:SetScript("OnShow", function()
        Render()   -- unread lines are marked while rendering, then cleared
        if HideChatDB.logAutoRead then ns.MarkRead() end
    end)

    table.insert(UISpecialFrames, "HideChatLogFrame")
    frame = f

    ns.RegisterCallback("LogWindow", "LOG_CHANGED", function() dirty = true end)
end

function ns.OpenLog()
    Build()
    if frame:IsShown() then
        -- already open: OnShow will not fire, so refresh by hand
        Render()
        if HideChatDB.logAutoRead then ns.MarkRead() end
    else
        frame:Show()
    end
    frame:Raise()
end

function ns.ToggleLog()
    Build()
    if frame:IsShown() then frame:Hide() else ns.OpenLog() end
end
