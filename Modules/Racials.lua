local _, GC = ...

local Racials = { widgets = {}, states = {}, knownSpellIDs = {}, priority = 45 }
GC:RegisterModule("Racials", Racials, 45)

local racialByRace = {
    Human = 59752, Scourge = 7744, Dwarf = 20594, Gnome = 20589,
    Tauren = 20549, BloodElf = 28730, NightElf = 58984,
    DarkIronDwarf = 265221, Worgen = 68992, Goblin = 69070,
    Pandaren = 107079, HighmountainTauren = 255654, VoidElf = 256948,
    KulTiran = 287712, Mechagnome = 312924,
    Orc = 20572, Troll = 26297, Draenei = 28880, Nightborne = 260364,
    LightforgedDraenei = 255647, MagharOrc = 274738,
    ZandalariTroll = 291944, Vulpera = 312411,
}

function Racials:GetRacialSpellID(raceFile)
    if type(raceFile) ~= "string" or GC.API:IsSecret(raceFile) then return nil end
    if GC.API.isTBC then
        if raceFile == "Human" then return 20600 end
        if raceFile == "NightElf" then return 20580 end
        if raceFile == "Draenei" then return 28880 end
    end
    if GC.API.isRetail then
        if raceFile == "Draenei" then return 59542 end
        if raceFile == "Orc" then return 33697 end
        if raceFile == "BloodElf" then return 202719 end
        if raceFile == "Dracthyr" then return 368970 end
        if raceFile == "EarthenDwarf" then return 436344 end
    end
    return racialByRace[raceFile]
end

function Racials:GetSharedCooldown(index, spellID)
    if GC.API.isTBC then return nil end
    spellID = spellID or self.knownSpellIDs[index]
    local record = spellID and GC.Spells:Get("racials", spellID)
    local duration = record and record.trinketLockout
    local slot = GC.ArenaState:Get(index)
    if GC.API.isRetail and slot and slot.raceFile == "Human" and slot.role == "HEALER" then return 60 end
    return duration
end

function Racials:Anchor(index)
    local widget, parent = self.widgets[index], GC:GetModule("ArenaFrames").frames[index]
    local trinket = GC:GetModule("Trinket")
    local trinketWidget = trinket and trinket.widgets[index]
    local config = GC.Config:Get("racials")
    widget:ClearAllPoints()
    if config.relativeTo == "TRINKET" and trinketWidget then
        widget:SetPoint(config.point or "RIGHT", trinketWidget, config.relativePoint or "LEFT", config.offsetX or -6, config.offsetY or 0)
    else
        widget:SetPoint(config.point or "RIGHT", GC:GetModule("ArenaFrames"):GetLeadAnchor(index) or parent,
            config.relativePoint or "LEFT", config.offsetX or -8, config.offsetY or 0)
    end
end

function Racials:CreateWidget(index, parent)
    -- Frames cannot be destroyed; never build a second set.
    if self.widgets[index] then return end
    local widget = GC.UI:CreateCooldownIcon(parent, GC.Config:Get("racials.iconSize") or 36)
    widget.count:SetText("")
    self.widgets[index] = widget
    self:Anchor(index)
end

function Racials:SetReady(index, spellID)
    local widget = self.widgets[index]
    spellID = spellID or self.knownSpellIDs[index]
    if not widget or not spellID then
        if widget then widget:Hide() end
        local dr = GC:GetModule("DRTracker")
        if dr and dr.widgets[index] then dr:Reflow(index) end
        return
    end
    self.knownSpellIDs[index] = spellID
    local _, texture = GC.API:GetSpellInfo(spellID)
    widget.texture:SetTexture(texture or 134400)
    widget.texture:SetDesaturated(false)
    GC.UI:ClearCooldown(widget.cooldown)
    GC.UI:SetIconBorder(widget, GC.Config:Get("racials.readyColor"))
    widget:SetShown(GC.Config:Get("racials.enabled"))
    local dr = GC:GetModule("DRTracker")
    if dr and dr.widgets[index] then dr:Reflow(index) end
end

-- The client does not reveal an opponent's race before the gates open, so there
-- is nothing to show yet. A question mark framed in the ready colour reads as a
-- broken icon rather than as missing information; the real racial appears by
-- itself the moment the race is known, and the tracker beside it re-flows.
function Racials:HideUnknown(index)
    local widget = self.widgets[index]
    if not widget then return end
    GC.UI:ClearCooldown(widget.cooldown)
    widget:Hide()
    local dr = GC:GetModule("DRTracker")
    if dr and dr.widgets[index] then dr:Reflow(index) end
end

function Racials:Start(index, spellID, duration)
    local widget = self.widgets[index]
    if not widget or not GC.Config:Get("racials.enabled") then return end
    if GC.API:IsSecret(spellID) or GC.API:IsSecret(duration) then return end
    spellID, duration = tonumber(spellID), tonumber(duration)
    if not spellID or not duration or duration <= 0 then return end
    self.knownSpellIDs[index] = spellID
    local previous = self.states[index]
    if previous and previous.timerID then GC.Events:CancelTimer(previous.timerID) end
    local _, texture = GC.API:GetSpellInfo(spellID)
    widget.texture:SetTexture(texture or 134400)
    widget.texture:SetDesaturated(true)
    GC.UI:SetIconBorder(widget, GC.Config:Get("racials.usedColor"))
    GC.UI:SetCooldown(widget, GetTime(), duration, true)
    widget:Show()
    local dr = GC:GetModule("DRTracker")
    if dr and dr.widgets[index] then dr:Reflow(index) end
    local state = { spellID = spellID, readyAt = GetTime() + duration }
    self.states[index] = state
    state.timerID = GC.Events:Schedule(duration, self, function(owner)
        if owner.states[index] == state then owner.states[index] = nil; owner:SetReady(index, spellID) end
    end)
end

function Racials:OnCombatLog()
    local _, subEvent, _, sourceGUID, _, _, _, _, _, _, _, spellID = CombatLogGetCurrentEventInfo()
    if GC.API:IsSecret(subEvent) or GC.API:IsSecret(sourceGUID) or GC.API:IsSecret(spellID) then return end
    if subEvent ~= "SPELL_CAST_SUCCESS" then return end
    local record, slot = GC.Spells:Get("racials", spellID), GC.ArenaState:GetByGUID(sourceGUID)
    if not record or not slot then return end
    self:Start(slot.index, spellID, record.cooldown)
    if record.trinketLockout then
        GC:GetModule("Trinket"):Start(slot.index, GC.API.isRetail and 336126 or 42292, self:GetSharedCooldown(slot.index, spellID), true)
    end
end

function Racials:OnUnitSpellcast(_, unit, _, spellID)
    local slot = GC.ArenaState:GetByUnit(unit)
    if not slot or GC.API:IsSecret(spellID) then return end
    local record = GC.Spells:Get("racials", spellID)
    if record then self:Start(slot.index, spellID, record.cooldown) end
end

function Racials:OnPrepStarted()
    for index = 1, GC.ArenaState.maxSlots do
        local state = self.states[index]
        if state and state.timerID then GC.Events:CancelTimer(state.timerID) end
        self.states[index], self.knownSpellIDs[index] = nil, nil
        GC.UI:ClearCooldown(self.widgets[index].cooldown)
        self.widgets[index]:Hide()
    end
end

function Racials:Reset(index)
    local state = self.states[index]
    if state and state.timerID then GC.Events:CancelTimer(state.timerID) end
    self.states[index] = nil
    self:SetReady(index)
end

function Racials:OnSlotCleared(_, slot)
    if not slot then return end
    local state = self.states[slot.index]
    if state and state.timerID then GC.Events:CancelTimer(state.timerID) end
    self.states[slot.index], self.knownSpellIDs[slot.index] = nil, nil
    self.widgets[slot.index]:Hide()
end

function Racials:OnSlotUpdated(_, slot)
    if not slot then return end
    local spellID = self:GetRacialSpellID(slot.raceFile)
    if spellID and GC.Spells:Get("racials", spellID) and not self.states[slot.index] then
        self:SetReady(slot.index, spellID)
    elseif slot.prep and not self.states[slot.index] then
        self:HideUnknown(slot.index)
    end
end

function Racials:OnConfigChanged(_, path)
    if type(path) ~= "string" or (not path:match("^racials%.") and path ~= "trinket.iconSize") then return end
    for index = 1, GC.ArenaState.maxSlots do
        local widget = self.widgets[index]
        widget:SetSize(GC.Config:Get("racials.iconSize"), GC.Config:Get("racials.iconSize"))
        self:Anchor(index)
        if not GC.Config:Get("racials.enabled") then
            widget:Hide()
        elseif self.states[index] then
            GC.UI:SetIconBorder(widget, GC.Config:Get("racials.usedColor"))
            widget:Show()
        else
            self:SetReady(index)
        end
    end
end

function Racials:Preview(index)
    local spellID = (not GC.API.isTBC and index == 1) and 59752 or 7744
    local record = GC.Spells:Get("racials", spellID)
    self.knownSpellIDs[index] = spellID
    self:Start(index, spellID, record and record.cooldown or 120)
end

function Racials:OnInitialize()
    local frames = GC:GetModule("ArenaFrames").frames
    for index = 1, GC.ArenaState.maxSlots do self:CreateWidget(index, frames[index]) end
end

function Racials:OnEnable()
    if GC.API:Has("combatLog") then GC.Events:Register("COMBAT_LOG_EVENT_UNFILTERED", self, self.OnCombatLog) end
    GC.Events:Register("GLADIUSRELOADED_ARENA_SLOT_CLEARED", self, self.OnSlotCleared)
    GC.Events:Register("GLADIUSRELOADED_ARENA_SLOT_UPDATED", self, self.OnSlotUpdated)
    GC.Events:Register("GLADIUSRELOADED_CONFIG_CHANGED", self, self.OnConfigChanged)
    GC.Events:Register("UNIT_SPELLCAST_SUCCEEDED", self, self.OnUnitSpellcast, GC.Events.ARENA_UNITS)
    GC.Events:Register("GLADIUSRELOADED_ARENA_PREP_STARTED", self, self.OnPrepStarted)
    GC.Events:Register("GLADIUSRELOADED_FRAME_LAYOUT_UPDATED", self, self.OnFrameLayoutUpdated)
    GC.Events:Register("GLADIUSRELOADED_PREVIEW_CHANGED", self, self.OnPreviewChanged)
    for index = 1, GC.ArenaState.maxSlots do
        self:OnSlotUpdated(nil, GC.ArenaState:Get(index))
    end
end

function Racials:OnFrameLayoutUpdated()
    for index = 1, GC.ArenaState.maxSlots do self:Anchor(index) end
end

-- Test mode: the icon can be dragged and its offsets follow.
function Racials:SetDragEnabled(enabled)
    self.dragSpec = self.dragSpec or GC.UI:OffsetDragSpec("racials", function()
        for index = 1, GC.ArenaState.maxSlots do self:Anchor(index) end
    end)
    for _, widget in pairs(self.widgets) do
        if enabled then GC.UI:EnableIconDrag(widget, self.dragSpec) else GC.UI:DisableIconDrag(widget) end
    end
end

function Racials:OnPreviewChanged(_, enabled)
    self:SetDragEnabled(enabled and true or false)
end

function Racials:OnDisable()
    GC.Events:UnregisterOwner(self); GC.Events:CancelOwnerTimers(self)
    for index = 1, GC.ArenaState.maxSlots do
        self.states[index], self.knownSpellIDs[index] = nil, nil
        GC.UI:ClearCooldown(self.widgets[index] and self.widgets[index].cooldown)
        if self.widgets[index] then self.widgets[index]:Hide() end
    end
end
