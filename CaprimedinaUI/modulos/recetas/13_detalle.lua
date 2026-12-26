-- ============================================================
--  Recetas: detalle de la receta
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

function FN.ActualizarDetalle()
    S.detIcono:Hide()
    S.detNombre:Hide()
    S.detSub:Hide()
    S.detLinea:Hide()
    S.compTitulo:Hide()
    if S.hogueraDesc then S.hogueraDesc:Hide() end
    S.toolTitulo:Hide()
    S.resTitulo:Hide()
    PROBADOR.btnProbar:Hide()
    S.filaResultado:Hide()
    S.detEstadoBox:Hide()
    UI_AUX.cdExpira = nil
    for _, f in ipairs(S.compFilas) do f:Hide() end
    for _, f in ipairs(S.toolFilas) do f:Hide() end
    S.detSin:Hide()

    if not S.seleccion then
        S.detHija:SetHeight(298)
        S.detSin:Show()
        HOGUERA.SincronizarSeguros()
        return
    end

    if S.seleccion == HOGUERA.INDEX then
        local nombreHoguera, spellIdx, iconoHoguera = HOGUERA.ObtenerInfo()
        local restaCd, finCd = HOGUERA.ObtenerCooldown()
        local y = 4

        S.detIcono:Show()
        S.detIcono.icon:SetTexture(iconoHoguera)
        S.detIcono:SetCalidad(1)

        S.detNombre:Show()
        S.detNombre:SetText(nombreHoguera)
        S.detNombre:SetTextColor(unpack(S.ORO_CLARO))

        S.detSub:Show()
        S.detSub:SetText("Utilidad · Cocina")
        S.detLinea:Show()

        if not spellIdx then
            S.detEstadoBox:Show()
            S.detEstadoBox:SetBackdropColor(0.18, 0.05, 0.04, 0.90)
            FN.ColorearBorde(S.detEstadoBox.borde, 0.75, 0.25, 0.20, 0.90)
            S.detEstado:SetText("Aún no has aprendido esta habilidad en el instructor.")
            S.detEstado:SetTextColor(unpack(S.ROJO))
            y = 32
        elseif restaCd > 0 then
            UI_AUX.cdExpira = finCd
            S.detEstadoBox:Show()
            S.detEstadoBox:SetBackdropColor(0.20, 0.12, 0.03, 0.90)
            FN.ColorearBorde(S.detEstadoBox.borde, 0.85, 0.55, 0.18, 0.90)
            S.detEstado:SetText("Enfriamiento: " .. UI_AUX.FormatearTiempo(restaCd))
            S.detEstado:SetTextColor(1, 0.72, 0.28)
            y = 32
        end

        S.compTitulo:Show()
        S.compTitulo:ClearAllPoints()
        S.compTitulo:SetPoint("TOPLEFT", 4, -y)
        S.compTitulo:SetText("Efecto:")

        if S.hogueraDesc then
            S.hogueraDesc:Show()
            S.hogueraDesc:ClearAllPoints()
            S.hogueraDesc:SetPoint("TOPLEFT", 4, -(y + 22))
        end

        local resY = math.max(y + 84, 224)
        S.resTitulo:Show()
        S.resTitulo:ClearAllPoints()
        S.resTitulo:SetPoint("TOPLEFT", 4, -resY)

        S.filaResultado:Show()
        S.filaResultado:ClearAllPoints()
        S.filaResultado:SetPoint("TOPLEFT", 4, -(resY + 22))
        S.filaResultado.icono.icon:SetTexture(iconoHoguera)
        S.filaResultado.icono:SetCalidad(1)
        S.filaResultado.nombre:SetText(nombreHoguera)
        S.filaResultado.cantidad:SetText("x1")

        S.detHija:SetHeight(math.max(298, resY + 74))
        HOGUERA.SincronizarSeguros()
        return
    end

    S.compTitulo:SetText("Componentes:")

    local nombre, tipo = GetTradeSkillInfo(S.seleccion)
    if not nombre then
        S.detHija:SetHeight(298)
        S.detSin:Show()
        HOGUERA.SincronizarSeguros()
        return
    end

    local _, clase, sub, equip, link, rarity, resTextura = FN.InfoItem(S.seleccion)
    local slotDetalle = FN.SlotLabel(equip)

    S.detIcono:Show()
    S.detIcono.icon:SetTexture((GetTradeSkillIcon and GetTradeSkillIcon(S.seleccion)) or "Interface\\Icons\\INV_Misc_QuestionMark")
    S.detIcono:SetCalidad(rarity)

    S.detNombre:Show()
    S.detNombre:SetText(nombre)
    S.detNombre:SetTextColor(unpack(FN.ColorTipo(tipo)))

    S.detSub:Show()
    local nombreTipo = FN.TextoTipo(tipo)
    local extra = sub or clase
    local partes = {}
    if nombreTipo then partes[#partes + 1] = nombreTipo end
    if extra and extra ~= "" then partes[#partes + 1] = extra end
    if slotDetalle ~= "Sin casilla" and slotDetalle ~= extra then
        partes[#partes + 1] = slotDetalle
    end
    S.detSub:SetText(table.concat(partes, " · "))
    S.detLinea:Show()

    local cdInicio, cdDur = nil, nil
    if GetTradeSkillCooldown then
        cdInicio, cdDur = GetTradeSkillCooldown(S.seleccion)
    end
    local cdFin = (cdInicio and cdInicio > 0) and (cdInicio + (cdDur or 0)) or 0
    local enCooldown = cdFin > GetTime()
    local y = 4

    if enCooldown then
        UI_AUX.cdExpira = cdFin
        S.detEstadoBox:Show()
        S.detEstadoBox:SetBackdropColor(0.20, 0.12, 0.03, 0.90)
        FN.ColorearBorde(S.detEstadoBox.borde, 0.85, 0.55, 0.18, 0.90)
        S.detEstado:SetText("Enfriamiento: " .. UI_AUX.FormatearTiempo(cdFin - GetTime()))
        S.detEstado:SetTextColor(1, 0.72, 0.28)
        y = 32
    elseif FN.Disponibles(S.seleccion) <= 0 then
        S.detEstadoBox:Show()
        S.detEstadoBox:SetBackdropColor(0.18, 0.05, 0.04, 0.90)
        FN.ColorearBorde(S.detEstadoBox.borde, 0.75, 0.25, 0.20, 0.90)
        S.detEstado:SetText("Faltan componentes para crear esta receta.")
        S.detEstado:SetTextColor(unpack(S.ROJO))
        y = 32
    end

    local numReagents = GetTradeSkillNumReagents(S.seleccion) or 0
    S.compTitulo:Show()
    S.compTitulo:ClearAllPoints()
    S.compTitulo:SetPoint("TOPLEFT", 4, -y)
    y = y + 20

    for r = 1, numReagents do
        local rNombre, rTextura, rReq, rHave = GetTradeSkillReagentInfo(S.seleccion, r)
        local _, rRarity = FN.InfoReagent(S.seleccion, r)
        local f = S.compFilas[r] or FN.CrearFilaComponente()
        S.compFilas[r] = f
        f.reagentIndex = r
        f.subRecIndex = rNombre and S.indicePorNombre[rNombre] or nil
        f:ClearAllPoints()
        f:SetPoint("TOPLEFT", 4, -y)
        f.icono.icon:SetTexture(rTextura or "Interface\\Icons\\INV_Misc_QuestionMark")
        f.icono:SetCalidad(rRarity)
        f.nombre:SetText(rNombre or "")
        if f.subRecIndex then
            f.tagReceta:Show()
            f.nombre:SetWidth(S.RIGHT_W - 195)
        else
            f.tagReceta:Hide()
            f.nombre:SetWidth(S.RIGHT_W - 140)
        end
        f.req:SetText(string.format("%d / %d", rHave or 0, rReq or 0))
        if (rHave or 0) >= (rReq or 0) then
            f.req:SetTextColor(unpack(S.VERDE))
        else
            f.req:SetTextColor(unpack(S.ROJO))
        end
        f:Show()
        y = y + 34
    end

    local numTools = GetTradeSkillNumTools and GetTradeSkillNumTools(S.seleccion) or 0
    if numTools and numTools > 0 then
        S.toolTitulo:Show()
        S.toolTitulo:ClearAllPoints()
        S.toolTitulo:SetPoint("TOPLEFT", 4, -(y + 6))
        y = y + 26
        for t = 1, numTools do
            local tNombre, tTextura
            if GetTradeSkillToolInfo then tNombre, tTextura = GetTradeSkillToolInfo(S.seleccion, t) end
            local f = S.toolFilas[t] or FN.CrearFilaHerramienta()
            S.toolFilas[t] = f
            f:ClearAllPoints()
            f:SetPoint("TOPLEFT", 4, -y)
            f.icono.icon:SetTexture(tTextura or "Interface\\Icons\\INV_Misc_QuestionMark")
            f.icono:SetCalidad(1)
            f.nombre:SetText(tNombre or "")
            f:Show()
            y = y + 32
        end
    end

    local resY = math.max(y + 8, 224)
    S.resTitulo:Show()
    S.resTitulo:ClearAllPoints()
    S.resTitulo:SetPoint("TOPLEFT", 4, -resY)

    if link and equip and S.EQUIP_PROBABLE[equip] then
        PROBADOR.btnProbar:ClearAllPoints()
        PROBADOR.btnProbar:SetPoint("TOPRIGHT", S.detHija, "TOPRIGHT", -4, -(resY - 4))
        PROBADOR.btnProbar:Show()
    end

    S.filaResultado:Show()
    S.filaResultado:ClearAllPoints()
    S.filaResultado:SetPoint("TOPLEFT", 4, -(resY + 22))

    local resNombre
    if link then
        resNombre = GetItemInfo(link)
    end
    S.filaResultado.icono.icon:SetTexture(resTextura or (GetTradeSkillIcon and GetTradeSkillIcon(S.seleccion)) or "Interface\\Icons\\INV_Misc_QuestionMark")
    S.filaResultado.icono:SetCalidad(rarity)
    S.filaResultado.nombre:SetText(resNombre or nombre)
    local numMade = (GetTradeSkillNumMade and GetTradeSkillNumMade(S.seleccion)) or 1
    S.filaResultado.cantidad:SetText("x" .. numMade)

    S.detHija:SetHeight(math.max(298, resY + 74))
    HOGUERA.SincronizarSeguros()
end
