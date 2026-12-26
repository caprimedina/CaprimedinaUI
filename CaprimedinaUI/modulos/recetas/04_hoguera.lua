-- ============================================================
--  Recetas: hoguera de cocina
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

function HOGUERA.EsCocina(prof)
    if not prof then return false end
    local norm = FN.NormalizarTexto(prof)
    return string.find(norm, "cocin", 1, true) ~= nil
        or string.find(norm, "cook", 1, true) ~= nil
end

function HOGUERA.ObtenerInfo()
    local nombreLocal, _, iconoSpell = nil, nil, nil
    if GetSpellInfo then
        nombreLocal, _, iconoSpell = GetSpellInfo(HOGUERA.SPELL_ID)
    end

    local candidatos = {}
    local function agregar(n)
        if n and n ~= "" then
            for _, x in ipairs(candidatos) do
                if x == n then return end
            end
            candidatos[#candidatos + 1] = n
        end
    end
    agregar(nombreLocal)
    for _, n in ipairs(HOGUERA.NOMBRES) do
        agregar(n)
    end

    local icono = iconoSpell or HOGUERA.ICONO_DEFAULT
    local spellIdx = FN.BuscarHechizo and FN.BuscarHechizo(candidatos, icono) or nil
    if spellIdx and GetSpellName then
        local nLibro = GetSpellName(spellIdx, BOOKTYPE_SPELL)
        if nLibro and nLibro ~= "" then
            nombreLocal = nLibro
        end
        if GetSpellTexture then
            local texLibro = GetSpellTexture(spellIdx, BOOKTYPE_SPELL)
            if texLibro and texLibro ~= "" then
                icono = texLibro
            end
        end
    end

    return nombreLocal or "Hoguera básica", spellIdx, icono
end

function HOGUERA.EstaAprendida()
    local _, spellIdx = HOGUERA.ObtenerInfo()
    return spellIdx ~= nil
end

function HOGUERA.ObtenerCooldown()
    local _, spellIdx = HOGUERA.ObtenerInfo()
    if not spellIdx or not GetSpellCooldown then return 0, 0 end
    local inicio, duracion, habilitado = GetSpellCooldown(spellIdx, BOOKTYPE_SPELL)
    if habilitado == 0 then return 0, 0 end
    if inicio and inicio > 0 and duracion and duracion > 1.5 then
        local fin = inicio + duracion
        local resta = fin - GetTime()
        if resta > 0 then
            return resta, fin
        end
    end
    return 0, 0
end

function HOGUERA.NotificarEstado()
    local nombre, spellIdx = HOGUERA.ObtenerInfo()
    if not spellIdx then
        if DEFAULT_CHAT_FRAME then
            DEFAULT_CHAT_FRAME:AddMessage("|cffffd200CaprimedinaUI:|r Aún no has aprendido " .. nombre .. " en tu instructor de Cocina.")
        end
        return false
    end
    local resta = HOGUERA.ObtenerCooldown()
    if resta > 0 then
        if DEFAULT_CHAT_FRAME then
            DEFAULT_CHAT_FRAME:AddMessage("|cffffd200CaprimedinaUI:|r " .. nombre .. " en enfriamiento (" .. UI_AUX.FormatearTiempo(resta) .. ").")
        end
        return false
    end
    return true
end

function HOGUERA.CrearBotonSeguro(nombreGlobal, baseBtn)
    local sec = CreateFrame("Button", nombreGlobal, baseBtn, "SecureActionButtonTemplate")
    sec:SetAllPoints(baseBtn)
    sec:SetFrameLevel(baseBtn:GetFrameLevel() + 5)
    sec:RegisterForClicks("AnyUp")
    sec:SetAttribute("type", "spell")

    sec:SetScript("PreClick", function()
        FN.TraerAlFrente()
        HOGUERA.NotificarEstado()
    end)

    sec:SetScript("PostClick", function()
        if GameTooltip then
            GameTooltip:Hide()
        end
    end)

    sec:SetScript("OnEnter", function()
        if baseBtn.LockHighlight then
            pcall(baseBtn.LockHighlight, baseBtn)
        end
        local onEnter = baseBtn:GetScript("OnEnter")
        if onEnter then onEnter(baseBtn) end
    end)

    sec:SetScript("OnLeave", function()
        if baseBtn.UnlockHighlight then
            pcall(baseBtn.UnlockHighlight, baseBtn)
        end
        local onLeave = baseBtn:GetScript("OnLeave")
        if onLeave then onLeave(baseBtn) end
    end)

    sec:SetScript("OnMouseDown", function(_, boton)
        if boton == "LeftButton" and baseBtn.SetButtonState then
            pcall(baseBtn.SetButtonState, baseBtn, "PUSHED")
        end
    end)

    sec:SetScript("OnMouseUp", function(_, boton)
        if boton == "LeftButton" and baseBtn.SetButtonState then
            pcall(baseBtn.SetButtonState, baseBtn, "NORMAL")
        end
    end)

    return sec
end

function HOGUERA.SincronizarSeguros()
    if InCombatLockdown and InCombatLockdown() then
        HOGUERA.pendienteSync = true
        return
    end
    HOGUERA.pendienteSync = false

    local nombre, spellIdx = HOGUERA.ObtenerInfo()
    local tipoAttr = spellIdx and "spell" or nil
    local spellAttr = spellIdx and nombre or nil

    local visibleVentana = S.frame and S.frame:IsShown()
    local esCocina = visibleVentana and HOGUERA.EsCocina(S.actual)
    local hogueraSel = visibleVentana and (S.seleccion == HOGUERA.INDEX)

    if HOGUERA.secBtnTop then
        HOGUERA.secBtnTop:SetAttribute("type", tipoAttr)
        HOGUERA.secBtnTop:SetAttribute("spell", spellAttr)
        if esCocina then
            HOGUERA.secBtnTop:Show()
        else
            HOGUERA.secBtnTop:Hide()
        end
    end

    if HOGUERA.secBtnCrear then
        HOGUERA.secBtnCrear:SetAttribute("type", tipoAttr)
        HOGUERA.secBtnCrear:SetAttribute("spell", spellAttr)
        local restaCd = HOGUERA.ObtenerCooldown()
        if hogueraSel and spellIdx and restaCd <= 0 then
            HOGUERA.secBtnCrear:Show()
        else
            HOGUERA.secBtnCrear:Hide()
        end
    end

    if HOGUERA.secBtnRes then
        HOGUERA.secBtnRes:SetAttribute("type", tipoAttr)
        HOGUERA.secBtnRes:SetAttribute("spell", spellAttr)
        if hogueraSel and spellIdx then
            HOGUERA.secBtnRes:Show()
        else
            HOGUERA.secBtnRes:Hide()
        end
    end
end

function HOGUERA.ActualizarBoton()
    local btn = HOGUERA.btnAbrir
    if not btn then return end
    if not HOGUERA.EsCocina(S.actual) then
        btn:Hide()
        HOGUERA.SincronizarSeguros()
        return
    end
    btn:Show()
    local _, spellIdx, icono = HOGUERA.ObtenerInfo()
    if btn.iconoTex then
        btn.iconoTex:SetTexture(icono or HOGUERA.ICONO_DEFAULT)
    end
    if not spellIdx then
        btn:SetAlpha(0.55)
        btn.text:SetText("Hoguera")
        HOGUERA.SincronizarSeguros()
        return
    end
    local resta = HOGUERA.ObtenerCooldown()
    if resta > 0 then
        btn:SetAlpha(0.75)
        btn.text:SetText(UI_AUX.FormatearTiempo(resta))
    else
        btn:SetAlpha(1)
        btn.text:SetText("Hoguera")
    end
    HOGUERA.SincronizarSeguros()
end
