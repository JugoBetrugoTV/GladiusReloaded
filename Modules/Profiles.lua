local _, GC = ...

local Profiles = { priority = 85, prefix = "GR1", maxBackups = 10 }
GC:RegisterModule("Profiles", Profiles, 85)

local alphabet = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/"
local decodeMap = {}
for index = 1, #alphabet do decodeMap[alphabet:sub(index, index)] = index - 1 end

local function EncodeBase64(data)
    local output = {}
    for index = 1, #data, 3 do
        local a, b, c = data:byte(index, index + 2)
        b, c = b or 0, c or 0
        local value = a * 65536 + b * 256 + c
        local c1 = math.floor(value / 262144) % 64
        local c2 = math.floor(value / 4096) % 64
        local c3 = math.floor(value / 64) % 64
        local c4 = value % 64
        output[#output + 1] = alphabet:sub(c1 + 1, c1 + 1)
        output[#output + 1] = alphabet:sub(c2 + 1, c2 + 1)
        output[#output + 1] = index + 1 <= #data and alphabet:sub(c3 + 1, c3 + 1) or "="
        output[#output + 1] = index + 2 <= #data and alphabet:sub(c4 + 1, c4 + 1) or "="
    end
    return table.concat(output)
end

local function DecodeBase64(data)
    if type(data) ~= "string" or #data % 4 ~= 0 then return nil, "invalid base64 length" end
    local output = {}
    for index = 1, #data, 4 do
        local p1, p2, p3, p4 = data:sub(index, index), data:sub(index + 1, index + 1), data:sub(index + 2, index + 2), data:sub(index + 3, index + 3)
        local a, b = decodeMap[p1], decodeMap[p2]
        local c, d = p3 == "=" and 0 or decodeMap[p3], p4 == "=" and 0 or decodeMap[p4]
        if a == nil or b == nil or c == nil or d == nil then return nil, "invalid base64 character" end
        local value = a * 262144 + b * 4096 + c * 64 + d
        output[#output + 1] = string.char(math.floor(value / 65536) % 256)
        if p3 ~= "=" then output[#output + 1] = string.char(math.floor(value / 256) % 256) end
        if p4 ~= "=" then output[#output + 1] = string.char(value % 256) end
    end
    return table.concat(output)
end

local function Checksum(data)
    local a, b = 1, 0
    for index = 1, #data do
        a = (a + data:byte(index)) % 65521
        b = (b + a) % 65521
    end
    return string.format("%08x", b * 65536 + a)
end

local function SortedKeys(value)
    local keys = {}
    for key in pairs(value) do
        if type(key) ~= "string" and type(key) ~= "number" then error("unsupported profile key type: " .. type(key)) end
        keys[#keys + 1] = key
    end
    table.sort(keys, function(left, right)
        if type(left) == type(right) then return left < right end
        return type(left) < type(right)
    end)
    return keys
end

local function Serialize(value, seen)
    local valueType = type(value)
    if valueType == "boolean" then return value and "B1" or "B0" end
    if valueType == "number" then
        assert(value == value and value ~= math.huge and value ~= -math.huge, "invalid number")
        return "N" .. tostring(value) .. ";"
    end
    if valueType == "string" then return "S" .. #value .. ":" .. value end
    if valueType ~= "table" then error("unsupported profile value type: " .. valueType) end
    if seen[value] then error("cyclic profile tables are not supported") end
    seen[value] = true
    local keys = SortedKeys(value)
    local output = { "T", tostring(#keys), ":" }
    for _, key in ipairs(keys) do
        output[#output + 1] = Serialize(key, seen)
        output[#output + 1] = Serialize(value[key], seen)
    end
    seen[value] = nil
    output[#output + 1] = "E"
    return table.concat(output)
end

local function ParseNumber(data, position, terminator)
    local finish = data:find(terminator, position, true)
    if not finish then error("unterminated number at byte " .. position) end
    local value = tonumber(data:sub(position, finish - 1))
    if not value then error("invalid number at byte " .. position) end
    return value, finish + 1
end

local function DeserializeValue(data, position, depth)
    if depth > 40 then error("profile nesting limit exceeded") end
    local tag = data:sub(position, position)
    if tag == "B" then
        local value = data:sub(position + 1, position + 1)
        if value ~= "0" and value ~= "1" then error("invalid boolean at byte " .. position) end
        return value == "1", position + 2
    elseif tag == "N" then
        return ParseNumber(data, position + 1, ";")
    elseif tag == "S" then
        local length, start = ParseNumber(data, position + 1, ":")
        if length < 0 or length % 1 ~= 0 then error("invalid string length") end
        local finish = start + length - 1
        if finish > #data then error("truncated string") end
        return data:sub(start, finish), finish + 1
    elseif tag == "T" then
        local count, cursor = ParseNumber(data, position + 1, ":")
        if count < 0 or count > 10000 or count % 1 ~= 0 then error("invalid table size") end
        local result = {}
        for _ = 1, count do
            local key, value
            key, cursor = DeserializeValue(data, cursor, depth + 1)
            value, cursor = DeserializeValue(data, cursor, depth + 1)
            result[key] = value
        end
        if data:sub(cursor, cursor) ~= "E" then error("unterminated table") end
        return result, cursor + 1
    end
    error("unknown type tag at byte " .. position)
end

function Profiles:Export(profileName)
    local name = profileName or GC.Config.db.profileKey
    local profile = assert(GC.Config.db.profiles[name], "unknown profile: " .. tostring(name))
    local serialized = Serialize(profile, {})
    return self.prefix .. ":" .. Checksum(serialized) .. ":" .. EncodeBase64(serialized)
end

function Profiles:Decode(text)
    local prefix, checksum, payload = tostring(text or ""):match("^([^:]+):([0-9a-fA-F]+):(.+)$")
    if prefix ~= self.prefix and prefix ~= "GC1" then return nil, "unsupported or missing Gladius Reloaded profile prefix" end
    if #payload > 1048576 then return nil, "profile payload exceeds the 1 MB safety limit" end
    local serialized, decodeError = DecodeBase64(payload)
    if not serialized then return nil, decodeError end
    if Checksum(serialized):lower() ~= checksum:lower() then return nil, "profile checksum mismatch" end
    local ok, profile, position = pcall(DeserializeValue, serialized, 1, 0)
    if not ok then return nil, profile end
    if position ~= #serialized + 1 or type(profile) ~= "table" then return nil, "trailing or invalid profile data" end
    return profile
end

function Profiles:Backup(reason)
    local backups = GC.Config.db.backups
    backups[#backups + 1] = {
        created = time and time() or 0,
        reason = reason or "manual",
        profileKey = GC.Config.db.profileKey,
        profile = GC.Utils.Copy(GC.Config.profile),
    }
    while #backups > self.maxBackups do table.remove(backups, 1) end
    return #backups
end

function Profiles:Import(text, profileName)
    local profile, decodeError = self:Decode((text or ""):gsub("%s+", ""))
    if not profile then return nil, decodeError end
    self:Backup("before import")
    local baseName = profileName or ("Imported " .. (date and date("%Y-%m-%d %H:%M") or "Profile"))
    local name, suffix = baseName, 2
    while GC.Config.db.profiles[name] do
        name = baseName .. " " .. suffix
        suffix = suffix + 1
    end
    GC.Config:ReplaceProfile(name, profile)
    GC.Config:SetProfile(name)
    return name
end

function Profiles:GetCharacterKey()
    return (UnitName("player") or "Character") .. " - " .. (GetRealmName() or "Realm")
end

function Profiles:GetRealmKey()
    return "Realm - " .. (GetRealmName() or "Realm")
end

function Profiles:SelectOrCreate(name, source)
    if not GC.Config.db.profiles[name] then GC.Config:CopyProfile(source or GC.Config.db.profileKey, name) end
    GC.Config:SetProfile(name)
    self:ApplyActive()
    return name
end

function Profiles:ApplyActive()
    local paths = { "frames.profile", "castbar.profile", "range.profile", "indicators.profile" }
    for index = 1, #paths do
        GC.Events:Fire("GLADIUSRELOADED_CONFIG_CHANGED", paths[index], GC.Config.db.profileKey)
    end
    GC.Events:Fire("GLADIUSRELOADED_PROFILE_APPLIED", GC.Config.db.profileKey)
end

-- Built-in arrangements. Each one sets sizes and spacing for the rows and the
-- icons around them and nothing else: colours, fonts, the position of the first
-- row and every switch stay as the player chose them. All values lie inside the
-- ranges Config enforces, so a preset can never store something invalid.
Profiles.presets = {
    { key = "classic", name = "Classic",
        description = "The default arrangement: class icon and power bar in the row, trinket, racial and dispel icons on its right.",
        values = {
            { "frames.width", 168 }, { "frames.height", 44 }, { "frames.spacing", 22 },
            { "frames.showClassIcon", true }, { "frames.showPower", true }, { "frames.powerHeight", 9 },
            { "frames.nameSize", 12 }, { "frames.healthTextSize", 11 },
            { "castbar.height", 12 }, { "buffs.iconSize", 17 }, { "debuffs.iconSize", 17 },
            { "trinket.iconSize", 40 }, { "racials.iconSize", 32 }, { "dispels.iconSize", 28 },
            { "dr.iconSize", 30 }, { "dr.fontSize", 14 },
        } },
    { key = "compact", name = "Compact",
        description = "Smaller rows and icons placed closer together, for crowded screens.",
        values = {
            { "frames.width", 140 }, { "frames.height", 34 }, { "frames.spacing", 10 },
            { "frames.showClassIcon", true }, { "frames.showPower", true }, { "frames.powerHeight", 6 },
            { "frames.nameSize", 10 }, { "frames.healthTextSize", 9 },
            { "castbar.height", 10 }, { "buffs.iconSize", 14 }, { "debuffs.iconSize", 14 },
            { "trinket.iconSize", 30 }, { "racials.iconSize", 26 }, { "dispels.iconSize", 24 },
            { "dr.iconSize", 24 }, { "dr.fontSize", 12 },
        } },
    { key = "large", name = "Large",
        description = "Bigger rows, text and icons that are easy to read at a glance.",
        values = {
            { "frames.width", 220 }, { "frames.height", 56 }, { "frames.spacing", 28 },
            { "frames.showClassIcon", true }, { "frames.showPower", true }, { "frames.powerHeight", 12 },
            { "frames.nameSize", 14 }, { "frames.healthTextSize", 13 },
            { "castbar.height", 16 }, { "buffs.iconSize", 22 }, { "debuffs.iconSize", 22 },
            { "trinket.iconSize", 48 }, { "racials.iconSize", 38 }, { "dispels.iconSize", 32 },
            { "dr.iconSize", 38 }, { "dr.fontSize", 16 },
        } },
    { key = "minimal", name = "Minimal",
        description = "Thin rows with only the health bar: no class icon and no power bar.",
        values = {
            { "frames.width", 150 }, { "frames.height", 28 }, { "frames.spacing", 8 },
            { "frames.showClassIcon", false }, { "frames.showPower", false },
            { "frames.nameSize", 10 }, { "frames.healthTextSize", 9 },
            { "castbar.height", 8 }, { "buffs.iconSize", 14 }, { "debuffs.iconSize", 14 },
            { "trinket.iconSize", 28 }, { "racials.iconSize", 24 }, { "dispels.iconSize", 22 },
            { "dr.iconSize", 24 }, { "dr.fontSize", 12 },
        } },
}

function Profiles:GetPreset(key)
    for index = 1, #self.presets do
        if self.presets[index].key == key then return self.presets[index] end
    end
end

-- Stores a backup of the active profile first, so a preset can always be undone
-- from the backup list, then writes the values one by one through Config:Set.
function Profiles:ApplyPreset(key)
    local preset = self:GetPreset(key)
    if not preset then return nil, "unknown preset" end
    self:Backup("before preset " .. preset.name)
    for index = 1, #preset.values do
        local entry = preset.values[index]
        GC.Config:Set(entry[1], entry[2])
    end
    self:ApplyActive()
    return preset.name
end

function Profiles:OnEnable() end
function Profiles:OnDisable() end
