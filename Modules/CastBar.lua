local _, GC = ...

local CastBar = { widgets = {}, active = {}, priority = 20 }
GC:RegisterModule("CastBar", CastBar, 20)

local castEvents = {
    "UNIT_SPELLCAST_START", "UNIT_SPELLCAST_STOP", "UNIT_SPELLCAST_FAILED",
    "UNIT_SPELLCAST_FAILED_QUIET", "UNIT_SPELLCAST_INTERRUPTED", "UNIT_SPELLCAST_DELAYED",
    "UNIT_SPELLCAST_INTERRUPTIBLE", "UNIT_SPELLCAST_NOT_INTERRUPTIBLE",
    "UNIT_SPELLCAST_CHANNEL_START", "UNIT_SPELLCAST_CHANNEL_STOP",
    "UNIT_SPELLCAST_CHANNEL_UPDATE",
}

local retailCastEvents = {
    "UNIT_SPELLCAST_EMPOWER_START", "UNIT_SPELLCAST_EMPOWER_UPDATE", "UNIT_SPELLCAST_EMPOWER_STOP",
}

local function SetColor(bar, color)
    bar:SetStatusBarColor(color[1], color[2], color[3], color[4] or 1)
end

local function IsKnownInterrupt(spellID, petSpell)
    if IsSpellKnownOrOverridesKnown then
        local known = IsSpellKnownOrOverridesKnown(spellID, petSpell and true or false)
        if known then return true end
    end
    if IsPlayerSpell and IsPlayerSpell(spellID) then return true end
    if IsSpellKnown and IsSpellKnown(spellID) then return true end
    return false
end

function CastBar:FindPlayerInterrupt()
    for spellID, data in pairs(GC.Spells.interrupts) do
        if IsKnownInterrupt(spellID, data.pet) then return spellID end
    end
end

function CastBar:UpdateInterruptState()
    self.interruptSpellID = self:FindPlayerInterrupt()
    if not self.interruptSpellID then
        self.interruptReady = nil
    else
        local _, duration, enabled = GC.API:GetSpellCooldown(self.interruptSpellID)
        if GC.API:IsSecret(duration) or GC.API:IsSecret(enabled) then
            self.interruptReady = nil
        else
            self.interruptReady = enabled ~= false and (tonumber(duration) or 0) <= 0
        end
    end
    self:RefreshActiveColors()
end

function CastBar:ApplyColor(widget)
    local config = GC.Config:Get("castbar")
    local color
    if widget.previewColorKind == "unavailable" then
        color = config.interruptUnavailableColor
    elseif widget.previewColorKind == "interruptible" then
        color = config.interruptibleColor
    elseif widget.previewColorKind == "channel" then
        color = config.channelColor
    elseif widget.protected then
        color = config.protectedColor
    elseif config.interruptStatus and self.interruptReady == false then
        color = config.interruptUnavailableColor
    elseif widget.channel then
        color = config.channelColor
    else
        color = config.interruptibleColor
    end
    SetColor(widget.bar, color)
end

function CastBar:RefreshActiveColors()
    for index in pairs(self.active) do
        local widget = self.widgets[index]
        if widget then self:ApplyColor(widget) end
    end
end

function CastBar:CreateWidget(index, parent)
    -- Frames cannot be destroyed; never build a second set.
    if self.widgets[index] then return end
    local config = GC.Config:Get("castbar")
    local widget = CreateFrame("Frame", nil, parent)
    widget:SetHeight(config.height)
    widget:SetPoint(config.point or "TOPLEFT", parent, config.relativePoint or "BOTTOMLEFT", config.x or 55, config.y or -4)
    widget:SetPoint(config.endPoint or "TOPRIGHT", parent, config.endRelativePoint or "BOTTOMRIGHT", config.endX or -4, config.endY or -4)
    widget:SetFrameLevel(parent:GetFrameLevel() + 12)

    widget.bar = GC.UI:CreateStatusBar(widget, config.height)
    widget.bar:SetAllPoints()

    widget.icon = widget:CreateTexture(nil, "ARTWORK")
    widget.icon:SetPoint("RIGHT", widget, "LEFT", -3, 0)
    widget.icon:SetSize(config.height, config.height)
    widget.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)

    widget.name = GC.UI:CreateText(widget, 11, "LEFT")
    widget.name:SetPoint("LEFT", 5, 0)
    widget.name:SetPoint("RIGHT", -48, 0)

    widget.time = GC.UI:CreateText(widget, 10, "RIGHT")
    widget.time:SetPoint("RIGHT", -4, 0)

    widget.spark = widget.bar:CreateTexture(nil, "OVERLAY")
    widget.spark:SetTexture("Interface\\CastingBar\\UI-CastingBar-Spark")
    widget.spark:SetBlendMode("ADD")
    widget.spark:SetSize(16, config.height * 2.1)

    widget.latency = widget.bar:CreateTexture(nil, "ARTWORK", nil, 1)
    widget.latency:SetColorTexture(0.8, 0.12, 0.12, 0.32)
    widget.latency:SetPoint("TOPRIGHT")
    widget.latency:SetPoint("BOTTOMRIGHT")

    widget.shield = widget:CreateTexture(nil, "OVERLAY")
    widget.shield:SetTexture("Interface\\CastingBar\\UI-CastingBar-Small-Shield")
    widget.shield:SetSize(config.height * 1.45, config.height * 1.45)
    widget.shield:SetPoint("CENTER", widget.icon, "CENTER", 0, 0)
    widget.shield:Hide()

    widget.index, widget.unit = index, "arena" .. index
    widget:Hide()
    self.widgets[index] = widget
    return widget
end

function CastBar:Layout(index)
    local widget = self.widgets[index]
    if not widget then return end
    local parent = GC:GetModule("ArenaFrames").frames[index]
    local config = GC.Config:Get("castbar")
    widget:ClearAllPoints()
    widget:SetPoint(config.point or "TOPLEFT", parent, config.relativePoint or "BOTTOMLEFT", config.x or 55, config.y or -4)
    widget:SetPoint(config.endPoint or "TOPRIGHT", parent, config.endRelativePoint or "BOTTOMRIGHT", config.endX or -4, config.endY or -4)
    widget:SetHeight(config.height)
    widget.bar:SetHeight(config.height)
    local texture = config.textureStyle == "GLADIUS" and "Interface\\AddOns\\GladiusReloaded\\Media\\Gladius\\Minimalist.tga"
        or config.textureStyle == "FLAT" and "Interface\\Buttons\\WHITE8X8"
        or "Interface\\TargetingFrame\\UI-StatusBar"
    widget.bar:SetStatusBarTexture(texture)
    widget.icon:ClearAllPoints()
    local iconSize = config.height * (config.iconScale or 1)
    widget.icon:SetSize(iconSize, iconSize)
    if config.iconPosition == "RIGHT" then widget.icon:SetPoint("LEFT", widget, "RIGHT", 3, 0)
    else widget.icon:SetPoint("RIGHT", widget, "LEFT", -3, 0) end
    widget.icon:SetShown(config.showIcon ~= false)
    widget.shield:ClearAllPoints()
    widget.shield:SetSize(iconSize * 1.45, iconSize * 1.45)
    widget.shield:SetPoint("CENTER", widget.icon, "CENTER", 0, 0)
    widget.spark:SetSize(16, config.height * 2.1)
    local textColor = GC.Config:Get("colors.text") or { 1, 1, 1, 1 }
    widget.name:SetTextColor(textColor[1], textColor[2], textColor[3], textColor[4] or 1)
    widget.time:SetTextColor(textColor[1], textColor[2], textColor[3], textColor[4] or 1)
end

function CastBar:Stop(index)
    local widget = self.widgets[index]
    if not widget then return end
    self.active[index] = nil
    widget:SetScript("OnUpdate", nil)
    widget:Hide()
end

function CastBar:UpdateProgress(widget)
    local nowMS = GetTime() * 1000
    local duration = widget.endMS - widget.startMS
    if duration <= 0 then self:Stop(widget.index) return end
    local value = widget.channel and (widget.endMS - nowMS) or (nowMS - widget.startMS)
    value = math.max(0, math.min(duration, value))
    widget.bar:SetMinMaxValues(0, duration)
    widget.bar:SetValue(value)
    widget.time:SetText(GC.Utils.FormatTime(widget.channel and value / 1000 or (widget.endMS - nowMS) / 1000))
    local fraction = value / duration
    widget.spark:ClearAllPoints()
    widget.spark:SetPoint("CENTER", widget.bar, "LEFT", widget.bar:GetWidth() * fraction, 0)
    if nowMS >= widget.endMS then self:Stop(widget.index) end
end

function CastBar:Start(index, cast, previewDuration)
    local widget = self.widgets[index]
    if not widget or not cast then return end
    local config = GC.Config:Get("castbar")
    if not config.enabled then self:Stop(index); return end
    local protected = false
    if not GC.API:IsSecret(cast.notInterruptible) then
        protected = cast.notInterruptible == true
    end
    local castName = "Casting"
    if not GC.API:IsSecret(cast.name) and type(cast.name) == "string" then castName = cast.name end
    local castIcon = "Interface\\Icons\\INV_Misc_QuestionMark"
    if not GC.API:IsSecret(cast.icon) and cast.icon then castIcon = cast.icon end
    local channel = false
    if not GC.API:IsSecret(cast.channel) then channel = cast.channel == true end
    widget.name:SetText(castName)
    widget.icon:SetTexture(castIcon)
    widget.icon:SetShown(config.showIcon)
    widget.shield:SetShown(protected)

    widget.protected, widget.channel = protected, channel
    self:ApplyColor(widget)

    local startMS, endMS = cast.startMS, cast.endMS
    local secretTiming = GC.API:IsSecret(startMS) or GC.API:IsSecret(endMS)
    if previewDuration then
        startMS, endMS, secretTiming = GetTime() * 1000, GetTime() * 1000 + previewDuration * 1000, false
    end

    widget.startMS, widget.endMS = startMS, endMS
    widget.latency:Hide()
    if not secretTiming and config.latency then
        local _, _, homeMS, worldMS = GetNetStats()
        local duration = math.max(1, endMS - startMS)
        local width = widget:GetWidth() * math.min(0.3, math.max(homeMS or 0, worldMS or 0) / duration)
        widget.latency:SetWidth(math.max(1, width))
        widget.latency:Show()
    end

    widget:Show()
    self.active[index] = true
    if secretTiming then
        widget.time:SetText("")
        widget.spark:Hide()
        widget:SetScript("OnUpdate", nil)
        -- The times cannot be read, so the bar cannot be driven from here. The
        -- client's duration object can be given to the bar instead, and the bar
        -- then fills or drains on its own: elapsed time for a cast, remaining
        -- time for a channel. Without it the bar can only stand full.
        local timed = false
        if widget.bar.SetTimerDuration then
            local duration = GC.API:GetUnitCastDuration(widget.unit, channel)
            if duration then
                local direction = Enum and Enum.StatusBarTimerDirection
                local immediate = Enum and Enum.StatusBarInterpolation and Enum.StatusBarInterpolation.Immediate or 0
                local timerDirection = channel and (direction and direction.RemainingTime or 1)
                    or (direction and direction.ElapsedTime or 0)
                timed = pcall(widget.bar.SetTimerDuration, widget.bar, duration, immediate, timerDirection)
            end
        end
        if not timed then
            widget.bar:SetMinMaxValues(0, 1)
            widget.bar:SetValue(1)
        end
    else
        widget.spark:Show()
        widget.elapsed = 0
        widget:SetScript("OnUpdate", function(activeWidget, elapsed)
            activeWidget.elapsed = activeWidget.elapsed + elapsed
            if activeWidget.elapsed < 0.03 then return end
            activeWidget.elapsed = 0
            self:UpdateProgress(activeWidget)
        end)
        self:UpdateProgress(widget)
    end
end

function CastBar:Refresh(index)
    local widget = self.widgets[index]
    if widget then widget.previewColorKind = nil end
    local cast = GC.API:GetUnitCast("arena" .. index)
    if cast then self:Start(index, cast) else self:Stop(index) end
end

-- Records what actually reaches the cast bar in a match, so a bar that stays
-- empty in an arena can be explained instead of guessed at: whether the cast
-- events arrive at all, what the client answers when asked for the cast, and
-- whether the bar was shown. Counters only; /gr castdebug prints them.
function CastBar:Diagnose(kind, detail)
    local diag = self.diag
    if not diag then
        diag = { events = 0, otherUnits = 0, secretUnit = 0, infoNil = 0, infoSecret = 0,
            infoPlain = 0, infoError = 0, shown = 0, notShown = 0, restricted = 0 }
        self.diag = diag
    end
    diag[kind] = (diag[kind] or 0) + 1
    if detail then diag.lastDetail = detail end
end

function CastBar:PrintDiagnosis()
    local d = self.diag
    if not d then
        GC:Print("Cast bar: no cast event has reached the addon since the last reload.")
        return
    end
    GC:Print(("Cast bar: %d arena cast events, %d for other units, %d with a secret unit."):format(
        d.events, d.otherUnits, d.secretUnit))
    GC:Print(("Cast bar: cast query answered nothing %d, secret %d, readable %d, error %d times."):format(
        d.infoNil, d.infoSecret, d.infoPlain, d.infoError))
    GC:Print(("Cast bar: shown %d, not shown %d; %d events arrived while the combat log was restricted."):format(
        d.shown, d.notShown, d.restricted))
    if d.lastDetail then GC:Print("Cast bar: last error: " .. tostring(d.lastDetail)) end
end

function CastBar:OnCastEvent(event, unit)
    if GC.API:IsSecret(unit) then self:Diagnose("secretUnit"); return end
    local index = type(unit) == "string" and tonumber(unit:match("^arena(%d+)$"))
    if not index then
        if event == "UNIT_SPELLCAST_START" then self:Diagnose("otherUnits") end
        return
    end
    self:Diagnose("events")
    if GC.API:IsCombatLogRestricted() then self:Diagnose("restricted") end
    if event == "UNIT_SPELLCAST_START" or event == "UNIT_SPELLCAST_CHANNEL_START" then
        local ok, name = pcall(UnitCastingInfo, unit)
        if not ok then self:Diagnose("infoError", name)
        elseif GC.API:IsSecret(name) then self:Diagnose("infoSecret")
        elseif name == nil and event == "UNIT_SPELLCAST_START" then self:Diagnose("infoNil")
        else self:Diagnose("infoPlain") end
    end
    if event == "UNIT_SPELLCAST_STOP" or event == "UNIT_SPELLCAST_FAILED" or event == "UNIT_SPELLCAST_FAILED_QUIET"
        or event == "UNIT_SPELLCAST_INTERRUPTED" or event == "UNIT_SPELLCAST_CHANNEL_STOP"
        or event == "UNIT_SPELLCAST_EMPOWER_STOP" then
        self:Stop(index)
    else
        self:Refresh(index)
        if event == "UNIT_SPELLCAST_START" or event == "UNIT_SPELLCAST_CHANNEL_START" then
            local widget = self.widgets[index]
            self:Diagnose(widget and widget:IsShown() and "shown" or "notShown")
        end
    end
end

function CastBar:Preview(index, spellID, duration, protected, channel, colorKind)
    local name, icon = GC.API:GetSpellInfo(spellID)
    self.widgets[index].previewColorKind = colorKind
    self:Start(index, {
        name = name or "Preview Cast", icon = icon, notInterruptible = protected,
        channel = channel, startMS = 0, endMS = 0, spellID = spellID,
    }, duration or 2.5)
end

function CastBar:OnInitialize()
    local frames = GC:GetModule("ArenaFrames").frames
    for index = 1, GC.ArenaState.maxSlots do self:CreateWidget(index, frames[index]) end
end

function CastBar:OnEnable()
    for index = 1, #castEvents do GC.Events:Register(castEvents[index], self, self.OnCastEvent, GC.Events.ARENA_UNITS) end
    if GC.API.isRetail then
        for index = 1, #retailCastEvents do GC.Events:Register(retailCastEvents[index], self, self.OnCastEvent, GC.Events.ARENA_UNITS) end
    end
    GC.Events:Register("SPELL_UPDATE_COOLDOWN", self, self.UpdateInterruptState)
    GC.Events:Register("SPELL_UPDATE_USABLE", self, self.UpdateInterruptState)
    GC.Events:Register("PLAYER_TALENT_UPDATE", self, self.UpdateInterruptState)
    GC.Events:Register("UNIT_PET", self, self.OnPetChanged, { "player" })
    if GC.API.isRetail then GC.Events:Register("TRAIT_CONFIG_UPDATED", self, self.UpdateInterruptState) end
    GC.Events:Register("GLADIUSRELOADED_CONFIG_CHANGED", self, self.OnConfigChanged)
    GC.Events:Register("GLADIUSRELOADED_FRAME_LAYOUT_UPDATED", self, self.OnFrameLayoutUpdated)
    self:UpdateInterruptState()
    for index = 1, GC.ArenaState.maxSlots do self:Refresh(index) end
end

function CastBar:OnPetChanged(_, unit)
    if unit == "player" then self:UpdateInterruptState() end
end

function CastBar:OnConfigChanged(_, path)
    if type(path) ~= "string" then return end
    if not path:match("^castbar%.") and path ~= "colors.text" then return end
    local config = GC.Config:Get("castbar")
    for index = 1, GC.ArenaState.maxSlots do
        local widget = self.widgets[index]
        self:Layout(index)
        if not config.enabled then self:Stop(index) end
        if path == "castbar.latency" and self.active[index] and not config.latency then widget.latency:Hide() end
    end
    self:RefreshActiveColors()
end

function CastBar:OnFrameLayoutUpdated()
    for index = 1, GC.ArenaState.maxSlots do self:Layout(index) end
end

function CastBar:OnDisable()
    GC.Events:UnregisterOwner(self)
    for index = 1, GC.ArenaState.maxSlots do self:Stop(index) end
end
