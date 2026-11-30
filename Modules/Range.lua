local _, GC = ...

local Range = { priority = 75, timerID = nil, preview = false }
GC:RegisterModule("Range", Range, 75)

local RANGE_INTERVAL = 0.2

-- Same shape as Blizzard's CompactUnitFrame_UpdateInRange, which is what the
-- raid frames use: the whole row drops to a reduced alpha when the unit is
-- known to be out of range, and goes back to full otherwise. A check that
-- cannot answer counts as in range, exactly as "not checked" does there --
-- better a row at full strength than one dimmed on a guess.
function Range:SetFrameRange(index, inRange)
    local arenaFrames = GC:GetModule("ArenaFrames")
    if inRange == false then
        arenaFrames:SetAlphaFactor(index, "range", GC.Config:Get("range.alpha") or 0.55)
        arenaFrames:SetPortraitState(index, "range", GC.Config:Get("range.fadePortrait"))
    else
        arenaFrames:SetAlphaFactor(index, "range", 1)
        arenaFrames:SetPortraitState(index, "range", false)
    end
end

function Range:Tick()
    self.timerID = nil
    if not GC.Config:Get("range.enabled") then return end
    if not GC.ArenaState.active and not self.preview then return end
    for index = 1, GC.ArenaState.maxSlots do
        local slot = GC.ArenaState:Get(index)
        if slot.exists and not self.preview then self:SetFrameRange(index, GC.API:IsUnitInRange(slot.unit)) end
    end
    self.timerID = GC.Events:Schedule(RANGE_INTERVAL, self, function(owner) owner:Tick() end)
end

function Range:Start()
    if self.timerID then return end
    -- Re-pick the spell the range check rides on. Specialization and talent
    -- changes between matches can retire the one chosen last time.
    GC.API.rangeSpell = nil
    self:Tick()
end

function Range:Stop()
    if self.timerID then GC.Events:CancelTimer(self.timerID); self.timerID = nil end
    for index = 1, GC.ArenaState.maxSlots do self:SetFrameRange(index, true) end
end

function Range:OnActiveChanged(_, active)
    if active then self:Start() elseif not self.preview then self:Stop() end
end

function Range:Preview(index, demonstrate)
    self.preview = true
    self.previewIndex = index
    for slot = 1, GC.ArenaState.maxSlots do
        local faded = demonstrate and GC.Config:Get("range.enabled") and slot == index
        self:SetFrameRange(slot, not faded)
    end
    self:Start()
end

function Range:EndPreview()
    self.preview = false
    if not GC.ArenaState.active then self:Stop() end
end

function Range:OnEnable()
    GC.Events:Register("GLADIUSRELOADED_ARENA_ACTIVE_CHANGED", self, self.OnActiveChanged)
    GC.Events:Register("GLADIUSRELOADED_CONFIG_CHANGED", self, self.OnConfigChanged)
    if GC.ArenaState.active then self:Start() end
end

function Range:OnConfigChanged(_, path)
    if type(path) ~= "string" then return end
    if not path:match("^range%.") then return end
    if GC.Config:Get("range.enabled") then
        if self.preview then self:Preview(self.previewIndex or 3, true)
        elseif GC.ArenaState.active then self:Start() end
    else
        self:Stop()
    end
end

function Range:OnDisable()
    GC.Events:UnregisterOwner(self); GC.Events:CancelOwnerTimers(self); self.timerID = nil
    self:Stop()
end
