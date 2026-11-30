local _, GC = ...

local Absorbs = { widgets = {}, priority = 15 }
GC:RegisterModule("Absorbs", Absorbs, 15)

local function FormatAmount(value)
    if value >= 1000000 then return ("%.1fm"):format(value / 1000000) end
    if value >= 1000 then return ("%.1fk"):format(value / 1000) end
    return tostring(math.floor(value + 0.5))
end

function Absorbs:CreateWidget(index, parent)
    -- Frames cannot be destroyed; never build a second set.
    if self.widgets[index] then return end
    local health = parent.health
    local widget = CreateFrame("StatusBar", nil, health)
    widget:SetAllPoints(health)
    widget:SetFrameLevel(health:GetFrameLevel() + 1)
    widget:SetStatusBarTexture("Interface\\AddOns\\GladiusReloaded\\Media\\Gladius\\Minimalist.tga")
    if widget.SetReverseFill then widget:SetReverseFill(true) end
    widget:SetMinMaxValues(0, 1)
    widget:SetValue(0)
    widget:GetStatusBarTexture():SetHorizTile(false)

    widget.text = GC.UI:CreateText(widget, 9, "RIGHT")
    -- The health percentage owns the right end of the health bar. Place the
    -- absorb amount left of it so both values stay readable side by side.
    widget.text:SetPoint("BOTTOMRIGHT", health.value, "BOTTOMLEFT", -4, 0)
    widget.text:SetTextColor(0.78, 0.94, 1)
    widget:Hide()
    self.widgets[index] = widget
end

function Absorbs:ApplyStyle(widget)
    local color = GC.Config:Get("absorbs.color") or { 0.30, 0.78, 1, 1 }
    widget:SetStatusBarColor(color[1], color[2], color[3], color[4] or 1)
    widget:SetAlpha(GC.Config:Get("absorbs.alpha") or 0.72)
end

function Absorbs:Refresh(index, previewAbsorb)
    local widget = self.widgets[index]
    if not widget then return end
    local enabled = GC.Config:Get("absorbs.enabled") and GC.API:Has("unitAbsorbs")
    local slot = GC.ArenaState:Get(index)
    local preview = previewAbsorb ~= nil
    if not enabled or (not preview and not slot.exists) then
        widget:SetValue(0)
        widget.text:SetText("")
        widget:Hide()
        return
    end

    local unit = slot.unit
    local maximum = preview and 100 or UnitHealthMax(unit)
    local amount = preview and previewAbsorb or GC.API:GetUnitAbsorbs(unit)
    self:ApplyStyle(widget)

    -- Retail 12.x can return secret numbers in rated PvP. StatusBars may consume
    -- those values directly; Lua must not compare, format, clamp or divide them.
    if GC.API:IsSecret(maximum) or GC.API:IsSecret(amount) then
        widget:SetMinMaxValues(0, maximum)
        widget:SetValue(amount)
        widget.text:SetText("")
        widget:Show()
        return
    end

    maximum = math.max(1, tonumber(maximum) or 1)
    amount = math.max(0, tonumber(amount) or 0)
    widget:SetMinMaxValues(0, maximum)
    widget:SetValue(math.min(amount, maximum))
    widget.text:SetText(GC.Config:Get("absorbs.showText") and amount > 0 and "+" .. FormatAmount(amount) or "")
    widget:SetShown(amount > 0 or preview)
end

function Absorbs:OnUnitEvent(_, slot, unitEvent)
    if slot and (unitEvent == "UNIT_ABSORB_AMOUNT_CHANGED" or unitEvent == "UNIT_HEALTH" or unitEvent == "UNIT_MAXHEALTH") then
        self:Refresh(slot.index)
    end
end

function Absorbs:OnSlotUpdated(_, slot)
    if slot then self:Refresh(slot.index) end
end

function Absorbs:OnSlotCleared(_, slot)
    if slot then self:Refresh(slot.index) end
end

function Absorbs:OnConfigChanged(_, path)
    if type(path) ~= "string" or not path:match("^absorbs%.") then return end
    local testMode = GC:GetModule("TestMode")
    for index = 1, GC.ArenaState.maxSlots do
        if testMode and testMode.enabledPreview then self:Preview(index) else self:Refresh(index) end
    end
end

function Absorbs:Preview(index)
    self:Refresh(index, 28 + index * 5)
end

function Absorbs:OnInitialize()
    local frames = GC:GetModule("ArenaFrames").frames
    for index = 1, GC.ArenaState.maxSlots do self:CreateWidget(index, frames[index]) end
end

function Absorbs:OnEnable()
    GC.Events:Register("GLADIUSRELOADED_ARENA_UNIT_EVENT", self, self.OnUnitEvent)
    GC.Events:Register("GLADIUSRELOADED_ARENA_SLOT_UPDATED", self, self.OnSlotUpdated)
    GC.Events:Register("GLADIUSRELOADED_ARENA_SLOT_CLEARED", self, self.OnSlotCleared)
    GC.Events:Register("GLADIUSRELOADED_CONFIG_CHANGED", self, self.OnConfigChanged)
    for index = 1, GC.ArenaState.maxSlots do self:Refresh(index) end
end

function Absorbs:OnDisable()
    GC.Events:UnregisterOwner(self)
    for index = 1, #self.widgets do self.widgets[index]:Hide() end
end
