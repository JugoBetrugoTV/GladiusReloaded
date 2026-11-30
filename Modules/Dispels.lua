local _, GC = ...

local Dispels = { widgets = {}, states = {}, priority = 47 }
GC:RegisterModule("Dispels", Dispels, 47)

-- This tracker carries no spell list. A spell that produces a SPELL_DISPEL
-- combat log entry is a dispel by definition, and the entry names the spell
-- that was used, so the opponent's dispel identifies itself the first time it
-- is cast. The cooldown comes from the game's own spell data rather than from
-- a maintained table, which keeps long-cooldown dispels correct as well.
function Dispels:IsSupported()
    return GC.API:Has("combatLog")
end

function Dispels:GetCooldown(spellID)
    local fallback = GC.Config:Get("dispels.fallbackCooldown") or 8
    if not GetSpellBaseCooldown then return fallback end
    local ok, milliseconds = pcall(GetSpellBaseCooldown, spellID)
    if not ok or GC.API:IsSecret(milliseconds) then return fallback end
    local seconds = (tonumber(milliseconds) or 0) / 1000
    -- Spells limited to the global cooldown report zero here.
    if seconds <= 0 then return fallback end
    return seconds
end

function Dispels:GetAnchor(index)
    -- Chain onto a tracker only while it is actually visible, otherwise the
    -- icon would float beside a hidden widget.
    local target = GC.Config:Get("dispels.relativeTo") or "RACIAL"
    local racials = GC:GetModule("Racials")
    local racial = racials and racials.widgets[index]
    if target == "RACIAL" and GC.Config:Get("racials.enabled") and racial and racial:IsShown() then return racial end
    local trinkets = GC:GetModule("Trinket")
    local trinket = trinkets and trinkets.widgets[index]
    if target ~= "FRAME" and GC.Config:Get("trinket.enabled") and trinket and trinket:IsShown() then return trinket end
    return GC:GetModule("ArenaFrames").frames[index]
end

function Dispels:Anchor(index)
    local widget = self.widgets[index]
    if not widget then return end
    local config = GC.Config:Get("dispels")
    widget:ClearAllPoints()
    widget:SetPoint(config.point or "LEFT", self:GetAnchor(index), config.relativePoint or "RIGHT",
        config.offsetX or 2, config.offsetY or 0)
end

function Dispels:Build(index, parent)
    local widget = GC.UI:CreateCooldownIcon(parent, GC.Config:Get("dispels.iconSize") or 24)
    widget.count:SetText("")
    self.widgets[index] = widget
    self:Anchor(index)
end

-- startTime and duration describe the real cooldown window, so redrawing after
-- a settings change resumes it instead of restarting it.
function Dispels:Show(index, spellID, startTime, duration)
    local widget = self.widgets[index]
    if not widget or not GC.Config:Get("dispels.enabled") then return end
    self:Anchor(index)
    local _, texture = GC.API:GetSpellInfo(spellID)
    widget.texture:SetTexture(texture or 136071)
    if startTime and duration and (startTime + duration) > GetTime() then
        widget.texture:SetDesaturated(true)
        GC.UI:SetCooldown(widget, startTime, duration, true)
    else
        widget.texture:SetDesaturated(false)
        GC.UI:ClearCooldown(widget.cooldown)
    end
    widget:Show()
end

function Dispels:Observe(index, spellID)
    if not self.widgets[index] then return end
    local previous = self.states[index]
    if previous and previous.timerID then GC.Events:CancelTimer(previous.timerID) end

    local duration = self:GetCooldown(spellID)
    local state = { spellID = spellID, duration = duration, startTime = GetTime() }
    self.states[index] = state
    self:Show(index, spellID, state.startTime, duration)

    state.timerID = GC.Events:Schedule(duration, self, function(owner)
        if owner.states[index] ~= state then return end
        state.timerID = nil
        -- The dispel stays on the frame once seen; it is simply ready again.
        owner:Show(index, spellID)
    end)
end

function Dispels:Clear(index)
    local state = self.states[index]
    if state and state.timerID then GC.Events:CancelTimer(state.timerID) end
    self.states[index] = nil
    local widget = self.widgets[index]
    if widget then
        widget.texture:SetDesaturated(false)
        GC.UI:ClearCooldown(widget.cooldown)
        widget:Hide()
    end
end

function Dispels:SlotForSource(sourceGUID)
    local slot = GC.ArenaState:GetByGUID(sourceGUID)
    if slot then return slot end
    -- Warlock and shaman dispels are cast by the pet, which has its own GUID.
    for index = 1, GC.ArenaState.maxSlots do
        local candidate = GC.ArenaState:Get(index)
        if candidate.exists then
            local petGUID = UnitGUID(candidate.petUnit)
            if not GC.API:IsSecret(petGUID) and petGUID == sourceGUID then return candidate end
        end
    end
end

function Dispels:OnCombatLog()
    local _, subEvent, _, sourceGUID, _, _, _, _, _, _, _, spellID = CombatLogGetCurrentEventInfo()
    if subEvent ~= "SPELL_DISPEL" then return end
    if GC.API:IsSecret(sourceGUID) or GC.API:IsSecret(spellID) then return end
    spellID = tonumber(spellID)
    if not spellID then return end
    local slot = self:SlotForSource(sourceGUID)
    if slot then self:Observe(slot.index, spellID) end
end

function Dispels:OnSlotCleared(_, slot)
    if slot then self:Clear(slot.index) end
end

function Dispels:OnPrepStarted()
    for index = 1, GC.ArenaState.maxSlots do self:Clear(index) end
end

function Dispels:OnConfigChanged(_, path)
    if type(path) ~= "string" or not path:match("^dispels%.") then return end
    local size = GC.Config:Get("dispels.iconSize") or 24
    for index = 1, GC.ArenaState.maxSlots do
        local widget = self.widgets[index]
        if widget then widget:SetSize(size, size) end
        self:Anchor(index)
        if not GC.Config:Get("dispels.enabled") then
            if widget then widget:Hide() end
        else
            local state = self.states[index]
            if state then self:Show(index, state.spellID, state.startTime, state.duration) end
        end
    end
end

function Dispels:OnFrameLayoutUpdated()
    for index = 1, GC.ArenaState.maxSlots do self:Anchor(index) end
end

function Dispels:Preview(index)
    self.preview = true
    local widget = self.widgets[index]
    if not widget then return end
    if not GC.Config:Get("dispels.enabled") then widget:Hide(); return end
    -- Purify exists on every supported client and is the common healer dispel.
    self:Show(index, 527, GetTime(), 8)
end

function Dispels:EndPreview()
    self.preview = false
    for index = 1, GC.ArenaState.maxSlots do
        local state = self.states[index]
        if state then
            self:Show(index, state.spellID, state.startTime, state.duration)
        else
            self:Clear(index)
        end
    end
end

function Dispels:OnInitialize()
    local frames = GC:GetModule("ArenaFrames").frames
    for index = 1, GC.ArenaState.maxSlots do self:Build(index, frames[index]) end
end

function Dispels:OnEnable()
    GC.Events:Register("COMBAT_LOG_EVENT_UNFILTERED", self, self.OnCombatLog)
    GC.Events:Register("GLADIUSRELOADED_ARENA_SLOT_CLEARED", self, self.OnSlotCleared)
    GC.Events:Register("GLADIUSRELOADED_ARENA_PREP_STARTED", self, self.OnPrepStarted)
    GC.Events:Register("GLADIUSRELOADED_CONFIG_CHANGED", self, self.OnConfigChanged)
    GC.Events:Register("GLADIUSRELOADED_FRAME_LAYOUT_UPDATED", self, self.OnFrameLayoutUpdated)
    GC.Events:Register("GLADIUSRELOADED_PREVIEW_CHANGED", self, self.OnPreviewChanged)
end

-- Test mode: the icon can be dragged and its offsets follow.
function Dispels:SetDragEnabled(enabled)
    self.dragSpec = self.dragSpec or GC.UI:OffsetDragSpec("dispels", function()
        for index = 1, GC.ArenaState.maxSlots do self:Anchor(index) end
    end)
    for _, widget in pairs(self.widgets) do
        if enabled then GC.UI:EnableIconDrag(widget, self.dragSpec) else GC.UI:DisableIconDrag(widget) end
    end
end

function Dispels:OnPreviewChanged(_, enabled)
    self:SetDragEnabled(enabled and true or false)
end

function Dispels:OnDisable()
    GC.Events:UnregisterOwner(self)
    GC.Events:CancelOwnerTimers(self)
    self.preview = false
    for index = 1, GC.ArenaState.maxSlots do self:Clear(index) end
end
