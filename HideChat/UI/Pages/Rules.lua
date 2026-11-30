local addonName, ns = ...
local L = ns.L
local sct = ns.sct
local UI = ns.UI
local C, HEX, PAD = UI.C, UI.HEX, UI.PAD

---------------------------------------------------------------------------
-- Rules page: "when <condition> then <action>" editor.
---------------------------------------------------------------------------
local CARD_H, CARD_GAP = 74, 8

-- A button that steps through a list of values (left = next, right = previous).
local function Cycler(parent, w, getList, getIndex, onPick)
    local b = UI.Button(parent, "", w, nil, "default", 26)
    b:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    b:SetScript("OnClick", function(self, button)
        local list = getList()
        if #list == 0 then return end
        local i = getIndex() or 0
        i = (button == "RightButton") and (i - 1) or (i + 1)
        if i < 1 then i = #list elseif i > #list then i = 1 end
        onPick(list[i])
    end)
    b:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_TOP")
        GameTooltip:AddLine(L["Click to change, right-click to go back"], 0.8, 0.8, 0.8)
        GameTooltip:Show()
    end)
    b:SetScript("OnLeave", function() GameTooltip:Hide() end)
    return b
end

local function IndexOf(list, v)
    for i, x in ipairs(list) do if x == v then return i end end
end

local function BuildCard(parent)
    local cat = ns.RuleCatalog
    local card = UI.Panel(parent, C.rowBg, 0.9, C.hairline, 0.85)
    card:SetHeight(CARD_H)

    -- enable switch (small)
    local on = UI.Chip(card, L["On"], function() return card.rule and card.rule.on end, function(v)
        card.rule.on = v; ns.Touch("rules")
    end)
    on:SetPoint("TOPLEFT", 12, -10)

    local when = card:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
    when:SetPoint("LEFT", on, "RIGHT", 10, 0)
    when:SetText(L["When"])

    local neg = UI.Chip(card, L["NOT"], function() return card.rule and card.rule.neg end, function(v)
        card.rule.neg = v; ns.Touch("rules")
    end)
    neg:SetPoint("LEFT", when, "RIGHT", 8, 0)

    local available = {}
    local cond = Cycler(card, 190,
        function()
            wipe(available)
            for _, k in ipairs(cat.order) do
                if ns.RuleConditionAvailable(k) then available[#available + 1] = k end
            end
            return available
        end,
        function() return IndexOf(available, card.rule.cond) end,
        function(k)
            card.rule.cond = k
            card.rule.param = (cat.conditions[k].param == "instance") and "none" or nil
            ns.Touch("rules")
        end)
    cond:SetPoint("LEFT", neg, "RIGHT", 8, 0)

    local paramCycler = Cycler(card, 120,
        function() return cat.instanceParams end,
        function() return IndexOf(cat.instanceParams, card.rule.param) end,
        function(v) card.rule.param = v; ns.Touch("rules") end)
    paramCycler:SetPoint("LEFT", cond, "RIGHT", 6, 0)

    local paramInput = UI.Input(card, 130, 26, L["zone..."])
    paramInput:SetPoint("LEFT", cond, "RIGHT", 6, 0)
    paramInput.onChange = function(text)
        if card.binding then return end
        card.rule.param = text; ns.Touch("rules")
    end

    -- second line
    local thenText = card:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
    thenText:SetPoint("TOPLEFT", 12 + 8, -48)
    thenText:SetText(L["then"])
    local act = Cycler(card, 190,
        function() return cat.actions end,
        function() return IndexOf(cat.actions, card.rule.act) end,
        function(v) card.rule.act = v; ns.Touch("rules") end)
    act:SetPoint("LEFT", thenText, "RIGHT", 10, 0)

    local state = card:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    state:SetPoint("LEFT", act, "RIGHT", 14, 0)

    local function Small(label, tip, fn, style)
        local b = UI.Button(card, label, 26, fn, style, 24)
        b:SetScript("OnEnter", function(self)
            GameTooltip:SetOwner(self, "ANCHOR_TOP"); GameTooltip:AddLine(tip, 1, 1, 1); GameTooltip:Show()
        end)
        b:SetScript("OnLeave", function() GameTooltip:Hide() end)
        return b
    end
    local del = Small("X", L["Delete rule"], function() ns.RemoveRule(card.rule.id) end, "danger")
    del:SetPoint("TOPRIGHT", -10, -9)
    local down = Small("v", L["Move down"], function() ns.MoveRule(card.rule.id, 1) end)
    down:SetPoint("RIGHT", del, "LEFT", -4, 0)
    local up = Small("^", L["Move up"], function() ns.MoveRule(card.rule.id, -1) end)
    up:SetPoint("RIGHT", down, "LEFT", -4, 0)

    function card:Bind(rule)
        self.rule = rule
        self.binding = true
        local c = cat.conditions[rule.cond]
        cond:SetLabel(c and c.label or tostring(rule.cond))
        act:SetLabel(cat.actionLabel[rule.act] or tostring(rule.act))
        paramCycler:Hide(); paramInput:Hide()
        if c and c.param == "instance" then
            paramCycler:SetLabel(cat.instanceLabel[rule.param] or "?")
            paramCycler:Show()
        elseif c and c.param == "text" then
            paramInput:SetPlaceholder(c.hint or "")
            -- never rewrite the text while it is being typed (the cursor would jump)
            if not paramInput.box:HasFocus() then paramInput:SetText(rule.param or "") end
            paramInput:Show()
        end
        on:Render(); neg:Render()
        card:SetAlpha(rule.on and 1 or 0.6)
        self.binding = false
        self:RefreshState()
    end

    function card:RefreshState()
        if not self.rule then return end
        if not self.rule.on then
            state:SetText("|c" .. HEX.dim3 .. L["disabled"] .. "|r")
        elseif ns.RuleActive(self.rule.id) then
            state:SetText("|c" .. HEX.ok .. L["active now"] .. "|r")
        else
            state:SetText("|c" .. HEX.dim2 .. L["waiting"] .. "|r")
        end
    end
    UI.Themed(function() on:Render(); neg:Render() end)
    return card
end

UI.RegisterPage({
    key = "rules", order = 40, group = "Chat",
    title = "Rules", desc = "Your own triggers: when something is true, hide, show or protect the chat.",
    icon = "Interface\\Icons\\INV_Scroll_03",
    build = function(p)
        p:Header(L["Your rules"])
        p:Note(L["Hide: the chat stays hidden while the condition holds. Show: reveals the chat once. Keep visible: automatic hiding (combat, inactivity, ...) is postponed while it holds."], 44)

        local list = CreateFrame("Frame", nil, p)
        local empty = list:CreateFontString(nil, "OVERLAY", "GameFontDisable")
        empty:SetPoint("TOP", 0, -20)
        empty:SetText(L["No rules yet - add one below or start from a template."])
        local cards = {}

        local function Rebuild()
            local rules = HideChatDB.rules
            for _, c in ipairs(cards) do c:Hide() end
            for i, rule in ipairs(rules) do
                local c = cards[i]
                if not c then c = BuildCard(list); cards[i] = c end
                c:ClearAllPoints()
                c:SetPoint("TOPLEFT", PAD, -(i - 1) * (CARD_H + CARD_GAP))
                c:SetPoint("TOPRIGHT", -PAD, -(i - 1) * (CARD_H + CARD_GAP))
                c:Bind(rule)
                c:Show()
            end
            empty:SetShown(#rules == 0)
            local h = (#rules == 0) and 60 or (#rules * (CARD_H + CARD_GAP))
            list:SetHeight(h)
            for _, it in ipairs(p._items) do if it.f == list then it.h = h end end
            if p._built then p:Relayout() end
        end

        p:Block(list, 60, 2, 8)
        p:AddRefresher(Rebuild)
        ns.RegisterCallback("RulesPage", "SETTING_CHANGED", function(key)
            if key == "rules" and p:IsVisible() then Rebuild() end
        end)
        ns.RegisterCallback("RulesPage", "RULES_CHANGED", function()
            if p:IsVisible() then for _, c in ipairs(cards) do if c:IsShown() then c:RefreshState() end end end
        end)

        -- add / templates --------------------------------------------------------------
        local add = CreateFrame("Frame", nil, p)
        local addBtn = UI.Button(add, L["New rule"], 130, function()
            local r = ns.AddRule("combat", "hide")
            if not r then ns.Print(L["Rule limit reached."]) end
        end, "accent")
        addBtn:SetPoint("TOPLEFT", PAD, 0)
        local lim = add:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
        lim:SetPoint("LEFT", addBtn, "RIGHT", 12, 0)
        lim:SetText("|c" .. HEX.dim3 .. L["Up to 20 rules"] .. "|r")
        p:Block(add, 30, 0, 0)

        p:Header(L["Templates"])
        local tpl = CreateFrame("Frame", nil, p)
        local x, y = PAD + 14, -4
        for _, t in ipairs(ns.RuleCatalog.templates) do
            if ns.RuleConditionAvailable(t.cond) then
                local b = UI.Button(tpl, t.label, 100, function()
                    if not ns.AddRule(t.cond, t.act, t.param) then ns.Print(L["Rule limit reached."]) end
                end, "default", 26)
                local w = math.max(100, b.label:GetStringWidth() + 24)
                b:SetWidth(w)
                if x + w > UI.PAGEW - PAD * 2 - 14 then x = PAD + 14; y = y - 32 end
                b:SetPoint("TOPLEFT", x, y)
                x = x + w + 6
            end
        end
        p:Custom(tpl, -y + 30, 4, 0)
    end,
})
