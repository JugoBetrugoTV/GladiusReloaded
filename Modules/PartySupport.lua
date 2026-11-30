local _, GC = ...

local PartySupport = { widgets = {}, trinketStates = {}, priority = 77 }
GC:RegisterModule("PartySupport", PartySupport, 77)

local MAX_PARTY = 4
local TRINKET_DURATION = 120

local function SafeNumber(value)
    if GC.API:IsSecret(value) then return nil end
    return tonumber(value)
end

local function SafeField(value, key)
    if type(value) ~= "table" or GC.API:IsSecret(value) then return nil end
    local ok, result = pcall(function() return value[key] end)
    if not ok or GC.API:IsSecret(result) then return nil end
    return result
end

local function UnitForIndex(index) return "party" .. index end

function PartySupport:CreateAlert()
    local frame = CreateFrame("Frame", nil, UIParent, BackdropTemplateMixin and "BackdropTemplate" or nil)
    frame:SetSize(210, 72)
    frame:SetPoint("CENTER", UIParent, "CENTER", 0, 165)
    frame:SetFrameStrata("HIGH")
    if frame.SetBackdrop then
        frame:SetBackdrop({ bgFile = "Interface\\Buttons\\WHITE8X8", edgeFile = "Interface\\Buttons\\WHITE8X8", edgeSize = 2 })
        frame:SetBackdropColor(0.03, 0.01, 0.01, 0.94)
        frame:SetBackdropBorderColor(0.78, 0.06, 0.06, 1)
    end
    frame.title = GC.UI:CreateText(frame, 14, "CENTER")
    frame.title:SetPoint("TOP", 0, -8)
    frame.title:SetText("HEALER CROWD CONTROLLED")
    frame.title:SetTextColor(1, 0.32, 0.28)
    frame.icon = GC.UI:CreateCooldownIcon(frame, 38)
    frame.icon:SetPoint("BOTTOM", 0, 6)
    frame:Hide()
    self.alert = frame
end

function PartySupport:SetAlertPreviewLayer(enabled)
    local frame = self.alert
    if not frame then return end
    if enabled then
        if not self.alertPreviewLayer then
            self.alertPreviewLayer = {
                strata = frame:GetFrameStrata(),
                level = frame:GetFrameLevel() or 0,
            }
        end
        frame:SetFrameStrata("FULLSCREEN_DIALOG")
        frame:SetFrameLevel(820)
    elseif self.alertPreviewLayer then
        frame:SetFrameStrata(self.alertPreviewLayer.strata or "HIGH")
        frame:SetFrameLevel(self.alertPreviewLayer.level or 0)
        self.alertPreviewLayer = nil
    end
end

function PartySupport:Create(index)
    local holder = CreateFrame("Frame", nil, UIParent)
    holder:SetSize(1, 1)
    holder.unit = UnitForIndex(index)
    holder.classIcon = CreateFrame("Frame", nil, holder)
    holder.classIcon.texture = holder.classIcon:CreateTexture(nil, "ARTWORK")
    holder.classIcon.texture:SetAllPoints()
    holder.classIcon.border = holder.classIcon:CreateTexture(nil, "BACKGROUND")
    holder.classIcon.border:SetPoint("TOPLEFT", -1, 1); holder.classIcon.border:SetPoint("BOTTOMRIGHT", 1, -1)
    holder.classIcon.border:SetColorTexture(0.05, 0.05, 0.05, 1)

    holder.trinket = GC.UI:CreateCooldownIcon(holder, 24)
    holder.trinket.count:SetText("")
    holder.bigDebuff = GC.UI:CreateCooldownIcon(holder, 32)
    holder.bigDebuff.count:SetText("")
    holder.bigDebuff.cooldown:SetReverse(true)
    self.widgets[index] = holder
end

function PartySupport:ResolveParent(index)
    local widget = self.widgets[index]
    local parent = GC.API:GetPartyFrame(index)
    if not widget or not parent then return nil end
    if widget.anchorParent ~= parent then
        widget.anchorParent = parent
        widget:ClearAllPoints()
        widget:SetPoint("TOPLEFT", parent, "TOPLEFT", 0, 0)
        widget:SetPoint("BOTTOMRIGHT", parent, "BOTTOMRIGHT", 0, 0)
        local ok, level = pcall(parent.GetFrameLevel, parent)
        widget:SetFrameLevel((ok and tonumber(level) or 1) + 35)
    end
    return parent
end

function PartySupport:Layout(index)
    local widget = self.widgets[index]
    if not widget or not self:ResolveParent(index) then return end
    local size = GC.Config:Get("partySupport.iconSize") or 24
    widget.classIcon:ClearAllPoints(); widget.classIcon:SetSize(size, size)
    widget.classIcon:SetPoint("LEFT", widget, "RIGHT", 4, 0)
    widget.trinket:ClearAllPoints(); widget.trinket:SetSize(size, size)
    widget.trinket:SetPoint("LEFT", widget.classIcon, "RIGHT", 3, 0)
    widget.bigDebuff:ClearAllPoints(); widget.bigDebuff:SetSize(size * 1.35, size * 1.35)
    widget.bigDebuff:SetPoint("CENTER", widget, "CENTER", 0, 0)
end

function PartySupport:RefreshClass(index)
    local widget, unit = self.widgets[index], UnitForIndex(index)
    if not widget then return end
    local enabled = GC.Config:Get("partySupport.enabled") and GC.Config:Get("partySupport.classIndicators")
    local exists = UnitExists(unit)
    if not enabled or GC.API:IsSecret(exists) or not exists then widget.classIcon:Hide(); return end
    local _, classFile = UnitClass(unit)
    if GC.API:IsSecret(classFile) or not classFile then widget.classIcon:Hide(); return end
    local atlas = "classicon-" .. classFile:lower()
    local atlasApplied = widget.classIcon.texture.SetAtlas
        and pcall(widget.classIcon.texture.SetAtlas, widget.classIcon.texture, atlas, false)
    if atlasApplied then
        widget.classIcon.texture:SetTexCoord(0, 1, 0, 1)
    else
        widget.classIcon.texture:SetTexture("Interface\\GLUES\\CHARACTERCREATE\\UI-CHARACTERCREATE-CLASSES")
        local coords = CLASS_ICON_TCOORDS and CLASS_ICON_TCOORDS[classFile]
        if coords then widget.classIcon.texture:SetTexCoord(coords[1], coords[2], coords[3], coords[4]) end
    end
    widget.classIcon:Show()
end

function PartySupport:StartTrinket(index, duration)
    if GC.API:IsSecret(duration) then return end
    duration = tonumber(duration) or TRINKET_DURATION
    if duration <= 0 then return end
    local previous = self.trinketStates[index]
    if previous and previous.timer then GC.Events:CancelTimer(previous.timer) end
    local state = { readyAt = GetTime() + duration, duration = duration }
    self.trinketStates[index] = state
    self:RefreshTrinket(index)
    state.timer = GC.Events:Schedule(duration, self, function(owner)
        if owner.trinketStates[index] == state then owner.trinketStates[index] = nil; owner:RefreshTrinket(index) end
    end)
end

function PartySupport:RefreshTrinket(index)
    local widget, unit = self.widgets[index], UnitForIndex(index)
    if not widget then return end
    local enabled = GC.Config:Get("partySupport.enabled") and GC.Config:Get("partySupport.trinkets")
    local exists = UnitExists(unit)
    if not enabled or GC.API:IsSecret(exists) or not exists then widget.trinket:Hide(); return end
    widget.trinket.texture:SetTexture(select(2, GC.API:GetSpellInfo(GC.API.isRetail and 336126 or 42292)) or 132272)
    widget.trinket.texture:SetDesaturated(false)
    GC.UI:ClearCooldown(widget.trinket.cooldown)
    local state = self.trinketStates[index]
    if state and state.readyAt > GetTime() then
        local duration = tonumber(state.duration) or TRINKET_DURATION
        GC.UI:SetCooldown(widget.trinket, state.readyAt - duration, duration, true)
        widget.trinket.texture:SetDesaturated(true)
    elseif C_PvP and GC.API.isRetail and C_PvP.GetArenaCrowdControlDuration
        and widget.trinket.cooldown.SetCooldownFromDurationObject then
        local durationOK, durationObject = pcall(C_PvP.GetArenaCrowdControlDuration, unit)
        durationObject = durationOK and durationObject or nil
        if durationObject then
            local applied = pcall(widget.trinket.cooldown.SetCooldownFromDurationObject, widget.trinket.cooldown, durationObject, true)
            if applied then widget.trinket.texture:SetDesaturated(true) end
        end
    elseif C_PvP and C_PvP.GetArenaCrowdControlInfo and not GC.API.isMists then
        local _, _, startTime, duration = C_PvP.GetArenaCrowdControlInfo(unit)
        startTime, duration = SafeNumber(startTime), SafeNumber(duration)
        if startTime and duration and startTime > 0 and duration > 0 then
            widget.trinket.cooldown:SetCooldown(startTime / 1000, duration / 1000)
            widget.trinket.texture:SetDesaturated(true)
        end
    end
    widget.trinket:Show()
end

function PartySupport:GetBestCC(unit)
    local best
    GC.API:ForEachAura(unit, "HARMFUL", function(aura)
        local spellID = aura.spellId
        if GC.API:IsSecret(spellID) then return end
        if spellID == nil then spellID = aura.spellID end
        if not spellID or GC.API:IsSecret(spellID) or not GC.DiminishingReturns:GetCategory(spellID) then return end
        local expiration = SafeNumber(aura.expirationTime) or 0
        if not best or expiration > best.expiration then best = { aura = aura, spellID = spellID, expiration = expiration } end
    end)
    return best
end

function PartySupport:GetLossOfControlCC(unit)
    if not unit or not C_LossOfControl
        or not C_LossOfControl.GetActiveLossOfControlDataCountByUnit
        or not C_LossOfControl.GetActiveLossOfControlDataByUnit
        or not C_LossOfControl.GetActiveLossOfControlDuration then return nil end

    local exists = UnitExists(unit)
    if GC.API:IsSecret(exists) or not exists then return nil end
    local ok, count = pcall(C_LossOfControl.GetActiveLossOfControlDataCountByUnit, unit)
    count = ok and SafeNumber(count) or nil
    if not count or count < 1 then return nil end

    local bestData, bestIndex, bestPriority
    for index = 1, count do
        local dataOK, data = pcall(C_LossOfControl.GetActiveLossOfControlDataByUnit, unit, index)
        local priority = dataOK and SafeNumber(SafeField(data, "priority")) or nil
        if priority and (not bestPriority or priority > bestPriority) then
            bestData, bestIndex, bestPriority = data, index, priority
        end
    end
    if not bestData or not bestIndex then return nil end

    local icon
    local auraInstanceID = SafeField(bestData, "auraInstanceID")
    if auraInstanceID and not GC.API:IsSecret(auraInstanceID) and C_UnitAuras
        and C_UnitAuras.GetAuraDataByAuraInstanceID then
        local auraOK, aura = pcall(C_UnitAuras.GetAuraDataByAuraInstanceID, unit, auraInstanceID)
        if auraOK and aura then icon = SafeField(aura, "icon") end
    end
    if not icon then icon = SafeField(bestData, "iconTexture") end
    if not icon then return nil end

    local durationOK, durationObject = pcall(C_LossOfControl.GetActiveLossOfControlDuration, unit, bestIndex)
    if not durationOK or not durationObject then return nil end
    return { icon = icon, durationObject = durationObject }
end

function PartySupport:ApplyAuraIcon(icon, data)
    if not data then icon:Hide(); return end
    if data.durationObject then
        icon.texture:SetTexture(data.icon)
        GC.UI:ClearCooldown(icon.cooldown)
        if icon.cooldown.SetCooldownFromDurationObject then
            pcall(icon.cooldown.SetCooldownFromDurationObject, icon.cooldown, data.durationObject, true)
        end
        GC.UI:SetIconBorder(icon, { 1, 0.14, 0.10, 1 })
        icon:Show()
        return
    end
    local aura = data.aura
    icon.texture:SetTexture((not GC.API:IsSecret(aura.icon) and aura.icon) or select(2, GC.API:GetSpellInfo(data.spellID)) or 134400)
    local duration, expiration = SafeNumber(aura.duration), SafeNumber(aura.expirationTime)
    if duration and expiration and duration > 0 then GC.UI:SetCooldown(icon, expiration - duration, duration, false)
    else GC.UI:ClearCooldown(icon.cooldown) end
    GC.UI:SetIconBorder(icon, { 1, 0.14, 0.10, 1 })
    icon:Show()
end

function PartySupport:RefreshBigDebuff(index)
    local widget, unit = self.widgets[index], UnitForIndex(index)
    if not widget then return end
    if not GC.Config:Get("partySupport.enabled") or not GC.Config:Get("partySupport.bigDebuffs") then
        widget.bigDebuff:Hide(); return
    end
    local exists = UnitExists(unit)
    if GC.API:IsSecret(exists) or not exists then widget.bigDebuff:Hide(); return end
    self:ApplyAuraIcon(widget.bigDebuff, self:GetBestCC(unit))
end

function PartySupport:FindHealer()
    if UnitGroupRolesAssigned then
        local playerRole = UnitGroupRolesAssigned("player")
        if not GC.API:IsSecret(playerRole) and playerRole == "HEALER" then return "player" end
        for index = 1, MAX_PARTY do
            local unit = UnitForIndex(index)
            local exists, role = UnitExists(unit), UnitGroupRolesAssigned(unit)
            if not GC.API:IsSecret(exists) and exists and not GC.API:IsSecret(role) and role == "HEALER" then return unit end
        end
    end
end

function PartySupport:RefreshHealerAlert()
    if not self.alert then return end
    if not GC.Config:Get("partySupport.enabled") or not GC.Config:Get("partySupport.healerCC") or not GC.ArenaState.active then
        self.alert:Hide(); return
    end
    local healer = self:FindHealer()
    local cc = healer and (self:GetLossOfControlCC(healer) or self:GetBestCC(healer))
    if not cc then self.alert:Hide(); return end
    self:ApplyAuraIcon(self.alert.icon, cc)
    self.alert:Show()
end

function PartySupport:Refresh(index)
    local widget = self.widgets[index]
    if not widget then return end
    if not GC.ArenaState.active then
        widget.classIcon:Hide(); widget.trinket:Hide(); widget.bigDebuff:Hide()
        return
    end
    if not self:ResolveParent(index) then
        widget.classIcon:Hide(); widget.trinket:Hide(); widget.bigDebuff:Hide()
        return
    end
    self:Layout(index)
    self:RefreshClass(index)
    self:RefreshTrinket(index)
    self:RefreshBigDebuff(index)
end

function PartySupport:RefreshAll()
    for index = 1, MAX_PARTY do self:Refresh(index) end
    self:RefreshHealerAlert()
end

function PartySupport:OnCombatLog()
    local _, subEvent, _, sourceGUID, _, _, _, _, _, _, _, spellID = CombatLogGetCurrentEventInfo()
    if GC.API:IsSecret(subEvent) or GC.API:IsSecret(sourceGUID) or GC.API:IsSecret(spellID) then return end
    if subEvent ~= "SPELL_CAST_SUCCESS" then return end
    if spellID ~= 42292 and spellID ~= 336126 then return end
    for index = 1, MAX_PARTY do
        local guid = UnitGUID(UnitForIndex(index))
        if not GC.API:IsSecret(guid) and guid == sourceGUID then self:StartTrinket(index, TRINKET_DURATION); return end
    end
end

function PartySupport:OnUnitAura(_, unit)
    if unit == "player" then self:RefreshHealerAlert(); return end
    local index = type(unit) == "string" and tonumber(unit:match("^party(%d+)$"))
    if index then self:RefreshBigDebuff(index); self:RefreshHealerAlert() end
end

function PartySupport:OnConfigChanged(_, path)
    if type(path) == "string" and path:match("^partySupport%.") then
        if self.previewTimer and (not GC.Config:Get("partySupport.enabled") or not GC.Config:Get("partySupport.healerCC")) then
            GC.Events:CancelTimer(self.previewTimer)
            self.previewTimer = nil
            self.alert:Hide()
            self:SetAlertPreviewLayer(false)
        end
        self:RefreshAll()
    end
end




function PartySupport:PreviewAlert()
    if self.previewTimer then GC.Events:CancelTimer(self.previewTimer) end
    if not GC.Config:Get("partySupport.enabled") or not GC.Config:Get("partySupport.healerCC") then
        self.alert:Hide()
        self:SetAlertPreviewLayer(false)
        return
    end
    self:SetAlertPreviewLayer(true)
    self.alert.icon.texture:SetTexture(select(2, GC.API:GetSpellInfo(118)) or 136071)
    GC.UI:SetCooldown(self.alert.icon, GetTime(), 8, false)
    self.alert.icon:Show(); self.alert:Show()
    self.previewTimer = GC.Events:Schedule(8, self, function(owner)
        owner.previewTimer = nil
        owner:SetAlertPreviewLayer(false)
        owner:RefreshHealerAlert()
    end)
end

function PartySupport:OnInitialize()
    self:CreateAlert()
    for index = 1, MAX_PARTY do self:Create(index) end
end

function PartySupport:OnEnable()
    GC.Events:Register("GROUP_ROSTER_UPDATE", self, self.RefreshAll)
    GC.Events:Register("PLAYER_ENTERING_WORLD", self, self.RefreshAll)
    GC.Events:Register("UNIT_AURA", self, self.OnUnitAura)
    GC.Events:Register("ARENA_COOLDOWNS_UPDATE", self, self.RefreshAll)
    if GC.API.isRetail then GC.Events:Register("ARENA_CROWD_CONTROL_SPELL_UPDATE", self, self.RefreshAll) end
    if GC.API:Has("combatLog") then GC.Events:Register("COMBAT_LOG_EVENT_UNFILTERED", self, self.OnCombatLog) end
    GC.Events:Register("GLADIUSRELOADED_ARENA_ACTIVE_CHANGED", self, self.RefreshAll)
    GC.Events:Register("GLADIUSRELOADED_CONFIG_CHANGED", self, self.OnConfigChanged)
    self:RefreshAll()
end

function PartySupport:OnDisable()
    GC.Events:UnregisterOwner(self); GC.Events:CancelOwnerTimers(self)
    self.previewTimer = nil
    self:SetAlertPreviewLayer(false)
    if self.alert then self.alert:Hide() end
    for index, widget in pairs(self.widgets) do
        self.trinketStates[index] = nil
        GC.UI:ClearCooldown(widget.trinket and widget.trinket.cooldown)
        GC.UI:ClearCooldown(widget.bigDebuff and widget.bigDebuff.cooldown)
        widget.classIcon:Hide(); widget.trinket:Hide(); widget.bigDebuff:Hide()
    end
end
