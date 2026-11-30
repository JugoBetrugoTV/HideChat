local addonName, ns = ...
local L = ns.L
local sct = ns.sct
local UI = ns.UI
local C, HEX, PAD = UI.C, UI.HEX, UI.PAD

---------------------------------------------------------------------------
-- Dashboard: live state, quick switches, presets, statistics, health check.
---------------------------------------------------------------------------
local function Bar(parent, w, h)
    local t = parent:CreateTexture(nil, "ARTWORK")
    t:SetSize(w, h)
    return t
end

UI.RegisterPage({
    key = "dashboard", order = 10, group = "Overview",
    title = "Dashboard", desc = "What the chat is doing right now.",
    icon = "Interface\\Icons\\INV_Misc_Note_01",
    build = function(p)
        local W = UI.PAGEW
        local INNER = W - PAD * 2
        local updaters = {}

        -----------------------------------------------------------------------
        -- Hero
        -----------------------------------------------------------------------
        local hero = CreateFrame("Frame", nil, p)
        local panel = UI.Panel(hero, C.rowBg, 0.9, C.hairline, 0.85)
        panel:SetPoint("TOPLEFT", PAD, 0); panel:SetPoint("BOTTOMRIGHT", -PAD, 0)
        local stripe = panel:CreateTexture(nil, "ARTWORK")
        stripe:SetWidth(3); stripe:SetPoint("TOPLEFT", 0, 0); stripe:SetPoint("BOTTOMLEFT", 0, 0)
        local dot = panel:CreateTexture(nil, "ARTWORK")
        dot:SetSize(12, 12); dot:SetPoint("TOPLEFT", 24, -26)
        local state = UI.BigText(panel, 24)
        state:SetPoint("LEFT", dot, "RIGHT", 12, 0)
        local detail = panel:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
        detail:SetPoint("TOPLEFT", 24, -56); detail:SetWidth(INNER - 190); detail:SetJustifyH("LEFT")
        detail:SetSpacing(3)
        local modeSeg = UI.Segmented(panel, { { "show", L["Show"] }, { "hide", L["Hide"] }, { "auto", L["Automatic"] } },
            function(v) ns.SetMode(v) end)
        modeSeg:SetPoint("TOPRIGHT", -18, -20)
        local logBtn = UI.Button(panel, L["Message log"], 130, function() ns.OpenLog() end, "default", 28)
        logBtn:SetPoint("TOPRIGHT", modeSeg, "BOTTOMRIGHT", 0, -12)
        p:Block(hero, 124, 0, 4)

        updaters[#updaters + 1] = function()
            local hidden = ns.isHidden
            local r, g, b
            if hidden then r, g, b = C.danger[1], C.danger[2], C.danger[3]
            else r, g, b = C.accent[1], C.accent[2], C.accent[3] end
            sct(stripe, r, g, b, 1)
            sct(dot, r, g, b, 0.55 + 0.45 * (0.5 + 0.5 * math.sin(GetTime() * 3.2)))
            state:SetText(hidden and L["Chat is hidden"] or L["Chat is visible"])
            state:SetTextColor(r, g, b)
            local labels = ns.ActiveReasonLabels()
            local lines = {}
            if hidden then
                lines[#lines + 1] = (#labels > 0) and (L["Hidden by:"] .. " " .. table.concat(labels, ", ")) or L["Hidden manually."]
            else
                lines[#lines + 1] = (#labels > 0) and (L["Pending triggers:"] .. " " .. table.concat(labels, ", ")) or L["Everything is in view."]
            end
            if next(ns._locks) then
                local locks = {}
                for k in pairs(ns._locks) do locks[#locks + 1] = ns.ReasonLabel(k) end
                table.sort(locks)
                lines[#lines + 1] = L["Kept visible by:"] .. " " .. table.concat(locks, ", ")
            end
            modeSeg:SetValue(ns.GetMode())
            if ns.IsDND() then lines[#lines + 1] = "|c" .. HEX.warn .. L["Do not disturb is on."] .. "|r" end
            local n = ns.GetUnread()
            lines[#lines + 1] = (n > 0) and ("|c" .. HEX.warn .. string.format(L["%d unread"], n) .. "|r")
                                          or ("|c" .. HEX.dim2 .. L["No missed messages."] .. "|r")
            detail:SetText("|c" .. HEX.dim .. table.concat(lines, "\n") .. "|r")
            logBtn:SetLabel(L["Message log"] .. (n > 0 and (" (" .. n .. ")") or ""))
        end

        -----------------------------------------------------------------------
        -- Quick switches
        -----------------------------------------------------------------------
        p:Header(L["Quick switches"])
        local grid = CreateFrame("Frame", nil, p)
        local lastTimer = 5
        local tiles = {
            { L["Auto-hide in combat"],    function() return HideChatDB.combat end,          function(v) ns.Set("combat", v) end },
            { L["Auto-hide in instances"], function() return HideChatDB.instanceHide end,    function(v) ns.Set("instanceHide", v) end },
            { L["Show on mouse-over"],     function() return HideChatDB.mouseoverReveal end, function(v) ns.Set("mouseoverReveal", v) end },
            { L["Inactivity timer"],       function() return HideChatDB.inactivityTimer > 0 end,
              function(v)
                  if v then ns.Set("inactivityTimer", lastTimer > 0 and lastTimer or 5)
                  else lastTimer = HideChatDB.inactivityTimer; ns.Set("inactivityTimer", 0) end
              end },
            { L["Show alerts while hidden"], function() return HideChatDB.whisperPass end,   function(v) ns.Set("whisperPass", v) end },
            { L["Fade"],                   function() return HideChatDB.fade end,            function(v) ns.Set("fade", v) end },
            { L["Do not disturb"],         function() return HideChatDB.dnd end,             function(v) ns.Set("dnd", v) end },
            { L["Keep a message log"],     function() return HideChatDB.logEnabled end,      function(v) ns.Set("logEnabled", v) end },
            { L["Peek at the chat on keyword"], function() return HideChatDB.keywordReveal end, function(v) ns.Set("keywordReveal", v) end },
        }
        local GAP = 8
        local tw = math.floor((INNER - GAP * 2) / 3)
        local tileObjs = {}
        for i, t in ipairs(tiles) do
            local col, row = (i - 1) % 3, math.floor((i - 1) / 3)
            local b = CreateFrame("Button", nil, grid)
            b:SetSize(tw, 52)
            b:SetPoint("TOPLEFT", PAD + col * (tw + GAP), -row * (52 + GAP))
            local bg = b:CreateTexture(nil, "BACKGROUND"); bg:SetAllPoints()
            local edges = UI.Border(b, C.hairline, 0.85)
            local hl = b:CreateTexture(nil, "HIGHLIGHT"); hl:SetAllPoints(); sct(hl, 1, 1, 1, 0.04)
            local name = b:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
            name:SetPoint("TOPLEFT", 12, -10); name:SetWidth(tw - 24); name:SetJustifyH("LEFT"); name:SetText(t[1])
            name:SetWordWrap(false)
            local st = b:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
            st:SetPoint("BOTTOMLEFT", 12, 9)
            local pill = b:CreateTexture(nil, "ARTWORK"); pill:SetSize(30, 4)
            pill:SetPoint("BOTTOMRIGHT", -12, 13)
            function b:Render()
                local on = t[2]()
                if on then
                    sct(bg, C.accent[1], C.accent[2], C.accent[3], 0.10)
                    UI.Recolor(edges, C.accent[1], C.accent[2], C.accent[3], 0.45)
                    sct(pill, C.accent, 1)
                    st:SetText("|c" .. HEX.accent .. L["on"] .. "|r")
                else
                    sct(bg, C.rowBg[1], C.rowBg[2], C.rowBg[3], 0.85)
                    UI.Recolor(edges, C.hairline[1], C.hairline[2], C.hairline[3], 0.85)
                    sct(pill, C.knobOff, 0.6)
                    st:SetText("|c" .. HEX.dim2 .. L["off"] .. "|r")
                end
            end
            b:SetScript("OnClick", function(self) t[3](not t[2]()); self:Render(); UI.RefreshAll() end)
            UI.Themed(function() b:Render() end)
            tileObjs[#tileObjs + 1] = b
        end
        p:Block(grid, 52 * 3 + GAP * 2, 0, 0)
        p:AddRefresher(function() for _, b in ipairs(tileObjs) do b:Render() end end)

        -----------------------------------------------------------------------
        -- Presets
        -----------------------------------------------------------------------
        p:Header(L["Presets"])
        local pre = CreateFrame("Frame", nil, p)
        local n = #ns.PRESETS
        local pw = math.floor((INNER - GAP * (n - 1)) / n)
        for i, preset in ipairs(ns.PRESETS) do
            local b = CreateFrame("Button", nil, pre)
            b:SetSize(pw, 84)
            b:SetPoint("TOPLEFT", PAD + (i - 1) * (pw + GAP), 0)
            local bg = b:CreateTexture(nil, "BACKGROUND"); bg:SetAllPoints(); sct(bg, C.rowBg, 0.85)
            UI.Border(b, C.hairline, 0.85)
            local hl = b:CreateTexture(nil, "HIGHLIGHT"); hl:SetAllPoints(); sct(hl, 1, 1, 1, 0.05)
            local top = b:CreateTexture(nil, "ARTWORK"); top:SetHeight(2)
            top:SetPoint("TOPLEFT", 1, -1); top:SetPoint("TOPRIGHT", -1, -1)
            UI.Themed(function() sct(top, C.accent, 0.8) end)
            local nm = b:CreateFontString(nil, "OVERLAY", "GameFontNormal")
            nm:SetPoint("TOPLEFT", 10, -12); nm:SetText(preset.name)
            local ds = b:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
            ds:SetPoint("TOPLEFT", 10, -30); ds:SetWidth(pw - 18); ds:SetJustifyH("LEFT")
            ds:SetJustifyV("TOP"); ds:SetHeight(48)
            ds:SetText("|c" .. HEX.dim .. preset.desc .. "|r")
            b:SetScript("OnClick", function()
                ns.ApplyPreset(preset.key)
                ns.Print(string.format(L["Preset \"%s\" applied."], preset.name))
                UI.RefreshAll()
            end)
        end
        p:Block(pre, 84, 0, 4)
        local undoRow = CreateFrame("Frame", nil, p)
        local undoBtn = UI.Button(undoRow, L["Undo last preset"], 170, function() ns.UndoPreset(); UI.RefreshAll() end, "default", 24)
        undoBtn:SetPoint("TOPLEFT", PAD, 0)
        p:Block(undoRow, 26, 2, 0)
        updaters[#updaters + 1] = function() undoBtn:SetEnabledLook(ns.HasPresetUndo()) end

        -----------------------------------------------------------------------
        -- Statistics
        -----------------------------------------------------------------------
        p:Header(L["Statistics"])
        local stats = CreateFrame("Frame", nil, p)
        local sp = UI.Panel(stats, C.rowBg, 0.85, C.hairline, 0.85)
        sp:SetPoint("TOPLEFT", PAD, 0); sp:SetPoint("BOTTOMRIGHT", -PAD, 0)
        local mode = "session"
        local seg = UI.Segmented(sp, { { "session", L["This session"] }, { "total", L["All time"] } },
            function(v) mode = v end)
        seg:SetPoint("TOPRIGHT", -12, -10); seg:SetValue(mode)
        local numTiles = {}
        local labels = { L["Times hidden"], L["Time hidden"], L["Messages missed"], L["Rules active"] }
        local nw = math.floor((INNER - 24) / 4)
        for i = 1, 4 do
            local num = UI.BigText(sp, 22)
            num:SetPoint("TOPLEFT", 14 + (i - 1) * nw, -40)
            local cap = sp:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
            cap:SetPoint("TOPLEFT", num, "BOTTOMLEFT", 0, -3); cap:SetText("|c" .. HEX.dim .. labels[i] .. "|r")
            numTiles[i] = num
        end
        local rcap = sp:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
        rcap:SetPoint("TOPLEFT", 14, -98); rcap:SetText("|c" .. HEX.dim .. L["What hides the chat"] .. "|r")
        local rows = {}
        for i = 1, 5 do
            local lab = sp:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
            lab:SetPoint("TOPLEFT", 14, -116 - (i - 1) * 18); lab:SetWidth(110); lab:SetJustifyH("LEFT")
            local bar = Bar(sp, 10, 8); bar:SetPoint("TOPLEFT", 130, -119 - (i - 1) * 18)
            local cnt = sp:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
            cnt:SetPoint("LEFT", bar, "RIGHT", 8, 0)
            rows[i] = { lab = lab, bar = bar, cnt = cnt }
        end
        local none = sp:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
        none:SetPoint("TOPLEFT", 14, -118); none:SetText("|c" .. HEX.dim3 .. L["Nothing recorded yet."] .. "|r")
        p:Block(stats, 220, 0, 4)

        updaters[#updaters + 1] = function()
            local s = ns.GetStats()
            if not s then return end
            local d = (mode == "total") and s.total or s.session
            local active, total = 0, #HideChatDB.rules
            for _, r in ipairs(HideChatDB.rules) do if ns.RuleActive(r.id) then active = active + 1 end end
            numTiles[1]:SetText(tostring(d.hides or 0))
            numTiles[2]:SetText(ns.FormatDuration(d.seconds or 0))
            numTiles[3]:SetText(tostring(d.missed or 0))
            numTiles[4]:SetText(active .. "/" .. total)
            for i = 1, 4 do numTiles[i]:SetTextColor(C.accent[1], C.accent[2], C.accent[3]) end

            local list = {}
            for k, v in pairs(d.byReason or {}) do list[#list + 1] = { k, v } end
            table.sort(list, function(a, b) if a[2] ~= b[2] then return a[2] > b[2] end return a[1] < b[1] end)
            local maxv = list[1] and list[1][2] or 1
            none:SetShown(#list == 0)
            for i = 1, 5 do
                local r, e = rows[i], list[i]
                if e then
                    r.lab:SetText(ns.ReasonLabel(e[1])); r.lab:Show()
                    r.bar:SetWidth(math.max(4, (INNER - 220) * e[2] / maxv)); r.bar:Show()
                    sct(r.bar, C.accent, 0.85)
                    r.cnt:SetText(tostring(e[2])); r.cnt:Show()
                else
                    r.lab:Hide(); r.bar:Hide(); r.cnt:Hide()
                end
            end
        end

        -----------------------------------------------------------------------
        -- Health check
        -----------------------------------------------------------------------
        p:Header(L["Status check"])
        local health = CreateFrame("Frame", nil, p)
        local hp = UI.Panel(health, C.rowBg, 0.85, C.hairline, 0.85)
        hp:SetPoint("TOPLEFT", PAD, 0); hp:SetPoint("BOTTOMRIGHT", -PAD, 0)
        local hrows = {}
        for i = 1, 5 do
            local d = hp:CreateTexture(nil, "ARTWORK"); d:SetSize(8, 8)
            d:SetPoint("TOPLEFT", 16, -17 - (i - 1) * 24)
            local t = hp:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
            t:SetPoint("LEFT", d, "RIGHT", 10, 0); t:SetWidth(INNER - 60); t:SetJustifyH("LEFT")
            hrows[i] = { dot = d, text = t }
        end
        p:Block(health, 5 * 24 + 18, 0, 0)

        local function Row(i, level, text)
            local c = (level == "ok") and C.ok or (level == "warn" and C.warn or C.dim)
            sct(hrows[i].dot, c[1], c[2], c[3], 1)
            hrows[i].text:SetText(text)
        end
        local function Bound(action)
            local k1, k2 = GetBindingKey(action)
            return k1 and (k2 and (k1 .. ", " .. k2) or k1) or nil
        end
        local function UpdateHealth()
            local k = Bound("HIDECHAT_TOGGLE")
            if k then Row(1, "ok", L["Toggle key"] .. ": " .. k)
            else Row(1, "warn", L["Toggle key"] .. ": " .. L["not bound (ESC > Key Bindings > HideChat)"]) end
            local pk = Bound("HIDECHAT_PEEK")
            Row(2, pk and "ok" or "info", L["Peek key"] .. ": " .. (pk or L["not bound"]))

            local found = ns.DetectChatAddons()
            if #found == 0 then Row(3, "ok", L["No third-party chat addons detected"])
            elseif HideChatDB.alphaMode then Row(3, "ok", L["Detected:"] .. " " .. table.concat(found, ", "))
            else Row(3, "warn", L["Detected:"] .. " " .. table.concat(found, ", ") .. " -- " .. L["enable Alpha mode"]) end

            local rules = #HideChatDB.rules
            Row(4, "info", string.format(L["%d rules defined"], rules))
            Row(5, "info", string.format(L["%d messages in the log"], ns.LogCount()) ..
                "   |c" .. HEX.dim2 .. L["Profile"] .. ": " .. ns.ActiveProfileName() .. "|r")
        end
        updaters[#updaters + 1] = UpdateHealth

        -----------------------------------------------------------------------
        local acc = 0
        local function UpdateAll() for _, fn in ipairs(updaters) do pcall(fn) end end
        p:SetScript("OnUpdate", function(_, dt)
            acc = acc + dt
            if acc > 0.25 then acc = 0; UpdateAll() end
        end)
        p:AddRefresher(UpdateAll)
        p._onShow = UpdateAll
    end,
})
