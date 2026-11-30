local _, GC = ...

local Buffs = { rows = {}, priority = 60 }
GC:RegisterModule("Buffs", Buffs, 60)

function Buffs:CreateRow(index, parent)
    -- Frames cannot be destroyed; never build a second set.
    if self.rows[index] then return end
    local config = GC.Config:Get("buffs")
    local row = CreateFrame("Frame", nil, parent)
    row:SetPoint(config.point or "BOTTOMRIGHT", parent, config.relativePoint or "TOPRIGHT", config.x or 0, config.y or 5)
    row:SetSize((config.iconSize + config.spacing) * config.maxIcons, config.iconSize)
    row.icons = {}
    for iconIndex = 1, 16 do
        local icon = GC.UI:CreateCooldownIcon(row, config.iconSize)
        icon:SetPoint("RIGHT", -(iconIndex - 1) * (config.iconSize + config.spacing), 0)
        row.icons[iconIndex] = icon
    end
    self.rows[index] = row
end

function Buffs:Layout(index)
    local config, row = GC.Config:Get("buffs"), self.rows[index]
    local parent = GC:GetModule("ArenaFrames").frames[index]
    row:ClearAllPoints()
    row:SetPoint(config.point or "BOTTOMRIGHT", parent, config.relativePoint or "TOPRIGHT", config.x or 0, config.y or 5)
    row:SetSize((config.iconSize + config.spacing) * config.maxIcons, config.iconSize)
    for iconIndex, icon in ipairs(row.icons) do
        icon:SetSize(config.iconSize, config.iconSize)
        icon:ClearAllPoints()
        if config.growth == "RIGHT" then icon:SetPoint("LEFT", (iconIndex - 1) * (config.iconSize + config.spacing), 0)
        else icon:SetPoint("RIGHT", -(iconIndex - 1) * (config.iconSize + config.spacing), 0) end
        if iconIndex > config.maxIcons or not config.enabled then icon:Hide() end
    end
end

function Buffs:Update(index)
    local row, unit, found = self.rows[index], "arena" .. index, {}
    local config = GC.Config:Get("buffs")
    if not config.enabled then self:Clear(index); return end
    local exists = UnitExists(unit)
    if GC.API:IsSecret(exists) or not exists then for _, icon in ipairs(row.icons) do icon:Hide() end return end
    GC.API:ForEachAura(unit, "HELPFUL", function(aura)
        if GC.API:IsSecret(aura.spellId) then return end
        local record = GC.Spells:Get("auras", aura.spellId)
        if record or not config.onlyImportant then found[#found + 1] = { aura = aura, record = record or { priority = 0 } } end
    end)
    table.sort(found, function(a, b) return (a.record.priority or 0) > (b.record.priority or 0) end)
    for iconIndex, icon in ipairs(row.icons) do
        local entry = iconIndex <= config.maxIcons and found[iconIndex] or nil
        if entry then
            local aura = entry.aura
            local texture = (not GC.API:IsSecret(aura.icon) and aura.icon) or entry.record.icon or 134400
            icon.texture:SetTexture(texture)
            icon.count:SetText((not GC.API:IsSecret(aura.applications) and aura.applications and aura.applications > 1) and aura.applications or "")
            if not GC.API:IsSecret(aura.duration) and not GC.API:IsSecret(aura.expirationTime)
                and type(aura.duration) == "number" and type(aura.expirationTime) == "number" and aura.duration > 0 then
                GC.UI:SetCooldown(icon, aura.expirationTime - aura.duration, aura.duration, GC.Config:Get("buffs.showDuration"))
            else
                GC.UI:ClearCooldown(icon.cooldown)
            end
            icon:Show()
        else icon:Hide() end
    end
end

function Buffs:OnUnitAura(_, unit)
    local slot = GC.ArenaState:GetByUnit(unit)
    if slot then self:Update(slot.index) end
end

function Buffs:Preview(index)
    self.previewIndex = index
    self:Layout(index)
    local config = GC.Config:Get("buffs")
    local samples = config.onlyImportant
        and { 45438, 33206, 31884, 642, 1022, 5277, 871, 45438, 33206, 31884, 642, 1022, 5277, 871, 45438, 33206 }
        or { 45438, 33206, 31884, 642, 1022, 5277, 871, 2825, 32182, 12472, 12042, 1719, 1044, 6940, 18499, 48792 }
    local row = self.rows[index]
    for iconIndex, icon in ipairs(row.icons) do
        local spellID = iconIndex <= config.maxIcons and samples[iconIndex]
        if config.enabled and spellID then
            local _, texture = GC.API:GetSpellInfo(spellID)
            icon.texture:SetTexture(texture or 134400)
            GC.UI:SetCooldown(icon, GetTime(), 12 + iconIndex * 3, config.showDuration)
            icon:Show()
        else GC.UI:ClearCooldown(icon.cooldown); icon:Hide() end
    end
end

function Buffs:Clear(index)
    local row = self.rows[index]
    if not row then return end
    for _, icon in ipairs(row.icons) do GC.UI:ClearCooldown(icon.cooldown); icon:Hide() end
end

function Buffs:OnInitialize()
    local frames = GC:GetModule("ArenaFrames").frames
    for index = 1, GC.ArenaState.maxSlots do self:CreateRow(index, frames[index]); self:Layout(index) end
end

function Buffs:OnConfigChanged(_, path)
    if type(path) ~= "string" or not path:match("^buffs%.") then return end
    local testMode = GC:GetModule("TestMode")
    for index = 1, GC.ArenaState.maxSlots do
        self:Layout(index)
        if testMode and testMode.enabledPreview and index == (self.previewIndex or 1) then self:Preview(index) else self:Update(index) end
    end
end

function Buffs:OnEnable()
    GC.Events:Register("UNIT_AURA", self, self.OnUnitAura)
    GC.Events:Register("GLADIUSRELOADED_CONFIG_CHANGED", self, self.OnConfigChanged)
    GC.Events:Register("GLADIUSRELOADED_FRAME_LAYOUT_UPDATED", self, self.OnFrameLayoutUpdated)
end
function Buffs:OnFrameLayoutUpdated()
    for index = 1, GC.ArenaState.maxSlots do self:Layout(index) end
end
function Buffs:OnDisable()
    GC.Events:UnregisterOwner(self)
    for index = 1, GC.ArenaState.maxSlots do self:Clear(index) end
end
