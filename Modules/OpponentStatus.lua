local _, GC = ...

local OpponentStatus = { priority = 74, updateState = {} }
GC:RegisterModule("OpponentStatus", OpponentStatus, 74)

function OpponentStatus:IsFeigning(unit)
    return GC.API:IsUnitFeignDeath(unit)
end

function OpponentStatus:ApplyOpponentState(index, state)
    self.updateState[index] = state
    local factor = 1
    if state == "unseen" or state == "prep" then
        factor = GC.Config:Get("frames.stealthAlpha") or 0.55
    elseif state == "destroyed" then
        factor = GC.Config:Get("frames.destroyedAlpha") or 0.30
    end
    local arenaFrames = GC:GetModule("ArenaFrames")
    arenaFrames:SetAlphaFactor(index, "opponent", factor)
    arenaFrames:SetPortraitState(index, "stealth", state == "unseen")
end

function OpponentStatus:RefreshFeign(index)
    local slot = GC.ArenaState:Get(index)
    local active = slot and slot.exists and not slot.prep and self:IsFeigning(slot.unit)
    local arenaFrames = GC:GetModule("ArenaFrames")
    arenaFrames:SetAlphaFactor(index, "feign", active and (GC.Config:Get("frames.feignAlpha") or 0.50) or 1)
    arenaFrames:SetPortraitState(index, "feign", active)
end

function OpponentStatus:OnArenaUpdate(_, unit, updateReason)
    local slot = GC.ArenaState:GetByUnit(unit)
    if not slot or GC.API:IsSecret(updateReason) then return end
    if updateReason == "seen" or updateReason == "unseen" or updateReason == "destroyed" then
        self:ApplyOpponentState(slot.index, updateReason)
    end
    self:RefreshFeign(slot.index)
end

function OpponentStatus:OnPrepStarted()
    for index = 1, GC.ArenaState.maxSlots do
        self.updateState[index] = nil
        self:ApplyOpponentState(index, "prep")
        local arenaFrames = GC:GetModule("ArenaFrames")
        arenaFrames:SetAlphaFactor(index, "feign", 1)
        arenaFrames:SetPortraitState(index, "feign", false)
    end
end

function OpponentStatus:OnSlotCleared(_, slot)
    if not slot then return end
    self.updateState[slot.index] = nil
    local arenaFrames = GC:GetModule("ArenaFrames")
    arenaFrames:SetAlphaFactor(slot.index, "opponent", 1)
    arenaFrames:SetAlphaFactor(slot.index, "feign", 1)
    arenaFrames:SetPortraitState(slot.index, "stealth", false)
    arenaFrames:SetPortraitState(slot.index, "feign", false)
end

function OpponentStatus:OnSlotUpdated(_, slot)
    if not slot then return end
    self:ApplyOpponentState(slot.index, slot.prep and "prep" or (self.updateState[slot.index] or "seen"))
    if not slot.prep then self:RefreshFeign(slot.index) end
end

function OpponentStatus:OnUnitAura(_, unit)
    local slot = GC.ArenaState:GetByUnit(unit)
    if slot then self:RefreshFeign(slot.index) end
end

function OpponentStatus:OnConfigChanged(_, path)
    if type(path) ~= "string" or not path:match("^frames%.") then return end
    local testMode = GC:GetModule("TestMode")
    if testMode and testMode.enabledPreview then self:Preview(path); return end
    for index = 1, GC.ArenaState.maxSlots do
        self:ApplyOpponentState(index, self.updateState[index] or "seen")
        self:RefreshFeign(index)
    end
end

function OpponentStatus:Preview(changedPath)
    local arenaFrames = GC:GetModule("ArenaFrames")
    for index = 1, GC.ArenaState.maxSlots do
        arenaFrames:SetAlphaFactor(index, "connection", 1)
        arenaFrames:SetAlphaFactor(index, "opponent", 1)
        arenaFrames:SetAlphaFactor(index, "feign", 1)
        arenaFrames:SetPortraitState(index, "stealth", false)
        arenaFrames:SetPortraitState(index, "feign", false)
    end

    -- Keep the normal preview fully readable. A reduced-opacity opponent state
    -- is demonstrated only while its corresponding setting is being changed.
    if changedPath == "frames.disconnectedAlpha" then
        arenaFrames:SetAlphaFactor(1, "connection", GC.Config:Get("frames.disconnectedAlpha") or 0.45)
    elseif changedPath == "frames.stealthAlpha" then
        arenaFrames:SetAlphaFactor(2, "opponent", GC.Config:Get("frames.stealthAlpha") or 0.55)
        arenaFrames:SetPortraitState(2, "stealth", true)
    elseif changedPath == "frames.destroyedAlpha" then
        arenaFrames:SetAlphaFactor(3, "opponent", GC.Config:Get("frames.destroyedAlpha") or 0.30)
    elseif changedPath == "frames.feignAlpha" then
        arenaFrames:SetAlphaFactor(3, "feign", GC.Config:Get("frames.feignAlpha") or 0.50)
        arenaFrames:SetPortraitState(3, "feign", true)
    end
end

function OpponentStatus:EndPreview()
    local arenaFrames = GC:GetModule("ArenaFrames")
    for index = 1, GC.ArenaState.maxSlots do
        arenaFrames:SetAlphaFactor(index, "connection", 1)
        arenaFrames:SetAlphaFactor(index, "opponent", 1)
        arenaFrames:SetAlphaFactor(index, "feign", 1)
        arenaFrames:SetPortraitState(index, "stealth", false)
        arenaFrames:SetPortraitState(index, "feign", false)
    end
end

function OpponentStatus:OnEnable()
    GC.Events:Register("ARENA_OPPONENT_UPDATE", self, self.OnArenaUpdate)
    GC.Events:Register("UNIT_AURA", self, self.OnUnitAura)
    GC.Events:Register("GLADIUSRELOADED_ARENA_PREP_STARTED", self, self.OnPrepStarted)
    GC.Events:Register("GLADIUSRELOADED_ARENA_SLOT_UPDATED", self, self.OnSlotUpdated)
    GC.Events:Register("GLADIUSRELOADED_ARENA_SLOT_CLEARED", self, self.OnSlotCleared)
    GC.Events:Register("GLADIUSRELOADED_CONFIG_CHANGED", self, self.OnConfigChanged)
    for index = 1, GC.ArenaState.maxSlots do
        local slot = GC.ArenaState:Get(index)
        self:ApplyOpponentState(index, slot.prep and "prep" or "seen")
        if slot.exists and not slot.prep then self:RefreshFeign(index) end
    end
end

function OpponentStatus:OnDisable()
    GC.Events:UnregisterOwner(self)
    local arenaFrames = GC:GetModule("ArenaFrames")
    for index = 1, GC.ArenaState.maxSlots do
        self.updateState[index] = nil
        arenaFrames:SetAlphaFactor(index, "connection", 1)
        arenaFrames:SetAlphaFactor(index, "opponent", 1)
        arenaFrames:SetAlphaFactor(index, "feign", 1)
        arenaFrames:SetPortraitState(index, "stealth", false)
        arenaFrames:SetPortraitState(index, "feign", false)
    end
end
