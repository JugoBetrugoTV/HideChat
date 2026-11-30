local addonName, ns = ...
local L = ns.L
local sct = ns.sct
local UI = ns.UI
local C, HEX, PAD = UI.C, UI.HEX, UI.PAD

---------------------------------------------------------------------------
-- Settings window: sidebar navigation, page host, search, footer.
-- Pages register themselves (UI/Pages/*.lua) and are built on first visit.
---------------------------------------------------------------------------
local FW, FH = 900, 640
local SIDEBAR_W, HDR_H, FOOT_H = 200, 66, 46
local NAV_H = 34

UI.PAGEW      = FW - SIDEBAR_W - 16 - 22
UI.viewHeight = FH - HDR_H - FOOT_H - 18

local defs = {}
function UI.RegisterPage(def)
    -- title / desc / group are given as English keys and translated when read,
    -- so the page list follows the language chosen at login
    local keys = { title = def.title, desc = def.desc, group = def.group }
    def.title, def.desc, def.group = nil, nil, nil
    setmetatable(def, { __index = function(_, k)
        local key = keys[k]
        if key then return ns.L[key] end
    end })
    def.order = def.order or (100 + #defs)
    defs[#defs + 1] = def
    table.sort(defs, function(a, b) return a.order < b.order end)
end
function UI.PageDefs() return defs end

local frame, scroll, bar, searchBox, searchPage
local pageFrames, nav = {}, {}
local current = 1
local widgets = {}

---------------------------------------------------------------------------
-- Pages
---------------------------------------------------------------------------
local function GetPage(i)
    local p = pageFrames[i]
    if not p then
        p = UI.NewPage(scroll, defs[i])
        p._index = i
        p:SetHeight(UI.viewHeight)
        p:Hide()
        pageFrames[i] = p
    end
    return p
end

local function EnsureBuilt(i)
    local p = GetPage(i)
    if not p._built then
        p._built = true
        ns.SafeCall("page " .. defs[i].key, defs[i].build, p)
        p:Layout()
        p:SetHeight(math.max(p._height or 0, UI.viewHeight))
        for _, row in ipairs(p._rows) do
            if row.Refresh then row:Refresh(true) end
        end
        for _, fn in ipairs(p._refreshers) do pcall(fn) end
        UI.RefreshDeps()
    end
    return p
end

local function UpdateScroll(p)
    if not bar then return end
    local visH   = scroll:GetHeight() or UI.viewHeight
    if visH < 10 then visH = UI.viewHeight end
    local childH = p:GetHeight()
    bar:SetMinMaxValues(0, math.max(childH - visH, 0))
    if childH > visH then bar:Show() else bar:Hide() end
end

function UI.OnPageResized(page)
    if frame and frame:IsShown() and pageFrames[current] == page then UpdateScroll(page) end
end

local function SetNavActive(idx)
    for i, b in ipairs(nav) do b:SetActive(i == idx) end
end

local function ShowPage(i)
    if not defs[i] then i = 1 end
    local p = EnsureBuilt(i)
    for j, pf in pairs(pageFrames) do if j ~= i then pf:Hide() end end
    if searchPage then searchPage:Hide() end
    p:Show()
    if UIFrameFadeIn then p:SetAlpha(0); UIFrameFadeIn(p, 0.15, 0, 1) end
    SetNavActive(i)
    widgets.title:SetText(defs[i].title)
    widgets.subtitle:SetText("|c" .. HEX.dim .. (defs[i].desc or "") .. "|r")
    scroll:SetScrollChild(p)
    scroll:SetVerticalScroll(0)
    UpdateScroll(p)
    bar:SetValue(0)
    current = i
    UI.RefreshAll()
    if p._onShow then pcall(p._onShow, p) end
    widgets.resetPage:SetEnabledLook(#p._rows > 0)
end

function UI.ShowPage(i) if frame then ShowPage(i) end end

-- Scroll to a keyed row and pulse it (used by the search).
local flashDriver = CreateFrame("Frame")
local function Flash(row)
    if not row._flash then
        local t = row:CreateTexture(nil, "ARTWORK")
        t:SetPoint("TOPLEFT", PAD + 1, 0); t:SetPoint("BOTTOMRIGHT", -(PAD + 1), 0)
        row._flash = t
    end
    local t, age = row._flash, 0
    flashDriver:SetScript("OnUpdate", function(_, dt)
        age = age + dt
        if age >= 1.6 then
            t:Hide()
            flashDriver:SetScript("OnUpdate", nil)
            return
        end
        t:Show()
        sct(t, C.accent[1], C.accent[2], C.accent[3], 0.28 * (0.5 + 0.5 * math.cos(age * 7)) * (1 - age / 1.6))
    end)
end

local function GoToRow(entry)
    searchBox:SetText("")
    local idx = entry.page._index
    ShowPage(idx)
    local y = entry.row._y or 0
    C_Timer.After(0, function()
        local _, mx = bar:GetMinMaxValues()
        bar:SetValue(ns.Clamp(y - 70, 0, mx))
        Flash(entry.row)
    end)
end

---------------------------------------------------------------------------
-- Search
---------------------------------------------------------------------------
local resultRows = {}
local function BuildSearchPage()
    searchPage = CreateFrame("Frame", nil, scroll)
    searchPage:SetWidth(UI.PAGEW)
    searchPage:SetHeight(UI.viewHeight)
    searchPage:Hide()
    searchPage.empty = searchPage:CreateFontString(nil, "OVERLAY", "GameFontDisable")
    searchPage.empty:SetPoint("TOP", 0, -60)
    searchPage.empty:SetText(L["No matching options."])
end

local function RunSearch(text)
    if text == "" then ShowPage(current); return end
    if not searchPage then BuildSearchPage() end
    for i = 1, #defs do EnsureBuilt(i) end        -- the registry needs every page
    local results = UI.Search(text)

    for _, p in pairs(pageFrames) do p:Hide() end
    searchPage:Show()
    scroll:SetScrollChild(searchPage)
    scroll:SetVerticalScroll(0)
    SetNavActive(0)
    -- "Reset page" belongs to the page that is open, and none is while searching
    widgets.resetPage:SetEnabledLook(false)
    widgets.title:SetText(L["Search"])
    widgets.subtitle:SetText("|c" .. HEX.dim .. string.format(L["%d results"], #results) .. "|r")

    for _, r in ipairs(resultRows) do r:Hide() end
    searchPage.empty:SetShown(#results == 0)
    local y = -12
    for i = 1, math.min(#results, 14) do
        local e = results[i]
        local r = resultRows[i]
        if not r then
            r = CreateFrame("Button", nil, searchPage)
            r:SetHeight(46)
            local bg = r:CreateTexture(nil, "BACKGROUND"); bg:SetAllPoints(); sct(bg, C.rowBg, 0.85)
            local hl = r:CreateTexture(nil, "HIGHLIGHT"); hl:SetAllPoints(); sct(hl, 1, 1, 1, 0.05)
            UI.Border(r, C.hairline, 0.8)
            r.name = r:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
            r.name:SetPoint("TOPLEFT", 14, -9); r.name:SetJustifyH("LEFT")
            r.where = r:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
            r.where:SetPoint("TOPLEFT", 14, -27); r.where:SetJustifyH("LEFT")
            resultRows[i] = r
        end
        r:ClearAllPoints()
        r:SetPoint("TOPLEFT", PAD, y); r:SetPoint("TOPRIGHT", -PAD, y)
        r.name:SetText(e.label)
        r.where:SetText("|c" .. HEX.dim .. e.page._def.title .. "|r")
        r:SetScript("OnClick", function() GoToRow(e) end)
        r:Show()
        y = y - 52
    end
    searchPage:SetHeight(math.max(-y + 20, UI.viewHeight))
    UpdateScroll(searchPage)
    bar:SetValue(0)
end

---------------------------------------------------------------------------
-- Sidebar navigation
---------------------------------------------------------------------------
local function NavButton(parent, def, y, onClick)
    local b = CreateFrame("Button", nil, parent)
    b:SetSize(SIDEBAR_W - 1, NAV_H); b:SetPoint("TOPLEFT", 0, y)

    local bg = b:CreateTexture(nil, "BACKGROUND")
    bg:SetPoint("TOPLEFT", 8, -1); bg:SetPoint("BOTTOMRIGHT", -8, 1)
    local bar = b:CreateTexture(nil, "ARTWORK")
    bar:SetSize(3, 18); bar:SetPoint("LEFT", 0, 0); bar:Hide()
    local hl = b:CreateTexture(nil, "HIGHLIGHT")
    hl:SetPoint("TOPLEFT", 8, -1); hl:SetPoint("BOTTOMRIGHT", -8, 1)
    sct(hl, 1, 1, 1, 0.04)
    local ic = b:CreateTexture(nil, "ARTWORK")
    ic:SetSize(16, 16); ic:SetPoint("LEFT", 20, 0)
    ic:SetTexture(def.icon); ic:SetTexCoord(0.08, 0.92, 0.08, 0.92)
    local t = b:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    t:SetPoint("LEFT", 46, 0); t:SetText(def.title)
    b._active = false

    local function Paint()
        if b._active then
            bar:Show()
            sct(bg, C.navActive, 1); sct(bar, C.accent, 1)
            t:SetTextColor(C.accent[1], C.accent[2], C.accent[3])
            pcall(ic.SetDesaturated, ic, false); ic:SetVertexColor(1, 1, 1)
        else
            bar:Hide()
            sct(bg, C.navActive, 0)
            t:SetTextColor(C.dim[1], C.dim[2], C.dim[3])
            pcall(ic.SetDesaturated, ic, true); ic:SetVertexColor(0.52, 0.54, 0.58)
        end
    end
    UI.Themed(Paint)
    function b:SetActive(on) self._active = on and true or false; Paint() end

    -- small dot for pages that want attention (e.g. unread messages)
    b.dot = b:CreateTexture(nil, "OVERLAY")
    b.dot:SetSize(7, 7); b.dot:SetPoint("RIGHT", -18, 0)
    sct(b.dot, 0.9, 0.3, 0.3, 1); b.dot:Hide()

    b:SetScript("OnClick", onClick)
    return b
end

---------------------------------------------------------------------------
-- Build the window
---------------------------------------------------------------------------
local function ApplyScale()
    if not frame then return end
    local s2 = HideChatDB.uiScale or 1
    local s0 = frame:GetScale()
    if math.abs(s0 - s2) < 0.001 then return end
    local pt, _, _, x, y = frame:GetPoint()
    frame:SetScale(s2)
    if pt then
        frame:ClearAllPoints()
        frame:SetPoint(pt, UIParent, pt, x * s0 / s2, y * s0 / s2)
        HideChatDB.configPos = { point = pt, x = x * s0 / s2, y = y * s0 / s2 }
    end
end

function ns.InitConfig()
    if frame then return end
    UI.SetAccent(HideChatDB.accentColor or "teal")

    local f = CreateFrame("Frame", "HideChatConfigFrame", UIParent)
    f:SetSize(FW, FH)
    f:SetScale(HideChatDB.uiScale or 1)
    local pos = HideChatDB.configPos
    if pos then f:SetPoint(pos.point, UIParent, pos.point, pos.x, pos.y) else f:SetPoint("CENTER") end
    f:Hide(); f:SetFrameStrata("DIALOG")
    f:SetMovable(true); f:SetClampedToScreen(true); f:EnableMouse(true)
    f:RegisterForDrag("LeftButton")
    f:SetScript("OnDragStart", f.StartMoving)
    f:SetScript("OnDragStop", function(self)
        self:StopMovingOrSizing()
        local pt, _, _, x, y = self:GetPoint()
        HideChatDB.configPos = { point = pt, x = x, y = y }
    end)
    f:SetScript("OnHide", function() ns.SaveCurrentProfile(); UI.CloseMenu() end)

    -- depth shadow
    local sh1 = f:CreateTexture(nil, "BACKGROUND", nil, -8)
    sh1:SetPoint("TOPLEFT", -7, 7); sh1:SetPoint("BOTTOMRIGHT", 7, -7); sct(sh1, 0, 0, 0, 0.28)
    local sh2 = f:CreateTexture(nil, "BACKGROUND", nil, -7)
    sh2:SetPoint("TOPLEFT", -3, 3); sh2:SetPoint("BOTTOMRIGHT", 3, -3); sct(sh2, 0, 0, 0, 0.5)
    local bg = f:CreateTexture(nil, "BACKGROUND", nil, -5); bg:SetAllPoints(); sct(bg, C.bg, 1)
    UI.Border(f, C.border, 0.9)

    -- header ----------------------------------------------------------------------
    local hdr = f:CreateTexture(nil, "ARTWORK"); hdr:SetHeight(HDR_H)
    hdr:SetPoint("TOPLEFT", SIDEBAR_W + 1, -1); hdr:SetPoint("TOPRIGHT", -1, -1)
    sct(hdr, C.titleBg, 1)
    local hline = f:CreateTexture(nil, "ARTWORK", nil, 2); hline:SetHeight(1)
    hline:SetPoint("TOPLEFT", hdr, "BOTTOMLEFT"); hline:SetPoint("TOPRIGHT", hdr, "BOTTOMRIGHT")
    sct(hline, C.border, 1)
    local hacc = f:CreateTexture(nil, "ARTWORK", nil, 3)
    hacc:SetSize(150, 2); hacc:SetPoint("TOPLEFT", hline, "TOPLEFT", 0, 0)
    UI.Themed(function() sct(hacc, C.accent, 0.85) end)

    local mark = f:CreateTexture(nil, "OVERLAY"); mark:SetSize(3, 30)
    mark:SetPoint("LEFT", hdr, "LEFT", 18, 0)
    UI.Themed(function() sct(mark, C.accent, 1) end)
    local title = UI.BigText(f, 20); title:SetPoint("TOPLEFT", mark, "TOPRIGHT", 12, 1)
    widgets.title = title
    local sub = f:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
    sub:SetPoint("TOPLEFT", title, "BOTTOMLEFT", 0, -3); sub:SetJustifyH("LEFT")
    widgets.subtitle = sub

    -- close
    local close = CreateFrame("Button", nil, f)
    close:SetSize(28, 28); close:SetPoint("RIGHT", hdr, "RIGHT", -12, 0)
    local chl = close:CreateTexture(nil, "HIGHLIGHT"); chl:SetAllPoints(); sct(chl, C.danger, 0.22)
    local ct = close:CreateFontString(nil, "OVERLAY", "GameFontNormal"); ct:SetPoint("CENTER")
    ct:SetText("|c" .. HEX.dim .. "X|r")
    close:SetScript("OnEnter", function() ct:SetText("|c" .. HEX.danger .. "X|r") end)
    close:SetScript("OnLeave", function() ct:SetText("|c" .. HEX.dim .. "X|r") end)
    close:SetScript("OnClick", function() ns.ToggleConfig() end)
    table.insert(UISpecialFrames, "HideChatConfigFrame")

    -- status pill
    local pill = CreateFrame("Frame", nil, f)
    pill:SetSize(104, 28); pill:SetPoint("RIGHT", close, "LEFT", -10, 0)
    local pbg = pill:CreateTexture(nil, "BACKGROUND"); pbg:SetAllPoints(); sct(pbg, C.rowBg, 0.9)
    UI.Border(pill, C.hairline, 0.85)
    local sdot = pill:CreateTexture(nil, "ARTWORK"); sdot:SetSize(8, 8); sdot:SetPoint("LEFT", 12, 0)
    local stxt = pill:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    stxt:SetPoint("LEFT", sdot, "RIGHT", 8, 0)

    -- search
    searchBox = UI.Input(f, 190, 28, L["Search settings..."])
    searchBox:SetPoint("RIGHT", pill, "LEFT", -10, 0)
    searchBox.onChange = function(text) RunSearch(text) end
    searchBox.box:SetMaxLetters(30)

    local pulseT, statusT = 0, 0
    f:SetScript("OnUpdate", function(_, dt)
        pulseT = pulseT + dt
        local pa = 0.45 + 0.55 * (0.5 + 0.5 * math.sin(pulseT * 3.2))
        local hidden = ns.isHidden
        if hidden then sct(sdot, 0.85, 0.30, 0.30, pa) else sct(sdot, C.accent[1], C.accent[2], C.accent[3], pa) end
        statusT = statusT + dt
        if statusT < 0.25 then return end
        statusT = 0
        stxt:SetText("|c" .. (hidden and HEX.danger or HEX.accent) .. (hidden and L["Hidden"] or L["Visible"]) .. "|r")
        -- the Messages entry shows a dot while something is unread
        if widgets.msgNav then
            if ns.GetUnread() > 0 then widgets.msgNav.dot:Show() else widgets.msgNav.dot:Hide() end
        end
    end)

    -- sidebar ----------------------------------------------------------------------
    local sidebar = CreateFrame("Frame", nil, f)
    sidebar:SetPoint("TOPLEFT", 1, -1); sidebar:SetPoint("BOTTOMLEFT", 1, 1)
    sidebar:SetWidth(SIDEBAR_W)
    local sbBg = sidebar:CreateTexture(nil, "BACKGROUND"); sbBg:SetAllPoints(); sct(sbBg, C.sidebarBg, 1)
    local sbDiv = sidebar:CreateTexture(nil, "ARTWORK"); sbDiv:SetWidth(1)
    sbDiv:SetPoint("TOPRIGHT", 0, 0); sbDiv:SetPoint("BOTTOMRIGHT", 0, 0); sct(sbDiv, C.border, 1)

    local logo = CreateFrame("Frame", nil, sidebar)
    logo:SetSize(34, 34); logo:SetPoint("TOPLEFT", 16, -16)
    local lbg = logo:CreateTexture(nil, "BACKGROUND"); lbg:SetAllPoints()
    local ledges = UI.Border(logo, C.accent, 0.55)
    local lbody = logo:CreateTexture(nil, "ARTWORK"); lbody:SetSize(20, 12); lbody:SetPoint("CENTER", 0, 2)
    local ltail = logo:CreateTexture(nil, "ARTWORK"); ltail:SetSize(6, 4)
    ltail:SetPoint("TOPLEFT", lbody, "BOTTOMLEFT", 3, 0)
    UI.Themed(function()
        sct(lbg, C.accent, 0.16); sct(lbody, C.accent, 1); sct(ltail, C.accent, 1)
        UI.Recolor(ledges, C.accent[1], C.accent[2], C.accent[3], 0.55)
    end)
    for i = -1, 1 do
        local d = logo:CreateTexture(nil, "OVERLAY"); d:SetSize(2, 2)
        d:SetPoint("CENTER", lbody, "CENTER", i * 5, 0); sct(d, C.bg, 1)
    end
    local wordmark = sidebar:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
    wordmark:SetPoint("TOPLEFT", logo, "TOPRIGHT", 11, 0)
    wordmark:SetText("HideChat"); wordmark:SetTextColor(0.95, 0.96, 0.98)
    local wmSub = sidebar:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
    wmSub:SetPoint("TOPLEFT", wordmark, "BOTTOMLEFT", 0, -3)
    wmSub:SetText("|c" .. HEX.dim2 .. "v" .. ns.version .. "|r")

    local y = -(16 + 34 + 16)
    local lastGroup
    for i, def in ipairs(defs) do
        if def.group ~= lastGroup then
            lastGroup = def.group
            local g = sidebar:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
            g:SetPoint("TOPLEFT", 20, y - 6)
            g:SetText("|c" .. HEX.dim3 .. ns.Upper(def.group or "") .. "|r")
            y = y - 24
        end
        local b = NavButton(sidebar, def, y, function() ShowPage(i) end)
        nav[i] = b
        if def.key == "messages" then widgets.msgNav = b end
        y = y - NAV_H - 1
    end
    local credit = sidebar:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
    credit:SetPoint("BOTTOMLEFT", 20, 14)
    credit:SetText("|c" .. HEX.dim3 .. "JugoBetrugoTV|r")

    -- content --------------------------------------------------------------------------
    scroll = CreateFrame("ScrollFrame", "HideChatConfigScroll", f)
    scroll:SetPoint("TOPLEFT", SIDEBAR_W + 16, -(HDR_H + 8))
    scroll:SetPoint("BOTTOMRIGHT", -22, FOOT_H + 6)

    bar = CreateFrame("Slider", nil, f)
    bar:SetWidth(4)
    bar:SetPoint("TOPRIGHT", f, -10, -(HDR_H + 10))
    bar:SetPoint("BOTTOMRIGHT", f, -10, FOOT_H + 8)
    bar:SetMinMaxValues(0, 1); bar:SetValueStep(1)
    local btrack = bar:CreateTexture(nil, "BACKGROUND"); btrack:SetAllPoints(); sct(btrack, C.hairline, 0.5)
    local bthumb = bar:CreateTexture(nil, "OVERLAY"); bthumb:SetSize(4, 50)
    UI.Themed(function() sct(bthumb, C.accent, 0.65) end)
    bar:SetThumbTexture(bthumb)
    bar:SetScript("OnValueChanged", function(_, val) scroll:SetVerticalScroll(val) end)
    scroll:EnableMouseWheel(true)
    scroll:SetScript("OnMouseWheel", function(_, delta) bar:SetValue(bar:GetValue() - delta * 42) end)

    -- footer -----------------------------------------------------------------------------
    local fbg = f:CreateTexture(nil, "ARTWORK"); fbg:SetHeight(FOOT_H)
    fbg:SetPoint("BOTTOMLEFT", SIDEBAR_W + 1, 1); fbg:SetPoint("BOTTOMRIGHT", -1, 1)
    sct(fbg, C.titleBg, 1)
    local fline = f:CreateTexture(nil, "ARTWORK", nil, 2); fline:SetHeight(1)
    fline:SetPoint("BOTTOMLEFT", fbg, "TOPLEFT"); fline:SetPoint("BOTTOMRIGHT", fbg, "TOPRIGHT")
    sct(fline, C.border, 1)

    local function Cycle(dir)
        local names = ns.GetProfileNames()
        if #names < 2 then return end
        local cur = ns.ActiveProfileName()
        for i, n in ipairs(names) do
            if n == cur then
                ns.LoadProfile(names[((i - 1 + dir) % #names) + 1])
                return
            end
        end
    end
    local prev = UI.Button(f, "<", 26, function() Cycle(-1) end, "default", 24)
    prev:SetPoint("BOTTOMLEFT", SIDEBAR_W + 16, 11)
    local nxt = UI.Button(f, ">", 26, function() Cycle(1) end, "default", 24)
    nxt:SetPoint("LEFT", prev, "RIGHT", 4, 0)
    local profText = f:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    profText:SetPoint("LEFT", nxt, "RIGHT", 10, 0)
    widgets.profText = profText

    widgets.resetPage = UI.Button(f, L["Reset page"], 110, function()
        local p = pageFrames[current]
        if p then StaticPopup_Show("HIDECHAT_RESET_PAGE", defs[current].title) end
    end, "danger", 24)
    widgets.resetPage:SetPoint("BOTTOMRIGHT", -18, 11)
    local hint = f:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
    hint:SetPoint("RIGHT", widgets.resetPage, "LEFT", -14, 0)
    hint:SetText("|c" .. HEX.dim3 .. L["Right-click an option to reset it"] .. "|r")

    frame = f
    ApplyScale()
    ns.Fire("CONFIG_BUILT")
end

local function RefreshFooter()
    if widgets.profText then
        widgets.profText:SetText("|c" .. HEX.dim2 .. L["Profile"] .. ":|r |c" .. HEX.white .. ns.ActiveProfileName() .. "|r")
    end
end

---------------------------------------------------------------------------
-- Public API
---------------------------------------------------------------------------
ns.OnLocale(function()
StaticPopupDialogs["HIDECHAT_RELOAD"] = {
    text = L["Reload the interface now to apply the language?"],
    button1 = L["Reload"], button2 = L["Cancel"],
    OnAccept = function() ReloadUI() end,
    timeout = 0, whileDead = true, hideOnEscape = true,
}
StaticPopupDialogs["HIDECHAT_RESET_PAGE"] = {
    text = L["HideChat - Reset all options on \"%s\" to defaults?"],
    button1 = L["Reset"], button2 = L["Cancel"],
    OnAccept = function()
        local p = pageFrames[current]
        if p then UI.ResetPage(p) end
    end,
    timeout = 0, whileDead = true, hideOnEscape = true,
}
end)

function ns.ShowConfig(pageKey)
    if not frame then ns.InitConfig() end
    if not frame then return end
    local idx = current
    if pageKey then
        for i, d in ipairs(defs) do if d.key == pageKey then idx = i break end end
    end
    searchBox:SetText("")
    RefreshFooter()
    frame:Show()
    ShowPage(idx)
end

function ns.OpenConfig(pageKey) ns.ShowConfig(pageKey) end

function ns.ToggleConfig(pageKey)
    if frame and frame:IsShown() and not pageKey then
        frame:Hide()
    else
        ns.ShowConfig(pageKey)
    end
end

function ns.IsConfigShown() return frame and frame:IsShown() or false end

-- Settings changed from outside the window (profile switch, preset, reset).
local function Resync()
    if not frame then return end
    UI.SetAccent(HideChatDB.accentColor or "teal")
    ApplyScale()
    RefreshFooter()
    UI.RefreshAll()
end
ns.RegisterCallback("Config", "PROFILE_CHANGED", Resync)
ns.RegisterCallback("Config", "PRESET_APPLIED", Resync)
-- The mode can change from the button or a key while the window is open; the
-- options that only apply in Automatic mode follow it.
ns.RegisterCallback("Config", "MODE_CHANGED", function() if frame then UI.RefreshDeps() end end)
ns.RegisterCallback("Config", "SETTING_CHANGED", function(key)
    if key == "accentColor" then UI.SetAccent(HideChatDB.accentColor or "teal")
    elseif key == "uiScale" then ApplyScale() end
end)

function ns.SetAccent(key)
    if not UI.AccentByKey(key) then return end
    ns.Set("accentColor", key)
    UI.SetAccent(key)
end

---------------------------------------------------------------------------
-- Blizzard Settings entry (ESC > Options > AddOns): a light stub that opens
-- the real window, so the draggable dialog doesn't live in the settings canvas.
---------------------------------------------------------------------------
function ns.InitOptionsPanel()
    if ns._optionsPanel then return end
    local panel = CreateFrame("Frame", "HideChatOptionsPanel")
    panel.name = "HideChat"
    panel.OnCommit, panel.OnDefault, panel.OnRefresh = function() end, function() end, function() end

    local title = panel:CreateFontString(nil, "ARTWORK", "GameFontNormalLarge")
    title:SetPoint("TOPLEFT", 16, -16); title:SetText("HideChat")
    local ver = panel:CreateFontString(nil, "ARTWORK", "GameFontDisableSmall")
    ver:SetPoint("TOPLEFT", title, "BOTTOMLEFT", 0, -4); ver:SetText("v" .. ns.version)
    local desc = panel:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
    desc:SetPoint("TOPLEFT", ver, "BOTTOMLEFT", 0, -14); desc:SetWidth(420); desc:SetJustifyH("LEFT")
    desc:SetText(L["Opens the HideChat settings window."])

    local open = CreateFrame("Button", nil, panel, "UIPanelButtonTemplate")
    open:SetSize(200, 24); open:SetPoint("TOPLEFT", desc, "BOTTOMLEFT", 0, -16)
    open:SetText(L["Open Settings"])
    open:SetScript("OnClick", function()
        if SettingsPanel and SettingsPanel:IsShown() then HideUIPanel(SettingsPanel)
        elseif InterfaceOptionsFrame and InterfaceOptionsFrame:IsShown() then HideUIPanel(InterfaceOptionsFrame) end
        ns.ShowConfig()
    end)
    local hint = panel:CreateFontString(nil, "ARTWORK", "GameFontDisableSmall")
    hint:SetPoint("TOPLEFT", open, "BOTTOMLEFT", 0, -14); hint:SetText("|cFF666666/hc config|r")

    if Settings and Settings.RegisterCanvasLayoutCategory and Settings.RegisterAddOnCategory then
        local ok, category = pcall(Settings.RegisterCanvasLayoutCategory, panel, "HideChat")
        if ok and category then
            category.ID = "HideChat"
            pcall(Settings.RegisterAddOnCategory, category)
            ns._optionsCategory = category
        end
    elseif InterfaceOptions_AddCategory then
        pcall(InterfaceOptions_AddCategory, panel)
    end
    ns._optionsPanel = panel
end
