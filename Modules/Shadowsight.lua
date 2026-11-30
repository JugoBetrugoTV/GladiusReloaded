local _, GC = ...

local Shadowsight = { timers = { 0, 0 }, priority = 80 }
GC:RegisterModule("Shadowsight", Shadowsight, 80)

local SHADOWSIGHT = 34709

local function IsSoloShuffleMatch()
    if C_PvP and C_PvP.IsSoloShuffle then
        local ok, result = pcall(C_PvP.IsSoloShuffle)
        if ok and not GC.API:IsSecret(result) then return result == true end
    end
    if IsSoloShuffle then
        local ok, result = pcall(IsSoloShuffle)
        if ok and not GC.API:IsSecret(result) then return result == true end
    end
    return false
end

function Shadowsight:CreateDisplay()
    local frame = CreateFrame("Frame", nil, UIParent, BackdropTemplateMixin and "BackdropTemplate" or nil)
    frame:SetSize(250, 28)
    frame:SetPoint("TOP", UIWidgetTopCenterContainerFrame or UIParent,
        UIWidgetTopCenterContainerFrame and "BOTTOM" or "TOP", 0, UIWidgetTopCenterContainerFrame and 5 or -100)
    frame:SetFrameStrata("HIGH")
    if frame.SetBackdrop then
        frame:SetBackdrop({ bgFile = "Interface\\Buttons\\WHITE8X8", edgeFile = "Interface\\Buttons\\WHITE8X8", edgeSize = 1 })
        frame:SetBackdropColor(0.02, 0.03, 0.05, 0.88)
        frame:SetBackdropBorderColor(0.36, 0.48, 0.72, 0.92)
    end
    frame.text = GC.UI:CreateText(frame, 12, "CENTER")
    frame.text:SetPoint("CENTER")
    frame:Hide()
    self.frame = frame
end

function Shadowsight:Reset()
    if self.tickTimer then GC.Events:CancelTimer(self.tickTimer); self.tickTimer = nil end
    self.timers[1], self.timers[2] = 0, 0
    self.started = false
    if self.frame then self.frame:Hide(); self.frame.text:SetText("") end
end

function Shadowsight:Start()
    if self.started or not GC.Config:Get("shadowsight.enabled") or IsSoloShuffleMatch() then return end
    self.started = true
    local spawn = GC.Config:Get("shadowsight.spawnTime") or 95
    local now = GetTime()
    self.timers[1], self.timers[2] = now + spawn, now + spawn
    self.frame:Show()
    self:Update()
end

function Shadowsight:OnTaken()
    if not self.started then return end
    local now, reset = GetTime(), GC.Config:Get("shadowsight.resetTime") or 122
    local selected
    for index = 1, 2 do
        if self.timers[index] <= now and (not selected or self.timers[index] < self.timers[selected]) then selected = index end
    end
    if selected then self.timers[selected] = now + reset end
    self:Update()
end

function Shadowsight:Update()
    self.tickTimer = nil
    if not self.started or not GC.Config:Get("shadowsight.enabled") then self:Reset(); return end
    local now = GetTime()
    local parts = {}
    for index = 1, 2 do
        local remaining = self.timers[index] - now
        parts[index] = remaining <= 0 and "READY" or (math.ceil(remaining) .. "s")
    end
    self.frame.text:SetText(("Shadowsight  |T136155:15:15|t %s   |T136155:15:15|t %s"):format(parts[1], parts[2]))
    self.tickTimer = GC.Events:Schedule(0.2, self, function(owner) owner:Update() end)
end

function Shadowsight:OnArenaUpdate(_, _, updateReason)
    if not GC.API:IsSecret(updateReason) and updateReason == "seen" then self:Start() end
end

function Shadowsight:OnActive(_, active)
    if not active then self:Reset() end
end

function Shadowsight:OnCombatLog()
    local _, subEvent, _, _, _, _, _, _, _, _, _, spellID = CombatLogGetCurrentEventInfo()
    if GC.API:IsSecret(subEvent) or GC.API:IsSecret(spellID) or spellID ~= SHADOWSIGHT then return end
    if subEvent == "SPELL_AURA_APPLIED" or subEvent == "SPELL_CAST_SUCCESS" then self:OnTaken() end
end

function Shadowsight:OnConfigChanged(_, path)
    if type(path) ~= "string" or not path:match("^shadowsight%.") then return end
    if self.preview then self:Preview()
    elseif not GC.Config:Get("shadowsight.enabled") then self:Reset()
    elseif self.started then self:Reset(); self:Start() end
end

function Shadowsight:Preview()
    self:Reset()
    self.preview = true
    if not GC.Config:Get("shadowsight.enabled") then return end
    self.frame.text:SetText(("Shadowsight in %ds  |T136155:15:15|t  respawn %ds"):format(
        GC.Config:Get("shadowsight.spawnTime") or 95, GC.Config:Get("shadowsight.resetTime") or 122))
    self.frame:Show()
end

function Shadowsight:EndPreview()
    self.preview = false
    self:Reset()
end

function Shadowsight:OnInitialize() self:CreateDisplay() end

function Shadowsight:OnEnable()
    GC.Events:Register("ARENA_OPPONENT_UPDATE", self, self.OnArenaUpdate)
    if GC.API.isRetail then GC.Events:Register("PVP_MATCH_ACTIVE", self, self.Start) end
    if GC.API:Has("combatLog") then GC.Events:Register("COMBAT_LOG_EVENT_UNFILTERED", self, self.OnCombatLog) end
    GC.Events:Register("GLADIUSRELOADED_ARENA_ACTIVE_CHANGED", self, self.OnActive)
    GC.Events:Register("GLADIUSRELOADED_ARENA_PREP_STARTED", self, self.Reset)
    GC.Events:Register("GLADIUSRELOADED_CONFIG_CHANGED", self, self.OnConfigChanged)
end

function Shadowsight:OnDisable()
    GC.Events:UnregisterOwner(self); GC.Events:CancelOwnerTimers(self); self:Reset()
end
