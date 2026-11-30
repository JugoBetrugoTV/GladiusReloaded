local _, GC = ...

local ConflictCheck = { priority = 5 }
GC:RegisterModule("ConflictCheck", ConflictCheck, 5)

local candidates = {
    { folder = "sArena", label = "sArena" },
    { folder = "sArena_Reloaded", label = "sArena Reloaded" },
    { folder = "Gladius", label = "Gladius" },
    { folder = "GladiusEx", label = "GladiusEx" },
    { folder = "GladiusMidnight", label = "GladiusMidnight" },
    { folder = "MidnightGladius", label = "MidnightGladius" },
    { folder = "ArenaCore", label = "ArenaCore" },
    { folder = "JugoUI", label = "JugoUI" },
}

local function IsLoaded(folder)
    if C_AddOns and C_AddOns.IsAddOnLoaded then return C_AddOns.IsAddOnLoaded(folder) end
    if IsAddOnLoaded then return IsAddOnLoaded(folder) end
    return false
end

function ConflictCheck:Scan()
    local loaded = {}
    for index = 1, #candidates do
        local candidate = candidates[index]
        if IsLoaded(candidate.folder) then loaded[#loaded + 1] = candidate.label end
    end
    if #loaded == 0 then return end
    -- Repeated on entering an arena, because that is where the duplicate rows
    -- actually appear and a login-time message has long scrolled away by then.
    GC:Print("Another arena frame addon is running: " .. table.concat(loaded, ", ") .. ".")
    GC:Print("Both addons draw their own row per opponent, which looks like duplicated frames. Disable one of them.")
end

function ConflictCheck:OnArenaActive(_, active)
    if not active then return end
    self:Scan()
end

function ConflictCheck:Report()
    GC:Print(("Version %s on %s."):format(GC.version, tostring(GC.API.project)))
    local arenaFrames = GC:GetModule("ArenaFrames")
    if arenaFrames and arenaFrames.frames then
        local shown = 0
        for index = 1, #arenaFrames.frames do
            if arenaFrames.frames[index]:IsShown() then shown = shown + 1 end
        end
        GC:Print(("Rows drawn by this addon: %d of %d."):format(shown, #arenaFrames.frames))
    end
    self:Scan()
end

function ConflictCheck:OnEnable()
    -- ADDON_LOADED for Gladius Reloaded fires after all earlier alphabetical
    -- dependencies; PLAYER_LOGIN provides a reliable final scan for late addons.
    GC.Events:Register("PLAYER_LOGIN", self, self.Scan)
    GC.Events:Register("GLADIUSRELOADED_ARENA_ACTIVE_CHANGED", self, self.OnArenaActive)
    self:Scan()
end

function ConflictCheck:OnDisable()
    GC.Events:UnregisterOwner(self)
end
