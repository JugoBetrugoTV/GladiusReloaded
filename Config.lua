local _, GC = ...

local Config = {}
GC.Config = Config

local SCHEMA = 20

local profileDefaults = {
    general = {
        locked = true, scale = 1, alpha = 1,
        testMode = false, hideOutsideArena = true, showArenaNumber = true,
        clickTarget = true, rightClickFocus = true, middleClick = "NONE", clickThrough = false,
        hideBlizzardFrames = true,
    },
    launcher = { showMinimap = true, angle = 225 },
    frames = {
        width = 168, height = 44, spacing = 22, growUp = false,
        point = "CENTER", relativePoint = "CENTER", x = 360, y = 70,
        individualPositions = {}, showPortrait = false,
        healthText = true, structure = "GLADIUS", skin = "GLADIUS",
        portraitStyle = "CLASS_ICON", portraitShape = "SQUARE",
        statusBarStyle = "GLADIUS", portraitSize = 40, portraitSide = "LEFT",
        gloss = true, separator = true, classPortraitBorder = true,
        healthHeight = 25, powerHeight = 9, nameSize = 12, healthTextSize = 11,
        showClassIcon = true, showPower = true, nameMode = "SPEC",
        padding = 0, borderSize = 1, showBackdrop = true,
        classColorHealth = true, classColorName = false,
        showSpecIcon = false, showHealer = true, disconnectedAlpha = 0.45,
        stealthAlpha = 0.55, destroyedAlpha = 0.30, feignAlpha = 0.50,
    },
    castbar = {
        enabled = true, height = 12, latency = true, showIcon = true,
        iconPosition = "LEFT", iconScale = 1,
        textureStyle = "GLADIUS", point = "TOPLEFT", relativePoint = "BOTTOMLEFT",
        x = 24, y = -2, endPoint = "TOPRIGHT", endRelativePoint = "BOTTOMRIGHT",
        endX = 0, endY = 0, interruptStatus = true,
        interruptibleColor = { 1, 1, 0, 1 }, protectedColor = { 1, 0, 0, 1 },
        channelColor = { 0.46, 0.24, 0.72, 1 }, interruptUnavailableColor = { 0.62, 0.18, 0.18, 1 },
    },
    absorbs = { enabled = true, showText = true, alpha = 0.72, color = { 0.30, 0.78, 1, 1 } },
    buffs = {
        enabled = true, maxIcons = 6, iconSize = 17, spacing = 1,
        showDuration = true, onlyImportant = true,
        point = "BOTTOMRIGHT", relativePoint = "TOPRIGHT", x = 0, y = 2, growth = "LEFT",
    },
    debuffs = {
        enabled = true, maxIcons = 6, iconSize = 17, spacing = 1,
        showDuration = true, showDispelType = true,
        point = "TOPLEFT", relativePoint = "BOTTOMLEFT", x = 0, y = -14, growth = "RIGHT",
    },
    dr = {
        enabled = true, maxIcons = 5,
        -- Midnight: the tray the client draws is up to about 0.3 s off, so the
        -- window is a little longer than the 16 s the rules give.
        reset = GC.API.isMidnight and 16.1 or GC.API.isRetail and 18 or 20,
        iconSize = 30, spacing = 4, anchorGap = 4, offsetX = 0, offsetY = 0,
        anchorTarget = "FRAME", point = "RIGHT", relativePoint = "LEFT", growth = "LEFT",
        fontSize = 14, showPercent = false, showCooldown = true, instantCooldown = true,
        timerSize = 15, borderStyle = "STATE", borderSize = 2, colorTimer = false, reverse = false,
        categories = { stun = true, incapacitate = true, disorient = true, fear = true, cyclone = true, silence = true, root = true, disarm = true, mindcontrol = true, horror = true, randomstun = true, randomroot = true, knockback = true, charge = true, scatter = true, counterattack = true, chastise = true, kidneyshot = true, unstableaffliction = true, deathcoil = true },
    },
    trinket = {
        enabled = true, iconSize = 40, oldStyle = false,
        point = "LEFT", relativePoint = "RIGHT", offsetX = 5, offsetY = 0,
        readyColor = { 0, 1, 0, 1 }, usedColor = { 1, 0, 0, 1 },
        useGlow = true, glowHealerOnly = false, glowDuration = 1,
    },
    racials = {
        enabled = true, iconSize = 32, maxIcons = 1, relativeTo = "TRINKET",
        point = "LEFT", relativePoint = "RIGHT", offsetX = 5, offsetY = 0,
        readyColor = { 0, 1, 0, 1 }, usedColor = { 1, 0, 0, 1 },
    },
    fonts = { face = "Fonts\\FRIZQT__.TTF", size = 11, outline = "", shadow = true },
    colors = {
        health = { 1, 1, 1, 1 }, background = { 0, 0, 0, 0.4 },
        border = { 0, 0, 0, 1 }, target = { 1, 1, 1, 1 },
        focus = { 1, 0.45, 0, 1 }, text = { 1, 1, 1, 1 },
    },
    range = { enabled = true, alpha = 0.55, fadePortrait = false },
    indicators = {
        target = true, focus = true, thickness = 2,
        targetLabel = true, focusLabel = true, partyTargets = true,
        combat = true, targetOfTarget = true, tooltips = true,
        tooltipsInCombat = false, showOutOfCombat = true, showInCombat = false,
        useSapIcon = false, partyTargetText = true,
    },
    auraOverlay = {
        enabled = true, classIconAuras = true, onlyCC = false,
        bigDebuffs = true, immunities = true, iconSize = 40,
        ccSort = "LAST_ADDED", defensiveSort = "LAST_ADDED", importantSort = "LAST_ADDED",
    },
    partySupport = {
        enabled = true, trinkets = true, classIndicators = true,
        bigDebuffs = true, healerCC = true, iconSize = 24,
    },
    arenaNameplates = { enabled = true, showSpec = true, showHealer = true,
        showMinions = true, forcePlateCVars = false },
    tabTarget = { enabled = false },
    shadowsight = { enabled = true, spawnTime = 95, resetTime = 122 },
    dispels = {
        enabled = true, iconSize = 28, fallbackCooldown = 8, relativeTo = "RACIAL",
        point = "LEFT", relativePoint = "RIGHT", offsetX = 5, offsetY = 0,
    },
    interruptLockout = { enabled = true, assumedLockout = 4 },
    announcements = {
        drinks = true, health = true, resurrect = true, spec = true,
        enemies = true, healthThreshold = 25, dest = "party",
    },
    advanced = { debug = false },
    modules = {},
}

Config.profileDefaults = profileDefaults
Config.defaults = {
    profile = profileDefaults,
    global = { schema = SCHEMA },
}

local function ResolvePath(root, path)
    local node = root
    for part in tostring(path):gmatch("[^%.]+") do
        if type(node) ~= "table" then return nil end
        node = node[part]
    end
    return node
end

local function ForceOriginalGladiusDesign(profile)
    profile.layout = nil
    local frames = profile.frames
    frames.structure, frames.skin = "GLADIUS", "GLADIUS"
    -- portraitStyle is a setting since 0.67.0 and is no longer forced either.
    frames.portraitShape = "SQUARE"
    -- frames.statusBarStyle is deliberately not forced any more. It became a real
    -- setting in 0.56.0, and this routine also runs on every profile import, so
    -- forcing it silently threw away the bar texture of every shared profile.
    frames.portraitSide = "LEFT"

    local castbar = profile.castbar
    castbar.textureStyle = "GLADIUS"
end

-- Schema 19 replaced the layout: the icons now sit in one strip on the left of
-- the bar, trinket next to it, then the racial, then the diminishing returns.
-- Profiles saved before that still carry the old anchors (trinket and racial on
-- the right of the row), so those values are rewritten once. Colours, sizes of
-- text, the position of the first row and every other choice stay as they were.
local function ApplyStripLayout(profile)
    local frames = profile.frames
    frames.width, frames.height, frames.spacing = 190, 30, 14
    frames.healthTextSize = 9
    frames.showClassIcon, frames.showPower, frames.nameMode = false, false, "SPEC"
    local function set(section, values)
        local target = profile[section]
        if type(target) ~= "table" then return end
        for key, value in pairs(values) do target[key] = value end
    end
    set("trinket", { iconSize = 36, point = "RIGHT", relativePoint = "LEFT", offsetX = -4, offsetY = 0 })
    set("racials", { iconSize = 36, relativeTo = "TRINKET", point = "RIGHT", relativePoint = "LEFT", offsetX = -4, offsetY = 0 })
    set("dr", { iconSize = 36, spacing = 4, anchorGap = 4, offsetX = 0, offsetY = 0, anchorTarget = "RACIAL",
        point = "RIGHT", relativePoint = "LEFT", growth = "LEFT", fontSize = 16, showPercent = false, showCooldown = true })
    set("dispels", { relativeTo = "FRAME", point = "LEFT", relativePoint = "RIGHT", offsetX = 4, offsetY = 0 })
end

-- Schema 20 moved to the arrangement of sArena's default layout: the class icon
-- inside the row at its left, a power bar under the health bar, trinket, racial
-- and dispel icons on the right of the row, diminishing returns on its left and
-- the cast bar under the bars. Profiles saved before that carry the strip
-- arrangement, so the geometry is rewritten once. Colours, the position of the
-- first row and every other choice stay as they were.
local function ApplySArenaLayout(profile)
    local frames = profile.frames
    frames.width, frames.height, frames.spacing = 168, 44, 22
    frames.showClassIcon, frames.showPower, frames.nameMode = true, true, "SPEC"
    frames.powerHeight, frames.nameSize, frames.healthTextSize = 9, 12, 11
    local function set(section, values)
        local target = profile[section]
        if type(target) ~= "table" then return end
        for key, value in pairs(values) do target[key] = value end
    end
    set("castbar", { x = 24, y = -2 })
    set("trinket", { iconSize = 40, point = "LEFT", relativePoint = "RIGHT", offsetX = 5, offsetY = 0 })
    set("racials", { iconSize = 32, relativeTo = "TRINKET", point = "LEFT", relativePoint = "RIGHT", offsetX = 5, offsetY = 0 })
    set("dispels", { iconSize = 28, relativeTo = "RACIAL", point = "LEFT", relativePoint = "RIGHT", offsetX = 5, offsetY = 0 })
    set("dr", { iconSize = 30, anchorTarget = "FRAME", point = "RIGHT", relativePoint = "LEFT", growth = "LEFT",
        anchorGap = 4, offsetX = 0, offsetY = 0, fontSize = 14 })
end

local ranges = {
    ["general.scale"] = { 0.5, 2 }, ["general.alpha"] = { 0.2, 1 },
    ["launcher.angle"] = { 0, 359 }, ["indicators.thickness"] = { 1, 6 },
    ["range.alpha"] = { 0.1, 1 }, ["frames.width"] = { 100, 500 },
    ["frames.height"] = { 28, 100 }, ["frames.spacing"] = { 0, 130 },
    ["frames.x"] = { -2000, 2000 }, ["frames.y"] = { -1200, 1200 },
    ["frames.nameSize"] = { 8, 24 }, ["frames.healthTextSize"] = { 8, 24 },
    ["frames.borderSize"] = { 0, 6 }, ["frames.disconnectedAlpha"] = { 0.1, 1 },
    ["frames.portraitSize"] = { 16, 100 }, ["frames.healthHeight"] = { 10, 100 },
    ["frames.powerHeight"] = { 1, 50 }, ["frames.padding"] = { 0, 20 },
    ["frames.stealthAlpha"] = { 0.1, 1 }, ["frames.destroyedAlpha"] = { 0.1, 1 },
    ["frames.feignAlpha"] = { 0.1, 1 }, ["absorbs.alpha"] = { 0.15, 1 },
    ["castbar.height"] = { 8, 36 }, ["castbar.iconScale"] = { 0.5, 2 },
    ["castbar.x"] = { -300, 300 }, ["castbar.y"] = { -300, 300 },
    ["castbar.endX"] = { -300, 300 }, ["castbar.endY"] = { -300, 300 },
    ["trinket.iconSize"] = { 24, 64 }, ["trinket.offsetX"] = { -400, 400 },
    ["trinket.offsetY"] = { -400, 400 }, ["trinket.glowDuration"] = { 0.3, 3 },
    ["racials.iconSize"] = { 24, 64 }, ["racials.maxIcons"] = { 1, 4 },
    ["racials.offsetX"] = { -400, 400 }, ["racials.offsetY"] = { -400, 400 },
    ["buffs.maxIcons"] = { 1, 16 }, ["buffs.iconSize"] = { 12, 40 },
    ["buffs.spacing"] = { 0, 10 }, ["buffs.x"] = { -300, 300 }, ["buffs.y"] = { -300, 300 },
    ["debuffs.maxIcons"] = { 1, 16 }, ["debuffs.iconSize"] = { 12, 40 },
    ["debuffs.spacing"] = { 0, 10 }, ["debuffs.x"] = { -300, 300 }, ["debuffs.y"] = { -300, 300 },
    ["dr.reset"] = { 15, 25 }, ["dr.maxIcons"] = { 1, 8 },
    ["dr.iconSize"] = { 20, 64 }, ["dr.fontSize"] = { 8, 24 },
    ["dr.spacing"] = { 0, 16 }, ["dr.anchorGap"] = { 0, 80 },
    ["dr.offsetX"] = { -400, 400 }, ["dr.offsetY"] = { -400, 400 },
    ["dr.timerSize"] = { 8, 28 }, ["dr.borderSize"] = { 1, 4 },
    ["auraOverlay.iconSize"] = { 24, 58 }, ["partySupport.iconSize"] = { 16, 42 },
    ["shadowsight.spawnTime"] = { 60, 120 }, ["shadowsight.resetTime"] = { 90, 150 },
    ["fonts.size"] = { 8, 24 },
    ["announcements.healthThreshold"] = { 1, 100 },
    ["interruptLockout.assumedLockout"] = { 1, 10 },
    ["dispels.iconSize"] = { 16, 64 }, ["dispels.fallbackCooldown"] = { 3, 60 },
    ["dispels.offsetX"] = { -400, 400 }, ["dispels.offsetY"] = { -400, 400 },
}

local anchorPoints = {
    TOPLEFT = true, TOP = true, TOPRIGHT = true, LEFT = true, CENTER = true,
    RIGHT = true, BOTTOMLEFT = true, BOTTOM = true, BOTTOMRIGHT = true,
}
local enums = {
    ["frames.point"] = anchorPoints, ["frames.relativePoint"] = anchorPoints,
    ["castbar.point"] = anchorPoints, ["castbar.relativePoint"] = anchorPoints,
    ["castbar.endPoint"] = anchorPoints, ["castbar.endRelativePoint"] = anchorPoints,
    ["buffs.point"] = anchorPoints, ["buffs.relativePoint"] = anchorPoints,
    ["debuffs.point"] = anchorPoints, ["debuffs.relativePoint"] = anchorPoints,
    ["dr.point"] = anchorPoints, ["dr.relativePoint"] = anchorPoints,
    ["trinket.point"] = anchorPoints, ["trinket.relativePoint"] = anchorPoints,
    ["racials.point"] = anchorPoints, ["racials.relativePoint"] = anchorPoints,
    ["buffs.growth"] = { LEFT = true, RIGHT = true },
    ["debuffs.growth"] = { LEFT = true, RIGHT = true },
    ["dr.growth"] = { LEFT = true, RIGHT = true, UP = true, DOWN = true },
    ["dr.borderStyle"] = { STATE = true, BLACK = true, NONE = true },
    ["castbar.iconPosition"] = { LEFT = true, RIGHT = true },
    ["dr.anchorTarget"] = { FRAME = true, TRINKET = true, RACIAL = true },
    ["racials.relativeTo"] = { FRAME = true, TRINKET = true },
    ["dispels.point"] = anchorPoints, ["dispels.relativePoint"] = anchorPoints,
    ["dispels.relativeTo"] = { FRAME = true, TRINKET = true, RACIAL = true },
    ["announcements.dest"] = {
        self = true, party = true, instance = true,
        raid = true, say = true, rw = true,
    },
    ["auraOverlay.ccSort"] = { LAST_ADDED = true, BLIZZARD = true, LAST_ENDING = true, FIRST_ENDING = true },
    ["auraOverlay.defensiveSort"] = { LAST_ADDED = true, BLIZZARD = true, LAST_ENDING = true, FIRST_ENDING = true },
    ["auraOverlay.importantSort"] = { LAST_ADDED = true, BLIZZARD = true, LAST_ENDING = true, FIRST_ENDING = true },
    ["fonts.face"] = {
        ["Fonts\\FRIZQT__.TTF"] = true, ["Fonts\\ARIALN.TTF"] = true,
        ["Fonts\\MORPHEUS.TTF"] = true, ["Fonts\\SKURRI.TTF"] = true,
    },
    ["fonts.outline"] = { [""] = true, OUTLINE = true, THICKOUTLINE = true },
    ["frames.portraitStyle"] = { CLASS_ICON = true, SPEC_ICON = true },
    ["frames.nameMode"] = { SPEC = true, NAME = true },
    ["general.middleClick"] = { NONE = true, TARGET = true, FOCUS = true },
    ["frames.statusBarStyle"] = {
        MINIMALIST = true, GLADIUS = true, BRIGHT = true,
        SMOOTH = true, STIPPLED = true, FLAT = true,
    },
}

local function SanitizeScalar(path, value, default)
    local expected = type(default)
    if expected == "number" then
        value = tonumber(value)
        if not value or value ~= value then value = default end
        local range = ranges[path]
        if range then value = GC.Utils.Clamp(value, range[1], range[2]) end
    elseif expected == "boolean" then
        if type(value) ~= "boolean" then value = default end
    elseif expected == "string" then
        if type(value) ~= "string" then value = default end
    end
    local allowed = enums[path]
    if allowed and not allowed[value] then value = default end
    return value
end

local function SanitizeTree(target, defaults, prefix)
    if type(target) ~= "table" then target = {} end
    for key, default in pairs(defaults) do
        local path = prefix and (prefix .. "." .. key) or key
        if type(default) == "table" then
            target[key] = SanitizeTree(target[key], default, path)
            if default[1] ~= nil then
                for index = 1, #default do
                    local numeric = tonumber(target[key][index])
                    target[key][index] = GC.Utils.Clamp(numeric or default[index], 0, 1)
                end
            end
        else
            target[key] = SanitizeScalar(path, target[key], default)
        end
    end
    return target
end

local function SanitizeIndividualPositions(profile)
    local positions = profile.frames.individualPositions
    if type(positions) ~= "table" then positions = {} end
    for index, saved in pairs(positions) do
        if type(index) ~= "number" or index < 1 or index > 5 or type(saved) ~= "table" then
            positions[index] = nil
        else
            saved.point = anchorPoints[saved.point] and saved.point or "CENTER"
            saved.relativePoint = anchorPoints[saved.relativePoint] and saved.relativePoint or "CENTER"
            saved.x = GC.Utils.Clamp(tonumber(saved.x) or 0, -2000, 2000)
            saved.y = GC.Utils.Clamp(tonumber(saved.y) or 0, -1200, 1200)
        end
    end
    profile.frames.individualPositions = positions
end

local function SanitizeModules(profile)
    if type(profile.modules) ~= "table" then profile.modules = {} end
    for name, settings in pairs(profile.modules) do
        if type(name) ~= "string" or type(settings) ~= "table" then
            profile.modules[name] = nil
        elseif type(settings.enabled) ~= "boolean" then
            settings.enabled = true
        end
    end
end

local function NormalizeProfile(profile, forceDesign)
    profile = SanitizeTree(profile, profileDefaults)
    SanitizeIndividualPositions(profile)
    SanitizeModules(profile)
    profile.layout = nil
    if forceDesign then ForceOriginalGladiusDesign(profile) end
    return profile
end

local function FireProfileSettings(prefix, values)
    for key, value in pairs(values or {}) do
        local path = prefix and (prefix .. "." .. key) or key
        if type(value) == "table" and value[1] == nil then
            FireProfileSettings(path, value)
        elseif GC.Events then
            GC.Events:Fire("GLADIUSRELOADED_CONFIG_CHANGED", path, value)
        end
    end
end

function Config:RefreshFacade()
    self.profile = self.aceDB.profile
    self.db = self.aceDB.sv
    self.db.profiles = self.aceDB.profiles
    self.db.profileKey = self.aceDB:GetCurrentProfile()
    self.db.schema = SCHEMA
    if type(self.db.backups) ~= "table" then self.db.backups = {} end
end

function Config:OnAceProfileChanged(_, database, profileKey)
    self:RefreshFacade()
    NormalizeProfile(self.profile, false)
    if GC.Events and GC.Events.initialized then
        GC.Events:Fire("GLADIUSRELOADED_PROFILE_CHANGED", profileKey or self.db.profileKey)
        FireProfileSettings(nil, self.profile)
    end
    if GC.UI then GC.UI:RefreshFonts() end
end

function Config:OnAceProfileReset()
    self:RefreshFacade()
    NormalizeProfile(self.profile, false)
    if GC.Events and GC.Events.initialized then
        GC.Events:Fire("GLADIUSRELOADED_PROFILE_RESET", self.db.profileKey)
    end
    self:OnAceProfileChanged(nil, self.aceDB, self.db.profileKey)
end

function Config:OnAceProfileCopied()
    self:OnAceProfileChanged(nil, self.aceDB, self.aceDB:GetCurrentProfile())
end

function Config:Initialize()
    if self.aceDB then
        self:RefreshFacade()
        NormalizeProfile(self.profile, false)
        return
    end
    local AceDB = LibStub and LibStub("AceDB-3.0", true)
    assert(AceDB, "AceDB-3.0 is required")

    local saved = _G.GladiusReloadedDB or _G.GladiusCoreDB
    local legacyProfile = saved and saved.profileKey
    local oldSchema = saved and tonumber(saved.schema) or 0
    if not _G.GladiusReloadedDB and saved then _G.GladiusReloadedDB = saved end

    self.aceDB = AceDB:New("GladiusReloadedDB", self.defaults, "Global")
    if legacyProfile and self.aceDB.profiles[legacyProfile] then
        self.aceDB:SetProfile(legacyProfile)
    end

    local forceDesign = oldSchema < SCHEMA
    for name, profile in pairs(self.aceDB.profiles) do
        self.aceDB.profiles[name] = NormalizeProfile(profile, forceDesign)
        if oldSchema < 19 and saved then ApplyStripLayout(self.aceDB.profiles[name]) end
        if oldSchema < 20 and saved then ApplySArenaLayout(self.aceDB.profiles[name]) end
    end
    self.aceDB.profile = self.aceDB.profiles[self.aceDB:GetCurrentProfile()]
    self:RefreshFacade()

    self.aceDB.RegisterCallback(self, "OnProfileChanged", "OnAceProfileChanged")
    self.aceDB.RegisterCallback(self, "OnProfileReset", "OnAceProfileReset")
    self.aceDB.RegisterCallback(self, "OnProfileCopied", "OnAceProfileCopied")
end

function Config:Get(path)
    return ResolvePath(self.profile, path)
end

function Config:Set(path, value)
    path = tostring(path)
    local parentPath, key = tostring(path):match("^(.*)%.([^%.]+)$")
    local parent = parentPath and ResolvePath(self.profile, parentPath) or self.profile
    assert(type(parent) == "table", "invalid configuration path: " .. tostring(path))
    local default = ResolvePath(profileDefaults, path)
    if default ~= nil then
        if type(default) == "table" then value = SanitizeTree(value, default, path)
        else value = SanitizeScalar(path, value, default) end
    end
    parent[key or path] = value
    if tostring(path):match("^fonts%.") and GC.UI then GC.UI:RefreshFonts() end
    if GC.Events then GC.Events:Fire("GLADIUSRELOADED_CONFIG_CHANGED", path, value) end
end

function Config:GetModule(name)
    local modules = self.profile.modules
    modules[name] = modules[name] or { enabled = true }
    return modules[name]
end

function Config:CreateProfile(name, sourceName)
    assert(type(name) == "string" and name:match("%S"), "profile name is required")
    assert(not self.aceDB.profiles[name], "profile already exists")
    local source = self.aceDB.profiles[sourceName or self.aceDB:GetCurrentProfile()] or profileDefaults
    self.aceDB.profiles[name] = NormalizeProfile(GC.Utils.Copy(source), false)
    if GC.Events then GC.Events:Fire("GLADIUSRELOADED_PROFILE_LIST_CHANGED", name) end
    return self.aceDB.profiles[name]
end

function Config:SetProfile(name)
    assert(self.aceDB.profiles[name], "unknown profile: " .. tostring(name))
    self.aceDB:SetProfile(name)
end

function Config:DeleteProfile(name)
    assert(name ~= self.aceDB:GetCurrentProfile(), "the active profile cannot be deleted")
    self.aceDB:DeleteProfile(name, true)
    if GC.Events then GC.Events:Fire("GLADIUSRELOADED_PROFILE_LIST_CHANGED", name) end
end

function Config:ResetProfile()
    self.aceDB:ResetProfile()
end

function Config:CopyProfile(sourceName, destinationName)
    local source = assert(self.aceDB.profiles[sourceName], "unknown source profile: " .. tostring(sourceName))
    assert(type(destinationName) == "string" and destinationName:match("%S"), "destination profile name is required")
    self.aceDB.profiles[destinationName] = NormalizeProfile(GC.Utils.Copy(source), false)
    if GC.Events then GC.Events:Fire("GLADIUSRELOADED_PROFILE_LIST_CHANGED", destinationName) end
    return self.aceDB.profiles[destinationName]
end

function Config:ReplaceProfile(name, profile)
    assert(type(name) == "string" and name:match("%S"), "profile name is required")
    assert(type(profile) == "table", "profile data must be a table")
    self.aceDB.profiles[name] = NormalizeProfile(GC.Utils.Copy(profile), true)
    if name == self.aceDB:GetCurrentProfile() then
        self.aceDB.profile = self.aceDB.profiles[name]
        self:RefreshFacade()
        if GC.Events then GC.Events:Fire("GLADIUSRELOADED_PROFILE_CHANGED", name) end
    elseif GC.Events then
        GC.Events:Fire("GLADIUSRELOADED_PROFILE_LIST_CHANGED", name)
    end
    return self.aceDB.profiles[name]
end
