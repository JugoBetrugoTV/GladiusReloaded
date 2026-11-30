local _, GC = ...

local TestMode = { priority = 900, enabledPreview = false }
GC:RegisterModule("TestMode", TestMode, 900)

local PREVIEW_STRATA = "FULLSCREEN_DIALOG"
local PREVIEW_FRAME_LEVEL = 220

-- Three opponents, as in a 3v3 arena. Each one is described the way a real
-- opponent is: the fields of ArenaFrames:BuildPreviewSlot, plus the numbers the
-- row would read from the unit (health and power in percent, the power type).
local previews = {
    { name = "Aeloria", classFile = "PRIEST", raceFile = "Human", role = "HEALER", specID = 257,
        specName = "Holy", icon = 237542, health = 87, power = 64, powerToken = "MANA" },
    { name = "Stormclaw", classFile = "SHAMAN", raceFile = "Orc", role = "DAMAGER", specID = 262,
        specName = "Elemental", icon = 136048, health = 71, power = 82, powerToken = "MAELSTROM" },
    { name = "Nightveil", classFile = "ROGUE", raceFile = "NightElf", role = "DAMAGER", specID = 261,
        specName = "Subtlety", icon = 132320, health = 54, power = 43, powerToken = "ENERGY" },
}

local function ActiveModule(name)
    local module = GC:GetModule(name)
    return module and module.enabled and module or nil
end

local function CallPreview(name, method, ...)
    local module = ActiveModule(name)
    if module and type(module[method]) == "function" then return module[method](module, ...) end
end

local function VisitFrameTree(frame, callback, seen, rootLevel)
    if not frame or seen[frame] then return end
    seen[frame] = true
    callback(frame, rootLevel)
    local children = { frame:GetChildren() }
    for index = 1, #children do VisitFrameTree(children[index], callback, seen, rootLevel) end
end

function TestMode:SetPreviewLayer(enabled)
    if InCombatLockdown() then
        self.previewLayerPending = true
        return
    end
    self.previewLayerPending = nil
    local arenaFrames = GC:GetModule("ArenaFrames")
    if enabled and arenaFrames and arenaFrames.frames then
        self.previewLayers = self.previewLayers or {}
        local seen = {}
        local roots, rootSet = {}, {}
        local function AddRoot(root)
            if root and not rootSet[root] then
                rootSet[root] = true
                roots[#roots + 1] = root
            end
        end
        for index = 1, #arenaFrames.frames do AddRoot(arenaFrames.frames[index]) end

        -- Shadowsight is parented directly to UIParent instead of an arena row
        -- and therefore needs to be lifted independently.
        local shadowsight = ActiveModule("Shadowsight")
        AddRoot(shadowsight and shadowsight.frame)

        for index = 1, #roots do
            local root = roots[index]
            if root then
                local savedRoot = self.previewLayers[root]
                local rootLevel = savedRoot and savedRoot.level or root:GetFrameLevel() or 0
                VisitFrameTree(root, function(frame, originalRootLevel)
                    local saved = self.previewLayers[frame]
                    if not saved then
                        saved = {
                            strata = frame:GetFrameStrata(),
                            level = frame:GetFrameLevel() or 0,
                        }
                        self.previewLayers[frame] = saved
                    end
                    local relativeLevel = math.max(0, math.min(80, saved.level - originalRootLevel))
                    frame:SetFrameStrata(PREVIEW_STRATA)
                    frame:SetFrameLevel(PREVIEW_FRAME_LEVEL + index * 90 + relativeLevel)
                end, seen, rootLevel)
            end
        end
    elseif self.previewLayers then
        for frame, saved in pairs(self.previewLayers) do
            frame:SetFrameStrata(saved.strata or "MEDIUM")
            frame:SetFrameLevel(saved.level or 0)
        end
        self.previewLayers = nil
    end
end

function TestMode:PublishPreviewState()
    if GC.OptionsTheme and GC.OptionsTheme.RefreshPreviewState then
        GC.OptionsTheme:RefreshPreviewState(self.enabledPreview)
    end
    if GC.Events then GC.Events:Fire("GLADIUSRELOADED_PREVIEW_CHANGED", self.enabledPreview) end
end

function TestMode:RefreshPreview()
    if not self.enabledPreview then return end
    if InCombatLockdown() then
        self.previewRefreshPending = true
        return
    end
    self.previewRefreshPending = nil

    local castbar = ActiveModule("CastBar")
    local dr = ActiveModule("DRTracker")
    local trinket = ActiveModule("Trinket")
    local racials = ActiveModule("Racials")
    for index = 1, GC.ArenaState.maxSlots do
        if castbar then castbar:Stop(index) end
        if dr then dr:ClearSlot(index) end
        if trinket then trinket:Reset(index) end
        if racials then racials:Reset(index) end
        CallPreview("Buffs", "Clear", index); CallPreview("Debuffs", "Clear", index)
    end

    if not ActiveModule("ArenaFrames") then
        self.enabledPreview = false
        self:SetPreviewLayer(false)
        self:PublishPreviewState()
        return
    end
    CallPreview("ArenaFrames", "ShowPreview", previews)

    -- Every row receives the same widgets it would receive in a real match, and
    -- only those: where the client keeps arena auras from addons (Retail since
    -- 12.1.0) a real match shows no buffs, no debuffs and no class-icon auras, so
    -- the preview does not draw them either. A preview that shows more than the
    -- game ever will makes the settings look broken where they are not.
    local rows = math.min(#previews, GC.ArenaState.maxSlots)
    local castKind = self.lastChangedPath == "castbar.interruptUnavailableColor" and "unavailable" or "interruptible"
    local castSamples = { 2061, 51505, 11327 }
    local auras = GC.API:Has("arenaAuras")
    for index = 1, rows do
        CallPreview("Absorbs", "Preview", index)
        if castbar then castbar:Preview(index, castSamples[index] or 2061, 2.4 + index * 0.6, false, false, castKind) end
        if dr then dr:Preview(index) end
        if trinket then trinket:Preview(index, index == 1) end
        if racials then racials:Preview(index) end
        if auras then
            CallPreview("Buffs", "Preview", index)
            CallPreview("Debuffs", "Preview", index)
        end
        CallPreview("Dispels", "Preview", index)
        CallPreview("Widgets", "Preview", index)
        CallPreview("Spec", "Preview", index, previews[index] and previews[index].role)
        if auras then CallPreview("AuraOverlay", "Preview", index) end
    end
    -- Target and focus can only apply to one opponent each, exactly as in a match.
    CallPreview("Target", "Preview", 1); CallPreview("Focus", "Preview", 2)
    -- The lockout shares the class-icon slot with the aura sample, so it takes
    -- the last row where it can be seen on its own.
    CallPreview("InterruptLockout", "Preview", rows)
    CallPreview("OpponentStatus", "Preview", self.lastChangedPath)
    local demonstrateRange = type(self.lastChangedPath) == "string" and self.lastChangedPath:match("^range%.") ~= nil
    CallPreview("Range", "Preview", rows, demonstrateRange)
    CallPreview("Shadowsight", "Preview")
    -- The custom settings window uses FULLSCREEN_DIALOG level 100. Keep the
    -- live arena preview above it, including all child widgets, while preview
    -- mode is active. Original strata and levels are restored on exit.
    self:SetPreviewLayer(true)
end

function TestMode:EnablePreview()
    if InCombatLockdown() then GC:Print("Test mode cannot be changed during combat.") return end
    self.lastChangedPath = nil
    self.enabledPreview = true
    self:RefreshPreview()
    if not self.enabledPreview then GC:Print("Test mode is unavailable because arena frames failed to initialize."); return end
    self:PublishPreviewState()
    GC:Print("Test mode enabled.")
end

function TestMode:DisablePreview()
    if InCombatLockdown() then GC:Print("Test mode cannot be changed during combat.") return end
    self.enabledPreview = false
    local castbar = ActiveModule("CastBar")
    for index = 1, GC.ArenaState.maxSlots do
        if castbar then castbar:Stop(index) end
        CallPreview("DRTracker", "ClearSlot", index); CallPreview("Trinket", "Reset", index)
        CallPreview("Racials", "Reset", index); CallPreview("Buffs", "Clear", index)
        CallPreview("Debuffs", "Clear", index); CallPreview("Absorbs", "Refresh", index)
    end
    CallPreview("ArenaFrames", "HidePreview"); CallPreview("Target", "Refresh")
    CallPreview("Focus", "Refresh"); CallPreview("Widgets", "EndPreview")
    CallPreview("AuraOverlay", "EndPreview"); CallPreview("Range", "EndPreview")
    CallPreview("OpponentStatus", "EndPreview")
    CallPreview("Shadowsight", "EndPreview")
    CallPreview("InterruptLockout", "EndPreview")
    CallPreview("Spec", "EndPreview")
    CallPreview("Dispels", "EndPreview")
    self:SetPreviewLayer(false)
    self:PublishPreviewState()
    GC:Print("Test mode disabled.")
end

function TestMode:Toggle()
    if not self.enabled then
        if not GC:EnableModule("TestMode") then
            GC:Print("Test mode could not be initialized.")
            return
        end
    end
    if self.enabledPreview then self:DisablePreview() else self:EnablePreview() end
end


function TestMode:HandleCommand(message)
    local command = (message or ""):match("^%s*(%S*)"):lower()
    if command == "" or command == "config" or command == "options" then
        GC:GetModule("Options"):Toggle()
    elseif command == "test" then
        self:Toggle()
    elseif command == "unlock" then
        GC.Config:Set("general.locked", false)
        GC:Print("Frames unlocked.")
    elseif command == "lock" then
        GC.Config:Set("general.locked", true)
        GC:Print("Frames locked.")
    elseif command == "reset" then
        GC.Config:ResetProfile()
        GC:GetModule("ArenaFrames"):Layout()
        GC:Print("Active profile reset.")
    elseif command == "drdebug" then
        GC:GetModule("DRTracker"):PrintStatus()
    elseif command == "castdebug" then
        GC:GetModule("CastBar"):PrintDiagnosis()
    elseif command == "specdebug" then
        GC:GetModule("ArenaFrames"):PrintSpecDiagnosis()
    elseif command == "hpdebug" then
        GC:GetModule("ArenaFrames"):PrintHealthDiagnosis()
    elseif command == "diag" then
        GC:GetModule("ConflictCheck"):Report()
    else
        GC:Print("Commands: /gc, /gc config, /gc test, /gc diag, /gc drdebug, /gc castdebug, /gc specdebug, /gc hpdebug, /gc lock, /gc unlock, /gc reset")
    end
end

function TestMode:OnEnable()
    -- Test mode is runtime-only. Clear values persisted by versions before 0.2.1.
    GC.Config.profile.general.testMode = false
    SLASH_GLADIUSRELOADED1 = "/gladiusreloaded"
    SLASH_GLADIUSRELOADED2 = "/gr"
    SLASH_GLADIUSRELOADED3 = "/gc"
    SlashCmdList.GLADIUSRELOADED = function(message) self:HandleCommand(message) end
    GC.Events:Register("GLADIUSRELOADED_CONFIG_CHANGED", self, self.OnConfigChanged)
    GC.Events:Register("PLAYER_REGEN_ENABLED", self, self.OnCombatEnded)
end

function TestMode:OnCombatEnded()
    if self.enabledPreview and (self.previewRefreshPending or self.previewLayerPending) then
        self:RefreshPreview()
    elseif self.previewLayerPending then
        self:SetPreviewLayer(false)
    end
end

function TestMode:OnConfigChanged(_, path)
    if not self.enabledPreview then return end
    self.lastChangedPath = path
    if self.previewRefreshTimer then GC.Events:CancelTimer(self.previewRefreshTimer) end
    self.previewRefreshTimer = GC.Events:Schedule(0.01, self, function(owner)
        owner.previewRefreshTimer = nil
        owner:RefreshPreview()
    end)
end

function TestMode:OnDisable()
    if self.enabledPreview then self:DisablePreview() end
    GC.Events:UnregisterOwner(self)
    GC.Events:CancelOwnerTimers(self)
    SlashCmdList.GLADIUSRELOADED = nil
end
