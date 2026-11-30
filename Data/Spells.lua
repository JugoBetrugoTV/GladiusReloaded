local _, GC = ...

local Spells = { auras = {}, racials = {}, trinkets = {}, interrupts = {} }
GC.Spells = Spells

local shared = {
    auras = {
        [642] = { class = "PALADIN", kind = "immunity", priority = 100 },
        [45438] = { class = "MAGE", kind = "immunity", priority = 100 },
        [33206] = { class = "PRIEST", kind = "defensive", priority = 90 },
        [1022] = { class = "PALADIN", kind = "defensive", priority = 85 },
        [31884] = { class = "PALADIN", kind = "offensive", priority = 80 },
        [10060] = { class = "PRIEST", kind = "offensive", priority = 80 },
        [2825] = { class = "SHAMAN", kind = "offensive", priority = 95 },
        [32182] = { class = "SHAMAN", kind = "offensive", priority = 95 },
        [1044] = { class = "PALADIN", kind = "ccBreak", priority = 88 },
        [6940] = { class = "PALADIN", kind = "defensive", priority = 82 },
        [102342] = { class = "DRUID", kind = "defensive", priority = 84 },
        [48707] = { class = "DEATHKNIGHT", kind = "defensive", priority = 90 },
        [48792] = { class = "DEATHKNIGHT", kind = "defensive", priority = 82 },
        [5277] = { class = "ROGUE", kind = "defensive", priority = 86 },
        [31224] = { class = "ROGUE", kind = "defensive", priority = 92 },
        [871] = { class = "WARRIOR", kind = "defensive", priority = 88 },
        [498] = { class = "PALADIN", kind = "defensive", priority = 76 },
        [12472] = { class = "MAGE", kind = "offensive", priority = 83 },
        [1719] = { class = "WARRIOR", kind = "offensive", priority = 86 },
        [51271] = { class = "DEATHKNIGHT", kind = "offensive", priority = 86 },
    },
    racials = {
        [7744] = { race = "Scourge", cooldown = 120, kind = "ccBreak" },
        [20594] = { race = "Dwarf", cooldown = 180, kind = "defensive" },
        [20589] = { race = "Gnome", cooldown = 105, kind = "ccBreak" },
        [20549] = { race = "Tauren", cooldown = 120, kind = "control" },
        [25046] = { race = "BloodElf", cooldown = 120, kind = "control" },
        [28730] = { race = "BloodElf", cooldown = 120, kind = "control" },
        [20572] = { race = "Orc", cooldown = 120, kind = "offensive" },
        [26297] = { race = "Troll", cooldown = 180, kind = "offensive" },
        [20580] = { race = "NightElf", cooldown = 10, kind = "defensive" },
        [28880] = { race = "Draenei", cooldown = 180, kind = "defensive" },
    },
}

local versions = {
    retail = {
        trinkets = {
            [336126] = { cooldown = 120, kind = "medallion" },
            [214027] = { cooldown = 60, kind = "adaptation" },
        },
        racials = {
            [59752] = { race = "Human", cooldown = 180, kind = "ccBreak", trinketLockout = 90 },
            [7744] = { race = "Scourge", cooldown = 120, kind = "ccBreak", trinketLockout = 30 },
            [20594] = { race = "Dwarf", cooldown = 120, kind = "defensive", trinketLockout = 30 },
            [20589] = { race = "Gnome", cooldown = 60, kind = "ccBreak" },
            [65116] = { race = "Dwarf", cooldown = 120, kind = "defensive", trinketLockout = 30 },
            [58984] = { race = "NightElf", cooldown = 120, kind = "defensive" },
            [265221] = { race = "DarkIronDwarf", cooldown = 120, kind = "ccBreak", trinketLockout = 30 },
            [273104] = { race = "DarkIronDwarf", cooldown = 120, kind = "ccBreak", trinketLockout = 30 },
            [59542] = { race = "Draenei", cooldown = 120, kind = "defensive" },
            [33697] = { race = "Orc", cooldown = 120, kind = "offensive" },
            [20549] = { race = "Tauren", cooldown = 90, kind = "control" },
            [202719] = { race = "BloodElf", cooldown = 90, kind = "control" },
            [68992] = { race = "Worgen", cooldown = 120, kind = "mobility" },
            [69070] = { race = "Goblin", cooldown = 90, kind = "mobility" },
            [107079] = { race = "Pandaren", cooldown = 120, kind = "control" },
            [255654] = { race = "HighmountainTauren", cooldown = 120, kind = "control" },
            [256948] = { race = "VoidElf", cooldown = 180, kind = "mobility" },
            [287712] = { race = "KulTiran", cooldown = 160, kind = "control" },
            [312924] = { race = "Mechagnome", cooldown = 180, kind = "defensive" },
            [260364] = { race = "Nightborne", cooldown = 180, kind = "control" },
            [255647] = { race = "LightforgedDraenei", cooldown = 150, kind = "offensive" },
            [274738] = { race = "MagharOrc", cooldown = 120, kind = "offensive" },
            [291944] = { race = "ZandalariTroll", cooldown = 160, kind = "defensive" },
            [312411] = { race = "Vulpera", cooldown = 90, kind = "utility" },
        },
        interrupts = {
            [1766] = { lockout = 3 }, [2139] = { lockout = 5 }, [6552] = { lockout = 3 },
            [19647] = { lockout = 5, pet = true }, [47528] = { lockout = 3 },
            [57994] = { lockout = 2 }, [96231] = { lockout = 3 }, [106839] = { lockout = 3 },
            [116705] = { lockout = 3 }, [119910] = { lockout = 5, pet = true },
            [132409] = { lockout = 5, pet = true }, [147362] = { lockout = 3 },
            [171138] = { lockout = 5, pet = true }, [183752] = { lockout = 3 },
            [187707] = { lockout = 3 }, [212619] = { lockout = 5 }, [351338] = { lockout = 4 },
        },
    },
    mists = {
        trinkets = { [42292] = { cooldown = 120, kind = "medallion" } },
        racials = {
            [59752] = { race = "Human", cooldown = 120, kind = "ccBreak", trinketLockout = 120 },
            [7744] = { race = "Scourge", cooldown = 120, kind = "ccBreak", trinketLockout = 30 },
            [58984] = { race = "NightElf", cooldown = 120, kind = "defensive" },
            [69070] = { race = "Goblin", cooldown = 120, kind = "mobility" },
            [68992] = { race = "Worgen", cooldown = 120, kind = "mobility" },
            [107079] = { race = "Pandaren", cooldown = 120, kind = "control" },
            [28880] = { race = "Draenei", cooldown = 180, kind = "defensive" },
        },
    },
    tbc = {
        trinkets = { [42292] = { cooldown = 120, kind = "medallion" } },
        racials = { [20600] = { race = "Human", cooldown = 180, kind = "utility" } },
    },
}

local function LoadGroup(target, source)
    for spellID, record in pairs(source or {}) do
        local copy = GC.Utils.Copy(record)
        copy.spellID = spellID
        local name, icon = GC.API:GetSpellInfo(spellID)
        copy.name, copy.icon = name, icon
        target[spellID] = copy
    end
end

function Spells:Initialize()
    if self.initialized then return end
    self.initialized = true
    local version = versions[GC.API.project] or {}
    for _, group in ipairs({ "auras", "racials", "trinkets", "interrupts" }) do
        LoadGroup(self[group], shared[group])
        LoadGroup(self[group], version[group])
    end
end

function Spells:Get(group, spellID)
    if not self.initialized then self:Initialize() end
    return self[group] and self[group][spellID]
end

function Spells:IsTracked(spellID)
    if not self.initialized then self:Initialize() end
    return self.auras[spellID] or self.racials[spellID] or self.trinkets[spellID] or self.interrupts[spellID]
end

Spells:Initialize()
