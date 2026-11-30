local _, GC = ...

local Target = { indicators = {}, priority = 70 }
GC:RegisterModule("Target", Target, 70)

function Target:CreateIndicator(index, parent)
    local color = GC.Config:Get("colors.target")
    local indicator = GC.UI:CreateEdgeFrame(parent, GC.Config:Get("indicators.thickness") or 2, color[1], color[2], color[3], color[4])
    indicator:SetPoint("TOPLEFT", -3, 3)
    indicator:SetPoint("BOTTOMRIGHT", 3, -3)
    indicator:SetFrameLevel(parent:GetFrameLevel() + 8)
    indicator.label = GC.UI:CreateText(parent, 9, "CENTER")
    indicator.label:SetPoint("TOPRIGHT", parent, "TOPRIGHT", -7, -5)
    indicator.label:SetText("TARGET")
    indicator.label:SetTextColor(color[1], color[2], color[3])
    indicator.label:Hide()
    indicator:Hide()
    self.indicators[index] = indicator
end

function Target:Refresh()
    local color = GC.Config:Get("colors.target")
    for index = 1, GC.ArenaState.maxSlots do
        local selected = GC.API:IsSameUnit("arena" .. index, "target")
        self.indicators[index]:SetShown(selected and GC.Config:Get("indicators.target"))
        self.indicators[index].label:SetShown(selected and GC.Config:Get("indicators.targetLabel"))
        self.indicators[index]:SetEdgeColor(color[1], color[2], color[3], color[4])
        self.indicators[index].label:SetTextColor(color[1], color[2], color[3])
    end
end

function Target:ApplyStyle()
    local thickness = GC.Config:Get("indicators.thickness") or 2
    local color = GC.Config:Get("colors.target")
    for _, indicator in pairs(self.indicators) do
        indicator:SetEdgeSize(thickness)
        indicator:SetEdgeColor(color[1], color[2], color[3], color[4] or 1)
        indicator.label:SetTextColor(color[1], color[2], color[3], color[4] or 1)
    end
end

function Target:Preview(index)
    self.previewIndex = index
    self:ApplyStyle()
    for slot = 1, GC.ArenaState.maxSlots do
        self.indicators[slot]:SetShown(slot == index and GC.Config:Get("indicators.target"))
        self.indicators[slot].label:SetShown(slot == index and GC.Config:Get("indicators.targetLabel"))
    end
end

function Target:OnInitialize()
    local frames = GC:GetModule("ArenaFrames").frames
    for index = 1, GC.ArenaState.maxSlots do self:CreateIndicator(index, frames[index]) end
end

function Target:OnEnable()
    GC.Events:Register("PLAYER_TARGET_CHANGED", self, self.Refresh)
    GC.Events:Register("ARENA_OPPONENT_UPDATE", self, self.Refresh)
    GC.Events:Register("GLADIUSRELOADED_CONFIG_CHANGED", self, self.OnConfigChanged)
    self:Refresh()
end

function Target:OnConfigChanged(_, path)
    if type(path) ~= "string" then return end
    if path:match("^indicators%.") or path == "colors.target" then
        self:ApplyStyle()
        local testMode = GC:GetModule("TestMode")
        if testMode and testMode.enabledPreview then self:Preview(self.previewIndex or 1) else self:Refresh() end
    end
end

function Target:OnDisable()
    GC.Events:UnregisterOwner(self)
    for _, indicator in pairs(self.indicators) do indicator:Hide(); indicator.label:Hide() end
end
