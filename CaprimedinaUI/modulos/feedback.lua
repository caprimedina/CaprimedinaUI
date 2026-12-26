local addonName, C = ...
local _G = _G or getfenv(0)
local unpack = _G.unpack or (_G.table and _G.table.unpack)
local wipe = _G.wipe or function(t) for k in pairs(t) do t[k] = nil end end
C = C or _G.CapriUI or {}

local function Enabled()
    return type(CaprimedinaUIDB) ~= "table" or CaprimedinaUIDB.enableFeedback ~= false
end

local function SetTexto(fs, tam, r, g, b)
    fs:SetFont("Fonts\\FRIZQT__.TTF", tam)
    fs:SetShadowOffset(1, -1)
    fs:SetShadowColor(0, 0, 0, 0.95)
    fs:SetTextColor(r or 1, g or 0.95, b or 0.85)
end

local lowHpFrame = CreateFrame("Frame", "CapriLowHpVignette", UIParent)
lowHpFrame:SetAllPoints(UIParent)
lowHpFrame:SetFrameStrata("BACKGROUND")
lowHpFrame:SetFrameLevel(0)
lowHpFrame:EnableMouse(false)
lowHpFrame:Hide()

local function CrearBordeVignette(p1, p2, vertical, invertido)
    local t = lowHpFrame:CreateTexture(nil, "BACKGROUND")
    t:SetTexture((C.media or "Interface\\AddOns\\CaprimedinaUI\\texturas\\") .. (vertical and "degradado_v" or "degradado_h"))
    t:SetBlendMode("ADD")
    t:SetVertexColor(0.95, 0.08, 0.08, 0.5)
    if invertido then
        if vertical then
            t:SetTexCoord(0, 1, 1, 0)
        else
            t:SetTexCoord(1, 0, 0, 1)
        end
    end
    t:SetPoint(p1, lowHpFrame, p1, 0, 0)
    t:SetPoint(p2, lowHpFrame, p2, 0, 0)
    return t
end

local vigTop = CrearBordeVignette("TOPLEFT", "TOPRIGHT", true, false)
vigTop:SetHeight(110)
local vigBot = CrearBordeVignette("BOTTOMLEFT", "BOTTOMRIGHT", true, true)
vigBot:SetHeight(110)
local vigLeft = CrearBordeVignette("TOPLEFT", "BOTTOMLEFT", false, false)
vigLeft:SetWidth(120)
local vigRight = CrearBordeVignette("TOPRIGHT", "BOTTOMRIGHT", false, true)
vigRight:SetWidth(120)

local lowHpIntensity = 0
local lowHpPhase = 0

local function LowHpOnUpdate(self, dt)
    if not Enabled() or UnitIsDeadOrGhost("player") then
        self:Hide()
        return
    end
    lowHpPhase = lowHpPhase + (dt or 0) * (3.5 + lowHpIntensity * 4.5)
    local pulse = 0.45 + 0.55 * math.abs(math.sin(lowHpPhase))
    local alpha = math.min(0.85, (0.22 + lowHpIntensity * 0.58) * pulse)
    vigTop:SetAlpha(alpha)
    vigBot:SetAlpha(alpha)
    vigLeft:SetAlpha(alpha * 0.85)
    vigRight:SetAlpha(alpha * 0.85)
end

local function UpdateLowHp()
    if not Enabled() or (UnitIsDeadOrGhost and UnitIsDeadOrGhost("player")) then
        lowHpFrame:SetScript("OnUpdate", nil)
        lowHpFrame:Hide()
        return
    end
    local hp = UnitHealth and UnitHealth("player") or 0
    local hpMax = UnitHealthMax and UnitHealthMax("player") or 0
    if hpMax <= 0 or hp <= 0 then
        lowHpFrame:SetScript("OnUpdate", nil)
        lowHpFrame:Hide()
        return
    end
    local pct = hp / hpMax
    if pct <= 0.30 then
        lowHpIntensity = math.max(0, math.min(1, (0.30 - pct) / 0.25))
        if not lowHpFrame:IsShown() then
            lowHpPhase = 0
            lowHpFrame:SetScript("OnUpdate", LowHpOnUpdate)
            lowHpFrame:Show()
        end
    elseif pct >= 0.33 and lowHpFrame:IsShown() then
        lowHpFrame:SetScript("OnUpdate", nil)
        lowHpFrame:Hide()
    end
end

local alertAnchor = CreateFrame("Frame", "CapriFeedbackAnchor", UIParent)
alertAnchor:SetSize(248, 96)
alertAnchor:SetPoint("CENTER", UIParent, "CENTER", 0, -105)
alertAnchor:SetFrameStrata("BACKGROUND")
alertAnchor:SetMovable(true)
alertAnchor:SetClampedToScreen(true)
alertAnchor:EnableMouse(false)
alertAnchor:RegisterForDrag("LeftButton")
alertAnchor:SetBackdrop({
    bgFile = "Interface\\Tooltips\\UI-Tooltip-Background",
    tile = true, tileSize = 8,
})
alertAnchor:SetBackdropColor(0, 1, 0, 0)
alertAnchor:SetBackdropBorderColor(0, 1, 0, 0)
alertAnchor.marcoEdicion = C.CrearMarcoEdicion and C.CrearMarcoEdicion(alertAnchor, 0.25, 0.90, 0.35, 2)
alertAnchor.text = alertAnchor:CreateFontString(nil, "OVERLAY")
C.SetOutlineFont(alertAnchor.text, 11)
alertAnchor.text:SetPoint("CENTER", 0, 0)
alertAnchor.text:SetTextColor(1, 0.86, 0.48)
alertAnchor.text:SetText("ALERTAS PROCS\n(Arrastra)")
alertAnchor.text:Hide()

alertAnchor:SetScript("OnDragStart", function(self) self:StartMoving() end)
alertAnchor:SetScript("OnDragStop", function(self)
    self:StopMovingOrSizing()
    if type(CaprimedinaUIDB) ~= "table" then CaprimedinaUIDB = {} end
    local p, _, rp, x, y = self:GetPoint(1)
    CaprimedinaUIDB.feedbackAlertPos = { p = p, rp = rp, x = x, y = y }
end)

local SLOT_COUNT = 2
local alertSlots = {}

for i = 1, SLOT_COUNT do
    local f = CreateFrame("Frame", nil, alertAnchor)
    f:SetSize(244, 42)
    f:SetPoint("BOTTOM", alertAnchor, "BOTTOM", 0, (i - 1) * 48)
    f:SetFrameStrata("HIGH")
    f:EnableMouse(false)
    f:SetBackdrop({ bgFile = "Interface\\ChatFrame\\ChatFrameBackground" })
    f:SetBackdropColor(0.03, 0.022, 0.014, 0.92)
    f.borde = C.BordeFino(f, 0.90, 0.72, 0.30, 0.95)

    local icoBox = CreateFrame("Frame", nil, f)
    icoBox:SetSize(30, 30)
    icoBox:SetPoint("LEFT", 6, 0)
    local ico = icoBox:CreateTexture(nil, "ARTWORK")
    ico:SetAllPoints()
    ico:SetTexCoord(0.08, 0.92, 0.08, 0.92)
    f.ico = ico
    f.icoBorde = C.BordeFino(icoBox, 1.00, 0.82, 0.34, 0.95)

    local glow = f:CreateTexture(nil, "BACKGROUND")
    glow:SetTexture((C.media or "Interface\\AddOns\\CaprimedinaUI\\texturas\\") .. "glow")
    glow:SetBlendMode("ADD")
    glow:SetSize(96, 56)
    glow:SetPoint("LEFT", icoBox, "CENTER", -48, 0)
    glow:SetVertexColor(1, 0.80, 0.25, 0.40)
    f.glow = glow

    local tag = f:CreateFontString(nil, "OVERLAY")
    SetTexto(tag, 10, 1.00, 0.85, 0.35)
    tag:SetPoint("TOPLEFT", icoBox, "TOPRIGHT", 8, -1)
    tag:SetPoint("RIGHT", f, "RIGHT", -8, 0)
    tag:SetJustifyH("LEFT")
    f.tag = tag

    local title = f:CreateFontString(nil, "OVERLAY")
    SetTexto(title, 12, 1.00, 0.98, 0.92)
    title:SetPoint("BOTTOMLEFT", icoBox, "BOTTOMRIGHT", 8, 1)
    title:SetPoint("RIGHT", f, "RIGHT", -8, 0)
    title:SetJustifyH("LEFT")
    f.title = title

    f:Hide()
    f.state = nil
    alertSlots[i] = f
end

local alertDriver = CreateFrame("Frame")

local function AlertsOnUpdate(self, dt)
    dt = dt or 0
    local active = 0
    for i = 1, SLOT_COUNT do
        local f = alertSlots[i]
        if f:IsShown() then
            f.age = (f.age or 0) + dt
            local dur = f.dur or 1.9
            if f.age >= dur then
                f:Hide()
            else
                active = active + 1
                local a = 1
                if f.age < 0.14 then
                    a = f.age / 0.14
                elseif f.age > dur - 0.35 then
                    a = math.max(0, (dur - f.age) / 0.35)
                end
                f:SetAlpha(a)
                if f.glow then
                    f.glow:SetAlpha((0.25 + 0.25 * math.abs(math.sin(f.age * 8))) * a)
                end
            end
        end
    end
    if active == 0 then
        self:SetScript("OnUpdate", nil)
    end
end

local function PushAlert(etiqueta, titulo, icono, r, g, b, dur)
    if not Enabled() or not titulo or titulo == "" then return end
    for i = 1, SLOT_COUNT do
        local f = alertSlots[i]
        if f:IsShown() and f.title:GetText() == titulo and (f.age or 0) < 1.0 then
            f.age = 0.14
            return
        end
    end

    local target = alertSlots[1]
    if target:IsShown() and not alertSlots[2]:IsShown() then
        target = alertSlots[2]
    elseif target:IsShown() and alertSlots[2]:IsShown() then
        target = ((alertSlots[1].age or 0) >= (alertSlots[2].age or 0)) and alertSlots[1] or alertSlots[2]
    end

    target.ico:SetTexture(icono or "Interface\\Icons\\INV_Misc_QuestionMark")
    target.tag:SetText(etiqueta or "¡ACTIVADO!")
    target.tag:SetTextColor(r or 1.00, g or 0.85, b or 0.35)
    target.title:SetText(titulo)
    C.ColorearBorde(target.borde, r or 0.95, g or 0.76, b or 0.30, 0.95)
    C.ColorearBorde(target.icoBorde, r or 1.00, g or 0.84, b or 0.36, 0.95)
    if target.glow then
        target.glow:SetVertexColor(r or 1, g or 0.80, b or 0.25, 0.45)
    end
    target.age = 0
    target.dur = dur or 1.9
    target:SetAlpha(0)
    target:Show()
    alertDriver:SetScript("OnUpdate", AlertsOnUpdate)
end

local PROC_SPELLS = {
    [52437] = { tag = "¡PROC ACTIVO!", minStacks = 1 },
    [60503] = { tag = "¡PROC ACTIVO!", minStacks = 1 },
    [50227] = { tag = "¡PROC ACTIVO!", minStacks = 1 },
    [46916] = { tag = "¡PROC ACTIVO!", minStacks = 1 },
    [32216] = { tag = "¡VICTORIA!",    minStacks = 1 },
    [53486] = { tag = "¡ARTE DE GUERRA!", minStacks = 1 },
    [53488] = { tag = "¡ARTE DE GUERRA!", minStacks = 1 },
    [59578] = { tag = "¡ARTE DE GUERRA!", minStacks = 1 },
    [54149] = { tag = "¡INFUSIÓN!",    minStacks = 1 },
    [31834] = { tag = "¡GRACIA LUZ!",  minStacks = 1 },
    [51124] = { tag = "¡MÁQUINA MATAR!", minStacks = 1 },
    [59052] = { tag = "¡HELADA!",      minStacks = 1 },
    [49530] = { tag = "¡FATALIDAD!",   minStacks = 1 },
    [56453] = { tag = "¡BLOQUEAR Y CARGAR!", minStacks = 1 },
    [53220] = { tag = "¡TIRO FIRME!",  minStacks = 1 },
    [53817] = { tag = "¡VORÁGINE x5!", minStacks = 5 },
    [16246] = { tag = "¡LANZAMIENTO LIBRE!", minStacks = 1 },
    [16870] = { tag = "¡LANZAMIENTO LIBRE!", minStacks = 1 },
    [48518] = { tag = "¡ECLIPSE LUNAR!", minStacks = 1 },
    [48517] = { tag = "¡ECLIPSE SOLAR!", minStacks = 1 },
    [69369] = { tag = "¡INSTINTO!",    minStacks = 1 },
    [12536] = { tag = "¡LANZAMIENTO LIBRE!", minStacks = 1 },
    [48108] = { tag = "¡BUENA RACHA!", minStacks = 1 },
    [57761] = { tag = "¡CONGELACIÓN!", minStacks = 1 },
    [44544] = { tag = "¡DEDOS ESCARCHA!", minStacks = 1 },
    [74396] = { tag = "¡DEDOS ESCARCHA!", minStacks = 1 },
    [44401] = { tag = "¡TROMBA!",      minStacks = 1 },
    [17941] = { tag = "¡OCASO!",       minStacks = 1 },
    [34936] = { tag = "¡CONTRAATAQUE!", minStacks = 1 },
    [47383] = { tag = "¡NÚCLEO FUNDIDO!", minStacks = 1 },
    [71165] = { tag = "¡NÚCLEO FUNDIDO!", minStacks = 1 },
    [63165] = { tag = "¡EXTERMINACIÓN!", minStacks = 1 },
    [63167] = { tag = "¡EXTERMINACIÓN!", minStacks = 1 },
    [33151] = { tag = "¡OLEADA DE LUZ!", minStacks = 1 },
    [63734] = { tag = "¡SERENDIPIA x3!", minStacks = 3 },
}

local REACTIVE_SPELLS = {
    5308,
    7384,
    6572,
    34428,
    24275,
    53351,
    19306,
    1495,
    14251,
    56815,
}

local procLookup = {}
local reactiveLookup = {}
local function BuildProcLookup()
    if not GetSpellInfo then return end
    for spellId, cfg in pairs(PROC_SPELLS) do
        local name, _, icon = GetSpellInfo(spellId)
        if name then
            procLookup[spellId] = { name = name, icon = icon, tag = cfg.tag, minStacks = cfg.minStacks }
            procLookup[name] = { name = name, icon = icon, tag = cfg.tag, minStacks = cfg.minStacks }
        end
    end
    for _, spellId in ipairs(REACTIVE_SPELLS) do
        local name, _, icon = GetSpellInfo(spellId)
        if name then
            reactiveLookup[name] = icon
        end
    end
end

local activeProcs = {}
local seenProcs = {}
local function CheckPlayerProcs()
    if not Enabled() or not UnitBuff then return end
    if not next(procLookup) then BuildProcLookup() end
    wipe(seenProcs)
    for i = 1, 40 do
        local name, _, icon, count, _, _, _, _, _, _, spellId = UnitBuff("player", i)
        if not name then break end
        local info = (spellId and procLookup[spellId]) or procLookup[name]
        if info then
            local key = spellId or name
            local stacks = count or 0
            if stacks == 0 then stacks = 1 end
            if stacks >= info.minStacks then
                seenProcs[key] = true
                if not activeProcs[key] then
                    activeProcs[key] = true
                    PushAlert(info.tag, name, icon or info.icon, 1.00, 0.82, 0.25, 1.9)
                end
            end
        end
    end
    for k in pairs(activeProcs) do
        if not seenProcs[k] then
            activeProcs[k] = nil
        end
    end
end

local activeReactive = {}
local function CheckReactiveSpells()
    if not Enabled() or not IsUsableSpell or not GetSpellCooldown then return end
    if not next(reactiveLookup) then BuildProcLookup() end
    local inCombat = UnitAffectingCombat and UnitAffectingCombat("player")
    if not inCombat then
        for k in pairs(activeReactive) do activeReactive[k] = nil end
        return
    end
    for spellName, icon in pairs(reactiveLookup) do
        local usable, nomana = IsUsableSpell(spellName)
        local _, dur = GetSpellCooldown(spellName)
        local ready = usable and not nomana and (not dur or dur <= 1.5)
        if ready then
            if not activeReactive[spellName] then
                activeReactive[spellName] = true
                local _, _, liveIcon = GetSpellInfo(spellName)
                PushAlert("¡HABILIDAD ACTIVA!", spellName, liveIcon or icon, 1.00, 0.72, 0.22, 1.7)
            end
        else
            activeReactive[spellName] = nil
        end
    end
end

local function ResolverHechizoSlot(slot)
    if not GetActionInfo then return nil, nil end
    local actionType, id, subType, spellID = GetActionInfo(slot)
    if actionType == "spell" then
        local name, icon
        if spellID and spellID > 0 and GetSpellInfo then
            name, _, icon = GetSpellInfo(spellID)
        end
        if not name and id and id > 0 and GetSpellName then
            name = GetSpellName(id, subType or BOOKTYPE_SPELL)
            icon = GetActionTexture and GetActionTexture(slot)
        end
        if not icon and GetActionTexture then
            icon = GetActionTexture(slot)
        end
        return name, icon
    elseif actionType == "macro" and id and GetMacroSpell then
        local name = GetMacroSpell(id)
        if name then
            local _, _, icon = GetSpellInfo(name)
            return name, icon or (GetActionTexture and GetActionTexture(slot))
        end
    end
    return nil, nil
end

local trackedCooldowns = {}
local cdRecPool = {}
local cdDriver = CreateFrame("Frame")
local cdAcc = 0
local seenSpells = {}
local activeSpellSlots = {}
local slotSpellCache = {}
local slotCacheDirty = true

local function RebuildActionSlotCache()
    slotCacheDirty = false
    wipe(activeSpellSlots)
    if not GetActionInfo then return end
    for slot = 1, 120 do
        local spellName, spellIcon = ResolverHechizoSlot(slot)
        if spellName then
            local entry = slotSpellCache[slot]
            if not entry then
                entry = {}
                slotSpellCache[slot] = entry
            end
            entry.slot = slot
            entry.name = spellName
            entry.icon = spellIcon
            activeSpellSlots[#activeSpellSlots + 1] = entry
        end
    end
end

local function CdDriverOnUpdate(self, dt)
    cdAcc = cdAcc + (dt or 0)
    if cdAcc < 0.20 then return end
    cdAcc = 0
    if not Enabled() then
        self:SetScript("OnUpdate", nil)
        return
    end
    local now = GetTime()
    for spellName, rec in pairs(trackedCooldowns) do
        local _, dur = GetSpellCooldown(spellName)
        if dur == nil and rec.slot and GetActionCooldown then
            _, dur = GetActionCooldown(rec.slot)
        end
        if (not dur or dur <= 1.5) and now >= (rec.readyAt - 0.5) then
            trackedCooldowns[spellName] = nil
            cdRecPool[#cdRecPool + 1] = rec
            PushAlert("¡HABILIDAD LISTA!", spellName, rec.icon, 0.40, 0.90, 1.00, 1.7)
        end
    end
    if next(trackedCooldowns) == nil then
        self:SetScript("OnUpdate", nil)
    end
end

local function SyncCooldownDriver()
    if Enabled() and next(trackedCooldowns) ~= nil then
        if cdDriver:GetScript("OnUpdate") ~= CdDriverOnUpdate then
            cdDriver:SetScript("OnUpdate", CdDriverOnUpdate)
        end
    else
        if cdDriver:GetScript("OnUpdate") ~= nil then
            cdDriver:SetScript("OnUpdate", nil)
        end
    end
end

local function CheckActionCooldowns()
    if not Enabled() or not GetActionInfo or not GetActionCooldown then return end
    if slotCacheDirty then
        RebuildActionSlotCache()
    end
    local now = GetTime()
    wipe(seenSpells)
    for i = 1, #activeSpellSlots do
        local entry = activeSpellSlots[i]
        local slot = entry.slot
        local spellName = entry.name
        if not seenSpells[spellName] then
            seenSpells[spellName] = true
            local start, dur, enabled = GetActionCooldown(slot)
            if (not start or start == 0) and GetSpellCooldown then
                start, dur, enabled = GetSpellCooldown(spellName)
            end
            if enabled == 1 and start and start > 0 and dur and dur >= 5 then
                local rem = (start + dur) - now
                if rem > 1.5 then
                    local rec = trackedCooldowns[spellName]
                    if not rec then
                        rec = table.remove(cdRecPool) or {}
                        trackedCooldowns[spellName] = rec
                    end
                    rec.readyAt = start + dur
                    rec.icon = entry.icon or (GetActionTexture and GetActionTexture(slot))
                    rec.slot = slot
                end
            elseif trackedCooldowns[spellName] and (not dur or dur <= 1.5) then
                local rec = trackedCooldowns[spellName]
                trackedCooldowns[spellName] = nil
                local readyAt = rec.readyAt
                local recIcon = rec.icon
                cdRecPool[#cdRecPool + 1] = rec
                if now >= (readyAt - 1.0) then
                    PushAlert("¡HABILIDAD LISTA!", spellName, recIcon, 0.40, 0.90, 1.00, 1.7)
                end
            end
        end
    end
    SyncCooldownDriver()
end

local questToast = CreateFrame("Frame", "CapriQuestBanner", UIParent)
questToast:SetSize(320, 42)
questToast:SetPoint("TOP", UIParent, "TOP", 0, -110)
questToast:SetFrameStrata("HIGH")
questToast:EnableMouse(false)
questToast:SetBackdrop({ bgFile = "Interface\\ChatFrame\\ChatFrameBackground" })
questToast:SetBackdropColor(0.03, 0.022, 0.014, 0.92)
questToast.borde = C.BordeFino(questToast, 0.45, 0.92, 0.45, 0.95)
questToast:Hide()

local qtIco = questToast:CreateTexture(nil, "ARTWORK")
qtIco:SetSize(26, 26)
qtIco:SetPoint("LEFT", 8, 0)
qtIco:SetTexCoord(0.08, 0.92, 0.08, 0.92)
qtIco:SetTexture("Interface\\Icons\\INV_Misc_Book_09")
questToast.ico = qtIco

local qtTitle = questToast:CreateFontString(nil, "OVERLAY")
SetTexto(qtTitle, 11, 0.45, 0.96, 0.48)
qtTitle:SetPoint("TOPLEFT", qtIco, "TOPRIGHT", 8, -2)
qtTitle:SetPoint("RIGHT", questToast, "RIGHT", -10, 0)
qtTitle:SetJustifyH("LEFT")

local qtText = questToast:CreateFontString(nil, "OVERLAY")
SetTexto(qtText, 12, 1.00, 0.96, 0.88)
qtText:SetPoint("BOTTOMLEFT", qtIco, "BOTTOMRIGHT", 8, 2)
qtText:SetPoint("RIGHT", questToast, "RIGHT", -10, 0)
qtText:SetJustifyH("LEFT")

local qtAge = 0
local qtDur = 2.2
local function QuestToastOnUpdate(self, dt)
    qtAge = qtAge + (dt or 0)
    if qtAge >= qtDur then
        self:SetScript("OnUpdate", nil)
        self:Hide()
        return
    end
    local a = 1
    if qtAge < 0.16 then
        a = qtAge / 0.16
    elseif qtAge > qtDur - 0.40 then
        a = math.max(0, (qtDur - qtAge) / 0.40)
    end
    self:SetAlpha(a)
end

local function ShowQuestToast(tag, msg, isComplete)
    if not Enabled() or not msg or msg == "" then return end
    qtTitle:SetText(tag or "Misión")
    if isComplete then
        qtTitle:SetTextColor(0.45, 0.96, 0.48)
        C.ColorearBorde(questToast.borde, 0.45, 0.92, 0.45, 0.95)
    else
        qtTitle:SetTextColor(1.00, 0.88, 0.38)
        C.ColorearBorde(questToast.borde, 0.92, 0.74, 0.30, 0.95)
    end
    qtText:SetText(msg)
    qtAge = 0
    questToast:SetAlpha(0)
    questToast:SetScript("OnUpdate", QuestToastOnUpdate)
    questToast:Show()
end

local knownCompletedQuests = {}
local questsInitialized = false

local questItemAnchor = CreateFrame("Frame", "CapriQuestItemAnchor", UIParent)
questItemAnchor:SetSize(64, 72)
questItemAnchor:SetPoint("BOTTOMRIGHT", UIParent, "BOTTOMRIGHT", -240, 150)
questItemAnchor:SetFrameStrata("BACKGROUND")
questItemAnchor:SetMovable(true)
questItemAnchor:SetClampedToScreen(true)
questItemAnchor:EnableMouse(false)
questItemAnchor:RegisterForDrag("LeftButton")
questItemAnchor:SetBackdrop({
    bgFile = "Interface\\Tooltips\\UI-Tooltip-Background",
    tile = true, tileSize = 8,
})
questItemAnchor:SetBackdropColor(0, 1, 0, 0)
questItemAnchor:SetBackdropBorderColor(0, 1, 0, 0)
questItemAnchor.marcoEdicion = C.CrearMarcoEdicion and C.CrearMarcoEdicion(questItemAnchor, 0.25, 0.90, 0.35, 2)
questItemAnchor.text = questItemAnchor:CreateFontString(nil, "OVERLAY")
C.SetOutlineFont(questItemAnchor.text, 10)
questItemAnchor.text:SetPoint("CENTER", 0, 0)
questItemAnchor.text:SetTextColor(1, 0.86, 0.48)
questItemAnchor.text:SetText("ÍTEM\nMISIÓN")
questItemAnchor.text:Hide()

questItemAnchor:SetScript("OnDragStart", function(self) self:StartMoving() end)
questItemAnchor:SetScript("OnDragStop", function(self)
    self:StopMovingOrSizing()
    if type(CaprimedinaUIDB) ~= "table" then CaprimedinaUIDB = {} end
    local p, _, rp, x, y = self:GetPoint(1)
    CaprimedinaUIDB.feedbackQuestPos = { p = p, rp = rp, x = x, y = y }
end)

local questBtn = CreateFrame("Button", "CapriQuestItemBtn", UIParent, "SecureActionButtonTemplate")
questBtn:SetSize(52, 52)
questBtn:SetPoint("TOP", questItemAnchor, "TOP", 0, 0)
questBtn:SetFrameStrata("MEDIUM")
questBtn:RegisterForClicks("AnyUp")
questBtn:SetAttribute("type", "item")
questBtn:Hide()

questBtn.bg = questBtn:CreateTexture(nil, "BACKGROUND")
questBtn.bg:SetAllPoints()
questBtn.bg:SetTexture("Interface\\Buttons\\WHITE8X8")
questBtn.bg:SetVertexColor(0.04, 0.03, 0.02, 0.95)

questBtn.icon = questBtn:CreateTexture(nil, "ARTWORK")
questBtn.icon:SetPoint("TOPLEFT", 3, -3)
questBtn.icon:SetPoint("BOTTOMRIGHT", -3, 3)
questBtn.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)

questBtn.ring = C.CreateRing and C.CreateRing(questBtn, 62, C.tex and C.tex.ringThin, "OVERLAY")
if questBtn.ring then
    questBtn.ring:SetVertexColor(1, 0.86, 0.38, 0.95)
end

questBtn.cd = CreateFrame("Cooldown", "CapriQuestItemBtnCooldown", questBtn, "CooldownFrameTemplate")
questBtn.cd:SetAllPoints(questBtn.icon)

questBtn.charges = questBtn:CreateFontString(nil, "OVERLAY")
C.SetOutlineFont(questBtn.charges, 12)
questBtn.charges:SetPoint("BOTTOMRIGHT", -4, 4)
questBtn.charges:SetTextColor(1, 1, 1)

questBtn.label = questBtn:CreateFontString(nil, "OVERLAY")
SetTexto(questBtn.label, 10, 1.00, 0.92, 0.68)
questBtn.label:SetPoint("TOP", questBtn, "BOTTOM", 0, -3)
questBtn.label:SetWidth(90)
questBtn.label:SetText("Misión")

questBtn:SetScript("OnEnter", function(self)
    if self.itemLink and GameTooltip then
        GameTooltip:SetOwner(self, "ANCHOR_LEFT")
        GameTooltip:SetHyperlink(self.itemLink)
        GameTooltip:Show()
    end
end)
questBtn:SetScript("OnLeave", function()
    if GameTooltip then GameTooltip:Hide() end
end)

local pendingQuestSync = false
local activeQuestLink = nil

local function UpdateQuestItemCooldown()
    if not questBtn:IsShown() or not activeQuestLink or not GetItemCooldown or not CooldownFrame_SetTimer then
        return
    end
    local start, dur, enable = GetItemCooldown(activeQuestLink)
    if start and dur and dur > 0 and enable == 1 then
        CooldownFrame_SetTimer(questBtn.cd, start, dur, enable)
    end
end

local function RefreshQuestData()
    if not Enabled() then
        if InCombatLockdown and InCombatLockdown() then
            pendingQuestSync = true
        else
            questBtn:Hide()
            activeQuestLink = nil
        end
        return
    end

    local numEntries = (GetNumQuestLogEntries and GetNumQuestLogEntries()) or 0
    local foundLink, foundTex, foundCharges, foundTitle
    local foundWatched = false

    for i = 1, numEntries do
        local title, _, _, _, isHeader, _, isComplete, _, questID = GetQuestLogTitle(i)
        if not isHeader and title then
            local qKey = questID or title
            if isComplete == 1 then
                if questsInitialized and not knownCompletedQuests[qKey] then
                    ShowQuestToast("¡Misión lista!", title, true)
                end
                knownCompletedQuests[qKey] = true
            else
                knownCompletedQuests[qKey] = nil
            end

            if not foundWatched and type(GetQuestLogSpecialItemInfo) == "function" then
                local link, tex, charges, showComplete = GetQuestLogSpecialItemInfo(i)
                if link and tex and (isComplete ~= 1 or showComplete) then
                    local watched = true
                    if IsQuestWatched then
                        watched = IsQuestWatched(i) and true or false
                    end
                    if watched or not foundLink then
                        foundLink = link
                        foundTex = tex
                        foundCharges = charges
                        foundTitle = title
                        foundWatched = watched
                    end
                end
            end
        end
    end
    questsInitialized = true

    if InCombatLockdown and InCombatLockdown() then
        pendingQuestSync = true
        return
    end
    pendingQuestSync = false

    if foundLink then
        local itemName = GetItemInfo and GetItemInfo(foundLink)
        local itemStr = string.match(foundLink, "item:%d+")
        questBtn.itemLink = foundLink
        activeQuestLink = foundLink
        questBtn:SetAttribute("item", itemName or itemStr or foundLink)
        questBtn.icon:SetTexture(foundTex)
        if foundCharges and foundCharges > 1 then
            questBtn.charges:SetText(foundCharges)
            questBtn.charges:Show()
        else
            questBtn.charges:Hide()
        end
        if foundTitle and #foundTitle > 14 then
            foundTitle = string.sub(foundTitle, 1, 13) .. "..."
        end
        questBtn.label:SetText(foundTitle or "Misión")
        questBtn:Show()
        UpdateQuestItemCooldown()
    else
        activeQuestLink = nil
        questBtn:Hide()
    end
end

local function ApplyPositions()
    if type(CaprimedinaUIDB) ~= "table" then return end
    if CaprimedinaUIDB.feedbackAlertPos then
        local pos = CaprimedinaUIDB.feedbackAlertPos
        alertAnchor:ClearAllPoints()
        alertAnchor:SetPoint(pos.p or "CENTER", UIParent, pos.rp or "CENTER", pos.x or 0, pos.y or -105)
    end
    if CaprimedinaUIDB.feedbackQuestPos then
        local pos = CaprimedinaUIDB.feedbackQuestPos
        questItemAnchor:ClearAllPoints()
        questItemAnchor:SetPoint(pos.p or "BOTTOMRIGHT", UIParent, pos.rp or "BOTTOMRIGHT", pos.x or -240, pos.y or 150)
    end
end

C.RegisterEditMode(function(editing)
    for _, anc in ipairs({ alertAnchor, questItemAnchor }) do
        anc:EnableMouse(editing)
        anc:SetBackdropColor(0.16, 0.11, 0.07, editing and 0.72 or 0)
        anc:SetBackdropBorderColor(0.25, 0.90, 0.35, editing and 0.95 or 0)
        if anc.marcoEdicion then
            if editing then anc.marcoEdicion:Mostrar(0.25, 0.90, 0.35, 1) else anc.marcoEdicion:Ocultar() end
        end
        if editing then
            anc:SetFrameStrata("DIALOG")
            anc.text:Show()
        else
            anc:SetFrameStrata("BACKGROUND")
            anc.text:Hide()
        end
    end
end)

-- === PORCENTAJES DE VIDA Y MANA (fusionado de vida.lua + grupo) ===
local function GetPartyBarIndex(bar)
    if not bar then return nil end
    for i = 1, 4 do
        if bar == _G["PartyMemberFrame" .. i .. "HealthBar"] then
            return i
        end
    end
    return nil
end

local function IsPlayerOrTargetBar(bar)
    return bar == _G.PlayerFrameHealthBar or bar == _G.PlayerFrameManaBar
        or bar == _G.TargetFrameHealthBar or bar == _G.TargetFrameManaBar
end

local function RestaurarColorTextoBarra(bar)
    if not bar then return end
    local text = bar.TextString or (bar.GetName and _G[bar:GetName() .. "Text"])
    if text and text.SetTextColor then
        text:SetTextColor(1, 1, 1)
    end
end

local function AplicarPorcentajeBarra(bar)
    if not bar or not Enabled() then return end

    local partyIdx = GetPartyBarIndex(bar)
    if partyIdx then
        local unit = "party" .. partyIdx
        if not (UnitExists and UnitExists(unit)) then return end
        local text = bar.TextString or (bar.GetName and _G[bar:GetName() .. "Text"])
        if not text then return end

        local value = bar:GetValue() or 0
        local _, valueMax = bar:GetMinMaxValues()
        if not valueMax or valueMax <= 0 then return end

        if (UnitIsDeadOrGhost and UnitIsDeadOrGhost(unit)) or (UnitIsConnected and not UnitIsConnected(unit)) then
            RestaurarColorTextoBarra(bar)
            return
        end

        local inCombat = UnitAffectingCombat and UnitAffectingCombat("player")
        if not inCombat and value >= valueMax then
            RestaurarColorTextoBarra(bar)
            return
        end

        local p = math.floor((value / valueMax) * 100)
        if p < 0 then p = 0 elseif p > 100 then p = 100 end
        text:SetText(p .. "%")
        if p < 35 then
            text:SetTextColor(1.00, 0.28, 0.28)
        elseif p < 75 then
            text:SetTextColor(1.00, 0.86, 0.22)
        else
            text:SetTextColor(1.00, 1.00, 1.00)
        end
        text:Show()
        return
    end

    if not IsPlayerOrTargetBar(bar) then return end
    if not (UnitAffectingCombat and UnitAffectingCombat("player")) then
        RestaurarColorTextoBarra(bar)
        return
    end

    local value = bar:GetValue() or 0
    local _, valueMax = bar:GetMinMaxValues()
    if valueMax and valueMax > 0 then
        local p = math.floor((value / valueMax) * 100)
        if p < 0 then p = 0 elseif p > 100 then p = 100 end
        local text = bar.TextString or (bar.GetName and _G[bar:GetName() .. "Text"])
        if text then
            text:SetText(p .. "%")
            text:SetTextColor(1, 1, 1)
            text:Show()
        end
    end
end

if type(hooksecurefunc) == "function" and type(TextStatusBar_UpdateTextString) == "function" then
    hooksecurefunc("TextStatusBar_UpdateTextString", AplicarPorcentajeBarra)
end

local function RefrescarPorcentajesVida()
    local function upd(bar)
        if not bar then return end
        if not Enabled() then
            RestaurarColorTextoBarra(bar)
        end
        if type(TextStatusBar_UpdateTextString) == "function" then
            TextStatusBar_UpdateTextString(bar)
        end
    end
    upd(_G.PlayerFrameHealthBar)
    upd(_G.PlayerFrameManaBar)
    if type(UnitExists) == "function" and UnitExists("target") then
        upd(_G.TargetFrameHealthBar)
        upd(_G.TargetFrameManaBar)
    end
    for i = 1, 4 do
        if type(UnitExists) == "function" and UnitExists("party" .. i) then
            upd(_G["PartyMemberFrame" .. i .. "HealthBar"])
        end
    end
end

function C.FeedbackAplicar()
    if Enabled() then
        ApplyPositions()
        UpdateLowHp()
        CheckPlayerProcs()
        RefreshQuestData()
    else
        lowHpFrame:SetScript("OnUpdate", nil)
        lowHpFrame:Hide()
        alertDriver:SetScript("OnUpdate", nil)
        cdDriver:SetScript("OnUpdate", nil)
        for i = 1, SLOT_COUNT do alertSlots[i]:Hide() end
        questToast:SetScript("OnUpdate", nil)
        questToast:Hide()
        if InCombatLockdown and InCombatLockdown() then
            pendingQuestSync = true
        else
            questBtn:Hide()
        end
    end
    RefrescarPorcentajesVida()
end
C.VidaAplicar = C.FeedbackAplicar

local questDebounceFrame = CreateFrame("Frame")
local questDebounceTimer = 0
local questDebouncePending = false

local function QuestDebounceOnUpdate(self, dt)
    if not questDebouncePending then
        self:SetScript("OnUpdate", nil)
        return
    end
    questDebounceTimer = questDebounceTimer - (dt or 0)
    if questDebounceTimer <= 0 then
        questDebouncePending = false
        self:SetScript("OnUpdate", nil)
        RefreshQuestData()
    end
end

local function ScheduleQuestRefresh()
    questDebounceTimer = 0.12
    questDebouncePending = true
    if questDebounceFrame:GetScript("OnUpdate") ~= QuestDebounceOnUpdate then
        questDebounceFrame:SetScript("OnUpdate", QuestDebounceOnUpdate)
    end
end

local ev = CreateFrame("Frame")
ev:RegisterEvent("VARIABLES_LOADED")
ev:RegisterEvent("PLAYER_ENTERING_WORLD")
ev:RegisterEvent("UNIT_HEALTH")
ev:RegisterEvent("UNIT_MAXHEALTH")
ev:RegisterEvent("PLAYER_ALIVE")
ev:RegisterEvent("PLAYER_DEAD")
ev:RegisterEvent("PLAYER_UNGHOST")
ev:RegisterEvent("PLAYER_REGEN_DISABLED")
ev:RegisterEvent("PLAYER_REGEN_ENABLED")
ev:RegisterEvent("PLAYER_TARGET_CHANGED")
ev:RegisterEvent("PARTY_MEMBERS_CHANGED")
ev:RegisterEvent("UNIT_AURA")
ev:RegisterEvent("SPELL_UPDATE_COOLDOWN")
ev:RegisterEvent("ACTIONBAR_UPDATE_COOLDOWN")
ev:RegisterEvent("ACTIONBAR_UPDATE_USABLE")
ev:RegisterEvent("SPELL_UPDATE_USABLE")
ev:RegisterEvent("ACTIONBAR_SLOT_CHANGED")
ev:RegisterEvent("UPDATE_MACROS")
ev:RegisterEvent("ACTIVE_TALENT_GROUP_CHANGED")
ev:RegisterEvent("PLAYER_TALENT_UPDATE")
ev:RegisterEvent("UNIT_SPELLCAST_SUCCEEDED")
ev:RegisterEvent("QUEST_LOG_UPDATE")
ev:RegisterEvent("QUEST_WATCH_UPDATE")
ev:RegisterEvent("BAG_UPDATE")
ev:RegisterEvent("BAG_UPDATE_COOLDOWN")
ev:RegisterEvent("UI_INFO_MESSAGE")

ev:SetScript("OnEvent", function(_, event, arg1)
    if event == "VARIABLES_LOADED" then
        BuildProcLookup()
        ApplyPositions()
        return
    end
    if event == "PLAYER_ENTERING_WORLD" then
        slotCacheDirty = true
        BuildProcLookup()
        ApplyPositions()
        UpdateLowHp()
        CheckPlayerProcs()
        CheckActionCooldowns()
        RefreshQuestData()
        RefrescarPorcentajesVida()
        return
    end
    if event == "ACTIONBAR_SLOT_CHANGED" or event == "UPDATE_MACROS"
        or event == "ACTIVE_TALENT_GROUP_CHANGED" or event == "PLAYER_TALENT_UPDATE" then
        slotCacheDirty = true
        return
    end
    if event == "PLAYER_REGEN_ENABLED" then
        UpdateLowHp()
        CheckReactiveSpells()
        RefrescarPorcentajesVida()
        if pendingQuestSync then
            RefreshQuestData()
        end
        return
    end

    if not Enabled() then return end

    if event == "UNIT_HEALTH" or event == "UNIT_MAXHEALTH" then
        if arg1 == "player" then
            UpdateLowHp()
        elseif type(arg1) == "string" and string.find(arg1, "^party[1-4]$") then
            local idx = tonumber(string.sub(arg1, 6))
            local pBar = idx and _G["PartyMemberFrame" .. idx .. "HealthBar"]
            if pBar then
                if type(TextStatusBar_UpdateTextString) == "function" then
                    TextStatusBar_UpdateTextString(pBar)
                else
                    AplicarPorcentajeBarra(pBar)
                end
            end
        end
    elseif event == "PLAYER_TARGET_CHANGED" or event == "PARTY_MEMBERS_CHANGED" then
        RefrescarPorcentajesVida()
    elseif event == "PLAYER_ALIVE" or event == "PLAYER_DEAD" or event == "PLAYER_UNGHOST" or event == "PLAYER_REGEN_DISABLED" then
        UpdateLowHp()
        if event == "PLAYER_REGEN_DISABLED" then
            CheckReactiveSpells()
            RefrescarPorcentajesVida()
        end
    elseif event == "UNIT_AURA" then
        if arg1 == "player" then
            CheckPlayerProcs()
            CheckReactiveSpells()
        end
    elseif event == "ACTIONBAR_UPDATE_USABLE" or event == "SPELL_UPDATE_USABLE" then
        CheckReactiveSpells()
    elseif event == "SPELL_UPDATE_COOLDOWN" or event == "ACTIONBAR_UPDATE_COOLDOWN" then
        CheckActionCooldowns()
    elseif event == "UNIT_SPELLCAST_SUCCEEDED" then
        if arg1 == "player" then
            if C.After then
                C.After(0.08, CheckActionCooldowns)
            else
                CheckActionCooldowns()
            end
        end
    elseif event == "BAG_UPDATE_COOLDOWN" then
        UpdateQuestItemCooldown()
    elseif event == "QUEST_LOG_UPDATE" or event == "QUEST_WATCH_UPDATE" then
        questDebouncePending = false
        RefreshQuestData()
    elseif event == "BAG_UPDATE" then
        ScheduleQuestRefresh()
    elseif event == "UI_INFO_MESSAGE" and type(arg1) == "string" then
        if string.find(arg1, "%d+/%d+") then
            ShowQuestToast("Progreso de misión", arg1, false)
        end
    end
end)

SLASH_CAPRIFEEDBACK1 = "/feedback"
SLASH_CAPRIFEEDBACK2 = "/testfeedback"
SlashCmdList["CAPRIFEEDBACK"] = function()
    if not Enabled() then
        C.Print("Feedback Táctil está apagado. Actívalo primero en /capri.")
        return
    end
    PushAlert("¡PROC ACTIVO!", "Prueba de Proc", "Interface\\Icons\\Spell_Holy_MagicalSentry", 1.00, 0.82, 0.25, 2.5)
    PushAlert("¡HABILIDAD LISTA!", "Prueba de Cooldown", "Interface\\Icons\\INV_Sword_04", 0.40, 0.90, 1.00, 2.5)
    ShowQuestToast("Progreso de misión", "Lobos derrotados: 5/10", false)
    C.Print("Mostrando alertas de prueba de Feedback Táctil.")
end
