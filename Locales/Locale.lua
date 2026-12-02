local _, GC = ...

-- Texts are looked up by their English wording: L["Show power bar"] returns the
-- translation for the language of the client, or the English text itself where
-- no translation exists. A language is one file in this folder that calls
-- GC:RegisterLocale with a table of English text -> translated text.
local registry = {}
local ALIASES = { enGB = "enUS", esMX = "esES" }

function GC:RegisterLocale(code, strings)
    registry[code] = strings
end

function GC:GetActiveLocale()
    local code = GetLocale and GetLocale() or "enUS"
    return ALIASES[code] or code
end

local L = setmetatable({}, {
    __index = function(_, key)
        local strings = registry[GC:GetActiveLocale()]
        local value = strings and strings[key]
        if value ~= nil then return value end
        return key
    end,
})
GC.L = L

-- string.upper leaves the two-byte letters of Latin-1 (a-umlaut, e-acute, ...)
-- alone, so "Groesse" would come out half capitalised. The second byte of each
-- lowercase letter in that range is 32 above its capital, which is what is done
-- here; the division sign and the sharp s have no capital and stay.
function L:Upper(text)
    text = string.upper(tostring(text or ""))
    return (text:gsub("\195([\160-\190])", function(byte)
        if byte == "\183" then return nil end
        return "\195" .. string.char(byte:byte() - 32)
    end))
end

-- Translates the visible texts of an AceConfig options table in place: names,
-- descriptions, confirmation texts and the labels of select lists. Functions are
-- left alone; the value lists are copied, because several controls share them.
function L:LocalizeTree(root)
    local seen = {}
    local function walk(node)
        if type(node) ~= "table" or seen[node] then return end
        seen[node] = true
        for key, value in pairs(node) do
            if (key == "name" or key == "desc" or key == "confirm" or key == "confirmText") and type(value) == "string" then
                node[key] = self[value]
            elseif key == "values" and type(value) == "table" then
                local copy = {}
                for valueKey, label in pairs(value) do copy[valueKey] = type(label) == "string" and self[label] or label end
                node[key] = copy
            elseif type(value) == "table" then
                walk(value)
            end
        end
    end
    walk(root)
end
