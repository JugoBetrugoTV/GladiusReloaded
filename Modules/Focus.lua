local _, GC = ...

local Focus = { indicators = {}, priority = 72 }
GC:RegisterModule("Focus", Focus, 72)

function Focus:CreateIndicator(index, parent)
    local indicator = parent:CreateTexture(nil, "OVERLAY")
    indicator:SetSize(11, 11)
    indicator:SetPoint("BOTTOMRIGHT", -4, 4)
    indicator:SetTexture("Interface\\Buttons\\UI-RadioButton")
    local color = GC.Config:Get("colors.focus")
    indicator:SetVertexColor(color[1], color[2], color[3], color[4])
    indicator.label = GC.UI:CreateText(parent, 9, "RIGHT")
    indicator.label:SetPoint("RIGHT", indicator, "LEFT", -2, 0)
    indicator.label:SetText("FOCUS")
    indicator.label:SetTextColor(color[1], color[2], color[3])
    indicator.label:Hide()
    indicator:Hide()
    self.indicators[index] = indicator
end

function Focus:Refresh()
    local color = GC.Config:Get("colors.focus")
    for index = 1, GC.ArenaState.maxSlots do
        local selected = GC.API:IsSameUnit("arena" .. index, "focus")
        self.indicators[index]:SetShown(selected and GC.Config:Get("indicators.focus"))
        self.indicators[index].label:SetShown(selected and GC.Config:Get("indicators.focusLabel"))
        self.indicators[index]:SetVertexColor(color[1], color[2], color[3], color[4])
        self.indicators[index].label:SetTextColor(color[1], color[2], color[3])
    end
end

function Focus:Preview(index)
    self.previewIndex = index
    local color = GC.Config:Get("colors.focus")
    for slot = 1, GC.ArenaState.maxSlots do
        local size = 7 + (GC.Config:Get("indicators.thickness") or 2) * 2
        self.indicators[slot]:SetSize(size, size)
        self.indicators[slot]:SetVertexColor(color[1], color[2], color[3], color[4] or 1)
        self.indicators[slot].label:SetTextColor(color[1], color[2], color[3], color[4] or 1)
        self.indicators[slot]:SetShown(slot == index and GC.Config:Get("indicators.focus"))
        self.indicators[slot].label:SetShown(slot == index and GC.Config:Get("indicators.focusLabel"))
    end
end

function Focus:OnInitialize()
    local frames = GC:GetModule("ArenaFrames").frames
    for index = 1, GC.ArenaState.maxSlots do self:CreateIndicator(index, frames[index]) end
end

function Focus:OnEnable()
    GC.Events:Register("PLAYER_FOCUS_CHANGED", self, self.Refresh)
    GC.Events:Register("ARENA_OPPONENT_UPDATE", self, self.Refresh)
    GC.Events:Register("GLADIUSRELOADED_CONFIG_CHANGED", self, self.OnConfigChanged)
    self:Refresh()
end

function Focus:OnConfigChanged(_, path)
    if type(path) ~= "string" then return end
    if path:match("^indicators%.") or path == "colors.focus" then
        local testMode = GC:GetModule("TestMode")
        if testMode and testMode.enabledPreview then self:Preview(self.previewIndex or 2)
        else
            local size = 7 + (GC.Config:Get("indicators.thickness") or 2) * 2
            for _, indicator in pairs(self.indicators) do indicator:SetSize(size, size) end
            self:Refresh()
        end
    end
end

function Focus:OnDisable()
    GC.Events:UnregisterOwner(self)
    for _, indicator in pairs(self.indicators) do indicator:Hide(); indicator.label:Hide() end
end
