local _, GC = ...

local Debuffs = { rows = {}, priority = 65 }
GC:RegisterModule("Debuffs", Debuffs, 65)

local dispelColors = {
    Magic = { 0.2, 0.6, 1 }, Curse = { 0.6, 0, 1 }, Disease = { 0.6, 0.4, 0 }, Poison = { 0, 0.6, 0 },
}

function Debuffs:CreateRow(index, parent)
    -- Frames cannot be destroyed; never build a second set.
    if self.rows[index] then return end
    local config = GC.Config:Get("debuffs")
    local row = CreateFrame("Frame", nil, parent)
    row:SetPoint(config.point or "TOPLEFT", parent, config.relativePoint or "BOTTOMLEFT", config.x or 0, config.y or -27)
    row:SetSize((config.iconSize + config.spacing) * config.maxIcons, config.iconSize)
    row.icons = {}
    for iconIndex = 1, 16 do
        local icon = GC.UI:CreateCooldownIcon(row, config.iconSize)
        icon:SetPoint("LEFT", (iconIndex - 1) * (config.iconSize + config.spacing), 0)
        row.icons[iconIndex] = icon
    end
    self.rows[index] = row
end

function Debuffs:Layout(index)
    local config, row = GC.Config:Get("debuffs"), self.rows[index]
    local parent = GC:GetModule("ArenaFrames").frames[index]
    row:ClearAllPoints()
    row:SetPoint(config.point or "TOPLEFT", parent, config.relativePoint or "BOTTOMLEFT", config.x or 0, config.y or -27)
    row:SetSize((config.iconSize + config.spacing) * config.maxIcons, config.iconSize)
    for iconIndex, icon in ipairs(row.icons) do
        icon:SetSize(config.iconSize, config.iconSize)
        icon:ClearAllPoints()
        if config.growth == "LEFT" then icon:SetPoint("RIGHT", -(iconIndex - 1) * (config.iconSize + config.spacing), 0)
        else icon:SetPoint("LEFT", (iconIndex - 1) * (config.iconSize + config.spacing), 0) end
        if iconIndex > config.maxIcons or not config.enabled then icon:Hide() end
    end
end

function Debuffs:Update(index)
    local row, unit, found = self.rows[index], "arena" .. index, {}
    local config = GC.Config:Get("debuffs")
    if not config.enabled then self:Clear(index); return end
    local exists = UnitExists(unit)
    if GC.API:IsSecret(exists) or not exists then for _, icon in ipairs(row.icons) do icon:Hide() end return end
    GC.API:ForEachAura(unit, "HARMFUL", function(aura)
        if GC.API:IsSecret(aura.spellId) then return end
        local category = GC.DiminishingReturns:GetCategory(aura.spellId)
        local dispelName = not GC.API:IsSecret(aura.dispelName) and aura.dispelName or nil
        if category or dispelName then found[#found + 1] = { aura = aura, category = category, dispelName = dispelName } end
    end)
    table.sort(found, function(a, b) return (a.category and 1 or 0) > (b.category and 1 or 0) end)
    for iconIndex, icon in ipairs(row.icons) do
        local entry = iconIndex <= config.maxIcons and found[iconIndex] or nil
        if entry then
            local aura = entry.aura
            icon.texture:SetTexture((not GC.API:IsSecret(aura.icon) and aura.icon) or 134400)
            local color = config.showDispelType and entry.dispelName and dispelColors[entry.dispelName]
            icon.border:SetColorTexture(color and color[1] or 0.3, color and color[2] or 0.3, color and color[3] or 0.3, 1)
            icon.count:SetText((not GC.API:IsSecret(aura.applications) and aura.applications and aura.applications > 1) and aura.applications or "")
            if not GC.API:IsSecret(aura.duration) and not GC.API:IsSecret(aura.expirationTime)
                and type(aura.duration) == "number" and type(aura.expirationTime) == "number" and aura.duration > 0 then
                GC.UI:SetCooldown(icon, aura.expirationTime - aura.duration, aura.duration, GC.Config:Get("debuffs.showDuration"))
            else GC.UI:ClearCooldown(icon.cooldown) end
            icon:Show()
        else icon:Hide() end
    end
end

function Debuffs:OnUnitAura(_, unit)
    local slot = GC.ArenaState:GetByUnit(unit)
    if slot then self:Update(slot.index) end
end

function Debuffs:Preview(index)
    self.previewIndex = index
    self:Layout(index)
    local config = GC.Config:Get("debuffs")
    local samples = { 118, 853, 8122, 33786, 339, 15487, 676, 605, 6789, 2094, 118, 853, 8122, 33786, 339, 15487 }
    local row = self.rows[index]
    for iconIndex, icon in ipairs(row.icons) do
        local spellID = iconIndex <= config.maxIcons and samples[iconIndex]
        if config.enabled and spellID then
            local _, texture = GC.API:GetSpellInfo(spellID)
            icon.texture:SetTexture(texture or 134400)
            if config.showDispelType then icon.border:SetColorTexture(0.2, 0.6, 1, 1)
            else icon.border:SetColorTexture(0.3, 0.3, 0.3, 1) end
            GC.UI:SetCooldown(icon, GetTime(), 6 + iconIndex * 2, config.showDuration)
            icon:Show()
        else GC.UI:ClearCooldown(icon.cooldown); icon:Hide() end
    end
end

function Debuffs:Clear(index)
    local row = self.rows[index]
    if not row then return end
    for _, icon in ipairs(row.icons) do GC.UI:ClearCooldown(icon.cooldown); icon:Hide() end
end

function Debuffs:OnInitialize()
    local frames = GC:GetModule("ArenaFrames").frames
    for index = 1, GC.ArenaState.maxSlots do self:CreateRow(index, frames[index]); self:Layout(index) end
end

function Debuffs:OnConfigChanged(_, path)
    if type(path) ~= "string" or not path:match("^debuffs%.") then return end
    local testMode = GC:GetModule("TestMode")
    for index = 1, GC.ArenaState.maxSlots do
        self:Layout(index)
        if testMode and testMode.enabledPreview and index == (self.previewIndex or 2) then self:Preview(index) else self:Update(index) end
    end
end

function Debuffs:OnEnable()
    GC.Events:Register("UNIT_AURA", self, self.OnUnitAura)
    GC.Events:Register("GLADIUSRELOADED_CONFIG_CHANGED", self, self.OnConfigChanged)
    GC.Events:Register("GLADIUSRELOADED_FRAME_LAYOUT_UPDATED", self, self.OnFrameLayoutUpdated)
end
function Debuffs:OnFrameLayoutUpdated()
    for index = 1, GC.ArenaState.maxSlots do self:Layout(index) end
end
function Debuffs:OnDisable()
    GC.Events:UnregisterOwner(self)
    for index = 1, GC.ArenaState.maxSlots do self:Clear(index) end
end
