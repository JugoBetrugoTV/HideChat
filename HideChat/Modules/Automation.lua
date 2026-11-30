local addonName, ns = ...
local L = ns.L

---------------------------------------------------------------------------
-- Automation: the built-in hide triggers.
--   combat, instances, cinematics, pet battles, vehicles, ready-check /
--   encounter, specialization profiles, zone memory.
-- Custom triggers live in the Rules module.
---------------------------------------------------------------------------
local M = ns.NewModule("Automation")

local function GetCurrentZoneID()
    if C_Map and C_Map.GetBestMapForUnit then
        return C_Map.GetBestMapForUnit("player")
    end
    if GetCurrentMapAreaID then return GetCurrentMapAreaID() end
    return nil
end
ns.GetCurrentZoneID = GetCurrentZoneID

---------------------------------------------------------------------------
-- Zone memory
---------------------------------------------------------------------------
local function SaveZoneState()
    if not HideChatDB.zoneMemoryEnabled or ns.GetMode() ~= "auto" then return end
    -- An automatic hide (combat, instance, ...) says nothing about what the
    -- user wants in this zone, so only deliberate states are remembered.
    if next(ns._hideReasons) then return end
    local zoneID = GetCurrentZoneID()
    if not zoneID then return end
    HideChatDB.zoneMemory[zoneID] = ns.isHidden
end

local function ApplyZoneState()
    if not HideChatDB.zoneMemoryEnabled or ns.GetMode() ~= "auto" then return end
    local zoneID = GetCurrentZoneID()
    if not zoneID then return end
    local state = HideChatDB.zoneMemory[zoneID]
    if state == nil then return end
    if state and not ns.isHidden then
        ns.HideChat(true)
    elseif not state and ns.isHidden and not next(ns._hideReasons) then
        ns.ShowChat(true)
    end
end

function ns.ClearZoneMemory()
    HideChatDB.zoneMemory = {}
end

---------------------------------------------------------------------------
-- Instances
---------------------------------------------------------------------------
local function EvaluateInstance()
    if not HideChatDB.instanceHide then
        ns.ShowFor("instance")
        return
    end
    local inInstance, instanceType = IsInInstance()
    local want = inInstance and HideChatDB.instanceTypes and HideChatDB.instanceTypes[instanceType]
    if want then ns.HideFor("instance") else ns.ShowFor("instance") end
end
ns.EvaluateInstance = EvaluateInstance

-- After the mode returns to automatic: bring the triggers up to date.
function ns.ReevaluateTriggers()
    if HideChatDB.combat and UnitAffectingCombat and UnitAffectingCombat("player") then
        ns.HideFor("combat")
    else
        ns.ClearHideReason("combat")
    end
    EvaluateInstance()
    if ns.EvaluateRules then ns.EvaluateRules() end
end

function M:OnEnable()
    -- Combat -----------------------------------------------------------------
    M:Event("PLAYER_REGEN_DISABLED", function()
        if HideChatDB.combat then ns.HideFor("combat") end
    end)
    M:Event("PLAYER_REGEN_ENABLED", function()
        if HideChatDB.combatRestore then
            ns.ShowFor("combat")
        else
            ns.ClearHideReason("combat")   -- stay hidden, but stop tracking it
        end
    end)

    -- Instances ----------------------------------------------------------------
    M:Event("PLAYER_ENTERING_WORLD", EvaluateInstance)
    M:Event("ZONE_CHANGED_NEW_AREA", function()
        EvaluateInstance()
        if HideChatDB.zoneMemoryEnabled then C_Timer.After(0.5, ApplyZoneState) end
    end)
    M:Event("ZONE_CHANGED", function()
        if HideChatDB.zoneMemoryEnabled then C_Timer.After(0.5, ApplyZoneState) end
    end)

    -- Situational hides. Not every event exists on every client - Forever has
    -- neither pet battles nor vehicles - so each registration reports back and
    -- the result is kept as a capability the settings use to drop rows.
    local cine  = M:Event("CINEMATIC_START", function()
        if HideChatDB.hideCinematics then ns.HideFor("cinematic") end
    end)
    local cine2 = M:Event("CINEMATIC_STOP", function() ns.ShowFor("cinematic") end)
    local movie = M:Event("PLAY_MOVIE", function()
        if HideChatDB.hideCinematics then ns.HideFor("cinematic") end
    end)
    M:Event("STOP_MOVIE", function() ns.ShowFor("cinematic") end)
    ns.caps.cinematic = (cine and cine2) or movie

    local petIn = M:Event("PET_BATTLE_OPENING_START", function()
        if HideChatDB.hidePetBattle then ns.HideFor("petbattle") end
    end)
    ns.caps.petBattle = M:Event("PET_BATTLE_CLOSE", function() ns.ShowFor("petbattle") end) and petIn

    local vehIn = M:Event("UNIT_ENTERED_VEHICLE", function(_, unit)
        if unit == "player" and HideChatDB.hideVehicle then ns.HideFor("vehicle") end
    end)
    ns.caps.vehicle = M:Event("UNIT_EXITED_VEHICLE", function(_, unit)
        if unit == "player" then ns.ShowFor("vehicle") end
    end) and vehIn

    -- Raids: ready-check reveals the chat, the pull hides it again ----------------
    ns.caps.readyCheck = M:Event("READY_CHECK", function()
        if HideChatDB.raidAutoShow and ns.isHidden and ns.GetMode() == "auto" then
            ns._raidAutoShowed = true
            ns.ShowChat(true)
        end
    end)
    ns.caps.encounter = M:Event("ENCOUNTER_START", function()
        if ns._raidAutoShowed and not ns.isHidden then
            ns._raidAutoShowed = false
            ns.HideChat(true)
        end
    end)

    -- Specialization profiles -----------------------------------------------------
    ns.caps.specSwap = M:Event("ACTIVE_TALENT_GROUP_CHANGED", function()
        local specIndex = GetSpecialization and GetSpecialization() or nil
        local target = specIndex and HideChatDB.specProfiles[specIndex]
        if target and HideChatDB.profiles[target] and target ~= ns.ActiveProfileName() then
            ns.LoadProfile(target)
        end
    end)

    -- Another chat addon may have just created its frames.
    M:Event("ADDON_LOADED", function() ns.InvalidateChatElements() end)

    -- Flush before the client writes the saved variables.
    M:Event("PLAYER_LOGOUT", function() ns.SaveCurrentProfile() end)

    M:Listen("STATE_CHANGED", SaveZoneState)
    M:Listen("SETTING_CHANGED", function(key)
        if key == "instanceHide" or key == "instanceTypes" then EvaluateInstance() end
    end)
end

-- A profile switch can change which triggers apply.
function M:OnProfileChanged()
    EvaluateInstance()
    if not HideChatDB.combat then ns.ClearHideReason("combat") end
end
