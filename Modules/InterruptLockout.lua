local _, GC = ...

local InterruptLockout = { states = {}, priority = 67 }
GC:RegisterModule("InterruptLockout", InterruptLockout, 67)

-- Shows the interrupt spell and its remaining lockout over the arena class
-- icon. Rather than drawing a second icon, the lockout competes for the same
-- class-icon slot as every tracked aura, ranked just below crowd control, so a
-- kicked opponent never shows two stacked icons. This module owns the lockout
-- state only; AuraOverlay renders it.
--
-- Lockout durations come from the client-specific interrupt list in
-- Data/Spells.lua. Detection needs the combat log, which Midnight blocks.
function InterruptLockout:IsSupported()
    return GC.API:Has("combatLog")
end

local function RefreshOverlay(index)
    local overlay = GC:GetModule("AuraOverlay")
    if overlay and overlay.enabled then overlay:Refresh(index) end
end

function InterruptLockout:GetActive(index)
    if not GC.Config:Get("interruptLockout.enabled") then return nil end
    local state = self.states[index]
    if not state then return nil end
    if state.startTime + state.duration <= GetTime() then return nil end
    return state
end

function InterruptLockout:SetState(index, spellID, duration, scheduleExpiry)
    local previous = self.states[index]
    if previous and previous.timerID then GC.Events:CancelTimer(previous.timerID) end
    local _, texture = GC.API:GetSpellInfo(spellID)
    local state = {
        spellID = spellID, texture = texture or 134400,
        startTime = GetTime(), duration = duration,
    }
    self.states[index] = state
    if scheduleExpiry then
        state.timerID = GC.Events:Schedule(duration, self, function(owner)
            if owner.states[index] ~= state then return end
            owner.states[index] = nil
            RefreshOverlay(index)
        end)
    end
    return state
end

-- A SPELL_INTERRUPT entry in the combat log identifies an interrupt by itself,
-- so no list is needed to recognise one. Only the school lockout needs a length,
-- and that is not exposed by any API: the clients whose durations are known
-- carry them in Data/Spells.lua, the rest fall back to an adjustable estimate.
function InterruptLockout:GetLockout(spellID)
    local record = GC.Spells:Get("interrupts", spellID)
    if record and record.lockout then return record.lockout end
    return GC.Config:Get("interruptLockout.assumedLockout") or 4
end

function InterruptLockout:Start(index, spellID)
    if not GC.Config:Get("interruptLockout.enabled") then return end
    self:SetState(index, spellID, self:GetLockout(spellID), true)
    RefreshOverlay(index)
end

function InterruptLockout:Clear(index)
    local state = self.states[index]
    if state and state.timerID then GC.Events:CancelTimer(state.timerID) end
    self.states[index] = nil
    RefreshOverlay(index)
end

function InterruptLockout:OnCombatLog()
    local _, subEvent, _, _, _, _, _, destGUID, _, _, _, spellID = CombatLogGetCurrentEventInfo()
    if GC.API:IsSecret(subEvent) or GC.API:IsSecret(destGUID) or GC.API:IsSecret(spellID) then return end
    local slot = GC.ArenaState:GetByGUID(destGUID)
    if not slot then return end
    if subEvent == "SPELL_INTERRUPT" then
        self:Start(slot.index, spellID)
    elseif subEvent == "SPELL_CAST_SUCCESS" and GC.Spells:Get("interrupts", spellID) then
        -- Interrupting a channel does not fire SPELL_INTERRUPT, so a successful
        -- interrupt cast against an interruptible channel counts as a lockout.
        local cast = GC.API:GetUnitCast(slot.unit)
        if not cast or not cast.channel then return end
        if GC.API:IsSecret(cast.notInterruptible) or cast.notInterruptible ~= false then return end
        self:Start(slot.index, spellID)
    end
end

function InterruptLockout:OnSlotCleared(_, slot)
    if slot then self:Clear(slot.index) end
end

function InterruptLockout:OnPrepStarted()
    for index = 1, GC.ArenaState.maxSlots do self:Clear(index) end
end

function InterruptLockout:OnConfigChanged(_, path)
    if path ~= "interruptLockout.enabled" then return end
    for index = 1, GC.ArenaState.maxSlots do
        if not GC.Config:Get("interruptLockout.enabled") then self:Clear(index) else RefreshOverlay(index) end
    end
end

function InterruptLockout:Preview(index)
    -- Counterspell exists on every supported client and carries the longest
    -- readable lockout, which keeps the demonstration visible.
    local spellID = 2139
    local record = GC.Spells:Get("interrupts", spellID)
    if GC.Config:Get("interruptLockout.enabled") and record and record.lockout then
        self:SetState(index, spellID, record.lockout, false)
    else
        local state = self.states[index]
        if state and state.timerID then GC.Events:CancelTimer(state.timerID) end
        self.states[index] = nil
    end
    local overlay = GC:GetModule("AuraOverlay")
    if overlay and overlay.enabled then overlay:RenderLockout(index) end
end

function InterruptLockout:EndPreview()
    for index = 1, GC.ArenaState.maxSlots do self:Clear(index) end
end

function InterruptLockout:OnEnable()
    GC.Events:Register("COMBAT_LOG_EVENT_UNFILTERED", self, self.OnCombatLog)
    GC.Events:Register("GLADIUSRELOADED_ARENA_SLOT_CLEARED", self, self.OnSlotCleared)
    GC.Events:Register("GLADIUSRELOADED_ARENA_PREP_STARTED", self, self.OnPrepStarted)
    GC.Events:Register("GLADIUSRELOADED_CONFIG_CHANGED", self, self.OnConfigChanged)
end

function InterruptLockout:OnDisable()
    GC.Events:UnregisterOwner(self)
    GC.Events:CancelOwnerTimers(self)
    for index = 1, GC.ArenaState.maxSlots do
        self.states[index] = nil
        RefreshOverlay(index)
    end
end
