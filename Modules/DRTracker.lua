local _, GC = ...

local DRTracker = {
    states = {}, widgets = {}, retailTrays = {}, retailTrayIndex = {},
    retailMirrors = {}, retailItemMirrors = {}, priority = 30,
}
GC:RegisterModule("DRTracker", DRTracker, 30)

local categoryOrder = {
    "stun", "incapacitate", "disorient", "fear", "cyclone", "silence", "root",
    "disarm", "mindcontrol", "horror", "randomstun", "randomroot", "knockback",
    "charge", "scatter", "counterattack", "chastise", "kidneyshot",
    "unstableaffliction", "deathcoil",
}
-- Fixed PvP category icons. Keep these stable instead of replacing them with
-- the icon of the last spell that triggered the category.
local categoryIcons = {
    stun = 132092, incapacitate = 136100, silence = 136100, disorient = 136183,
    fear = 136183, cyclone = 136022, root = 136100, knockback = 132154,
    disarm = 132343, mindcontrol = 136206, horror = 237568,
    randomstun = 133477, randomroot = 135852,
    charge = 132337, scatter = 132153, counterattack = 132336,
    chastise = 135886, kidneyshot = 132298,
    unstableaffliction = 136228, deathcoil = 136145,
}
local RETAIL_GREEN = CreateColor and CreateColor(0, 1, 0, 1)
local RETAIL_RED = CreateColor and CreateColor(1, 0, 0, 1)
local function SafeNumber(value)
    if GC.API:IsSecret(value) then return nil end
    return tonumber(value)
end

local function NewState()
    return {
        level = 0, active = 0, resetAt = 0, timerID = nil, timerKind = nil,
        cooldownStart = 0, cooldownDuration = 0, spellID = nil,
    }
end

local function IsPreviewActive()
    local testMode = GC:GetModule("TestMode")
    return testMode and testMode.enabledPreview == true
end

function DRTracker:RetailSystemSupported()
    if not GC.API.isRetail or not C_SpellDiminish or not C_SpellDiminish.IsSystemSupported then return false end
    local ok, supported = pcall(C_SpellDiminish.IsSystemSupported)
    if not ok or GC.API:IsSecret(supported) then return false end
    return supported == true
end

function DRTracker:EnsureRetailUI()
    if not self:RetailSystemSupported() then return false end
    -- Never force Blizzard's arena UI into existence. Entering Edit Mode from
    -- addon code taints every layout system it manages, including the action
    -- bars. That taint stays invisible until protected code rebuilds those
    -- bars, for example when Mind Control returns control to the player, and
    -- then leaves the interface unclickable. Instead only hook
    -- SpellDiminishStatusTrayItemMixin and wait for Blizzard to build its own
    -- frames; InstallRetailHook does that, and the arena events already retry
    -- attaching until the trays appear.
    if not _G.SpellDiminishStatusTrayItemMixin and not self.retailUILoadAttempted
        and not InCombatLockdown() and C_AddOns and C_AddOns.LoadAddOn then
        self.retailUILoadAttempted = true
        pcall(C_AddOns.LoadAddOn, "Blizzard_SpellDiminishUI")
    end
    return _G.SpellDiminishStatusTrayMixin ~= nil
end

function DRTracker:GetBlizzardArenaTray(index)
    -- Read-only: Blizzard builds these members itself while its arena frames are
    -- enabled. Generating them from here would taint protected unit frames.
    local member = _G["CompactArenaFrameMember" .. index]
    if not member then
        local compactArena = _G.CompactArenaFrame
        member = compactArena and compactArena.memberUnitFrames and compactArena.memberUnitFrames[index]
    end
    return member and member.SpellDiminishStatusTray or nil
end

-- Changing a player's client settings without telling them is not acceptable,
-- and an earlier version of this addon did exactly that. Each change is now
-- reported once, so anything this addon altered can be found and undone.
function DRTracker:EnableRetailCVars()
    if InCombatLockdown() then return end
    local reader = C_CVar and C_CVar.GetCVar or GetCVar
    local writer = C_CVar and C_CVar.SetCVar or SetCVar
    if not reader or not writer then return end
    for setting, wanted in pairs({
        spellDiminishPVPEnemiesEnabled = "1",
        spellDiminishPVPOnlyTriggerableByMe = "0",
    }) do
        local okRead, current = pcall(reader, setting)
        if okRead and current ~= nil and tostring(current) ~= wanted then
            if pcall(writer, setting, wanted) then
                GC:Print(("Changed the game setting %s to %s so enemy diminishing returns can be read."):format(setting, wanted))
            end
        end
    end
end

-- No combat guard here on purpose. Reading Blizzard's tray and hooking it are
-- both allowed in combat; the only part that is not is the CVar write, and that
-- guards itself. Refusing to attach during combat meant refusing for the whole
-- length of an arena, which is the one place these icons are for: whether they
-- appeared came down to whether the tray happened to exist during the seconds
-- before the gates opened.
function DRTracker:AttachRetailTray(index)
    if not self:EnsureRetailUI() then return nil end
    local tray = self:GetBlizzardArenaTray(index)
    if type(tray) ~= "table" or GC.API:IsSecret(tray) then return nil end

    self:EnableRetailCVars()
    -- Kept alive under our own row, see API:ClaimBlizzardPart. In combat the
    -- claim waits for the end of it, like the settings write.
    local row = GC:GetModule("ArenaFrames").frames[index]
    if row and not GC.API:ClaimBlizzardPart(tray, row) and InCombatLockdown() then
        self.retailAttachPending = true
    end
    if self.retailTrays[index] ~= tray then
        local previous = self.retailTrays[index]
        if previous then self.retailTrayIndex[previous] = nil end
        self.retailTrays[index] = tray
    end
    self.retailTrayIndex[tray] = index

    -- Observe Blizzard's protected tray without reparenting or mutating it. This
    -- keeps the Retail DR mirror out of the protected execution path.
    local okChildren, children = pcall(function() return { tray:GetChildren() } end)
    if okChildren and children then
        for _, item in ipairs(children) do self:HookRetailItem(index, item) end
    end
    self:Reflow(index)
    return tray
end

function DRTracker:AttachRetailTrays()
    if not self:RetailSystemSupported() then return false end
    -- Only the settings write waits for combat to end; the attach itself goes
    -- ahead. The pending flag survives so the write is retried afterwards.
    self.retailAttachPending = InCombatLockdown() and true or false
    self:EnableRetailCVars()
    -- Make the mixin available before hooking, so the very first attach can
    -- already observe items Blizzard creates afterwards.
    self:EnsureRetailUI()
    self:InstallRetailHook()
    local attached = false
    for index = 1, GC.ArenaState.maxSlots do
        if self:AttachRetailTray(index) then attached = true end
    end
    return attached
end

function DRTracker:ScheduleRetailAttach(delay)
    if not self:RetailSystemSupported() then return end
    if self.retailAttachTimer then GC.Events:CancelTimer(self.retailAttachTimer) end
    self.retailAttachTimer = GC.Events:Schedule(delay or 0.2, self, function(owner)
        owner.retailAttachTimer = nil
        owner:AttachRetailTrays()
    end)
end

function DRTracker:GetState(index, category)
    self.states[index] = self.states[index] or {}
    self.states[index][category] = self.states[index][category] or NewState()
    return self.states[index][category]
end

-- Size, frame, text and spiral of one icon, from the settings.
function DRTracker:StyleIcon(icon, config)
    local font = GC.Config:Get("fonts.face") or "Fonts\\FRIZQT__.TTF"
    icon:SetSize(config.iconSize, config.iconSize)
    GC.UI:SetIconBorderSize(icon, config.borderStyle == "NONE" and 0 or (config.borderSize or 2))
    icon.timer.baseSize = config.timerSize or 15
    icon.timer.forceOutline = "OUTLINE"
    GC.UI:SetFont(icon.timer, font, icon.timer.baseSize, "OUTLINE")
    if icon.cooldown.SetReverse then icon.cooldown:SetReverse(config.reverse == true) end
    if icon.cooldown.SetDrawSwipe then icon.cooldown:SetDrawSwipe(config.showCooldown) end
end

-- nil while the frame follows the severity; a colour when the setting fixes it.
function DRTracker:BorderOverride()
    local style = GC.Config:Get("dr.borderStyle")
    if style == "BLACK" then return { 0, 0, 0, 1 } end
    if style == "NONE" then return { 0, 0, 0, 0 } end
    return nil
end

function DRTracker:CategoryEnabled(category)
    local categories = GC.Config:Get("dr.categories")
    return type(categories) ~= "table" or categories[category] ~= false
end

-- The time text takes the severity colour when asked to; otherwise it is white.
function DRTracker:ColorTimer(icon, immune)
    if not icon or not icon.timer then return end
    local timer = icon.timer
    if GC.Config:Get("dr.colorTimer") ~= true then
        timer:SetTextColor(1, 1, 1, 1)
        if timer.SetVertexColor then timer:SetVertexColor(1, 1, 1, 1) end
        return
    end
    if GC.API:IsSecret(immune) then
        if timer.SetVertexColorFromBoolean and RETAIL_RED and RETAIL_GREEN then
            timer:SetTextColor(1, 1, 1, 1)
            pcall(timer.SetVertexColorFromBoolean, timer, immune, RETAIL_RED, RETAIL_GREEN)
        end
    elseif immune then
        timer:SetTextColor(1, 0.18, 0.16, 1)
    else
        timer:SetTextColor(0.2, 1, 0.45, 1)
    end
end

function DRTracker:CreateWidgets(index, parent)
    local config = GC.Config:Get("dr")
    local widgets = {}
    for order = 1, #categoryOrder do
        local category = categoryOrder[order]
        local widget = GC.UI:CreateCooldownIcon(parent, config.iconSize)
        widget:SetFrameLevel(parent:GetFrameLevel() + 12)
        if widget.gloss then widget.gloss:Hide() end
        widget.texture:SetTexture(categoryIcons[category])
        widget.count:ClearAllPoints()
        widget.count:SetPoint("TOPRIGHT", -2, -2)
        widget.count:SetTextColor(1, 1, 1, 1)
        widget.category = category
        widgets[category] = widget
    end
    self.widgets[index] = widgets
    self.retailMirrors[index] = self.retailMirrors[index] or {}
    self:Layout(index)
end

function DRTracker:CreateRetailMirror(index)
    local parent = GC:GetModule("ArenaFrames").frames[index]
    if not parent then return nil end
    local config = GC.Config:Get("dr")
    local mirror = GC.UI:CreateCooldownIcon(parent, config.iconSize or 30)
    mirror:SetFrameLevel(parent:GetFrameLevel() + 22)
    if mirror.gloss then mirror.gloss:Hide() end
    mirror.count:ClearAllPoints()
    mirror.count:SetPoint("BOTTOMRIGHT", 3, -3)
    mirror.count:SetText("\194\189")
    mirror.count:SetTextColor(0, 1, 0, 1)
    mirror.immuneText = GC.UI:CreateText(mirror, config.fontSize or 13, "RIGHT")
    mirror.immuneText:SetPoint("BOTTOMRIGHT", 3, -3)
    mirror.immuneText:SetText("%")
    mirror.immuneText:SetTextColor(1, 0, 0, 1)
    mirror.immuneText:SetAlpha(0)
    mirror.immune = false
    mirror.index = index
    self:StyleIcon(mirror, config)
    self.retailMirrors[index][#self.retailMirrors[index] + 1] = mirror
    return mirror
end

function DRTracker:SetRetailSeverity(mirror, immune)
    if not mirror then return end
    mirror.immune = immune
    local showSeverity = GC.Config:Get("dr.showPercent") ~= false
    local override = self:BorderOverride()
    self:ColorTimer(mirror, immune)
    if GC.API:IsSecret(immune) then
        if not showSeverity then
            mirror.count:SetAlpha(0)
            mirror.immuneText:SetAlpha(0)
        elseif mirror.count.SetAlphaFromBoolean and mirror.immuneText.SetAlphaFromBoolean then
            mirror.count:SetAlphaFromBoolean(immune, 0, showSeverity and 1 or 0)
            mirror.immuneText:SetAlphaFromBoolean(immune, showSeverity and 1 or 0, 0)
        end
        if override then
            if mirror.border.SetVertexColor then mirror.border:SetVertexColor(1, 1, 1, 1) end
            GC.UI:SetIconBorder(mirror, override)
        elseif mirror.border.SetVertexColorFromBoolean and RETAIL_RED and RETAIL_GREEN then
            mirror.border:SetColorTexture(1, 1, 1, 1)
            mirror.border:SetVertexColorFromBoolean(immune, RETAIL_RED, RETAIL_GREEN)
        end
        return
    end
    if mirror.border.SetVertexColor then mirror.border:SetVertexColor(1, 1, 1, 1) end
    if immune then
        mirror.count:SetAlpha(0); mirror.immuneText:SetAlpha(showSeverity and 1 or 0)
        GC.UI:SetIconBorder(mirror, override or { 1, 0, 0, 1 })
    else
        mirror.count:SetAlpha(showSeverity and 1 or 0); mirror.immuneText:SetAlpha(0)
        GC.UI:SetIconBorder(mirror, override or { 0, 1, 0, 1 })
    end
end

function DRTracker:ShowRetailMirror(mirror)
    if not mirror then return end
    mirror.active = true
    mirror:Show()
    self:Reflow(mirror.index)
end

function DRTracker:ArmRetailMirror(mirror, duration, startTime, timerKind)
    if not mirror then return end
    if mirror.resetTimer then GC.Events:CancelTimer(mirror.resetTimer) end
    duration = math.max(0.1, SafeNumber(duration) or self:GetResetDuration())
    startTime = SafeNumber(startTime) or GetTime()
    local remaining = (startTime + duration) - GetTime()
    if remaining <= 0 then return false end
    mirror.cooldownStart = startTime
    mirror.cooldownDuration = duration
    mirror.resetAt = startTime + duration
    mirror.timerKind = timerKind or "reset"
    GC.UI:SetCooldown(mirror, startTime, duration, GC.Config:Get("dr.showCooldown"))
    self:ShowRetailMirror(mirror)
    mirror.resetTimer = GC.Events:Schedule(remaining, self, function(owner)
        mirror.resetTimer = nil
        mirror.timerKind = nil
        mirror.cooldownStart, mirror.cooldownDuration, mirror.resetAt = 0, 0, 0
        mirror.active = false
        GC.UI:ClearCooldown(mirror.cooldown)
        mirror:Hide()
        owner:Reflow(mirror.index)
    end)
    return true
end

function DRTracker:SyncRetailCooldown(mirror, sourceCooldown)
    if not mirror or not sourceCooldown or not sourceCooldown.GetCooldownTimes then return false end
    local ok, startMS, durationMS = pcall(sourceCooldown.GetCooldownTimes, sourceCooldown)
    startMS, durationMS = ok and SafeNumber(startMS) or nil, ok and SafeNumber(durationMS) or nil
    if not startMS or not durationMS or startMS <= 0 or durationMS <= 0 then return false end
    return self:ArmRetailMirror(mirror, durationMS / 1000, startMS / 1000, "reset")
end

-- Blizzard's tray is read, never trusted to be readable. In a restricted match
-- the entries themselves, and the answer to "is it shown", can arrive as
-- secrets; a method call on a secret table or a truth test on a secret boolean
-- raises an error. Both questions go through these two helpers so that an
-- unreadable answer counts as "not available" instead of failing.
local function ReadableFrame(frame)
    return type(frame) == "table" and not GC.API:IsSecret(frame)
end

local function ShownNow(frame)
    if not ReadableFrame(frame) or not frame.IsShown then return false end
    local ok, shown = pcall(frame.IsShown, frame)
    if not ok or GC.API:IsSecret(shown) then return false end
    return shown and true or false
end

function DRTracker:HookRetailItem(index, item)
    if not ReadableFrame(item) or not ReadableFrame(item.Icon) then return end
    local existing = self.retailItemMirrors[item]
    if existing then
        existing.index = index
        if self.enabled then
            if ShownNow(item) then
                self:ShowRetailMirror(existing)
                if not self:SyncRetailCooldown(existing, item.Cooldown) and GC.Config:Get("dr.instantCooldown") then
                    self:ArmRetailMirror(existing, self:GetResetDuration() + 4, nil, "instant")
                end
            end
        end
        return
    end
    local mirror = self:CreateRetailMirror(index)
    if not mirror then return end
    self.retailItemMirrors[item] = mirror
    mirror.blizzardItem = item
    mirror.texture:SetTexture(item.Icon:GetTexture())

    hooksecurefunc(item.Icon, "SetTexture", function(_, texture)
        if self.enabled then pcall(mirror.texture.SetTexture, mirror.texture, texture) end
    end)
    hooksecurefunc(item, "Show", function()
        if not self.enabled then return end
        self:SetRetailSeverity(mirror, false)
        self:ShowRetailMirror(mirror)
        if GC.Config:Get("dr.instantCooldown") and not mirror.resetTimer then
            self:ArmRetailMirror(mirror, self:GetResetDuration() + 4, nil, "instant")
        end
    end)
    hooksecurefunc(item, "Hide", function()
        if not self.enabled then return end
        if not mirror.resetTimer then mirror.active = false; mirror:Hide(); self:Reflow(index) end
    end)
    if item.Cooldown then
        hooksecurefunc(item.Cooldown, "SetCooldown", function()
            if not self.enabled then return end
            if not self:SyncRetailCooldown(mirror, item.Cooldown) then
                self:ArmRetailMirror(mirror, self:GetResetDuration(), nil, "reset")
            end
        end)
        if item.Cooldown.SetCooldownFromDurationObject then
            pcall(hooksecurefunc, item.Cooldown, "SetCooldownFromDurationObject", function()
                if not self.enabled then return end
                if not self:SyncRetailCooldown(mirror, item.Cooldown) then
                    self:ArmRetailMirror(mirror, self:GetResetDuration(), nil, "reset")
                end
            end)
        end
    end
    if item.ImmunityIndicator then
        hooksecurefunc(item.ImmunityIndicator, "SetShown", function(_, shown)
            if not self.enabled then return end
            self:SetRetailSeverity(mirror, shown)
            self:ShowRetailMirror(mirror)
            if GC.Config:Get("dr.instantCooldown") and not mirror.resetTimer then
                self:ArmRetailMirror(mirror, self:GetResetDuration() + 4, nil, "instant")
            end
        end)
    end
    if self.enabled and ShownNow(item) then
        self:ShowRetailMirror(mirror)
        if not self:SyncRetailCooldown(mirror, item.Cooldown) and GC.Config:Get("dr.instantCooldown") then
            self:ArmRetailMirror(mirror, self:GetResetDuration() + 4, nil, "instant")
        end
    end
end

function DRTracker:InstallRetailHook()
    if self.retailHookInstalled or not hooksecurefunc or not _G.SpellDiminishStatusTrayItemMixin then return end
    self.retailHookInstalled = true
    -- In a restricted match the client hands these hooks the tray entry as a
    -- secret table. Indexing it, calling a method on it or using it as a table
    -- key raises an error -- and UpdateState fires constantly, so one unguarded
    -- line produced hundreds of errors per arena. Anything secret is skipped
    -- before it is touched; the body additionally runs protected, so no future
    -- restriction can turn this observer into an error stream again.
    local function Readable(item)
        return type(item) == "table" and not GC.API:IsSecret(item)
    end
    local function Follow(item)
        if not self.enabled or not Readable(item) then return end
        pcall(function()
            local tray = item:GetParent()
            if not tray or GC.API:IsSecret(tray) then return end
            local index = self.retailTrayIndex[tray]
            if index then self:HookRetailItem(index, item) end
        end)
    end
    -- SetCategoryInfo alone is not enough. It says which category an entry
    -- stands for, but the level of an entry that already exists is refreshed
    -- through UpdateState, and Reset clears one -- neither of which was being
    -- followed. A second application against the same opponent therefore often
    -- changed nothing on our side, which is why the tracker seemed to show
    -- diminishing returns only sometimes. All three are treated the same way:
    -- as a reason to re-read the entry, never as data to interpret, so nothing
    -- here depends on the shape of a state structure Blizzard does not document.
    hooksecurefunc(_G.SpellDiminishStatusTrayItemMixin, "SetCategoryInfo", Follow)
    if _G.SpellDiminishStatusTrayItemMixin.UpdateState then
        hooksecurefunc(_G.SpellDiminishStatusTrayItemMixin, "UpdateState", Follow)
    end
    if _G.SpellDiminishStatusTrayItemMixin.Reset then
        hooksecurefunc(_G.SpellDiminishStatusTrayItemMixin, "Reset", function(item)
            if not self.enabled or not Readable(item) then return end
            pcall(function()
                local mirror = self.retailItemMirrors[item]
                if not mirror or mirror.resetTimer then return end
                mirror.active = false
                mirror:Hide()
                self:Reflow(mirror.index)
            end)
        end)
    end
end

function DRTracker:Layout(index)
    local config = GC.Config:Get("dr")
    local font = GC.Config:Get("fonts.face") or "Fonts\\FRIZQT__.TTF"
    local outline = GC.Config:Get("fonts.outline") or "OUTLINE"
    local widgets = self.widgets[index]
    if not widgets then return end
    for _, category in ipairs(categoryOrder) do
        local widget = widgets[category]
        widget:ClearAllPoints()
        widget.count.baseSize = config.fontSize or 13
        GC.UI:SetFont(widget.count, font, widget.count.baseSize, outline)
        self:StyleIcon(widget, config)
        if not config.enabled then widget:Hide() end
    end
    for _, mirror in ipairs(self.retailMirrors[index] or {}) do
        GC.UI:SetFont(mirror.count, font, config.fontSize or 13, outline)
        GC.UI:SetFont(mirror.immuneText, font, config.fontSize or 13, outline)
        self:StyleIcon(mirror, config)
        if not config.enabled then mirror:Hide() end
    end
    self:Reflow(index)
end

function DRTracker:GetAnchor(index)
    local target = GC.Config:Get("dr.anchorTarget") or "RACIAL"
    local racials = GC:GetModule("Racials")
    local racial = racials and racials.widgets[index]
    if target == "RACIAL" and GC.Config:Get("racials.enabled") and racial and racial:IsShown() then return racial end
    local trinkets = GC:GetModule("Trinket")
    local trinket = trinkets and trinkets.widgets[index]
    if target ~= "FRAME" and GC.Config:Get("trinket.enabled") and trinket and trinket:IsShown() then return trinket end
    return GC:GetModule("ArenaFrames"):GetLeadAnchor(index)
end

-- For each growth direction: the point of the new icon, the point of the
-- previous icon it hangs on, and the step along x and y.
local GROWTH = {
    LEFT  = { "RIGHT", "LEFT", -1, 0 },
    RIGHT = { "LEFT", "RIGHT", 1, 0 },
    UP    = { "BOTTOM", "TOP", 0, 1 },
    DOWN  = { "TOP", "BOTTOM", 0, -1 },
}

local function PlaceIcon(widget, previous, anchor, config)
    widget:ClearAllPoints()
    if previous then
        local grow, spacing = GROWTH[config.growth] or GROWTH.LEFT, config.spacing or 4
        widget:SetPoint(grow[1], previous, grow[2], grow[3] * spacing, grow[4] * spacing)
    else
        local gap = config.anchorGap or 7
        local x, y = config.offsetX or 0, config.offsetY or 0
        widget:SetPoint(config.point or "RIGHT", anchor, config.relativePoint or "LEFT",
            x + ((config.point == "LEFT") and gap or -gap), y)
    end
end

function DRTracker:Reflow(index)
    local config = GC.Config:Get("dr")
    local anchor, previous, visible = self:GetAnchor(index), nil, 0
    local widgets = self.widgets[index]
    if not anchor or not widgets then return end

    local mirrors = self.retailMirrors[index] or {}
    local hasRetailMirror = false
    if GC.API.isRetail and not IsPreviewActive() then
        for _, mirror in ipairs(mirrors) do
            if mirror.active then hasRetailMirror = true; break end
        end
    end
    if hasRetailMirror then
        for _, category in ipairs(categoryOrder) do widgets[category]:Hide() end
        for _, mirror in ipairs(mirrors) do
            if mirror.active and visible < config.maxIcons then
                PlaceIcon(mirror, previous, anchor, config)
                mirror:SetShown(config.enabled)
                previous, visible = mirror, visible + 1
            else
                mirror:ClearAllPoints()
                mirror:Hide()
            end
        end
        return
    end
    for _, category in ipairs(categoryOrder) do
        local widget = widgets[category]
        local state = self:GetState(index, category)
        local shouldShow = config.enabled and state.level > 0 and visible < config.maxIcons
        if shouldShow then
            PlaceIcon(widget, previous, anchor, config)
            widget:Show()
            previous, visible = widget, visible + 1
        else
            widget:ClearAllPoints()
            widget:Hide()
        end
    end
end

function DRTracker:Render(index, category)
    local state = self:GetState(index, category)
    local widget = self.widgets[index] and self.widgets[index][category]
    if not widget then return end
    local config = GC.Config:Get("dr")
    if not config.enabled or state.level == 0 then widget:Hide(); self:Reflow(index); return end
    local multiplier = GC.DiminishingReturns:GetMultiplier(state.level, category)
    -- Derived from the real multiplier so a client that is already immune never
    -- displays a quarter-duration marker.
    local severityText = multiplier >= 0.5 and "\194\189" or multiplier >= 0.25 and "\194\188" or "%"
    widget.count:SetText(config.showPercent and severityText or "")
    widget.texture:SetDesaturated(multiplier == 0)
    widget:SetAlpha(state.active > 0 and 1 or 0.82)
    local borderColor = multiplier >= 0.5 and { 0.20, 0.95, 0.45, 1 }
        or multiplier >= 0.25 and { 1, 0.68, 0.12, 1 }
        or { 1, 0.18, 0.16, 1 }
    GC.UI:SetIconBorder(widget, self:BorderOverride() or borderColor)
    self:ColorTimer(widget, multiplier == 0)
    self:Reflow(index)
end

function DRTracker:Reset(index, category)
    local state = self:GetState(index, category)
    local widget = self.widgets[index] and self.widgets[index][category]
    if not widget then return end
    if state.timerID then GC.Events:CancelTimer(state.timerID) end
    state.level, state.active, state.resetAt, state.timerID = 0, 0, 0, nil
    state.timerKind, state.cooldownStart, state.cooldownDuration, state.spellID = nil, 0, 0, nil
    GC.UI:ClearCooldown(widget.cooldown)
    widget:Hide()
    self:Reflow(index)
end

function DRTracker:GetResetDuration(category)
    local configured = tonumber(GC.Config:Get("dr.reset"))
    return configured and configured > 0 and configured or GC.DiminishingReturns:GetResetTime(category)
end

function DRTracker:GetAuraDuration(index, spellID)
    local slot = GC.ArenaState:Get(index)
    if not slot or not slot.unit or not spellID then return nil end
    local found
    GC.API:ForEachAura(slot.unit, "HARMFUL", function(aura)
        local auraSpellID, duration = aura.spellId, aura.duration
        if GC.API:IsSecret(auraSpellID) or GC.API:IsSecret(duration) then return end
        if auraSpellID == spellID and type(duration) == "number" and duration > 0 then
            found = duration
            return false
        end
    end)
    return found
end

function DRTracker:ArmReset(index, category, duration, timerKind)
    local state = self:GetState(index, category)
    if state.timerID then GC.Events:CancelTimer(state.timerID) end
    duration = math.max(0.1, duration or self:GetResetDuration())
    state.cooldownStart = GetTime()
    state.cooldownDuration = duration
    state.resetAt = state.cooldownStart + duration
    state.timerKind = timerKind or "reset"
    local widget = self.widgets[index][category]
    GC.UI:SetCooldown(widget, state.cooldownStart, duration, GC.Config:Get("dr.showCooldown"))
    state.timerID = GC.Events:Schedule(duration, self, function(owner)
        owner:Reset(index, category)
    end)
end

function DRTracker:ScheduleReset(index, category)
    self:ArmReset(index, category, self:GetResetDuration(), "reset")
end

function DRTracker:StartInstantCooldown(index, category, spellID)
    if not GC.Config:Get("dr.instantCooldown") then return end
    local auraDuration = self:GetAuraDuration(index, spellID)
    if auraDuration then self:ArmReset(index, category, auraDuration + self:GetResetDuration(), "instant") end
end

function DRTracker:Apply(index, category, spellID)
    if not self:CategoryEnabled(category) then return end
    local state = self:GetState(index, category)
    if state.timerID then GC.Events:CancelTimer(state.timerID); state.timerID = nil end
    state.level = GC.DiminishingReturns:GetNextLevel(state.level, category)
    state.active = state.active + 1
    state.spellID = spellID
    local widget = self.widgets[index][category]
    widget.texture:SetTexture(categoryIcons[category])
    GC.UI:ClearCooldown(widget.cooldown)
    self:StartInstantCooldown(index, category, spellID)
    self:Render(index, category)
end

function DRTracker:Refresh(index, category, spellID)
    if not self:CategoryEnabled(category) then return end
    local state = self:GetState(index, category)
    state.level = GC.DiminishingReturns:GetNextLevel(state.level, category)
    state.active = math.max(1, state.active)
    state.spellID = spellID
    self:StartInstantCooldown(index, category, spellID)
    self:Render(index, category)
end

function DRTracker:Remove(index, category)
    local state = self:GetState(index, category)
    state.active = math.max(0, state.active - 1)
    if state.active == 0 and state.level > 0 then self:ScheduleReset(index, category) end
    self:Render(index, category)
end

function DRTracker:OnCombatLog()
    local _, subEvent, _, _, _, _, _, destinationGUID, _, _, _, spellID = CombatLogGetCurrentEventInfo()
    if GC.API:IsSecret(subEvent) or GC.API:IsSecret(destinationGUID) or GC.API:IsSecret(spellID) then return end
    if subEvent ~= "SPELL_AURA_APPLIED" and subEvent ~= "SPELL_AURA_REFRESH"
        and subEvent ~= "SPELL_AURA_REMOVED" and subEvent ~= "SPELL_AURA_BROKEN"
        and subEvent ~= "SPELL_AURA_BROKEN_SPELL" then return end
    local slot = GC.ArenaState:GetByGUID(destinationGUID)
    local category = GC.DiminishingReturns:GetCategory(spellID)
    if not slot or not category then return end
    -- Keep the readable combat-log path as a fallback. Retail secret values are
    -- rejected above; when readable, this also covers the short window before
    -- Blizzard's protected DR items have been created and hooked.
    if subEvent == "SPELL_AURA_REMOVED" or subEvent == "SPELL_AURA_BROKEN" or subEvent == "SPELL_AURA_BROKEN_SPELL" then
        self:Remove(slot.index, category)
    elseif subEvent == "SPELL_AURA_APPLIED" then
        self:Apply(slot.index, category, spellID)
    else
        self:Refresh(slot.index, category, spellID)
    end
end

function DRTracker:ClearSlot(index)
    for _, category in ipairs(categoryOrder) do self:Reset(index, category) end
    for _, mirror in ipairs(self.retailMirrors[index] or {}) do
        if mirror.resetTimer then GC.Events:CancelTimer(mirror.resetTimer); mirror.resetTimer = nil end
        mirror.active = false
        mirror.immune = false
        mirror.timerKind = nil
        mirror.cooldownStart, mirror.cooldownDuration, mirror.resetAt = 0, 0, 0
        GC.UI:ClearCooldown(mirror.cooldown)
        mirror:Hide()
    end
end

function DRTracker:OnSlotCleared(_, slot)
    if not slot then return end
    self:ClearSlot(slot.index)
end

function DRTracker:OnSlotUpdated(_, slot)
    if not slot or not self:RetailSystemSupported() then return end
    if not self.retailTrays[slot.index] then self:ScheduleRetailAttach(0.05) end
end

function DRTracker:Preview(index)
    local samples = {
        { "stun", 853 }, { "incapacitate", 118 }, { "fear", 8122 },
        { "silence", 15487 }, { "root", 339 }, { "disarm", 676 },
        { "mindcontrol", 605 }, { "horror", 6789 },
    }
    for sampleIndex, sample in ipairs(samples) do
        if sampleIndex <= (GC.Config:Get("dr.maxIcons") or 5) then
            self:Apply(index, sample[1], sample[2])
            self:Remove(index, sample[1])
        end
    end
end

-- Test mode: any icon can be dragged and moves the whole group.
function DRTracker:SetDragEnabled(enabled)
    self.dragSpec = self.dragSpec or GC.UI:OffsetDragSpec("dr", function()
        for index = 1, GC.ArenaState.maxSlots do self:Reflow(index) end
    end)
    local function apply(icon)
        if enabled then GC.UI:EnableIconDrag(icon, self.dragSpec) else GC.UI:DisableIconDrag(icon) end
    end
    for _, widgets in pairs(self.widgets) do
        for _, widget in pairs(widgets) do apply(widget) end
    end
    for _, mirrors in pairs(self.retailMirrors) do
        for _, mirror in ipairs(mirrors) do apply(mirror) end
    end
end

function DRTracker:OnPreviewChanged(_, enabled)
    self:SetDragEnabled(enabled and true or false)
end

function DRTracker:OnInitialize()
    local frames = GC:GetModule("ArenaFrames").frames
    for index = 1, GC.ArenaState.maxSlots do
        self:CreateWidgets(index, frames[index])
        self:Reflow(index)
    end
end

function DRTracker:OnCombatEnded()
    if self.retailAttachPending or self:RetailSystemSupported() then self:AttachRetailTrays() end
    if self.retailLayoutPending then
        self.retailLayoutPending = false
        for index = 1, GC.ArenaState.maxSlots do self:Reflow(index) end
    end
end

function DRTracker:OnRetailWorldEvent()
    self:ScheduleRetailAttach(0.35)
end

function DRTracker:OnPrepStarted()
    for index = 1, GC.ArenaState.maxSlots do
        for _, category in ipairs(categoryOrder) do self:Reset(index, category) end
    end
    self:ScheduleRetailAttach(0.1)
end

function DRTracker:PrintStatus()
    if not GC.API.isRetail then
        GC:Print("DR: Classic combat-log tracker active (" .. GC.API.project .. ").")
        return
    end

    local result = {}
    for index = 1, GC.ArenaState.maxSlots do
        local tray = self.retailTrays[index]
        local status = tray and "observed" or "missing"
        if tray and GC.API.claimedParts[tray] then status = status .. "+moved" end
        local mirrors, active = self.retailMirrors[index] or {}, 0
        for _, mirror in ipairs(mirrors) do if mirror.active then active = active + 1 end end
        result[#result + 1] = ("%d=%s (%d icons followed, %d showing)"):format(index, status, #mirrors, active)
    end
    local reader = C_CVar and C_CVar.GetCVar or GetCVar
    local okFrames, arenaFrames = pcall(reader or function() return "?" end, "showArenaEnemyFrames")
    local okDR, drSetting = pcall(reader or function() return "?" end, "spellDiminishPVPEnemiesEnabled")
    GC:Print("DR: Blizzard system=" .. tostring(self:RetailSystemSupported())
        .. ", hook " .. tostring(self.retailHookInstalled == true)
        .. ", game arena frames " .. tostring(okFrames and arenaFrames)
        .. ", enemy DR setting " .. tostring(okDR and drSetting)
        .. ", combat " .. tostring(InCombatLockdown() and true or false) .. ".")
    GC:Print("DR: trays " .. table.concat(result, "; ") .. ".")
end

function DRTracker:OnEnable()
    if GC.API:Has("combatLog") then GC.Events:Register("COMBAT_LOG_EVENT_UNFILTERED", self, self.OnCombatLog) end
    GC.Events:Register("GLADIUSRELOADED_ARENA_SLOT_CLEARED", self, self.OnSlotCleared)
    GC.Events:Register("GLADIUSRELOADED_ARENA_SLOT_UPDATED", self, self.OnSlotUpdated)
    GC.Events:Register("GLADIUSRELOADED_CONFIG_CHANGED", self, self.OnConfigChanged)
    GC.Events:Register("PLAYER_REGEN_ENABLED", self, self.OnCombatEnded)
    GC.Events:Register("PLAYER_LOGIN", self, self.OnRetailWorldEvent)
    GC.Events:Register("PLAYER_ENTERING_WORLD", self, self.OnRetailWorldEvent)
    GC.Events:Register("ARENA_PREP_OPPONENT_SPECIALIZATIONS", self, self.OnRetailWorldEvent)
    GC.Events:Register("GLADIUSRELOADED_ARENA_PREP_STARTED", self, self.OnPrepStarted)
    GC.Events:Register("GLADIUSRELOADED_FRAME_LAYOUT_UPDATED", self, self.OnFrameLayoutUpdated)
    GC.Events:Register("GLADIUSRELOADED_PREVIEW_CHANGED", self, self.OnPreviewChanged)
    self:ScheduleRetailAttach(0.5)
end

function DRTracker:OnFrameLayoutUpdated()
    for index = 1, GC.ArenaState.maxSlots do self:Layout(index); self:Reflow(index) end
end

function DRTracker:OnConfigChanged(_, path)
    if type(path) ~= "string" then return end
    if not path:match("^dr%.") and not path:match("^trinket%.") and not path:match("^racials%.") then return end
    for index = 1, GC.ArenaState.maxSlots do
        self:Layout(index)
        for _, category in ipairs(categoryOrder) do
            local state = self:GetState(index, category)
            local widget = self.widgets[index][category]
            if path == "dr.instantCooldown" and state.active > 0 then
                if GC.Config:Get("dr.instantCooldown") then
                    self:StartInstantCooldown(index, category, state.spellID)
                elseif state.timerKind == "instant" then
                    if state.timerID then GC.Events:CancelTimer(state.timerID) end
                    state.timerID, state.timerKind = nil, nil
                    state.resetAt, state.cooldownStart, state.cooldownDuration = 0, 0, 0
                    GC.UI:ClearCooldown(widget.cooldown)
                end
            elseif path == "dr.reset" and state.level > 0 and state.active > 0 and state.timerKind == "instant" then
                self:StartInstantCooldown(index, category, state.spellID)
            elseif path == "dr.reset" and state.level > 0 and state.active == 0 then
                self:ArmReset(index, category, self:GetResetDuration())
            elseif state.resetAt and state.resetAt > GetTime() then
                GC.UI:SetCooldown(widget, state.cooldownStart, state.cooldownDuration, GC.Config:Get("dr.showCooldown"))
            end
            self:Render(index, category)
        end
        for _, mirror in ipairs(self.retailMirrors[index] or {}) do
            self:SetRetailSeverity(mirror, mirror.immune)
            if path == "dr.instantCooldown" and mirror.active then
                if GC.Config:Get("dr.instantCooldown") and not mirror.resetTimer then
                    self:ArmRetailMirror(mirror, self:GetResetDuration() + 4, nil, "instant")
                elseif not GC.Config:Get("dr.instantCooldown") and mirror.timerKind == "instant" then
                    if mirror.resetTimer then GC.Events:CancelTimer(mirror.resetTimer) end
                    mirror.resetTimer, mirror.timerKind = nil, nil
                    mirror.cooldownStart, mirror.cooldownDuration, mirror.resetAt = 0, 0, 0
                    GC.UI:ClearCooldown(mirror.cooldown)
                    if not ShownNow(mirror.blizzardItem) then
                        mirror.active = false
                        mirror:Hide()
                        self:Reflow(index)
                    end
                end
            elseif path == "dr.reset" and mirror.active and mirror.timerKind == "instant" then
                self:ArmRetailMirror(mirror, self:GetResetDuration() + 4, nil, "instant")
            elseif mirror.active and mirror.resetAt and mirror.resetAt > GetTime() then
                GC.UI:SetCooldown(mirror, mirror.cooldownStart, mirror.cooldownDuration, GC.Config:Get("dr.showCooldown"))
            end
        end
    end
end

function DRTracker:OnDisable()
    for _, tray in pairs(self.retailTrays) do GC.API:ReleaseBlizzardPart(tray) end
    GC.Events:UnregisterOwner(self)
    GC.Events:CancelOwnerTimers(self)
    for index = 1, GC.ArenaState.maxSlots do self:ClearSlot(index) end
    wipe(self.retailTrayIndex)
    self.retailAttachTimer = nil
    self.retailAttachPending = false
    self.retailLayoutPending = false
end
