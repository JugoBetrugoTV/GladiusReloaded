local _, GC = ...

local Spec = { priority = 78 }
GC:RegisterModule("Spec", Spec, 78)

local ROLE_TEXTURE = "Interface\\LFGFrame\\UI-LFG-ICON-ROLES"

-- The one place that decides what the role icon looks like. Preview and live
-- both go through it, so the two cannot drift apart: the preview used to have
-- no path here at all, which is why a healer was marked in a real match but
-- never in the preview.
local function ApplyRole(icon, role)
    if not icon then return end
    if role == "HEALER" then
        icon:SetTexture(ROLE_TEXTURE)
        icon:SetTexCoord(0.26171875, 0.5234375, 0, 0.26171875)
        icon:Show()
    else
        icon:Hide()
    end
end

function Spec:Refresh()
    for index = 1, GC.ArenaState.maxSlots do GC.ArenaState:RefreshIdentity(index) end
end

function Spec:Preview(index, role)
    ApplyRole(self.roleIcons and self.roleIcons[index], role)
end

function Spec:EndPreview()
    if not self.roleIcons then return end
    for _, icon in pairs(self.roleIcons) do icon:Hide() end
end

function Spec:OnInitialize()
    self.roleIcons = {}
    local frames = GC:GetModule("ArenaFrames").frames
    for index = 1, GC.ArenaState.maxSlots do
        local icon = frames[index]:CreateTexture(nil, "OVERLAY")
        icon:SetSize(15, 15)
        icon:SetPoint("BOTTOMRIGHT", frames[index].specIcon, "BOTTOMRIGHT", 3, -3)
        icon:Hide()
        self.roleIcons[index] = icon
    end
end

function Spec:OnSlotUpdated(_, slot)
    if not slot then return end
    ApplyRole(self.roleIcons[slot.index], slot.role)
end

function Spec:OnEnable()
    GC.Events:Register("ARENA_PREP_OPPONENT_SPECIALIZATIONS", self, self.Refresh)
    GC.Events:Register("GLADIUSRELOADED_ARENA_SLOT_UPDATED", self, self.OnSlotUpdated)
    self:Refresh()
end

function Spec:OnDisable()
    GC.Events:UnregisterOwner(self)
    for _, icon in pairs(self.roleIcons) do icon:Hide() end
end
