local _, GC = ...

-- Retail 12 uses Blizzard's authoritative SpellDiminish tray; the local timer
-- remains the fallback and the only source on the classic clients. Midnight
-- resets a category 16 seconds after the aura fades, earlier retail builds used
-- 18, and the classic clients keep the longer legacy window.
local DR = { spells = {}, resetDuration = GC.API.isMidnight and 16 or GC.API.isRetail and 18 or 20 }
GC.DiminishingReturns = DR

DR.categories = {
    stun = { label = "Stun" },
    incapacitate = { label = "Incapacitate" },
    disorient = { label = "Disorient" },
    fear = { label = "Fear" },
    silence = { label = "Silence" },
    root = { label = "Root" },
    cyclone = { label = "Cyclone" },
    knockback = { label = "Knockback" },
    disarm = { label = "Disarm" },
    mindcontrol = { label = "Mind Control" },
    horror = { label = "Horror" },
    randomstun = { label = "Random Stun" },
    randomroot = { label = "Random Root" },
    charge = { label = "Charge" },
    scatter = { label = "Scatter" },
    counterattack = { label = "Counterattack" },
    chastise = { label = "Chastise" },
    kidneyshot = { label = "Kidney Shot" },
    unstableaffliction = { label = "Unstable Affliction" },
    deathcoil = { label = "Death Coil" },
}

local common = {
    [118] = "incapacitate", [853] = "stun", [2094] = "disorient",
    [5782] = "fear", [8122] = "fear", [339] = "root", [15487] = "silence",
    [33786] = "cyclone", [408] = "stun", [5211] = "stun",
    [2637] = "incapacitate", [3355] = "incapacitate", [19386] = "incapacitate",
    [1776] = "incapacitate", [6770] = "incapacitate", [51514] = "incapacitate",
    [710] = "incapacitate", [9484] = "incapacitate", [20066] = "incapacitate",
    [1833] = "stun", [30283] = "stun", [20549] = "stun", [19503] = "disorient",
    [5484] = "fear", [5246] = "fear", [6358] = "fear", [605] = "mindcontrol",
    [676] = "disarm", [51722] = "disarm", [64058] = "disarm", [6789] = "horror",
}

local byVersion = {
    retail = {
        [20066] = "incapacitate", [217832] = "incapacitate", [179057] = "stun",
        [107570] = "stun", [119381] = "stun", [99] = "incapacitate",
        [102359] = "root", [198898] = "silence", [207167] = "disorient",
        [221527] = "incapacitate", [213691] = "incapacitate", [360806] = "disorient",
        [31661] = "disorient", [105421] = "disorient", [205364] = "disorient",
        [207685] = "disorient", [202137] = "silence", [47476] = "silence",
        [204085] = "root", [212638] = "root", [199042] = "stun", [211881] = "stun",
    },
    mists = {
        [115078] = "incapacitate", [119381] = "stun", [105593] = "stun",
        [113275] = "incapacitate", [102359] = "root", [108194] = "stun",
        [118699] = "fear", [130616] = "fear", [33786] = "cyclone",
        [115268] = "incapacitate", [117526] = "incapacitate", [82691] = "incapacitate",
        [107079] = "incapacitate", [132168] = "stun", [132169] = "stun",
        [116706] = "root", [122] = "root", [33395] = "root",
        [47476] = "silence", [34490] = "silence", [55021] = "silence",
        [2637] = "incapacitate", [3355] = "incapacitate", [19386] = "incapacitate",
        [1776] = "incapacitate", [6770] = "incapacitate", [51514] = "incapacitate",
        [710] = "incapacitate", [9484] = "incapacitate", [20066] = "incapacitate",
        [105421] = "disorient", [31661] = "disorient", [19503] = "disorient",
        [605] = "mindcontrol", [64044] = "horror", [6789] = "horror",
        [676] = "disarm", [51722] = "disarm", [64058] = "disarm",
        [9005] = "stun", [9823] = "stun", [9827] = "stun", [27006] = "stun",
        [22570] = "stun", [30283] = "stun", [1833] = "stun", [20549] = "stun",
    },
    tbc = {
        [118] = "incapacitate", [12824] = "incapacitate", [12825] = "incapacitate", [12826] = "incapacitate",
        [6770] = "incapacitate", [2070] = "incapacitate", [11297] = "incapacitate",
        [20066] = "incapacitate", [3355] = "incapacitate", [14308] = "incapacitate", [14309] = "incapacitate",
        [19386] = "incapacitate", [19503] = "disorient", [2094] = "disorient",
        [1833] = "stun", [408] = "stun", [8643] = "stun", [30283] = "stun",
        [853] = "stun", [5588] = "stun", [5589] = "stun", [10308] = "stun",
        [5211] = "stun", [6798] = "stun", [8983] = "stun", [20549] = "stun", [22570] = "stun",
        [5782] = "fear", [6213] = "fear", [6215] = "fear", [5484] = "fear", [17928] = "fear",
        [8122] = "fear", [8124] = "fear", [10888] = "fear", [10890] = "fear", [5246] = "fear", [6358] = "fear",
        [339] = "root", [1062] = "root", [5195] = "root", [5196] = "root", [9852] = "root", [9853] = "root", [26989] = "root",
        [122] = "root", [865] = "root", [6131] = "root", [10230] = "root", [27088] = "root",
        [15487] = "silence", [18469] = "silence", [19244] = "silence", [19647] = "silence",
        [18657] = "incapacitate", [18658] = "incapacitate", [24132] = "incapacitate",
        [24133] = "incapacitate", [27068] = "incapacitate", [1777] = "incapacitate",
        [8629] = "incapacitate", [11285] = "incapacitate", [11286] = "incapacitate",
        [38764] = "incapacitate", [28271] = "incapacitate", [28272] = "incapacitate",
        [12809] = "stun", [7922] = "stun", [20253] = "stun",
        [20614] = "stun", [20615] = "stun", [25273] = "stun", [25274] = "stun",
        [9005] = "stun", [9823] = "stun", [9827] = "stun", [27006] = "stun",
        [19410] = "randomstun", [16922] = "randomstun", [19970] = "randomroot",
        [19971] = "randomroot", [19972] = "randomroot", [12494] = "randomroot",
        [605] = "mindcontrol", [10911] = "mindcontrol", [10912] = "mindcontrol",
        [676] = "disarm", [14251] = "disarm", [6789] = "horror",
    },
}

for spellID, category in pairs(common) do DR.spells[spellID] = category end
for spellID, category in pairs(byVersion[GC.API.project] or {}) do DR.spells[spellID] = category end

-- DRList-1.0 maintains the categorisation for every supported client. It is the
-- primary source; the compact table above stays as the fallback for spells and
-- categories it does not carry.
DR.library = LibStub and LibStub("DRList-1.0", true) or nil

-- The library uses its own unlocalized names for a few categories.
local libraryCategories = {
    stun = "stun", incapacitate = "incapacitate", disorient = "disorient",
    fear = "fear", silence = "silence", root = "root", disarm = "disarm",
    cyclone = "cyclone", horror = "horror", knockback = "knockback",
    random_stun = "randomstun", random_root = "randomroot",
    mind_control = "mindcontrol", kidney_shot = "kidneyshot",
}

function DR:GetCategory(spellID)
    if self.library then
        local ok, category = pcall(self.library.GetCategoryBySpellID, self.library, spellID)
        -- Categories the tracker has no row for, such as taunt, are ignored.
        if ok and type(category) == "string" and libraryCategories[category] then
            return libraryCategories[category]
        end
    end
    return self.spells[spellID]
end

-- Midnight (12.0.0) shortened the crowd control curve: a target is fully immune
-- after two applications instead of three. Earlier clients keep the three step
-- curve, so the icon must not promise a quarter-duration cast that the current
-- client would already refuse.
DR.steps = GC.API.isMidnight and { 0.5, 0 } or { 0.5, 0.25, 0 }
DR.maxLevel = #DR.steps

local toLibraryCategory = {}
for libraryName, ownName in pairs(libraryCategories) do toLibraryCategory[ownName] = libraryName end

-- Only categories the library actually knows on this client may use its curve.
-- An unknown name would fall through to its zero default, which reads as
-- immunity and would be badly wrong on the frame.
function DR:GetLibraryCategory(category)
    if not self.library or not category then return nil end
    local libraryName = toLibraryCategory[category]
    if not libraryName then return nil end
    local ok, localized = pcall(self.library.GetCategoryLocalization, self.library, libraryName)
    if not ok or not localized then return nil end
    return libraryName
end

function DR:GetMultiplier(level, category)
    -- The icon describes the next application: after the first crowd control
    -- the category is at half duration, then reduced further or immune.
    local libraryName = self:GetLibraryCategory(category)
    if libraryName then
        local ok, value = pcall(self.library.GetNextDR, self.library, level or 1, libraryName)
        if ok and type(value) == "number" then return value end
    end
    return self.steps[level or 1] or 0
end

-- Categories differ: knockbacks are immune immediately, most reduce twice or
-- three times depending on the client.
function DR:GetMaxLevel(category)
    if not self:GetLibraryCategory(category) then return self.maxLevel end
    for level = 1, 6 do
        if self:GetMultiplier(level, category) <= 0 then return level end
    end
    return self.maxLevel
end

function DR:GetNextLevel(level, category)
    return math.min(self:GetMaxLevel(category), (level or 0) + 1)
end

function DR:GetResetTime(category)
    local libraryName = self:GetLibraryCategory(category)
    if libraryName then
        local ok, seconds = pcall(self.library.GetResetTime, self.library, libraryName)
        if ok and tonumber(seconds) and seconds > 0 then return seconds end
    end
    return self.resetDuration
end
