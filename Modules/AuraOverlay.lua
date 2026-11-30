local _, GC = ...

local AuraOverlay = { rows = {}, priority = 66 }
GC:RegisterModule("AuraOverlay", AuraOverlay, 66)

-- Immunity sets are taken from ArenaCore's ImmunityTracker.
local MAGIC_IMMUNITIES = {
    [31224] = true, [204018] = true, [48707] = true, [212295] = true,
    [47585] = true, [213602] = true, [204336] = true,
}
local TOTAL_IMMUNITIES = {
    [642] = true, [45438] = true, [186265] = true, [196555] = true, [1022] = true,
}

local COLORS = {
    cc = { 1.00, 0.18, 0.12, 0.95 },
    magic = { 0.18, 1.00, 0.42, 0.95 },
    total = { 1.00, 1.00, 1.00, 0.95 },
    defensive = { 0.18, 0.72, 1.00, 0.95 },
    important = { 1.00, 0.66, 0.12, 0.95 },
    lockout = { 0.95, 0.35, 0.10, 0.95 },
}

-- An interrupt lockout ranks below crowd control but above every other tracked
-- aura, and is shown without the highlight glow.
local LOCKOUT_PRIORITY = 122

local function CreateGlow(parent)
    local holder = CreateFrame("Frame", nil, parent)
    holder:SetAllPoints(parent.health or parent)
    holder:SetFrameLevel(parent:GetFrameLevel() + 25)
    holder.edges = {}
    for index = 1, 4 do
        local edge = holder:CreateTexture(nil, "OVERLAY")
        edge:SetColorTexture(1, 1, 1, 1)
        holder.edges[index] = edge
    end
    holder.edges[1]:SetPoint("TOPLEFT", -2, 2); holder.edges[1]:SetPoint("TOPRIGHT", 2, 2); holder.edges[1]:SetHeight(3)
    holder.edges[2]:SetPoint("BOTTOMLEFT", -2, -2); holder.edges[2]:SetPoint("BOTTOMRIGHT", 2, -2); holder.edges[2]:SetHeight(3)
    holder.edges[3]:SetPoint("TOPLEFT", -2, 2); holder.edges[3]:SetPoint("BOTTOMLEFT", -2, -2); holder.edges[3]:SetWidth(3)
    holder.edges[4]:SetPoint("TOPRIGHT", 2, 2); holder.edges[4]:SetPoint("BOTTOMRIGHT", 2, -2); holder.edges[4]:SetWidth(3)
    holder.animation = holder:CreateAnimationGroup()
    holder.animation:SetLooping("BOUNCE")
    local pulse = holder.animation:CreateAnimation("Alpha")
    pulse:SetFromAlpha(0.38); pulse:SetToAlpha(1); pulse:SetDuration(0.45)
    holder:Hide()
    return holder
end

local function SafeNumber(value)
    if GC.API:IsSecret(value) then return nil end
    return tonumber(value)
end

function AuraOverlay:Create(index, parent)
    -- Frames cannot be destroyed; never build a second set.
    if self.rows[index] then return end
    local size = GC.Config:Get("auraOverlay.iconSize") or 38
    local row = { parent = parent, glow = CreateGlow(parent) }
    row.icon = GC.UI:CreateCooldownIcon(parent, size)
    row.icon:SetPoint("CENTER", parent.portrait, "CENTER", 0, 0)
    row.icon:SetFrameLevel(parent:GetFrameLevel() + 30)
    row.icon.count:SetText("")
    self.rows[index] = row
end

function AuraOverlay:SetGlow(row, kind)
    if not kind or not GC.Config:Get("auraOverlay.enabled") then
        row.glow.animation:Stop(); row.glow:Hide(); return
    end
    local color = COLORS[kind] or COLORS.important
    for _, edge in ipairs(row.glow.edges) do edge:SetColorTexture(color[1], color[2], color[3], color[4]) end
    row.glow:Show()
    if not row.glow.animation:IsPlaying() then row.glow.animation:Play() end
end

function AuraOverlay:Consider(best, aura, harmful)
    if not aura then return best end
    local spellID = aura.spellId
    if GC.API:IsSecret(spellID) then return best end
    if spellID == nil then spellID = aura.spellID end
    if not spellID or GC.API:IsSecret(spellID) then return best end
    local category = harmful and GC.DiminishingReturns:GetCategory(spellID)
    local record = GC.Spells:Get("auras", spellID)
    local kind, priority
    if category then kind, priority = "cc", 140
    elseif GC.Config:Get("auraOverlay.immunities") and TOTAL_IMMUNITIES[spellID] then kind, priority = "total", 130
    elseif GC.Config:Get("auraOverlay.immunities") and MAGIC_IMMUNITIES[spellID] then kind, priority = "magic", 125
    elseif record then
        if record.kind == "immunity" and not GC.Config:Get("auraOverlay.immunities") then return best
        elseif record.kind == "immunity" then kind = "total"
        elseif record.kind == "defensive" then kind = "defensive"
        else kind = "important" end
        priority = record.priority or 80
    else return best end
    if GC.Config:Get("auraOverlay.onlyCC") and kind ~= "cc" then return best end
    local expiration = SafeNumber(aura.expirationTime) or 0
    local candidate = {
        aura = aura, spellID = spellID, kind = kind, priority = priority, expiration = expiration,
        instanceID = SafeNumber(aura.auraInstanceID) or 0,
    }
    if not best or priority > best.priority then return candidate end
    if priority == best.priority then
        local sortPath = kind == "cc" and "auraOverlay.ccSort"
            or kind == "important" and "auraOverlay.importantSort"
            or "auraOverlay.defensiveSort"
        local mode = GC.Config:Get(sortPath) or "LAST_ADDED"
        if mode == "LAST_ENDING" and expiration > best.expiration then return candidate end
        if mode == "FIRST_ENDING" and expiration > 0
            and (best.expiration <= 0 or expiration < best.expiration) then return candidate end
        if mode == "LAST_ADDED" and candidate.instanceID > best.instanceID then return candidate end
    end
    return best
end

function AuraOverlay:Render(index, entry)
    local row = self.rows[index]
    if not row then return end
    if not entry or not GC.Config:Get("auraOverlay.enabled") then
        GC.UI:ClearCooldown(row.icon.cooldown)
        row.icon:Hide()
        self:SetGlow(row)
        return
    end
    self:SetGlow(row, entry.glow)
    if not GC.Config:Get("auraOverlay.classIconAuras") then
        GC.UI:ClearCooldown(row.icon.cooldown)
        row.icon:Hide()
        return
    end
    row.icon.texture:SetTexture(entry.texture or 134400)
    local count = entry.count or 0
    row.icon.count:SetText(count > 1 and count or "")
    if entry.startTime and entry.duration and entry.duration > 0 then
        GC.UI:SetCooldown(row.icon, entry.startTime, entry.duration, entry.showTimer == true)
    else
        GC.UI:ClearCooldown(row.icon.cooldown)
    end
    GC.UI:SetIconBorder(row.icon, COLORS[entry.kind] or COLORS.important)
    row.icon:Show()
end

function AuraOverlay:GetLockoutEntry(index)
    -- "Only crowd control" suppresses every non-crowd-control class-icon entry,
    -- including the interrupt lockout.
    if GC.Config:Get("auraOverlay.onlyCC") then return nil end
    local module = GC:GetModule("InterruptLockout")
    if not module or not module.enabled or not module.GetActive then return nil end
    local state = module:GetActive(index)
    if not state then return nil end
    return {
        kind = "lockout", priority = LOCKOUT_PRIORITY, texture = state.texture,
        startTime = state.startTime, duration = state.duration, showTimer = true,
    }
end

function AuraOverlay:RenderLockout(index)
    self:Render(index, self:GetLockoutEntry(index))
end

function AuraOverlay:Refresh(index)
    if self.preview then return end
    local row, slot = self.rows[index], GC.ArenaState:Get(index)
    if not row or not slot or not slot.exists or slot.prep then
        self:Render(index, nil)
        return
    end
    local best
    GC.API:ForEachAura(slot.unit, "HARMFUL", function(aura) best = self:Consider(best, aura, true) end)
    if not GC.Config:Get("auraOverlay.onlyCC") then
        GC.API:ForEachAura(slot.unit, "HELPFUL", function(aura) best = self:Consider(best, aura, false) end)
    end

    local lockout = self:GetLockoutEntry(index)
    if lockout and (not best or best.priority < lockout.priority) then
        self:Render(index, lockout)
        return
    end
    if not best then self:Render(index, nil); return end

    local aura = best.aura
    local duration, expiration = SafeNumber(aura.duration), SafeNumber(aura.expirationTime)
    local showHighlight = best.kind ~= "cc" or GC.Config:Get("auraOverlay.bigDebuffs")
    self:Render(index, {
        kind = best.kind,
        glow = showHighlight and best.kind or nil,
        texture = (not GC.API:IsSecret(aura.icon) and aura.icon) or select(2, GC.API:GetSpellInfo(best.spellID)),
        count = SafeNumber(aura.applications) or 0,
        startTime = (duration and expiration and duration > 0) and (expiration - duration) or nil,
        duration = duration,
    })
end

function AuraOverlay:RefreshAll()
    for index = 1, GC.ArenaState.maxSlots do self:Refresh(index) end
end

function AuraOverlay:OnUnitAura(_, unit)
    local slot = GC.ArenaState:GetByUnit(unit)
    if slot then self:Refresh(slot.index) end
end

function AuraOverlay:OnSlotUpdated(_, slot) if slot then self:Refresh(slot.index) end end
function AuraOverlay:OnSlotCleared(_, slot) if slot then self:Refresh(slot.index) end end

function AuraOverlay:OnConfigChanged(_, path)
    if type(path) ~= "string" or not path:match("^auraOverlay%.") then return end
    local size = GC.Config:Get("auraOverlay.iconSize") or 38
    for _, row in pairs(self.rows) do row.icon:SetSize(size, size) end
    if self.preview then self:Preview(self.previewIndex or 2) else self:RefreshAll() end
end

function AuraOverlay:Preview(index)
    self.preview = true
    self.previewIndex = index
    local row = self.rows[index]
    if not row then return end
    local modeValue = { BLIZZARD = 0, LAST_ADDED = 1, LAST_ENDING = 2, FIRST_ENDING = 3 }
    local cc = modeValue[GC.Config:Get("auraOverlay.ccSort")] or 0
    local defensive = modeValue[GC.Config:Get("auraOverlay.defensiveSort")] or 0
    local important = modeValue[GC.Config:Get("auraOverlay.importantSort")] or 0
    local samples, kind
    if GC.Config:Get("auraOverlay.onlyCC") then
        samples, kind = { 118, 853, 8122, 33786 }, "cc"
    elseif GC.Config:Get("auraOverlay.immunities") then
        samples, kind = { 642, 45438, 31224, 1022 }, "total"
    else
        samples, kind = { 33206, 871, 5277, 31884 }, "defensive"
    end
    local spellID = samples[((cc + defensive * 2 + important * 3) % #samples) + 1]
    self:Render(index, {
        kind = kind,
        glow = (kind ~= "cc" or GC.Config:Get("auraOverlay.bigDebuffs")) and kind or nil,
        texture = select(2, GC.API:GetSpellInfo(spellID)) or 136071,
        startTime = GetTime(), duration = 8,
    })
end

function AuraOverlay:EndPreview()
    self.preview = false
    self:RefreshAll()
end

function AuraOverlay:OnInitialize()
    local frames = GC:GetModule("ArenaFrames").frames
    for index = 1, GC.ArenaState.maxSlots do self:Create(index, frames[index]) end
end

function AuraOverlay:OnEnable()
    GC.Events:Register("UNIT_AURA", self, self.OnUnitAura)
    GC.Events:Register("GLADIUSRELOADED_ARENA_SLOT_UPDATED", self, self.OnSlotUpdated)
    GC.Events:Register("GLADIUSRELOADED_ARENA_SLOT_CLEARED", self, self.OnSlotCleared)
    GC.Events:Register("GLADIUSRELOADED_CONFIG_CHANGED", self, self.OnConfigChanged)
    self:RefreshAll()
end

function AuraOverlay:OnDisable()
    GC.Events:UnregisterOwner(self)
    self.preview = false
    for _, row in pairs(self.rows) do row.icon:Hide(); self:SetGlow(row) end
end
