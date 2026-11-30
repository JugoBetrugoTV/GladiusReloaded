local _, GC = ...

local Launcher = { priority = 940 }
GC:RegisterModule("Launcher", Launcher, 940)

local ICON = "Interface\\AddOns\\GladiusReloaded\\Media\\GladiusReloadedIcon.tga"
local MINIMAP_RADIUS = 80

local function OpenConfig()
    local options = GC:GetModule("Options")
    if not options then return end
    if SettingsPanel and SettingsPanel:IsShown() then SettingsPanel:Hide() end
    if InterfaceOptionsFrame and InterfaceOptionsFrame:IsShown() then InterfaceOptionsFrame:Hide() end
    options:Open("General")
end

function Launcher:UpdateMinimapPosition()
    if not self.minimapButton or not Minimap then return end
    local angle = math.rad(tonumber(GC.Config:Get("launcher.angle")) or 225)
    self.minimapButton:ClearAllPoints()
    self.minimapButton:SetPoint("CENTER", Minimap, "CENTER", math.cos(angle) * MINIMAP_RADIUS, math.sin(angle) * MINIMAP_RADIUS)
end

function Launcher:UpdateMinimapVisibility()
    if not self.minimapButton then return end
    self.minimapButton:SetShown(GC.Config:Get("launcher.showMinimap") ~= false)
end

function Launcher:UpdateDragPosition()
    if not Minimap then return end
    local centerX, centerY = Minimap:GetCenter()
    if not centerX or not centerY then return end
    local cursorX, cursorY = GetCursorPosition()
    local scale = UIParent:GetEffectiveScale()
    local angle = math.deg(math.atan2(cursorY / scale - centerY, cursorX / scale - centerX)) % 360
    self.dragAngle = angle
    local radians = math.rad(angle)
    self.minimapButton:ClearAllPoints()
    self.minimapButton:SetPoint("CENTER", Minimap, "CENTER", math.cos(radians) * MINIMAP_RADIUS, math.sin(radians) * MINIMAP_RADIUS)
end

function Launcher:CreateMinimapButton()
    if self.minimapButton or not Minimap then return end
    local button = CreateFrame("Button", "GladiusReloadedMinimapButton", Minimap)
    button:SetSize(31, 31)
    button:SetFrameStrata("MEDIUM")
    button:SetFrameLevel((Minimap:GetFrameLevel() or 0) + 8)
    button:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    button:RegisterForDrag("LeftButton")

    button.background = button:CreateTexture(nil, "BACKGROUND")
    button.background:SetTexture(136467) -- Interface\Minimap\UI-Minimap-Background

    button.icon = button:CreateTexture(nil, "ARTWORK")
    button.icon:SetTexture(ICON)
    button.icon:SetTexCoord(0.05, 0.95, 0.05, 0.95)

    button.ring = button:CreateTexture(nil, "OVERLAY")
    button.ring:SetTexture(136430) -- Interface\Minimap\MiniMap-TrackingBorder
    button.ring:SetPoint("TOPLEFT", button, "TOPLEFT")

    if GC.API.isRetail then
        button.background:SetSize(24, 24)
        button.background:SetPoint("CENTER", button, "CENTER")
        button.icon:SetSize(18, 18)
        button.icon:SetPoint("CENTER", button, "CENTER")
        button.ring:SetSize(50, 50)
    else
        button.background:SetSize(20, 20)
        button.background:SetPoint("TOPLEFT", button, "TOPLEFT", 7, -5)
        button.icon:SetSize(17, 17)
        button.icon:SetPoint("TOPLEFT", button, "TOPLEFT", 7, -6)
        button.ring:SetSize(53, 53)
    end

    if button.CreateMaskTexture and button.icon.AddMaskTexture then
        button.mask = button:CreateMaskTexture()
        button.mask:SetAllPoints(button.icon)
        button.mask:SetTexture("Interface\\CharacterFrame\\TempPortraitAlphaMask")
        button.icon:AddMaskTexture(button.mask)
    end

    button.glow = button:CreateTexture(nil, "OVERLAY")
    button.glow:SetSize(31, 31)
    button.glow:SetPoint("CENTER", button, "CENTER")
    button.glow:SetTexture(136477) -- Interface\Minimap\UI-Minimap-ZoomButton-Highlight
    button.glow:SetBlendMode("ADD")
    button.glow:SetAlpha(0)
    button:SetScript("OnEnter", function(frame)
        frame.glow:SetAlpha(1)
        GameTooltip:SetOwner(frame, "ANCHOR_LEFT")
        GameTooltip:AddLine("Gladius Reloaded", 0.40, 0.84, 1)
        GameTooltip:AddLine("Click: Open configuration", 1, 1, 1)
        GameTooltip:AddLine("Drag: Move around the minimap", 0.65, 0.70, 0.78)
        GameTooltip:Show()
    end)
    button:SetScript("OnLeave", function(frame)
        frame.glow:SetAlpha(0)
        GameTooltip:Hide()
    end)
    button:SetScript("OnClick", function(frame)
        if frame.suppressClick then frame.suppressClick = nil; return end
        OpenConfig()
    end)
    button:SetScript("OnDragStart", function(frame)
        frame.dragging = true
        frame.suppressClick = true
        frame:SetScript("OnUpdate", function() Launcher:UpdateDragPosition() end)
    end)
    button:SetScript("OnDragStop", function(frame)
        frame.dragging = false
        frame:SetScript("OnUpdate", nil)
        if Launcher.dragAngle then GC.Config:Set("launcher.angle", Launcher.dragAngle) end
    end)

    self.minimapButton = button
    self:UpdateMinimapPosition()
    self:UpdateMinimapVisibility()
end

function Launcher:OnConfigChanged(_, path)
    if path == "launcher.showMinimap" then
        self:UpdateMinimapVisibility()
    elseif path == "launcher.angle" then
        self:UpdateMinimapPosition()
    end
end

function Launcher:OnProfileChanged()
    self:UpdateMinimapPosition()
    self:UpdateMinimapVisibility()
end

local ICON = "Interface\\AddOns\\GladiusReloaded\\Media\\GladiusReloadedIcon.tga"

local function ToggleTestMode()
    local testMode = GC:GetModule("TestMode")
    if testMode and testMode.Toggle then testMode:Toggle() end
end

-- The minimap button is not the only way in. Hiding it must never leave the
-- settings unreachable, so the addon also appears as a LibDataBroker launcher
-- (Titan Panel, ChocolateBar, Bazooka, ElvUI data texts and the like), in the
-- game's own Options -> AddOns list, in the add-on compartment, and behind /gr.
function Launcher:RegisterBroker()
    if self.brokerObject then return end
    local ldb = LibStub and LibStub("LibDataBroker-1.1", true)
    if not ldb then return end
    self.brokerObject = ldb:NewDataObject("GladiusReloaded", {
        type = "launcher",
        label = "Gladius Reloaded",
        icon = ICON,
        OnClick = function(_, mouseButton)
            if mouseButton == "RightButton" then ToggleTestMode() else OpenConfig() end
        end,
        OnTooltipShow = function(tooltip)
            if not tooltip or not tooltip.AddLine then return end
            tooltip:AddLine("Gladius Reloaded", 0.40, 0.84, 1)
            tooltip:AddLine("Left click: Open configuration", 1, 1, 1)
            tooltip:AddLine("Right click: Toggle test mode", 1, 1, 1)
        end,
    })
end

function Launcher:RegisterBlizzardOptions()
    if self.blizzardCategory then return end
    local registry = LibStub and LibStub("AceConfigRegistry-3.0", true)
    local dialog = LibStub and LibStub("AceConfigDialog-3.0", true)
    if not registry or not dialog or not dialog.AddToBlizOptions then return end
    registry:RegisterOptionsTable("GladiusReloaded_Launcher", {
        type = "group",
        name = "Gladius Reloaded",
        args = {
            intro = {
                type = "description", order = 1, fontSize = "medium",
                name = "All settings live in the addon's own window. Open it here, from the minimap "
                    .. "button, from a data broker display, or by typing /gr in chat.\n",
            },
            open = { type = "execute", order = 2, name = "Open settings", func = OpenConfig },
            test = { type = "execute", order = 3, name = "Toggle test mode", func = ToggleTestMode },
            minimap = {
                type = "toggle", order = 4, width = "full", name = "Show minimap button",
                get = function() return GC.Config:Get("launcher.showMinimap") end,
                set = function(_, value) GC.Config:Set("launcher.showMinimap", value and true or false) end,
            },
        },
    })
    local ok, frame, categoryID = pcall(dialog.AddToBlizOptions, dialog, "GladiusReloaded_Launcher", "Gladius Reloaded")
    if ok then
        self.blizzardCategory = categoryID or frame or true
    else
        self.blizzardError = frame
    end
end

function Launcher:OnEnable()
    self:RegisterBroker()
    self:RegisterBlizzardOptions()
    self:CreateMinimapButton()
    self:UpdateMinimapPosition()
    self:UpdateMinimapVisibility()
    GC.Events:Register("GLADIUSRELOADED_CONFIG_CHANGED", self, self.OnConfigChanged)
    GC.Events:Register("GLADIUSRELOADED_PROFILE_CHANGED", self, self.OnProfileChanged)
end

function Launcher:OnDisable()
    GC.Events:UnregisterOwner(self)
    if self.minimapButton then
        self.minimapButton:SetScript("OnUpdate", nil)
        self.minimapButton:Hide()
    end
end

function _G.GladiusReloaded_OnAddonCompartmentClick()
    OpenConfig()
end

function _G.GladiusReloaded_OnAddonCompartmentEnter(_, menuButton)
    local owner = menuButton and menuButton.GetBottom and menuButton or AddonCompartmentFrame
    if not owner then return end
    GameTooltip:SetOwner(owner, "ANCHOR_RIGHT")
    GameTooltip:AddLine("Gladius Reloaded", 0.40, 0.84, 1)
    GameTooltip:AddLine("Open arena configuration", 1, 1, 1)
    GameTooltip:Show()
end

function _G.GladiusReloaded_OnAddonCompartmentLeave()
    GameTooltip:Hide()
end
