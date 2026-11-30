local _, GC = ...

local ArenaState = { slots = {}, maxSlots = 5, active = false, preparing = false }
GC.ArenaState = ArenaState

local function ReadBoolean(value, fallback)
    if value == nil or GC.API:IsSecret(value) then return fallback end
    return value and true or false
end

local function NewSlot(index)
    return {
        index = index,
        unit = "arena" .. index,
        petUnit = "arenapet" .. index,
        exists = false,
        guid = nil,
        name = nil,
        classFile = nil,
        classID = nil,
        raceFile = nil,
        raceID = nil,
        spec = nil,
        role = nil,
        dead = false,
        connected = true,
        prep = false,
        visibility = "cleared",
    }
end

for index = 1, ArenaState.maxSlots do ArenaState.slots[index] = NewSlot(index) end

function ArenaState:Get(index)
    return self.slots[index]
end

function ArenaState:GetByUnit(unit)
    local index = type(unit) == "string" and tonumber(unit:match("^arena(%d+)$"))
    return index and self.slots[index] or nil
end

function ArenaState:GetByGUID(guid)
    if not guid or GC.API:IsSecret(guid) then return nil end
    for index = 1, self.maxSlots do
        if self.slots[index].guid == guid then return self.slots[index] end
    end
    return nil
end

function ArenaState:ClearSlot(index)
    local slot = self.slots[index]
    if self.seenRetry and self.seenRetry[index] then
        GC.Events:CancelTimer(self.seenRetry[index])
        self.seenRetry[index] = nil
    end
    slot.exists, slot.prep, slot.visibility = false, false, "cleared"
    slot.guid, slot.name, slot.classFile, slot.classID = nil, nil, nil, nil
    slot.knownClassFile = nil
    slot.raceFile, slot.raceID, slot.spec, slot.role = nil, nil, nil, nil
    slot.secretSpec = nil
    slot.dead, slot.connected = false, true
    GC.Events:Fire("GLADIUSRELOADED_ARENA_SLOT_CLEARED", slot)
    return slot
end

function ArenaState:RefreshIdentity(index)
    local slot = self.slots[index]
    local unit = slot.unit
    local exists = ReadBoolean(UnitExists(unit), false)
    if not exists then
        if self.preparing then return self:RefreshPrepSlot(index) end
        -- Keep an already known opponent as an unseen player while Blizzard
        -- temporarily removes arenaX during stealth or Vanish. Only an explicit
        -- "cleared" update or leaving the arena may delete it.
        if self.active and slot.exists and slot.visibility ~= "cleared" then
            local reason = slot.visibility
            if reason ~= "destroyed" and reason ~= "seen-pending" then reason = "unseen" end
            slot.prep, slot.visibility = false, reason
            GC.Events:Fire("GLADIUSRELOADED_ARENA_SLOT_UPDATED", slot, reason)
            return slot
        end
        return self:ClearSlot(index)
    end

    slot.exists, slot.prep, slot.visibility = true, false, "seen"
    slot.guid = UnitGUID(unit)
    if GC.API:IsSecret(slot.guid) then slot.guid = nil end
    slot.name = UnitName(unit)
    if GC.API:IsSecret(slot.name) then slot.name = nil end
    local _, classFile, classID = UnitClass(unit)
    if GC.API:IsSecret(classFile) then classFile = nil end
    if GC.API:IsSecret(classID) then classID = nil end
    slot.classFile, slot.classID = classFile, classID
    local _, raceFile, raceID = UnitRace(unit)
    if GC.API:IsSecret(raceFile) then raceFile = nil end
    if GC.API:IsSecret(raceID) then raceID = nil end
    slot.raceFile, slot.raceID = raceFile, raceID
    slot.spec = GC.API:GetArenaSpec(index)
    slot.role = slot.spec and slot.spec.role or nil
    -- The spec exists but the client keeps its value from us. Nothing here can
    -- read it; the arena frames ask the client to draw it instead.
    slot.secretSpec = (slot.spec == nil and GC.API:IsArenaSpecHidden(index)) or nil
    -- UnitClass answers with a secret for arena opponents on Midnight, which is
    -- why the bars were grey: with no class token there is no class colour. The
    -- class is asked for from every source the client does answer, and once one
    -- of them has answered it is kept for the rest of the match -- an opponent
    -- does not change class mid-arena, but the sources go quiet again.
    if not slot.classFile and slot.spec then slot.classFile = slot.spec.classFile end
    if not slot.classFile and slot.guid then slot.classFile = GC.API:GetClassFromGUID(slot.guid) end
    slot.classFile = slot.classFile or slot.knownClassFile
    slot.knownClassFile = slot.classFile or slot.knownClassFile
    slot.dead = ReadBoolean(UnitIsDeadOrGhost(unit), false) and not GC.API:IsUnitFeignDeath(unit)
    slot.connected = ReadBoolean(UnitIsConnected(unit), true)
    GC.Events:Fire("GLADIUSRELOADED_ARENA_SLOT_UPDATED", slot, "identity")
    return slot
end

function ArenaState:GetPrepOpponentCount()
    local count
    if GetNumArenaOpponentSpecs then count = GetNumArenaOpponentSpecs() end
    if GC.API:IsSecret(count) then count = nil end
    count = tonumber(count) or 0
    if count <= 0 and GetNumGroupMembers then
        local groupSize = GetNumGroupMembers()
        if not GC.API:IsSecret(groupSize) then count = tonumber(groupSize) or 0 end
    end
    if count <= 0 then count = 3 end
    return math.max(1, math.min(self.maxSlots, count))
end

-- How many opponent rows belong on screen. The announced number of specs is the
-- first answer (it is known in the preparation room, before any unit exists);
-- without it the highest slot that is known or whose unit exists counts. This is
-- what decides whether a row is drawn in an arena, not whether the unit can be
-- seen right now: an opponent in stealth is still part of the match.
function ArenaState:GetOpponentCount()
    local count = 0
    if GetNumArenaOpponentSpecs then
        local ok, specs = pcall(GetNumArenaOpponentSpecs)
        if ok and not GC.API:IsSecret(specs) then count = tonumber(specs) or 0 end
    end
    if count <= 0 then
        for index = 1, self.maxSlots do
            if self.slots[index].exists or ReadBoolean(UnitExists("arena" .. index), false) then count = index end
        end
    end
    return math.max(0, math.min(self.maxSlots, count))
end

-- Asked for every health update, so the answer is cached for half a second: the
-- state can change without any event this addon listens to, and a flag that is
-- only ever set by events would leave the bars full for the whole match if one
-- of them was missed.
function ArenaState:AreGatesClosed()
    if not self.active then return false end
    -- Nobody fights behind closed gates: being in combat, or the client saying
    -- the match is engaged, settles it whatever else is reported.
    if InCombatLockdown() or GC.API:IsArenaMatchEngaged() == true then
        self.gatesClosed = false
        return false
    end
    local now = GetTime()
    if not self.gatesCheckedAt or now - self.gatesCheckedAt > 0.5 then
        self.gatesCheckedAt = now
        self.gatesClosed = GC.API:IsArenaPreparationActive() and true or false
    end
    return self.gatesClosed
end

function ArenaState:RefreshPrepSlot(index, opponentCount)
    local slot = self.slots[index]
    opponentCount = opponentCount or self:GetPrepOpponentCount()
    if index > opponentCount then
        return self:ClearSlot(index)
    end
    local spec = GC.API:GetArenaSpec(index)
    if not spec or not spec.id then
        -- Keep secure frames visible in the preparation room even while
        -- Blizzard has not supplied the individual specialization yet.
        slot.exists, slot.prep, slot.visibility = true, true, "prep"
        slot.guid, slot.classFile, slot.classID, slot.raceFile, slot.raceID, slot.spec, slot.role = nil, nil, nil, nil, nil, nil, nil
        slot.knownClassFile = nil
        slot.name = (ARENA or "Arena") .. " " .. index
        -- Patch 12.1.5 answers with a secret here instead of a spec. The row is
        -- kept and marked; the arena frames let the client write the spec icon
        -- and name into it, which is the only way they can be shown.
        slot.secretSpec = GC.API:IsArenaSpecHidden(index) or nil
        slot.dead, slot.connected = false, true
        GC.Events:Fire("GLADIUSRELOADED_ARENA_SLOT_UPDATED", slot, "prep-placeholder")
        return slot
    end
    slot.exists, slot.prep, slot.visibility = true, true, "prep"
    slot.secretSpec = nil
    slot.guid, slot.raceFile, slot.raceID, slot.classID = nil, nil, nil, nil
    slot.spec, slot.role, slot.classFile = spec, spec.role, spec.classFile
    slot.name = spec.name or ((ARENA or "Arena") .. " " .. index)
    slot.dead, slot.connected = false, true
    GC.Events:Fire("GLADIUSRELOADED_ARENA_SLOT_UPDATED", slot, "prep")
    return slot
end

function ArenaState:RefreshPrepSlots()
    local opponentCount = self:GetPrepOpponentCount()
    for index = 1, self.maxSlots do self:RefreshPrepSlot(index, opponentCount) end
end

function ArenaState:OnPrep()
    self.active, self.preparing, self.gatesClosed = true, true, true
    if self.seenRetry then
        for index, timerID in pairs(self.seenRetry) do
            GC.Events:CancelTimer(timerID)
            self.seenRetry[index] = nil
        end
    end
    -- Fired before slot data is rebuilt so modules can discard the previous
    -- Solo Shuffle round without erasing the new preparation state afterward.
    GC.Events:Fire("GLADIUSRELOADED_ARENA_PREP_STARTED")
    self:RefreshPrepSlots()
    GC.Events:Fire("GLADIUSRELOADED_ARENA_ACTIVE_CHANGED", true, true)
    if self.prepRetryOne then GC.Events:CancelTimer(self.prepRetryOne) end
    if self.prepRetryTwo then GC.Events:CancelTimer(self.prepRetryTwo) end
    self.prepRetryOne = GC.Events:Schedule(0.10, self, function(owner)
        owner.prepRetryOne = nil
        if owner.preparing then owner:RefreshPrepSlots() end
    end)
    self.prepRetryTwo = GC.Events:Schedule(0.50, self, function(owner)
        owner.prepRetryTwo = nil
        if owner.preparing then owner:RefreshPrepSlots() end
    end)
    -- The client fills in the opponents' specializations over the first seconds,
    -- and the class colour only reaches the rows after its game setting was
    -- switched on, so two later passes catch what the early ones could not.
    if self.prepRetryThree then GC.Events:CancelTimer(self.prepRetryThree) end
    if self.prepRetryFour then GC.Events:CancelTimer(self.prepRetryFour) end
    self.prepRetryThree = GC.Events:Schedule(1.5, self, function(owner)
        owner.prepRetryThree = nil
        if owner.preparing then owner:RefreshPrepSlots() end
    end)
    self.prepRetryFour = GC.Events:Schedule(3.5, self, function(owner)
        owner.prepRetryFour = nil
        if owner.preparing then owner:RefreshPrepSlots() end
        owner:ReportMissingIdentity()
    end)
end

-- If nothing about the opponents has arrived after the first seconds, say so once
-- instead of leaving rows of question marks with no explanation.
function ArenaState:ReportMissingIdentity()
    if self.reportedMissing then return end
    for index = 1, self.maxSlots do
        local slot = self.slots[index]
        if slot.exists and not slot.spec and not slot.classFile then
            self.reportedMissing = true
            GC:Print(("The class of the opponents is still unknown (client helper %s)."):format(
                GC.API:HasSecretSpecDisplay() and "present" or "missing"))
            if GC.API:HasSecretSpecDisplay() then
                GC:Print("Info fields of opponent " .. index .. ": " .. GC.API:DescribeSpecInfoKeys(index))
            end
            GC:Print("Please report these lines together with the output of /gr specdebug.")
            return
        end
    end
end

function ArenaState:RefreshAll()
    for index = 1, self.maxSlots do self:RefreshIdentity(index) end
end

function ArenaState:OnArenaUpdate(_, unitToken, updateReason)
    local slot = self:GetByUnit(unitToken)
    if not slot then self:RefreshAll(); return end
    if GC.API:IsSecret(updateReason) then return end

    local exists = ReadBoolean(UnitExists(unitToken), false)
    if exists then self.preparing = false end
    if updateReason == "cleared" then
        self:ClearSlot(slot.index)
    elseif updateReason == "destroyed" then
        slot.exists, slot.prep, slot.dead, slot.visibility = true, false, true, "destroyed"
        GC.Events:Fire("GLADIUSRELOADED_ARENA_SLOT_UPDATED", slot, "destroyed")
    elseif updateReason == "unseen" then
        -- Preserve the last known identity while stealth temporarily removes
        -- the arena unit. Both reference addons keep the frame available.
        slot.exists, slot.prep, slot.visibility = true, false, "unseen"
        slot.name = slot.name or ((ARENA or "Arena") .. " " .. slot.index)
        GC.Events:Fire("GLADIUSRELOADED_ARENA_SLOT_UPDATED", slot, "unseen")
    elseif updateReason == "seen" then
        if not exists then
            -- The 2.5.6/modern Classic event can arrive before UnitExists flips.
            -- Keep the frame and retry once, matching ArenaCore's race fix.
            slot.exists, slot.prep, slot.dead, slot.connected, slot.visibility = true, false, false, true, "seen-pending"
            slot.name = slot.name or ((ARENA or "Arena") .. " " .. slot.index)
            GC.Events:Fire("GLADIUSRELOADED_ARENA_SLOT_UPDATED", slot, "seen-pending")
            self.seenRetry = self.seenRetry or {}
            if self.seenRetry[slot.index] then GC.Events:CancelTimer(self.seenRetry[slot.index]) end
            self.seenRetry[slot.index] = GC.Events:Schedule(0.10, self, function(owner)
                owner.seenRetry[slot.index] = nil
                if ReadBoolean(UnitExists(slot.unit), false) then owner:RefreshIdentity(slot.index) end
            end)
        else
            self:RefreshIdentity(slot.index)
        end
    else
        self:RefreshIdentity(slot.index)
    end
end

function ArenaState:OnUnitUpdate(event, unit)
    local slot = self:GetByUnit(unit)
    if not slot then return end
    if event == "UNIT_NAME_UPDATE" or event == "UNIT_CONNECTION" then self:RefreshIdentity(slot.index) end
    GC.Events:Fire("GLADIUSRELOADED_ARENA_UNIT_EVENT", slot, event)
end

function ArenaState:OnEnteringWorld()
    local inInstance, instanceType = IsInInstance()
    self.active = inInstance and instanceType == "arena"
    -- Whether the gates are still shut. The opponents' units can already exist
    -- then with no health worth showing, so the rows are drawn full until the
    -- match starts.
    self.gatesClosed = self.active and GC.API:IsArenaPreparationActive() or false
    if self.active and not InCombatLockdown() and GC.API:IsArenaPreparationActive() then
        self:OnPrep()
    else
        -- The fight is on (or over): the preparation room is behind us, so an
        -- opponent that has no unit yet is an unseen player, not a placeholder.
        if not self.active or GC.API:IsArenaMatchEngaged() == true then self.preparing = false end
        self:RefreshAll()
        GC.Events:Fire("GLADIUSRELOADED_ARENA_ACTIVE_CHANGED", self.active)
    end
    -- However the arena was entered, look once after a few seconds whether the
    -- opponents' class ever arrived.
    if self.active and not self.reportedMissing then
        if self.reportTimer then GC.Events:CancelTimer(self.reportTimer) end
        self.reportTimer = GC.Events:Schedule(5, self, function(owner)
            owner.reportTimer = nil
            owner:ReportMissingIdentity()
        end)
    end
end

function ArenaState:Initialize()
    GC.Events:Register("PLAYER_ENTERING_WORLD", self, self.OnEnteringWorld)
    GC.Events:Register("ARENA_OPPONENT_UPDATE", self, self.OnArenaUpdate)
    GC.Events:Register("ARENA_PREP_OPPONENT_SPECIALIZATIONS", self, self.OnPrep)
    if GC.API.isRetail then
        GC.Events:Register("PVP_MATCH_ACTIVE", self, self.OnEnteringWorld)
        GC.Events:Register("PVP_MATCH_STATE_CHANGED", self, self.OnEnteringWorld)
    end
    GC.Events:Register("UNIT_NAME_UPDATE", self, self.OnUnitUpdate, GC.Events.ARENA_UNITS)
    GC.Events:Register("UNIT_CONNECTION", self, self.OnUnitUpdate, GC.Events.ARENA_UNITS)
    GC.Events:Register("UNIT_HEALTH", self, self.OnUnitUpdate, GC.Events.ARENA_UNITS)
    GC.Events:Register("UNIT_MAXHEALTH", self, self.OnUnitUpdate, GC.Events.ARENA_UNITS)
    if UnitGetTotalAbsorbs then GC.Events:Register("UNIT_ABSORB_AMOUNT_CHANGED", self, self.OnUnitUpdate, GC.Events.ARENA_UNITS) end
    GC.Events:Register("UNIT_POWER_UPDATE", self, self.OnUnitUpdate, GC.Events.ARENA_UNITS)
    GC.Events:Register("UNIT_MAXPOWER", self, self.OnUnitUpdate, GC.Events.ARENA_UNITS)
    GC.Events:Register("UNIT_DISPLAYPOWER", self, self.OnUnitUpdate, GC.Events.ARENA_UNITS)
    GC.Events:Register("UNIT_FACTION", self, self.OnUnitUpdate, GC.Events.ARENA_UNITS)
    self:OnEnteringWorld()
end
