local _, GC = ...

local Widgets = { rows = {}, partyRows = {}, priority = 76, preview = false }
GC:RegisterModule("Widgets", Widgets, 76)

local MAX_PARTY_TARGETS = 4

function Widgets:Create(index, parent)
    -- Frames cannot be destroyed; never build a second set.
    if self.rows[index] then return end
    local row = { dots = {}, parent = parent }

    row.combat = parent:CreateTexture(nil, "OVERLAY")
    row.combat:SetSize(15, 15)
    row.combat:SetPoint("TOPRIGHT", parent.portrait, "TOPRIGHT", -1, -1)
    row.combat:SetTexture("Interface\\Icons\\Ability_DualWield")
    row.combat:SetTexCoord(0.08, 0.92, 0.08, 0.92)
    row.combat:Hide()

    for partyIndex = 1, MAX_PARTY_TARGETS do
        local dot = parent:CreateTexture(nil, "OVERLAY")
        dot:SetSize(7, 7)
        if partyIndex == 1 then
            dot:SetPoint("TOP", parent, "TOP", -13, 5)
        else
            dot:SetPoint("RIGHT", row.dots[partyIndex - 1], "LEFT", -2, 0)
        end
        dot:SetTexture("Interface\\Buttons\\WHITE8X8")
        dot:Hide()
        row.dots[partyIndex] = dot
    end

    row.targetOfTarget = GC.UI:CreateText(parent, 9, "RIGHT")
    row.targetOfTarget:SetPoint("BOTTOMRIGHT", parent, "BOTTOMRIGHT", -7, 3)
    row.targetOfTarget:SetTextColor(0.72, 0.78, 0.86)
    row.targetOfTarget:Hide()

    parent:SetScript("OnEnter", function(frame) Widgets:ShowTooltip(frame.index) end)
    parent:SetScript("OnLeave", function() GameTooltip:Hide() end)
    self.rows[index] = row
end

function Widgets:ShowTooltip(index)
    local row = self.rows[index]
    if not row then return end
    if not GC.Config:Get("indicators.tooltips") then return end
    if InCombatLockdown() and not GC.Config:Get("indicators.tooltipsInCombat") then return end
    if self.preview then
        GameTooltip:SetOwner(row.parent, "ANCHOR_LEFT")
        GameTooltip:AddLine("Preview opponent " .. index, 1, 0.82, 0.2)
        GameTooltip:AddLine(GC.Config:Get("indicators.tooltipsInCombat") and "Available in combat" or "Hidden in combat", 0.72, 0.78, 0.86)
        GameTooltip:Show()
        return
    end
    local slot = GC.ArenaState:Get(index)
    if not slot or not slot.exists or slot.prep then return end
    local exists = UnitExists(slot.unit)
    if GC.API:IsSecret(exists) or not exists then return end
    GameTooltip:SetOwner(row.parent, "ANCHOR_LEFT")
    GameTooltip:SetUnit(slot.unit)
    GameTooltip:Show()
end

function Widgets:RefreshCombat(index)
    local row, slot = self.rows[index], GC.ArenaState:Get(index)
    if not row or not slot or not slot.exists or slot.prep or not GC.Config:Get("indicators.combat") then
        if row then row.combat:Hide() end
        return
    end
    local inCombat = UnitAffectingCombat(slot.unit)
    if GC.API:IsSecret(inCombat) then
        row.combat:Hide()
        return
    end

    local useSapIcon = GC.Config:Get("indicators.useSapIcon")
    if inCombat and GC.Config:Get("indicators.showInCombat") then
        row.combat:SetTexture(useSapIcon and "Interface\\Icons\\Ability_DualWield"
            or "Interface\\Icons\\Ability_Warrior_Cleave")
        row.combat:SetTexCoord(0.08, 0.92, 0.08, 0.92)
        row.combat:SetVertexColor(1, 1, 1, 1)
        row.combat:SetShown(not slot.dead)
    elseif not inCombat and GC.Config:Get("indicators.showOutOfCombat") then
        if useSapIcon then
            row.combat:SetTexture("Interface\\Icons\\Ability_Sap")
            row.combat:SetTexCoord(0.08, 0.92, 0.08, 0.92)
        elseif row.combat.SetAtlas then
            row.combat:SetAtlas("Food")
            row.combat:SetTexCoord(0, 1, 0, 1)
        else
            row.combat:SetTexture("Interface\\Icons\\INV_Misc_Food_15")
            row.combat:SetTexCoord(0.08, 0.92, 0.08, 0.92)
        end
        row.combat:SetVertexColor(1, 1, 1, 1)
        row.combat:SetShown(not slot.dead)
    else
        row.combat:Hide()
    end
end

function Widgets:CreatePartyTargetText(index)
    local holder = CreateFrame("Frame", nil, UIParent)
    holder:SetSize(110, 18)
    holder.text = GC.UI:CreateText(holder, 10, "LEFT")
    holder.text:SetPoint("LEFT")
    holder:Hide()
    self.partyRows[index] = holder
end

function Widgets:RefreshPartyTargetText()
    for partyIndex = 1, MAX_PARTY_TARGETS do
        local holder = self.partyRows[partyIndex]
        local parent = GC.API:GetPartyFrame(partyIndex)
        if holder and parent and GC.Config:Get("indicators.partyTargetText") then
            holder:ClearAllPoints()
            holder:SetPoint("LEFT", parent, "RIGHT", 7, 0)
            local labels = {}
            local partyUnit = "party" .. partyIndex
            for arenaIndex = 1, GC.ArenaState.maxSlots do
                local slot = GC.ArenaState:Get(arenaIndex)
                local targetUnit = slot and (slot.unit .. "target")
                local exists = targetUnit and UnitExists(targetUnit)
                if slot and slot.exists and not GC.API:IsSecret(exists) and exists
                    and GC.API:IsSameUnit(targetUnit, partyUnit) then
                    labels[#labels + 1] = "A" .. arenaIndex
                end
            end
            holder.text:SetText(table.concat(labels, "  "))
            holder:SetShown(#labels > 0)
        elseif holder then
            holder:Hide()
        end
    end
end

function Widgets:RefreshPartyTargets(index)
    local row, slot = self.rows[index], GC.ArenaState:Get(index)
    if not row then return end
    local enabled = GC.Config:Get("indicators.partyTargets") and slot and slot.exists and not slot.prep
    local visible = 0
    if enabled then
        for partyIndex = 1, MAX_PARTY_TARGETS do
            local partyUnit = "party" .. partyIndex
            local targetUnit = partyUnit .. "target"
            local exists = UnitExists(targetUnit)
            if not GC.API:IsSecret(exists) and exists and GC.API:IsSameUnit(targetUnit, slot.unit) then
                visible = visible + 1
                local _, classFile = UnitClass(partyUnit)
                local red, green, blue = GC.UI:GetClassColor(classFile)
                row.dots[visible]:SetVertexColor(red, green, blue, 1)
                row.dots[visible]:Show()
            end
        end
    end
    for dotIndex = visible + 1, MAX_PARTY_TARGETS do row.dots[dotIndex]:Hide() end
end

function Widgets:RefreshTargetOfTarget(index)
    local row, slot = self.rows[index], GC.ArenaState:Get(index)
    if not row or not slot or not slot.exists or slot.prep or not GC.Config:Get("indicators.targetOfTarget") then
        if row then row.targetOfTarget:Hide() end
        return
    end
    local targetUnit = slot.unit .. "target"
    local exists = UnitExists(targetUnit)
    if GC.API:IsSecret(exists) or not exists then row.targetOfTarget:Hide(); return end
    local name = UnitName(targetUnit)
    if GC.API:IsSecret(name) or type(name) ~= "string" or name == "" then
        row.targetOfTarget:Hide()
        return
    end
    row.targetOfTarget:SetText("> " .. name)
    row.targetOfTarget:Show()
end

function Widgets:Refresh(index)
    if self.preview then return end
    if type(index) ~= "number" or index < 1 or index > GC.ArenaState.maxSlots or not self.rows[index] then return end
    self:RefreshCombat(index)
    self:RefreshPartyTargets(index)
    self:RefreshTargetOfTarget(index)
end

function Widgets:RefreshAll()
    for index = 1, GC.ArenaState.maxSlots do self:Refresh(index) end
    self:RefreshPartyTargetText()
end

function Widgets:OnUnitEvent(_, unit)
    if type(unit) ~= "string" then return end
    local arenaIndex = tonumber(unit:match("^arena(%d+)$"))
    if arenaIndex and arenaIndex <= GC.ArenaState.maxSlots then self:Refresh(arenaIndex) else self:RefreshAll() end
end

function Widgets:OnSlotUpdated(_, slot)
    if slot then self:Refresh(slot.index) end
end

function Widgets:OnSlotCleared(_, slot)
    if not slot then return end
    local row = self.rows[slot.index]
    if not row then return end
    row.combat:Hide()
    row.targetOfTarget:Hide()
    for dotIndex = 1, MAX_PARTY_TARGETS do row.dots[dotIndex]:Hide() end
end

function Widgets:OnConfigChanged(_, path)
    if type(path) == "string" and path:match("^indicators%.") then
        if self.preview then self:Preview(self.previewIndex or 2) else self:RefreshAll() end
    end
end

-- In a match these indicators apply to every opponent, so the preview shows
-- them on every row instead of singling one out.
function Widgets:Preview(index)
    self.preview = true
    self.previewIndex = index
    local row = self.rows[index]
    if not row then return end
    local enabled = GC.Config:Get("indicators.combat")
    local showCombat = GC.Config:Get("indicators.showInCombat") or GC.Config:Get("indicators.showOutOfCombat")
    local useSapIcon = GC.Config:Get("indicators.useSapIcon")
    row.combat:SetTexture(useSapIcon and "Interface\\Icons\\Ability_Sap" or "Interface\\Icons\\Ability_Warrior_Cleave")
    row.combat:SetTexCoord(0.08, 0.92, 0.08, 0.92)
    row.combat:SetShown(enabled and showCombat)
    row.targetOfTarget:SetText("> Ally")
    row.targetOfTarget:SetShown(GC.Config:Get("indicators.targetOfTarget") and true or false)
    for dotIndex = 1, MAX_PARTY_TARGETS do
        row.dots[dotIndex]:SetShown(dotIndex <= 2 and GC.Config:Get("indicators.partyTargets") and true or false)
        if dotIndex == 1 then row.dots[dotIndex]:SetVertexColor(0.25, 0.78, 0.92) end
        if dotIndex == 2 then row.dots[dotIndex]:SetVertexColor(0.95, 0.55, 0.73) end
    end
end

function Widgets:EndPreview()
    self.preview = false
    self:RefreshAll()
end

function Widgets:OnInitialize()
    local frames = GC:GetModule("ArenaFrames").frames
    for index = 1, GC.ArenaState.maxSlots do self:Create(index, frames[index]) end
    for index = 1, MAX_PARTY_TARGETS do self:CreatePartyTargetText(index) end
end

function Widgets:OnEnable()
    GC.Events:Register("UNIT_TARGET", self, self.OnUnitEvent)
    GC.Events:Register("UNIT_FLAGS", self, self.OnUnitEvent)
    GC.Events:Register("GROUP_ROSTER_UPDATE", self, self.RefreshAll)
    GC.Events:Register("ARENA_OPPONENT_UPDATE", self, self.OnUnitEvent)
    GC.Events:Register("GLADIUSRELOADED_ARENA_SLOT_UPDATED", self, self.OnSlotUpdated)
    GC.Events:Register("GLADIUSRELOADED_ARENA_SLOT_CLEARED", self, self.OnSlotCleared)
    GC.Events:Register("GLADIUSRELOADED_CONFIG_CHANGED", self, self.OnConfigChanged)
    self:RefreshAll()
end

function Widgets:OnDisable()
    GC.Events:UnregisterOwner(self)
    self.preview = false
    for index = 1, GC.ArenaState.maxSlots do self:OnSlotCleared(nil, { index = index }) end
    for _, holder in pairs(self.partyRows) do holder:Hide() end
end
