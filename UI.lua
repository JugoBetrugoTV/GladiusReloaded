local _, GC = ...

local UI = { framePools = {}, iconPools = {}, cooldownTexts = {}, cooldownTimerID = nil, texts = setmetatable({}, { __mode = "k" }) }
GC.UI = UI

local classColors = CUSTOM_CLASS_COLORS or RAID_CLASS_COLORS
local FALLBACK_FONT = "Fonts\\FRIZQT__.TTF"
local VALID_OUTLINES = { [""] = true, OUTLINE = true, THICKOUTLINE = true }

function UI:Pixel(value, scale)
    scale = scale or UIParent:GetEffectiveScale()
    local screenHeight = GetPhysicalScreenSize and select(2, GetPhysicalScreenSize()) or 768
    local physical = 768 / screenHeight
    return math.floor(value / physical / scale + 0.5) * physical * scale
end

function UI:GetClassColor(classFile)
    if type(classFile) ~= "string" or (GC.API and GC.API:IsSecret(classFile)) then
        return 0.32, 0.36, 0.42
    end
    local color = classColors and classColors[classFile]
    if color then return color.r, color.g, color.b end
    return 0.32, 0.36, 0.42
end

function UI:SetFont(text, face, size, outline)
    if not text or not text.SetFont then return false end
    face = type(face) == "string" and face ~= "" and face or FALLBACK_FONT
    size = math.max(7, tonumber(size) or 12)
    outline = VALID_OUTLINES[outline] and outline or "OUTLINE"
    local ok, applied = pcall(text.SetFont, text, face, size, outline)
    if ok and applied ~= false then
        text.appliedSize, text.systemFont = size, nil
        return true
    end
    pcall(text.SetFont, text, FALLBACK_FONT, size, "OUTLINE")
    text.appliedSize, text.systemFont = size, nil
    return false
end

-- A font file holds one writing system. Frizqt, like every file this addon can
-- be told to use, has only Latin letters, so a name in Cyrillic, Korean or
-- Chinese -- players from every realm of a region meet in one arena -- was drawn
-- as a row of empty boxes. The game's own font objects carry a replacement font
-- for each alphabet, so a name that contains anything outside plain ASCII is
-- set in one of those instead, at the size already chosen. Every other name
-- keeps the font from the settings.
-- The outlined game fonts are plain fonts of the client's own alphabet and drew
-- the same empty boxes, so every outline setting takes the shadowed family, whose
-- members cover the other alphabets; the shadow keeps the text readable.
local SYSTEM_FONTS = { [""] = "SystemFont_Shadow_Med1", OUTLINE = "SystemFont_Shadow_Med1", THICKOUTLINE = "SystemFont_Shadow_Med1" }

function UI:FitFontToText(text, content)
    if not text or not text.SetFontObject then return end
    local needs = false
    if type(content) == "string" then
        -- A secret string cannot be inspected, so what it holds is unknown; the
        -- font that covers more alphabets is the safe answer for it.
        needs = (GC.API and GC.API:IsSecret(content)) and true or content:find("[\128-\255]") ~= nil
    end
    if needs == (text.systemFont == true) then return end
    if needs then
        local outline = GC.Config:Get("fonts.outline") or "OUTLINE"
        local object = _G[SYSTEM_FONTS[outline] or "SystemFont_Shadow_Med1"] or _G.SystemFont_Outline
        if object and pcall(text.SetFontObject, text, object) then
            if text.SetTextHeight and text.appliedSize then pcall(text.SetTextHeight, text, text.appliedSize) end
            text.systemFont = true
        end
        return
    end
    self:SetFont(text, GC.Config:Get("fonts.face"), text.appliedSize or text.baseSize or 12,
        GC.Config:Get("fonts.outline"))
end

-- A coloured outline made of four textures. The BackdropTemplate does its
-- sizing arithmetic on the frame's own width and height, and on Midnight a
-- frame hung on another region can report those as secret numbers (53 errors
-- from Backdrop.lua in one match), so every outline that follows an anchor is
-- built from plain textures instead.
local function PlaceEdges(frame, size)
    local top, bottom, left, right = frame.edgeTop, frame.edgeBottom, frame.edgeLeft, frame.edgeRight
    top:ClearAllPoints()
    top:SetPoint("TOPLEFT")
    top:SetPoint("TOPRIGHT")
    top:SetHeight(size)
    bottom:ClearAllPoints()
    bottom:SetPoint("BOTTOMLEFT")
    bottom:SetPoint("BOTTOMRIGHT")
    bottom:SetHeight(size)
    left:ClearAllPoints()
    left:SetPoint("TOPLEFT", frame, "TOPLEFT", 0, -size)
    left:SetPoint("BOTTOMLEFT", frame, "BOTTOMLEFT", 0, size)
    left:SetWidth(size)
    right:ClearAllPoints()
    right:SetPoint("TOPRIGHT", frame, "TOPRIGHT", 0, -size)
    right:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", 0, size)
    right:SetWidth(size)
end

function UI:CreateEdgeFrame(parent, size, red, green, blue, alpha)
    local frame = CreateFrame("Frame", nil, parent)
    frame.edgeTop = frame:CreateTexture(nil, "BORDER")
    frame.edgeBottom = frame:CreateTexture(nil, "BORDER")
    frame.edgeLeft = frame:CreateTexture(nil, "BORDER")
    frame.edgeRight = frame:CreateTexture(nil, "BORDER")
    function frame:SetEdgeSize(value)
        PlaceEdges(self, math.max(1, value or 1))
    end
    function frame:SetEdgeColor(r, g, b, a)
        self.edgeTop:SetColorTexture(r, g, b, a or 1)
        self.edgeBottom:SetColorTexture(r, g, b, a or 1)
        self.edgeLeft:SetColorTexture(r, g, b, a or 1)
        self.edgeRight:SetColorTexture(r, g, b, a or 1)
    end
    frame:SetEdgeSize(size)
    frame:SetEdgeColor(red or 0, green or 0, blue or 0, alpha or 1)
    return frame
end

function UI:CreateBackdrop(frame, radiusStyle)
    local backdrop = frame:CreateTexture(nil, "BACKGROUND", nil, -8)
    backdrop:SetAllPoints(frame)
    local background = GC.Config:Get("colors.background") or { 0.025, 0.03, 0.04, 0.96 }
    backdrop:SetColorTexture(background[1], background[2], background[3], background[4] or 1)

    local color = GC.Config:Get("colors.border") or { 0.16, 0.19, 0.24, 1 }
    local border = self:CreateEdgeFrame(frame, 1, color[1], color[2], color[3], color[4])
    border:SetPoint("TOPLEFT", -1, 1)
    border:SetPoint("BOTTOMRIGHT", 1, -1)
    frame.backdrop, frame.border, frame.radiusStyle = backdrop, border, radiusStyle or "dark"
    return backdrop, border
end

function UI:CreateStatusBar(parent, height)
    local bar = CreateFrame("StatusBar", nil, parent)
    bar:SetStatusBarTexture("Interface\\TargetingFrame\\UI-StatusBar")
    bar:SetMinMaxValues(0, 1)
    bar:SetValue(1)
    bar:SetHeight(height or 16)
    bar.background = bar:CreateTexture(nil, "BACKGROUND")
    bar.background:SetAllPoints()
    bar.background:SetColorTexture(0.055, 0.065, 0.08, 1)
    return bar
end

function UI:CreateText(parent, size, justify)
    local font = GC.Config:Get("fonts.face") or FALLBACK_FONT
    local outline = GC.Config:Get("fonts.outline") or "OUTLINE"
    local text = parent:CreateFontString(nil, "OVERLAY")
    self:SetFont(text, font, size or GC.Config:Get("fonts.size") or 12, outline)
    text:SetJustifyH(justify or "LEFT")
    text:SetShadowOffset(1, -1)
    text:SetShadowColor(0, 0, 0, 1)
    text.baseSize = size or 12
    self.texts[text] = true
    return text
end

function UI:RefreshFonts()
    local face = GC.Config:Get("fonts.face") or FALLBACK_FONT
    local outline = GC.Config:Get("fonts.outline") or "OUTLINE"
    local delta = (GC.Config:Get("fonts.size") or 12) - 12
    local shadow = GC.Config:Get("fonts.shadow")
    for text in pairs(self.texts) do
        if text and text.SetFont then
            self:SetFont(text, face, math.max(7, (text.baseSize or 12) + delta), text.forceOutline or outline)
            text:SetShadowOffset(shadow and 1 or 0, shadow and -1 or 0)
        else
            self.texts[text] = nil
        end
    end
end

function UI:ApplyFrameTheme(frame)
    local background = GC.Config:Get("colors.background")
    local border = GC.Config:Get("colors.border")
    if frame.backdrop and background then frame.backdrop:SetColorTexture(background[1], background[2], background[3], background[4] or 1) end
    if frame.border and frame.border.SetEdgeColor and border then
        frame.border:SetEdgeColor(border[1], border[2], border[3], border[4] or 1)
    end
end

function UI:SetUnitPortrait(texture, unit, classFile)
    local existsOK, exists = pcall(UnitExists, unit)
    if not existsOK then exists = false end
    if GC.API and GC.API:IsSecret(exists) then exists = false end
    if GC.Config:Get("frames.showPortrait") and exists and SetPortraitTexture then
        -- Retail can refuse a portrait for a protected unit. Fall back to the
        -- class icon instead of raising an error inside a frame update.
        if pcall(SetPortraitTexture, texture, unit) then
            texture:SetTexCoord(0.08, 0.92, 0.08, 0.92)
            return true
        end
    end
    local atlas = type(classFile) == "string" and not (GC.API and GC.API:IsSecret(classFile))
        and "classicon-" .. classFile:lower() or nil
    local shown = atlas ~= nil and texture.SetAtlas ~= nil
    if shown then texture:SetAtlas(atlas, false) else texture:SetTexture("Interface\\Icons\\INV_Misc_QuestionMark") end
    texture:SetTexCoord(0, 1, 0, 1)
    -- False means nothing real was available and the question mark is only a
    -- placeholder, so the caller can try something better before leaving it.
    return shown
end

function UI:SetMovable(frame, enabled, onSave)
    frame:SetMovable(enabled)
    -- Secure arena buttons must remain mouse-enabled while position locking is active.
    frame:EnableMouse(true)
    if enabled then
        frame:RegisterForDrag("LeftButton")
    else
        frame:RegisterForDrag()
    end
    frame:SetScript("OnDragStart", enabled and function(self)
        if not InCombatLockdown() then self:StartMoving() end
    end or nil)
    frame:SetScript("OnDragStop", enabled and function(self)
        self:StopMovingOrSizing()
        if onSave then onSave(self) end
    end or nil)
end

function UI:CreateCooldownIcon(parent, size)
    local icon = CreateFrame("Frame", nil, parent)
    icon:SetSize(size, size)

    icon.texture = icon:CreateTexture(nil, "ARTWORK")
    icon.texture:SetAllPoints()
    icon.texture:SetTexCoord(0.08, 0.92, 0.08, 0.92)

    icon.gloss = icon:CreateTexture(nil, "ARTWORK", nil, 1)
    icon.gloss:SetAllPoints()
    icon.gloss:SetTexture("Interface\\AddOns\\GladiusReloaded\\Media\\Gladius\\Gloss.tga")
    icon.gloss:SetVertexColor(1, 1, 1, 0.4)

    icon.cooldown = CreateFrame("Cooldown", nil, icon, "CooldownFrameTemplate")
    icon.cooldown:SetAllPoints()
    icon.cooldown.noCooldownCount = true
    if icon.cooldown.SetDrawEdge then icon.cooldown:SetDrawEdge(false) end
    -- Native countdown text scales inconsistently across Retail and Classic.
    -- The spiral remains visible; module-owned labels provide compact text.
    if icon.cooldown.SetHideCountdownNumbers then icon.cooldown:SetHideCountdownNumbers(true) end

    icon.count = UI:CreateText(icon, 10, "RIGHT")
    icon.count:SetPoint("BOTTOMRIGHT", -1, 1)

    -- The remaining time is the main information on an icon, so it is large,
    -- outlined and in the middle; the border is two pixels of the state colour.
    local timerSize = math.max(9, math.floor((size or 24) * 0.36 + 0.5))
    icon.timer = UI:CreateText(icon, timerSize, "CENTER")
    icon.timer:SetPoint("CENTER", 0, 0)
    icon.timer:SetTextColor(1, 1, 1)
    icon.timer.forceOutline = "OUTLINE"
    UI:SetFont(icon.timer, GC.Config:Get("fonts.face") or FALLBACK_FONT, timerSize, "OUTLINE")

    icon.border = icon:CreateTexture(nil, "OVERLAY")
    icon.border:SetPoint("TOPLEFT", -2, 2)
    icon.border:SetPoint("BOTTOMRIGHT", 2, -2)
    icon.border:SetColorTexture(0.12, 0.14, 0.18, 1)
    icon.border:SetDrawLayer("BACKGROUND", 0)
    icon:Hide()
    return icon
end

function UI:ClearCooldown(cooldown)
    if not cooldown then return end
    local icon = cooldown and cooldown:GetParent()
    if icon then
        UI.cooldownTexts[icon] = nil
        if icon.timer then icon.timer:SetText("") end
    end
    if cooldown.Clear then
        cooldown:Clear()
    else
        cooldown:SetCooldown(0, 0)
    end
end

function UI:SetIconBorder(icon, color)
    if icon and icon.border and color then
        icon.border:SetColorTexture(color[1], color[2], color[3], color[4] or 1)
    end
end

-- The width of the coloured frame round an icon; 0 takes it away.
function UI:SetIconBorderSize(icon, size)
    if not icon or not icon.border then return end
    size = math.max(0, tonumber(size) or 2)
    icon.border:ClearAllPoints()
    icon.border:SetPoint("TOPLEFT", -size, size)
    icon.border:SetPoint("BOTTOMRIGHT", size, -size)
end

-- Free placement. While the arena preview is on, an icon can be dragged with the
-- left mouse button. spec.get() answers the current offsets, spec.set(x, y,
-- final) takes new ones: while the mouse moves final is false and only the
-- layout follows, on release it is true and the value is saved as a setting.
function UI:EnableIconDrag(icon, spec)
    if not icon or not spec then return end
    icon:EnableMouse(true)
    icon:RegisterForDrag("LeftButton")
    icon:SetScript("OnDragStart", function(self)
        if InCombatLockdown() then return end
        local scale = self:GetEffectiveScale()
        if not scale or scale <= 0 then scale = 1 end
        local cursorX, cursorY = GetCursorPosition()
        local startX, startY = spec.get()
        local state = { cx = cursorX / scale, cy = cursorY / scale, ox = startX or 0, oy = startY or 0 }
        state.x, state.y = state.ox, state.oy
        self.dragState = state
        self:SetScript("OnUpdate", function()
            local x, y = GetCursorPosition()
            state.x = state.ox + (x / scale - state.cx)
            state.y = state.oy + (y / scale - state.cy)
            spec.set(state.x, state.y, false)
        end)
    end)
    icon:SetScript("OnDragStop", function(self)
        local state = self.dragState
        self:SetScript("OnUpdate", nil)
        self.dragState = nil
        if state then spec.set(state.x, state.y, true) end
    end)
end

function UI:DisableIconDrag(icon)
    if not icon then return end
    icon:SetScript("OnDragStart", nil)
    icon:SetScript("OnDragStop", nil)
    icon:SetScript("OnUpdate", nil)
    icon.dragState = nil
    icon:EnableMouse(false)
end

-- The drag spec for a setting section that has offsetX and offsetY. apply()
-- redraws the icons of every row while the mouse is moving.
function UI:OffsetDragSpec(section, apply)
    local function clamp(value)
        return GC.Utils.Clamp(math.floor((tonumber(value) or 0) + 0.5), -400, 400)
    end
    return {
        get = function()
            return GC.Config:Get(section .. ".offsetX") or 0, GC.Config:Get(section .. ".offsetY") or 0
        end,
        set = function(x, y, final)
            x, y = clamp(x), clamp(y)
            if final then
                GC.Config:Set(section .. ".offsetX", x)
                GC.Config:Set(section .. ".offsetY", y)
            else
                local config = GC.Config:Get(section)
                config.offsetX, config.offsetY = x, y
                apply()
            end
        end,
    }
end

function UI:FormatCooldownText(seconds)
    if seconds >= 60 then return tostring(math.ceil(seconds / 60)) .. "m" end
    if seconds >= 10 then return tostring(math.ceil(seconds)) end
    return string.format("%.1f", math.max(0, seconds))
end

function UI:TickCooldownTexts()
    self.cooldownTimerID = nil
    local now, active = GetTime(), false
    for icon, finish in pairs(self.cooldownTexts) do
        local remaining = finish - now
        if remaining <= 0 or not icon:IsShown() then
            self.cooldownTexts[icon] = nil
            icon.timer:SetText("")
        else
            icon.timer:SetText(self:FormatCooldownText(remaining))
            active = true
        end
    end
    if active then
        self.cooldownTimerID = GC.Events:Schedule(0.1, self, function(owner) owner:TickCooldownTexts() end)
    end
end

function UI:SetCooldown(icon, startTime, duration, showText)
    if not icon or not icon.cooldown then return end
    icon.cooldown:SetCooldown(startTime, duration)
    if showText ~= false and type(startTime) == "number" and type(duration) == "number" and duration > 0 then
        self.cooldownTexts[icon] = startTime + duration
        if not self.cooldownTimerID then self:TickCooldownTexts() end
    elseif icon.timer then
        self.cooldownTexts[icon] = nil
        icon.timer:SetText("")
    end
end

function UI:ResetRuntime()
    self.cooldownTimerID = nil
    for icon in pairs(self.cooldownTexts) do
        if icon and icon.timer then icon.timer:SetText("") end
        self.cooldownTexts[icon] = nil
    end
end
