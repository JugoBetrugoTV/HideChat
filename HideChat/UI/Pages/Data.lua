local addonName, ns = ...
local L = ns.L
local sct = ns.sct
local UI = ns.UI
local C, HEX, PAD = UI.C, UI.HEX, UI.PAD

---------------------------------------------------------------------------
-- Profile dialogs
---------------------------------------------------------------------------
local function EditText(self)
    local eb = self.EditBox or self.editBox
    return eb and eb:GetText()
end

local function SetEditText(self, text)
    local eb = self.EditBox or self.editBox
    if eb then eb:SetText(text or "") end
end

local function Refresh() UI.RefreshAll() end

-- Enter in the name field confirms the dialog (the stock popup ignores it
-- unless told what to do). The accept button is looked up defensively: its
-- field name changed between client versions.
local function AcceptOnEnter(self)
    local d = self:GetParent()
    local b = d and (d.button1 or d.Button1 or (d.ButtonContainer and d.ButtonContainer.Button1))
    if b and b.Click then pcall(b.Click, b) end
end

-- Import is two steps: the string first, then the name to store it under.
local pendingImport

ns.OnLocale(function()
StaticPopupDialogs["HIDECHAT_NEW_PROFILE"] = {
    text = L["HideChat - New profile name:"],
    button1 = L["Create"], button2 = L["Cancel"], hasEditBox = true, EditBoxOnEnterPressed = AcceptOnEnter,
    OnAccept = function(self)
        local n = EditText(self)
        if n and n ~= "" and ns.CreateProfile(n, false) then Refresh() end
    end,
    timeout = 0, whileDead = true, hideOnEscape = true,
}
StaticPopupDialogs["HIDECHAT_COPY_PROFILE"] = {
    text = L["HideChat - Copy current profile to:"],
    button1 = L["Copy"], button2 = L["Cancel"], hasEditBox = true, EditBoxOnEnterPressed = AcceptOnEnter,
    OnShow = function(self) SetEditText(self, ns.ActiveProfileName() .. " (Copy)") end,
    OnAccept = function(self)
        local n = EditText(self)
        if n and n ~= "" and ns.CreateProfile(n, true) then Refresh() end
    end,
    timeout = 0, whileDead = true, hideOnEscape = true,
}
StaticPopupDialogs["HIDECHAT_RENAME_PROFILE"] = {
    text = L["HideChat - Rename profile \"%s\" to:"],
    button1 = L["Rename"], button2 = L["Cancel"], hasEditBox = true, EditBoxOnEnterPressed = AcceptOnEnter,
    OnShow = function(self) SetEditText(self, ns.ActiveProfileName()) end,
    OnAccept = function(self)
        local n = EditText(self)
        if n and n ~= "" and ns.RenameProfile(ns.ActiveProfileName(), n) then Refresh() end
    end,
    timeout = 0, whileDead = true, hideOnEscape = true,
}
StaticPopupDialogs["HIDECHAT_DELETE_PROFILE"] = {
    text = L["HideChat - Delete profile \"%s\"?"],
    button1 = L["Delete"], button2 = L["Cancel"],
    OnAccept = function() ns.DeleteProfile(ns.ActiveProfileName()); Refresh() end,
    timeout = 0, whileDead = true, hideOnEscape = true,
}
StaticPopupDialogs["HIDECHAT_RESET_ALL"] = {
    text = L["HideChat - Reset all settings to defaults?"],
    button1 = L["Reset"], button2 = L["Cancel"],
    OnAccept = function()
        ns.ResetAllSettings()
        ns.Print(L["Settings reset to defaults."])
    end,
    timeout = 0, whileDead = true, hideOnEscape = true,
}

StaticPopupDialogs["HIDECHAT_IMPORT_NAME"] = {
    text = L["HideChat - Name for the imported profile:"],
    button1 = L["Import"], button2 = L["Cancel"], hasEditBox = true, EditBoxOnEnterPressed = AcceptOnEnter,
    OnShow = function(self) SetEditText(self, "Imported " .. date("%H:%M")) end,
    OnAccept = function(self)
        local name = EditText(self)
        if pendingImport and name and name ~= "" then
            if ns.ImportProfile(pendingImport, name) then Refresh() end
        end
        pendingImport = nil
    end,
    OnCancel = function() pendingImport = nil end,
    timeout = 0, whileDead = true, hideOnEscape = true,
}
end)

function ns.ShowImportDialog()
    UI.ShowText({
        title = L["Import profile"], hint = L["Paste an export string (HC2:... or HC1:...) and press Import."],
        text = "", acceptLabel = L["Import"],
        onAccept = function(text)
            if text and text ~= "" then
                pendingImport = text
                StaticPopup_Show("HIDECHAT_IMPORT_NAME")
            end
        end,
    })
end

function ns.ShowExportDialog(name)
    local str = ns.ExportProfile(name)
    if not str then ns.Print(L["Profile not found."]); return end
    UI.ShowText({
        title = L["Export profile"], hint = string.format(L["Export string for \"%s\":"], name or ns.ActiveProfileName()),
        text = str, readOnly = true,
    })
end

---------------------------------------------------------------------------
-- PROFILES
---------------------------------------------------------------------------
UI.RegisterPage({
    key = "profiles", order = 80, group = "Data",
    title = "Profiles", desc = "Settings sets per character, presets and sharing.",
    icon = "Interface\\Icons\\INV_Misc_Book_09",
    build = function(p)
        p:Header(L["Profiles"])
        local card = CreateFrame("Frame", nil, p)
        local cap = card:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
        cap:SetPoint("TOPLEFT", PAD + 14, -10)
        cap:SetText("|c" .. HEX.dim .. L["Active:"] .. "|r")
        local name = UI.BigText(card, 18)
        name:SetPoint("TOPLEFT", PAD + 14, -26)
        p:Custom(card, 60)

        -- one chip per profile; click to switch
        local chipRow = CreateFrame("Frame", nil, p)
        local chipPool = {}
        local function RebuildChips()
            for _, c in ipairs(chipPool) do c:Hide() end
            local names = ns.GetProfileNames()
            local x, y = PAD + 14, -4
            for i, n in ipairs(names) do
                local c = chipPool[i]
                if not c then
                    c = UI.Chip(chipRow, n,
                        function() return chipPool[i] and ns.ActiveProfileName() == chipPool[i]._name end,
                        function() ns.LoadProfile(chipPool[i]._name); UI.RefreshAll() end)
                    chipPool[i] = c
                end
                c._name = n
                c:SetLabel(n)
                c:Render()
                if x + c:GetWidth() > UI.PAGEW - PAD * 2 - 14 then x = PAD + 14; y = y - 32 end
                c:ClearAllPoints(); c:SetPoint("TOPLEFT", x, y)
                c:Show()
                x = x + c:GetWidth() + 6
            end
            local h = -y + 30
            chipRow:SetHeight(h)
            for _, it in ipairs(p._items) do if it.f == chipRow then it.h = h end end
            name:SetText("|c" .. HEX.white .. ns.ActiveProfileName() .. "|r  |c" .. HEX.dim2 .. #names .. "|r")
            if p._built then p:Relayout() end
        end
        p:Custom(chipRow, 34, 0, 0)
        p:AddRefresher(RebuildChips)

        p:Buttons({
            { L["New"], 76, function() StaticPopup_Show("HIDECHAT_NEW_PROFILE") end, "accent" },
            { L["Copy"], 76, function() StaticPopup_Show("HIDECHAT_COPY_PROFILE") end, "accent" },
            { L["Rename"], 82, function()
                if ns.ActiveProfileName() == "Default" then ns.Print(L["Cannot rename the Default profile."]); return end
                StaticPopup_Show("HIDECHAT_RENAME_PROFILE", ns.ActiveProfileName())
            end },
            { L["Delete"], 82, function()
                if ns.ActiveProfileName() == "Default" then ns.Print(L["Cannot delete Default profile."]); return end
                StaticPopup_Show("HIDECHAT_DELETE_PROFILE", ns.ActiveProfileName())
            end, "danger" },
        }, 4)

        p:Header(L["Share"])
        p:Buttons({
            { L["Export"], 120, function() ns.ShowExportDialog() end, "accent" },
            { L["Import"], 120, function() ns.ShowImportDialog() end, "accent" },
        })

        p:Header(L["Presets"])
        p:Note(L["A preset changes several options of the active profile at once. You can undo it right after."], 28)
        for _, preset in ipairs(ns.PRESETS) do
            local row = CreateFrame("Frame", nil, p)
            local t = row:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
            t:SetPoint("TOPLEFT", PAD + 14, -9); t:SetText(preset.name)
            local d = row:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
            d:SetPoint("TOPLEFT", PAD + 14, -26); d:SetWidth(UI.PAGEW - PAD * 2 - 150); d:SetJustifyH("LEFT")
            d:SetText("|c" .. HEX.dim .. preset.desc .. "|r")
            local b = UI.Button(row, L["Apply"], 80, function()
                ns.ApplyPreset(preset.key)
                ns.Print(string.format(L["Preset \"%s\" applied."], preset.name))
                UI.RefreshAll()
            end, "accent", 26)
            b:SetPoint("RIGHT", -(PAD + 14), 0)
            p:Custom(row, 50)
        end
        local undo = p:Buttons({ { L["Undo last preset"], 170, function()
            ns.UndoPreset(); UI.RefreshAll()
        end } }, 6)
        p:AddDep(function() undo.buttons[1]:SetEnabledLook(ns.HasPresetUndo()) end)
        p:AddRefresher(function() undo.buttons[1]:SetEnabledLook(ns.HasPresetUndo()) end)

        p:Header(L["Specialization"])
        local sprow = CreateFrame("Frame", nil, p)
        local specNote = sprow:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
        specNote:SetPoint("LEFT", PAD + 14, 0); specNote:SetWidth(UI.PAGEW - PAD * 2 - 160); specNote:SetJustifyH("LEFT")
        if ns.HasSpecProfiles() then
            local bind = UI.Button(sprow, L["Bind to Spec"], 120, function()
                local idx = GetSpecialization()
                if not idx then return end
                HideChatDB.specProfiles[idx] = ns.ActiveProfileName()
                ns.Print(string.format(L["Spec %d > %s"], idx, ns.ActiveProfileName()))
                UI.RefreshAll()
            end, "accent")
            bind:SetPoint("RIGHT", -(PAD + 14), 0)
            p:AddRefresher(function()
                local idx = GetSpecialization()
                local bound = idx and HideChatDB.specProfiles[idx]
                if bound then
                    specNote:SetText("|c" .. HEX.dim .. "Spec " .. idx .. "  >  " .. bound .. "|r")
                else
                    specNote:SetText("|c" .. HEX.dim2 .. L["No spec binding"] .. "|r")
                end
            end)
        else
            specNote:SetText("|c" .. HEX.dim2 .. L["Spec profiles: not available on this client"] .. "|r")
        end
        p:Custom(sprow, 40)
    end,
})

---------------------------------------------------------------------------
-- TOOLS  (diagnostics, statistics, reset, about)
---------------------------------------------------------------------------
UI.RegisterPage({
    key = "tools", order = 90, group = "Data",
    title = "Tools", desc = "Diagnostics, statistics and reset.",
    icon = "Interface\\Icons\\INV_Gizmo_01",
    build = function(p)
        p:Header(L["Live state"])
        local live = CreateFrame("Frame", nil, p)
        local txt = live:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
        txt:SetPoint("TOPLEFT", PAD + 14, -10); txt:SetWidth(UI.PAGEW - PAD * 2 - 28)
        txt:SetJustifyH("LEFT"); txt:SetSpacing(4)
        p:Custom(live, 112)
        local function Update()
            local reasons = ns.ActiveReasonLabels()
            local locks = {}
            for k in pairs(ns._locks) do locks[#locks + 1] = ns.ReasonLabel(k) end
            table.sort(locks)
            txt:SetText(
                "|c" .. HEX.dim .. L["Chat:"] .. "|r  " .. (ns.isHidden and ("|c" .. HEX.danger .. L["hidden"]) or ("|c" .. HEX.accent .. L["visible"])) .. "|r\n" ..
                "|c" .. HEX.dim .. L["Hidden by:"] .. "|r  " .. (#reasons > 0 and table.concat(reasons, ", ") or "-") .. "\n" ..
                "|c" .. HEX.dim .. L["Kept visible by:"] .. "|r  " .. (#locks > 0 and table.concat(locks, ", ") or "-") .. "\n" ..
                "|c" .. HEX.dim .. L["Mode:"] .. "|r  " .. (ns.UseAlphaMethod() and "alpha" or "reparent") .. "\n" ..
                "|c" .. HEX.dim .. L["Client"] .. ":|r  " .. ns.clientLabel .. "\n" ..
                "|c" .. HEX.dim .. L["Chat addons:"] .. "|r  " .. (#ns.DetectChatAddons() > 0 and table.concat(ns.DetectChatAddons(), ", ") or "-"))
        end
        local acc = 0
        p:SetScript("OnUpdate", function(_, dt)
            acc = acc + dt
            if acc > 0.4 then acc = 0; Update() end
        end)
        p:AddRefresher(Update)

        p:Header(L["Diagnostics"])
        p:Buttons({
            { L["Show report"], 140, function()
                UI.ShowText({ title = L["Diagnostic report"], hint = L["Copy this into a bug report."],
                              text = ns.BuildReport(), readOnly = true })
            end, "accent" },
            { L["Print to chat"], 140, function() ns.PrintDebug() end },
        })
        p:Note(L["Tip: /hc debug prints the same report into the chat window."], 24)

        p:Header(L["Statistics"])
        p:Switch(L["Collect statistics"], nil, "trackStats")
        p:Buttons({ { L["Reset statistics"], 160, function() ns.ResetStats() end, "danger" } }, 6)

        p:Header(L["Reset"])
        p:Buttons({ { L["Reset All Settings"], 170, function() StaticPopup_Show("HIDECHAT_RESET_ALL") end, "danger" } })

        p:Header(L["Commands"])
        local cmd = CreateFrame("Frame", nil, p)
        local hint = cmd:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
        hint:SetPoint("TOPLEFT", PAD + 14, -2); hint:SetWidth(UI.PAGEW - PAD * 2 - 28)
        hint:SetJustifyH("LEFT"); hint:SetSpacing(4)
        local lines = {}
        for _, c in ipairs(ns.CommandList and ns.CommandList() or {}) do
            lines[#lines + 1] = "|c" .. HEX.dim .. c.usage .. "|r  --  " .. c.help
        end
        hint:SetText(table.concat(lines, "\n") .. "\n|c" .. HEX.dim2 .. L["Key Bindings: ESC > Key Bindings > HideChat"] .. "|r")
        p:Block(cmd, math.max(120, 20 + #lines * 16), 4, 0)

        local foot = CreateFrame("Frame", nil, p)
        local fl = foot:CreateTexture(nil, "ARTWORK")
        fl:SetHeight(1); fl:SetPoint("TOPLEFT", PAD, 0); fl:SetPoint("TOPRIGHT", -PAD, 0); sct(fl, C.hairline, 0.7)
        local ft = foot:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
        ft:SetPoint("TOP", 0, -12)
        ft:SetText("|c" .. HEX.dim3 .. "HideChat v" .. ns.version .. "   by JugoBetrugoTV|r")
        local fc = foot:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
        fc:SetPoint("TOP", ft, "BOTTOM", 0, -4)
        fc:SetText("|c" .. HEX.dim3 .. L["Client"] .. ": " .. ns.clientLabel .. "  |  API " .. ns.API_VERSION .. "|r")
        p:Block(foot, 52, 6, 0)
    end,
})
