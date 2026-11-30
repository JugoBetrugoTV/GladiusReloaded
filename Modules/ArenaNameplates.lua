local _, GC = ...

local ArenaNameplates = { plates = {}, priority = 79 }
GC:RegisterModule("ArenaNameplates", ArenaNameplates, 79)

function ArenaNameplates:GetArenaIndex(unit)
    for index = 1, GC.ArenaState.maxSlots do
        local slot = GC.ArenaState:Get(index)
        if slot and slot.exists and GC.API:IsSameUnit(unit, slot.unit) then return index end
    end
end

function ArenaNameplates:Create(plate)
    local overlay = CreateFrame("Frame", nil, plate)
    overlay:SetAllPoints(plate)
    overlay:SetFrameLevel((plate:GetFrameLevel() or 1) + 40)
    overlay.label = GC.UI:CreateText(overlay, 12, "CENTER")
    overlay.label:SetPoint("BOTTOM", plate, "TOP", 0, 5)
    overlay.label:SetTextColor(1, 0.82, 0.20)
    overlay.role = GC.UI:CreateText(overlay, 14, "CENTER")
    overlay.role:SetPoint("RIGHT", overlay.label, "LEFT", -4, 0)
    overlay.role:SetText("+")
    overlay.role:SetTextColor(0.22, 1, 0.48)
    overlay:Hide()
    self.plates[plate] = overlay
    return overlay
end

-- Anything hostile in an arena that is not one of the three opponents is a
-- totem, a pet or a guardian. Which one it is does not need a lookup table of
-- creature identifiers: the plate already carries the name, and what is missing
-- is that it stands out from the arena floor at all. Marking the whole class
-- covers a Grounding Totem and a Mirror Image alike, and keeps working when
-- Blizzard adds another summon.
function ArenaNameplates:MarkMinion(overlay, unit)
    if not GC.Config:Get("arenaNameplates.showMinions") or not GC.ArenaState.active then
        overlay:Hide()
        return
    end
    local isPlayer = UnitIsPlayer and UnitIsPlayer(unit)
    if GC.API:IsSecret(isPlayer) or isPlayer ~= false then overlay:Hide(); return end
    local hostile = UnitCanAttack and UnitCanAttack("player", unit)
    if GC.API:IsSecret(hostile) or not hostile then overlay:Hide(); return end

    local name = UnitName and UnitName(unit)
    if GC.API:IsSecret(name) or type(name) ~= "string" then name = nil end
    overlay.label:SetText(name or (PET or "Pet"))
    overlay.label:SetTextColor(1, 0.45, 0.15)
    overlay.role:Hide()
    overlay.unit, overlay.index = unit, nil
    overlay:Show()
end

-- The client hides enemy totems, pets and guardians from the nameplate layer by
-- default, so no amount of marking makes them appear. These are settings, not
-- protected state, but they belong to the player: they are only touched when the
-- feature is switched on, and every change is named in chat so it can be undone.
function ArenaNameplates:EnableMinionPlates()
    if not GC.Config:Get("arenaNameplates.showMinions") then return end
    if not GC.Config:Get("arenaNameplates.forcePlateCVars") then return end
    if InCombatLockdown() then self.cvarPending = true; return end
    self.cvarPending = nil
    local reader = C_CVar and C_CVar.GetCVar or GetCVar
    local writer = C_CVar and C_CVar.SetCVar or SetCVar
    if not reader or not writer then return end
    for _, setting in ipairs({ "nameplateShowEnemyTotems", "nameplateShowEnemyPets",
        "nameplateShowEnemyGuardians" }) do
        local okRead, current = pcall(reader, setting)
        if okRead and current ~= nil and tostring(current) ~= "1" then
            if pcall(writer, setting, "1") then
                GC:Print(("Turned on the game setting %s so enemy summons appear as nameplates."):format(setting))
            end
        end
    end
end

function ArenaNameplates:RefreshUnit(unit)
    if not C_NamePlate or not C_NamePlate.GetNamePlateForUnit then return end
    local plate = C_NamePlate.GetNamePlateForUnit(unit)
    if not plate then return end
    local overlay = self.plates[plate] or self:Create(plate)
    local enabled = GC.Config:Get("arenaNameplates.enabled") and GC.ArenaState.active
    if not enabled then overlay:Hide(); return end
    local index = self:GetArenaIndex(unit)
    if not index then
        self:MarkMinion(overlay, unit)
        return
    end
    local slot = GC.ArenaState:Get(index)
    local text = "arena" .. index
    local specName = slot.spec and slot.spec.name
    if GC.Config:Get("arenaNameplates.showSpec") and not GC.API:IsSecret(specName) and specName then
        text = text .. "  |  " .. specName
    end
    overlay.label:SetText(text)
    overlay.role:SetShown(GC.Config:Get("arenaNameplates.showHealer") and slot.role == "HEALER")
    overlay.unit, overlay.index = unit, index
    overlay:Show()
end

function ArenaNameplates:RefreshAll()
    if not C_NamePlate or not C_NamePlate.GetNamePlates then return end
    for _, plate in ipairs(C_NamePlate.GetNamePlates() or {}) do
        local unit = plate.namePlateUnitToken
            or (plate.UnitFrame and plate.UnitFrame.unit)
        if unit then self:RefreshUnit(unit) end
    end
end

function ArenaNameplates:OnAdded(_, unit) self:RefreshUnit(unit) end

function ArenaNameplates:OnActiveChanged()
    self:EnableMinionPlates()
    self:RefreshAll()
end

function ArenaNameplates:OnCombatEnded()
    if self.cvarPending then self:EnableMinionPlates() end
end

function ArenaNameplates:OnRemoved(_, unit)
    for _, overlay in pairs(self.plates) do
        if overlay.unit == unit then overlay.unit, overlay.index = nil, nil; overlay:Hide() end
    end
end

function ArenaNameplates:OnConfigChanged(_, path)
    if type(path) == "string" and path:match("^arenaNameplates%.") then
        self:EnableMinionPlates()
        self:RefreshAll()
    end
end




function ArenaNameplates:OnDisable()
    GC.Events:UnregisterOwner(self)
    for _, overlay in pairs(self.plates) do overlay:Hide() end
end
