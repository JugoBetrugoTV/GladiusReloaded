local _, GC = ...

local Utils = {}
GC.Utils = Utils

local wipe = table.wipe or _G.wipe
local floor, max, min = math.floor, math.max, math.min

function Utils.Clamp(value, low, high)
    return min(high, max(low, value))
end

function Utils.Round(value, precision)
    local factor = 10 ^ (precision or 0)
    return floor(value * factor + 0.5) / factor
end

function Utils.Copy(source, destination)
    destination = destination or {}
    for key, value in pairs(source or {}) do
        destination[key] = type(value) == "table" and Utils.Copy(value, {}) or value
    end
    return destination
end

function Utils.MergeDefaults(target, defaults)
    target = target or {}
    for key, value in pairs(defaults or {}) do
        if target[key] == nil then
            target[key] = type(value) == "table" and Utils.Copy(value, {}) or value
        elseif type(value) == "table" and type(target[key]) == "table" then
            Utils.MergeDefaults(target[key], value)
        end
    end
    return target
end

function Utils.TablePool(factory, resetter)
    local free = {}
    return {
        Acquire = function()
            return table.remove(free) or (factory and factory() or {})
        end,
        Release = function(_, object)
            if resetter then resetter(object) elseif wipe then wipe(object) end
            free[#free + 1] = object
        end,
        Count = function() return #free end,
    }
end

function Utils.UnitGUIDToNPCID(guid)
    if type(guid) ~= "string" then return nil end
    local unitType, _, _, _, _, npcID = strsplit("-", guid)
    if unitType ~= "Creature" and unitType ~= "Vehicle" and unitType ~= "Pet" then return nil end
    return tonumber(npcID)
end

function Utils.FormatTime(seconds)
    seconds = max(0, tonumber(seconds) or 0)
    if seconds >= 60 then return ("%d:%02d"):format(seconds / 60, seconds % 60) end
    if seconds >= 10 then return ("%d"):format(seconds + 0.5) end
    return ("%.1f"):format(seconds)
end

function Utils.SafeCall(callback, ...)
    if type(callback) ~= "function" then return false, "callback is not a function" end
    local arguments = { ... }
    return xpcall(function() return callback((unpack or table.unpack)(arguments)) end, geterrorhandler())
end
