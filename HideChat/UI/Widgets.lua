local addonName, ns = ...
local L = ns.L
local sct = ns.sct

---------------------------------------------------------------------------
-- UI toolkit: theme, primitives, option rows and the page layout engine.
-- Everything the settings window, the log window and the dialogs are made of.
---------------------------------------------------------------------------
local UI = {}
ns.UI = UI

local PAD = 16
UI.PAD = PAD
UI.PAGEW = 640

---------------------------------------------------------------------------
-- Theme
---------------------------------------------------------------------------
local C = {
    accent    = { 0.18, 0.83, 0.75 },
    accentLo  = { 0.10, 0.40, 0.35 },
    bg        = { 0.039, 0.043, 0.055 },
    panel     = { 0.050, 0.055, 0.070 },
    titleBg   = { 0.028, 0.031, 0.040 },
    sidebarBg = { 0.031, 0.035, 0.045 },
    rowBg     = { 0.072, 0.079, 0.097 },
    cardBg    = { 0.060, 0.066, 0.082 },
    navActive = { 0.098, 0.145, 0.155 },
    border    = { 0.125, 0.138, 0.165 },
    hairline  = { 0.155, 0.168, 0.205 },
    trackOff  = { 0.145, 0.155, 0.190 },
    knobOff   = { 0.48,  0.50,  0.56  },
    text      = { 0.90,  0.92,  0.95  },
    dim       = { 0.48,  0.51,  0.57  },
    danger    = { 0.88,  0.38,  0.38  },
    warn      = { 0.88,  0.63,  0.19  },
    ok        = { 0.36,  0.80,  0.50  },
    btnBg     = { 0.105, 0.115, 0.140 },
    btnBrd    = { 0.185, 0.200, 0.240 },
}
UI.C = C

local HEX = {
    accent = "FF2DD4BF",
    dim    = "FF7A828F",
    dim2   = "FF555C66",
    dim3   = "FF454B54",
    danger = "FFE06666",
    warn   = "FFE0A030",
    ok     = "FF5CCC80",
    white  = "FFFFFFFF",
    text   = "FFC9CED8",
}
UI.HEX = HEX

UI.ACCENTS = {
    { key = "teal",   name = "Teal",   hex = "FF2DD4BF", rgb = { 0.18, 0.83, 0.75 }, lo = { 0.10, 0.40, 0.35 } },
    { key = "gold",   name = "Gold",   hex = "FFF2C040", rgb = { 0.95, 0.75, 0.25 }, lo = { 0.40, 0.31, 0.10 } },
    { key = "violet", name = "Violet", hex = "FFA875F2", rgb = { 0.66, 0.45, 0.95 }, lo = { 0.28, 0.18, 0.42 } },
    { key = "blue",   name = "Blue",   hex = "FF4D9EFA", rgb = { 0.30, 0.62, 0.98 }, lo = { 0.12, 0.26, 0.42 } },
    { key = "rose",   name = "Rose",   hex = "FFF2618C", rgb = { 0.95, 0.38, 0.55 }, lo = { 0.42, 0.16, 0.24 } },
    { key = "green",  name = "Green",  hex = "FF66D973", rgb = { 0.40, 0.85, 0.45 }, lo = { 0.16, 0.38, 0.20 } },
}

function UI.AccentByKey(key)
    for _, a in ipairs(UI.ACCENTS) do if a.key == key then return a end end
    return UI.ACCENTS[1]
end

function ns.GetAccentColor()
    return UI.AccentByKey(HideChatDB and HideChatDB.accentColor or "teal").rgb
end

-- Anything that carries the accent colour registers a function that applies
-- it; switching the accent re-runs them all, no rebuild needed.
local themed = {}
function UI.Themed(fn)
    themed[#themed + 1] = fn
    fn()
    return fn
end

function UI.SetAccent(key)
    local a = UI.AccentByKey(key)
    C.accent[1],   C.accent[2],   C.accent[3]   = a.rgb[1], a.rgb[2], a.rgb[3]
    C.accentLo[1], C.accentLo[2], C.accentLo[3] = a.lo[1],  a.lo[2],  a.lo[3]
    C.navActive[1] = a.rgb[1] * 0.16 + 0.045
    C.navActive[2] = a.rgb[2] * 0.16 + 0.045
    C.navActive[3] = a.rgb[3] * 0.16 + 0.045
    HEX.accent = a.hex
    ns.accentHex = a.hex
    for _, fn in ipairs(themed) do pcall(fn) end
    ns.Fire("ACCENT_CHANGED")
end

---------------------------------------------------------------------------
-- Drawing helpers
---------------------------------------------------------------------------
-- Four edge textures; returned so callers can recolour the outline.
function UI.Border(f, r, g, b, a, inset)
    if type(r) == "table" then a, r, g, b = g, r[1], r[2], r[3] end
    inset = inset or 0
    local edges = {}
    local function Edge(w, h, p1, x1, y1, p2, x2, y2)
        local t = f:CreateTexture(nil, "BORDER")
        sct(t, r, g, b, a or 0.5)
        if w then t:SetWidth(w) end
        if h then t:SetHeight(h) end
        t:SetPoint(p1, x1 * inset, y1 * inset)
        t:SetPoint(p2, x2 * inset, y2 * inset)
        edges[#edges + 1] = t
    end
    Edge(nil, 1, "TOPLEFT",    1, -1, "TOPRIGHT",    -1, -1)
    Edge(nil, 1, "BOTTOMLEFT", 1,  1, "BOTTOMRIGHT", -1,  1)
    Edge(1, nil, "TOPLEFT",    1, -1, "BOTTOMLEFT",   1,  1)
    Edge(1, nil, "TOPRIGHT",  -1, -1, "BOTTOMRIGHT", -1,  1)
    return edges
end

local function Recolor(edges, r, g, b, a)
    for _, e in ipairs(edges) do sct(e, r, g, b, a) end
end
UI.Recolor = Recolor

-- A filled, outlined panel.
function UI.Panel(parent, bg, bgAlpha, border, borderAlpha)
    local f = CreateFrame("Frame", nil, parent)
    local t = f:CreateTexture(nil, "BACKGROUND")
    t:SetAllPoints()
    sct(t, bg or C.cardBg, bgAlpha or 1)
    f.bg = t
    f.edges = UI.Border(f, border or C.hairline, borderAlpha or 0.8)
    return f
end

local FONT = STANDARD_TEXT_FONT or "Fonts\\FRIZQT__.TTF"
UI.FONT = FONT

function UI.Text(parent, template, text, justify)
    local fs = parent:CreateFontString(nil, "OVERLAY", template or "GameFontHighlight")
    if text then fs:SetText(text) end
    fs:SetJustifyH(justify or "LEFT")
    return fs
end

-- Big numbers / titles: locale-correct standard font at any size.
function UI.BigText(parent, size, r, g, b)
    local fs = parent:CreateFontString(nil, "OVERLAY")
    fs:SetFont(FONT, size, "")
    fs:SetTextColor(r or 0.95, g or 0.96, b or 0.98)
    fs:SetJustifyH("LEFT")
    return fs
end

---------------------------------------------------------------------------
-- Button  (style: "default" | "accent" | "danger")
---------------------------------------------------------------------------
function UI.Button(parent, label, w, onClick, style, h)
    style = style or "default"
    local b = CreateFrame("Button", nil, parent)
    b:SetSize(w, h or 28)

    local bg = b:CreateTexture(nil, "BACKGROUND"); bg:SetAllPoints()
    local edges = UI.Border(b, C.btnBrd, 0.7)
    local hl = b:CreateTexture(nil, "HIGHLIGHT"); hl:SetAllPoints()
    local t = b:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    t:SetPoint("CENTER")
    b.label, b._style = t, style

    local function Paint()
        if style == "accent" then
            sct(bg, C.accent[1], C.accent[2], C.accent[3], 0.16)
            Recolor(edges, C.accent[1], C.accent[2], C.accent[3], 0.45)
            sct(hl, C.accent[1], C.accent[2], C.accent[3], 0.14)
            t:SetTextColor(C.accent[1], C.accent[2], C.accent[3])
        elseif style == "danger" then
            sct(bg, 0.22, 0.09, 0.09, 0.85)
            Recolor(edges, 0.45, 0.18, 0.18, 0.55)
            sct(hl, C.danger[1], C.danger[2], C.danger[3], 0.14)
            t:SetTextColor(C.danger[1], C.danger[2], C.danger[3])
        else
            sct(bg, C.btnBg, 0.95)
            Recolor(edges, C.btnBrd[1], C.btnBrd[2], C.btnBrd[3], 0.7)
            sct(hl, 1, 1, 1, 0.06)
            t:SetTextColor(C.text[1], C.text[2], C.text[3])
        end
    end
    UI.Themed(Paint)

    function b:SetLabel(text) t:SetText(text) end
    function b:SetEnabledLook(on)
        if on then self:Enable(); self:SetAlpha(1) else self:Disable(); self:SetAlpha(0.4) end
    end
    b:SetLabel(label)
    if onClick then b:SetScript("OnClick", onClick) end
    return b
end

---------------------------------------------------------------------------
-- Chip: small toggle pill. getter() -> bool, setter(bool)
---------------------------------------------------------------------------
function UI.Chip(parent, label, getter, setter)
    local c = CreateFrame("Button", nil, parent)
    c:SetHeight(26)
    local bg = c:CreateTexture(nil, "BACKGROUND"); bg:SetAllPoints()
    local edges = UI.Border(c, C.hairline, 0.9)
    local hl = c:CreateTexture(nil, "HIGHLIGHT"); hl:SetAllPoints()
    sct(hl, 1, 1, 1, 0.06)
    local t = c:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    t:SetPoint("CENTER"); t:SetText(label)
    c:SetWidth(math.max(52, t:GetStringWidth() + 24))
    c._enabled = true
    c.label = t

    function c:SetLabel(text)
        t:SetText(text)
        self:SetWidth(math.max(52, t:GetStringWidth() + 24))
    end

    function c:Render()
        local on = getter()
        local a = self._enabled and 1 or 0.4
        if on then
            sct(bg, C.accent[1], C.accent[2], C.accent[3], 0.2 * a)
            t:SetTextColor(C.accent[1], C.accent[2], C.accent[3], a)
            Recolor(edges, C.accent[1], C.accent[2], C.accent[3], 0.6 * a)
        else
            sct(bg, C.btnBg[1], C.btnBg[2], C.btnBg[3], 0.9 * a)
            t:SetTextColor(C.dim[1], C.dim[2], C.dim[3], a)
            Recolor(edges, C.hairline[1], C.hairline[2], C.hairline[3], 0.9 * a)
        end
    end
    function c:SetOptionEnabled(on)
        self._enabled = on and true or false
        if on then self:Enable() else self:Disable() end
        self:Render()
    end
    c:SetScript("OnClick", function(self)
        if not self._enabled then return end
        setter(not getter())
        self:Render()
    end)
    UI.Themed(function() c:Render() end)
    return c
end

---------------------------------------------------------------------------
-- Text input
---------------------------------------------------------------------------
function UI.Input(parent, w, h, placeholder)
    local f = CreateFrame("Frame", nil, parent)
    f:SetSize(w, h or 28)
    local bg = f:CreateTexture(nil, "BACKGROUND"); bg:SetAllPoints()
    sct(bg, 0.035, 0.038, 0.048, 1)
    local edges = UI.Border(f, C.btnBrd, 0.8)

    local eb = CreateFrame("EditBox", nil, f)
    eb:SetPoint("TOPLEFT", 8, -2); eb:SetPoint("BOTTOMRIGHT", -8, 2)
    eb:SetFontObject("GameFontHighlightSmall")
    eb:SetAutoFocus(false)
    eb:SetMaxLetters(40)
    f.box = eb

    local ph = f:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
    ph:SetPoint("LEFT", 9, 0)
    ph:SetText(placeholder or "")

    local function SyncPlaceholder()
        if eb:GetText() == "" and not eb:HasFocus() then ph:Show() else ph:Hide() end
    end
    eb:SetScript("OnEditFocusGained", function()
        Recolor(edges, C.accent[1], C.accent[2], C.accent[3], 0.8); SyncPlaceholder()
    end)
    eb:SetScript("OnEditFocusLost", function()
        Recolor(edges, C.btnBrd[1], C.btnBrd[2], C.btnBrd[3], 0.8); SyncPlaceholder()
    end)
    eb:SetScript("OnEscapePressed", function(self) self:ClearFocus() end)
    eb:SetScript("OnEnterPressed", function(self)
        if f.onEnter then f.onEnter(self:GetText(), self) end
        self:ClearFocus()
    end)
    eb:SetScript("OnTextChanged", function(self, user)
        SyncPlaceholder()
        if user and f.onChange then f.onChange(self:GetText(), self) end
    end)

    function f:SetText(t) eb:SetText(t or ""); SyncPlaceholder() end
    function f:SetPlaceholder(t) ph:SetText(t or "") end
    function f:SetError(on)
        f._error = on and true or false
        if on then Recolor(edges, C.danger[1], C.danger[2], C.danger[3], 0.9)
        else Recolor(edges, C.btnBrd[1], C.btnBrd[2], C.btnBrd[3], 0.8) end
    end
    function f:GetText() return eb:GetText() end
    SyncPlaceholder()
    return f
end

---------------------------------------------------------------------------
-- Dropdown: a button that opens a list.  options = { {value, label}, ... }
---------------------------------------------------------------------------
local openMenu
local function CloseMenu()
    if openMenu then openMenu:Hide(); openMenu = nil end
end
UI.CloseMenu = CloseMenu

function UI.Dropdown(parent, w, getOptions, getValue, onSelect)
    local d = UI.Button(parent, "", w, nil, "default", 28)
    d.label:ClearAllPoints(); d.label:SetPoint("LEFT", 10, 0)
    local arrow = d:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    arrow:SetPoint("RIGHT", -10, 0); arrow:SetText("v")
    local menu, catcher, rows

    local function Refresh()
        local cur = getValue()
        for _, o in ipairs(getOptions()) do
            if o[1] == cur then d:SetLabel(o[2]); return end
        end
        d:SetLabel("?")
    end
    d.Refresh = Refresh

    local function Build()
        local opts = getOptions()
        if not menu then
            catcher = CreateFrame("Button", nil, UIParent)
            catcher:SetAllPoints(UIParent)
            catcher:SetFrameStrata("FULLSCREEN")
            catcher:SetScript("OnClick", CloseMenu)
            catcher:Hide()
            menu = CreateFrame("Frame", nil, UIParent)
            menu:SetFrameStrata("FULLSCREEN_DIALOG")
            menu:EnableMouse(true)
            local bg = menu:CreateTexture(nil, "BACKGROUND"); bg:SetAllPoints(); sct(bg, C.bg, 0.98)
            UI.Border(menu, C.border, 1)
            menu:SetScript("OnHide", function() catcher:Hide() end)
            menu:SetScript("OnShow", function() catcher:Show() end)
            rows = {}
        end
        for _, r in ipairs(rows) do r:Hide() end
        local h = 4
        for i, o in ipairs(opts) do
            local r = rows[i]
            if not r then
                r = CreateFrame("Button", nil, menu)
                r:SetHeight(24)
                local hl = r:CreateTexture(nil, "HIGHLIGHT"); hl:SetAllPoints(); sct(hl, 1, 1, 1, 0.08)
                r.sel = r:CreateTexture(nil, "BACKGROUND"); r.sel:SetAllPoints()
                r.text = r:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
                r.text:SetPoint("LEFT", 10, 0)
                rows[i] = r
            end
            r:ClearAllPoints()
            r:SetPoint("TOPLEFT", 2, -h); r:SetPoint("TOPRIGHT", -2, -h)
            r.text:SetText(o[2])
            if o[1] == getValue() then sct(r.sel, C.accent[1], C.accent[2], C.accent[3], 0.18)
            else sct(r.sel, 0, 0, 0, 0) end
            r:SetScript("OnClick", function() CloseMenu(); onSelect(o[1]); Refresh() end)
            r:Show()
            h = h + 24
        end
        menu:SetSize(w, h + 4)
    end

    d:SetScript("OnClick", function(self)
        if openMenu then CloseMenu(); return end
        Build()
        menu:ClearAllPoints()
        menu:SetPoint("TOPLEFT", self, "BOTTOMLEFT", 0, -2)
        menu:SetScale(self:GetEffectiveScale() / UIParent:GetEffectiveScale())
        menu:Show(); menu:Raise()
        openMenu = menu
    end)
    Refresh()
    return d
end

---------------------------------------------------------------------------
-- Segmented control: options = { {value, label}, ... }
---------------------------------------------------------------------------
function UI.Segmented(parent, options, onSelect)
    local seg = CreateFrame("Frame", nil, parent)
    seg:SetHeight(26)
    seg._btns, seg._options = {}, options
    local totalW = 0
    for i, opt in ipairs(options) do
        local b = CreateFrame("Button", nil, seg)
        b:SetHeight(26)
        local bg = b:CreateTexture(nil, "BACKGROUND"); bg:SetAllPoints()
        local edges = UI.Border(b, C.hairline, 0.9)
        local hl = b:CreateTexture(nil, "HIGHLIGHT"); hl:SetAllPoints(); sct(hl, 1, 1, 1, 0.06)
        local t = b:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
        t:SetPoint("CENTER"); t:SetText(opt[2])
        local w = math.max(48, t:GetStringWidth() + 22)
        b:SetWidth(w)
        b:SetPoint("LEFT", seg, "LEFT", totalW, 0)
        totalW = totalW + w - 1
        b._bg, b._t, b._edges, b._value = bg, t, edges, opt[1]
        b:SetScript("OnClick", function(self)
            if not seg._enabled then return end
            if onSelect then onSelect(self._value) end
            seg:SetValue(self._value)
        end)
        seg._btns[i] = b
    end
    seg:SetWidth(totalW + 1)
    seg._enabled = true

    function seg:Render()
        local a = self._enabled and 1 or 0.4
        for _, b in ipairs(self._btns) do
            if b._value == self._value then
                sct(b._bg, C.accent[1], C.accent[2], C.accent[3], 0.22 * a)
                b._t:SetTextColor(C.accent[1], C.accent[2], C.accent[3], a)
                Recolor(b._edges, C.accent[1], C.accent[2], C.accent[3], 0.6 * a)
            else
                sct(b._bg, C.btnBg[1], C.btnBg[2], C.btnBg[3], 0.9 * a)
                b._t:SetTextColor(C.dim[1], C.dim[2], C.dim[3], a)
                Recolor(b._edges, C.hairline[1], C.hairline[2], C.hairline[3], 0.9 * a)
            end
        end
    end
    function seg:SetValue(v) self._value = v; self:Render() end
    function seg:SetOptionEnabled(on) self._enabled = on and true or false; self:Render() end
    UI.Themed(function() seg:Render() end)
    return seg
end

---------------------------------------------------------------------------
-- Modal-ish text dialog: shows (and optionally edits) a long string.
-- Used for export strings, import and the diagnostics report.
---------------------------------------------------------------------------
local dialog
function UI.ShowText(opts)
    if not dialog then
        local d = CreateFrame("Frame", "HideChatTextDialog", UIParent)
        d:SetSize(560, 360)
        d:SetPoint("CENTER")
        d:SetFrameStrata("FULLSCREEN_DIALOG")
        d:EnableMouse(true); d:SetMovable(true); d:SetClampedToScreen(true)
        d:RegisterForDrag("LeftButton")
        d:SetScript("OnDragStart", d.StartMoving)
        d:SetScript("OnDragStop", d.StopMovingOrSizing)
        local bg = d:CreateTexture(nil, "BACKGROUND"); bg:SetAllPoints(); sct(bg, C.bg, 0.98)
        UI.Border(d, C.border, 1)
        d.title = UI.Text(d, "GameFontNormalLarge"); d.title:SetPoint("TOPLEFT", 16, -14)
        d.hint = UI.Text(d, "GameFontDisableSmall"); d.hint:SetPoint("TOPLEFT", 16, -38)
        d.hint:SetWidth(528)

        local sf = CreateFrame("ScrollFrame", nil, d)
        sf:SetPoint("TOPLEFT", 16, -62); sf:SetPoint("BOTTOMRIGHT", -16, 52)
        local sbg = sf:CreateTexture(nil, "BACKGROUND")
        sbg:SetPoint("TOPLEFT", -4, 4); sbg:SetPoint("BOTTOMRIGHT", 4, -4)
        sct(sbg, 0.03, 0.033, 0.042, 1)
        local eb = CreateFrame("EditBox", nil, sf)
        eb:SetMultiLine(true)
        eb:SetFontObject("GameFontHighlightSmall")
        eb:SetAutoFocus(false)
        eb:SetMaxLetters(20000)
        eb:SetWidth(520)
        sf:SetScrollChild(eb)
        sf:EnableMouseWheel(true)
        sf:SetScript("OnMouseWheel", function(self, delta)
            local cur = self:GetVerticalScroll()
            local max = math.max(eb:GetHeight() - self:GetHeight(), 0)
            self:SetVerticalScroll(math.max(0, math.min(max, cur - delta * 40)))
        end)
        eb:SetScript("OnEscapePressed", function(self) self:ClearFocus(); d:Hide() end)
        local measure = d:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
        measure:SetWidth(520); measure:SetWordWrap(true); measure:Hide()
        local function Resize()
            measure:SetText(eb:GetText() ~= "" and eb:GetText() or " ")
            eb:SetHeight(math.max(measure:GetStringHeight() + 20, sf:GetHeight()))
        end
        eb:SetScript("OnTextChanged", function(self, user)
            Resize()
            if d.readOnly and user and d.fixedText then self:SetText(d.fixedText) end
        end)
        d.edit, d.scroll, d.Resize = eb, sf, Resize

        d.ok = UI.Button(d, "OK", 120, function()
            local fn = d.onAccept
            local text = eb:GetText()
            d:Hide()
            if fn then fn(text) end
        end, "accent")
        d.ok:SetPoint("BOTTOMRIGHT", -16, 14)
        d.close = UI.Button(d, L["Cancel"], 100, function() d:Hide() end)
        d.close:SetPoint("RIGHT", d.ok, "LEFT", -8, 0)
        table.insert(UISpecialFrames, "HideChatTextDialog")
        d:Hide()
        dialog = d
    end
    local d = dialog
    d.title:SetText(opts.title or "")
    d.hint:SetText(opts.hint or "")
    d.readOnly  = opts.readOnly and true or false
    d.fixedText = opts.readOnly and (opts.text or "") or nil
    d.onAccept  = opts.onAccept
    d.edit:SetText(opts.text or "")
    d.ok:SetLabel(opts.acceptLabel or L["OK"])
    if opts.onAccept then d.close:Show() else d.close:Hide() end
    d:Show()
    d.Resize()
    d.scroll:SetVerticalScroll(0)
    d.edit:SetFocus()
    if opts.readOnly or opts.selectAll then d.edit:HighlightText() end
end

---------------------------------------------------------------------------
-- Option rows and the page layout engine
---------------------------------------------------------------------------
local CARD_PAD = 4

-- Every keyed row is remembered: the settings search finds them by label and
-- "reset this page" knows which keys belong to it.
UI.registry = {}
UI.pages = {}

local PageMixin = {}

local function AddItem(page, f, h, gapTop, gapBottom, kind)
    page._items[#page._items + 1] = { f = f, h = h, top = gapTop or 0, bot = gapBottom or 0, kind = kind }
    return f
end

local function GetCard(page, idx)
    page._cards = page._cards or {}
    local c = page._cards[idx]
    if not c then
        c = CreateFrame("Frame", nil, page)
        c:SetFrameLevel(page:GetFrameLevel())
        local bg = c:CreateTexture(nil, "BACKGROUND"); bg:SetAllPoints()
        sct(bg, C.rowBg, 0.85)
        local shine = c:CreateTexture(nil, "ARTWORK")
        shine:SetHeight(1)
        shine:SetPoint("TOPLEFT", 1, -1); shine:SetPoint("TOPRIGHT", -1, -1)
        sct(shine, 1, 1, 1, 0.035)
        UI.Border(c, C.hairline, 0.85)
        page._cards[idx] = c
    end
    return c
end

function PageMixin:Layout()
    local y = -12
    local group, cardIdx = nil, 0
    local function CloseGroup()
        if not group then return end
        y = y - CARD_PAD
        cardIdx = cardIdx + 1
        local card = GetCard(self, cardIdx)
        card:ClearAllPoints()
        card:SetPoint("TOPLEFT",  self, "TOPLEFT",  PAD,  group.top)
        card:SetPoint("TOPRIGHT", self, "TOPRIGHT", -PAD, group.top)
        card:SetHeight(group.top - y)
        card:Show()
        for i, row in ipairs(group.rows) do
            if row._div then
                if i == #group.rows then row._div:Hide() else row._div:Show() end
            end
        end
        group = nil
    end

    for idx, it in ipairs(self._items) do
        if it.kind then CloseGroup() end
        local gap = it.top
        if idx == 1 or (not it.kind and not group) then gap = 0 end
        y = y - gap
        if not it.kind and not group then
            group = { top = y, rows = {} }
            y = y - CARD_PAD
        end
        it.f:ClearAllPoints()
        it.f:SetPoint("TOPLEFT",  self, "TOPLEFT",  0, y)
        it.f:SetPoint("TOPRIGHT", self, "TOPRIGHT", 0, y)
        it.f:SetHeight(it.h)
        it.f._y = -y
        if group and not it.kind then group.rows[#group.rows + 1] = it.f end
        y = y - it.h - it.bot
    end
    CloseGroup()
    for i = cardIdx + 1, #(self._cards or {}) do self._cards[i]:Hide() end
    self._height = -y + 14
    return self._height
end

function PageMixin:Relayout()
    self:Layout()
    self:SetHeight(math.max(self._height, UI.viewHeight or 400))
    if UI.OnPageResized then UI.OnPageResized(self) end
end

function PageMixin:Header(text)
    local h = CreateFrame("Frame", nil, self)
    local dot = h:CreateTexture(nil, "ARTWORK")
    dot:SetSize(6, 6); dot:SetPoint("BOTTOMLEFT", PAD + 3, 8)
    UI.Themed(function() sct(dot, C.accent, 1) end)
    local fs = h:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    fs:SetPoint("LEFT", dot, "RIGHT", 8, 0)
    fs:SetText("|c" .. HEX.text .. ns.Upper(text) .. "|r")
    local rule = h:CreateTexture(nil, "ARTWORK")
    rule:SetHeight(1)
    rule:SetPoint("LEFT", fs, "RIGHT", 10, 0)
    rule:SetWidth(math.max(20, UI.PAGEW - PAD * 2 - 28 - fs:GetStringWidth()))
    sct(rule, C.hairline, 0.7)
    return AddItem(self, h, 28, 18, 6, "header")
end

-- A free-standing block (outside any card).
function PageMixin:Block(f, h, gapTop, gapBottom)
    return AddItem(self, f, h, gapTop, gapBottom, "plain")
end

-- A row inside the current card that the caller fills itself.
function PageMixin:Custom(f, h, gapTop, gapBottom)
    return AddItem(self, f, h, gapTop, gapBottom)
end

function PageMixin:Note(text, h)
    local f = CreateFrame("Frame", nil, self)
    local fs = f:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
    fs:SetPoint("TOPLEFT", PAD + 14, -2)
    fs:SetWidth(UI.PAGEW - PAD * 2 - 28)
    fs:SetJustifyH("LEFT")
    fs:SetText("|c" .. HEX.dim .. text .. "|r")
    f.text = fs
    return AddItem(self, f, h or (fs:GetStringHeight() + 10), 4, 0, "plain")
end

-- A row of buttons inside the card. defs = { {label, w, fn, style}, ... }
function PageMixin:Buttons(defs, gapTop)
    local f = CreateFrame("Frame", nil, self)
    local x = PAD + 14
    f.buttons = {}
    for i, d in ipairs(defs) do
        local b = UI.Button(f, d[1], d[2], d[3], d[4])
        b:SetPoint("LEFT", x, 0)
        x = x + d[2] + 6
        f.buttons[i] = b
    end
    AddItem(self, f, 36, gapTop or 0, 0)
    return f
end

local function Register(page, row, key, label, desc)
    row._page = page
    local entry = { page = page, key = key, label = label, desc = desc, row = row }
    UI.registry[#UI.registry + 1] = entry
    page._rows[#page._rows + 1] = row
    return entry
end

local function DefaultText(row, key)
    local dv = ns.DefaultOf(key)
    if row._fmtValue then return row._fmtValue(dv) end
    if type(dv) == "boolean" then return dv and L["on"] or L["off"] end
    return tostring(dv)
end

-- Row base: hover tint, divider, "modified" marker, label + description.
local function BaseRow(page, label, desc, height, key)
    local r = CreateFrame("Button", nil, page)
    r:RegisterForClicks("LeftButtonUp", "RightButtonUp")

    local hl = r:CreateTexture(nil, "HIGHLIGHT")
    hl:SetPoint("TOPLEFT", PAD + 1, 0); hl:SetPoint("BOTTOMRIGHT", -(PAD + 1), 0)
    sct(hl, 1, 1, 1, 0.035)

    local dv = r:CreateTexture(nil, "ARTWORK")
    dv:SetHeight(1)
    dv:SetPoint("BOTTOMLEFT",  PAD + 14, 0)
    dv:SetPoint("BOTTOMRIGHT", -(PAD + 14), 0)
    sct(dv, C.hairline, 0.5)
    r._div = dv

    local mod = r:CreateTexture(nil, "OVERLAY")
    mod:SetSize(4, 4)
    mod:SetPoint("LEFT", r, "LEFT", PAD + 5, 0)
    UI.Themed(function() sct(mod, C.accent, 0.9) end)
    mod:Hide()
    r._mod = mod

    local lbl = r:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    lbl:SetJustifyH("LEFT")
    lbl:SetText(label)
    r.label = lbl

    if desc and desc ~= "" then
        lbl:SetPoint("TOPLEFT", PAD + 14, -9)
        local sub = r:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
        sub:SetPoint("TOPLEFT", PAD + 14, -26)
        sub:SetWidth(UI.PAGEW - PAD * 2 - 130)
        sub:SetJustifyH("LEFT")
        sub:SetText("|c" .. HEX.dim .. desc .. "|r")
        r.desc = sub
    else
        lbl:SetPoint("LEFT", PAD + 14, 0)
    end

    r._key = key
    function r:RefreshModified()
        if self._key and not ns.IsDefault(self._key) then self._mod:Show() else self._mod:Hide() end
    end

    r:SetScript("OnEnter", function(self)
        if not self._key then return end
        GameTooltip:SetOwner(self, "ANCHOR_BOTTOMRIGHT", -PAD, 0)
        GameTooltip:AddLine(label, 1, 1, 1)
        GameTooltip:AddLine(L["Default"] .. ": " .. DefaultText(self, self._key), 0.7, 0.7, 0.7)
        GameTooltip:AddLine(L["Right-click: reset to default"], 0.5, 0.5, 0.5)
        GameTooltip:Show()
    end)
    r:SetScript("OnLeave", function() GameTooltip:Hide() end)

    AddItem(page, r, height or 40)
    Register(page, r, key, label, desc)
    return r
end

local function ResetFromRow(row, onChange)
    ns.ResetSetting(row._key)
    row:Refresh(true)
    if onChange then onChange(HideChatDB[row._key]) end
    UI.RefreshDeps()
end

-- Toggle switch ------------------------------------------------------------
function PageMixin:Switch(label, desc, key, onChange)
    local r = BaseRow(self, label, desc, desc and 52 or 40, key)

    local sw = CreateFrame("Frame", nil, r)
    sw:SetSize(46, 22)
    sw:SetPoint("RIGHT", -(PAD + 14), 0)
    sw:EnableMouse(false)

    local track = sw:CreateTexture(nil, "BACKGROUND"); track:SetAllPoints()
    local edges = UI.Border(sw, C.hairline, 0.9)
    local knob = sw:CreateTexture(nil, "ARTWORK"); knob:SetSize(16, 16)
    r._pos, r._on, r._enabled = 0, false, true

    function r:Render()
        local p = self._pos
        local dim = self._enabled and 1 or 0.45
        knob:ClearAllPoints()
        knob:SetPoint("LEFT", sw, "LEFT", 3 + p * 24, 0)
        sct(track, ns.Lerp(C.trackOff[1], C.accent[1] * 0.9, p),
                   ns.Lerp(C.trackOff[2], C.accent[2] * 0.9, p),
                   ns.Lerp(C.trackOff[3], C.accent[3] * 0.9, p), dim)
        sct(knob, ns.Lerp(C.knobOff[1], 1, p), ns.Lerp(C.knobOff[2], 1, p), ns.Lerp(C.knobOff[3], 1, p), dim)
    end
    UI.Themed(function() r:Render() end)

    local function Animate(self)
        self:SetScript("OnUpdate", function(s, dt)
            local target = s._on and 1 or 0
            if math.abs(s._pos - target) < 0.02 then
                s._pos = target
                s:SetScript("OnUpdate", nil)
            else
                s._pos = s._pos + (target - s._pos) * math.min(dt * 14, 1)
            end
            s:Render()
        end)
    end

    function r:SetValue(v, instant)
        self._on = v and true or false
        if instant then self._pos = self._on and 1 or 0; self:Render() else Animate(self) end
    end
    function r:Refresh(instant)
        self:SetValue(HideChatDB[self._key], instant)
        self:RefreshModified()
    end
    function r:SetOptionEnabled(on)
        self._enabled = on and true or false
        if on then self:Enable(); self.label:SetFontObject("GameFontHighlight")
        else self:Disable(); self.label:SetFontObject("GameFontDisable") end
        self:Render()
    end

    r:SetScript("OnClick", function(self, button)
        if not self._enabled then return end
        if button == "RightButton" then ResetFromRow(self, onChange); return end
        local v = not self._on
        ns.Set(key, v)
        self:SetValue(v)
        self:RefreshModified()
        if onChange then onChange(v) end
        UI.RefreshDeps()
    end)
    r:Refresh(true)
    return r
end

-- Slider ----------------------------------------------------------------------
function PageMixin:Slider(label, desc, key, fmt, onChange)
    local range = ns.RANGES[key]
    local lo, hi, step = range[1], range[2], range[3]
    local r = BaseRow(self, label, desc, desc and 74 or 62, key)
    r._fmtValue = function(v) return fmt and fmt(v) or tostring(v) end
    r.label:ClearAllPoints(); r.label:SetPoint("TOPLEFT", PAD + 14, -10)
    if r.desc then r.desc:ClearAllPoints(); r.desc:SetPoint("TOPLEFT", PAD + 14, -27) end

    local value = r:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    value:SetPoint("TOPRIGHT", -(PAD + 22), -11)
    r.value = value
    local vbg = r:CreateTexture(nil, "ARTWORK")
    vbg:SetPoint("TOPLEFT", value, "TOPLEFT", -8, 4)
    vbg:SetPoint("BOTTOMRIGHT", value, "BOTTOMRIGHT", 8, -4)

    local sl = CreateFrame("Slider", nil, r)
    sl:SetHeight(14)
    sl:SetPoint("BOTTOMLEFT",  PAD + 14, 12)
    sl:SetPoint("BOTTOMRIGHT", -(PAD + 14), 12)
    sl:SetOrientation("HORIZONTAL")
    sl:SetMinMaxValues(lo, hi)
    sl:SetValueStep(step)
    if sl.SetObeyStepOnDrag then sl:SetObeyStepOnDrag(true) end
    sl:EnableMouse(true)

    local track = sl:CreateTexture(nil, "BACKGROUND")
    track:SetHeight(6); track:SetPoint("LEFT"); track:SetPoint("RIGHT")
    sct(track, 0.035, 0.038, 0.048, 1)
    local fill = sl:CreateTexture(nil, "BACKGROUND", nil, 1)
    fill:SetHeight(6); fill:SetPoint("LEFT", track, "LEFT")
    local th = sl:CreateTexture(nil, "OVERLAY"); th:SetSize(14, 14)
    sl:SetThumbTexture(th)
    r.slider, r._enabled = sl, true

    local function Paint()
        if r._enabled then
            sct(vbg, C.accent, 0.13); sct(th, 0.94, 0.96, 0.98, 1); sct(fill, C.accent, 0.9)
        else
            sct(vbg, 1, 1, 1, 0.04); sct(th, 0.22, 0.24, 0.28, 0.7); sct(fill, 0.13, 0.15, 0.19, 0.5)
        end
    end
    UI.Themed(Paint)

    local function ShowValue(val)
        value:SetText("|c" .. (r._enabled and HEX.accent or HEX.dim2) .. (fmt and fmt(val) or tostring(val)) .. "|r")
        local pct = (hi > lo) and ((val - lo) / (hi - lo)) or 0
        -- the slider spans the row minus its gutters (known without layout)
        fill:SetWidth(math.max(1, (UI.PAGEW - 2 * (PAD + 14)) * ns.Clamp(pct, 0, 1)))
    end

    sl:SetScript("OnValueChanged", function(self, val)
        val = math.floor(val / step + 0.5) * step
        val = tonumber(string.format("%.4f", ns.Clamp(val, lo, hi)))
        ShowValue(val)
        if r._refreshing then return end
        ns.Set(key, val)
        r:RefreshModified()
        if onChange then onChange(val) end
    end)

    function r:Refresh()
        self._refreshing = true
        sl:SetValue(HideChatDB[key] or lo)
        self._refreshing = false
        ShowValue(HideChatDB[key] or lo)
        self:RefreshModified()
    end
    function r:SetOptionEnabled(on)
        self._enabled = on and true or false
        sl:EnableMouse(self._enabled)
        local font = self._enabled and "GameFontHighlight" or "GameFontDisable"
        self.label:SetFontObject(font); self.value:SetFontObject(font)
        Paint()
        ShowValue(HideChatDB[key] or lo)
    end
    r:SetScript("OnClick", function(self, button)
        if button == "RightButton" and self._enabled then ResetFromRow(self, onChange) end
    end)
    r:Refresh()
    return r
end

-- Choice (segmented) ---------------------------------------------------------
function PageMixin:Choice(label, desc, key, options, onChange)
    local r = BaseRow(self, label, desc, desc and 58 or 44, key)
    r._fmtValue = function(v)
        for _, o in ipairs(options) do if o[1] == v then return o[2] end end
        return tostring(v)
    end
    local seg = UI.Segmented(r, options, function(v)
        ns.Set(key, v)
        r:RefreshModified()
        if onChange then onChange(v) end
        UI.RefreshDeps()
    end)
    seg:SetPoint("RIGHT", -(PAD + 14), 0)
    r.seg, r._enabled = seg, true
    function r:Refresh() seg:SetValue(HideChatDB[key]); self:RefreshModified() end
    function r:SetOptionEnabled(on)
        self._enabled = on and true or false
        seg:SetOptionEnabled(on)
        self.label:SetFontObject(on and "GameFontHighlight" or "GameFontDisable")
    end
    r:SetScript("OnClick", function(self, button)
        if button == "RightButton" and self._enabled then ResetFromRow(self, onChange) end
    end)
    r:Refresh()
    return r
end

-- Make a (non-keyed) row react to a condition, e.g. "only when fade is on".
function UI.Depends(row, fn)
    row._enabledFn = fn
    row:SetOptionEnabled(fn() and true or false)
    return row
end

function UI.RefreshDeps()
    for _, e in ipairs(UI.registry) do
        local row = e.row
        if row._enabledFn and row.SetOptionEnabled then
            row:SetOptionEnabled(row._enabledFn() and true or false)
        end
    end
    for _, p in ipairs(UI.pages) do
        for _, fn in ipairs(p._depFns or {}) do pcall(fn) end
    end
end

-- Re-read every value from the saved variables.
function UI.RefreshAll()
    for _, p in ipairs(UI.pages) do
        if p._built then
            for _, row in ipairs(p._rows) do
                if row.Refresh then row:Refresh(true) end
            end
            for _, fn in ipairs(p._refreshers) do pcall(fn) end
        end
    end
    UI.RefreshDeps()
end

-- Create a page frame (content is added by the page's build function).
function UI.NewPage(parent, def)
    local page = CreateFrame("Frame", nil, parent)
    page:SetWidth(UI.PAGEW)
    page._items, page._rows, page._refreshers, page._depFns = {}, {}, {}, {}
    page._def = def
    for k, v in pairs(PageMixin) do page[k] = v end
    page.AddRefresher = function(self, fn) self._refreshers[#self._refreshers + 1] = fn end
    page.AddDep = function(self, fn) self._depFns[#self._depFns + 1] = fn end
    UI.pages[#UI.pages + 1] = page
    return page
end

-- Reset every keyed option on one page.
function UI.ResetPage(page)
    for _, row in ipairs(page._rows) do
        if row._key then ns.ResetSetting(row._key) end
    end
    UI.RefreshAll()
end

-- Matching rows for the settings search (label / description).
function UI.Search(query)
    query = ns.Lower(query):gsub("^%s+", ""):gsub("%s+$", "")
    local out = {}
    if query == "" then return out end
    for _, e in ipairs(UI.registry) do
        local hay = ns.Lower(e.label) .. " " .. ns.Lower(e.desc)
        if hay:find(query, 1, true) then out[#out + 1] = e end
    end
    return out
end

UI.PageMixin = PageMixin
