local _, GC = ...

local Events = { listeners = {}, timers = {}, rejectedNative = {},
    unavailableNative = {}, pendingNative = {}, timerSerial = 0 }
GC.Events = Events

local frame = CreateFrame("Frame")
local unpack = unpack or table.unpack

local function Dispatch(event, ...)
    local listeners = Events.listeners[event]
    if not listeners then return end
    local eventArguments = { ... }
    local snapshot = {}
    for index = 1, #listeners do snapshot[index] = listeners[index] end
    for index = 1, #snapshot do
        local entry = snapshot[index]
        if entry and entry.callback then
            local ok, err = xpcall(function()
                return entry.callback(entry.owner, event, unpack(eventArguments))
            end, geterrorhandler())
            if not ok and GC.Config and GC.Config:Get("advanced.debug") then GC:Print(err) end
        end
    end
end

-- Unit events for the arena opponents only. A unit event registered on the main
-- frame is delivered for every unit in the game -- every party member, pet and
-- nameplate in an arena -- and each delivery costs a table and a closure here
-- before the listener can throw it away. The client can filter by unit itself
-- (RegisterUnitEvent), the way sArena registers each of its rows for its own
-- unit; those events never reach Lua at all. One small frame per unit carries
-- the registrations, because a frame takes at most two units per event.
Events.ARENA_UNITS = { "arena1", "arena2", "arena3", "arena4", "arena5" }
Events.unitModes = {}
local unitFrames = {}

local function UnitFrame(unit)
    local unitFrame = unitFrames[unit]
    if not unitFrame then
        unitFrame = CreateFrame("Frame")
        unitFrame:SetScript("OnEvent", function(_, event, ...) Dispatch(event, ...) end)
        unitFrames[unit] = unitFrame
    end
    return unitFrame
end

local function RegisterOnUnits(event, units)
    for index = 1, #units do
        local unitFrame = UnitFrame(units[index])
        local ok, err = pcall(unitFrame.RegisterUnitEvent, unitFrame, event, units[index])
        if not ok then return false, err end
    end
    return true
end

local function UnregisterFromUnits(event)
    for _, unitFrame in pairs(unitFrames) do pcall(unitFrame.UnregisterEvent, unitFrame, event) end
end

local function TryRegister(event, units)
    if units then return RegisterOnUnits(event, units) end
    return pcall(frame.RegisterEvent, frame, event)
end

-- Events the client refused when they were first asked for. A refusal is not
-- always permanent: the combat log is denied while a rated match restricts
-- addons and granted again afterwards, so the request is repeated whenever the
-- client reports that its restrictions changed.
function Events:RetryPending()
    for event in pairs(self.pendingNative) do
        local ok = TryRegister(event, self.unitModes[event])
        if ok then
            self.pendingNative[event] = nil
            self.rejectedNative[event] = nil
        end
    end
end

function Events:Initialize()
    if self.initialized then return end
    self.initialized = true
    frame:SetScript("OnEvent", function(_, event, ...)
        if event == "ADDON_RESTRICTION_STATE_CHANGED" then Events:RetryPending() end
        Dispatch(event, ...)
    end)
    if self:IsNativeEventAvailable("ADDON_RESTRICTION_STATE_CHANGED") then
        pcall(frame.RegisterEvent, frame, "ADDON_RESTRICTION_STATE_CHANGED")
    end
end

function Events:Shutdown()
    local timerIDs = {}
    for id in pairs(self.timers) do timerIDs[#timerIDs + 1] = id end
    for index = 1, #timerIDs do self:CancelTimer(timerIDs[index]) end
    frame:UnregisterAllEvents()
    for _, unitFrame in pairs(unitFrames) do unitFrame:UnregisterAllEvents() end
    self.unitModes = {}
    frame:SetScript("OnUpdate", nil)
    self.listeners = {}
    self.timers = {}
    self.rejectedNative = {}
    self.unavailableNative = {}
    self.pendingNative = {}
    self.timerSerial = 0
    self.initialized = false
    if GC.UI and GC.UI.ResetRuntime then GC.UI:ResetRuntime() end
end

function Events:IsNativeEventAvailable(event)
    if C_EventUtils and C_EventUtils.IsEventValid then
        local ok, valid = pcall(C_EventUtils.IsEventValid, event)
        if ok and valid == false then return false end
    end
    return true
end

-- units is optional: a list of unit tokens (usually Events.ARENA_UNITS) the
-- listener cares about. Where every listener of an event gives a list, the
-- client filters; as soon as one listener wants every unit, the event goes back
-- to being delivered for all of them, so no listener ever misses an event.
function Events:Register(event, owner, callback, units)
    assert(type(event) == "string", "event must be a string")
    assert(type(callback) == "function", "callback must be a function")
    local listeners = self.listeners[event]
    if listeners and not event:match("^GLADIUSRELOADED_") then
        local mode = self.unitModes[event]
        if mode and not units then
            UnregisterFromUnits(event)
            self.unitModes[event] = nil
            local ok, registerError = TryRegister(event, nil)
            if not ok then
                self.rejectedNative[event] = registerError
                self.pendingNative[event] = true
            end
        elseif mode and units then
            local known, added = {}, {}
            for index = 1, #mode do known[mode[index]] = true end
            for index = 1, #units do
                if not known[units[index]] then added[#added + 1] = units[index]; mode[#mode + 1] = units[index] end
            end
            if #added > 0 then RegisterOnUnits(event, added) end
        end
    end
    if not listeners then
        if not event:match("^GLADIUSRELOADED_") then
            -- Genuinely absent on this client, unlike a passing refusal below.
            if self.unavailableNative[event] then return false, self.unavailableNative[event] end
            if not self:IsNativeEventAvailable(event) then
                local reason = "event is unavailable on this client"
                self.unavailableNative[event] = reason
                return false, reason
            end
            local mode
            if units then
                mode = {}
                for index = 1, #units do mode[index] = units[index] end
                self.unitModes[event] = mode
            end
            local ok, registerError = TryRegister(event, mode)
            if not ok then
                -- Keep the listener anyway and remember the event as pending.
                -- The refusal may be a passing restriction, and re-asking later
                -- costs nothing; the module never has to register a second time.
                self.rejectedNative[event] = registerError
                self.pendingNative[event] = true
                if GC.Config and GC.Config:Get("advanced.debug") then
                    GC:Print(("Event %s was refused for now: %s"):format(event, tostring(registerError)))
                end
            end
        end
        listeners = {}
        self.listeners[event] = listeners
    end
    for index = 1, #listeners do
        local entry = listeners[index]
        if entry.owner == owner and entry.callback == callback then return true end
    end
    listeners[#listeners + 1] = { owner = owner, callback = callback }
    return true
end

function Events:Unregister(event, owner, callback)
    local listeners = self.listeners[event]
    if not listeners then return end
    for index = #listeners, 1, -1 do
        local entry = listeners[index]
        if entry.owner == owner and (not callback or entry.callback == callback) then
            table.remove(listeners, index)
        end
    end
    if #listeners == 0 then
        self.listeners[event] = nil
        if not event:match("^GLADIUSRELOADED_") then
            if self.unitModes[event] then
                UnregisterFromUnits(event)
                self.unitModes[event] = nil
            else
                pcall(frame.UnregisterEvent, frame, event)
            end
            self.pendingNative[event] = nil
        end
    end
end

function Events:UnregisterOwner(owner)
    local events = {}
    for event in pairs(self.listeners) do events[#events + 1] = event end
    for index = 1, #events do self:Unregister(events[index], owner) end
end

function Events:Fire(event, ...)
    Dispatch(event, ...)
end

function Events:Schedule(delay, owner, callback, ...)
    assert(type(callback) == "function", "callback must be a function")
    delay = math.max(0, tonumber(delay) or 0)
    self.timerSerial = self.timerSerial + 1
    local id, args = self.timerSerial, { ... }
    local function Run()
        local timer = self.timers[id]
        if not timer then return end
        self.timers[id] = nil
        xpcall(function() callback(owner, unpack(args)) end, geterrorhandler())
    end
    local handle
    if C_Timer and C_Timer.NewTimer then
        handle = C_Timer.NewTimer(delay, Run)
    else
        handle = { cancelled = false }
        function handle:Cancel() self.cancelled = true end
        local elapsed = 0
        local timerFrame = CreateFrame("Frame")
        timerFrame:SetScript("OnUpdate", function(timerFrameSelf, delta)
            if handle.cancelled then timerFrameSelf:SetScript("OnUpdate", nil) return end
            elapsed = elapsed + delta
            if elapsed >= delay then timerFrameSelf:SetScript("OnUpdate", nil); Run() end
        end)
    end
    self.timers[id] = { owner = owner, handle = handle }
    return id
end

function Events:CancelTimer(id)
    local timer = self.timers[id]
    if not timer then return end
    if timer.handle and timer.handle.Cancel then timer.handle:Cancel() end
    self.timers[id] = nil
end

function Events:CancelOwnerTimers(owner)
    local ids = {}
    for id, timer in pairs(self.timers) do
        if timer.owner == owner then ids[#ids + 1] = id end
    end
    for index = 1, #ids do self:CancelTimer(ids[index]) end
end
