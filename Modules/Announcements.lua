local _, GC = ...

local Announcements = { throttled = {}, announcedEnemies = {}, announcedSpecs = {}, priority = 82 }
GC:RegisterModule("Announcements", Announcements, 82)

-- Drink auras differ per client, so each one carries its own list.
local DRINK_SPELLS
if GC.API.isRetail then
    DRINK_SPELLS = { [57073] = true, [118358] = true, [369162] = true, [452382] = true }
elseif GC.API.isMists then
    DRINK_SPELLS = { [57073] = true, [118358] = true, [22734] = true }
else
    DRINK_SPELLS = { [22734] = true }
end

local RES_SPELLS = {
    [2008] = true,  -- Ancestral Spirit
    [50769] = true, -- Revive
    [2006] = true,  -- Resurrection
    [7328] = true,  -- Redemption
    [50662] = true, -- Resuscitate
}

local function ClassName(classFile)
    if type(classFile) ~= "string" or GC.API:IsSecret(classFile) then return "" end
    local names = LOCALIZED_CLASS_NAMES_MALE
    return names and names[classFile] or classFile
end

-- Patch 12.1.0 made raid rank queries return secret values whenever the unit
-- identity is secret, so their result must never be branched on directly.
local function ReadableFlag(query, unit)
    if not query then return nil end
    local ok, value = pcall(query, unit)
    if not ok or GC.API:IsSecret(value) then return nil end
    return value == true
end

local function ReadableName(slot)
    local name = slot and slot.name
    if not name or GC.API:IsSecret(name) then return nil end
    return name
end

function Announcements:Send(message, throttle)
    if throttle and throttle > 0 then
        local expires = self.throttled[message]
        if expires and expires >= GetTime() then return end
        self.throttled[message] = GetTime() + throttle
    end
    local dest = GC.Config:Get("announcements.dest") or "party"
    -- Clients that protect SendChatMessage would raise ADDON_ACTION_BLOCKED
    -- instead of sending, so chat output degrades to the local frame.
    if dest == "self" or not GC.API:Has("chatMessages") then
        GC:Print(message)
        return
    end
    -- Gladius redirects announcements to instance chat in skirmishes and
    -- unrated arenas because the party channel is unavailable there.
    local skirmish = IsArenaSkirmish and IsArenaSkirmish()
    if GC.API:IsSecret(skirmish) then skirmish = false end
    local isRegistered
    if IsActiveBattlefieldArena then
        local _, registered = IsActiveBattlefieldArena()
        if not GC.API:IsSecret(registered) then isRegistered = registered end
    end
    if skirmish or isRegistered == false then dest = "instance" end
    local groupSize = GetNumGroupMembers and GetNumGroupMembers() or 0
    if GC.API:IsSecret(groupSize) then groupSize = 0 end
    -- An unreadable rank counts as "not a leader", which only downgrades a raid
    -- warning to party chat.
    if dest == "rw" and groupSize > 0
        and not ReadableFlag(UnitIsGroupLeader, "player")
        and not ReadableFlag(UnitIsGroupAssistant, "player") then
        dest = "party"
    end
    local channels = { party = "PARTY", instance = "INSTANCE_CHAT", raid = "RAID", say = "SAY", rw = "RAID_WARNING" }
    local channel = channels[dest]
    if not channel then return end
    if channel ~= "SAY" and groupSize <= 0 then return end
    pcall(SendChatMessage, message, channel)
end

function Announcements:AnnounceEnemy(slot)
    if not GC.Config:Get("announcements.enemies") then return end
    if self.announcedEnemies[slot.index] then return end
    local name = ReadableName(slot)
    if not name then return end
    self.announcedEnemies[slot.index] = true
    -- The class is not always known yet; announcing "Name - " with nothing
    -- after the dash reads like a bug.
    local class = ClassName(slot.classFile)
    self:Send(class ~= "" and ("%s - %s"):format(name, class) or name, 2)
end

function Announcements:AnnounceSpec(slot)
    if not GC.Config:Get("announcements.spec") then return end
    if self.announcedSpecs[slot.index] then return end
    local specName = slot.spec and slot.spec.name
    if not specName or GC.API:IsSecret(specName) then return end
    self.announcedSpecs[slot.index] = true
    local class = ClassName(slot.classFile)
    self:Send(("Enemy spec: %s"):format(class ~= "" and (specName .. " " .. class) or specName), 2)
end

function Announcements:OnSlotUpdated(_, slot)
    if not slot or not GC.ArenaState.active then return end
    if slot.exists and not slot.prep then self:AnnounceEnemy(slot) end
    if slot.exists and slot.spec then self:AnnounceSpec(slot) end
end

function Announcements:OnUnitEvent(_, slot, unitEvent)
    if unitEvent ~= "UNIT_HEALTH" or not slot or not slot.exists then return end
    if not GC.ArenaState.active or not GC.Config:Get("announcements.health") then return end
    local current, maximum = UnitHealth(slot.unit), UnitHealthMax(slot.unit)
    if GC.API:IsSecret(current) or GC.API:IsSecret(maximum) then return end
    current, maximum = tonumber(current), tonumber(maximum)
    if not current or not maximum or maximum <= 0 then return end
    local percent = math.floor(current / maximum * 100)
    if percent <= 0 or percent >= (GC.Config:Get("announcements.healthThreshold") or 25) then return end
    local name = ReadableName(slot)
    if not name then return end
    self:Send(("LOW HEALTH: %s (%s)"):format(name, ClassName(slot.classFile)), 10)
end

function Announcements:OnUnitAura(_, unit)
    if not GC.ArenaState.active or not GC.Config:Get("announcements.drinks") then return end
    local slot = GC.ArenaState:GetByUnit(unit)
    if not slot or not slot.exists then return end
    local drinking = false
    GC.API:ForEachAura(slot.unit, "HELPFUL", function(aura)
        local spellID = aura.spellId or aura.spellID
        if not GC.API:IsSecret(spellID) and DRINK_SPELLS[spellID] then
            drinking = true
            return false
        end
    end)
    if not drinking then return end
    local name = ReadableName(slot)
    if not name then return end
    self:Send(("DRINKING: %s (%s)"):format(name, ClassName(slot.classFile)), 2)
end

function Announcements:OnUnitSpellcastStart(_, unit, _, spellID)
    if not GC.ArenaState.active or not GC.Config:Get("announcements.resurrect") then return end
    if GC.API:IsSecret(spellID) or not RES_SPELLS[spellID] then return end
    local slot = GC.ArenaState:GetByUnit(unit)
    if not slot or not slot.exists then return end
    local name = ReadableName(slot)
    if not name then return end
    self:Send(("RESURRECTING: %s (%s)"):format(name, ClassName(slot.classFile)), 2)
end

function Announcements:Reset()
    self.throttled = {}
    self.announcedEnemies = {}
    self.announcedSpecs = {}
end

function Announcements:OnActiveChanged(_, active)
    if not active then self:Reset() end
end

function Announcements:OnEnable()
    GC.Events:Register("GLADIUSRELOADED_ARENA_SLOT_UPDATED", self, self.OnSlotUpdated)
    GC.Events:Register("GLADIUSRELOADED_ARENA_UNIT_EVENT", self, self.OnUnitEvent)
    -- Deliberately not reset on the preparation event: the client fires it
    -- repeatedly, and clearing the "already announced" marks each time made
    -- every opponent be announced over and over. Leaving the arena is the only
    -- point at which the marks may be dropped.
    GC.Events:Register("GLADIUSRELOADED_ARENA_ACTIVE_CHANGED", self, self.OnActiveChanged)
    GC.Events:Register("UNIT_AURA", self, self.OnUnitAura)
    GC.Events:Register("UNIT_SPELLCAST_START", self, self.OnUnitSpellcastStart, GC.Events.ARENA_UNITS)
end

function Announcements:OnDisable()
    GC.Events:UnregisterOwner(self)
    self:Reset()
end
