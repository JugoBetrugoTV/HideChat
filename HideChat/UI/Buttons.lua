local addonName, ns = ...
local L = ns.L

local btn         -- toggle button
local minimapBtn  -- minimap button
local sct = ns.sct

---------------------------------------------------------------------------
-- THEME
---------------------------------------------------------------------------
local TEAL    = { 0.18, 0.83, 0.75 }   -- accent fallback
local CORAL   = { 0.95, 0.40, 0.40 }   -- hidden state
local AMBER   = { 0.98, 0.75, 0.15 }   -- attention (whisper blink)
local SLATE   = { 0.10, 0.12, 0.16 }   -- dark bg

-- Colorblind-safe alternatives (high contrast, blue/orange)
local CB_VISIBLE = { 0.20, 0.60, 1.00 }
local CB_HIDDEN  = { 1.00, 0.55, 0.00 }
local CB_WHISPER = { 1.00, 1.00, 0.20 }

-- The "visible" colour follows the accent chosen in the settings; hidden
-- (coral) and attention (amber) stay as semantic state colours.
local function GetColors()
    if HideChatDB and HideChatDB.colorblind then
        return CB_VISIBLE, CB_HIDDEN, CB_WHISPER
    end
    local visible = (ns.GetAccentColor and ns.GetAccentColor()) or TEAL
    return visible, CORAL, AMBER
end
ns.GetStateColors = GetColors

---------------------------------------------------------------------------
-- Helper: create a floating chat-bubble icon with shadow + shine
-- Colorblind mode adds a shape indicator (square=hidden, circle=visible)
---------------------------------------------------------------------------
local function CreateBubble(parent, s, compact, lift)
    local p = {}
    local yOff  = compact and (lift or 0) or (s * 0.06)   -- vertical lift
    local shOff = compact and 0.5 or 1           -- shadow x-shift
    local shAlp = compact and 0.30 or 0.45       -- shadow alpha

    -- Drop shadow
    p.sBod = parent:CreateTexture(nil, "BACKGROUND", nil, 1)
    p.sBod:SetSize(s * 0.72, s * 0.46)
    p.sBod:SetPoint("CENTER", parent, "CENTER", shOff, yOff - 0.5)
    sct(p.sBod, 0, 0, 0, shAlp)
    p.sTail = parent:CreateTexture(nil, "BACKGROUND", nil, 1)
    p.sTail:SetSize(s * 0.22, s * 0.17)
    p.sTail:SetPoint("TOPLEFT", p.sBod, "BOTTOMLEFT", s * 0.12, 1)
    sct(p.sTail, 0, 0, 0, shAlp)

    -- Main body
    p.body = parent:CreateTexture(nil, "ARTWORK", nil, 0)
    p.body:SetSize(s * 0.70, s * 0.44)
    p.body:SetPoint("CENTER", parent, "CENTER", 0, yOff)

    -- Tail
    p.tail = parent:CreateTexture(nil, "ARTWORK", nil, 0)
    p.tail:SetSize(s * 0.20, s * 0.15)
    p.tail:SetPoint("TOPLEFT", p.body, "BOTTOMLEFT", s * 0.10, 1)

    -- Top shine (subtle highlight strip)
    p.shine = parent:CreateTexture(nil, "ARTWORK", nil, 1)
    p.shine:SetSize(s * 0.60, s * 0.07)
    p.shine:SetPoint("TOP", p.body, "TOP", 0, -1)
    sct(p.shine, 1, 1, 1, compact and 0.12 or 0.18)

    -- Three dots (default) / shape indicator for colorblind
    p.dots = {}
    local dotSz = math.max(3, s * 0.11)
    local space  = s * 0.19
    for i = -1, 1 do
        local d = parent:CreateTexture(nil, "ARTWORK", nil, 2)
        d:SetSize(dotSz, dotSz)
        d:SetPoint("CENTER", p.body, "CENTER", i * space, -0.5)
        p.dots[#p.dots + 1] = d
    end

    -- Colorblind shape indicator (overlaid, hidden by default)
    p.cbIndicator = parent:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    p.cbIndicator:SetPoint("CENTER", p.body, "CENTER", 0, -0.5)
    p.cbIndicator:SetText("")
    p.cbIndicator:Hide()

    return p
end

local function ColorBubble(p, r, g, b, a, dr, dg, db)
    sct(p.body, r, g, b, a)
    sct(p.tail, r, g, b, a)
    for _, d in ipairs(p.dots) do
        sct(d, dr or 0.06, dg or 0.08, db or 0.10, 1)
    end
end

-- Update colorblind shape indicator
local function UpdateCBIndicator(bubble, isHidden, isWhisper)
    if not bubble or not bubble.cbIndicator then return end
    if HideChatDB and HideChatDB.colorblind then
        -- Show shape: X when hidden, checkmark when visible, ! when whisper
        if isWhisper then
            bubble.cbIndicator:SetText("|cFFFFFF00!|r")
        elseif isHidden then
            bubble.cbIndicator:SetText("|cFFFFAAAAX|r")
        else
            bubble.cbIndicator:SetText("")
        end
        bubble.cbIndicator:Show()
        -- Hide dots in colorblind mode, show indicator instead
        for _, d in ipairs(bubble.dots) do d:Hide() end
    else
        bubble.cbIndicator:Hide()
        for _, d in ipairs(bubble.dots) do d:Show() end
    end
end


---------------------------------------------------------------------------
-- Unread badge
---------------------------------------------------------------------------
local function CreateBadge(parent, x, y)
    local b = CreateFrame("Frame", nil, parent)
    b:SetSize(16, 14)
    b:SetPoint("CENTER", parent, "TOPRIGHT", x, y)
    b:SetFrameLevel(parent:GetFrameLevel() + 6)
    local bg = b:CreateTexture(nil, "BACKGROUND"); bg:SetAllPoints()
    sct(bg, 0.86, 0.22, 0.22, 1)
    ns.UI.Border(b, 1, 1, 1, 0.35)
    b.text = b:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    b.text:SetPoint("CENTER", 0, 0)
    b:Hide()
    return b
end

local function SetBadge(b, n)
    if not b then return end
    if n and n > 0 and HideChatDB.buttonBadge then
        b.text:SetText(n > 99 and "99+" or tostring(n))
        b:SetWidth(math.max(16, b.text:GetStringWidth() + 8))
        b:Show()
    else
        b:Hide()
    end
end

---------------------------------------------------------------------------
-- ATTENTION BLINK  (a whisper / keyword arrived while hidden)
---------------------------------------------------------------------------
local blinkTicker, blinkState = nil, false

local function CurrentMode()
    if blinkState then return "attention" end
    return ns.isHidden and "hidden" or "visible"
end

function ns.StartBlink()
    if blinkTicker then return end
    ns._hasWhisper = true
    blinkState = false
    blinkTicker = C_Timer.NewTicker(0.5, function()
        blinkState = not blinkState
        ns.UpdateButton()
        ns.UpdateMinimap()
    end)
end

function ns.StopBlink()
    if blinkTicker then blinkTicker:Cancel(); blinkTicker = nil end
    blinkState = false
    ns.UpdateButton()
    ns.UpdateMinimap()
end

---------------------------------------------------------------------------
-- Shared tooltip and click behaviour
---------------------------------------------------------------------------
local function BuildTooltip(owner, anchor, short)
    GameTooltip:SetOwner(owner, anchor)
    local vis, hid, amber = GetColors()
    GameTooltip:AddLine("HideChat", vis[1], vis[2], vis[3])
    GameTooltip:AddLine(" ")
    if ns.isHidden then
        GameTooltip:AddLine(L["Status: Hidden"], hid[1], hid[2], hid[3])
    else
        GameTooltip:AddLine(L["Status: Visible"], vis[1], vis[2], vis[3])
    end

    local cm = ns.GetMode()
    GameTooltip:AddLine(L["Chat mode"] .. ": " .. (cm == "show" and L["Always shown"] or cm == "hide" and L["Always hidden"] or L["Automatic"]), 0.85, 0.85, 0.85)
    local labels = ns.ActiveReasonLabels()
    if #labels > 0 then
        GameTooltip:AddLine(L["Hidden by:"] .. " " .. table.concat(labels, ", "), 0.7, 0.7, 0.7, true)
    end

    if ns.IsDND() then GameTooltip:AddLine(L["Do not disturb is on."], amber[1], amber[2], amber[3]) end
    local unread = ns.GetUnread()
    if unread > 0 then
        GameTooltip:AddLine(string.format(L["%d unread"], unread), amber[1], amber[2], amber[3])
        local list, shown = ns.LogEntries(function(e) return e.unread end), 0
        for i = #list, 1, -1 do
            local e = list[i]
            if not e.secret and e.text then
                local body = e.text
                if ns.Trunc(body, 48) ~= body then body = ns.Trunc(body, 47) .. "..." end
                GameTooltip:AddLine("|cFF" .. ns.CatColorHex(e.cat) .. (e.name or "?") .. "|r: " .. body, 0.85, 0.85, 0.85)
                shown = shown + 1
                if shown >= 3 then break end
            end
        end
    elseif ns._hasWhisper then
        GameTooltip:AddLine(L["New whisper!"], amber[1], amber[2], amber[3])
    end

    GameTooltip:AddLine(" ")
    GameTooltip:AddLine(L["Left-click: Show / Hide / Automatic"], 0.8, 0.8, 0.8)
    GameTooltip:AddLine(L["Shift-click: Message log"], 0.8, 0.8, 0.8)
    GameTooltip:AddLine(L["Right-click: Settings"], 0.8, 0.8, 0.8)
    if ns._hasWhisper then
        GameTooltip:AddLine(L["Middle-click: Quick reply"], 0.8, 0.8, 0.8)
    end
    if short then
        GameTooltip:AddLine(L["Drag: Reposition"], 0.5, 0.5, 0.5)
    elseif not HideChatDB.lockButton then
        GameTooltip:AddLine(L["Drag: Move button"], 0.5, 0.5, 0.5)
    end
    GameTooltip:Show()
end

local function HandleClick(button)
    if button == "RightButton" then
        if ns.ToggleConfig then ns.ToggleConfig() end
    elseif button == "MiddleButton" then
        if ns._hasWhisper then ns.QuickReply() else HideChat_CycleMode() end
    elseif IsShiftKeyDown() then
        if ns.OpenLog then ns.OpenLog() end
    else
        HideChat_CycleMode()
    end
end

---------------------------------------------------------------------------
-- BUTTON VISUALS
--   pill   - state word + the reason below it, coloured border
--   bubble - the classic floating chat bubble
--   orb    - a small coloured light
-- All three are painted from one info table, so the settings can show live
-- previews that look exactly like the real button.
---------------------------------------------------------------------------
local UI = ns.UI
local STYLE_SIZE = { icon = { 32, 32 }, pill = { 124, 34 }, bubble = { 38, 32 }, orb = { 26, 26 } }
ns.BUTTON_STYLES = { "icon", "pill", "bubble", "orb" }

-- Icons offered for the "icon" style (all stock game icons).
ns.BUTTON_ICONS = {
    { "note",   "Interface\\Icons\\INV_Misc_Note_01" },
    { "letter", "Interface\\Icons\\INV_Letter_15" },
    { "book",   "Interface\\Icons\\INV_Misc_Book_09" },
    { "scroll", "Interface\\Icons\\INV_Scroll_03" },
    { "ghost",  "Interface\\Icons\\Spell_Nature_Invisibilty" },
    { "eye",    "Interface\\Icons\\INV_Misc_Eye_01" },
    { "bell",   "Interface\\Icons\\INV_Misc_Bell_01" },
    { "gear",   "Interface\\Icons\\INV_Misc_Gear_01" },
}

-- Texture for the icon style: a custom path / file ID wins over the presets.
function ns.ButtonIconTexture(key, custom)
    custom = custom or HideChatDB.buttonIconCustom
    if type(custom) == "string" and custom ~= "" then
        return tonumber(custom) or custom
    end
    key = key or HideChatDB.buttonIcon
    for _, e in ipairs(ns.BUTTON_ICONS) do
        if e[1] == key then return e[2] end
    end
    return ns.BUTTON_ICONS[1][2]
end

local function StateColor(mode)
    local vis, hid, att = GetColors()
    if mode == "attention" then return att end
    if mode == "hidden" then return hid end
    return vis
end

function ns.ButtonInfo()
    return {
        mode = CurrentMode(), chatMode = ns.GetMode(), hidden = ns.isHidden and true or false, unread = ns.GetUnread(),
        dnd = ns.IsDND(), reason = ns.ActiveReasonLabels()[1], pinned = ns.IsPinned(),
    }
end

local function BuildPill(parent)
    local f = CreateFrame("Frame", nil, parent)
    f:SetAllPoints(parent)
    local bg = f:CreateTexture(nil, "BACKGROUND"); bg:SetAllPoints()
    sct(bg, 0.045, 0.05, 0.065, 0.95)
    f.tint = f:CreateTexture(nil, "BACKGROUND", nil, 1); f.tint:SetAllPoints()
    f.edges = UI.Border(f, 0.4, 0.4, 0.4, 0.9)
    f.stripe = f:CreateTexture(nil, "ARTWORK"); f.stripe:SetWidth(3)
    f.stripe:SetPoint("TOPLEFT", 1, -1); f.stripe:SetPoint("BOTTOMLEFT", 1, 1)
    f.title = UI.BigText(f, 12)
    f.title:SetPoint("TOPLEFT", 12, -5)
    f.sub = f:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
    f.sub:SetPoint("TOPLEFT", 12, -20); f.sub:SetWidth(106)
    f.sub:SetJustifyH("LEFT"); f.sub:SetWordWrap(false)
    return f
end

local function PaintPill(f, info)
    local c = StateColor(info.mode)
    sct(f.tint, c[1], c[2], c[3], 0.10)
    UI.Recolor(f.edges, c[1], c[2], c[3], 0.65)
    sct(f.stripe, c[1], c[2], c[3], 1)
    local cm = info.chatMode or "auto"
    f.title:SetText(cm == "show" and L["Always shown"] or cm == "hide" and L["Always hidden"] or L["Automatic"])
    f.title:SetTextColor(c[1], c[2], c[3])
    local sub, warm = nil, false
    if info.unread > 0 then sub, warm = string.format(L["%d unread"], info.unread), true
    elseif info.dnd then sub = L["Do not disturb"]
    elseif cm == "auto" then sub = info.hidden and (info.reason or L["Hidden"]) or L["Visible"]
    else sub = "HideChat" end
    f.sub:SetText(sub)
    if warm then local _, _, amber = GetColors(); f.sub:SetTextColor(amber[1], amber[2], amber[3])
    else f.sub:SetTextColor(0.55, 0.58, 0.64) end
end

local function BuildIcon(parent)
    local f = CreateFrame("Frame", nil, parent)
    f:SetAllPoints(parent)
    local bg = f:CreateTexture(nil, "BACKGROUND"); bg:SetAllPoints(); sct(bg, 0.045, 0.05, 0.065, 0.95)
    f.edges = UI.Border(f, 0.4, 0.4, 0.4, 0.9)
    f.icon = f:CreateTexture(nil, "ARTWORK")
    f.icon:SetPoint("TOPLEFT", 3, -3); f.icon:SetPoint("BOTTOMRIGHT", -3, 3)
    f.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
    f.shade = f:CreateTexture(nil, "OVERLAY")
    f.shade:SetPoint("TOPLEFT", 3, -3); f.shade:SetPoint("BOTTOMRIGHT", -3, 3)
    f.mark = f:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    f.mark:SetPoint("BOTTOMRIGHT", -2, 2)
    return f
end

local function PaintIcon(f, info, iconKey, custom)
    local c = StateColor(info.mode)
    local ok = pcall(f.icon.SetTexture, f.icon, ns.ButtonIconTexture(iconKey, custom))
    if not ok then f.icon:SetTexture("Interface\\Icons\\INV_Misc_QuestionMark") end
    local hiddenLook = info.hidden and info.mode ~= "attention"
    pcall(f.icon.SetDesaturated, f.icon, hiddenLook and true or false)
    sct(f.shade, 0, 0, 0, hiddenLook and 0.45 or 0)
    UI.Recolor(f.edges, c[1], c[2], c[3], 0.95)
    -- A = automatic, X = hidden in colorblind mode
    if HideChatDB and HideChatDB.colorblind and info.hidden then
        f.mark:SetText("|cFFFFFFFFX|r")
    elseif (info.chatMode or "auto") == "auto" then
        f.mark:SetText("|c" .. string.format("FF%02x%02x%02x", c[1] * 255, c[2] * 255, c[3] * 255) .. "A|r")
    else
        f.mark:SetText("")
    end
end

local function BuildOrb(parent)
    local f = CreateFrame("Frame", nil, parent)
    f:SetAllPoints(parent)
    local bg = f:CreateTexture(nil, "BACKGROUND"); bg:SetAllPoints(); sct(bg, 0.045, 0.05, 0.065, 0.95)
    f.edges = UI.Border(f, 0.4, 0.4, 0.4, 0.9)
    f.fill = f:CreateTexture(nil, "ARTWORK")
    f.fill:SetPoint("TOPLEFT", 4, -4); f.fill:SetPoint("BOTTOMRIGHT", -4, 4)
    f.core = f:CreateTexture(nil, "OVERLAY"); f.core:SetSize(4, 4); f.core:SetPoint("CENTER")
    f.mark = f:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall"); f.mark:SetPoint("CENTER", 0, 0)
    return f
end

local function PaintOrb(f, info)
    local c = StateColor(info.mode)
    sct(f.fill, c[1], c[2], c[3], info.hidden and info.mode ~= "attention" and 0.45 or 0.95)
    UI.Recolor(f.edges, c[1], c[2], c[3], 0.9)
    if info.dnd then sct(f.core, 0.05, 0.06, 0.08, 1) else sct(f.core, 0, 0, 0, 0) end
    -- colorblind mode adds a shape cue: X while hidden
    if HideChatDB and HideChatDB.colorblind and info.hidden then
        f.mark:SetText("|cFF101418X|r")
    elseif (info.chatMode or "auto") == "auto" then
        f.mark:SetText("|cFF101418A|r")      -- A = automatic
    else
        f.mark:SetText("")
    end
end

local function SetBubbleShown(p, on)
    for _, t in ipairs({ p.sBod, p.sTail, p.body, p.tail, p.shine }) do t:SetShown(on) end
    for _, d in ipairs(p.dots) do d:SetShown(on) end
    if not on then p.cbIndicator:Hide() end
end

local function PaintBubble(p, info, big)
    local c = StateColor(info.mode)
    if info.mode == "attention" then
        ColorBubble(p, c[1], c[2], c[3], 1, 0.40, 0.28, 0.02)
        if big then sct(p.shine, 1, 1, 1, 0.25) end
    elseif info.hidden then
        ColorBubble(p, c[1], c[2], c[3], 0.65, 0.30, 0.10, 0.10)
        if big then sct(p.shine, 1, 1, 1, 0.10) end
    else
        ColorBubble(p, c[1], c[2], c[3], 1, 0.04, 0.20, 0.18)
        if big then sct(p.shine, 1, 1, 1, 0.22) end
    end
    UpdateCBIndicator(p, info.mode ~= "attention" and info.hidden, info.mode == "attention")
end

-- A stand-alone, non-interactive copy of one style (settings previews).
function ns.CreateButtonPreview(parent, style)
    local sz = STYLE_SIZE[style] or STYLE_SIZE.bubble
    local pv = CreateFrame("Frame", nil, parent)
    pv:SetSize(sz[1], sz[2])
    if style == "icon" then pv.iconv = BuildIcon(pv)
    elseif style == "pill" then pv.pill = BuildPill(pv)
    elseif style == "orb" then pv.orb = BuildOrb(pv)
    else pv.bubble = CreateBubble(pv, 36) end
    function pv:Paint(info)
        if self.iconv then PaintIcon(self.iconv, info)
        elseif self.pill then PaintPill(self.pill, info)
        elseif self.orb then PaintOrb(self.orb, info)
        else PaintBubble(self.bubble, info, true) end
    end
    pv:Paint(ns.ButtonInfo())
    return pv
end

---------------------------------------------------------------------------
-- TOGGLE BUTTON
---------------------------------------------------------------------------
local function ApplyButtonPosition()
    if not btn then return end
    local scale = HideChatDB.buttonScale or 1
    local pos = HideChatDB.buttonPos
    btn:ClearAllPoints()
    if pos and pos.point then
        -- offsets were stored in the button's own units at scale pos.s
        local k = (pos.s or 1) / scale
        btn:SetPoint(pos.point, UIParent, pos.relPoint or pos.point, (pos.x or 0) * k, (pos.y or 0) * k)
    else
        local d = ns.BUTTON_DEFAULT
        btn:SetPoint(d.point, UIParent, d.point, d.x / scale, d.y / scale)
    end
end

local function EffectiveStyle()
    local s = HideChatDB.buttonStyle or "pill"
    if btn and ((s == "icon" and not btn.iconv) or (s == "pill" and not btn.pill) or (s == "orb" and not btn.orb)) then return "bubble" end
    return s
end

local function ApplyStyle(b, style)
    local sz = STYLE_SIZE[style] or STYLE_SIZE.pill
    b:SetSize(sz[1], sz[2])
    SetBubbleShown(b.bubble, style == "bubble")
    if b.iconv then b.iconv:SetShown(style == "icon") end
    if b.pill then b.pill:SetShown(style == "pill") end
    if b.orb then b.orb:SetShown(style == "orb") end
    b.hl:ClearAllPoints()
    if style == "bubble" then
        b.hl:SetSize(28, 20); b.hl:SetPoint("CENTER", 0, 2)
    else
        b.hl:SetAllPoints(b)
    end
    b._style = style
end

function ns.InitButton()
    if btn then return end

    local b = CreateFrame("Button", "HideChatToggleButton", UIParent)
    b:SetSize(38, 32)
    b:SetFrameStrata("HIGH")
    b:SetClampedToScreen(true)

    b.hl = b:CreateTexture(nil, "HIGHLIGHT")
    sct(b.hl, 1, 1, 1, 0.08)
    b.bubble = CreateBubble(b, 36)
    b.badge  = CreateBadge(b, -2, -2)

    b:SetMovable(true); b:EnableMouse(true)
    b:RegisterForDrag("LeftButton"); b:RegisterForClicks("AnyUp")
    b:SetScript("OnDragStart", function(self)
        if not HideChatDB.lockButton then self:StartMoving() end
    end)
    b:SetScript("OnDragStop", function(self)
        self:StopMovingOrSizing()
        local pt, _, rel, x, y = self:GetPoint()
        HideChatDB.buttonPos = { point = pt, relPoint = rel, x = x, y = y, s = HideChatDB.buttonScale or 1 }
    end)
    b:SetScript("OnClick", function(_, button) HandleClick(button) end)
    b:SetScript("OnEnter", function(self)
        self._hover = true
        ns.UpdateButton()
        BuildTooltip(self, "ANCHOR_RIGHT", false)
    end)
    b:SetScript("OnLeave", function(self)
        self._hover = false
        GameTooltip:Hide()
        ns.UpdateButton()
    end)

    btn = b
    -- the extra styles are optional: if one cannot be built the bubble is used
    ns.SafeCall("pill button", function()
        b.pill = BuildPill(b); b.pill:SetFrameLevel(b:GetFrameLevel() + 1)
    end)
    ns.SafeCall("icon button", function()
        b.iconv = BuildIcon(b); b.iconv:SetFrameLevel(b:GetFrameLevel() + 1)
    end)
    ns.SafeCall("orb button", function()
        b.orb = BuildOrb(b); b.orb:SetFrameLevel(b:GetFrameLevel() + 1)
    end)
    ApplyStyle(b, EffectiveStyle())
    ApplyButtonPosition()
    ns.UpdateButton()
    ns.SafeCall("minimap button", ns.InitMinimapButton)
end

function ns.UpdateButton()
    if not btn then return end
    if HideChatDB.showButton then btn:Show() else btn:Hide(); return end

    local style = EffectiveStyle()
    local scale = HideChatDB.buttonScale or 1
    local restyle = btn._style ~= style
    if restyle then ApplyStyle(btn, style) end
    if restyle or math.abs(btn:GetScale() - scale) > 0.001 then
        btn:SetScale(scale)
        ApplyButtonPosition()
    end

    local info = ns.ButtonInfo()
    if style == "icon" then PaintIcon(btn.iconv, info)
    elseif style == "pill" then PaintPill(btn.pill, info)
    elseif style == "orb" then PaintOrb(btn.orb, info)
    else PaintBubble(btn.bubble, info, true) end
    SetBadge(btn.badge, style == "pill" and 0 or info.unread)

    -- optionally dim while nothing needs attention
    local alpha = HideChatDB.buttonOpacity or 1
    if HideChatDB.buttonFadeIdle and not btn._hover and info.unread == 0 and info.mode ~= "attention" then
        alpha = alpha * 0.35
    end
    btn:SetAlpha(alpha)

    if GameTooltip:IsOwned(btn) then BuildTooltip(btn, "ANCHOR_RIGHT", false) end
end

function ns.ResetButtonPos()
    if not btn then return end
    HideChatDB.buttonPos = nil
    ApplyButtonPosition()
end

---------------------------------------------------------------------------
-- MINIMAP BUTTON
---------------------------------------------------------------------------
local UpdateMinimapPosition
-- Minimap shapes, per quadrant: true = that quarter of the map is round,
-- false = it has a square corner. Quadrants: 1 bottom-right, 2 bottom-left,
-- 3 top-right, 4 top-left. Same table the minimap addons (SexyMap, ElvUI,
-- LibDBIcon) agree on through GetMinimapShape().
local MINIMAP_SHAPES = {
    ["ROUND"]                 = { true,  true,  true,  true  },
    ["SQUARE"]                = { false, false, false, false },
    ["CORNER-TOPLEFT"]        = { false, false, false, true  },
    ["CORNER-TOPRIGHT"]       = { false, false, true,  false },
    ["CORNER-BOTTOMLEFT"]     = { false, true,  false, false },
    ["CORNER-BOTTOMRIGHT"]    = { true,  false, false, false },
    ["SIDE-LEFT"]             = { false, true,  false, true  },
    ["SIDE-RIGHT"]            = { true,  false, true,  false },
    ["SIDE-TOP"]              = { false, false, true,  true  },
    ["SIDE-BOTTOM"]           = { true,  true,  false, false },
    ["TRICORNER-TOPLEFT"]     = { false, true,  true,  true  },
    ["TRICORNER-TOPRIGHT"]    = { true,  false, true,  true  },
    ["TRICORNER-BOTTOMLEFT"]  = { true,  true,  false, true  },
    ["TRICORNER-BOTTOMRIGHT"] = { true,  true,  true,  false },
}

-- The button sits completely outside the map: the distance from the map
-- centre is half the map, plus half the button, plus the configurable gap.
-- It is measured from the live minimap size, so bigger or smaller minimaps
-- (Edit Mode, ElvUI, SexyMap) keep the button on the outside as well.
UpdateMinimapPosition = function()
    if not minimapBtn then return end
    -- Parked on UIParent while the minimap is hidden (see Features.lua).
    if minimapBtn:GetParent() ~= Minimap then return end

    local angle = math.rad(HideChatDB.minimapPos or ns.MINIMAP_DEFAULT_ANGLE)
    local x, y, q = math.cos(angle), math.sin(angle), 1
    if x < 0 then q = q + 1 end
    if y > 0 then q = q + 2 end

    local shape = GetMinimapShape and GetMinimapShape() or "ROUND"
    local quad  = MINIMAP_SHAPES[shape] or MINIMAP_SHAPES.ROUND

    local mw, mh = Minimap:GetWidth(), Minimap:GetHeight()
    if not mw or mw < 10 then mw = 140 end
    if not mh or mh < 10 then mh = mw end

    local out = ns.MINIMAP_BUTTON_HALF + (HideChatDB.minimapOffset or ns.defaults.minimapOffset or 0)
    local w, h = mw / 2 + out, mh / 2 + out

    if quad[q] then
        x, y = x * w, y * h
    else
        -- Square corner: slide along the edge instead of cutting the corner
        local dw = math.sqrt(2 * w * w) - 10
        local dh = math.sqrt(2 * h * h) - 10
        x = math.max(-w, math.min(x * dw, w))
        y = math.max(-h, math.min(y * dh, h))
    end

    minimapBtn:ClearAllPoints()
    minimapBtn:SetPoint("CENTER", Minimap, "CENTER", x, y)
end


function ns.InitMinimapButton()
    if minimapBtn then return end

    -- Standard minimap-button geometry. The tracking-border ring is not
    -- centred inside its texture file - the art sits in the top-left part -
    -- so it is anchored TOPLEFT on a 31px button.
    local m = CreateFrame("Button", "HideChatMinimapButton", Minimap)
    m:SetSize(31, 31)
    m:SetFrameStrata("MEDIUM"); m:SetFrameLevel(8)
    m:SetClampedToScreen(true)

    local bg = m:CreateTexture(nil, "BACKGROUND")
    bg:SetSize(24, 24); bg:SetPoint("CENTER", m, "CENTER")
    if not pcall(bg.SetTexture, bg, 136467) then   -- Interface\Minimap\UI-Minimap-Background
        sct(bg, SLATE[1], SLATE[2], SLATE[3], 0.92)
    end

    m.bubble = CreateBubble(m, 20, true, 1)

    local ring = m:CreateTexture(nil, "OVERLAY")
    ring:SetSize(50, 50); ring:SetPoint("TOPLEFT", m, "TOPLEFT", 0, 0)
    pcall(ring.SetTexture, ring, 136430)            -- Interface\Minimap\MiniMap-TrackingBorder

    m.badge = CreateBadge(m, -1, -1)

    if not pcall(m.SetHighlightTexture, m, 136477) then   -- UI-Minimap-ZoomButton-Highlight
        local hl = m:CreateTexture(nil, "HIGHLIGHT")
        hl:SetSize(22, 22); hl:SetPoint("CENTER")
        sct(hl, 1, 1, 1, 0.12)
    end

    minimapBtn = m
    UpdateMinimapPosition()

    if Minimap.HookScript then
        Minimap:HookScript("OnSizeChanged", function() UpdateMinimapPosition() end)
    end

    minimapBtn:RegisterForDrag("LeftButton"); minimapBtn:RegisterForClicks("AnyUp")
    -- The per-frame handler is attached only while dragging.
    local function DragUpdate()
        local mx, my = Minimap:GetCenter()
        if not mx or not my then return end
        local cx, cy = GetCursorPosition()
        local s = Minimap:GetEffectiveScale()
        local atan2 = math.atan2 or math.atan   -- math.atan(y,x) is the 5.3+ form
        ns.SetQuiet("minimapPos", math.deg(atan2(cy / s - my, cx / s - mx)))
        UpdateMinimapPosition()
    end
    minimapBtn:SetScript("OnDragStart", function(self) self:SetScript("OnUpdate", DragUpdate) end)
    minimapBtn:SetScript("OnDragStop",  function(self) self:SetScript("OnUpdate", nil) end)

    minimapBtn:SetScript("OnClick", function(_, button) HandleClick(button) end)
    minimapBtn:SetScript("OnEnter", function(self) BuildTooltip(self, "ANCHOR_LEFT", true) end)
    minimapBtn:SetScript("OnLeave", function() GameTooltip:Hide() end)

    ns.UpdateMinimap()
end

function ns.ResetMinimapPos()
    if not minimapBtn then return end
    ns.Set("minimapPos", ns.MINIMAP_DEFAULT_ANGLE)
    UpdateMinimapPosition()
end

function ns.UpdateMinimap()
    if not minimapBtn then return end
    if HideChatDB.showMinimap then
        minimapBtn:Show(); UpdateMinimapPosition()
        SetBadge(minimapBtn.badge, ns.GetUnread())
        PaintBubble(minimapBtn.bubble, ns.ButtonInfo(), false)
        if GameTooltip:IsOwned(minimapBtn) then BuildTooltip(minimapBtn, "ANCHOR_LEFT", true) end
    else
        minimapBtn:Hide()
    end
end

---------------------------------------------------------------------------
-- Minimap fallback: park the button on the screen while the minimap is gone
-- (hidden by a UI addon), bring it back when the minimap returns.
---------------------------------------------------------------------------
local fallbackTicker
local function StartMinimapFallback()
    if fallbackTicker or not Minimap then return end
    local wasVisible = Minimap:IsVisible()
    fallbackTicker = C_Timer.NewTicker(2, function()
        if not HideChatDB.showMinimap or not minimapBtn then return end
        local visible = Minimap:IsVisible()
        if visible == wasVisible then return end
        wasVisible = visible
        if not visible then
            ns.SafeSetParent(minimapBtn, UIParent)
            minimapBtn:ClearAllPoints()
            minimapBtn:SetPoint("TOPRIGHT", UIParent, "TOPRIGHT", -20, -20)
        else
            ns.SafeSetParent(minimapBtn, Minimap)
            ns.UpdateMinimap()
        end
    end)
end

---------------------------------------------------------------------------
-- Wiring: the buttons follow the engine and the settings through callbacks.
---------------------------------------------------------------------------
local BUTTON_KEYS = {
    showButton = true, lockButton = true, buttonScale = true, buttonOpacity = true,
    buttonBadge = true, buttonStyle = true, buttonIcon = true, buttonIconCustom = true, buttonFadeIdle = true, chatMode = true, dnd = true, dndSchedule = true, showMinimap = true, minimapPos = true, minimapOffset = true,
    colorblind = true, accentColor = true,
}

local function RefreshAll()
    ns.UpdateButton(); ns.UpdateMinimap()
end

function ns.InitButtons()
    ns.InitButton()
    StartMinimapFallback()
    -- quiet hours start and end without any event: re-read the state every minute
    C_Timer.NewTicker(60, function()
        if (HideChatDB.dndSchedule or "") ~= "" then RefreshAll() end
    end)
    ns.RegisterCallback("Buttons", "STATE_CHANGED", function(hidden)
        if not hidden then ns.StopBlink() else RefreshAll() end
    end)
    ns.RegisterCallback("Buttons", "UNREAD_CHANGED", RefreshAll)
    ns.RegisterCallback("Buttons", "REASONS_CHANGED", function()
        if (btn and GameTooltip:IsOwned(btn)) or (minimapBtn and GameTooltip:IsOwned(minimapBtn)) then
            RefreshAll()
        end
    end)
    ns.RegisterCallback("Buttons", "ACCENT_CHANGED", RefreshAll)
    ns.RegisterCallback("Buttons", "MODE_CHANGED", RefreshAll)
    ns.RegisterCallback("Buttons", "PROFILE_CHANGED", RefreshAll)
    ns.RegisterCallback("Buttons", "SETTING_CHANGED", function(key)
        if BUTTON_KEYS[key] then RefreshAll() end
    end)
end
