local _, GC = ...

local API = {}
GC.API = API
local unpack = unpack or table.unpack

local projectID = WOW_PROJECT_ID
local gameVersion = select(1, GetBuildInfo()) or ""
local versionMajor = tonumber(gameVersion:match("^(%d+)")) or 0
API.projectID = projectID
API.interface = select(4, GetBuildInfo())
API.isRetail = projectID == WOW_PROJECT_MAINLINE
API.isMidnight = API.isRetail and (tonumber(API.interface) or 0) >= 120000
API.isTBC = (WOW_PROJECT_BURNING_CRUSADE_CLASSIC and projectID == WOW_PROJECT_BURNING_CRUSADE_CLASSIC)
    or versionMajor == 2
API.isMists = (WOW_PROJECT_MISTS_CLASSIC and projectID == WOW_PROJECT_MISTS_CLASSIC)
    or versionMajor == 5
API.project = API.isRetail and "retail" or API.isMists and "mists" or API.isTBC and "tbc" or "unknown"

API.capabilities = {
    arenaUnits = UnitExists ~= nil,
    arenaSpec = GetArenaOpponentSpec ~= nil,
    -- Whether the combat log exists at all. Whether it is currently allowed is a
    -- separate, changing question -- see API:IsCombatLogRestricted.
    combatLog = CombatLogGetCurrentEventInfo ~= nil,
    specialization = GetSpecializationInfoByID ~= nil,
    spellInfo = C_Spell and C_Spell.GetSpellInfo or GetSpellInfo,
    spellCooldown = C_Spell and C_Spell.GetSpellCooldown or GetSpellCooldown,
    unitAuras = C_UnitAuras and C_UnitAuras.GetAuraDataByIndex or UnitAura,
    -- Patch 12.1.0 made arena aura data fully secret. The guarded reader keeps
    -- this from erroring, but every aura-driven display stays empty in a Retail
    -- arena, so the settings that configure them must say so instead of looking
    -- like they simply do not work.
    arenaAuras = not API.isMidnight,
    -- Patch 12.1.5 hides an arena opponent's class, spec and role; the client then
    -- provides UnitFrameUtil.GetArenaOpponentSpecDisplayInfo. Settings that need
    -- to test the role (healers only) cannot work where that function exists.
    arenaRoles = not (type(_G.UnitFrameUtil) == "table"
        and type(_G.UnitFrameUtil.GetArenaOpponentSpecDisplayInfo) == "function"),
    unitAbsorbs = UnitGetTotalAbsorbs ~= nil,
    secretValues = issecretvalue ~= nil,
    settings = Settings and Settings.RegisterCanvasLayoutCategory ~= nil,
    -- Midnight turned SendChatMessage into a protected deprecated shim. Addon
    -- calls raise ADDON_ACTION_BLOCKED, which pcall cannot suppress.
    chatMessages = SendChatMessage ~= nil and not API.isMidnight,
}

function API:Has(capability)
    return not not self.capabilities[capability]
end

function API:IsSecret(value)
    if not issecretvalue then return false end
    local ok, secret = pcall(issecretvalue, value)
    return ok and secret == true or false
end

function API:GetSpellInfo(spellID)
    if C_Spell and C_Spell.GetSpellInfo then
        local ok, info = pcall(C_Spell.GetSpellInfo, spellID)
        if not ok then return nil end
        if not info then return nil end
        return info.name, info.iconID, info.castTime, info.minRange, info.maxRange, info.spellID
    end
    local name, _, icon, castTime, minRange, maxRange, id = GetSpellInfo(spellID)
    return name, icon, castTime, minRange, maxRange, id
end

function API:GetSpellCooldown(spellID)
    if C_Spell and C_Spell.GetSpellCooldown then
        local ok, info = pcall(C_Spell.GetSpellCooldown, spellID)
        if not ok then return 0, 0, true, 1 end
        if not info then return 0, 0, true, 1 end
        local startTime, duration, enabled, modRate = info.startTime, info.duration, info.isEnabled, info.modRate
        if not self:IsSecret(startTime) then startTime = tonumber(startTime) or 0 end
        if not self:IsSecret(duration) then duration = tonumber(duration) or 0 end
        if not self:IsSecret(enabled) then enabled = enabled ~= false end
        if not self:IsSecret(modRate) then modRate = tonumber(modRate) or 1 end
        return startTime, duration, enabled, modRate
    end
    return GetSpellCooldown(spellID)
end

function API:GetArenaSpec(index)
    if not GetArenaOpponentSpec then return nil end
    local specID = GetArenaOpponentSpec(index)
    if self:IsSecret(specID) then return nil end
    specID = tonumber(specID)
    if not specID or specID <= 0 then return nil end
    if GetSpecializationInfoByID then
        local id, name, description, icon, role, classFile = GetSpecializationInfoByID(specID)
        if self:IsSecret(id) then id = specID end
        if self:IsSecret(name) then name = nil end
        if self:IsSecret(description) then description = nil end
        if self:IsSecret(icon) then icon = nil end
        if self:IsSecret(role) then role = nil end
        if self:IsSecret(classFile) then classFile = nil end
        return { id = id, name = name, description = description, icon = icon, role = role, classFile = classFile }
    end
    return { id = specID }
end

-- Since patch 12.1.5 GetArenaOpponentSpec answers with a secret. A secret cannot
-- be compared, looked up in a table or turned into a class, so the spec reader
-- above has nothing to return and an opponent's spec, class and role are all
-- "unknown" -- which is why the preparation room showed only question marks.
--
-- The client keeps the values from Lua but hands them out as secrets through
-- UnitFrameUtil.GetArenaOpponentSpecDisplayInfo (specIcon, specName and the
-- class colour as barColorR/G/B). A secret may be given to a widget setter --
-- SetTexture, SetText, SetStatusBarColor -- and to nothing else: no
-- arithmetic, no comparison, not even against nil. The role has no such value;
-- UpdateArenaOpponentSpecDisplay draws it into a texture from a role -> texture
-- table instead.
local PVP_CLASS_COLOR_CVAR = "pvpFramesDisplayClassColor"
local ICON_EXACT = { "specIcon", "specIconID", "specIconFileID", "specTexture", "icon", "iconID", "texture" }
local NAME_EXACT = { "specName", "specializationName", "name" }

local function SpecDisplayUtil()
    local util = _G.UnitFrameUtil
    if type(util) ~= "table" then return nil end
    return util
end

-- The client has the secret-safe display functions (12.1.5 and later).
function API:HasSecretSpecDisplay()
    local util = SpecDisplayUtil()
    return util ~= nil and type(util.GetArenaOpponentSpecDisplayInfo) == "function"
end

function API:HasRoleDisplay()
    local util = SpecDisplayUtil()
    return util ~= nil and type(util.UpdateArenaOpponentSpecDisplay) == "function"
end

-- True when the client answers with a secret for this opponent.
function API:IsArenaSpecSecret(index)
    if not GetArenaOpponentSpec then return false end
    local ok, specID = pcall(GetArenaOpponentSpec, index)
    return ok and self:IsSecret(specID) or false
end

-- An opponent's spec exists but cannot be read: the client announced it for
-- this slot and answers with a secret. Callers only ask after their own
-- reading found no spec.
function API:IsArenaSpecHidden(index)
    if not self:HasSecretSpecDisplay() then return false end
    if GetNumArenaOpponentSpecs then
        local ok, count = pcall(GetNumArenaOpponentSpecs)
        if ok and not self:IsSecret(count) and type(count) == "number" and count > 0 and index > count then
            return false
        end
    end
    -- The client's own helper having something to show for this opponent is proof
    -- enough that a specialization exists and is only kept from us. Requiring the
    -- spec query to answer with a secret as well made the whole display depend on
    -- how exactly the client phrases "hidden" -- a plain nil or 0 in the first
    -- moments of the preparation room left every row on question marks.
    local info = self:GetArenaSpecInfo(index)
    if info and (type(self:FindInfoField(info, ICON_EXACT, { "icon" }, { "role", "border", "class" })) ~= "nil"
        or type(self:FindInfoField(info, NAME_EXACT, { "spec", "name" }, { "icon", "role" })) ~= "nil") then
        return true
    end
    return self:IsArenaSpecSecret(index)
end

-- The helpers' own failures are kept, not thrown: a display problem must never
-- become an error stream, but it must not be invisible either (/gr specdebug).
function API:RememberSpecDisplayError(where, err)
    self.specDisplayError = where .. ": " .. tostring(err)
end

function API:GetArenaSpecInfo(index)
    local util = SpecDisplayUtil()
    if not util or type(util.GetArenaOpponentSpecDisplayInfo) ~= "function" then return nil end
    local ok, info = pcall(util.GetArenaOpponentSpecDisplayInfo, index)
    if not ok then self:RememberSpecDisplayError("GetArenaOpponentSpecDisplayInfo", info); return nil end
    if type(info) ~= "table" or self:IsSecret(info) then return nil end
    return info
end

-- The info table is read by what a field means, not by one spelled-out key. The
-- names were taken from another addon's source, and a client that spells one of
-- them differently (specIconID, specializationName, ...) left every row empty with
-- no error at all. A field is looked up by its exact name first, then by the
-- first key that contains all of the given parts and none of the excluded ones.
-- Only the keys are examined; a value, which may be secret, is never inspected.
function API:FindInfoField(info, exact, parts, excluded)
    for index = 1, #exact do
        local value = info[exact[index]]
        if type(value) ~= "nil" then return value, exact[index] end
    end
    for key, value in pairs(info) do
        if type(key) == "string" and type(value) ~= "nil" then
            local lower, hit = key:lower(), true
            for index = 1, #parts do
                if not lower:find(parts[index], 1, true) then hit = false; break end
            end
            if hit and excluded then
                for index = 1, #excluded do
                    if lower:find(excluded[index], 1, true) then hit = false; break end
                end
            end
            if hit then return value, key end
        end
    end
    return nil
end

-- Writes the opponent's specialization icon into a texture.
function API:DisplayArenaSpecIcon(texture, index)
    if not texture then return false end
    local info = self:GetArenaSpecInfo(index)
    if not info then return false end
    local value = self:FindInfoField(info, ICON_EXACT, { "icon" }, { "role", "border", "class" })
    if type(value) == "nil" then value = self:FindInfoField(info, {}, { "texture" }, { "role", "border", "bar" }) end
    if type(value) == "nil" then return false end
    local ok, err = pcall(texture.SetTexture, texture, value)
    if not ok then self:RememberSpecDisplayError("SetTexture(specIcon)", err); return false end
    return true
end

-- Writes the opponent's specialization name into a font string.
function API:DisplayArenaSpecName(fontString, index)
    if not fontString then return false end
    local info = self:GetArenaSpecInfo(index)
    if not info then return false end
    local value = self:FindInfoField(info, NAME_EXACT, { "spec", "name" }, { "icon", "role" })
    if type(value) == "nil" then value = self:FindInfoField(info, {}, { "name" }, { "icon", "role", "class" }) end
    if type(value) == "nil" then return false end
    local ok, err = pcall(fontString.SetText, fontString, value)
    if not ok then self:RememberSpecDisplayError("SetText(specName)", err); return false end
    return true
end

-- The key names of the info table with the type of each value, for the one chat
-- line that asks for them when nothing could be shown.
function API:DescribeSpecInfoKeys(index)
    local info = self:GetArenaSpecInfo(index)
    if not info then return "no info table" end
    local parts = {}
    for key, value in pairs(info) do parts[#parts + 1] = tostring(key) .. "=" .. type(value) end
    table.sort(parts)
    return #parts > 0 and table.concat(parts, ", ") or "empty table"
end

-- Draws a role icon into a texture from a role -> texture table. A role that is
-- not in the table, or maps to an empty string, shows nothing.
function API:DisplayArenaRoleIcon(texture, index, textureMap)
    local util = SpecDisplayUtil()
    if not texture or not util or type(util.UpdateArenaOpponentSpecDisplay) ~= "function" then return false end
    local ok, err = pcall(util.UpdateArenaOpponentSpecDisplay, { roleIcon = texture }, index, textureMap)
    if not ok then self:RememberSpecDisplayError("UpdateArenaOpponentSpecDisplay", err); return false end
    return true
end

-- nil when the game setting is unreadable. The client hands out the class colour
-- of arena opponents only while this is on and reports red otherwise, so a red
-- bar must never be trusted without checking it first.
function API:GetClassColorCVar()
    local reader = C_CVar and C_CVar.GetCVar or GetCVar
    if not reader then return nil end
    local ok, value = pcall(reader, PVP_CLASS_COLOR_CVAR)
    if not ok or self:IsSecret(value) or type(value) == "nil" then return nil end
    return tostring(value) == "1"
end

-- The opponent's class colour as three values that may be secret. They are only
-- ever passed on to widget setters.
function API:GetArenaSpecTint(index)
    if self:GetClassColorCVar() ~= true then return nil end
    local info = self:GetArenaSpecInfo(index)
    if not info then return nil end
    local red, green, blue = info.barColorR, info.barColorG, info.barColorB
    if type(red) == "nil" or type(green) == "nil" or type(blue) == "nil" then
        -- The same colour as one table, should the client hand it out that way.
        local color = info.barColor or info.classColor
        if type(color) == "table" and not self:IsSecret(color) then
            red, green, blue = color.r or color[1], color.g or color[2], color.b or color[3]
        end
    end
    if type(red) == "nil" or type(green) == "nil" or type(blue) == "nil" then return nil end
    return red, green, blue
end

function API:EnableClassColorCVar()
    if self:GetClassColorCVar() ~= false then return false end
    local writer = C_CVar and C_CVar.SetCVar or SetCVar
    if not writer then return false end
    return (pcall(writer, PVP_CLASS_COLOR_CVAR, "1")) and true or false
end

-- The state of the match as the client reports it, or nil where it does not say
-- (not Retail, no answer, or an answer that is secret).
function API:GetMatchState()
    if self.isRetail and C_PvP and C_PvP.GetActiveMatchState and Enum and Enum.PvPMatchState then
        local ok, state = pcall(C_PvP.GetActiveMatchState)
        if ok and state ~= nil and not self:IsSecret(state) then return state end
    end
    return nil
end

-- True while the fight is on, false while it is not (waiting, countdown, over),
-- nil where the client does not say.
function API:IsArenaMatchEngaged()
    local state = self:GetMatchState()
    if state == nil then return nil end
    return state == Enum.PvPMatchState.Engaged
end

function API:IsArenaPreparationActive()
    -- Current Retail uses match state because the legacy preparation event is
    -- no longer the only reliable arena lifecycle signal. Only the states before
    -- the fight count as preparation: once a match is over (or between two rounds
    -- of a Solo Shuffle) the bars must show what the opponents have left, not
    -- start over as full bars.
    local state = self:GetMatchState()
    if state ~= nil then
        local states = Enum.PvPMatchState
        if state == states.Engaged then return false end
        if states.PostRound ~= nil and state == states.PostRound then return false end
        if states.Complete ~= nil and state == states.Complete then return false end
        return true
    end
    if C_UnitAuras and C_UnitAuras.GetPlayerAuraBySpellID then
        local ok, aura = pcall(C_UnitAuras.GetPlayerAuraBySpellID, 32727)
        return ok and not self:IsSecret(aura) and aura ~= nil
    end
    if AuraUtil then
        local finder = AuraUtil.FindAuraBySpellID or AuraUtil.FindAuraBySpellId
        if finder then return finder(32727, "player") ~= nil end
    end
    if not UnitAura then return false end
    for index = 1, 40 do
        local name, _, _, _, _, _, _, _, _, spellID = UnitAura("player", index, "HELPFUL")
        if not name then break end
        if not self:IsSecret(spellID) and spellID == 32727 then return true end
    end
    return false
end

function API:GetUnitAura(unit, index, filter)
    if C_UnitAuras and C_UnitAuras.GetAuraDataByIndex then
        local ok, aura = pcall(C_UnitAuras.GetAuraDataByIndex, unit, index, filter)
        if not ok or self:IsSecret(aura) or aura == nil then return nil end
        return aura
    end
    -- Retail removed the global aura accessor; only clients that still ship it
    -- may use this fallback.
    if not UnitAura then return nil end
    local name, icon, count, dispelType, duration, expirationTime, source, stealable,
        nameplateShowPersonal, spellID, canApplyAura, isBossAura, castByPlayer,
        nameplateShowAll, timeMod = UnitAura(unit, index, filter)
    if not name then return nil end
    return {
        name = name, icon = icon, applications = count, dispelName = dispelType,
        duration = duration, expirationTime = expirationTime, sourceUnit = source,
        isStealable = stealable, spellId = spellID, canApplyAura = canApplyAura,
        isBossAura = isBossAura, isFromPlayerOrPlayerPet = castByPlayer,
        nameplateShowAll = nameplateShowAll, timeMod = timeMod,
    }
end

function API:ForEachAura(unit, filter, callback, maxAuras)
    maxAuras = maxAuras or 40
    for index = 1, maxAuras do
        local aura = self:GetUnitAura(unit, index, filter)
        if not aura then break end
        if callback(aura) == false then break end
    end
end

function API:IsUnitFeignDeath(unit)
    if UnitIsFeignDeath then
        local ok, result = pcall(UnitIsFeignDeath, unit)
        if not ok then result = nil end
        if not self:IsSecret(result) and result == true then return true end
    end
    local found = false
    self:ForEachAura(unit, "HELPFUL", function(aura)
        local spellID = aura.spellId or aura.spellID
        if not self:IsSecret(spellID) and spellID == 5384 then
            found = true
            return false
        end
    end)
    return found
end

function API:CanInspectCombatValue(value)
    return not self:IsSecret(value)
end

function API:GetUnitAbsorbs(unit)
    if not UnitGetTotalAbsorbs then return 0 end
    local ok, amount = pcall(UnitGetTotalAbsorbs, unit)
    if not ok then return 0 end
    if self:IsSecret(amount) then return amount end
    return tonumber(amount) or 0
end

function API:GetUnitCast(unit)
    local castValues = { pcall(UnitCastingInfo, unit) }
    local castOK = table.remove(castValues, 1)
    local name, text, texture, startMS, endMS, isTradeSkill, castID, notInterruptible, spellID
    if castOK then
        name, text, texture, startMS, endMS, isTradeSkill, castID, notInterruptible, spellID = unpack(castValues)
    end
    local channel = false
    local hasCast = self:IsSecret(name) or name ~= nil
    if not hasCast then
        local channelValues = { pcall(UnitChannelInfo, unit) }
        local channelOK = table.remove(channelValues, 1)
        if channelOK then
            name, text, texture, startMS, endMS, isTradeSkill, notInterruptible, spellID = unpack(channelValues)
        end
        castID = nil
        channel = self:IsSecret(name) or name ~= nil
    end
    if not (self:IsSecret(name) or name ~= nil) then return nil end
    return {
        name = name,
        text = text,
        icon = texture,
        startMS = startMS,
        endMS = endMS,
        tradeSkill = isTradeSkill,
        castID = castID,
        notInterruptible = notInterruptible,
        spellID = spellID,
        channel = channel,
    }
end

-- Combat log access is a state, not a client property. Treating it as "Midnight
-- has none" switched the dispel tracker and the interrupt lockout off for the
-- whole session, everywhere, including content where the client would have
-- answered. The game exposes the question directly; where that query does not
-- exist yet, the restriction that matters for arena frames is the PvP one.
function API:IsCombatLogRestricted()
    if C_CombatLog and C_CombatLog.IsCombatLogRestricted then
        local ok, restricted = pcall(C_CombatLog.IsCombatLogRestricted)
        if ok and not self:IsSecret(restricted) and restricted ~= nil then
            return restricted and true or false
        end
    end
    if C_RestrictedActions and C_RestrictedActions.IsAddOnRestrictionActive
        and Enum and Enum.AddOnRestrictionType then
        local ok, active = pcall(C_RestrictedActions.IsAddOnRestrictionActive,
            Enum.AddOnRestrictionType.PvPMatch)
        if ok and not self:IsSecret(active) and active then return true end
    end
    return false
end

-- Blizzard's own arena frames can be switched off (game setting
-- showArenaEnemyFrames = 0). The tray with the diminishing returns and the
-- crowd-control remover (the trinket) are parts of those frames and stop
-- updating while the frame is hidden, so nothing could be mirrored from them.
-- The way sArena handles it: hang the part under one of our own rows, which is
-- shown for the length of a match, and make it invisible so that Blizzard's
-- copy is not drawn next to ours. Only out of combat, only the part itself,
-- never the arena frame it came from.
API.claimedParts = setmetatable({}, { __mode = "k" })
API.claimedOrigin = setmetatable({}, { __mode = "k" })

function API:ClaimBlizzardPart(part, owner)
    if type(part) ~= "table" or self:IsSecret(part) or type(owner) ~= "table" then return false end
    if self.claimedParts[part] == owner then return true end
    if InCombatLockdown() then return false end
    local ok = pcall(function()
        if not self.claimedOrigin[part] then self.claimedOrigin[part] = part:GetParent() end
        part:SetParent(owner)
        part:SetAlpha(0)
        if part.EnableMouse then part:EnableMouse(false) end
    end)
    if ok then self.claimedParts[part] = owner end
    return ok and true or false
end

function API:ReleaseBlizzardPart(part)
    if type(part) ~= "table" or not self.claimedParts[part] or InCombatLockdown() then return false end
    local origin = self.claimedOrigin[part]
    local ok = pcall(function()
        if origin then part:SetParent(origin) end
        part:SetAlpha(1)
    end)
    if ok then self.claimedParts[part] = nil end
    return ok and true or false
end

-- The length of the cast or channel as a duration object. In a restricted match
-- the start and end times are secret and cannot drive a bar from Lua, but this
-- object can be handed to a status bar, which then fills itself. nil when the
-- client has no such object or the unit is not casting.
function API:GetUnitCastDuration(unit, channel)
    local getter = channel and UnitChannelDuration or UnitCastingDuration
    if type(getter) ~= "function" then return nil end
    local ok, duration = pcall(getter, unit)
    if not ok or type(duration) == "nil" then return nil end
    return duration
end

function API:GetClassFromGUID(guid)
    if type(guid) ~= "string" or not GetPlayerInfoByGUID then return nil end
    local ok, _, classFile = pcall(GetPlayerInfoByGUID, guid)
    if not ok or self:IsSecret(classFile) or type(classFile) ~= "string" then return nil end
    return classFile
end

-- Range for an arena opponent cannot come from UnitInRange. The client answers
-- that call only for party and raid members and reports "not checked" for
-- everyone else, so the answer was always nil and no row was ever dimmed. A
-- harmful spell the player actually knows does get answered.
--
-- The table is a list of candidates, not a source of truth. A spell that is
-- unknown, wrong for this client or wrong for the current specialization simply
-- returns nil, the next candidate is tried, and a wrong entry costs nothing.
-- The first one that answers is remembered until it stops answering.
local RANGE_CANDIDATES = {
    DEATHKNIGHT = { 49576, 47541 },
    DEMONHUNTER = { 185123, 183752 },
    DRUID       = { 5176, 8921, 339 },
    EVOKER      = { 361469, 362969 },
    HUNTER      = { 75, 185358, 3044 },
    MAGE        = { 133, 116, 118 },
    MONK        = { 117952, 115546 },
    PALADIN     = { 20271, 62124 },
    PRIEST      = { 585, 589, 8092 },
    ROGUE       = { 185565, 26679, 2094 },
    SHAMAN      = { 188196, 403, 51505 },
    WARLOCK     = { 686, 172, 348 },
    WARRIOR     = { 57755, 2764, 100 },
}

function API:SpellInRange(spellID, unit)
    if C_Spell and C_Spell.IsSpellInRange then
        local ok, result = pcall(C_Spell.IsSpellInRange, spellID, unit)
        if not ok or result == nil or self:IsSecret(result) then return nil end
        return result and true or false
    end
    if not IsSpellInRange then return nil end
    local name = self:GetSpellInfo(spellID)
    if not name then return nil end
    local ok, result = pcall(IsSpellInRange, name, unit)
    if not ok or result == nil or self:IsSecret(result) then return nil end
    return (result == 1 or result == true) and true or false
end

function API:IsUnitInRange(unit)
    local existsOK, exists = pcall(UnitExists, unit)
    if not existsOK then return nil end
    if self:IsSecret(exists) or not exists then return nil end

    if self.rangeSpell then
        local result = self:SpellInRange(self.rangeSpell, unit)
        if result ~= nil then return result end
        self.rangeSpell = nil
    end

    local _, playerClass = UnitClass("player")
    local candidates = type(playerClass) == "string" and RANGE_CANDIDATES[playerClass] or nil
    if candidates then
        for index = 1, #candidates do
            local result = self:SpellInRange(candidates[index], unit)
            if result ~= nil then
                self.rangeSpell = candidates[index]
                return result
            end
        end
    end

    -- Last resort: inspect distance. It is a protected function while in combat
    -- on every supported client, and a protected call is not an error pcall can
    -- catch -- the client reports ADDON_ACTION_BLOCKED against the addon either
    -- way. So it is only asked out of combat, which in practice means the
    -- preparation room; during a fight the row is left undimmed rather than
    -- dimmed on a guess.
    if CheckInteractDistance and not InCombatLockdown() then
        local ok, result = pcall(CheckInteractDistance, unit, 1)
        if not ok then result = nil end
        if not self:IsSecret(result) and result ~= nil then return result and true or false end
    end
    return nil
end

function API:IsSameUnit(leftUnit, rightUnit)
    local comparator = self.isRetail and UnitIsProbablyUnit or UnitIsUnit
    comparator = comparator or UnitIsUnit
    if not comparator then return false end
    local ok, result = pcall(comparator, leftUnit, rightUnit)
    if not ok then return false end
    if self:IsSecret(result) then return false end
    return result == true
end

local function IsAddonLoaded(folder)
    if C_AddOns and C_AddOns.IsAddOnLoaded then return C_AddOns.IsAddOnLoaded(folder) end
    return IsAddOnLoaded and IsAddOnLoaded(folder)
end

function API:GetPartyFrame(index)
    if IsAddonLoaded("DandersFrames") then
        local frame = _G["DandersArenaHeaderUnitButton" .. index] or _G["DandersPartyHeaderUnitButton" .. index]
        if frame then return frame end
    end
    if IsAddonLoaded("ElvUI") then
        local frame = _G["ElvUF_PartyGroup1UnitButton" .. index]
        if frame then return frame end
    end
    if IsAddonLoaded("Cell") then
        local frame = _G["CellPartyFrameHeaderUnitButton" .. index]
        if frame then return frame end
    end
    if IsAddonLoaded("Grid2") then
        for headerIndex = 1, 8 do
            local header = _G["Grid2LayoutHeader" .. headerIndex]
            local frame = _G["Grid2LayoutHeader" .. headerIndex .. "UnitButton" .. index]
            if header and header:IsShown() and frame then return frame end
        end
    end
    if IsAddonLoaded("VuhDo") then
        local frame = _G["Vd1H" .. index]
        if frame then return frame end
    end
    local compact = _G["CompactPartyFrameMember" .. index] or _G["CompactRaidFrame" .. index]
    if compact then return compact end
    return _G["PartyMemberFrame" .. index]
        or (_G.PartyFrame and _G.PartyFrame["MemberFrame" .. index])
end
