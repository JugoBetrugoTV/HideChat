local addonName, ns = ...

---------------------------------------------------------------------------
-- Central event dispatcher
--
-- One frame serves every module. Handlers are isolated with pcall so a bug in
-- one module cannot stop the others, and registration failures (events a
-- client line does not have) are reported back instead of raising.
---------------------------------------------------------------------------
local frame = CreateFrame("Frame")
local handlers   = {}   -- event -> array of { owner, fn }   (copy-on-write)
local registered = {}   -- event -> true / false (false = client refused it)
ns.eventCount = {}

function ns.RegisterEvent(owner, event, fn)
    local list = handlers[event]
    if list then
        for _, h in ipairs(list) do
            if h.owner == owner then h.fn = fn; return registered[event] end
        end
    end
    local nl = {}
    if list then for i, h in ipairs(list) do nl[i] = h end end
    nl[#nl + 1] = { owner = owner, fn = fn }
    handlers[event] = nl
    if registered[event] == nil then
        registered[event] = pcall(frame.RegisterEvent, frame, event) and true or false
    end
    return registered[event]
end

function ns.UnregisterEvent(owner, event)
    local list = handlers[event]
    if not list then return end
    local nl = {}
    for _, h in ipairs(list) do
        if h.owner ~= owner then nl[#nl + 1] = h end
    end
    if #nl == 0 then
        handlers[event] = nil
        if registered[event] then
            pcall(frame.UnregisterEvent, frame, event)
            registered[event] = nil
        end
    else
        handlers[event] = nl
    end
end

function ns.IsEventSupported(event) return registered[event] == true end

frame:SetScript("OnEvent", function(_, event, ...)
    local list = handlers[event]
    if not list then return end
    ns.eventCount[event] = (ns.eventCount[event] or 0) + 1
    for i = 1, #list do
        local h = list[i]
        local ok, err = pcall(h.fn, event, ...)
        if not ok then ns.ReportError("event " .. event, err) end
    end
end)

---------------------------------------------------------------------------
-- Internal callbacks (module <-> module, core -> UI, and the public API)
--
--   STATE_CHANGED(hidden)     chat finished hiding / showing
--   REASONS_CHANGED(name, on) a hide reason or visibility lock came or went
--   SETTING_CHANGED(key, v)   a setting was changed through ns.Set / ns.Touch
--   PROFILE_CHANGED(name)     another profile became active
--   MESSAGE(entry)            a chat message was captured
--   UNREAD_CHANGED(count)     unread counter changed
--   LOG_CHANGED()             message log changed
--   RULES_CHANGED()           rule states changed
--   ACCENT_CHANGED()          UI accent colour changed
---------------------------------------------------------------------------
local callbacks = {}   -- name -> array of { owner, fn }

function ns.RegisterCallback(owner, name, fn)
    local list = callbacks[name]
    local nl = {}
    if list then
        for _, h in ipairs(list) do
            if h.owner ~= owner then nl[#nl + 1] = h end
        end
    end
    nl[#nl + 1] = { owner = owner, fn = fn }
    callbacks[name] = nl
end

function ns.UnregisterCallback(owner, name)
    local list = callbacks[name]
    if not list then return end
    local nl = {}
    for _, h in ipairs(list) do
        if h.owner ~= owner then nl[#nl + 1] = h end
    end
    callbacks[name] = (#nl > 0) and nl or nil
end

function ns.Fire(name, ...)
    local list = callbacks[name]
    if not list then return end
    for i = 1, #list do
        local ok, err = pcall(list[i].fn, ...)
        if not ok then ns.ReportError("callback " .. name, err) end
    end
end

---------------------------------------------------------------------------
-- Modules
--
--   local M = ns.NewModule("Name")
--   function M:OnInitialize() end   -- once, after the saved variables exist
--   function M:OnEnable() end       -- once, after every module initialised
--   function M:OnProfileChanged() end
---------------------------------------------------------------------------
ns.modules, ns.moduleList = {}, {}

function ns.NewModule(name)
    local m = { name = name }
    function m:Event(event, fn)  return ns.RegisterEvent(self, event, fn) end
    function m:Unevent(event)    ns.UnregisterEvent(self, event) end
    function m:Listen(cb, fn)    ns.RegisterCallback(self, cb, fn) end
    ns.modules[name] = m
    ns.moduleList[#ns.moduleList + 1] = m
    return m
end

function ns.CallModules(method, ...)
    for _, m in ipairs(ns.moduleList) do
        local fn = m[method]
        if fn then ns.SafeCall(m.name .. ":" .. method, fn, m, ...) end
    end
end
