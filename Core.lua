local addonName, GC = ...

GC = GC or {}
_G.GladiusReloaded = GC

GC.name = addonName or "GladiusReloaded"
GC.displayName = "Gladius Reloaded"
GC.version = "0.77.0"
GC.modules = GC.modules or {}
GC.moduleOrder = GC.moduleOrder or {}
GC.enabled = false

local moduleDependencies = {
    Absorbs = { "ArenaFrames" }, CastBar = { "ArenaFrames" }, DRTracker = { "ArenaFrames" },
    Trinket = { "ArenaFrames" }, Racials = { "ArenaFrames" }, Buffs = { "ArenaFrames" },
    Debuffs = { "ArenaFrames" }, Target = { "ArenaFrames" }, Focus = { "ArenaFrames" },
    OpponentStatus = { "ArenaFrames" }, Widgets = { "ArenaFrames" }, Range = { "ArenaFrames" },
    Spec = { "ArenaFrames" },
    AuraOverlay = { "ArenaFrames" }, PartySupport = { "ArenaFrames" },
    ArenaNameplates = { "ArenaFrames" },
    InterruptLockout = { "ArenaFrames" },
    Dispels = { "ArenaFrames" },
}

local function PrintError(message)
    local handler = geterrorhandler and geterrorhandler()
    if handler then
        handler(("%s: %s"):format(GC.name, tostring(message)))
    end
end

local function CleanupModuleRuntime(module, callOnDisable)
    local cleanupError
    if callOnDisable and module.OnDisable then
        local ok, err = pcall(module.OnDisable, module)
        if not ok then cleanupError = err end
    end
    module.enabled = false
    if GC.Events then
        if GC.Events.UnregisterOwner then
            local ok, err = pcall(GC.Events.UnregisterOwner, GC.Events, module)
            if not ok and not cleanupError then cleanupError = err end
        end
        if GC.Events.CancelOwnerTimers then
            local ok, err = pcall(GC.Events.CancelOwnerTimers, GC.Events, module)
            if not ok and not cleanupError then cleanupError = err end
        end
    end
    return cleanupError
end

function GC:Print(message)
    local prefix = "|cff7dd3fcGladius Reloaded|r"
    if DEFAULT_CHAT_FRAME then
        DEFAULT_CHAT_FRAME:AddMessage(prefix .. ": " .. tostring(message))
    end
end

function GC:RegisterModule(name, module, priority)
    assert(type(name) == "string" and name ~= "", "module name must be a non-empty string")
    assert(type(module) == "table", "module must be a table")
    assert(not self.modules[name], "module already registered: " .. name)

    module.name = name
    module.priority = tonumber(priority) or 100
    module.enabled = false
    self.modules[name] = module
    self.moduleOrder[#self.moduleOrder + 1] = module
    table.sort(self.moduleOrder, function(left, right)
        if left.priority == right.priority then
            return left.name < right.name
        end
        return left.priority < right.priority
    end)
    return module
end

function GC:GetModule(name)
    return self.modules[name]
end

function GC:EnableModule(name)
    local module = assert(self.modules[name], "unknown module: " .. tostring(name))
    if module.enabled then return true end
    if module.IsSupported then
        local ok, supported = pcall(module.IsSupported, module)
        if not ok then
            PrintError(("Failed to check support for module %s: %s"):format(name, tostring(supported)))
            return false
        end
        if not supported then return false end
    end
    for _, dependencyName in ipairs(moduleDependencies[name] or {}) do
        local dependency = self.modules[dependencyName]
        if not dependency or not dependency.enabled then
            PrintError(("Cannot enable %s because %s failed to initialize."):format(name, dependencyName))
            return false
        end
    end

    local lifecycleStarted = false
    local ok, err = pcall(function()
        if module.OnInitialize and not module.initialized then
            lifecycleStarted = true
            -- Marked before the call, not after. A module that fails partway
            -- through construction has already created frames; running its
            -- initialiser a second time would build a duplicate set and leave
            -- the first one on screen forever, frozen in whatever state it
            -- reached. Construction happens at most once per session.
            module.initialized = true
            module:OnInitialize()
        end
        if module.OnEnable then
            lifecycleStarted = true
            module.enabled = true
            module:OnEnable()
        end
        module.enabled = true
    end)
    if not ok then
        CleanupModuleRuntime(module, lifecycleStarted)
        PrintError(("Failed to enable module %s: %s"):format(name, tostring(err)))
        return false
    end
    return true
end

function GC:DisableModule(name)
    local module = self.modules[name]
    if not module or not module.enabled then return end
    local err = CleanupModuleRuntime(module, true)
    if err then
        PrintError(("Failed to disable module %s cleanly: %s"):format(name, tostring(err)))
        return false
    end
    return true
end

function GC:Initialize()
    if self.initialized then return end
    self.initialized = true
    local ok, err = pcall(function()
        self.Config:Initialize()
        self.Events:Initialize()
        if self.ArenaState and self.ArenaState.Initialize then self.ArenaState:Initialize() end

        for index = 1, #self.moduleOrder do
            local module = self.moduleOrder[index]
            local moduleConfig = self.Config:GetModule(module.name)
            if not moduleConfig or moduleConfig.enabled ~= false then
                self:EnableModule(module.name)
            end
        end
        self.enabled = true
        self.Events:Fire("GLADIUSRELOADED_READY", self.API.project, self.API.interface)
    end)
    if not ok then
        for index = #self.moduleOrder, 1, -1 do
            local module = self.moduleOrder[index]
            if module.enabled then CleanupModuleRuntime(module, true) end
        end
        if self.Events and self.Events.initialized then pcall(self.Events.Shutdown, self.Events) end
        self.enabled = false
        self.initialized = false
        error(err, 0)
    end
end

function GC:Shutdown()
    for index = #self.moduleOrder, 1, -1 do
        self:DisableModule(self.moduleOrder[index].name)
    end
    self.Events:Shutdown()
    self.enabled = false
    self.initialized = false
end

local bootstrap = CreateFrame("Frame")
bootstrap:RegisterEvent("ADDON_LOADED")
bootstrap:SetScript("OnEvent", function(frame, _, loadedAddon)
    if loadedAddon ~= GC.name then return end
    frame:UnregisterEvent("ADDON_LOADED")
    local ok, err = pcall(function() GC:Initialize() end)
    if not ok then PrintError(err) end
end)
