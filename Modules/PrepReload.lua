local _, GC = ...

local PrepReload = { priority = 8, popupKey = "GLADIUSRELOADED_RETAIL_PREP_RELOAD" }
GC:RegisterModule("PrepReload", PrepReload, 8)

local function IsCompleted()
    return GC.Config.db and GC.Config.db.retailPrepReloadDone == true
end

function PrepReload:IsSupported()
    return GC.API.isRetail
end

function PrepReload:AcceptReload()
    -- Persist before ReloadUI so the newly loaded UI recognizes the same
    -- one-time setup as completed and cannot reopen the dialog in a loop.
    GC.Config.db.retailPrepReloadDone = true
    ReloadUI()
end

function PrepReload:ShowRequiredReload()
    if IsCompleted() or self.popupVisible then return end
    self.popupVisible = true
    local popup = StaticPopup_Show(self.popupKey)
    if not popup then
        self.popupVisible = false
        if GC.ArenaState.preparing and not self.retryTimer then
            self.retryTimer = GC.Events:Schedule(0.5, self, function(owner)
                owner.retryTimer = nil
                owner:ShowRequiredReload()
            end)
        end
        return
    end
    popup:SetFrameStrata("FULLSCREEN_DIALOG")
end

function PrepReload:OnPreparationStarted()
    self:ShowRequiredReload()
end

function PrepReload:OnEnable()
    self.disabling = false
    StaticPopupDialogs[self.popupKey] = {
        text = "|cff69d8ffGladius Reloaded|r\n\nDie Retail-API initialisiert geschützte Arena-Frames beim ersten Arena-Start. Ein einmaliger UI-Reload in der Vorbereitungsphase ist erforderlich.\n\nKlicke auf den Button, bevor sich die Tore öffnen.",
        button1 = "JETZT UI NEU LADEN",
        OnAccept = function()
            PrepReload.popupVisible = false
            PrepReload:AcceptReload()
        end,
        OnHide = function()
            PrepReload.popupVisible = false
            if not PrepReload.disabling and not IsCompleted() and GC.ArenaState.preparing and not PrepReload.retryTimer then
                PrepReload.retryTimer = GC.Events:Schedule(0.5, PrepReload, function(owner)
                    owner.retryTimer = nil
                    owner:ShowRequiredReload()
                end)
            end
        end,
        timeout = 0,
        whileDead = true,
        hideOnEscape = false,
        enterClicksFirstButton = false,
        exclusive = true,
        preferredIndex = 3,
    }

    GC.Events:Register("GLADIUSRELOADED_ARENA_PREP_STARTED", self, self.OnPreparationStarted)
    if GC.ArenaState.preparing then self:ShowRequiredReload() end
end

function PrepReload:OnDisable()
    self.disabling = true
    GC.Events:UnregisterOwner(self)
    if self.retryTimer then GC.Events:CancelTimer(self.retryTimer); self.retryTimer = nil end
    if StaticPopup_Hide then StaticPopup_Hide(self.popupKey) end
    if StaticPopupDialogs then StaticPopupDialogs[self.popupKey] = nil end
    self.popupVisible = false
end
