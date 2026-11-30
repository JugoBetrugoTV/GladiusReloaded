local _, GC = ...

local ArenaFrames = { frames = {}, pendingVisibility = {}, priority = 10 }
GC:RegisterModule("ArenaFrames", ArenaFrames, 10)

-- One row per arena opponent, laid out like sArena's default: the class icon is
-- a square at the left edge of the row, the health bar sits to its right with the
-- name on the left and the health value on the right, and a thin power bar under
-- it carries the specialization. Trinket, racial and dispel icons hang on the
-- right of the row, the diminishing returns on its left, the cast bar under it.
-- Each row is built once; ApplySettings only places what the settings control.
local MEDIA = "Interface\\AddOns\\GladiusReloaded\\Media\\Gladius\\"
local BAR_TEXTURE = MEDIA .. "Minimalist.tga"

-- Bar fills that ship with the addon. frames.statusBarStyle picked one of these
-- from the very first version but nothing ever read it, so every bar was drawn
-- with the flat fill regardless of the setting.
local BAR_TEXTURES = {
    MINIMALIST = MEDIA .. "Minimalist.tga",
    GLADIUS    = MEDIA .. "bar.tga",
    BRIGHT     = MEDIA .. "bar-bright.tga",
    SMOOTH     = MEDIA .. "Smooth.tga",
    STIPPLED   = MEDIA .. "stippled-bar.tga",
    FLAT       = MEDIA .. "solid.tga",
}

-- Role -> texture for the client's own role icon, which is the only way to learn
-- that an opponent is a healer once the spec is hidden. Only a healer is drawn;
-- the empty strings mean "nothing" for every other role.
local HEALER_ONLY_ICON = { HEALER = "UI-LFG-RoleIcon-Healer", TANK = "", DAMAGER = "" }

local function BarTexture()
    return BAR_TEXTURES[GC.Config:Get("frames.statusBarStyle")] or BAR_TEXTURE
end

local function SafeNumber(value, fallback)
    if value == nil or GC.API:IsSecret(value) then return fallback end
    return tonumber(value) or fallback
end

local function IsPreviewActive()
    local testMode = GC:GetModule("TestMode")
    return testMode and testMode.enabledPreview == true
end

function ArenaFrames:Build(index)
    -- Never build a row twice. Frames cannot be destroyed once created, so a
    -- second construction would orphan the first set on screen.
    if self.frames[index] then return self.frames[index] end
    local unit = "arena" .. index
    local frame = CreateFrame("Button", "GladiusReloadedArena" .. index, UIParent, "SecureUnitButtonTemplate")
    frame.index, frame.unit = index, unit
    frame.alphaFactors = { connection = 1, range = 1, opponent = 1, feign = 1, presence = 1 }
    frame.portraitStates = {}
    frame:EnableMouse(true)
    frame:SetAttribute("unit", unit)
    frame:RegisterForClicks("AnyUp")
    GC.UI:CreateBackdrop(frame)

    -- The class icon is a square at the left edge of the row, inside it; the
    -- bars fill the rest. The anchors of the bars depend on whether the icon and
    -- the power bar are switched on, so ApplySettings places them.
    frame.portrait = frame:CreateTexture(nil, "ARTWORK")
    frame.portrait:SetPoint("TOPLEFT", frame, "TOPLEFT", 0, 0)

    frame.health = GC.UI:CreateStatusBar(frame, 1)
    frame.health:SetPoint("TOPLEFT")
    frame.health:SetPoint("TOPRIGHT")
    frame.health:SetStatusBarTexture(BAR_TEXTURE)

    frame.power = GC.UI:CreateStatusBar(frame, 1)
    frame.power:SetPoint("BOTTOMLEFT")
    frame.power:SetPoint("BOTTOMRIGHT")
    frame.power:SetStatusBarTexture(BAR_TEXTURE)

    -- Decoration only. Everything below sits on ARTWORK above the bar fill and
    -- below the OVERLAY text, so no label can end up behind a highlight.
    frame.health.gloss = frame.health:CreateTexture(nil, "ARTWORK", nil, 7)
    frame.health.gloss:SetAllPoints(frame.health)
    frame.health.gloss:SetTexture(MEDIA .. "Gloss.tga")

    frame.power.gloss = frame.power:CreateTexture(nil, "ARTWORK", nil, 7)
    frame.power.gloss:SetAllPoints(frame.power)
    frame.power.gloss:SetTexture(MEDIA .. "Gloss.tga")

    frame.separator = frame.power:CreateTexture(nil, "OVERLAY", nil, 1)
    frame.separator:SetPoint("TOPLEFT")
    frame.separator:SetPoint("TOPRIGHT")
    frame.separator:SetHeight(1)
    frame.separator:SetColorTexture(0, 0, 0, 0.85)

    frame.portraitBorder = GC.UI:CreateEdgeFrame(frame, 1)
    frame.portraitBorder:SetPoint("TOPLEFT", frame.portrait, "TOPLEFT", 0, 0)
    frame.portraitBorder:SetPoint("BOTTOMRIGHT", frame.portrait, "BOTTOMRIGHT", 0, 0)

    frame.health.name = GC.UI:CreateText(frame.health, 13, "LEFT")
    frame.health.name:SetPoint("LEFT", 5, 0)
    frame.health.name:SetPoint("RIGHT", -48, 0)

    frame.health.value = GC.UI:CreateText(frame.health, 11, "RIGHT")
    frame.health.value:SetPoint("RIGHT", -4, 0)

    -- The specialization on its own line inside the power bar, under the name.
    frame.specText = GC.UI:CreateText(frame.power, 9, "LEFT")
    frame.specText:SetPoint("LEFT", frame.power, "LEFT", 4, 0)
    frame.specText:SetPoint("RIGHT", frame.power, "RIGHT", -4, 0)
    frame.specText:SetWordWrap(false)
    frame.specText:Hide()

    frame.arenaNumber = GC.UI:CreateText(frame, 11, "CENTER")
    frame.arenaNumber:SetPoint("TOPLEFT", frame.portrait, "TOPLEFT", 2, -1)
    frame.arenaNumber:SetText(index)

    frame.specIcon = frame:CreateTexture(nil, "OVERLAY")
    frame.specIcon:SetSize(20, 20)
    frame.specIcon:SetPoint("BOTTOMRIGHT", frame.portrait, "BOTTOMRIGHT", -1, 1)
    frame.specIcon:SetTexture("Interface\\Icons\\INV_Misc_QuestionMark")

    frame.healer = GC.UI:CreateText(frame, 16, "CENTER")
    frame.healer:SetPoint("CENTER", frame.specIcon, "CENTER")
    frame.healer:SetText("+")
    frame.healer:SetTextColor(0.25, 1, 0.45)
    frame.healer:Hide()

    -- Same place, for a spec that is hidden: the client draws it, not us.
    frame.healerIcon = frame:CreateTexture(nil, "OVERLAY", nil, 3)
    frame.healerIcon:SetSize(16, 16)
    frame.healerIcon:SetPoint("CENTER", frame.specIcon, "CENTER")
    frame.healerIcon:Hide()

    frame.deadOverlay = GC.UI:CreateText(frame, 14, "CENTER")
    frame.deadOverlay:SetPoint("CENTER")
    frame.deadOverlay:SetText(DEAD or "Dead")
    frame.deadOverlay:SetTextColor(1, 0.2, 0.2)
    frame.deadOverlay:Hide()

    frame:Hide()
    self.frames[index] = frame
    return frame
end

-- Applies everything that depends on settings, including where the bars sit
-- relative to the class icon, which is the only part of the geometry that varies.
function ArenaFrames:ApplySettings(frame, config)
    local height = math.max(28, SafeNumber(config.height, 44))
    local showPower = config.showPower == true
    local showIcon = config.showClassIcon == true
    -- The power bar keeps a fixed thickness; the health bar takes the rest, and
    -- the whole row when there is no power bar.
    local powerHeight = showPower and math.max(3, math.min(height - 12, SafeNumber(config.powerHeight, 9))) or 0
    local healthHeight = math.max(1, height - powerHeight)
    frame:SetSize(math.max(100, SafeNumber(config.width, 168)), height)
    frame.portrait:SetSize(height, height)
    frame.portrait:SetShown(showIcon)

    -- Icon on the left edge, bars to its right: the health bar on top, the power
    -- bar under it, both reaching the right edge of the row.
    local leftRef, topPoint, bottomPoint = frame, "TOPLEFT", "BOTTOMLEFT"
    if showIcon then leftRef, topPoint, bottomPoint = frame.portrait, "TOPRIGHT", "BOTTOMRIGHT" end
    frame.health:ClearAllPoints()
    frame.health:SetPoint("TOPLEFT", leftRef, topPoint)
    frame.health:SetPoint("TOPRIGHT", frame, "TOPRIGHT")
    frame.health:SetHeight(healthHeight)
    frame.power:ClearAllPoints()
    frame.power:SetPoint("BOTTOMLEFT", leftRef, bottomPoint)
    frame.power:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT")
    frame.power:SetHeight(math.max(1, powerHeight))
    frame.power:SetShown(showPower)
    frame.twoLines = showPower

    -- Name on the left of the health bar, health value on its right; the markers
    -- follow the class icon when there is one and the bar otherwise.
    frame.health.value:ClearAllPoints()
    frame.health.value:SetPoint("RIGHT", frame.health, "RIGHT", -4, 0)
    frame.health.name:ClearAllPoints()
    frame.health.name:SetPoint("LEFT", frame.health, "LEFT", 5, 0)
    frame.health.name:SetPoint("RIGHT", frame.health, "RIGHT", -40, 0)
    frame.specIcon:ClearAllPoints()
    if showIcon then
        frame.specIcon:SetPoint("BOTTOMRIGHT", frame.portrait, "BOTTOMRIGHT", -1, 1)
    else
        frame.specIcon:SetPoint("RIGHT", frame.health, "RIGHT", -4, -2)
    end

    frame.backdrop:SetShown(config.showBackdrop ~= false)
    local background = GC.Config:Get("colors.background") or { 0, 0, 0, 0.4 }
    frame.backdrop:SetColorTexture(background[1], background[2], background[3], background[4] or 0.4)

    local borderSize = math.max(0, SafeNumber(config.borderSize, 1))
    frame.border:SetShown(borderSize > 0)
    if frame.border.SetEdgeSize then
        frame.border:SetEdgeSize(borderSize)
        local color = GC.Config:Get("colors.border") or { 0, 0, 0, 1 }
        frame.border:SetEdgeColor(color[1], color[2], color[3], color[4] or 1)
    end

    local texture = BarTexture()
    frame.health:SetStatusBarTexture(texture)
    frame.power:SetStatusBarTexture(texture)
    -- The empty part of a bar carries the same texture as the filled part and is
    -- tinted to a dark shade of it in ApplyHealthColor. A flat white wash, which
    -- is what stood here, reads as haze over a bright arena floor: a full bar and
    -- an empty one then look almost the same.
    frame.health.background:SetTexture(texture)
    frame.power.background:SetTexture(texture)
    -- Setting the fill resets its vertex colour to white, so both bars have to
    -- be re-tinted here or every row flashes plain white until the next update.
    self:ApplyHealthColor(frame, frame.classFile)
    self:ApplyPowerColor(frame)

    local gloss = config.gloss ~= false
    frame.health.gloss:SetShown(gloss)
    frame.power.gloss:SetShown(gloss)
    frame.health.gloss:SetAlpha(0.30)
    frame.power.gloss:SetAlpha(0.22)
    frame.separator:SetShown(showPower and config.separator ~= false)
    frame.portraitBorder:SetShown(showIcon and config.classPortraitBorder ~= false)
    self:ApplyPortraitBorder(frame)

    local font = GC.Config:Get("fonts.face") or "Fonts\\FRIZQT__.TTF"
    local outline = GC.Config:Get("fonts.outline") or "OUTLINE"
    frame.health.name.baseSize = SafeNumber(config.nameSize, 13)
    frame.health.value.baseSize = SafeNumber(config.healthTextSize, 11)
    frame.specText.baseSize = math.max(8, frame.health.name.baseSize - 2)
    GC.UI:SetFont(frame.health.name, font, frame.health.name.baseSize, outline)
    GC.UI:SetFont(frame.health.value, font, frame.health.value.baseSize, outline)
    GC.UI:SetFont(frame.specText, font, frame.specText.baseSize, outline)
end

-- What the trinket, racial, dispel and diminishing returns icons hang on: the
-- row itself. The class icon lies inside the row, so the icons start at its
-- outer edge on either side.
function ArenaFrames:GetLeadAnchor(index)
    return self.frames[index]
end

function ArenaFrames:GetPreviewHandleGap()
    -- The buff row and party-target dots occupy the strip above each row.
    local gap = 14
    local buffs = GC.Config:Get("buffs")
    if buffs and buffs.enabled and type(buffs.relativePoint) == "string" and buffs.relativePoint:find("TOP") then
        gap = gap + (tonumber(buffs.iconSize) or 17) + math.max(0, tonumber(buffs.y) or 0)
    end
    return gap
end

function ArenaFrames:CreatePreviewHandle()
    if self.previewHandle or not self.frames[1] then return end
    local parent = self.frames[1]
    local handle = CreateFrame("Frame", nil, parent)
    handle:SetSize(268, 34)
    handle:SetPoint("BOTTOMLEFT", parent, "TOPLEFT", 0, self:GetPreviewHandleGap())
    handle:SetFrameLevel(parent:GetFrameLevel() + 60)
    handle:EnableMouse(true)
    if handle.SetIgnoreParentAlpha then handle:SetIgnoreParentAlpha(true) end
    handle:RegisterForDrag("LeftButton")
    GC.UI:CreateBackdrop(handle)
    handle.backdrop:SetColorTexture(0.012, 0.035, 0.055, 0.98)

    handle.label = GC.UI:CreateText(handle, 11, "CENTER")
    handle.label:SetPoint("CENTER")
    handle.label:SetText("PREVIEW  |  HOLD LEFT MOUSE TO MOVE")
    handle.label:SetTextColor(0.92, 0.97, 1, 1)

    handle:SetScript("OnDragStart", function() self:BeginPreviewDrag() end)
    handle:SetScript("OnDragStop", function() self:EndPreviewDrag() end)
    handle:Hide()
    self.previewHandle = handle
end

function ArenaFrames:RefreshAlpha(index)
    local frame = self.frames[index]
    if not frame then return end
    local alpha = GC.Config:Get("general.alpha") or 1
    for _, factor in pairs(frame.alphaFactors) do alpha = alpha * factor end
    frame:SetAlpha(math.max(0, math.min(1, alpha)))
end

function ArenaFrames:SetAlphaFactor(index, key, factor)
    local frame = self.frames[index]
    if not frame then return end
    frame.alphaFactors[key] = tonumber(factor) or 1
    self:RefreshAlpha(index)
end

function ArenaFrames:SetPortraitState(index, key, active)
    local frame = self.frames[index]
    if not frame then return end
    frame.portraitStates[key] = active and true or nil
    frame.portrait:SetDesaturated(next(frame.portraitStates) ~= nil)
end

function ArenaFrames:ApplyClickAttributes()
    if InCombatLockdown() then
        self.clickUpdatePending = true
        return
    end
    self.clickUpdatePending = false
    local leftAction = GC.Config:Get("general.clickTarget") and "target" or nil
    local rightAction = GC.Config:Get("general.rightClickFocus") and "focus" or nil
    local middle = GC.Config:Get("general.middleClick")
    local middleAction = (middle == "TARGET" and "target") or (middle == "FOCUS" and "focus") or nil
    local clickThrough = GC.Config:Get("general.clickThrough") and GC.ArenaState.active
    for index = 1, #self.frames do
        local frame = self.frames[index]
        frame:EnableMouse(not clickThrough)
        frame:SetAttribute("unit", frame.unit)
        frame:SetAttribute("*type1", clickThrough and nil or leftAction)
        frame:SetAttribute("*type2", clickThrough and nil or rightAction)
        frame:SetAttribute("*type3", clickThrough and nil or middleAction)
        frame:RegisterForClicks("AnyUp")
    end
end

function ArenaFrames:SetVisibility(index, shown)
    local frame = self.frames[index]
    if not frame then return end
    shown = shown and true or false
    if InCombatLockdown() then
        -- A secure row cannot be shown or hidden in combat, and an arena match is
        -- one long combat. sArena fades the row instead, and so does this: a row
        -- that is already on screen follows the wish through its alpha, which is
        -- not protected; the real Show/Hide waits for the end of combat.
        self.pendingVisibility[index] = shown
        if frame:IsShown() then self:SetAlphaFactor(index, "presence", shown and 1 or 0) end
        return
    end
    self.pendingVisibility[index] = nil
    frame:SetShown(shown)
    self:SetAlphaFactor(index, "presence", 1)
end

function ArenaFrames:ApplyPendingVisibility()
    if InCombatLockdown() then return end
    for index, shown in pairs(self.pendingVisibility) do
        self.pendingVisibility[index] = nil
        local frame = self.frames[index]
        if frame then
            frame:SetShown(shown)
            self:SetAlphaFactor(index, "presence", 1)
        end
    end
end

-- Turned on once, out of combat, and named in chat: the client hands out an
-- opponent's class colour only while this game setting is on, and reports red
-- otherwise, so without it the bars of opponents whose class is hidden from
-- addons would stay grey. Left alone entirely when class colouring is off.
function ArenaFrames:EnsureClassColorCVar()
    if not GC.API:HasSecretSpecDisplay() then return end
    if not GC.Config:Get("frames.classColorHealth") then return end
    if GC.API:GetClassColorCVar() ~= false then return end
    if InCombatLockdown() then self.cvarPending = true; return end
    self.cvarPending = nil
    if GC.API:EnableClassColorCVar() then
        GC:Print("Turned on the game setting pvpFramesDisplayClassColor so the class colour of opponents can be shown while their class is hidden from addons.")
    end
end

-- What the client actually answers about opponents' specs, printed for
-- /gr specdebug. Types and "secret" markers only; a secret value is never
-- shown, converted or compared.
function ArenaFrames:PrintSpecDiagnosis()
    local api = GC.API
    local function describe(value)
        if api:IsSecret(value) then return "secret " .. type(value) end
        local text = tostring(value)
        if #text > 40 then text = text:sub(1, 40) .. "..." end
        return type(value) .. " " .. text
    end
    local util = _G.UnitFrameUtil
    GC:Print(("Spec debug: interface %s | UnitFrameUtil %s | display %s, info %s, name %s"):format(
        tostring(api.interface), type(util),
        type(util and util.UpdateArenaOpponentSpecDisplay),
        type(util and util.GetArenaOpponentSpecDisplayInfo),
        type(util and util.UpdateArenaOpponentSpecDisplayName)))
    local countOK, count = pcall(GetNumArenaOpponentSpecs or function() return nil end)
    local restricted = C_Secrets and C_Secrets.HasSecretRestrictions and select(2, pcall(C_Secrets.HasSecretRestrictions))
    GC:Print(("Spec debug: announced opponents %s | class colour setting %s | secret restrictions %s | instance %s"):format(
        describe(countOK and count or "error"), tostring(api:GetClassColorCVar()), describe(restricted),
        tostring(select(2, IsInInstance()))))
    local shownAny = false
    for index = 1, GC.ArenaState.maxSlots do
        local slot = GC.ArenaState:Get(index)
        local frame = self.frames[index]
        if slot and slot.exists and frame then
            shownAny = true
            local okSpec, spec = pcall(GetArenaOpponentSpec or function() return nil end, index)
            local routes = frame.specRoutes or {}
            GC:Print(("Spec debug %d: GetArenaOpponentSpec %s | secretSpec %s | prep %s | class %s | hidden-spec check %s"):format(
                index, describe(okSpec and spec or "error"), tostring(slot.secretSpec), tostring(slot.prep),
                tostring(slot.classFile), tostring(api:IsArenaSpecHidden(index))))
            GC:Print(("Spec debug %d: portrait route %s, corner route %s, name route %s, big icon is spec %s, tint index %s"):format(
                index, tostring(routes.portrait), tostring(routes.corner), tostring(routes.name),
                tostring(frame.portraitIsSecretSpec), tostring(frame.secretSpecIndex)))
            local info = api:GetArenaSpecInfo(index)
            if info then
                local keys = {}
                for key, value in pairs(info) do keys[#keys + 1] = tostring(key) .. "=" .. describe(value) end
                table.sort(keys)
                GC:Print(("Spec debug %d: info {%s}"):format(index, table.concat(keys, ", ")))
            else
                GC:Print(("Spec debug %d: no info table (helper missing, failed or itself secret)"):format(index))
            end
        end
    end
    if not shownAny then GC:Print("Spec debug: no arena row exists right now -- run this in the preparation room or a match.") end
    GC:Print("Spec debug: last helper error: " .. tostring(api.specDisplayError or "none"))
end

function ArenaFrames:OnActiveChanged()
    if GC.ArenaState.active then self:StartVitalsTicker() else self:StopVitalsTicker() end
    self:EnsureClassColorCVar()
    self:ApplyClickAttributes()
    self:RefreshVisibility()
end

function ArenaFrames:OnCombatEnded()
    if self.cvarPending then self:EnsureClassColorCVar() end
    if self.layoutPending then self:Layout() end
    if self.clickUpdatePending then self:ApplyClickAttributes() end
    self:ApplyPendingVisibility()
end

function ArenaFrames:SavePosition(frame)
    local point, _, relativePoint, x, y = frame:GetPoint(1)
    if frame.index ~= 1 then return end
    local config = GC.Config:Get("frames")
    config.individualPositions = {}
    config.point = point or "CENTER"
    config.relativePoint = relativePoint or "CENTER"
    config.x = GC.Utils.Clamp(tonumber(x) or 0, -2000, 2000)
    config.y = GC.Utils.Clamp(tonumber(y) or 0, -1200, 1200)
    GC.Events:Fire("GLADIUSRELOADED_CONFIG_CHANGED", "frames.position", {
        point = config.point, relativePoint = config.relativePoint, x = config.x, y = config.y,
    })
end

function ArenaFrames:BeginPreviewDrag()
    if not IsPreviewActive() or InCombatLockdown() or self.previewDragging then return end
    local anchor = self.frames[1]
    if not anchor then return end
    anchor:SetMovable(true)
    anchor:SetClampedToScreen(true)
    anchor:StartMoving()
    self.previewDragging = true
    if self.previewHandle then self.previewHandle.label:SetText("MOVING PREVIEW  |  RELEASE TO SAVE") end
end

function ArenaFrames:EndPreviewDrag()
    if not self.previewDragging then return end
    local anchor = self.frames[1]
    self.previewDragging = false
    if anchor then
        anchor:StopMovingOrSizing()
        self:SavePosition(anchor)
    end
    if self.previewHandle then self.previewHandle.label:SetText("PREVIEW  |  HOLD LEFT MOUSE TO MOVE") end
end

function ArenaFrames:SetPreviewInteraction(enabled)
    if enabled then
        local anchor = self.frames[1]
        if anchor then anchor:SetMovable(true); anchor:SetClampedToScreen(true) end
        for index = 1, #self.frames do
            local frame = self.frames[index]
            frame:EnableMouse(true)
            frame:RegisterForDrag("LeftButton")
            frame:SetScript("OnDragStart", function() self:BeginPreviewDrag() end)
            frame:SetScript("OnDragStop", function() self:EndPreviewDrag() end)
        end
        if self.previewHandle then
            local config = GC.Config:Get("frames")
            local topIndex = config.growUp and math.max(1, math.min(self.previewCount or 1, #self.frames)) or 1
            self.previewHandle:SetWidth(math.max(268, SafeNumber(config.width, 268)))
            self.previewHandle:ClearAllPoints()
            self.previewHandle:SetPoint("BOTTOMLEFT", self.frames[topIndex], "TOPLEFT", 0, self:GetPreviewHandleGap())
            self.previewHandle:Show()
        end
        return
    end

    if self.previewDragging then
        local anchor = self.frames[1]
        if anchor then anchor:StopMovingOrSizing() end
        self.previewDragging = false
    end
    if self.previewHandle then self.previewHandle:Hide() end
    for index = 1, #self.frames do
        local frame = self.frames[index]
        frame:RegisterForDrag()
        frame:SetScript("OnDragStart", nil)
        frame:SetScript("OnDragStop", nil)
    end
end

function ArenaFrames:Layout()
    if InCombatLockdown() then
        self.layoutPending = true
        return
    end
    self.layoutPending = false
    local config = GC.Config:Get("frames")
    local castbar = GC.Config:Get("castbar")
    local rowGap = (config.spacing or 20) + ((castbar and castbar.enabled) and (castbar.height or 12) or 0)
    for index = 1, GC.ArenaState.maxSlots do
        local frame = self.frames[index]
        self:ApplySettings(frame, config)
        frame:SetScale(GC.Config:Get("general.scale") or 1)
        frame:ClearAllPoints()
        local saved = index == 1 and config.individualPositions[index]
        if saved then
            frame:SetPoint(saved.point, UIParent, saved.relativePoint, saved.x, saved.y)
        elseif index == 1 then
            frame:SetPoint(config.point, UIParent, config.relativePoint, config.x, config.y)
        else
            local direction = config.growUp and 1 or -1
            frame:SetPoint(config.growUp and "BOTTOM" or "TOP", self.frames[index - 1],
                config.growUp and "TOP" or "BOTTOM", 0, direction * rowGap)
        end
        GC.UI:SetMovable(frame, index == 1 and not GC.Config:Get("general.locked"),
            function(moved) self:SavePosition(moved) end)
    end
    self:ApplyClickAttributes()
    GC.Events:Fire("GLADIUSRELOADED_FRAME_LAYOUT_UPDATED")
end

local TROUGH = 0.18

-- The class colour of an opponent whose class the client keeps from us. The
-- three numbers can be secret, so they go to widget setters and nowhere else:
-- the usual dark trough (the colour multiplied down) would be arithmetic on a
-- secret and raise an error, so the trough is the same colour at a low alpha,
-- which reads as the same thing over the dark backdrop.
function ArenaFrames:ApplySecretTint(frame)
    local index = frame.secretSpecIndex
    if not index then return false end
    local red, green, blue = GC.API:GetArenaSpecTint(index)
    if type(red) == "nil" then return false end
    return (pcall(function()
        frame.health:SetStatusBarColor(red, green, blue, 1)
        frame.health.background:SetVertexColor(red, green, blue, 0.22)
        if frame.portraitBorder and frame.portraitBorder.SetEdgeColor
            and GC.Config:Get("frames.classPortraitBorder") ~= false then
            frame.portraitBorder:SetEdgeColor(red, green, blue, 1)
        end
    end))
end

function ArenaFrames:ApplyHealthColor(frame, classFile)
    frame.classFile = classFile or frame.classFile
    local red, green, blue
    if GC.Config:Get("frames.classColorHealth") then
        if classFile == nil and frame.secretSpecIndex and self:ApplySecretTint(frame) then return end
        red, green, blue = GC.UI:GetClassColor(classFile)
    else
        local color = GC.Config:Get("colors.health") or { 1, 1, 1, 1 }
        red, green, blue = color[1], color[2], color[3]
    end
    frame.health:SetStatusBarColor(red, green, blue, 1)
    frame.health.background:SetVertexColor(red * TROUGH, green * TROUGH, blue * TROUGH, 0.92)
    self:ApplyPortraitBorder(frame)
end

-- The icon left of the row can show the opponent's specialization instead of
-- the class. Specialization is what decides a match -- a Holy Paladin and a
-- Retribution Paladin share one class icon -- and the client announces it in
-- the preparation room. A live unit portrait keeps priority when it is switched
-- on; without a readable icon the class icon is used as before.
function ArenaFrames:ApplySpecPortrait(frame, icon)
    if GC.Config:Get("frames.showPortrait") then return false end
    if GC.Config:Get("frames.portraitStyle") ~= "SPEC_ICON" then return false end
    if icon == nil or GC.API:IsSecret(icon) then return false end
    frame.portrait:SetTexture(icon)
    frame.portrait:SetTexCoord(0.08, 0.92, 0.08, 0.92)
    return true
end

function ArenaFrames:ApplyPortraitBorder(frame)
    if not frame.portraitBorder or not frame.portraitBorder.SetEdgeColor then return end
    if GC.Config:Get("frames.classPortraitBorder") == false then return end
    local red, green, blue = GC.UI:GetClassColor(frame.classFile)
    frame.portraitBorder:SetEdgeColor(red, green, blue, 1)
end

function ArenaFrames:ApplyPowerColor(frame, red, green, blue)
    if red then frame.powerColor = { red, green, blue } end
    local color = frame.powerColor or { 0.2, 0.45, 0.85 }
    frame.power:SetStatusBarColor(color[1], color[2], color[3], 1)
    frame.power.background:SetVertexColor(color[1] * TROUGH, color[2] * TROUGH, color[3] * TROUGH, 0.92)
end

function ArenaFrames:RefreshAppearance()
    for index = 1, GC.ArenaState.maxSlots do
        local frame, slot = self.frames[index], GC.ArenaState:Get(index)
        GC.UI:ApplyFrameTheme(frame)
        if slot.exists then
            self:ApplyHealthColor(frame, slot.classFile)
            self:UpdateIdentity(frame, slot)
        end
    end
end

-- In a restricted match the health numbers are secret: the bar can be driven
-- with them, but nothing can be computed from them. The client computes the
-- percentage itself (UnitHealthPercent, as sArena does) and a secret result may
-- be handed to SetFormattedText, which is the only thing done with it.
function ArenaFrames:SetSecretHealthText(frame)
    local text = frame.health.value
    if not GC.Config:Get("frames.healthText") then
        frame.healthTextRoute = "off"
        text:SetText("")
        return
    end
    if type(_G.UnitHealthPercent) == "function" and type(_G.CurveConstants) == "table"
        and _G.CurveConstants.ScaleTo100 then
        local ok = pcall(function()
            text:SetFormattedText("%.0f%%", UnitHealthPercent(frame.unit, nil, CurveConstants.ScaleTo100))
        end)
        if ok then frame.healthTextRoute = "percent"; return end
    end
    -- The client's percentage did not work: the health itself, abbreviated by the
    -- client (a secret number goes into this function and a string comes out), is
    -- better than an empty bar.
    local abbreviate = _G.AbbreviateLargeNumbers or _G.AbbreviateNumbers
    if type(abbreviate) == "function" then
        local ok = pcall(function() text:SetText(abbreviate(UnitHealth(frame.unit))) end)
        if ok then frame.healthTextRoute = "abbreviated"; return end
    end
    frame.healthTextRoute = "none"
    text:SetText("")
end

function ArenaFrames:UpdateHealth(frame)
    if frame.preview then
        local percent = SafeNumber(frame.preview.health, 100)
        frame.health:SetMinMaxValues(0, 100)
        frame.health:SetValue(percent)
        frame.health.value:SetText(GC.Config:Get("frames.healthText") and ("%d%%"):format(percent) or "")
        return
    end
    -- Behind closed gates a full bar, whatever the unit reports: it can exist
    -- already, with a health that says nothing yet, and an empty bar in the
    -- preparation room reads as a dead opponent.
    if GC.ArenaState:AreGatesClosed() then
        frame.health:SetMinMaxValues(0, 100)
        frame.health:SetValue(100)
        frame.health.value:SetText("")
        frame.healthTextRoute = "gates"
        return
    end
    -- A unit that is gone for the moment (stealth) answers with zeros; the last
    -- values stay on screen instead of an empty bar and "0%".
    local exists = UnitExists(frame.unit)
    if not GC.API:IsSecret(exists) and not exists then return end
    local current, maximum = UnitHealth(frame.unit), UnitHealthMax(frame.unit)
    if GC.API:IsSecret(current) or GC.API:IsSecret(maximum) then
        frame.health:SetMinMaxValues(0, maximum)
        frame.health:SetValue(current)
        self:SetSecretHealthText(frame)
        return
    end
    current, maximum = SafeNumber(current, 0), math.max(1, SafeNumber(maximum, 1))
    frame.health:SetMinMaxValues(0, maximum)
    frame.health:SetValue(current)
    frame.healthTextRoute = "number"
    frame.health.value:SetText(GC.Config:Get("frames.healthText")
        and ("%d%%"):format(current / maximum * 100 + 0.5) or "")
end

-- Reads every opponent's health and power again. Events normally do this, but a
-- row that was drawn full behind the gates stays full until the first event for
-- it, and one that is never damaged would never get its number; the start of the
-- fight and a slow tick during the match make sure nothing is left stale.
function ArenaFrames:RefreshVitals()
    if IsPreviewActive() or not GC.ArenaState.active then return end
    for index = 1, GC.ArenaState.maxSlots do
        local slot, frame = GC.ArenaState:Get(index), self.frames[index]
        if frame and slot.exists and not slot.prep and not frame.preview
            and slot.visibility ~= "unseen" and slot.visibility ~= "seen-pending" then
            self:UpdateHealth(frame)
            self:UpdatePower(frame)
        end
    end
end

function ArenaFrames:OnVitalsTick()
    self.vitalsTimer = nil
    if not GC.ArenaState.active then return end
    self:RefreshVitals()
    self.vitalsTimer = GC.Events:Schedule(1, self, self.OnVitalsTick)
end

function ArenaFrames:StartVitalsTicker()
    if self.vitalsTimer or not GC.ArenaState.active then return end
    self.vitalsTimer = GC.Events:Schedule(1, self, self.OnVitalsTick)
end

function ArenaFrames:StopVitalsTicker()
    if self.vitalsTimer then GC.Events:CancelTimer(self.vitalsTimer) end
    self.vitalsTimer = nil
end

-- The fight starts: all rows are read at once, again a moment later because the
-- arena units can still be missing in the first instant (as sArena waits too).
function ArenaFrames:OnMatchStateChanged()
    self:RefreshVitals()
    GC.Events:Schedule(0.3, self, function(owner) owner:RefreshVitals() end)
    GC.Events:Schedule(1.5, self, function(owner) owner:RefreshVitals() end)
end

-- What the health display is doing, for /gr hpdebug. Secret values are only named
-- as such, never shown or compared.
function ArenaFrames:PrintHealthDiagnosis()
    local api = GC.API
    local function describe(value)
        if api:IsSecret(value) then return "secret " .. type(value) end
        return type(value) .. " " .. tostring(value)
    end
    local state = api:GetMatchState()
    GC:Print(("HP debug: match state %s | engaged %s | gates closed %s | arena active %s | preparing %s | combat %s"):format(
        tostring(state), tostring(api:IsArenaMatchEngaged()), tostring(GC.ArenaState:AreGatesClosed()),
        tostring(GC.ArenaState.active), tostring(GC.ArenaState.preparing), tostring(InCombatLockdown())))
    GC:Print(("HP debug: percentage setting %s | UnitHealthPercent %s | ScaleTo100 %s | vitals ticker %s | preview %s"):format(
        tostring(GC.Config:Get("frames.healthText")), type(_G.UnitHealthPercent),
        tostring(type(_G.CurveConstants) == "table" and _G.CurveConstants.ScaleTo100 ~= nil),
        tostring(self.vitalsTimer ~= nil), tostring(IsPreviewActive())))
    local shownAny = false
    for index = 1, GC.ArenaState.maxSlots do
        local slot, frame = GC.ArenaState:Get(index), self.frames[index]
        if frame and slot.exists then
            shownAny = true
            local unit = slot.unit
            local okMax, maximum = pcall(UnitHealthMax, unit)
            local okCur, current = pcall(UnitHealth, unit)
            local okPct, percent = pcall(function()
                return UnitHealthPercent(unit, nil, CurveConstants.ScaleTo100)
            end)
            local minValue, maxValue = frame.health:GetMinMaxValues()
            GC:Print(("HP debug %d: unit exists %s | visibility %s | prep %s | health %s / %s | percent %s"):format(
                index, describe(UnitExists(unit)), tostring(slot.visibility), tostring(slot.prep),
                okCur and describe(current) or "error", okMax and describe(maximum) or "error",
                okPct and describe(percent) or "error"))
            GC:Print(("HP debug %d: bar range %s..%s value %s | text route %s | row alpha %s | shown %s"):format(
                index, describe(minValue), describe(maxValue), describe(frame.health:GetValue()),
                tostring(frame.healthTextRoute), describe(frame:GetAlpha()), tostring(frame:IsShown())))
        end
    end
    if not shownAny then GC:Print("HP debug: no arena row exists right now -- run this in the preparation room or a match.") end
end

function ArenaFrames:UpdatePower(frame)
    if frame.preview then
        frame.power:SetMinMaxValues(0, 100)
        frame.power:SetValue(SafeNumber(frame.preview.power, 100))
        local color = PowerBarColor and PowerBarColor[frame.preview.powerToken or "MANA"]
            or { r = 0.2, g = 0.45, b = 0.85 }
        self:ApplyPowerColor(frame, color.r, color.g, color.b)
        return
    end
    local powerType, token, red, green, blue = UnitPowerType(frame.unit)
    local readableType = not GC.API:IsSecret(powerType) and powerType or nil
    local current = readableType and UnitPower(frame.unit, readableType) or UnitPower(frame.unit)
    local maximum = readableType and UnitPowerMax(frame.unit, readableType) or UnitPowerMax(frame.unit)
    if GC.API:IsSecret(current) or GC.API:IsSecret(maximum) then
        frame.power:SetMinMaxValues(0, maximum)
        frame.power:SetValue(current)
    else
        frame.power:SetMinMaxValues(0, math.max(1, SafeNumber(maximum, 1)))
        frame.power:SetValue(SafeNumber(current, 0))
    end
    local color
    if PowerBarColor and not GC.API:IsSecret(token) and type(token) == "string" then color = PowerBarColor[token] end
    if not color and PowerBarColor and readableType ~= nil then color = PowerBarColor[readableType] end
    red = not GC.API:IsSecret(red) and tonumber(red) or nil
    green = not GC.API:IsSecret(green) and tonumber(green) or nil
    blue = not GC.API:IsSecret(blue) and tonumber(blue) or nil
    self:ApplyPowerColor(frame, color and color.r or red or 0.2,
        color and color.g or green or 0.45, color and color.b or blue or 0.85)
end

-- Draws the opponent's specialization icon into a texture through the client's
-- own helper. This is the only way to show a spec that Patch 12.1.5 keeps secret.
function ArenaFrames:ApplySecretSpecIcon(frame, texture, index, key)
    if not GC.API:HasSecretSpecDisplay() then return false end
    local ok = GC.API:DisplayArenaSpecIcon(texture, index)
    frame.specRoutes = frame.specRoutes or {}
    frame.specRoutes[key] = ok and "info" or "none"
    if ok then texture:SetTexCoord(0.08, 0.92, 0.08, 0.92) end
    return ok and true or false
end

function ArenaFrames:UpdateIdentity(frame, slot, preserveVitals)
    local config = GC.Config:Get("frames")
    frame.secretSpecIndex = slot.secretSpec and slot.index or nil
    self:ApplyHealthColor(frame, slot.classFile)

    local placeholder = (ARENA or "Arena") .. " " .. slot.index
    local playerName = GC.API:IsSecret(slot.name) and "Enemy" or slot.name or placeholder
    local wantSpecName = config.nameMode ~= "NAME"
    local specName = wantSpecName and slot.spec and type(slot.spec.name) == "string"
        and not GC.API:IsSecret(slot.spec.name) and slot.spec.name or nil
    frame.specRoutes = frame.specRoutes or {}
    if frame.twoLines then
        -- Two lines, as in sArena: the player on the health bar, the
        -- specialization on the power bar. Before the gates open there is no
        -- player yet, only the placeholder.
        if slot.prep then playerName = placeholder end
        frame.health.name:SetText(playerName)
        GC.UI:FitFontToText(frame.health.name, playerName)
        frame.specText:SetShown(wantSpecName)
        frame.specText:SetText(specName or "")
        if specName then GC.UI:FitFontToText(frame.specText, specName) end
        if wantSpecName and slot.secretSpec then
            local ok = GC.API:DisplayArenaSpecName(frame.specText, slot.index)
            frame.specRoutes.name = ok and "info" or "none"
        end
    else
        -- One line: the specialization or the player, as chosen.
        local displayName = specName or playerName
        frame.health.name:SetText(displayName)
        GC.UI:FitFontToText(frame.health.name, displayName)
        frame.specText:Hide()
        -- With the spec secret the client's info table is the only source.
        if slot.secretSpec and (slot.prep or wantSpecName) then
            local ok = GC.API:DisplayArenaSpecName(frame.health.name, slot.index)
            frame.specRoutes.name = ok and "info" or "none"
        end
    end
    local textColor = GC.Config:Get("colors.text") or { 1, 1, 1, 1 }
    if config.classColorName then
        local red, green, blue = GC.UI:GetClassColor(slot.classFile)
        frame.health.name:SetTextColor(red, green, blue)
        frame.specText:SetTextColor(red, green, blue)
    else
        frame.health.name:SetTextColor(textColor[1], textColor[2], textColor[3], textColor[4] or 1)
        frame.specText:SetTextColor(textColor[1], textColor[2], textColor[3], textColor[4] or 1)
    end
    frame.health.value:SetTextColor(textColor[1], textColor[2], textColor[3], textColor[4] or 1)

    -- The big icon: the specialization when that is what is asked for, else the
    -- unit portrait or class icon. If none of those can be had -- the class is
    -- hidden and no unit exists yet, as in the preparation room -- the secret
    -- spec icon is better than leaving a question mark.
    frame.portraitIsSecretSpec = false
    if self:ApplySpecPortrait(frame, slot.spec and slot.spec.icon) then
        -- specialization icon applied
    elseif slot.secretSpec and not GC.Config:Get("frames.showPortrait")
        and GC.Config:Get("frames.portraitStyle") == "SPEC_ICON"
        and self:ApplySecretSpecIcon(frame, frame.portrait, slot.index, "portrait") then
        frame.portraitIsSecretSpec = true
    else
        local shown = GC.UI:SetUnitPortrait(frame.portrait, slot.unit, slot.classFile)
        if not shown and slot.secretSpec and self:ApplySecretSpecIcon(frame, frame.portrait, slot.index, "portrait") then
            frame.portraitIsSecretSpec = true
        end
    end

    -- The small corner icon.
    if slot.secretSpec and GC.API:HasSecretSpecDisplay() then
        if not self:ApplySecretSpecIcon(frame, frame.specIcon, slot.index, "corner") then
            frame.specIcon:SetTexture("Interface\\Icons\\INV_Misc_QuestionMark")
        end
        frame.specIcon:SetAlpha(1)
    else
        frame.specIcon:SetTexture((slot.spec and slot.spec.icon) or "Interface\\Icons\\INV_Misc_QuestionMark")
        frame.specIcon:SetAlpha(1)
    end
    -- Not twice: when the big icon already is the specialization the corner icon
    -- would only repeat it.
    frame.specIcon:SetShown(config.showSpecIcon and not frame.portraitIsSecretSpec and true or false)
    if slot.secretSpec and config.showHealer and GC.API:HasRoleDisplay() then
        -- The role is hidden along with the spec, so there is nothing to test:
        -- the client is asked to draw the healer icon, or nothing.
        frame.healer:Hide()
        frame.healerIcon:SetShown(GC.API:DisplayArenaRoleIcon(frame.healerIcon, slot.index, HEALER_ONLY_ICON))
    else
        frame.healerIcon:Hide()
        frame.healer:SetShown(config.showHealer and slot.role == "HEALER" and true or false)
    end
    frame.arenaNumber:SetShown(GC.Config:Get("general.showArenaNumber") and config.showClassIcon and true or false)
    frame.deadOverlay:SetShown(slot.dead and true or false)
    self:SetAlphaFactor(slot.index, "connection",
        slot.connected and 1 or (config.disconnectedAlpha or 0.45))

    if slot.prep then
        frame.health:SetMinMaxValues(0, 100)
        frame.health:SetValue(100)
        frame.health.value:SetText("")
        frame.power:SetMinMaxValues(0, 100)
        frame.power:SetValue(100)
    elseif not preserveVitals and slot.visibility ~= "unseen" and slot.visibility ~= "seen-pending" then
        -- An unseen opponent has no unit to ask: the last values stay on screen.
        self:UpdateHealth(frame)
        self:UpdatePower(frame)
    end

    self:SetAlphaFactor(slot.index, "mystery", 1)
    self:SetVisibility(slot.index, self:WantsRow(slot) or IsPreviewActive())
end

-- Whether a row belongs on screen. In an arena that is decided the way sArena
-- decides it: by the number of opponents the match has, not by whether the unit
-- can be seen at this moment, so a stealthed or not yet loaded opponent keeps its
-- row. Outside an arena only a known opponent is drawn, and only when the
-- setting allows it.
function ArenaFrames:WantsRow(slot)
    if GC.ArenaState.active then
        return slot.exists or slot.index <= GC.ArenaState:GetOpponentCount()
    end
    return slot.exists and not GC.Config:Get("general.hideOutsideArena")
end

-- A row for an opponent nothing is known about yet or any more: full bars in the
-- last known class colour, no text, faded. sArena calls this the mystery player.
function ArenaFrames:ApplyMysteryPlayer(frame)
    frame.secretSpecIndex = nil
    frame.health:SetMinMaxValues(0, 100)
    frame.health:SetValue(100)
    frame.power:SetMinMaxValues(0, 100)
    frame.power:SetValue(100)
    frame.health.value:SetText("")
    frame.deadOverlay:Hide()
    self:ApplyHealthColor(frame, frame.classFile)
    self:SetAlphaFactor(frame.index, "mystery", GC.Config:Get("frames.stealthAlpha") or 0.55)
end

function ArenaFrames:RefreshVisibility()
    for index = 1, GC.ArenaState.maxSlots do
        local slot, frame = GC.ArenaState:Get(index), self.frames[index]
        if frame and not IsPreviewActive() then
            if self:WantsRow(slot) then
                if not slot.exists then self:ApplyMysteryPlayer(frame) end
                self:SetVisibility(index, true)
            else
                self:SetVisibility(index, false)
            end
        end
    end
end

function ArenaFrames:OnSlotUpdated(_, slot, updateReason)
    -- While the preview is up it owns the rows; a live update would overwrite
    -- a sample opponent with the real one.
    if not slot or IsPreviewActive() then return end
    local preserveVitals = updateReason == "unseen" or updateReason == "seen-pending"
    self:UpdateIdentity(self.frames[slot.index], slot, preserveVitals)
end

function ArenaFrames:OnSlotCleared(_, slot)
    if not slot or IsPreviewActive() then return end
    local frame = self.frames[slot.index]
    if frame and self:WantsRow(slot) then
        self:ApplyMysteryPlayer(frame)
        self:SetVisibility(slot.index, true)
    else
        self:SetVisibility(slot.index, false)
    end
end

function ArenaFrames:OnUnitEvent(_, slot, unitEvent)
    if not slot or IsPreviewActive() then return end
    local frame = self.frames[slot.index]
    if unitEvent == "UNIT_HEALTH" or unitEvent == "UNIT_MAXHEALTH" then
        self:UpdateHealth(frame)
    elseif unitEvent == "UNIT_POWER_UPDATE" or unitEvent == "UNIT_MAXPOWER" or unitEvent == "UNIT_DISPLAYPOWER" then
        self:UpdatePower(frame)
    else
        self:UpdateIdentity(frame, slot)
    end
end

function ArenaFrames:OnConfigChanged(_, path)
    if type(path) ~= "string" then return end
    if path:match("^frames%.") or path == "general.locked" or path == "general.scale"
        or path == "castbar.enabled" or path == "castbar.height" then self:Layout() end
    if path == "general.clickTarget" or path == "general.rightClickFocus" or path == "general.middleClick"
        or path == "general.clickThrough" then self:ApplyClickAttributes() end
    if path:match("^frames%.") or path:match("^colors%.") or path == "general.alpha"
        or path == "general.showArenaNumber" or path == "general.hideOutsideArena" then
        for index = 1, GC.ArenaState.maxSlots do
            local slot = GC.ArenaState:Get(index)
            if slot.exists and not IsPreviewActive() then self:UpdateIdentity(self.frames[index], slot) end
        end
    end
    if path == "frames.classColorHealth" then self:EnsureClassColorCVar() end
    if path:match("^colors%.") and not IsPreviewActive() then self:RefreshAppearance() end
    if IsPreviewActive() and self.previewData then self:ShowPreview(self.previewData) end
end

-- The preview is a match that is not there. Each sample opponent becomes a slot of
-- the same shape ArenaState hands out for a real one, and that slot goes through
-- UpdateIdentity -- the very function a live row is drawn by. Class colour, the
-- two text lines, the icon style, the healer marker and the health value are
-- therefore not imitated here, they are produced by the live code, and a change
-- to how a live row looks shows up in the preview without a second edit. Only
-- the numbers differ: a live row reads them from the unit, a preview row from
-- frame.preview (see UpdateHealth and UpdatePower).
function ArenaFrames:BuildPreviewSlot(index, preview)
    return {
        index = index, unit = "arena" .. index, petUnit = "arenapet" .. index,
        exists = true, prep = false, visibility = "seen", preview = true,
        name = preview.name, classFile = preview.classFile, knownClassFile = preview.classFile,
        raceFile = preview.raceFile, role = preview.role,
        spec = { id = preview.specID, name = preview.specName, icon = preview.icon,
            role = preview.role, classFile = preview.classFile },
        dead = false, connected = true,
    }
end

function ArenaFrames:ShowPreview(previews)
    self.previewData = previews
    self.previewCount = 0
    for index = 1, GC.ArenaState.maxSlots do
        if previews and previews[index] then self.previewCount = index end
    end
    self:Layout()

    for index = 1, GC.ArenaState.maxSlots do
        local frame, preview = self.frames[index], previews and previews[index]
        if not frame then return end
        if preview then
            -- A row starts from the state of an opponent in plain sight, so no
            -- state of an earlier preview or match is carried over into it.
            frame.alphaFactors = { connection = 1, range = 1, opponent = 1, feign = 1, presence = 1 }
            frame.portraitStates = {}
            frame.portrait:SetDesaturated(false)
            frame.preview = preview
            self:UpdateIdentity(frame, self:BuildPreviewSlot(index, preview))
            self:RefreshAlpha(index)
            self:SetVisibility(index, true)
        else
            frame.preview = nil
            self:SetVisibility(index, false)
        end
    end
    self:SetPreviewInteraction(true)
end

function ArenaFrames:HidePreview()
    self.previewData = nil
    self.previewCount = nil
    for index = 1, #self.frames do self.frames[index].preview = nil end
    self:SetPreviewInteraction(false)
    self:Layout()
    GC.ArenaState:RefreshAll()
end

function ArenaFrames:OnInitialize()
    for index = 1, GC.ArenaState.maxSlots do self:Build(index) end
    self:CreatePreviewHandle()
    self:Layout()
end

function ArenaFrames:OnEnable()
    GC.Events:Register("GLADIUSRELOADED_ARENA_SLOT_UPDATED", self, self.OnSlotUpdated)
    GC.Events:Register("GLADIUSRELOADED_ARENA_SLOT_CLEARED", self, self.OnSlotCleared)
    GC.Events:Register("GLADIUSRELOADED_ARENA_UNIT_EVENT", self, self.OnUnitEvent)
    GC.Events:Register("GLADIUSRELOADED_CONFIG_CHANGED", self, self.OnConfigChanged)
    GC.Events:Register("PLAYER_REGEN_ENABLED", self, self.OnCombatEnded)
    GC.Events:Register("GLADIUSRELOADED_ARENA_ACTIVE_CHANGED", self, self.OnActiveChanged)
    GC.Events:Register("PLAYER_REGEN_DISABLED", self, self.OnMatchStateChanged)
    if GC.API.isRetail then
        GC.Events:Register("PVP_MATCH_STATE_CHANGED", self, self.OnMatchStateChanged)
        GC.Events:Register("PVP_MATCH_ACTIVE", self, self.OnMatchStateChanged)
    end
    self:StartVitalsTicker()
    self:EnsureClassColorCVar()
    self:ApplyClickAttributes()
    GC.ArenaState:RefreshAll()
end

function ArenaFrames:OnDisable()
    GC.Events:UnregisterOwner(self)
    GC.Events:CancelOwnerTimers(self)
    self.vitalsTimer = nil
    self:SetPreviewInteraction(false)
    for index = 1, #self.frames do self:SetVisibility(index, false) end
end
