local _, GC = ...

local BlizzardFrames = { priority = 8, origin = {}, hooked = {} }
GC:RegisterModule("BlizzardFrames", BlizzardFrames, 8)

-- The game draws its own arena frames next to these rows, so every opponent was
-- shown twice. They are not switched off through a game setting, because the
-- tray of diminishing returns and the crowd-control remover that this addon
-- mirrors are parts of them and stop updating once the frame is disabled.
-- sArena instead moves the frames under a parent that is never shown: they stay
-- alive and keep receiving their events, they are just not drawn. The same is
-- done here, only inside an arena, only out of combat, and the original parent is
-- put back afterwards.
local RETAIL_FRAMES = { "CompactArenaFrame", "CompactArenaFrameTitle" }
local CLASSIC_FRAMES = { "ArenaPrepFrames", "ArenaEnemyFrames" }

local REFRESH_EVENTS = {
    "PLAYER_ENTERING_WORLD", "ZONE_CHANGED_NEW_AREA", "ARENA_OPPONENT_UPDATE",
    "ARENA_PREP_OPPONENT_SPECIALIZATIONS", "PVP_MATCH_STATE_CHANGED",
}

local function InArena()
    local _, instanceType = IsInInstance()
    return instanceType == "arena"
end

function BlizzardFrames:GetHiddenParent()
    if not self.hiddenParent then
        self.hiddenParent = CreateFrame("Frame")
        self.hiddenParent:Hide()
    end
    return self.hiddenParent
end

function BlizzardFrames:GetTargets()
    local names = GC.API.isRetail and RETAIL_FRAMES or CLASSIC_FRAMES
    local targets = {}
    for index = 1, #names do
        local frame = _G[names[index]]
        if type(frame) == "table" and frame.SetParent and frame.GetParent then targets[#targets + 1] = frame end
    end
    return targets
end

-- A frame the client shows again by itself is moved back under the hidden parent
-- the moment it appears. Hooking a script does not run any code inside the
-- protected frame, so this cannot taint it.
function BlizzardFrames:Watch(frame)
    if self.hooked[frame] or not frame.HookScript then return end
    self.hooked[frame] = true
    pcall(frame.HookScript, frame, "OnShow", function() BlizzardFrames:Refresh() end)
end

-- UNIT_CONNECTION is not delivered for arena opponents, so a disconnect would
-- never reach the rows. The game's own arena frame does learn of it and writes it
-- into its status text; sArena follows that text, and so does this: the hook only
-- compares the connection state and asks for a refresh when it changed. Hooking
-- runs after the original function and cannot taint it, in combat as well.
function BlizzardFrames:HookConnection()
    if not GC.API.isRetail or not hooksecurefunc then return end
    self.connectionHooked = self.connectionHooked or {}
    for index = 1, GC.ArenaState.maxSlots do
        local member = _G["CompactArenaFrameMember" .. index]
        local text = type(member) == "table" and member.statusText or nil
        if text and not self.connectionHooked[index] and type(text.SetText) == "function" then
            self.connectionHooked[index] = true
            pcall(hooksecurefunc, text, "SetText", function() BlizzardFrames:OnStatusText(index) end)
        end
    end
end

function BlizzardFrames:OnStatusText(index)
    if not self.enabled then return end
    local slot = GC.ArenaState:Get(index)
    if not slot or not slot.exists then return end
    local ok, connected = pcall(UnitIsConnected, slot.unit)
    if not ok or GC.API:IsSecret(connected) or connected == nil then return end
    if (connected and true or false) ~= (slot.connected and true or false) then
        GC.ArenaState:OnUnitUpdate("UNIT_CONNECTION", slot.unit)
    end
end

function BlizzardFrames:Refresh()
    if not self.enabled then return end
    self:HookConnection()
    -- Protected frames cannot be reparented in combat. The end of combat repeats
    -- the call, so the wish is not lost.
    if InCombatLockdown() then
        self.pending = true
        return
    end
    self.pending = nil
    local hide = GC.Config:Get("general.hideBlizzardFrames") and InArena()
    for _, frame in ipairs(self:GetTargets()) do
        self:Watch(frame)
        local ok = pcall(function()
            local parent = frame:GetParent()
            if hide then
                local hidden = self:GetHiddenParent()
                if parent ~= hidden then
                    if not self.origin[frame] then self.origin[frame] = parent or UIParent end
                    frame:SetParent(hidden)
                end
            elseif self.origin[frame] then
                frame:SetParent(self.origin[frame])
                self.origin[frame] = nil
            end
        end)
        if not ok then self.pending = true end
    end
end

-- Once now and once on the next frame: the client sometimes shows the frame again
-- after the event that was handled.
function BlizzardFrames:OnArenaEvent()
    self:Refresh()
    GC.Events:Schedule(0, self, function(owner) owner:Refresh() end)
end

function BlizzardFrames:OnCombatEnded()
    if self.pending then self:Refresh() end
end

function BlizzardFrames:OnConfigChanged(_, path)
    if path == "general.hideBlizzardFrames" then self:Refresh() end
end

function BlizzardFrames:OnEnable()
    for index = 1, #REFRESH_EVENTS do
        GC.Events:Register(REFRESH_EVENTS[index], self, self.OnArenaEvent)
    end
    GC.Events:Register("GLADIUSRELOADED_ARENA_ACTIVE_CHANGED", self, self.OnArenaEvent)
    GC.Events:Register("PLAYER_REGEN_ENABLED", self, self.OnCombatEnded)
    GC.Events:Register("GLADIUSRELOADED_CONFIG_CHANGED", self, self.OnConfigChanged)
    self:Refresh()
end

function BlizzardFrames:OnDisable()
    GC.Events:UnregisterOwner(self)
    -- Put everything back, now or at the end of combat.
    self.enabled = false
    if InCombatLockdown() then return end
    for frame, parent in pairs(self.origin) do
        pcall(frame.SetParent, frame, parent)
        self.origin[frame] = nil
    end
end
