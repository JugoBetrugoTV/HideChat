local addonName, ns = ...
local L = ns.L
local sct = ns.sct
local UI = ns.UI
local C, HEX, PAD = UI.C, UI.HEX, UI.PAD

---------------------------------------------------------------------------
-- Option pages: Display, Behavior, Windows, Buttons
---------------------------------------------------------------------------
local function Pct(v) return math.floor(v * 100 + 0.5) .. "%" end
local function Secs(v) return string.format("%.1fs", v) end
local function OffOr(fmt) return function(v) return v == 0 and L["off"] or fmt(v) end end

---------------------------------------------------------------------------
-- DISPLAY
---------------------------------------------------------------------------
UI.RegisterPage({
    key = "display", order = 20, group = "Chat",
    title = "Display", desc = "Fading, opacity and how the chat comes back.",
    icon = "Interface\\Icons\\INV_Misc_Gem_Variety_01",
    build = function(p)
        p:Header(L["Language"])
        local lrow = CreateFrame("Frame", nil, p)
        local lt = lrow:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
        lt:SetPoint("TOPLEFT", PAD + 14, -12); lt:SetText(L["Interface language"])
        local ld = lrow:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
        ld:SetPoint("TOPLEFT", PAD + 14, -29); ld:SetWidth(UI.PAGEW - PAD * 2 - 260); ld:SetJustifyH("LEFT")
        ld:SetText("|c" .. HEX.dim .. L["Changing the language needs a reload of the interface. Cyrillic and Chinese text needs a client font that contains these characters."] .. "|r")
        local drop = UI.Dropdown(lrow, 200,
            function()
                local opts = { { "auto", L["Auto (client language)"] } }
                for _, e in ipairs(ns.LANGUAGES) do opts[#opts + 1] = { e[1], e[2] } end
                return opts
            end,
            function() return ns.GetLanguageSetting() end,
            function(code) ns.SetLanguage(code) end)
        drop:SetPoint("TOPRIGHT", -(PAD + 14), -16)
        p:Custom(lrow, 64)
        p:AddRefresher(function() drop.Refresh() end)

        p:Header(L["Fade"])
        p:Switch(L["Fade transition (smooth easing)"], nil, "fade")
        UI.Depends(p:Slider(L["Fade duration"], nil, "fadeDuration", Secs), function() return HideChatDB.fade end)

        p:Header(L["Opacity"])
        p:Slider(L["Hidden opacity"], L["0% fully hides the chat, higher values keep it faintly visible."], "opacity", Pct)

        p:Header(L["Mouse-over"])
        p:Switch(L["Show on mouse-over"], nil, "mouseoverReveal")
        local on = function() return HideChatDB.mouseoverReveal end
        UI.Depends(p:Slider(L["Mouseover fade-out delay"], nil, "mouseoverFadeOut", OffOr(function(v) return v .. "s" end)), on)
        UI.Depends(p:Slider(L["Mouse-over opacity"], L["How visible the chat becomes when revealed by the mouse."], "mouseoverOpacity", Pct), on)
        UI.Depends(p:Slider(L["Mouse-over fade duration"], L["How long the mouse-over fade in and out takes."], "mouseoverFadeDuration",
            OffOr(function(v) return string.format("%.2fs", v) end)), on)

        p:Header(L["Hold to Peek"])
        p:Slider(L["Peek opacity"], L["How visible the chat becomes while the peek key is held."], "peekOpacity", Pct)

        p:Header(L["Notifications"])
        p:Switch(L["Show status toasts"], L["A short banner when the chat is hidden or shown."], "toastEnabled")
        UI.Depends(p:Slider(L["Toast duration"], nil, "toastDuration", Secs), function() return HideChatDB.toastEnabled end)
        p:Slider(L["Toast distance from top"], nil, "toastOffset", function(v) return v .. " px" end)

        p:Header(L["Theme"])
        -- accent swatches
        local sw = CreateFrame("Frame", nil, p)
        local buttons = {}
        local x = PAD + 14
        for _, ac in ipairs(UI.ACCENTS) do
            local b = CreateFrame("Button", nil, sw)
            b:SetSize(32, 32); b:SetPoint("LEFT", x, 0)
            local fill = b:CreateTexture(nil, "BACKGROUND")
            fill:SetPoint("TOPLEFT", 2, -2); fill:SetPoint("BOTTOMRIGHT", -2, 2)
            sct(fill, ac.rgb, 1)
            b.edges = UI.Border(b, C.border, 0.8)
            b.check = b:CreateTexture(nil, "OVERLAY")
            b.check:SetSize(20, 20); b.check:SetPoint("CENTER")
            b.check:SetTexture("Interface\\Buttons\\UI-CheckBox-Check")
            b.check:SetVertexColor(0.04, 0.05, 0.06, 1)
            local hl = b:CreateTexture(nil, "HIGHLIGHT"); hl:SetAllPoints(); sct(hl, 1, 1, 1, 0.2)
            b:SetScript("OnEnter", function(self)
                GameTooltip:SetOwner(self, "ANCHOR_TOP")
                GameTooltip:AddLine(ac.name, ac.rgb[1], ac.rgb[2], ac.rgb[3]); GameTooltip:Show()
            end)
            b:SetScript("OnLeave", function() GameTooltip:Hide() end)
            b:SetScript("OnClick", function() ns.SetAccent(ac.key); p:Refreshswatches() end)
            b._key = ac.key
            buttons[#buttons + 1] = b
            x = x + 38
        end
        function p:Refreshswatches()
            for _, b in ipairs(buttons) do
                local sel = (b._key == (HideChatDB.accentColor or "teal"))
                b.check:SetShown(sel)
                UI.Recolor(b.edges, sel and 0.96 or C.border[1], sel and 0.97 or C.border[2], sel and 0.99 or C.border[3], sel and 0.95 or 0.8)
            end
        end
        p:AddRefresher(function() p:Refreshswatches() end)
        p:Custom(sw, 44, 2, 0)

        p:Slider(L["Settings window scale"], nil, "uiScale", Pct)
        p:Switch(L["Colorblind mode (high contrast)"], nil, "colorblind")
    end,
})

---------------------------------------------------------------------------
-- BEHAVIOR  (automation)
---------------------------------------------------------------------------
UI.RegisterPage({
    key = "behavior", order = 30, group = "Chat",
    title = "Behavior", desc = "When the chat hides and shows by itself.",
    icon = "Interface\\Icons\\Spell_Nature_Invisibilty",
    build = function(p)
        p:Header(L["Chat mode"])
        p:Choice(L["Chat mode"], L["Show: always visible. Hide: always hidden (hover, peek and alerts still work). Automatic: triggers, rules and timers decide."],
            "chatMode", { { "show", L["Show"] }, { "hide", L["Hide"] }, { "auto", L["Automatic"] } })

        -- Triggers, timers and zone memory only act in Automatic mode: with
        -- "Show" or "Hide" selected they would be switches that do nothing.
        local function IsAuto() return ns.GetMode() == "auto" end
        local function AutoOnly(row, extra)
            return UI.Depends(row, function() return IsAuto() and (not extra or extra()) end)
        end
        local modeNote = p:Note("", 28)
        local function UpdateModeNote()
            if IsAuto() then
                modeNote.text:SetText("|c" .. HEX.dim .. L["The options below decide when the chat hides and shows by itself."] .. "|r")
            else
                modeNote.text:SetText("|c" .. HEX.warn .. L["The options below only apply in Automatic mode."] .. "|r")
            end
        end
        p:AddRefresher(UpdateModeNote)
        p:AddDep(UpdateModeNote)
        UpdateModeNote()

        p:Header(L["Combat"])
        AutoOnly(p:Switch(L["Auto-hide in combat"], nil, "combat"))
        AutoOnly(p:Switch(L["Auto-show after combat"], nil, "combatRestore"), function() return HideChatDB.combat end)
        AutoOnly(p:Switch(L["Auto-show on ready-check / encounter"], nil, "raidAutoShow"))

        p:Header(L["Instances"])
        AutoOnly(p:Switch(L["Auto-hide in instances"], nil, "instanceHide"))
        local chipRow = CreateFrame("Frame", nil, p)
        local labels = { party = L["Dungeons"], raid = L["Raids"], pvp = L["PvP"], arena = L["Arenas"], scenario = L["Scenarios"] }
        local order = { "party", "raid", "pvp", "arena" }
        if ns.caps.scenario ~= false then order[#order + 1] = "scenario" end
        local chips, cx = {}, PAD + 14
        for _, key in ipairs(order) do
            local chip = UI.Chip(chipRow, labels[key],
                function() return HideChatDB.instanceTypes[key] and true or false end,
                function(v) HideChatDB.instanceTypes[key] = v; ns.Touch("instanceTypes") end)
            chip:SetPoint("TOPLEFT", cx, -2)
            cx = cx + chip:GetWidth() + 6
            chips[#chips + 1] = chip
        end
        p:Custom(chipRow, 34, 4, 0)
        p:AddRefresher(function() for _, c in ipairs(chips) do c:Render() end end)
        p:AddDep(function() for _, c in ipairs(chips) do c:SetOptionEnabled(IsAuto() and HideChatDB.instanceHide) end end)

        p:Header(L["Inactivity"])
        AutoOnly(p:Slider(L["Inactivity timer"], L["Hide the chat after this many seconds without activity."], "inactivityTimer",
            function(v)
                if v == 0 then return L["off"] end
                if v < 60 then return v .. "s" end
                local m, s = math.floor(v / 60), v % 60
                return (s == 0) and (m .. "m") or (m .. "m " .. s .. "s")
            end))
        AutoOnly(p:Switch(L["Show chat on new message"], L["Only revives a chat the timer hid. Which messages count is set per category on the Messages page."], "inactivityReshow"),
            function() return HideChatDB.inactivityTimer > 0 end)

        p:Header(L["Events"])
        AutoOnly(p:Switch(L["Auto-hide during cinematics"], nil, "hideCinematics"))
        -- Pet battles and vehicles do not exist on every client line.
        if ns.caps.petBattle ~= false then AutoOnly(p:Switch(L["Auto-hide during pet battles"], nil, "hidePetBattle")) end
        if ns.caps.vehicle ~= false then AutoOnly(p:Switch(L["Auto-hide in vehicles"], nil, "hideVehicle")) end

        p:Header(L["Zone Memory"])
        AutoOnly(p:Switch(L["Remember chat state per zone"], L["Restores the hidden/visible state each time you enter a zone."], "zoneMemoryEnabled"))
        p:Buttons({ { L["Clear Memory"], 150, function()
            ns.ClearZoneMemory(); ns.Print(L["Zone memory cleared."])
        end } }, 6)

        p:Header(L["Screenshots"])
        p:Switch(L["Hide chat for screenshots"],
            L["Only works when an addon takes the shot. For the screenshot key, bind Screenshot without chat."], "screenshotHide")
    end,
})

---------------------------------------------------------------------------
-- WINDOWS
---------------------------------------------------------------------------
UI.RegisterPage({
    key = "windows", order = 60, group = "Chat",
    title = "Windows", desc = "Which chat windows are affected, and how other chat addons are handled.",
    icon = "Interface\\Icons\\INV_Misc_Gear_01",
    build = function(p)
        p:Header(L["Managed chat windows"])
        p:Note(L["Windows you switch off are left alone - they stay visible when the chat hides."])
        local row = CreateFrame("Frame", nil, p)
        local chips, cx, cy = {}, PAD + 14, -4
        for i = 1, ns.NumChatWindows() do
            local cf = _G["ChatFrame" .. i]
            local name
            if GetChatWindowInfo then
                local ok, n = pcall(GetChatWindowInfo, i)
                if ok then name = n end
            end
            if cf and ((name and name ~= "") or i == 1) then
                local chip = UI.Chip(row, (name and name ~= "") and name or (L["Window"] .. " " .. i),
                    function() return ns.IsWindowManaged(i) end,
                    function(v)
                        -- only exclusions are stored (a "(not v) and false or nil"
                        -- expression would always yield nil)
                        if v then HideChatDB.windows[i] = nil else HideChatDB.windows[i] = false end
                        ns.Touch("windows")
                    end)
                if cx + chip:GetWidth() > UI.PAGEW - PAD * 2 - 20 then cx = PAD + 14; cy = cy - 32 end
                chip:SetPoint("TOPLEFT", cx, cy)
                cx = cx + chip:GetWidth() + 6
                chips[#chips + 1] = chip
            end
        end
        p:Custom(row, -cy + 30, 4, 0)
        p:AddRefresher(function() for _, c in ipairs(chips) do c:Render() end end)

        p:Header(L["Chat window"])
        p:Switch(L["Keep combat log visible"], L["The combat log tab stays visible when the chat hides."], "keepCombatLog")
        p:Switch(L["Hide typing area"], L["Also hides the box you type in. Turn it off to keep the box on screen."], "hideEditBox")
        p:Switch(L["Show chat on Enter key"], L["Pressing Enter reveals the chat so you can type."], "showOnEnter")
        p:Switch(L["Scroll to recent on unhide"], L["Jumps to the newest message when the chat comes back."], "scrollToRecent")
        p:Switch(L["Hide chat bubbles while hidden"], L["Also switches off the speech bubbles above characters while hidden."], "hideChatBubbles")

        p:Header(L["Compatibility"])
        -- the engine re-parks the frames itself when the method changes while hidden
        p:Switch(L["Alpha mode (Chattynator / Prat / ElvUI)"], L["Dims the chat instead of moving its frames away. Use it with other chat addons."], "alphaMode")
        local noteRow = CreateFrame("Frame", nil, p)
        local note = noteRow:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
        note:SetPoint("TOPLEFT", PAD + 14, -2); note:SetWidth(UI.PAGEW - PAD * 2 - 28); note:SetJustifyH("LEFT")
        p:Block(noteRow, 30, 2, 0)
        local function UpdateNote()
            local found = ns.DetectChatAddons()
            if #found == 0 then
                note:SetText("|c" .. HEX.dim3 .. L["No third-party chat addons detected"] .. "|r")
            elseif not HideChatDB.alphaMode then
                note:SetText("|c" .. HEX.warn .. L["Detected:"] .. " " .. table.concat(found, ", ") .. " -- " .. L["enable Alpha mode"] .. "|r")
            else
                note:SetText("|c" .. HEX.dim .. L["Detected:"] .. " " .. table.concat(found, ", ") .. "|r")
            end
        end
        p:AddRefresher(UpdateNote)
        p:AddDep(UpdateNote)
    end,
})

---------------------------------------------------------------------------
-- BUTTONS
---------------------------------------------------------------------------
UI.RegisterPage({
    key = "buttons", order = 70, group = "Interface",
    title = "Buttons", desc = "The floating button and the minimap button.",
    icon = "Interface\\Icons\\INV_Misc_Key_03",
    build = function(p)
        p:Header(L["Button style"])
        local pick = CreateFrame("Frame", nil, p)
        local styleNames = { icon = L["Icon"], pill = L["Pill"], bubble = L["Bubble"], orb = L["Orb"] }
        local demo = { mode = "hidden", hidden = true, unread = 2, dnd = false, reason = L["Combat"], pinned = false }
        local cards = {}
        local cw = math.floor((UI.PAGEW - PAD * 2 - 24) / 4)
        for i, style in ipairs(ns.BUTTON_STYLES) do
            local card = CreateFrame("Button", nil, pick)
            card:SetSize(cw, 96)
            card:SetPoint("TOPLEFT", PAD + (i - 1) * (cw + 8), 0)
            card.bg = card:CreateTexture(nil, "BACKGROUND"); card.bg:SetAllPoints()
            card.edges = UI.Border(card, C.hairline, 0.85)
            local hl = card:CreateTexture(nil, "HIGHLIGHT"); hl:SetAllPoints(); sct(hl, 1, 1, 1, 0.05)
            card.pv = ns.CreateButtonPreview(card, style)
            card.pv:SetPoint("CENTER", 0, 10)
            local nm = card:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
            nm:SetPoint("BOTTOM", 0, 10); nm:SetText(styleNames[style])
            card.style = style
            card:SetScript("OnClick", function() ns.Set("buttonStyle", style); p:RefreshStyleCards() end)
            cards[i] = card
        end
        function p:RefreshStyleCards()
            if p.RefreshIconPick then p:RefreshIconPick() end
            for _, card in ipairs(cards) do
                card.pv:Paint(demo)
                if card.style == HideChatDB.buttonStyle then
                    sct(card.bg, C.accent[1], C.accent[2], C.accent[3], 0.10)
                    UI.Recolor(card.edges, C.accent[1], C.accent[2], C.accent[3], 0.7)
                else
                    sct(card.bg, C.rowBg[1], C.rowBg[2], C.rowBg[3], 0.85)
                    UI.Recolor(card.edges, C.hairline[1], C.hairline[2], C.hairline[3], 0.85)
                end
            end
        end
        p:Block(pick, 96, 0, 4)
        p:AddRefresher(function() p:RefreshStyleCards() end)

        -- icon choice (only used by the icon style)
        p:Header(L["Button icon"])
        local ic = CreateFrame("Frame", nil, p)
        local iconBtns = {}
        for i, e in ipairs(ns.BUTTON_ICONS) do
            local b = CreateFrame("Button", nil, ic)
            b:SetSize(36, 36); b:SetPoint("TOPLEFT", PAD + 14 + (i - 1) * 42, -10)
            b.tex = b:CreateTexture(nil, "ARTWORK")
            b.tex:SetPoint("TOPLEFT", 3, -3); b.tex:SetPoint("BOTTOMRIGHT", -3, 3)
            b.tex:SetTexture(e[2]); b.tex:SetTexCoord(0.08, 0.92, 0.08, 0.92)
            b.edges = UI.Border(b, C.hairline, 0.9)
            local hl = b:CreateTexture(nil, "HIGHLIGHT"); hl:SetAllPoints(); sct(hl, 1, 1, 1, 0.15)
            b._key = e[1]
            b:SetScript("OnClick", function()
                ns.Set("buttonIconCustom", ""); ns.Set("buttonIcon", e[1]); p:RefreshIconPick()
            end)
            iconBtns[i] = b
        end
        local ci = UI.Input(ic, 300, 28, L["Custom icon: texture path or file ID"])
        ci.box:SetMaxLetters(120)
        ci:SetPoint("TOPLEFT", PAD + 14, -56)
        ci.onChange = function(text)
            local ok = (text == "") or tonumber(text) ~= nil or text:find("\\", 1, true) ~= nil or text:find("/", 1, true) ~= nil
            ci:SetError(not ok)
            if ok then ns.Set("buttonIconCustom", text); p:RefreshIconPick() end
        end
        local hint = ic:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
        hint:SetPoint("LEFT", ci, "RIGHT", 10, 0)
        hint:SetText("|c" .. HEX.dim3 .. "Interface\\Icons\\INV_Misc_Note_01  /  134400|r")
        function p:RefreshIconPick()
            local custom = (HideChatDB.buttonIconCustom or "") ~= ""
            for _, b in ipairs(iconBtns) do
                local sel = (not custom) and b._key == HideChatDB.buttonIcon
                UI.Recolor(b.edges, sel and C.accent[1] or C.hairline[1], sel and C.accent[2] or C.hairline[2], sel and C.accent[3] or C.hairline[3], sel and 1 or 0.9)
                b.tex:SetAlpha(sel and 1 or 0.7)
            end
            if not ci.box:HasFocus() then ci:SetText(HideChatDB.buttonIconCustom or ""); ci:SetError(false) end
            ic:SetAlpha(HideChatDB.buttonStyle == "icon" and 1 or 0.45)
        end
        p:Block(ic, 96, 0, 4)
        p:AddRefresher(function() p:RefreshIconPick() end)
        p:AddDep(function() if p.RefreshIconPick then p:RefreshIconPick() end end)
        ns.RegisterCallback("ButtonsPage", "ACCENT_CHANGED", function() if p._built then p:RefreshStyleCards() end end)

        p:Header(L["Toggle button"])
        p:Switch(L["Show toggle button"], nil, "showButton")
        p:Switch(L["Fade the button when idle"], L["Dims the button until you hover it or a message arrives."], "buttonFadeIdle")
        p:Switch(L["Lock button position"], nil, "lockButton")
        p:Slider(L["Button size"], nil, "buttonScale", Pct)
        p:Slider(L["Button opacity"], nil, "buttonOpacity", Pct)
        p:Switch(L["Show unread badge"], L["A red counter on the buttons while messages were missed."], "buttonBadge")
        p:Buttons({ { L["Reset Position"], 150, function() ns.ResetButtonPos() end } }, 6)

        p:Header(L["Minimap"])
        p:Switch(L["Show minimap button"], nil, "showMinimap")
        UI.Depends(p:Slider(L["Distance from minimap"], L["Gap between the minimap edge and the button."], "minimapOffset",
            function(v) return v .. " px" end), function() return HideChatDB.showMinimap end)
        p:Buttons({ { L["Reset Minimap Pos"], 150, function() ns.ResetMinimapPos() end } }, 6)

        p:Header(L["Launchers"])
        local hasLDB = (LibStub and LibStub("LibDataBroker-1.1", true)) and true or false
        p:Note(L["Addon compartment (Retail), key bindings and /hc work everywhere."]
            .. "\n" .. (hasLDB and L["A Broker display was found - HideChat is listed there."]
                               or L["No Broker display found (Titan Panel, ChocolateBar, ...)."]))
    end,
})
