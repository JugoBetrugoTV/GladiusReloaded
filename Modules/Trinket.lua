local _, GC = ...

local Trinket = { widgets = {}, states = {}, priority = 40 }
GC:RegisterModule("Trinket", Trinket, 40)

function Trinket:GetReadyTexture(index)
    if GC.Config:Get("trinket.oldStyle") then
        local slot = GC.ArenaState:Get(index)
        local faction = slot and UnitFactionGroup and UnitFactionGroup(slot.unit)
        local isHorde = not GC.API:IsSecret(faction) and faction == "Horde"
        return isHorde and "Interface\\Icons\\INV_Jewelry_TrinketPVP_02"
            or "Interface\\Icons\\INV_Jewelry_TrinketPVP_01"
    end
    local _, texture = GC.API:GetSpellInfo(GC.API.isRetail and 336126 or 42292)
    return texture or 132272
end

function Trinket:CreateWidget(index, parent)
    -- Frames cannot be destroyed; never build a second set.
    if self.widgets[index] then return end
    local size = GC.Config:Get("trinket.iconSize") or 44
    local widget = GC.UI:CreateCooldownIcon(parent, size)
    widget.count:SetText("")
    widget.useGlow = GC.UI:CreateEdgeFrame(widget, 2, 1, 0.58, 0.08, 0.95)
    widget.useGlow:SetPoint("TOPLEFT", -3, 3)
    widget.useGlow:SetPoint("BOTTOMRIGHT", 3, -3)
    widget.useGlow:SetFrameLevel(widget:GetFrameLevel() + 8)
    widget.useGlow:Hide()
    widget.useGlowAnimation = widget.useGlow:CreateAnimationGroup()
    widget.useGlowAnimation:SetLooping("BOUNCE")
    local pulse = widget.useGlowAnimation:CreateAnimation("Alpha")
    pulse:SetFromAlpha(0.25)
    pulse:SetToAlpha(1)
    pulse:SetDuration(0.22)
    self.widgets[index] = widget
    self:Anchor(index)
    self:SetReady(index)
end

function Trinket:Anchor(index)
    local widget = self.widgets[index]
    local parent = GC:GetModule("ArenaFrames"):GetLeadAnchor(index)
    if not widget or not parent then return end
    local config = GC.Config:Get("trinket")
    widget:ClearAllPoints()
    widget:SetPoint(config.point or "RIGHT", parent, config.relativePoint or "LEFT", config.offsetX or -8, config.offsetY or 0)
end

function Trinket:StopUseGlow(index)
    local widget = self.widgets[index]
    if not widget then return end
    self.glowTimers = self.glowTimers or {}
    if self.glowTimers[index] then GC.Events:CancelTimer(self.glowTimers[index]) end
    if widget.useGlowAnimation then widget.useGlowAnimation:Stop() end
    if widget.useGlow then widget.useGlow:Hide() end
    self.glowTimers[index] = nil
end

function Trinket:PlayUseGlow(index)
    if not GC.Config:Get("trinket.useGlow") then return end
    local slot = GC.ArenaState:Get(index)
    local previewHealer = self.previewRoles and self.previewRoles[index] == "HEALER"
    -- With the spec hidden the role is unknown, so "healers only" could never be
    -- true and the glow would never play. There the option cannot be honoured and
    -- is ignored: every trinket glows.
    local roleHidden = slot and slot.secretSpec
    if GC.Config:Get("trinket.glowHealerOnly") and not roleHidden and not previewHealer
        and (not slot or slot.role ~= "HEALER") then return end
    local widget = self.widgets[index]
    if not widget or not widget.useGlow then return end
    self.glowTimers = self.glowTimers or {}
    if self.glowTimers[index] then GC.Events:CancelTimer(self.glowTimers[index]) end
    widget.useGlow:Show()
    widget.useGlowAnimation:Play()
    self.glowTimers[index] = GC.Events:Schedule(GC.Config:Get("trinket.glowDuration") or 1, self, function(owner)
        owner:StopUseGlow(index)
    end)
end

function Trinket:SetReady(index)
    local widget = self.widgets[index]
    if not widget then return end
    widget.texture:SetTexture(self:GetReadyTexture(index))
    widget.texture:SetDesaturated(false)
    GC.UI:ClearCooldown(widget.cooldown)
    widget.cooldown.noCooldownCount = true
    if widget.cooldown.SetHideCountdownNumbers then widget.cooldown:SetHideCountdownNumbers(true) end
    GC.UI:SetIconBorder(widget, GC.Config:Get("trinket.readyColor"))
    widget:SetShown(GC.Config:Get("trinket.enabled"))
    self.nativeActive = self.nativeActive or {}
    self.nativeActive[index] = nil
    local dr = GC:GetModule("DRTracker")
    if dr and dr.widgets[index] then dr:Reflow(index) end
end

function Trinket:Start(index, spellID, duration, suppressRacialLockout)
    local widget = self.widgets[index]
    if not widget or not GC.Config:Get("trinket.enabled") then return end
    if GC.API:IsSecret(spellID) or GC.API:IsSecret(duration) then return end
    spellID, duration = tonumber(spellID), tonumber(duration)
    if not spellID or not duration or duration <= 0 then return end
    local previous = self.states[index]
    if previous and previous.timerID then GC.Events:CancelTimer(previous.timerID) end
    local _, texture = GC.API:GetSpellInfo(spellID)
    widget.texture:SetTexture(texture or self:GetReadyTexture(index))
    widget.texture:SetDesaturated(true)
    GC.UI:SetIconBorder(widget, GC.Config:Get("trinket.usedColor"))
    GC.UI:SetCooldown(widget, GetTime(), duration, true)
    widget:Show()
    self:PlayUseGlow(index)
    local dr = GC:GetModule("DRTracker")
    if dr and dr.widgets[index] then dr:Reflow(index) end
    local state = { spellID = spellID, readyAt = GetTime() + duration }
    self.states[index] = state
    state.timerID = GC.Events:Schedule(duration, self, function(owner)
        if owner.states[index] == state then owner.states[index] = nil; owner:SetReady(index) end
    end)
    if not suppressRacialLockout and not GC.API.isTBC then
        local racial = GC:GetModule("Racials")
        local shared = racial and racial:GetSharedCooldown(index)
        local racialSpell = racial and racial.knownSpellIDs[index]
        if shared and racialSpell then racial:Start(index, racialSpell, shared) end
    end
end

function Trinket:OnCombatLog()
    local _, subEvent, _, sourceGUID, _, _, _, _, _, _, _, spellID = CombatLogGetCurrentEventInfo()
    if GC.API:IsSecret(subEvent) or GC.API:IsSecret(sourceGUID) or GC.API:IsSecret(spellID) then return end
    if subEvent ~= "SPELL_CAST_SUCCESS" and subEvent ~= "SPELL_AURA_APPLIED" then return end
    local record, slot = GC.Spells:Get("trinkets", spellID), GC.ArenaState:GetByGUID(sourceGUID)
    if subEvent == "SPELL_AURA_APPLIED" and record and record.kind ~= "adaptation" then return end
    if record and slot then self:Start(slot.index, spellID, record.cooldown) end
end

-- The cooldown frame knows how much time it is showing even when the value that
-- produced it never crosses into Lua. Where it will not say, the client's own
-- tray decides, and where that is absent too the trinket counts as ready:
-- claiming an opponent has no trinket when they do is the costlier mistake.
function Trinket:IsCooldownRunning(cooldown, blizzardShown)
    if cooldown.GetCooldownDuration then
        local ok, remaining = pcall(cooldown.GetCooldownDuration, cooldown)
        if ok and not GC.API:IsSecret(remaining) and type(remaining) == "number" then
            return remaining > 0
        end
    end
    return not GC.API:IsSecret(blizzardShown) and blizzardShown == true
end

function Trinket:RefreshArenaCooldown(index)
    local widget = self.widgets[index]
    if not self.enabled or not widget or not GC.Config:Get("trinket.enabled") or not C_PvP then return end
    local unit = "arena" .. index

    if GC.API.isRetail and C_PvP.GetArenaCrowdControlDuration and widget.cooldown.SetCooldownFromDurationObject then
        local blizzardFrame = self:GetBlizzardArenaFrame(index)
        local remover = blizzardFrame and blizzardFrame.CcRemoverFrame
        local sourceCooldown = remover and (remover.Cooldown or remover.cooldown)
        local shownOK, sourceShown
        if sourceCooldown then shownOK, sourceShown = pcall(sourceCooldown.IsShown, sourceCooldown) end
        sourceShown = shownOK and sourceShown or nil
        if not GC.API:IsSecret(sourceShown) and sourceShown == false then
            self:SetReady(index)
            return
        end
        local durationOK, durationObject = pcall(C_PvP.GetArenaCrowdControlDuration, unit)
        durationObject = durationOK and durationObject or nil
        if durationObject then
            widget.cooldown.noCooldownCount = false
            if widget.cooldown.SetHideCountdownNumbers then widget.cooldown:SetHideCountdownNumbers(false) end
            -- The duration object is specifically designed to cross the Retail
            -- secret-value boundary without exposing protected numbers to Lua.
            local applied = pcall(widget.cooldown.SetCooldownFromDurationObject, widget.cooldown, durationObject, true)
            if not applied then self:SetReady(index); return end
            -- Whether it is actually counting is what means "used". Merely being
            -- handed a duration object does not: the client returns one either
            -- way, and taking that as proof marked every opponent's trinket as
            -- spent in the preparation room -- exactly where the icon is read
            -- most carefully and where being wrong costs the most.
            if not self:IsCooldownRunning(widget.cooldown, sourceShown) then
                self:SetReady(index)
                return
            end
            widget.texture:SetTexture(self:GetReadyTexture(index))
            widget.texture:SetDesaturated(true)
            GC.UI:SetIconBorder(widget, GC.Config:Get("trinket.usedColor"))
            widget:Show()
            self.nativeActive = self.nativeActive or {}
            if not self.nativeActive[index] then
                self.nativeActive[index] = true
                self:PlayUseGlow(index)
            end
        end
        return
    end

    -- MoP 5.5.4 intermittently omits/breaks the arena cooldown event data, so
    -- combat-log detection plus 120 seconds stays authoritative there; do not
    -- overwrite that state with zero API values.
    if GC.API.isMists then return end
    if not C_PvP.GetArenaCrowdControlInfo then return end
    local spellID, _, startTime, duration = C_PvP.GetArenaCrowdControlInfo(unit)
    if GC.API:IsSecret(spellID) or GC.API:IsSecret(startTime) or GC.API:IsSecret(duration) then return end
    if spellID and spellID ~= 0 then
        local _, texture = GC.API:GetSpellInfo(spellID)
        widget.texture:SetTexture(texture or self:GetReadyTexture(index))
    end
    if startTime and duration and startTime > 0 and duration > 0 then
        widget.texture:SetDesaturated(true)
        widget.cooldown:SetCooldown(startTime / 1000, duration / 1000)
        widget:Show()
    else
        self:SetReady(index)
    end
end

function Trinket:OnArenaCooldownUpdate()
    for index = 1, GC.ArenaState.maxSlots do self:RefreshArenaCooldown(index) end
end

function Trinket:OnArenaCCSpell(_, unit, spellID)
    local slot = GC.ArenaState:GetByUnit(unit)
    if not slot or GC.API:IsSecret(spellID) then return end
    spellID = tonumber(spellID)
    if not spellID or spellID == 0 then return end
    local racialRecord = GC.Spells:Get("racials", spellID)
    if racialRecord then
        local racial = GC:GetModule("Racials")
        if racial then racial:Start(slot.index, spellID, racialRecord.cooldown) end
        return
    end
    local _, texture = GC.API:GetSpellInfo(spellID)
    if texture then self.widgets[slot.index].texture:SetTexture(texture) end
end

function Trinket:GetBlizzardArenaFrame(index)
    local named = _G["CompactArenaFrameMember" .. index]
    if named then return named end
    local container = _G.CompactArenaFrame
    return container and container.memberUnitFrames and container.memberUnitFrames[index] or nil
end

function Trinket:EnsureBlizzardHooks()
    if not GC.API.isRetail or not hooksecurefunc then return end
    if InCombatLockdown() then self.blizzardHookPending = true; return end
    self.blizzardHookPending = false
    self.blizzardHooked = self.blizzardHooked or {}
    for index = 1, GC.ArenaState.maxSlots do
        local arenaFrame = self:GetBlizzardArenaFrame(index)
        local remover = arenaFrame and arenaFrame.CcRemoverFrame
        local cooldown = remover and (remover.Cooldown or remover.cooldown)
        local row = GC:GetModule("ArenaFrames").frames[index]
        if remover and row then GC.API:ClaimBlizzardPart(remover, row) end
        if not self.blizzardHooked[index] then
            if cooldown then
                local arenaIndex = index
                hooksecurefunc(cooldown, "SetCooldown", function()
                    if self.enabled then pcall(self.RefreshArenaCooldown, self, arenaIndex) end
                end)
                if cooldown.SetCooldownFromDurationObject then
                    hooksecurefunc(cooldown, "SetCooldownFromDurationObject", function()
                        if self.enabled then pcall(self.RefreshArenaCooldown, self, arenaIndex) end
                    end)
                end
                if cooldown.Clear then
                    hooksecurefunc(cooldown, "Clear", function()
                        if self.enabled then pcall(self.SetReady, self, arenaIndex) end
                    end)
                end
                if cooldown.HookScript then
                    cooldown:HookScript("OnCooldownDone", function()
                        if self.enabled then pcall(self.SetReady, self, arenaIndex) end
                    end)
                end
                local sourceIcon = remover.Icon or remover.icon
                if sourceIcon and sourceIcon.SetTexture then
                    hooksecurefunc(sourceIcon, "SetTexture", function(_, texture)
                        if not self.enabled then return end
                        local widget = self.widgets[arenaIndex]
                        if widget then pcall(widget.texture.SetTexture, widget.texture, texture) end
                    end)
                end
                self.blizzardHooked[index] = true
            end
        end
    end
end

function Trinket:ScheduleBlizzardHooks(delay)
    if not GC.API.isRetail then return end
    if self.blizzardHookTimer then GC.Events:CancelTimer(self.blizzardHookTimer) end
    self.blizzardHookTimer = GC.Events:Schedule(delay or 0.2, self, function(owner)
        owner.blizzardHookTimer = nil
        owner:EnsureBlizzardHooks()
        owner:OnArenaCooldownUpdate()
    end)
end

function Trinket:OnRetailRefresh()
    self:ScheduleBlizzardHooks(0.25)
end

function Trinket:OnCombatEnded()
    if self.blizzardHookPending then self:EnsureBlizzardHooks() end
end

function Trinket:OnPrepStarted()
    for index = 1, GC.ArenaState.maxSlots do self:Reset(index) end
    self:EnsureBlizzardHooks()
    GC.Events:Schedule(0.15, self, function(owner)
        owner:EnsureBlizzardHooks()
        owner:OnArenaCooldownUpdate()
    end)
end

function Trinket:Reset(index)
    local state = self.states[index]
    if state and state.timerID then GC.Events:CancelTimer(state.timerID) end
    self.states[index] = nil
    self:StopUseGlow(index)
    self:SetReady(index)
end

function Trinket:OnSlotCleared(_, slot)
    if slot then self:Reset(slot.index) end
end

function Trinket:OnSlotUpdated(_, slot)
    if slot and not self.states[slot.index] then self:SetReady(slot.index) end
    if GC.API.isRetail then self:ScheduleBlizzardHooks(0.05) end
end

function Trinket:OnConfigChanged(_, path)
    if type(path) ~= "string" or not path:match("^trinket%.") then return end
    for index = 1, GC.ArenaState.maxSlots do
        local widget, size = self.widgets[index], GC.Config:Get("trinket.iconSize")
        widget:SetSize(size, size)
        self:Anchor(index)
        if not self.states[index] then
            self:SetReady(index)
        else
            GC.UI:SetIconBorder(widget, GC.Config:Get("trinket.usedColor"))
            widget:SetShown(GC.Config:Get("trinket.enabled"))
        end
        widget:SetShown(GC.Config:Get("trinket.enabled"))
        if not GC.Config:Get("trinket.useGlow") then self:StopUseGlow(index) end
    end
end

function Trinket:OnFrameLayoutUpdated()
    for index = 1, GC.ArenaState.maxSlots do self:Anchor(index) end
end

function Trinket:Preview(index, healer)
    self.previewRoles = self.previewRoles or {}
    self.previewRoles[index] = healer and "HEALER" or "DAMAGER"
    self:Start(index, GC.API.isRetail and 336126 or 42292, 120)
end

function Trinket:OnInitialize()
    local frames = GC:GetModule("ArenaFrames").frames
    for index = 1, GC.ArenaState.maxSlots do self:CreateWidget(index, frames[index]) end
end

function Trinket:OnEnable()
    if GC.API:Has("combatLog") then GC.Events:Register("COMBAT_LOG_EVENT_UNFILTERED", self, self.OnCombatLog) end
    GC.Events:Register("GLADIUSRELOADED_ARENA_SLOT_CLEARED", self, self.OnSlotCleared)
    GC.Events:Register("GLADIUSRELOADED_ARENA_SLOT_UPDATED", self, self.OnSlotUpdated)
    GC.Events:Register("GLADIUSRELOADED_CONFIG_CHANGED", self, self.OnConfigChanged)
    GC.Events:Register("ARENA_COOLDOWNS_UPDATE", self, self.OnArenaCooldownUpdate)
    if GC.API.isRetail then GC.Events:Register("ARENA_CROWD_CONTROL_SPELL_UPDATE", self, self.OnArenaCCSpell) end
    GC.Events:Register("GLADIUSRELOADED_ARENA_PREP_STARTED", self, self.OnPrepStarted)
    GC.Events:Register("PLAYER_ENTERING_WORLD", self, self.OnRetailRefresh)
    GC.Events:Register("PLAYER_REGEN_ENABLED", self, self.OnCombatEnded)
    GC.Events:Register("GLADIUSRELOADED_FRAME_LAYOUT_UPDATED", self, self.OnFrameLayoutUpdated)
    GC.Events:Register("GLADIUSRELOADED_PREVIEW_CHANGED", self, self.OnPreviewChanged)
    self:EnsureBlizzardHooks()
    self:ScheduleBlizzardHooks(0.5)
    for index = 1, GC.ArenaState.maxSlots do
        if self.states[index] then self:RefreshArenaCooldown(index) else self:SetReady(index) end
    end
end

-- Test mode: the icon can be dragged and its offsets follow.
function Trinket:SetDragEnabled(enabled)
    self.dragSpec = self.dragSpec or GC.UI:OffsetDragSpec("trinket", function()
        for index = 1, GC.ArenaState.maxSlots do self:Anchor(index) end
    end)
    for _, widget in pairs(self.widgets) do
        if enabled then GC.UI:EnableIconDrag(widget, self.dragSpec) else GC.UI:DisableIconDrag(widget) end
    end
end

function Trinket:OnPreviewChanged(_, enabled)
    self:SetDragEnabled(enabled and true or false)
end

function Trinket:OnDisable()
    GC.Events:UnregisterOwner(self); GC.Events:CancelOwnerTimers(self)
    for index = 1, GC.ArenaState.maxSlots do
        local arenaFrame = self:GetBlizzardArenaFrame(index)
        GC.API:ReleaseBlizzardPart(arenaFrame and arenaFrame.CcRemoverFrame)
        self:StopUseGlow(index)
        self.states[index] = nil
        if self.nativeActive then self.nativeActive[index] = nil end
        if self.previewRoles then self.previewRoles[index] = nil end
        GC.UI:ClearCooldown(self.widgets[index] and self.widgets[index].cooldown)
        if self.widgets[index] then self.widgets[index]:Hide() end
    end
    self.blizzardHookTimer = nil
    self.blizzardHookPending = false
end
