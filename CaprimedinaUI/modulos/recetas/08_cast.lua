-- ============================================================
--  Recetas: barra de casteo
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

function FN.InfoCast(nombreFallback)
    local ahoraSeg = GetTime()

    if UnitCastingInfo then
        local nombre, _, _, textura, inicio, fin, isTradeSkill = UnitCastingInfo("player")
        if not nombre and UnitChannelInfo then
            nombre, _, _, textura, inicio, fin, isTradeSkill = UnitChannelInfo("player")
        end
        if nombre and inicio and fin and fin > inicio then
            local escala = (fin > (ahoraSeg * 10)) and 1000 or 1
            local ahora = ahoraSeg * escala
            local duracion = fin - inicio
            local trans = (ahora - inicio) / duracion
            local restante = (fin - ahora) / escala
            return nombre, textura, math.max(0, math.min(1, trans)), math.max(0, restante), isTradeSkill
        end
    end

    local cb = _G.CastingBarFrame
    if cb and cb:IsShown() and (cb.casting or cb.channeling) and not cb.fadeOut then
        local minimo, maximo = cb:GetMinMaxValues()
        local valor = cb:GetValue()
        local rango = (maximo and maximo > minimo) and (maximo - minimo) or 0
        local trans = (rango > 0) and ((valor - minimo) / rango) or 0
        local escala = (maximo and maximo > (ahoraSeg * 10)) and 1000 or 1
        local restante = (rango > 0) and ((maximo - valor) / escala) or 0

        local nombre = cb.spellName
        if not nombre and cb.text then nombre = cb.text:GetText() end
        if not nombre and _G.CastingBarFrameText then nombre = _G.CastingBarFrameText:GetText() end
        if (not nombre or nombre == "") and nombreFallback then nombre = nombreFallback end
        local textura
        local icono = cb.icon or cb.Icon or _G.CastingBarFrameIcon
        if icono then textura = icono:GetTexture() end
        return nombre or "", textura, math.max(0, math.min(1, trans)), math.max(0, restante), nil
    end

    return nil
end

function FN.EtiquetaCast(nombre)
    if ANIM.craftActivo and ANIM.craftsTotal and ANIM.craftsTotal > 1 then
        local paso = math.min(ANIM.craftsTotal, (ANIM.craftsHechos or 0) + 1)
        return string.format("%s (%d/%d)", nombre, paso, ANIM.craftsTotal)
    end
    return nombre
end

function FN.AplicarVisualCast(nombre, textura, trans, restante)
    local castBar = S.castBar
    trans = math.max(0, math.min(1, trans or 0))
    castBar.fill:SetWidth(math.max(1, 240 * trans))
    if trans > 0.02 and trans < 0.98 then
        castBar.spark:Show()
    else
        castBar.spark:Hide()
    end
    castBar.icon:SetTexture(textura or "Interface\\Icons\\INV_Misc_QuestionMark")
    castBar.texto:SetText(FN.EtiquetaCast(nombre))
    castBar.tiempo:SetText(string.format("%.1fs", math.max(0, restante or 0)))
end

function FN.CompletarVisualCast()
    local castBar = S.castBar
    if castBar and castBar:IsShown() then
        castBar.fill:SetWidth(240)
        castBar.spark:Hide()
        castBar.tiempo:SetText("0.0s")
    end
    if ANIM.escena and ANIM.escena.barra and ANIM.escena:IsShown() then
        ANIM.escena.barra:SetWidth(142)
    end
end

function FN.ActualizarCast(dt)
    local castBar = S.castBar
    if not castBar or not castBar:IsShown() then return end
    local nombre, textura, trans, restante = FN.InfoCast()
    if not nombre then
        if UI_AUX.castCompletado then
            castBar.fill:SetWidth(240)
            castBar.spark:Hide()
            castBar.tiempo:SetText("0.0s")
        end
        if UI_AUX.castEsperaOcultar > 0 then
            UI_AUX.castEsperaOcultar = UI_AUX.castEsperaOcultar - (dt or 0)
            return
        end
        castBar:Hide()
        UI_AUX.castCompletado = false
        if ANIM.Detener then ANIM.Detener() end
        return
    end
    UI_AUX.castEsperaOcultar = 0
    UI_AUX.castCompletado = false
    FN.AplicarVisualCast(nombre, textura, trans, restante)
end

function FN.MostrarCast(nombreEvento)
    local castBar = S.castBar
    if not castBar or not S.frame:IsShown() then return end
    UI_AUX.castEsperaOcultar = 0
    UI_AUX.castCompletado = false
    local nombre, textura, trans, restante, isTradeSkill = FN.InfoCast(nombreEvento)
    if not nombre then
        if nombreEvento and nombreEvento ~= "" then
            nombre = nombreEvento
            trans = 0
            restante = 0
        else
            castBar:Hide()
            if ANIM.Detener then ANIM.Detener() end
            return
        end
    end
    if nombre == "" and nombreEvento and nombreEvento ~= "" then
        nombre = nombreEvento
    end
    if ANIM.Iniciar then ANIM.Iniciar(nombre, isTradeSkill) end
    FN.AplicarVisualCast(nombre, textura, trans, restante)
    castBar:Show()
end

function FN.OcultarCast(inmediato, enLote)
    if inmediato then
        UI_AUX.castEsperaOcultar = 0
        UI_AUX.castCompletado = false
        if S.castBar then S.castBar:Hide() end
    else
        UI_AUX.castEsperaOcultar = enLote and 1.80 or 0.45
    end
    if ANIM.Detener then ANIM.Detener(inmediato, enLote) end
end

do
    local frame = S.frame
    local lineaInferior = frame:CreateTexture(nil, "ARTWORK")
    lineaInferior:SetTexture("Interface\\Buttons\\WHITE8X8")
    lineaInferior:SetVertexColor(0.55, 0.42, 0.20, 0.65)
    lineaInferior:SetPoint("TOPLEFT", S.PAD, -(S.H - 80))
    lineaInferior:SetPoint("TOPRIGHT", -S.PAD, -(S.H - 80))
    lineaInferior:SetHeight(1)

    local qtyLabel = FN.Texto(frame, 12, S.TEXTO_SUAVE)
    qtyLabel:SetPoint("LEFT", frame, "BOTTOMLEFT", S.PAD, 41)
    qtyLabel:SetText("Cant.")

    local btnMenos = FN.Boton(frame, "-", 38, 38, false)
    S.btnMenos = btnMenos
    btnMenos:SetPoint("BOTTOMLEFT", S.PAD + 40, 22)
    SetOutlineFont(btnMenos.text, 18)

    local qtyCampo = CreateFrame("Frame", nil, frame)
    qtyCampo:SetPoint("BOTTOMLEFT", S.PAD + 82, 22)
    qtyCampo:SetSize(46, 38)
    qtyCampo:SetBackdrop({ bgFile = "Interface\\Buttons\\WHITE8X8" })
    qtyCampo:SetBackdropColor(0.04, 0.04, 0.04, 1)
    FN.BordeFino(qtyCampo, 0.46, 0.45, 0.44, 1)
    S.qtyTexto = FN.Texto(qtyCampo, 14, S.ORO_CLARO)
    S.qtyTexto:SetPoint("CENTER", qtyCampo, "CENTER", 0, 0)
    S.qtyTexto:SetText("1")

    local btnMas = FN.Boton(frame, "+", 38, 38, false)
    S.btnMas = btnMas
    btnMas:SetPoint("BOTTOMLEFT", S.PAD + 132, 22)
    SetOutlineFont(btnMas.text, 18)

    local btnMax = FN.Boton(frame, "Máx", 44, 38, false)
    S.btnMax = btnMax
    btnMax:SetPoint("BOTTOMLEFT", S.PAD + 174, 22)
    SetOutlineFont(btnMax.text, 11)

    local function ConectarAutoRepeticion(btn, deltaDir)
        local mant = false
        local espera = 0
        local pasos = 0
        local repFrame = CreateFrame("Frame", nil, btn)
        repFrame:SetScript("OnUpdate", function(_, dt)
            if not mant then return end
            if IsMouseButtonDown and not IsMouseButtonDown("LeftButton") then
                mant = false
                return
            end
            espera = espera - (dt or 0)
            if espera <= 0 then
                pasos = pasos + 1
                local salto = (pasos > 8) and 5 or 1
                local disp = S.seleccion and FN.Disponibles(S.seleccion) or 1
                local limite = math.max(1, disp)
                local nueva = math.max(1, math.min(limite, S.cantidad + deltaDir * salto))
                if nueva ~= S.cantidad then
                    S.cantidad = nueva
                    FN.ActualizarBotones()
                end
                espera = (pasos > 4) and 0.08 or 0.14
            end
        end)
        btn:HookScript("OnMouseDown", function(_, boton)
            if boton == "LeftButton" then
                mant = true
                espera = 0.42
                pasos = 0
            end
        end)
        btn:HookScript("OnMouseUp", function() mant = false end)
        btn:HookScript("OnHide", function() mant = false end)
    end

    ConectarAutoRepeticion(btnMenos, -1)
    ConectarAutoRepeticion(btnMas, 1)

    local castBar = CreateFrame("Frame", nil, frame)
    S.castBar = castBar
    castBar:SetSize(244, 30)
    castBar:SetPoint("BOTTOMLEFT", frame, "BOTTOMLEFT", 256, 26)
    castBar:SetBackdrop({ bgFile = "Interface\\Buttons\\WHITE8X8" })
    castBar:SetBackdropColor(0.045, 0.045, 0.045, 1)
    FN.BordeFino(castBar, 0.66, 0.56, 0.28, 1)

    castBar.fill = castBar:CreateTexture(nil, "ARTWORK")
    castBar.fill:SetTexture("Interface\\TargetingFrame\\UI-StatusBar")
    castBar.fill:SetVertexColor(0.92, 0.62, 0.14, 0.92)
    castBar.fill:SetPoint("TOPLEFT", 2, -2)
    castBar.fill:SetPoint("BOTTOMLEFT", 2, 2)
    castBar.fill:SetWidth(1)

    castBar.spark = castBar:CreateTexture(nil, "OVERLAY")
    castBar.spark:SetTexture("Interface\\CastingBar\\UI-CastingBar-Spark")
    castBar.spark:SetBlendMode("ADD")
    castBar.spark:SetSize(16, 46)
    castBar.spark:SetPoint("CENTER", castBar.fill, "RIGHT", 0, 0)

    castBar.icon = castBar:CreateTexture(nil, "OVERLAY")
    castBar.icon:SetSize(22, 22)
    castBar.icon:SetPoint("LEFT", 4, 0)
    castBar.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)

    castBar.texto = FN.Texto(castBar, 11, S.ORO_CLARO)
    castBar.texto:SetPoint("LEFT", 30, 0)
    castBar.texto:SetPoint("RIGHT", -52, 0)
    castBar.texto:SetJustifyH("LEFT")

    castBar.tiempo = FN.Texto(castBar, 11, S.TEXTO)
    castBar.tiempo:SetPoint("RIGHT", -6, 0)
    castBar.tiempo:SetJustifyH("RIGHT")

    castBar:Hide()
    UI_AUX.castEsperaOcultar = 0
    castBar:SetScript("OnUpdate", function(_, dt)
        FN.ActualizarCast(dt)
    end)

    S.btnTodos = FN.Boton(frame, "Crear todos", 160, 40, false)
    S.btnTodos:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", -S.PAD - 148, 22)
    S.btnCrear = FN.Boton(frame, "Crear", 140, 40, true)
    S.btnCrear:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", -S.PAD, 22)

    HOGUERA.secBtnCrear = HOGUERA.CrearBotonSeguro("CapriRecetasHogueraCrearSecBtn", S.btnCrear)
    HOGUERA.secBtnCrear:Hide()
end
