local _, GC = ...

local TabTarget = { priority = 80 }
GC:RegisterModule("TabTarget", TabTarget, 80)

-- Tab targets the nearest enemy, and an enemy is anything hostile: a Grounding
-- Totem, a hunter's pet, a Mirror Image. In an arena that is rarely what you
-- meant. The client ships a separate action that only ever picks enemy players,
-- so while a match is running the key is pointed at that one instead.
--
-- Nothing is written to the saved binding set. SetBinding changes the bindings
-- the client is holding right now; without SaveBindings the file on disk is
-- never touched, so the swap cannot outlive the session and cannot corrupt a
-- key layout. Whatever the key was bound to is remembered and put back exactly,
-- including "nothing at all" -- a key that had no binding gets none invented.
local SWAPS = {
    { player = "TARGETNEARESTENEMYPLAYER", any = "TARGETNEARESTENEMY" },
    { player = "TARGETPREVIOUSENEMYPLAYER", any = "TARGETPREVIOUSENEMY" },
}

local function Bindable()
    return SetBinding ~= nil and GetBindingKey ~= nil and GetBindingAction ~= nil
end

function TabTarget:IsSupported()
    return Bindable()
end

-- The keys that currently reach the plain "nearest enemy" action. Asking by
-- action rather than assuming Tab means a custom layout is handled correctly
-- and an unbound key is left alone.
function TabTarget:CollectKeys()
    local keys = {}
    for index = 1, #SWAPS do
        local swap = SWAPS[index]
        local ok, first, second = pcall(GetBindingKey, swap.any)
        if ok then
            for _, key in ipairs({ first, second }) do
                if type(key) == "string" and key ~= "" then
                    keys[#keys + 1] = { key = key, action = swap.player, restore = swap.any }
                end
            end
        end
    end
    return keys
end

function TabTarget:Apply(enable)
    if not Bindable() or not GC.Config:Get("tabTarget.enabled") then return end
    if InCombatLockdown() then
        -- SetBinding is protected in combat. Remember the intent and act the
        -- moment the client lets go; an arena starts in combat often enough
        -- that dropping the request here would mean never applying it.
        self.pending = enable
        return
    end
    self.pending = nil

    if enable then
        if self.swapped then return end
        local applied = {}
        for _, entry in ipairs(self:CollectKeys()) do
            local ok, current = pcall(GetBindingAction, entry.key)
            current = ok and current or nil
            if current ~= entry.action then
                local okSet, result = pcall(SetBinding, entry.key, entry.action)
                if okSet and result then
                    applied[#applied + 1] = { key = entry.key, previous = entry.restore }
                end
            end
        end
        if #applied > 0 then self.swapped = applied end
        return
    end

    if not self.swapped then return end
    for _, entry in ipairs(self.swapped) do
        pcall(SetBinding, entry.key, entry.previous)
    end
    self.swapped = nil
end

function TabTarget:OnActiveChanged(_, active)
    self:Apply(active and true or false)
end

function TabTarget:OnCombatEnded()
    if self.pending ~= nil then self:Apply(self.pending) end
end

function TabTarget:OnConfigChanged(_, path)
    if type(path) ~= "string" or path ~= "tabTarget.enabled" then return end
    if GC.Config:Get("tabTarget.enabled") then
        self:Apply(GC.ArenaState.active and true or false)
    else
        -- Turning the setting off has to undo the swap even though Apply now
        -- refuses to run: the keys must not stay pointed at the arena action.
        if not self.swapped or InCombatLockdown() then return end
        for _, entry in ipairs(self.swapped) do pcall(SetBinding, entry.key, entry.previous) end
        self.swapped = nil
    end
end

function TabTarget:OnEnable()
    GC.Events:Register("GLADIUSRELOADED_ARENA_ACTIVE_CHANGED", self, self.OnActiveChanged)
    GC.Events:Register("GLADIUSRELOADED_CONFIG_CHANGED", self, self.OnConfigChanged)
    GC.Events:Register("PLAYER_REGEN_ENABLED", self, self.OnCombatEnded)
    if GC.ArenaState.active then self:Apply(true) end
end

function TabTarget:OnDisable()
    GC.Events:UnregisterOwner(self)
    GC.Events:CancelOwnerTimers(self)
    self.pending = nil
    if self.swapped and not InCombatLockdown() then
        for _, entry in ipairs(self.swapped) do pcall(SetBinding, entry.key, entry.previous) end
    end
    self.swapped = nil
end
