local _, GC = ...

local Theme = {}
GC.OptionsTheme = Theme

Theme.widgetType = "GladiusReloadedConfigFrame"

local WHITE = "Interface\\Buttons\\WHITE8X8"
local FONT = "Fonts\\FRIZQT__.TTF"
local COLORS = {
    window = { 0.014, 0.017, 0.022, 0.985 },
    header = { 0.021, 0.025, 0.032, 1 },
    panel = { 0.029, 0.034, 0.042, 0.98 },
    panelRaised = { 0.038, 0.044, 0.054, 1 },
    hover = { 0.055, 0.063, 0.076, 1 },
    border = { 0.125, 0.145, 0.174, 1 },
    borderSoft = { 0.082, 0.100, 0.126, 1 },
    accent = { 0.240, 0.720, 1.000, 1 },
    accentHover = { 0.320, 0.790, 1.000, 1 },
    accentMuted = { 0.044, 0.205, 0.300, 0.96 },
    violet = { 0.570, 0.480, 0.940, 1 },
    green = { 0.250, 0.860, 0.580, 1 },
    text = { 0.930, 0.950, 0.980, 1 },
    muted = { 0.520, 0.580, 0.670, 1 },
    gold = { 0.945, 0.725, 0.245, 1 },
}

local CATEGORY_ACTIVITY = {
    castbar = function() return GC.Config:Get("castbar.enabled") end,
    trinkets = function() return GC.Config:Get("trinket.enabled") or GC.Config:Get("racials.enabled") end,
    buffs = function() return GC.Config:Get("buffs.enabled") end,
    debuffs = function() return GC.Config:Get("debuffs.enabled") end,
    dr = function() return GC.Config:Get("dr.enabled") end,
    combat = function()
        return GC.Config:Get("auraOverlay.enabled") or GC.Config:Get("partySupport.enabled")
            or GC.Config:Get("arenaNameplates.enabled") or GC.Config:Get("shadowsight.enabled")
    end,
}

local function SetColor(texture, color)
    texture:SetColorTexture(color[1], color[2], color[3], color[4] or 1)
end

local function AddBackground(frame, key, color, left, right, top, bottom)
    local texture = frame[key]
    if not texture then
        texture = frame:CreateTexture(nil, "BACKGROUND", nil, -7)
        frame[key] = texture
    end
    texture:ClearAllPoints()
    texture:SetPoint("TOPLEFT", left or 0, top or 0)
    texture:SetPoint("BOTTOMRIGHT", right or 0, bottom or 0)
    SetColor(texture, color)
    return texture
end

local function AddBorder(frame, key, color, inset)
    local border = frame[key]
    if not border then
        border = {}
        for index = 1, 4 do
            border[index] = frame:CreateTexture(nil, "BORDER", nil, 2)
        end
        frame[key] = border
    end
    inset = inset or 0
    border[1]:ClearAllPoints()
    border[1]:SetPoint("TOPLEFT", inset, -inset)
    border[1]:SetPoint("TOPRIGHT", -inset, -inset)
    border[1]:SetHeight(1)
    border[2]:ClearAllPoints()
    border[2]:SetPoint("BOTTOMLEFT", inset, inset)
    border[2]:SetPoint("BOTTOMRIGHT", -inset, inset)
    border[2]:SetHeight(1)
    border[3]:ClearAllPoints()
    border[3]:SetPoint("TOPLEFT", inset, -inset)
    border[3]:SetPoint("BOTTOMLEFT", inset, inset)
    border[3]:SetWidth(1)
    border[4]:ClearAllPoints()
    border[4]:SetPoint("TOPRIGHT", -inset, -inset)
    border[4]:SetPoint("BOTTOMRIGHT", -inset, inset)
    border[4]:SetWidth(1)
    for index = 1, 4 do SetColor(border[index], color) end
    return border
end

local function SetBorderColor(border, color)
    if not border then return end
    for index = 1, 4 do SetColor(border[index], color) end
end

local function SetFont(fontString, size, color)
    if not fontString or not fontString.SetFont then return end
    fontString:SetFont(FONT, size or 11, "")
    if color then fontString:SetTextColor(color[1], color[2], color[3], color[4] or 1) end
    fontString:SetShadowOffset(1, -1)
    fontString:SetShadowColor(0, 0, 0, 0.9)
end

-- Controls the settings window builds for itself.
--
-- AceConfigDialog lets every option name the widget type it is built with
-- (dialogControl). Each control below is registered under a name of its own --
-- GladiusReloaded_CheckBox and so on -- by running AceGUI's stock constructor
-- and styling the result. AceGUI pools released widgets by their type name, so
-- these never enter the pool other addons draw from; they can keep their styling
-- for good without anyone else ever receiving one. Only the dropdown's pull-out
-- list is left alone: the dropdown borrows it from the shared pool.

local function AnchorBorder(border, frame, left, right, top, bottom)
    left, right, top, bottom = left or 0, right or 0, top or 0, bottom or 0
    border[1]:ClearAllPoints()
    border[1]:SetPoint("TOPLEFT", frame, "TOPLEFT", left, top)
    border[1]:SetPoint("TOPRIGHT", frame, "TOPRIGHT", right, top)
    border[2]:ClearAllPoints()
    border[2]:SetPoint("BOTTOMLEFT", frame, "BOTTOMLEFT", left, bottom)
    border[2]:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", right, bottom)
    border[3]:ClearAllPoints()
    border[3]:SetPoint("TOPLEFT", frame, "TOPLEFT", left, top)
    border[3]:SetPoint("BOTTOMLEFT", frame, "BOTTOMLEFT", left, bottom)
    border[4]:ClearAllPoints()
    border[4]:SetPoint("TOPRIGHT", frame, "TOPRIGHT", right, top)
    border[4]:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", right, bottom)
end

local function StyleControlCard(widget, minimumHeight)
    local frame = widget and widget.frame
    if not frame then return end
    if widget.SetHeight and frame:GetHeight() < minimumHeight then widget:SetHeight(minimumHeight) end
    if frame._grControlBackground then frame._grControlBackground:Hide() end
    if frame._grControlBorder then
        for index = 1, 4 do frame._grControlBorder[index]:Hide() end
    end
end

local function SkinButton(widget)
    local frame = widget.frame
    if widget.SetHeight and frame:GetHeight() < 32 then widget:SetHeight(32) end
    if not frame._grTemplateTexturesHidden then
        for index = 1, frame:GetNumRegions() do
            local region = select(index, frame:GetRegions())
            if region and region.GetObjectType and region:GetObjectType() == "Texture" then region:SetAlpha(0) end
        end
        if frame.NineSlice then frame.NineSlice:Hide() end
        frame._grTemplateTexturesHidden = true
    end
    local normal = frame.GetNormalTexture and frame:GetNormalTexture()
    local pushed = frame.GetPushedTexture and frame:GetPushedTexture()
    local disabled = frame.GetDisabledTexture and frame:GetDisabledTexture()
    local highlight = frame.GetHighlightTexture and frame:GetHighlightTexture()
    if normal then normal:SetAlpha(0) end
    if pushed then pushed:SetAlpha(0) end
    if disabled then disabled:SetAlpha(0) end
    if highlight then highlight:SetAlpha(0) end
    AddBackground(frame, "_grBackground", COLORS.panelRaised, 0, -8, 0, 0)
    local border = AddBorder(frame, "_grBorder", COLORS.borderSoft)
    AnchorBorder(border, frame, 0, -8, 0, 0)
    SetFont(widget.text or (frame.GetFontString and frame:GetFontString()), 11, COLORS.text)
    if not frame._grHoverHooked then
        frame:HookScript("OnEnter", function(self)
            if self._grBackground then SetColor(self._grBackground, COLORS.accentMuted) end
            if self._grBorder then for i = 1, 4 do SetColor(self._grBorder[i], COLORS.accent) end end
        end)
        frame:HookScript("OnLeave", function(self)
            if self._grBackground then SetColor(self._grBackground, COLORS.panelRaised) end
            if self._grBorder then for i = 1, 4 do SetColor(self._grBorder[i], COLORS.borderSoft) end end
        end)
        frame._grHoverHooked = true
    end
end

local function SkinCheckBox(widget)
    StyleControlCard(widget, 32)
    -- AceGUI creates checkbg, check and highlight in the constructor, but the
    -- widget can also arrive from another addon's copy of AceGUI-3.0, where the
    -- internals are not ours to rely on. Every field is checked before use so a
    -- missing one costs the tick mark its colour, not the whole page.
    local checkbg, check, highlight = widget.checkbg, widget.check, widget.highlight
    if checkbg then
        checkbg:ClearAllPoints()
        checkbg:SetPoint("LEFT", widget.frame, "LEFT", 8, 0)
        checkbg:SetTexture(WHITE)
        checkbg:SetTexCoord(0, 1, 0, 1)
        checkbg:SetSize(18, 18)
        checkbg:SetVertexColor(COLORS.panelRaised[1], COLORS.panelRaised[2], COLORS.panelRaised[3], 1)
    end
    if check then
        check:SetTexture(WHITE)
        check:SetTexCoord(0, 1, 0, 1)
        check:SetBlendMode("BLEND")
        check:ClearAllPoints()
        if checkbg then
            check:SetPoint("TOPLEFT", checkbg, "TOPLEFT", 4, -4)
            check:SetPoint("BOTTOMRIGHT", checkbg, "BOTTOMRIGHT", -4, 4)
        else
            check:SetPoint("LEFT", widget.frame, "LEFT", 12, 0)
            check:SetSize(10, 10)
        end
        check:SetVertexColor(COLORS.accent[1], COLORS.accent[2], COLORS.accent[3], 1)
    end
    if highlight and checkbg then
        highlight:SetTexture(WHITE)
        highlight:SetAllPoints(checkbg)
        highlight:SetVertexColor(COLORS.accentHover[1], COLORS.accentHover[2], COLORS.accentHover[3], 0.18)
    end
    if checkbg then
        local border = AddBorder(widget.frame, "_grCheckBorder", COLORS.borderSoft)
        for index = 1, 4 do border[index]:ClearAllPoints() end
        border[1]:SetPoint("TOPLEFT", checkbg, "TOPLEFT", 0, 0)
        border[1]:SetPoint("TOPRIGHT", checkbg, "TOPRIGHT", 0, 0)
        border[2]:SetPoint("BOTTOMLEFT", checkbg, "BOTTOMLEFT", 0, 0)
        border[2]:SetPoint("BOTTOMRIGHT", checkbg, "BOTTOMRIGHT", 0, 0)
        border[3]:SetPoint("TOPLEFT", checkbg, "TOPLEFT", 0, 0)
        border[3]:SetPoint("BOTTOMLEFT", checkbg, "BOTTOMLEFT", 0, 0)
        border[4]:SetPoint("TOPRIGHT", checkbg, "TOPRIGHT", 0, 0)
        border[4]:SetPoint("BOTTOMRIGHT", checkbg, "BOTTOMRIGHT", 0, 0)
    end
    SetFont(widget.text, 11, COLORS.text)
    SetFont(widget.desc, 10, COLORS.muted)
end

local function SkinSlider(widget)
    StyleControlCard(widget, 64)
    widget.label:ClearAllPoints()
    widget.label:SetPoint("TOPLEFT", widget.frame, "TOPLEFT", 10, -7)
    widget.label:SetPoint("TOPRIGHT", widget.frame, "TOPRIGHT", -88, -7)
    widget.label:SetJustifyH("LEFT")
    widget.label:SetHeight(16)

    widget.editbox:ClearAllPoints()
    widget.editbox:SetPoint("TOPRIGHT", widget.frame, "TOPRIGHT", -16, -5)
    widget.editbox:SetSize(64, 20)
    widget.editbox:SetJustifyH("CENTER")
    widget.slider:ClearAllPoints()
    widget.slider:SetPoint("TOPLEFT", widget.frame, "TOPLEFT", 11, -34)
    widget.slider:SetPoint("TOPRIGHT", widget.frame, "TOPRIGHT", -19, -34)
    widget.slider:SetHeight(7)
    SetFont(widget.label, 10, widget.disabled and COLORS.muted or COLORS.text)
    SetFont(widget.lowtext, 9, COLORS.muted)
    SetFont(widget.hightext, 9, COLORS.muted)

    widget.lowtext:ClearAllPoints()
    widget.lowtext:SetPoint("TOPLEFT", widget.slider, "BOTTOMLEFT", 0, -4)
    widget.hightext:ClearAllPoints()
    widget.hightext:SetPoint("TOPRIGHT", widget.slider, "BOTTOMRIGHT", 0, -4)
    if widget.slider.SetBackdrop then
        widget.slider:SetBackdrop({ bgFile = WHITE, edgeFile = WHITE, edgeSize = 1 })
        widget.slider:SetBackdropColor(COLORS.window[1], COLORS.window[2], COLORS.window[3], 1)
        widget.slider:SetBackdropBorderColor(COLORS.border[1], COLORS.border[2], COLORS.border[3], 1)
    end
    widget.slider:SetThumbTexture(WHITE)
    local thumb = widget.slider:GetThumbTexture()
    if thumb then
        thumb:SetSize(13, 17)
        thumb:SetVertexColor(COLORS.accent[1], COLORS.accent[2], COLORS.accent[3], widget.disabled and 0.35 or 1)
        if not widget.slider._grFill then
            widget.slider._grFill = widget.slider:CreateTexture(nil, "ARTWORK", nil, 1)
        end
        widget.slider._grFill:ClearAllPoints()
        widget.slider._grFill:SetPoint("TOPLEFT", widget.slider, "TOPLEFT", 1, -1)
        widget.slider._grFill:SetPoint("BOTTOMLEFT", widget.slider, "BOTTOMLEFT", 1, 1)
        widget.slider._grFill:SetPoint("RIGHT", thumb, "CENTER", 0, 0)
        SetColor(widget.slider._grFill, widget.disabled and COLORS.border or COLORS.accentMuted)
    end
    if widget.editbox and widget.editbox.SetBackdrop then
        widget.editbox:SetBackdrop({ bgFile = WHITE, edgeFile = WHITE, edgeSize = 1 })
        widget.editbox:SetBackdropColor(COLORS.window[1], COLORS.window[2], COLORS.window[3], 1)
        widget.editbox:SetBackdropBorderColor(COLORS.accentMuted[1], COLORS.accentMuted[2], COLORS.accentMuted[3], 1)
    end
    if widget.editbox then
        local inputColor = widget.disabled and COLORS.muted or COLORS.accentHover
        widget.editbox:SetTextColor(inputColor[1], inputColor[2], inputColor[3])
        widget.editbox:SetFont(FONT, 10, "")
        if not widget.editbox._grThemeFocus then
            widget.editbox:HookScript("OnEnter", function(self)
                if self.SetBackdropBorderColor then self:SetBackdropBorderColor(COLORS.accent[1], COLORS.accent[2], COLORS.accent[3], 1) end
            end)
            widget.editbox:HookScript("OnLeave", function(self)
                if self.SetBackdropBorderColor then self:SetBackdropBorderColor(COLORS.accentMuted[1], COLORS.accentMuted[2], COLORS.accentMuted[3], 1) end
            end)
            widget.editbox._grThemeFocus = true
        end
    end
    if not widget.slider._grThemeHover then
        widget.slider:HookScript("OnEnter", function(self)
            if self.SetBackdropBorderColor then self:SetBackdropBorderColor(COLORS.accent[1], COLORS.accent[2], COLORS.accent[3], 1) end
        end)
        widget.slider:HookScript("OnLeave", function(self)
            if self.SetBackdropBorderColor then self:SetBackdropBorderColor(COLORS.border[1], COLORS.border[2], COLORS.border[3], 1) end
        end)
        widget.slider._grThemeHover = true
    end
end

local function SkinDropdown(widget)
    StyleControlCard(widget, 58)
    local name = widget.dropdown and widget.dropdown:GetName()
    if name then
        for _, suffix in ipairs({ "Left", "Middle", "Right" }) do
            local texture = _G[name .. suffix]
            if texture then texture:SetAlpha(0) end
        end
    end
    AddBackground(widget.frame, "_grDropdownBackground", COLORS.window, 8, -16, -23, 5)
    local border = AddBorder(widget.frame, "_grDropdownBorder", COLORS.borderSoft)
    AnchorBorder(border, widget.frame, 8, -16, -23, 5)
    widget.label:ClearAllPoints()
    widget.label:SetPoint("TOPLEFT", widget.frame, "TOPLEFT", 10, -6)
    widget.label:SetPoint("TOPRIGHT", widget.frame, "TOPRIGHT", -18, -6)
    widget.label:SetJustifyH("LEFT")
    widget.text:ClearAllPoints()
    widget.text:SetPoint("LEFT", widget.frame, "LEFT", 18, -11)
    widget.text:SetPoint("RIGHT", widget.frame, "RIGHT", -45, -11)
    widget.text:SetJustifyH("LEFT")
    SetFont(widget.label, 10, COLORS.muted)
    SetFont(widget.text, 10, widget.disabled and COLORS.muted or COLORS.text)
    if widget.button and widget.button.GetNormalTexture then
        local arrow = widget.button:GetNormalTexture()
        if arrow then arrow:SetAlpha(0) end
    end
    if not widget.frame._grDropdownArrow then
        widget.frame._grDropdownArrow = widget.frame:CreateFontString(nil, "OVERLAY")
        widget.frame._grDropdownArrow:SetPoint("RIGHT", widget.frame, "RIGHT", -25, -11)
        SetFont(widget.frame._grDropdownArrow, 11, COLORS.accent)
        widget.frame._grDropdownArrow:SetText("v")
    end
    SetFont(widget.frame._grDropdownArrow, 11, widget.disabled and COLORS.muted or COLORS.accent)
    if widget.button_cover then
        widget.button_cover:ClearAllPoints()
        widget.button_cover:SetPoint("TOPLEFT", widget.frame, "TOPLEFT", 8, -23)
        widget.button_cover:SetPoint("BOTTOMRIGHT", widget.frame, "BOTTOMRIGHT", -16, 5)
        if not widget.button_cover._grThemeHover then
            widget.button_cover:HookScript("OnEnter", function()
                SetColor(widget.frame._grDropdownBackground, COLORS.hover)
                SetBorderColor(widget.frame._grDropdownBorder, COLORS.accent)
            end)
            widget.button_cover:HookScript("OnLeave", function()
                SetColor(widget.frame._grDropdownBackground, COLORS.window)
                SetBorderColor(widget.frame._grDropdownBorder, COLORS.borderSoft)
            end)
            widget.button_cover._grThemeHover = true
        end
    end
end

local function HideInputTextures(editbox)
    if not editbox or editbox._grTexturesHidden then return end
    for index = 1, editbox:GetNumRegions() do
        local region = select(index, editbox:GetRegions())
        if region and region.GetObjectType and region:GetObjectType() == "Texture" then region:SetAlpha(0) end
    end
    editbox._grTexturesHidden = true
end

local function SkinEditBox(widget)
    StyleControlCard(widget, 48)
    HideInputTextures(widget.editbox)
    AddBackground(widget.editbox, "_grInputBackground", COLORS.panelRaised, -4, 2, 2, -2)
    AddBorder(widget.editbox, "_grInputBorder", COLORS.borderSoft)
    SetFont(widget.label, 10, COLORS.muted)
    if widget.editbox then widget.editbox:SetTextColor(COLORS.text[1], COLORS.text[2], COLORS.text[3]) end
    if widget.button then SkinButton({ frame = widget.button, text = widget.button:GetFontString() }) end
end

local function SkinEmbeddedScrollButton(button, glyph)
    if type(button) ~= "table" or not button.GetNumRegions then return end
    if not button._grTemplateTexturesHidden then
        for index = 1, button:GetNumRegions() do
            local region = select(index, button:GetRegions())
            if region and region.GetObjectType and region:GetObjectType() == "Texture" then region:SetAlpha(0) end
        end
        button._grTemplateTexturesHidden = true
    end
    AddBackground(button, "_grBackground", COLORS.panelRaised, 0, 0, 0, 0)
    AddBorder(button, "_grBorder", COLORS.borderSoft)
    if not button._grGlyph then
        button._grGlyph = button:CreateFontString(nil, "OVERLAY")
        button._grGlyph:SetPoint("CENTER")
    end
    SetFont(button._grGlyph, 9, COLORS.accent)
    button._grGlyph:SetText(glyph)
end

local function SkinEmbeddedScrollBar(scrollbar)
    if not scrollbar then return end
    AddBackground(scrollbar, "_grTrack", COLORS.panel, 2, -2, -16, 16)
    scrollbar:SetThumbTexture(WHITE)
    local thumb = scrollbar:GetThumbTexture()
    if thumb then
        thumb:SetSize(11, 32)
        thumb:SetVertexColor(COLORS.accent[1], COLORS.accent[2], COLORS.accent[3], 1)
    end
    local name = scrollbar:GetName()
    SkinEmbeddedScrollButton(scrollbar.ScrollUpButton or (name and _G[name .. "ScrollUpButton"]), "^")
    SkinEmbeddedScrollButton(scrollbar.ScrollDownButton or (name and _G[name .. "ScrollDownButton"]), "v")
end

local function SkinMultiLine(widget)
    StyleControlCard(widget, 132)
    if widget.scrollBG and widget.scrollBG.SetBackdrop then
        widget.scrollBG:SetBackdrop({ bgFile = WHITE, edgeFile = WHITE, edgeSize = 1 })
        widget.scrollBG:SetBackdropColor(COLORS.panel[1], COLORS.panel[2], COLORS.panel[3], 1)
        widget.scrollBG:SetBackdropBorderColor(COLORS.borderSoft[1], COLORS.borderSoft[2], COLORS.borderSoft[3], 1)
    end
    SetFont(widget.label, 10, COLORS.muted)
    if widget.editBox then widget.editBox:SetTextColor(COLORS.text[1], COLORS.text[2], COLORS.text[3]) end
    SkinEmbeddedScrollBar(widget.scrollBar)
    if widget.button then SkinButton({ frame = widget.button, text = widget.button:GetFontString() }) end
end

local function SkinHeading(widget)
    StyleControlCard(widget, 30)
    SetFont(widget.label, 12, COLORS.text)
    widget.label:ClearAllPoints()
    widget.label:SetPoint("LEFT", widget.frame, "LEFT", 7, 1)
    widget.label:SetPoint("RIGHT", widget.frame, "RIGHT", -18, 1)
    widget.label:SetJustifyH("LEFT")
    if widget.left then widget.left:Hide() end
    if widget.right then widget.right:Hide() end
    if not widget.frame._grHeadingAccent then
        widget.frame._grHeadingAccent = widget.frame:CreateTexture(nil, "ARTWORK", nil, 2)
        widget.frame._grHeadingAccent:SetPoint("TOPLEFT", 0, -3)
        widget.frame._grHeadingAccent:SetPoint("BOTTOMLEFT", 0, 3)
        widget.frame._grHeadingAccent:SetWidth(3)
        widget.frame._grHeadingLine = widget.frame:CreateTexture(nil, "ARTWORK", nil, 1)
        widget.frame._grHeadingLine:SetPoint("BOTTOMLEFT", 7, 1)
        widget.frame._grHeadingLine:SetPoint("BOTTOMRIGHT", -8, 1)
        widget.frame._grHeadingLine:SetHeight(1)
    end
    SetColor(widget.frame._grHeadingAccent, COLORS.accent)
    SetColor(widget.frame._grHeadingLine, COLORS.borderSoft)
end

local function SkinLabel(widget)
    StyleControlCard(widget, 20)
    SetFont(widget.label, 10, COLORS.muted)
    widget.label:ClearAllPoints()
    widget.label:SetPoint("LEFT", widget.frame, "LEFT", 4, 0)
    widget.label:SetPoint("RIGHT", widget.frame, "RIGHT", -12, 0)
    widget.label:SetJustifyH("LEFT")
    if widget.frame._grDescriptionAccent then widget.frame._grDescriptionAccent:Hide() end
end

local function SkinColorPicker(widget)
    StyleControlCard(widget, 34)
    if widget.colorSwatch then
        widget.colorSwatch:ClearAllPoints()
        widget.colorSwatch:SetPoint("LEFT", widget.frame, "LEFT", 8, 0)
    end
    SetFont(widget.text, 11, COLORS.text)
end

local CONTROL_SKINS = {
    Button = SkinButton, CheckBox = SkinCheckBox, Slider = SkinSlider,
    Dropdown = SkinDropdown, EditBox = SkinEditBox, MultiLineEditBox = SkinMultiLine,
    Heading = SkinHeading, Label = SkinLabel, ColorPicker = SkinColorPicker,
}
Theme.privateControls = {}
local reportedControlErrors = {}

function Theme:RegisterControls()
    if self.controlsRegistered then return end
    local AceGUI = LibStub("AceGUI-3.0")
    for stock, skin in pairs(CONTROL_SKINS) do
        local private = "GladiusReloaded_" .. stock
        AceGUI:RegisterWidgetType(private, function()
            -- Looked up at construction, so a newer stock widget registered by
            -- another addon's copy of AceGUI is used here as well.
            local widget = AceGUI.WidgetRegistry[stock]()
            widget.type = private
            -- Styled whenever it is shown. AceConfigDialog configures a control
            -- (label, font, width) before adding it to the page, and adding it
            -- is what shows it, so the styling always lands last.
            widget.frame:HookScript("OnShow", function()
                local ok, err = pcall(skin, widget)
                if not ok and not reportedControlErrors[stock] then
                    reportedControlErrors[stock] = true
                    GC:Print(("The %s control could not be styled and is shown plain: %s"):format(stock, tostring(err)))
                end
            end)
            return widget
        end, 1)
        self.privateControls[stock] = private
    end
    self.controlsRegistered = true
end

-- Which private control an option should be built with.
function Theme:ControlFor(option)
    if type(option) ~= "table" then return nil end
    local kind = option.type
    local stock
    if kind == "toggle" then stock = "CheckBox"
    elseif kind == "range" then stock = "Slider"
    elseif kind == "select" and option.style ~= "radio" then stock = "Dropdown"
    elseif kind == "color" then stock = "ColorPicker"
    elseif kind == "execute" and not option.image then stock = "Button"
    elseif kind == "input" then stock = option.multiline and "MultiLineEditBox" or "EditBox"
    elseif kind == "header" then stock = "Heading"
    elseif kind == "description" then stock = "Label"
    end
    return stock and self.privateControls[stock] or nil
end

-- Gives every control in an options table its private widget type. Options that
-- already name a control of their own keep it.
function Theme:AssignControls(group)
    if type(group) ~= "table" or type(group.args) ~= "table" then return end
    for _, option in pairs(group.args) do
        if type(option) == "table" then
            if option.type == "group" then
                self:AssignControls(option)
            elseif not option.dialogControl and not option.control then
                option.dialogControl = self:ControlFor(option)
            end
        end
    end
end

-- AceGUI keeps one shared pool of widgets for every addon in the game. A
-- checkbox, slider or tree released by this window goes back into that pool and
-- is handed to the next addon that builds an options page. Everything this file
-- used to change on those widgets -- hidden template textures, extra textures,
-- replaced fonts and anchors, wrapped methods -- therefore travelled with them,
-- and other addons' settings came up in this addon's colours, some with our
-- methods still attached and restyling their pages. That is not ours to do.
--
-- Only the window itself is styled now. It is a widget type of its own that no
-- other addon creates, so nothing done to it can reach anyone else; everything
-- AceConfigDialog builds inside it is left exactly as AceGUI made it. This is
-- also how sArena and the other arena addons treat the shared library.
local function IsOwnWidget(widget)
    return type(widget) == "table" and widget.type == Theme.widgetType
end

local reportedSkinErrors = {}

function Theme:SkinWidget(widget)
    if not IsOwnWidget(widget) then return end
    local ok, err = pcall(function()
        local profile = GC.Config and GC.Config.db and GC.Config.db.profileKey or "Global"
        local client = GC.API and GC.API.project or "Unknown"
        widget:SetStatusText(("JugoBetrugoTV    |    Profile: %s    |    Client: %s    |    /gr"):format(profile, client))
    end)
    if not ok and not reportedSkinErrors[widget.type] then
        reportedSkinErrors[widget.type] = true
        GC:Print(("The settings window could not be styled: %s"):format(tostring(err)))
    end
end

local function SaveWindowStatus(widget)
    if not widget.status then return end
    widget.status.width = widget.frame:GetWidth()
    widget.status.height = widget.frame:GetHeight()
    widget.status.top = widget.frame:GetTop()
    widget.status.left = widget.frame:GetLeft()
end

local NAV_WIDTH, NAV_GAP, NAV_ROW = 190, 12, 34

local function CreateNavButton(parent)
    local button = CreateFrame("Button", nil, parent)
    button:SetHeight(NAV_ROW)
    button.background = button:CreateTexture(nil, "BACKGROUND")
    button.background:SetAllPoints()
    SetColor(button.background, COLORS.header)
    button.accent = button:CreateTexture(nil, "ARTWORK")
    button.accent:SetPoint("TOPLEFT")
    button.accent:SetPoint("BOTTOMLEFT")
    button.accent:SetWidth(3)
    SetColor(button.accent, COLORS.accent)
    button.accent:Hide()
    button.icon = button:CreateTexture(nil, "ARTWORK")
    button.icon:SetSize(20, 20)
    button.icon:SetPoint("LEFT", 12, 0)
    button.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
    button.label = button:CreateFontString(nil, "OVERLAY")
    button.label:SetPoint("LEFT", button.icon, "RIGHT", 10, 0)
    button.label:SetPoint("RIGHT", -8, 0)
    button.label:SetJustifyH("LEFT")
    SetFont(button.label, 11, COLORS.muted)
    button:SetScript("OnEnter", function(self)
        if not self.selected then SetColor(self.background, COLORS.hover) end
    end)
    button:SetScript("OnLeave", function(self)
        if not self.selected then SetColor(self.background, COLORS.header) end
    end)
    return button
end

local function CreateWindowButton(parent, width, label, baseColor)
    local button = CreateFrame("Button", nil, parent)
    button:SetSize(width, 36)
    AddBackground(button, "_grBackground", baseColor or COLORS.panelRaised, 0, 0, 0, 0)
    AddBorder(button, "_grBorder", COLORS.borderSoft)
    button.text = button:CreateFontString(nil, "OVERLAY")
    button.text:SetPoint("CENTER", 0, 0)
    SetFont(button.text, 11, COLORS.text)
    button.text:SetText(label or "")
    button:SetScript("OnEnter", function(self)
        SetColor(self._grBackground, COLORS.accentMuted)
        SetBorderColor(self._grBorder, COLORS.accent)
    end)
    button:SetScript("OnLeave", function(self)
        SetColor(self._grBackground, self._grBaseColor or COLORS.panelRaised)
        SetBorderColor(self._grBorder, self._grBorderColor or COLORS.borderSoft)
    end)
    button._grBaseColor = baseColor or COLORS.panelRaised
    return button
end

function Theme:RefreshPreviewState(active)
    if active == nil then
        local testMode = GC:GetModule("TestMode")
        active = testMode and testMode.enabledPreview == true
    end
    self.previewActive = active and true or false
    if not self.previewButtons then return end
    for button in pairs(self.previewButtons) do
        button.text:SetText(GC.L[self.previewActive and "PREVIEW ON" or "PREVIEW"])
        button._grBaseColor = self.previewActive and COLORS.accentMuted or COLORS.panelRaised
        button._grBorderColor = self.previewActive and COLORS.accent or COLORS.borderSoft
        SetColor(button._grBackground, button._grBaseColor)
        SetBorderColor(button._grBorder, button._grBorderColor)
    end
end

function Theme:RegisterContainer()
    if self.registered then return end
    local AceGUI = LibStub("AceGUI-3.0")
    local widgetType = self.widgetType

    local methods = {
        OnAcquire = function(widget)
            widget.frame:SetParent(UIParent)
            widget.frame:SetFrameStrata("FULLSCREEN_DIALOG")
            widget.frame:Show()
            widget:SetStatusText("")
        end,
        OnRelease = function(widget)
            widget.status = nil
            widget.frame:Hide()
        end,
        OnWidthSet = function(widget, width)
            local contentWidth = math.max(0, width - 28 - NAV_WIDTH - NAV_GAP)
            widget.content:SetWidth(contentWidth)
            widget.content.width = contentWidth
        end,
        OnHeightSet = function(widget, height)
            widget.content:SetHeight(math.max(0, height - 160))
            widget.content.height = math.max(0, height - 160)
        end,
        SetTitle = function(widget, title)
            widget.title:SetText(GC.L:Upper(title or GC.displayName))
        end,
        SetStatusText = function(widget, text)
            widget.statusText:SetText(text or "")
        end,
        SetNavigation = function(widget, entries, onSelect)
            widget.navSelect = onSelect
            for index, entry in ipairs(entries) do
                local button = widget.navButtons[index]
                if not button then
                    button = CreateNavButton(widget.nav)
                    button:SetPoint("TOPLEFT", widget.nav, "TOPLEFT", 0, -6 - (index - 1) * (NAV_ROW + 2))
                    button:SetPoint("RIGHT", widget.nav, "RIGHT", 0, 0)
                    button:SetScript("OnClick", function(clicked)
                        if widget.navSelect and clicked.key then widget.navSelect(clicked.key) end
                    end)
                    widget.navButtons[index] = button
                end
                button.key = entry.key
                button.label:SetText(GC.L:Upper(entry.name))
                button.icon:SetTexture(entry.icon or "Interface\\Icons\\INV_Misc_QuestionMark")
                button:Show()
            end
            for index = #entries + 1, #widget.navButtons do widget.navButtons[index]:Hide() end
        end,
        SelectNavigation = function(widget, key)
            for _, button in ipairs(widget.navButtons) do
                local selected = button.key == key
                button.selected = selected
                SetColor(button.background, selected and COLORS.accentMuted or COLORS.header)
                button.accent:SetShown(selected)
                SetFont(button.label, 11, selected and COLORS.text or COLORS.muted)
            end
        end,
        SetStatusTable = function(widget, status)
            widget.status = status
            local width = math.max(1000, math.min(1440, tonumber(status.width) or 1180))
            local height = math.max(720, math.min(940, tonumber(status.height) or 800))
            widget.frame:SetSize(width, height)
            widget.frame:ClearAllPoints()
            if status.top and status.left then
                widget.frame:SetPoint("TOP", UIParent, "BOTTOM", 0, status.top)
                widget.frame:SetPoint("LEFT", UIParent, "LEFT", status.left, 0)
            else
                widget.frame:SetPoint("CENTER")
            end
        end,
        Show = function(widget) widget.frame:Show() end,
        Hide = function(widget) widget.frame:Hide() end,
    }

    local function Constructor()
        local template = BackdropTemplateMixin and "BackdropTemplate" or nil
        local frame = CreateFrame("Frame", nil, UIParent, template)
        frame:Hide()
        frame:SetSize(1180, 800)
        frame:SetPoint("CENTER")
        frame:SetFrameStrata("FULLSCREEN_DIALOG")
        frame:SetFrameLevel(100)
        frame:SetClampedToScreen(true)
        frame:SetMovable(true)
        frame:SetResizable(true)
        frame:SetToplevel(true)
        frame:SetScript("OnHide", function(hidden) if hidden.obj then hidden.obj:Fire("OnClose") end end)
        if frame.SetResizeBounds then frame:SetResizeBounds(1000, 720, 1440, 940)
        elseif frame.SetMinResize then
            frame:SetMinResize(1000, 720)
            if frame.SetMaxResize then frame:SetMaxResize(1440, 940) end
        end
        AddBackground(frame, "_grWindowBackground", COLORS.window, 0, 0, 0, 0)
        AddBorder(frame, "_grWindowBorder", COLORS.border)

        local shadow = frame:CreateTexture(nil, "BACKGROUND", nil, -8)
        shadow:SetPoint("TOPLEFT", -8, 8)
        shadow:SetPoint("BOTTOMRIGHT", 8, -8)
        shadow:SetColorTexture(0, 0, 0, 0.58)

        local header = CreateFrame("Button", nil, frame)
        header:SetPoint("TOPLEFT", 1, -1)
        header:SetPoint("TOPRIGHT", -1, -1)
        header:SetHeight(94)
        AddBackground(header, "_grHeaderBackground", COLORS.header, 0, 0, 0, 0)
        header:SetScript("OnMouseDown", function() frame:StartMoving() end)
        header:SetScript("OnMouseUp", function() frame:StopMovingOrSizing(); SaveWindowStatus(frame.obj) end)

        local accent = header:CreateTexture(nil, "ARTWORK")
        accent:SetPoint("BOTTOMLEFT")
        accent:SetPoint("BOTTOMRIGHT")
        accent:SetHeight(2)
        SetColor(accent, COLORS.accent)

        local logo = header:CreateTexture(nil, "ARTWORK")
        logo:SetSize(58, 58)
        logo:SetPoint("LEFT", 20, 0)
        logo:SetTexture("Interface\\AddOns\\GladiusReloaded\\Media\\GladiusReloadedIcon.tga")

        local title = header:CreateFontString(nil, "OVERLAY")
        title:SetPoint("TOPLEFT", logo, "TOPRIGHT", 15, -5)
        SetFont(title, 24, COLORS.text)
        title:SetText("GLADIUS RELOADED")

        local subtitle = header:CreateFontString(nil, "OVERLAY")
        subtitle:SetPoint("TOPLEFT", title, "BOTTOMLEFT", 1, -6)
        SetFont(subtitle, 10, COLORS.muted)
        subtitle:SetText(GC.L["ARENA FRAME CONFIGURATION"])

        local close = CreateWindowButton(header, 42, "X")
        close:SetPoint("RIGHT", -16, 0)
        SetFont(close.text, 14, COLORS.text)
        close.text:SetText("X")
        close:SetScript("OnClick", function() frame.obj:Fire("OnClose") end)

        local preview = CreateWindowButton(header, 108, "PREVIEW")
        preview:SetPoint("RIGHT", close, "LEFT", -10, 0)
        preview:SetScript("OnClick", function()
            local testMode = GC:GetModule("TestMode")
            if testMode then testMode:Toggle() end
        end)
        preview:SetScript("OnShow", function() Theme:RefreshPreviewState() end)
        Theme.previewButtons = Theme.previewButtons or setmetatable({}, { __mode = "k" })
        Theme.previewButtons[preview] = true
        Theme:RefreshPreviewState()

        local lock = CreateWindowButton(header, 96, "LOCKED")
        lock:SetPoint("RIGHT", preview, "LEFT", -8, 0)
        local function RefreshLockText()
            lock.text:SetText(GC.L[GC.Config:Get("general.locked") and "LOCKED" or "UNLOCKED"])
        end
        lock:SetScript("OnShow", RefreshLockText)
        lock:SetScript("OnClick", function()
            GC.Config:Set("general.locked", not GC.Config:Get("general.locked"))
            RefreshLockText()
        end)

        local changes = CreateWindowButton(header, 104, "CHANGELOG")
        changes:SetPoint("RIGHT", lock, "LEFT", -8, 0)
        changes:SetScript("OnClick", function()
            local options = GC:GetModule("Options")
            if options then options:Open("advanced") end
        end)

        -- Category list. Plain frames owned by this window, not an AceGUI tree,
        -- so nothing here can end up in the pool other addons draw from.
        local nav = CreateFrame("Frame", nil, frame)
        nav:SetPoint("TOPLEFT", 14, -110)
        nav:SetPoint("BOTTOMLEFT", 14, 48)
        nav:SetWidth(NAV_WIDTH)
        AddBackground(nav, "_grBackground", COLORS.header, 0, 0, 0, 0)

        local content = CreateFrame("Frame", nil, frame)
        content:SetPoint("TOPLEFT", 14 + NAV_WIDTH + NAV_GAP, -110)
        content:SetPoint("BOTTOMRIGHT", -14, 48)

        local footer = CreateFrame("Frame", nil, frame)
        footer:SetPoint("BOTTOMLEFT", 1, 1)
        footer:SetPoint("BOTTOMRIGHT", -1, 1)
        footer:SetHeight(38)
        AddBackground(footer, "_grBackground", COLORS.header, 0, 0, 0, 0)
        local footerAccent = footer:CreateTexture(nil, "ARTWORK")
        footerAccent:SetPoint("TOPLEFT", 0, 0)
        footerAccent:SetPoint("TOPRIGHT", 0, 0)
        footerAccent:SetHeight(1)
        SetColor(footerAccent, COLORS.accent)

        local discord = CreateWindowButton(footer, 142, "DISCORD")
        discord:SetSize(142, 28)
        discord:SetPoint("LEFT", 10, 0)
        discord:SetScript("OnClick", function()
            local options = GC:GetModule("Options")
            if options then options:Open("advanced") end
        end)

        local versionBadge = CreateFrame("Frame", nil, footer)
        versionBadge:SetSize(96, 28)
        versionBadge:SetPoint("RIGHT", -34, 0)
        AddBackground(versionBadge, "_grBackground", COLORS.accentMuted, 0, 0, 0, 0)
        AddBorder(versionBadge, "_grBorder", COLORS.accent)
        local versionText = versionBadge:CreateFontString(nil, "OVERLAY")
        versionText:SetPoint("CENTER")
        SetFont(versionText, 11, COLORS.text)
        versionText:SetText("v" .. GC.version)

        local statusText = frame:CreateFontString(nil, "OVERLAY")
        statusText:SetPoint("LEFT", discord, "RIGHT", 18, 0)
        statusText:SetPoint("RIGHT", versionBadge, "LEFT", -18, 0)
        statusText:SetJustifyH("CENTER")
        SetFont(statusText, 10, COLORS.muted)

        local sizer = CreateFrame("Button", nil, frame)
        sizer:SetSize(24, 24)
        sizer:SetPoint("BOTTOMRIGHT", -5, 5)
        for index = 1, 3 do
            local line = sizer:CreateTexture(nil, "ARTWORK")
            line:SetSize(index * 5, 1)
            line:SetPoint("BOTTOMRIGHT", -3, 3 + index * 4)
            SetColor(line, COLORS.border)
        end
        sizer:SetScript("OnMouseDown", function() frame:StartSizing("BOTTOMRIGHT") end)
        sizer:SetScript("OnMouseUp", function() frame:StopMovingOrSizing(); SaveWindowStatus(frame.obj) end)

        local widget = {
            frame = frame,
            content = content,
            nav = nav,
            navButtons = {},
            title = title,
            statusText = statusText,
            type = widgetType,
        }
        for name, method in pairs(methods) do widget[name] = method end
        close.obj, header.obj, sizer.obj = widget, widget, widget
        return AceGUI:RegisterAsContainer(widget)
    end

    AceGUI:RegisterWidgetType(widgetType, Constructor, 2)
    self.registered = true
end
