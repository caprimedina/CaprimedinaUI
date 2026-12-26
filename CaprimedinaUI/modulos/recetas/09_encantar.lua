-- ============================================================
--  Recetas: vestuario de encantamiento
-- ============================================================
local _G = _G or getfenv(0)
local unpack = _G.unpack or _G.table.unpack
local C = _G.CapriUI
local R = C.RecetasMod

local S, FN = R.S, R.FN
local ANIM, SCROLL, UI_AUX = R.ANIM, R.SCROLL, R.UI_AUX
local ENCANTAR, PROBADOR, HOGUERA = R.ENCANTAR, R.PROBADOR, R.HOGUERA
local M, T = C.BAG_MEDIA, C.media
local CrearBorde9, ColocarBorde9 = C.CrearBorde9, C.ColocarBorde9
local StyleLeatherButton, SetOutlineFont = C.StyleLeatherButton, C.SetOutlineFont

ENCANTAR.DISPOSICION = {
    { id = 1,  nombre = "Cabeza",    col = "izq", fila = 1, tex = "Interface\\PaperDoll\\UI-PaperDoll-Slot-Head" },
    { id = 3,  nombre = "Hombros",   col = "izq", fila = 2, tex = "Interface\\PaperDoll\\UI-PaperDoll-Slot-Shoulder" },
    { id = 15, nombre = "Espalda",   col = "izq", fila = 3, tex = "Interface\\PaperDoll\\UI-PaperDoll-Slot-Chest" },
    { id = 5,  nombre = "Pecho",     col = "izq", fila = 4, tex = "Interface\\PaperDoll\\UI-PaperDoll-Slot-Chest" },
    { id = 9,  nombre = "Muñecas",   col = "izq", fila = 5, tex = "Interface\\PaperDoll\\UI-PaperDoll-Slot-Wrists" },
    { id = 10, nombre = "Manos",     col = "izq", fila = 6, tex = "Interface\\PaperDoll\\UI-PaperDoll-Slot-Hands" },
    { id = 6,  nombre = "Cintura",   col = "der", fila = 1, tex = "Interface\\PaperDoll\\UI-PaperDoll-Slot-Waist" },
    { id = 7,  nombre = "Piernas",   col = "der", fila = 2, tex = "Interface\\PaperDoll\\UI-PaperDoll-Slot-Legs" },
    { id = 8,  nombre = "Pies",      col = "der", fila = 3, tex = "Interface\\PaperDoll\\UI-PaperDoll-Slot-Feet" },
    { id = 11, nombre = "Anillo 1",  col = "der", fila = 4, tex = "Interface\\PaperDoll\\UI-PaperDoll-Slot-Finger" },
    { id = 12, nombre = "Anillo 2",  col = "der", fila = 5, tex = "Interface\\PaperDoll\\UI-PaperDoll-Slot-Finger" },
    { id = 16, nombre = "Mano der.", col = "arm", fila = 1, tex = "Interface\\PaperDoll\\UI-PaperDoll-Slot-MainHand" },
    { id = 17, nombre = "Mano izq.", col = "arm", fila = 2, tex = "Interface\\PaperDoll\\UI-PaperDoll-Slot-SecondaryHand" },
    { id = 18, nombre = "Distancia", col = "arm", fila = 3, tex = "Interface\\PaperDoll\\UI-PaperDoll-Slot-Ranged" },
}

ENCANTAR.REGLAS_COMPAT = {
    -- Las reglas concretas van PRIMERO: "dos manos" contiene "mano" y
    -- "arma 2m" contiene "arma", asi que si las genericas van antes el
    -- encantamiento acaba iluminando la ranura de guantes.
    { "dos manos", { [16] = true } },
    { "arma 2m",   { [16] = true } },
    { "2h weapon", { [16] = true } },
    { "2h",        { [16] = true } },
    { "escudo",    { [17] = true } },
    { "shield",    { [17] = true } },
    { "bota",      { [8] = true } },
    { "pie",       { [8] = true } },
    { "boot",      { [8] = true } },
    { "feet",      { [8] = true } },
    { "pech",      { [5] = true } },
    { "toga",      { [5] = true } },
    { "chest",     { [5] = true } },
    { "brazal",    { [9] = true } },
    { "munec",     { [9] = true } },
    { "bracer",    { [9] = true } },
    { "wrist",     { [9] = true } },
    { "guante",    { [10] = true } },
    { "glove",     { [10] = true } },
    { "mano",      { [10] = true } },
    { "hand",      { [10] = true } },
    { "capa",      { [15] = true } },
    { "espalda",   { [15] = true } },
    { "cloak",     { [15] = true } },
    { "back",      { [15] = true } },
    { "anillo",    { [11] = true, [12] = true } },
    { "ring",      { [11] = true, [12] = true } },
    { "arma",      { [16] = true, [17] = true } },
    { "weapon",    { [16] = true, [17] = true } },
    { "cabeza",    { [1] = true } },
    { "yelmo",     { [1] = true } },
    { "head",      { [1] = true } },
    { "hombro",    { [3] = true } },
    { "shoulder",  { [3] = true } },
    { "pierna",    { [7] = true } },
    { "pantalon",  { [7] = true } },
    { "leg",       { [7] = true } },
    { "cintur",    { [6] = true } },
    { "waist",     { [6] = true } },
    { "belt",      { [6] = true } },
    { "distancia", { [18] = true } },
    { "arco",      { [18] = true } },
    { "ballesta",  { [18] = true } },
    { "fuego",     { [18] = true } },
    { "mira",      { [18] = true } },
    { "ranged",    { [18] = true } },
    { "scope",     { [18] = true } },
    -- Forja de runas (caballero de la muerte): las runas van sobre el arma.
    { "runa",      { [16] = true, [17] = true } },
    { "rune",      { [16] = true, [17] = true } },
}

-- Profesiones que usan el vestuario. Ademas de encantamiento, la forja de
-- runas del caballero de la muerte aplica mejoras sobre el equipo (armas).
local PROFESIONES_VESTUARIO = {
    ["Encantamiento"] = true,
    ["Enchanting"]    = true,
    ["Forja de runas"] = true,
    ["Runeforging"]   = true,
}

function ENCANTAR.EsEncantamiento(prof)
    if not prof then return false end
    if PROFESIONES_VESTUARIO[prof] then return true end
    local norm = FN.NormalizarTexto(prof)
    return string.find(norm, "encant", 1, true) ~= nil
        or string.find(norm, "enchant", 1, true) ~= nil
        or string.find(norm, "forja de runa", 1, true) ~= nil
        or string.find(norm, "runeforg", 1, true) ~= nil
        or string.find(norm, "runenschmied", 1, true) ~= nil
end

local function EsForjaDeRunas()
    local prof = S.actual
    if not prof then return false end
    if PROFESIONES_VESTUARIO[prof] and prof ~= "Encantamiento" and prof ~= "Enchanting" then
        return true
    end
    local norm = FN.NormalizarTexto(prof)
    return string.find(norm, "runa", 1, true) ~= nil
        or string.find(norm, "rune", 1, true) ~= nil
end

-- Devuelve true si en esa ranura hay un arma de dos manos (equipLoc es un
-- identificador del cliente, no depende del idioma).
local function EsArmaDosManos(slotId)
    if not GetInventoryItemLink or not GetItemInfo then return false end
    local link = GetInventoryItemLink("player", slotId)
    if not link then return false end
    local info = { GetItemInfo(link) }
    return info[9] == "INVTYPE_2HWEAPON"
end

function ENCANTAR.EsRanuraEscudo(slotId)
    return slotId == 17
end

function ENCANTAR.RanurasCompatibles()
    ENCANTAR.reglaActual = nil
    if not S.seleccion or S.seleccion == HOGUERA.INDEX then return {} end
    local nombre = GetTradeSkillInfo and GetTradeSkillInfo(S.seleccion)
    if not nombre then return {} end
    local norm = FN.NormalizarTexto(nombre)

    if EsForjaDeRunas() or string.find(norm, "^runa") or string.find(norm, "^rune") then
        ENCANTAR.reglaActual = "runa"
        -- Con un arma de dos manos la segunda ranura de arma no aplica.
        if EsArmaDosManos(16) then
            return { [16] = true }
        end
        return { [16] = true, [17] = true }
    end

    for _, regla in ipairs(ENCANTAR.REGLAS_COMPAT) do
        if string.find(norm, regla[1], 1, true) then
            ENCANTAR.reglaActual = regla[1]
            return regla[2]
        end
    end
    return {}
end

function ENCANTAR.ObtenerTextoEncantamiento(slotId, link)
    if not link then return nil end
    local enchantId = string.match(link, "item:%d+:(%d+)")
    if not enchantId or enchantId == "0" or enchantId == "" then
        return nil
    end

    if not ENCANTAR.scanTip then
        local tip = CreateFrame("GameTooltip", "CapriRecetasEncantarScanTip", nil, "GameTooltipTemplate")
        tip:SetOwner(WorldFrame, "ANCHOR_NONE")
        ENCANTAR.scanTip = tip
    end

    local tip = ENCANTAR.scanTip
    tip:ClearLines()
    tip:SetInventoryItem("player", slotId)
    local num = tip:NumLines() or 0
    for i = 2, num do
        local fs = _G["CapriRecetasEncantarScanTipTextLeft" .. i]
        local txt = fs and fs:GetText()
        if txt and txt ~= "" then
            local r, g, b = fs:GetTextColor()
            if g and g > 0.72 and (r or 0) < 0.35 and (b or 0) < 0.35 then
                local low = string.lower(txt)
                if not string.find(low, "^equipar:")
                    and not string.find(low, "^uso:")
                    and not string.find(low, "^equip:")
                    and not string.find(low, "^use:")
                    and not string.find(low, "^conjunto:")
                    and not string.find(low, "^set:") then
                    return txt
                end
            end
        end
    end
    return "Encantado"
end

function ENCANTAR.MostrarInspector(slotId, slotNombre, link, tex, quality, encTxt)
    local insp = ENCANTAR.inspector
    if not insp then return end
    if link and tex then
        insp.icono.icon:SetTexture(tex)
        insp.icono:SetCalidad(quality)
        local itemNombre = GetItemInfo(link)
        insp.nombre:SetText(itemNombre or slotNombre)
        if quality and quality >= 2 and GetItemQualityColor then
            insp.nombre:SetTextColor(GetItemQualityColor(quality))
        else
            insp.nombre:SetTextColor(unpack(S.ORO_CLARO))
        end
        if encTxt then
            insp.enc:SetText(encTxt)
            insp.enc:SetTextColor(unpack(S.VERDE))
        else
            insp.enc:SetText("Sin encantar · Toca la ranura")
            insp.enc:SetTextColor(unpack(S.TEXTO_SUAVE))
        end
    else
        insp.icono.icon:SetTexture("Interface\\Icons\\Trade_Enchanting")
        insp.icono:SetCalidad(1)
        insp.nombre:SetText(slotNombre or "Selecciona una ranura")
        insp.nombre:SetTextColor(unpack(S.TEXTO_SUAVE))
        insp.enc:SetText("Sin objeto equipado")
        insp.enc:SetTextColor(unpack(S.TEXTO_SUAVE))
    end
end

function ENCANTAR.EjecutarSobre(tipo, slotId)
    if not S.seleccion or S.seleccion == HOGUERA.INDEX then return end
    if FN.Disponibles(S.seleccion) <= 0 then
        if DEFAULT_CHAT_FRAME then
            DEFAULT_CHAT_FRAME:AddMessage("|cffffd200CaprimedinaUI:|r Faltan materiales para ese encantamiento.")
        end
        return
    end

    if SpellIsTargeting and SpellIsTargeting() then
        if tipo == "trade" then
            if ClickTargetTradeButton then ClickTargetTradeButton(7) end
        elseif slotId then
            UseInventoryItem(slotId)
        end
        ENCANTAR.pendiente = nil
        return
    end

    ENCANTAR.pendiente = {
        tipo = tipo,
        slot = slotId,
        expira = GetTime() + 1.5,
    }
    ANIM.ultimoCraft = GetTime()
    ANIM.loteTotal = 1
    ANIM.loteHechos = 0
    ANIM.craftsTotal = 1
    ANIM.craftsHechos = 0
    ANIM.craftsRestantes = 1
    ANIM.castEnCurso = false
    ANIM.craftReceta = GetTradeSkillInfo and GetTradeSkillInfo(S.seleccion) or nil
    ANIM.nombreCastActivo = nil
    DoTradeSkill(S.seleccion, 1)
end

function ENCANTAR.RefrescarModelo()
    if not ENCANTAR.modelo or not ENCANTAR.panel or not ENCANTAR.panel:IsShown() then return end
    local angulo = ENCANTAR.modelo:GetFacing() or 0
    ENCANTAR.modelo:SetUnit("player")
    ENCANTAR.modelo:SetFacing(angulo)
end

function ENCANTAR.Construir()
    local p = CreateFrame("Frame", nil, S.frame)
    p:SetSize(S.SIDE_W, S.H)
    p:SetPoint("TOPRIGHT", S.frame, "TOPLEFT", -8, 0)
    p:SetFrameLevel(S.frame:GetFrameLevel() + 2)
    if C.StyleWotLKWindow then
        C.StyleWotLKWindow(p)
    end
    p:EnableMouse(true)
    FN.ConectarFrente(p)
    p:Hide()
    ENCANTAR.panel = p

    local cab = CreateFrame("Frame", nil, p)
    cab:SetPoint("TOPLEFT", 6, -6)
    cab:SetSize(S.SIDE_W - 12, 54)
    if C.StyleWotLKHeader then
        C.StyleWotLKHeader(cab)
    end

    local emblema = FN.Icono(cab, 38)
    emblema:SetPoint("TOPLEFT", 12, -10)
    emblema.icon:SetTexture("Interface\\Icons\\Trade_Enchanting")
    emblema:SetCalidad(4)
    local emblemaGlow = cab:CreateTexture(nil, "BACKGROUND")
    emblemaGlow:SetTexture(T .. "glow")
    emblemaGlow:SetPoint("CENTER", emblema, "CENTER", 0, 0)
    emblemaGlow:SetSize(64, 64)
    emblemaGlow:SetVertexColor(0.72, 0.48, 1.0, 0.42)

    local tit = FN.Texto(cab, 17, S.ORO_CLARO)
    tit:SetPoint("TOPLEFT", 58, -10)
    tit:SetText("Vestuario")

    ENCANTAR.subReceta = FN.Texto(cab, 10, S.ARCANO)
    ENCANTAR.subReceta:SetPoint("TOPLEFT", 58, -32)
    ENCANTAR.subReceta:SetWidth(S.SIDE_W - 104)
    ENCANTAR.subReceta:SetJustifyH("LEFT")
    ENCANTAR.subReceta:SetText("Selecciona un encantamiento")

    local btnX = FN.Boton(cab, "X", 28, 28, true)
    btnX:SetPoint("TOPRIGHT", -10, -15)
    btnX:SetScript("OnClick", function()
        ENCANTAR.usuarioCerro = true
        ENCANTAR.Ocultar()
    end)

    local tradeBox = CreateFrame("Button", nil, p)
    tradeBox:SetPoint("TOPLEFT", 12, -64)
    tradeBox:SetSize(S.SIDE_W - 24, 56)
    tradeBox:RegisterForClicks("AnyUp")
    tradeBox:SetBackdrop({ bgFile = "Interface\\Buttons\\WHITE8X8" })
    tradeBox:SetBackdropColor(0.055, 0.054, 0.054, 1)
    tradeBox.borde = FN.BordeFino(tradeBox, 0.40, 0.39, 0.38, 1)
    FN.ConectarFrente(tradeBox)
    ENCANTAR.tradeBox = tradeBox

    tradeBox.icono = FN.Icono(tradeBox, 38)
    tradeBox.icono:SetPoint("LEFT", 8, 0)

    tradeBox.tit = FN.Texto(tradeBox, 9.5, S.ORO)
    tradeBox.tit:SetPoint("TOPLEFT", tradeBox.icono, "TOPRIGHT", 8, 1)
    tradeBox.tit:SetText("INTERCAMBIO · OTRO JUGADOR")

    tradeBox.nombre = FN.Texto(tradeBox, 11.5, S.TEXTO_SUAVE)
    tradeBox.nombre:SetPoint("TOPLEFT", tradeBox.icono, "TOPRIGHT", 8, -13)
    tradeBox.nombre:SetWidth(S.SIDE_W - 86)
    tradeBox.nombre:SetJustifyH("LEFT")
    tradeBox.nombre:SetText("Sin intercambio activo")

    tradeBox.enc = FN.Texto(tradeBox, 9.5, S.TEXTO_SUAVE)
    tradeBox.enc:SetPoint("TOPLEFT", tradeBox.icono, "TOPRIGHT", 8, -28)
    tradeBox.enc:SetWidth(S.SIDE_W - 86)
    tradeBox.enc:SetJustifyH("LEFT")
    tradeBox.enc:SetText("Casilla «No se comerciará»")

    tradeBox.hl = tradeBox:CreateTexture(nil, "HIGHLIGHT")
    tradeBox.hl:SetAllPoints()
    tradeBox.hl:SetTexture("Interface\\Buttons\\WHITE8X8")
    tradeBox.hl:SetVertexColor(1, 0.85, 0.45, 0.12)

    tradeBox:SetScript("OnClick", function(self)
        FN.TraerAlFrente()
        if not self.tieneObjeto then return end
        ENCANTAR.EjecutarSobre("trade", 7)
    end)
    tradeBox:SetScript("OnEnter", function(self)
        if not self.tieneObjeto then return end
        GameTooltip:SetOwner(p, "ANCHOR_TOPLEFT", 0, 6)
        if GameTooltip.SetTradeTargetItem then
            GameTooltip:SetTradeTargetItem(7)
        end
        GameTooltip:AddLine("Toca para aplicar el encantamiento seleccionado", 0.45, 0.90, 0.45)
        GameTooltip:Show()
    end)
    tradeBox:SetScript("OnLeave", function()
        GameTooltip:Hide()
    end)

    local stageW = S.SIDE_W - 24
    local stageH = 368
    local stage = CreateFrame("Frame", nil, p)
    stage:SetPoint("TOPLEFT", 12, -126)
    stage:SetSize(stageW, stageH)
    stage:SetBackdrop({ bgFile = "Interface\\Buttons\\WHITE8X8" })
    stage:SetBackdropColor(0.05, 0.048, 0.055, 1)
    FN.BordeFino(stage, 0.44, 0.43, 0.42, 1)
    stage:EnableMouse(true)
    FN.ConectarFrente(stage)
    ENCANTAR.stage = stage

    local bgCentro = stage:CreateTexture(nil, "BACKGROUND")
    bgCentro:SetTexture("Interface\\Buttons\\WHITE8X8")
    bgCentro:SetPoint("TOPLEFT", 58, -6)
    bgCentro:SetPoint("BOTTOMRIGHT", -58, 58)
    bgCentro:SetVertexColor(0.05, 0.04, 0.075, 0.95)

    local auraArcana = stage:CreateTexture(nil, "BACKGROUND", nil, 1)
    auraArcana:SetTexture(T .. "glow")
    auraArcana:SetSize(230, 290)
    auraArcana:SetPoint("CENTER", stage, "CENTER", 0, 22)
    auraArcana:SetVertexColor(0.58, 0.40, 0.95, 0.24)
    ENCANTAR.auraArcana = auraArcana

    local auraDorada = stage:CreateTexture(nil, "BACKGROUND", nil, 2)
    auraDorada:SetTexture(T .. "glow")
    auraDorada:SetSize(160, 160)
    auraDorada:SetPoint("CENTER", stage, "CENTER", 0, 26)
    auraDorada:SetVertexColor(1.0, 0.78, 0.32, 0.16)

    local modelo = CreateFrame("PlayerModel", "CapriRecetasVestuarioModel", stage)
    modelo:SetPoint("TOPLEFT", 60, -8)
    modelo:SetPoint("BOTTOMRIGHT", -60, 62)
    modelo:EnableMouse(true)
    modelo:SetScript("OnSizeChanged", function()
        ENCANTAR.RefrescarModelo()
    end)
    ENCANTAR.modelo = modelo

    local girando = false
    local xAnterior = 0
    modelo:SetScript("OnMouseDown", function(_, boton)
        if boton == "LeftButton" then
            FN.TraerAlFrente()
            girando = true
            xAnterior = SCROLL.CursorX(modelo)
        end
    end)
    modelo:SetScript("OnMouseUp", function(_, boton)
        if boton == "LeftButton" then
            girando = false
        end
    end)
    modelo:SetScript("OnUpdate", function()
        if not girando then return end
        if IsMouseButtonDown and not IsMouseButtonDown("LeftButton") then
            girando = false
            return
        end
        local xActual = SCROLL.CursorX(modelo)
        local dx = xActual - xAnterior
        if math.abs(dx) > 0.2 then
            modelo:SetFacing((modelo:GetFacing() or 0) + dx * 0.022)
        end
        xAnterior = xActual
    end)

    ENCANTAR.botonesSlot = {}
    local slotTam = 44
    local pasoV = 49
    local yTopSlots = -10
    local yArmas = -(stageH - slotTam - 10)
    local xArmasInicio = math.floor((stageW - (3 * slotTam + 2 * 10)) / 2)

    for idx, info in ipairs(ENCANTAR.DISPOSICION) do
        local b = CreateFrame("Button", nil, stage)
        b:SetSize(slotTam, slotTam)
        b:RegisterForClicks("AnyUp")
        FN.ConectarFrente(b)

        if info.col == "izq" then
            b:SetPoint("TOPLEFT", 9, yTopSlots - (info.fila - 1) * pasoV)
        elseif info.col == "der" then
            b:SetPoint("TOPRIGHT", -9, yTopSlots - (info.fila - 1) * pasoV)
        else
            b:SetPoint("TOPLEFT", xArmasInicio + (info.fila - 1) * (slotTam + 10), yArmas)
        end

        b.slotId = info.id
        b.slotNombre = info.nombre
        b.slotTex = info.tex

        local fondoSlot = b:CreateTexture(nil, "BACKGROUND")
        fondoSlot:SetAllPoints()
        fondoSlot:SetTexture("Interface\\Buttons\\WHITE8X8")
        fondoSlot:SetVertexColor(0.04, 0.03, 0.025, 0.95)

        b.icon = b:CreateTexture(nil, "ARTWORK")
        b.icon:SetPoint("TOPLEFT", 2, -2)
        b.icon:SetPoint("BOTTOMRIGHT", -2, 2)
        b.icon:SetTexCoord(0.07, 0.93, 0.07, 0.93)

        b.marco = b:CreateTexture(nil, "BORDER")
        b.marco:SetTexture("Interface\\Buttons\\UI-Quickslot2")
        b.marco:SetPoint("CENTER", b, "CENTER", 0, 0)
        b.marco:SetSize(slotTam * 1.66, slotTam * 1.66)
        b.marco:SetVertexColor(0.92, 0.80, 0.56, 0.72)

        b.borde = FN.BordeFino(b, 0.55, 0.42, 0.20, 0.95)

        b.compatGlow = b:CreateTexture(nil, "OVERLAY")
        b.compatGlow:SetTexture("Interface\\Buttons\\UI-ActionButton-Border")
        b.compatGlow:SetBlendMode("ADD")
        b.compatGlow:SetPoint("CENTER", b, "CENTER", 0, 0)
        b.compatGlow:SetSize(slotTam * 1.72, slotTam * 1.72)
        b.compatGlow:SetVertexColor(0.45, 1.0, 0.55, 0.9)
        b.compatGlow:Hide()

        b.encBadge = CreateFrame("Frame", nil, b)
        b.encBadge:SetSize(14, 14)
        b.encBadge:SetPoint("BOTTOMRIGHT", 1, -1)
        b.encBadge:SetBackdrop({ bgFile = "Interface\\Buttons\\WHITE8X8" })
        b.encBadge:SetBackdropColor(0.06, 0.24, 0.08, 0.96)
        FN.BordeFino(b.encBadge, 0.35, 0.95, 0.42, 1)
        local badgeTxt = FN.Texto(b.encBadge, 10, S.VERDE)
        badgeTxt:SetPoint("CENTER", 0, 0)
        badgeTxt:SetText("+")
        b.encBadge:Hide()

        b.hl = b:CreateTexture(nil, "HIGHLIGHT")
        b.hl:SetAllPoints()
        b.hl:SetTexture("Interface\\Buttons\\WHITE8X8")
        b.hl:SetVertexColor(1, 0.88, 0.50, 0.18)

        b:SetScript("OnClick", function(self)
            FN.TraerAlFrente()
            ENCANTAR.slotSeleccionado = self.slotId
            ENCANTAR.MostrarInspector(self.slotId, self.slotNombre, self.itemLink, self.itemTex, self.itemQuality, self.encTxt)
            if not self.tieneItem then return end
            ENCANTAR.EjecutarSobre("self", self.slotId)
        end)

        b:SetScript("OnEnter", function(self)
            ENCANTAR.MostrarInspector(self.slotId, self.slotNombre, self.itemLink, self.itemTex, self.itemQuality, self.encTxt)
            if not self.tieneItem then return end
            GameTooltip:SetOwner(p, "ANCHOR_TOPLEFT", 0, 6)
            GameTooltip:SetInventoryItem("player", self.slotId)
            GameTooltip:AddLine("Toca para aplicar el encantamiento seleccionado", 0.45, 0.90, 0.45)
            GameTooltip:Show()
        end)
        b:SetScript("OnLeave", function()
            GameTooltip:Hide()
        end)

        ENCANTAR.botonesSlot[idx] = b
    end

    local insp = CreateFrame("Frame", nil, p)
    insp:SetPoint("TOPLEFT", 12, -500)
    insp:SetSize(S.SIDE_W - 24, 48)
    insp:SetBackdrop({ bgFile = "Interface\\Buttons\\WHITE8X8" })
    insp:SetBackdropColor(0.055, 0.054, 0.054, 1)
    FN.BordeFino(insp, 0.44, 0.43, 0.42, 1)
    ENCANTAR.inspector = insp

    insp.icono = FN.Icono(insp, 34)
    insp.icono:SetPoint("LEFT", 7, 0)
    insp.icono.icon:SetTexture("Interface\\Icons\\Trade_Enchanting")

    insp.nombre = FN.Texto(insp, 11.5, S.ORO_CLARO)
    insp.nombre:SetPoint("TOPLEFT", insp.icono, "TOPRIGHT", 8, -1)
    insp.nombre:SetWidth(S.SIDE_W - 84)
    insp.nombre:SetJustifyH("LEFT")
    insp.nombre:SetText("Toca una pieza del personaje")

    insp.enc = FN.Texto(insp, 10, S.TEXTO_SUAVE)
    insp.enc:SetPoint("TOPLEFT", insp.icono, "TOPRIGHT", 8, -17)
    insp.enc:SetWidth(S.SIDE_W - 84)
    insp.enc:SetJustifyH("LEFT")
    insp.enc:SetText("Muestra aquí el encantamiento actual")

    p:SetScript("OnUpdate", function()
        local pulso = 0.45 + 0.50 * math.abs(math.sin(GetTime() * 3.2))
        if ENCANTAR.auraArcana then
            ENCANTAR.auraArcana:SetVertexColor(0.58, 0.40, 0.95, 0.16 + 0.12 * pulso)
        end
        for _, b in ipairs(ENCANTAR.botonesSlot) do
            if b.esCompat and b.tieneItem then
                b.compatGlow:SetAlpha(pulso)
            end
        end

        local pend = ENCANTAR.pendiente
        if not pend then return end
        if GetTime() > (pend.expira or 0) then
            ENCANTAR.pendiente = nil
            return
        end
        if SpellIsTargeting and SpellIsTargeting() then
            ENCANTAR.pendiente = nil
            if pend.tipo == "trade" then
                if ClickTargetTradeButton then ClickTargetTradeButton(7) end
            elseif pend.slot then
                UseInventoryItem(pend.slot)
            end
        end
    end)
end

function ENCANTAR.ActualizarTrade()
    local tb = ENCANTAR.tradeBox
    if not tb then return end
    local enComercio = _G.TradeFrame and _G.TradeFrame:IsShown()
    local nombreObj, texObj, _, quality, _, encActual
    if enComercio and GetTradeTargetItemInfo then
        nombreObj, texObj, _, quality, _, encActual = GetTradeTargetItemInfo(7)
    end

    if enComercio and nombreObj and nombreObj ~= "" then
        tb.tieneObjeto = true
        tb:SetAlpha(1)
        local receptor = (GetUnitName and GetUnitName("NPC", true)) or "Otro jugador"
        tb.tit:SetText("INTERCAMBIO · " .. string.upper(receptor))
        tb.icono.icon:SetTexture(texObj or "Interface\\Icons\\INV_Misc_QuestionMark")
        tb.icono:SetCalidad(quality)
        tb.nombre:SetText(nombreObj)
        if quality and quality >= 2 and GetItemQualityColor then
            tb.nombre:SetTextColor(GetItemQualityColor(quality))
        else
            tb.nombre:SetTextColor(unpack(S.ORO_CLARO))
        end
        if encActual and encActual ~= "" then
            tb.enc:SetText(encActual)
            tb.enc:SetTextColor(unpack(S.VERDE))
        else
            tb.enc:SetText("Sin encantar · Toca para encantar")
            tb.enc:SetTextColor(unpack(S.ORO))
        end
        FN.ColorearBorde(tb.borde, 0.45, 0.90, 0.45, 0.95)
        tb:SetBackdropColor(0.05, 0.11, 0.05, 0.96)
    else
        tb.tieneObjeto = false
        tb:SetAlpha(enComercio and 0.88 or 0.62)
        tb.tit:SetText("INTERCAMBIO · OTRO JUGADOR")
        tb.icono.icon:SetTexture("Interface\\PaperDoll\\UI-Backpack-EmptySlot")
        tb.icono:SetCalidad(1)
        tb.nombre:SetText(enComercio and "Esperando objeto del jugador..." or "Sin intercambio activo")
        tb.nombre:SetTextColor(unpack(S.TEXTO_SUAVE))
        tb.enc:SetText("Casilla «No se comerciará»")
        tb.enc:SetTextColor(unpack(S.TEXTO_SUAVE))
        FN.ColorearBorde(tb.borde, 0.40, 0.39, 0.38, 1)
        tb:SetBackdropColor(0.055, 0.054, 0.054, 1)
    end
end

function ENCANTAR.Actualizar(refrescarModelo)
    if not ENCANTAR.panel or not ENCANTAR.panel:IsShown() then return end
    if refrescarModelo and ENCANTAR.modelo then
        ENCANTAR.RefrescarModelo()
    end

    if ENCANTAR.subReceta then
        local nombreRec = (S.seleccion and S.seleccion ~= HOGUERA.INDEX)
            and GetTradeSkillInfo and GetTradeSkillInfo(S.seleccion)
        if nombreRec and nombreRec ~= "" then
            ENCANTAR.subReceta:SetText(nombreRec)
            ENCANTAR.subReceta:SetTextColor(unpack(S.ORO_CLARO))
        else
            ENCANTAR.subReceta:SetText(EsForjaDeRunas() and "Selecciona una runa"
                or "Selecciona un encantamiento")
            ENCANTAR.subReceta:SetTextColor(unpack(S.ARCANO))
        end
    end

    ENCANTAR.ActualizarTrade()
    local compat = ENCANTAR.RanurasCompatibles()
    local primerCompat = nil
    local slotGuardado = nil

    for _, b in ipairs(ENCANTAR.botonesSlot) do
        local link = GetInventoryItemLink and GetInventoryItemLink("player", b.slotId)
        local tex = GetInventoryItemTexture and GetInventoryItemTexture("player", b.slotId)
        local quality = GetInventoryItemQuality and GetInventoryItemQuality("player", b.slotId)
        local esCompat = compat[b.slotId] == true

        -- La ranura 17 es la mano izquierda para armas, pero pasa a ser
        -- "Escudo" cuando el objeto equipado es un escudo (igual que hace
        -- Blizzard en el panel de personaje). Asi el brillo verde de un
        -- encantamiento de escudo no parece ir a la mano.
        if b.slotId == 17 then
            local info = link and { GetItemInfo(link) } or nil
            local esEscudo = (info and info[9] == "INVTYPE_SHIELD")
                or (not link and (ENCANTAR.reglaActual == "escudo"
                    or ENCANTAR.reglaActual == "shield"))
            b.slotNombre = esEscudo and "Escudo" or "Mano izq."
            b.slotTex = esEscudo
                and "Interface\\PaperDoll\\UI-PaperDoll-Slot-Shield"
                or "Interface\\PaperDoll\\UI-PaperDoll-Slot-SecondaryHand"
        end

        b.itemLink = link
        b.itemTex = tex
        b.itemQuality = quality
        b.esCompat = esCompat

        if link and tex then
            b.tieneItem = true
            b:SetAlpha(1)
            b.icon:SetTexture(tex)
            b.icon:SetDesaturated(false)

            local encTxt = ENCANTAR.ObtenerTextoEncantamiento(b.slotId, link)
            b.encTxt = encTxt
            if encTxt then
                b.encBadge:Show()
            else
                b.encBadge:Hide()
            end

            if esCompat then
                b.compatGlow:Show()
                FN.ColorearBorde(b.borde, 0.45, 0.95, 0.50, 1)
                if not primerCompat then primerCompat = b end
            else
                b.compatGlow:Hide()
                if quality and quality >= 2 and GetItemQualityColor then
                    local r, g, bl = GetItemQualityColor(quality)
                    FN.ColorearBorde(b.borde, r, g, bl, 1)
                else
                    FN.ColorearBorde(b.borde, 0.55, 0.42, 0.20, 0.95)
                end
            end
        else
            b.tieneItem = false
            b.encTxt = nil
            b:SetAlpha(0.68)
            b.icon:SetTexture(b.slotTex)
            b.icon:SetDesaturated(true)
            b.encBadge:Hide()
            if esCompat then
                b.compatGlow:Show()
                FN.ColorearBorde(b.borde, 0.45, 0.95, 0.50, 0.85)
            else
                b.compatGlow:Hide()
                FN.ColorearBorde(b.borde, 0.42, 0.33, 0.17, 0.75)
            end
        end

        if ENCANTAR.slotSeleccionado == b.slotId then
            slotGuardado = b
        end
    end

    local objetivoInsp = primerCompat or slotGuardado
    if objetivoInsp then
        ENCANTAR.MostrarInspector(
            objetivoInsp.slotId,
            objetivoInsp.slotNombre,
            objetivoInsp.itemLink,
            objetivoInsp.itemTex,
            objetivoInsp.itemQuality,
            objetivoInsp.encTxt
        )
        -- Si la ranura compatible esta vacia, decir que hay que equipar algo.
        if not objetivoInsp.tieneItem and objetivoInsp.esCompat then
            local insp = ENCANTAR.inspector
            if insp then
                if ENCANTAR.reglaActual == "runa" then
                    insp.enc:SetText("Equipa un arma para forjar la runa")
                elseif objetivoInsp.slotId == 17 then
                    insp.enc:SetText("Equipa un escudo para encantarlo")
                else
                    insp.enc:SetText("Equipa la pieza para encantarla")
                end
                insp.enc:SetTextColor(unpack(S.ORO))
            end
        end
    end
end

function ENCANTAR.Mostrar()
    if PROBADOR.Ocultar then PROBADOR.Ocultar(true) end
    ENCANTAR.panel:Show()
    FN.AjustarEscalaPantalla()
    if ENCANTAR.modelo then
        ENCANTAR.modelo:SetUnit("player")
        ENCANTAR.modelo:SetFacing(0)
    end
    ENCANTAR.Actualizar(false)
end

function ENCANTAR.Ocultar(sinAjustar)
    ENCANTAR.pendiente = nil
    if ENCANTAR.panel then ENCANTAR.panel:Hide() end
    if not sinAjustar then FN.AjustarEscalaPantalla() end
end

ENCANTAR.Construir()
