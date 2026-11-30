local addonName, ns = ...
local L = ns.L
local sct = ns.sct
local UI = ns.UI
local C, HEX, PAD = UI.C, UI.HEX, UI.PAD

---------------------------------------------------------------------------
-- Messages page: category matrix, alerts, keywords, log options.
---------------------------------------------------------------------------
local ROW_H = 28
local COLS = {
    { "log",    "Log",      "Keep these messages in the message log." },
    { "alert",  "Alert",    "Announce these messages while the chat is hidden." },
    { "active", "Activity", "Counts as chat activity: restarts the inactivity timer and can bring the chat back." },
}

-- small square checkbox used by the matrix
local function Check(parent, getter, setter)
    local b = CreateFrame("Button", nil, parent)
    b:SetSize(20, 20)
    local bg = b:CreateTexture(nil, "BACKGROUND"); bg:SetAllPoints()
    local edges = UI.Border(b, C.hairline, 0.9)
    local hl = b:CreateTexture(nil, "HIGHLIGHT"); hl:SetAllPoints(); sct(hl, 1, 1, 1, 0.08)
    local tick = b:CreateTexture(nil, "OVERLAY")
    tick:SetSize(14, 14); tick:SetPoint("CENTER")
    function b:Render()
        if getter() then
            sct(bg, C.accent[1], C.accent[2], C.accent[3], 0.25)
            UI.Recolor(edges, C.accent[1], C.accent[2], C.accent[3], 0.7)
            sct(tick, C.accent[1], C.accent[2], C.accent[3], 1)
        else
            sct(bg, C.btnBg[1], C.btnBg[2], C.btnBg[3], 0.9)
            UI.Recolor(edges, C.hairline[1], C.hairline[2], C.hairline[3], 0.9)
            sct(tick, 0, 0, 0, 0)
        end
    end
    b:SetScript("OnClick", function(self) setter(not getter()); self:Render() end)
    UI.Themed(function() b:Render() end)
    return b
end

-- Input + removable chips for a list of strings in the settings (db[key]).
local function ListEditor(p, key, placeholder)
    local ed = CreateFrame("Frame", nil, p)
    local input = UI.Input(ed, 220, 28, placeholder)
    input:SetPoint("TOPLEFT", PAD + 14, -10)
    local pool = {}
    local function Rebuild()
        local items = HideChatDB[key]
        for _, c in ipairs(pool) do c:Hide() end
        local x, y = PAD + 14, -50
        local maxW = UI.PAGEW - PAD * 2 - 28
        for i, word in ipairs(items) do
            local c = pool[i]
            if not c then
                c = UI.Button(ed, "", 60, nil, "default", 24)
                pool[i] = c
            end
            c:SetLabel(word .. "  |c" .. HEX.danger .. "x|r")
            local w = math.max(50, c.label:GetStringWidth() + 20)
            c:SetWidth(w)
            if x - (PAD + 14) + w > maxW then x = PAD + 14; y = y - 30 end
            c:ClearAllPoints(); c:SetPoint("TOPLEFT", x, y)
            c:SetScript("OnClick", function()
                table.remove(HideChatDB[key], i)
                ns.Touch(key); Rebuild()
            end)
            c:Show()
            x = x + w + 6
        end
        local h = (#items == 0) and 50 or (-y + 34)
        ed:SetHeight(h)
        if p._items and p._built then
            for _, it in ipairs(p._items) do if it.f == ed then it.h = h end end
            p:Relayout()
        end
    end
    local function Add()
        local w = input:GetText():gsub("^%s+", ""):gsub("%s+$", "")
        local items = HideChatDB[key]
        if w == "" or #items >= 40 then return end
        for _, k in ipairs(items) do if ns.Lower(k) == ns.Lower(w) then return end end
        table.insert(items, ns.Trunc(w, 40))
        ns.Touch(key)
        input:SetText("")
        Rebuild()
    end
    input.onEnter = function() Add() end
    local addBtn = UI.Button(ed, L["Add"], 70, Add, "accent")
    addBtn:SetPoint("LEFT", input, "RIGHT", 6, 0)
    p:Custom(ed, 50)
    p:AddRefresher(Rebuild)
end

UI.RegisterPage({
    key = "messages", order = 50, group = "Chat",
    title = "Messages", desc = "What gets logged, announced and counted while the chat is away.",
    icon = "Interface\\Icons\\INV_Letter_15",
    build = function(p)
        -------------------------------------------------------------------
        p:Header(L["Categories"])
        local W = UI.PAGEW
        local matrix = CreateFrame("Frame", nil, p)
        local colX = { W - PAD - 14 - 250, W - PAD - 14 - 160, W - PAD - 14 - 70 }
        local checks = {}

        for ci, col in ipairs(COLS) do
            local h = matrix:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
            h:SetPoint("TOP", matrix, "TOPLEFT", colX[ci] + 10, -8)
            h:SetText("|c" .. HEX.dim .. L[col[2]] .. "|r")
            local hit = CreateFrame("Frame", nil, matrix)
            hit:SetSize(80, 20); hit:SetPoint("CENTER", h, "CENTER")
            hit:EnableMouse(true)
            hit:SetScript("OnEnter", function(self)
                GameTooltip:SetOwner(self, "ANCHOR_TOP")
                GameTooltip:AddLine(L[col[2]], 1, 1, 1)
                GameTooltip:AddLine(L[col[3]], 0.8, 0.8, 0.8, true)
                GameTooltip:Show()
            end)
            hit:SetScript("OnLeave", function() GameTooltip:Hide() end)
        end

        for ri, cat in ipairs(ns.CATEGORIES) do
            local y = -(30 + (ri - 1) * ROW_H)
            local sw = matrix:CreateTexture(nil, "ARTWORK")
            sw:SetSize(3, 14); sw:SetPoint("TOPLEFT", PAD + 14, y - 7)
            local c = ns.CAT_COLOR[cat]
            sct(sw, c[1], c[2], c[3], 1)
            local label = matrix:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
            label:SetPoint("LEFT", sw, "RIGHT", 8, 0)
            label:SetText(ns.CAT_LABEL[cat])
            for ci, col in ipairs(COLS) do
                local field = col[1]
                local chk = Check(matrix,
                    function() return HideChatDB.cats[cat][field] and true or false end,
                    function(v) HideChatDB.cats[cat][field] = v; ns.Touch("cats") end)
                chk:SetPoint("TOPLEFT", colX[ci], y)
                checks[#checks + 1] = chk
            end
        end
        p:Custom(matrix, 30 + #ns.CATEGORIES * ROW_H + 6)
        p:AddRefresher(function() for _, c in ipairs(checks) do c:Render() end end)

        -------------------------------------------------------------------
        p:Header(L["Alerts"])
        p:Switch(L["Do not disturb"], L["Silences alerts, sounds and blinking. Messages are still logged and counted."], "dnd")
        p:Switch(L["Show alerts while hidden"], L["Messages in the categories marked Alert appear as on-screen alerts while the chat is hidden."], "whisperPass")
        UI.Depends(p:Choice(L["Alert style"], nil, "alertStyle", {
            { "toast", L["Toast"] }, { "screen", L["Screen text"] },
        }), function() return HideChatDB.whisperPass end)
        UI.Depends(p:Slider(L["Alert duration"], nil, "alertDuration", function(v) return v .. "s" end),
            function() return HideChatDB.whisperPass end)
        p:Switch(L["Play sound on alerts"], nil, "whisperSound")
        local soundOptions = { { "tell", L["Whispers"] }, { "raid", L["Raid"] }, { "toast", L["Toast"] },
                               { "ping", L["Ping"] }, { "off", L["off"] } }
        UI.Depends(p:Choice(L["Alert sound"], nil, "alertSound", soundOptions, function(v) ns.PlaySoundKey(v) end),
            function() return HideChatDB.whisperSound end)
        p:Switch(L["Blink button on whisper"], nil, "whisperNotify")

        -------------------------------------------------------------------
        -- quiet hours for do not disturb
        local qh = CreateFrame("Frame", nil, p)
        local qt = qh:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
        qt:SetPoint("TOPLEFT", PAD + 14, -10); qt:SetText(L["Quiet hours"])
        local qd = qh:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
        qd:SetPoint("TOPLEFT", PAD + 14, -27); qd:SetWidth(UI.PAGEW - PAD * 2 - 200); qd:SetJustifyH("LEFT")
        qd:SetText("|c" .. HEX.dim .. L["Do not disturb switches on by itself in this window, e.g. 22:00-06:00. Leave empty to disable."] .. "|r")
        local qi = UI.Input(qh, 140, 28, "22:00-06:00")
        qi:SetPoint("TOPRIGHT", -(PAD + 14), -14)
        qi.onChange = function(text)
            local ok = (text == "") or ns.TimeInWindow(text) ~= nil
            qi:SetError(not ok)
            if ok then ns.Set("dndSchedule", text) end
        end
        p:Custom(qh, 62)
        p:AddRefresher(function()
            if not qi.box:HasFocus() then qi:SetText(HideChatDB.dndSchedule or ""); qi:SetError(false) end
        end)

        p:Header(L["Muted senders"])
        p:Note(L["Messages from these names are logged but never alert or count as unread."], 28)
        ListEditor(p, "mutedSenders", L["Add name..."])

        p:Header(L["Keywords"])
        p:Switch(L["Highlight my character name"], nil, "keywordOwnName")
        p:Switch(L["Alert on keyword"], L["A match raises an alert even if its category is not set to Alert."], "keywordAlert")
        p:Switch(L["Play a distinct sound on keyword"], nil, "keywordSound")
        UI.Depends(p:Choice(L["Keyword sound"], nil, "mentionSound", soundOptions, function(v) ns.PlaySoundKey(v) end),
            function() return HideChatDB.keywordSound end)
        p:Switch(L["Peek at the chat on keyword"], L["Briefly fades the chat in when a keyword is mentioned."], "keywordReveal")
        UI.Depends(p:Slider(L["Peek duration"], nil, "keywordRevealTime", function(v) return v .. "s" end),
            function() return HideChatDB.keywordReveal end)

        ListEditor(p, "keywords", L["Add keyword..."])

        -------------------------------------------------------------------
        p:Header(L["Message log"])
        p:Switch(L["Keep a message log"], L["Records the categories marked Log so you can read them later."], "logEnabled")
        UI.Depends(p:Slider(L["Log size"], L["How many messages are kept (oldest are dropped)."], "logSize", function(v) return tostring(v) end),
            function() return HideChatDB.logEnabled end)
        p:Switch(L["Mark messages read when the chat is shown"], nil, "logAutoRead")
        p:Switch(L["Keep the log between sessions"], L["Stores up to 100 recent messages in your saved variables (privacy: they are written to disk)."], "logPersist")
        p:Buttons({
            { L["Open message log"], 150, function() ns.OpenLog() end, "accent" },
            { L["Clear"], 90, function() ns.ClearLog() end, "danger" },
        }, 6)
    end,
})
