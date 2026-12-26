-- ============================================================
--  Recetas: eventos del juego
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

do
    local eventos = CreateFrame("Frame")
    S.eventos = eventos

    local function Registrar(evento)
        if not evento then return end
        pcall(function()
            eventos:RegisterEvent(evento)
        end)
    end

    Registrar("TRADE_SKILL_SHOW")
    Registrar("TRADE_SKILL_CLOSE")
    Registrar("TRADE_SKILL_UPDATE")
    Registrar("TRADE_SKILL_LIST_UPDATE")
    Registrar("BAG_UPDATE")
    Registrar("SKILL_LINES_CHANGED")
    Registrar("VARIABLES_LOADED")
    Registrar("UNIT_INVENTORY_CHANGED")
    Registrar("UNIT_MODEL_CHANGED")
    Registrar("TRADE_SHOW")
    Registrar("TRADE_CLOSED")
    Registrar("TRADE_TARGET_ITEM_CHANGED")
    Registrar("UNIT_SPELLCAST_START")
    Registrar("UNIT_SPELLCAST_STOP")
    Registrar("UNIT_SPELLCAST_FAILED")
    Registrar("UNIT_SPELLCAST_FAILED_QUIET")
    Registrar("UNIT_SPELLCAST_INTERRUPTED")
    Registrar("UNIT_SPELLCAST_DELAYED")
    Registrar("UNIT_SPELLCAST_SUCCEEDED")
    Registrar("UNIT_SPELLCAST_CHANNEL_START")
    Registrar("UNIT_SPELLCAST_CHANNEL_UPDATE")
    Registrar("UNIT_SPELLCAST_CHANNEL_STOP")
    Registrar("SPELL_UPDATE_COOLDOWN")
    Registrar("SPELLS_CHANGED")
    Registrar("PLAYER_REGEN_ENABLED")

    local reloj = CreateFrame("Frame")
    S.reloj = reloj
    reloj:Hide()
    reloj:SetScript("OnUpdate", function(self, dt)
        if not S.pendiente then
            self:Hide()
            return
        end
        S.temporizador = S.temporizador + (dt or 0)
        if S.temporizador >= 0.15 then
            S.pendiente = false
            self:Hide()
            if S.frame:IsShown() then
                FN.Actualizar()
            end
        end
    end)

    eventos:SetScript("OnEvent", function(_, evento, ...)
        if evento == "VARIABLES_LOADED" then
            FN.AplicarHabilitado()
            return
        end

        if evento == "PLAYER_REGEN_ENABLED" then
            if HOGUERA.pendienteSync then
                HOGUERA.SincronizarSeguros()
            end
            return
        end

        if evento == "SPELL_UPDATE_COOLDOWN" or evento == "SPELLS_CHANGED" then
            if S.frame:IsShown() and HOGUERA.EsCocina(S.actual) then
                HOGUERA.ActualizarBoton()
                if S.seleccion == HOGUERA.INDEX then
                    FN.ActualizarDetalle()
                    FN.ActualizarBotones()
                end
            else
                HOGUERA.SincronizarSeguros()
            end
            return
        end

        if evento == "UNIT_INVENTORY_CHANGED" or evento == "UNIT_MODEL_CHANGED" then
            local unidad = ...
            if unidad == "player" and ENCANTAR.panel and ENCANTAR.panel:IsShown() then
                ENCANTAR.Actualizar(true)
            end
            return
        elseif evento == "TRADE_SHOW" or evento == "TRADE_TARGET_ITEM_CHANGED" then
            if S.frame:IsShown() and ENCANTAR.EsEncantamiento(S.actual) then
                if not ENCANTAR.panel:IsShown() then
                    ENCANTAR.usuarioCerro = false
                    ENCANTAR.Mostrar()
                else
                    ENCANTAR.ActualizarTrade()
                end
            end
            return
        elseif evento == "TRADE_CLOSED" then
            if ENCANTAR.panel and ENCANTAR.panel:IsShown() then
                ENCANTAR.ActualizarTrade()
            end
            return
        end

        if evento == "UNIT_SPELLCAST_START" or evento == "UNIT_SPELLCAST_CHANNEL_START" then
            local unidad, spellName = ...
            if unidad == "player" then FN.MostrarCast(spellName) end
            return
        elseif evento == "UNIT_SPELLCAST_DELAYED" or evento == "UNIT_SPELLCAST_CHANNEL_UPDATE" then
            local unidad = ...
            if unidad == "player" then FN.ActualizarCast(0) end
            return
        elseif evento == "UNIT_SPELLCAST_SUCCEEDED" then
            local unidad, spellName = ...
            if unidad == "player" then
                local coincide = (not spellName)
                    or (ANIM.nombreCastActivo and spellName == ANIM.nombreCastActivo)
                    or (ANIM.EsCraftDeReceta and ANIM.EsCraftDeReceta(spellName, nil))
                if (ANIM.castEnCurso or ANIM.craftActivo) and coincide then
                    UI_AUX.castCompletado = true
                    FN.CompletarVisualCast()
                    ANIM.castEnCurso = false
                    ANIM.ultimoCraft = GetTime()
                    ANIM.craftsHechos = (ANIM.craftsHechos or 0) + 1
                    ANIM.loteHechos = ANIM.craftsHechos
                    if ANIM.craftsRestantes and ANIM.craftsRestantes > 0 then
                        ANIM.craftsRestantes = ANIM.craftsRestantes - 1
                    end
                    local rep = (GetTradeskillRepeatCount and GetTradeskillRepeatCount()) or 0
                    local enLote = (rep > 0) or ((ANIM.craftsRestantes or 0) > 0)
                    FN.OcultarCast(false, enLote)
                elseif not FN.InfoCast() then
                    FN.OcultarCast(false)
                end
                if ENCANTAR.panel and ENCANTAR.panel:IsShown() then
                    ENCANTAR.Actualizar(false)
                end
            end
            return
        elseif evento == "UNIT_SPELLCAST_FAILED" or evento == "UNIT_SPELLCAST_INTERRUPTED" then
            local unidad, spellName = ...
            if unidad == "player" then
                if spellName and ANIM.nombreCastActivo and spellName ~= ANIM.nombreCastActivo then
                    return
                end
                ENCANTAR.pendiente = nil
                local rep = (GetTradeskillRepeatCount and GetTradeskillRepeatCount()) or 0
                if evento == "UNIT_SPELLCAST_INTERRUPTED" or rep <= 0 then
                    FN.OcultarCast(true)
                else
                    ANIM.castEnCurso = false
                    FN.OcultarCast(false, true)
                end
            end
            return
        elseif evento == "UNIT_SPELLCAST_FAILED_QUIET" then
            local unidad = ...
            if unidad == "player" and not FN.InfoCast() then
                local rep = (GetTradeskillRepeatCount and GetTradeskillRepeatCount()) or 0
                local enLote = (rep > 0) or ((ANIM.craftsRestantes or 0) > 0)
                FN.OcultarCast(false, enLote)
            end
            return
        elseif evento == "UNIT_SPELLCAST_STOP" or evento == "UNIT_SPELLCAST_CHANNEL_STOP" then
            local unidad = ...
            if unidad == "player" and not FN.InfoCast() and not UI_AUX.castCompletado then
                local rep = (GetTradeskillRepeatCount and GetTradeskillRepeatCount()) or 0
                local enLote = (rep > 0) or ((ANIM.craftsRestantes or 0) > 0)
                FN.OcultarCast(false, enLote)
            end
            return
        end

        if evento == "TRADE_SKILL_SHOW" then
            if not S.habilitado then return end
            if not S.blizzard then
                S.blizzard = _G.TradeSkillFrame
                FN.EngancharBlizzard()
            end
            FN.OcultarBlizzard()
            if ExpandTradeSkillSubClass and not S.expandiendo then
                S.expandiendo = true
                pcall(ExpandTradeSkillSubClass, 0)
                S.expandiendo = false
            end
            S.frame:Show()
            FN.TraerAlFrente()
            FN.Actualizar()
        elseif evento == "TRADE_SKILL_CLOSE" then
            FN.OcultarCast(true)
            S.cerrando = true
            S.frame:Hide()
            S.cerrando = false
        elseif evento == "TRADE_SKILL_UPDATE" or evento == "TRADE_SKILL_LIST_UPDATE"
            or evento == "BAG_UPDATE" or evento == "SKILL_LINES_CHANGED" then
            if not S.expandiendo and S.frame:IsShown() then
                S.pendiente = true
                S.temporizador = 0
                reloj:Show()
            end
        end
    end)

    S.frame:SetScript("OnShow", function()
        if CaprimedinaUIDB and CaprimedinaUIDB.recetasPos then
            local pos = CaprimedinaUIDB.recetasPos
            S.frame:ClearAllPoints()
            S.frame:SetPoint(pos.p or "CENTER", UIParent, pos.rp or "CENTER", pos.x or 0, pos.y or 0)
        end
        FN.AjustarEscalaPantalla()
        FN.OcultarBlizzard()
        FN.TraerAlFrente()
        HOGUERA.SincronizarSeguros()
    end)

    S.frame:SetScript("OnHide", function()
        FN.CerrarMenu()
        FN.OcultarCast(true)
        ENCANTAR.Ocultar(true)
        PROBADOR.Ocultar(true)
        HOGUERA.SincronizarSeguros()
        if SCROLL.listaCtrl then SCROLL.listaCtrl:Detener() end
        if SCROLL.detCtrl then SCROLL.detCtrl:Detener() end
        if ANIM.Ocultar then ANIM.Ocultar() end
        S.frame:SetFrameStrata("DIALOG")
        if not S.cerrando then
            if _G.TradeSkillFrame and _G.TradeSkillFrame:IsShown() then
                CloseTradeSkill()
            end
        end
    end)

    S.btnMenos:SetScript("OnClick", function()
        FN.TraerAlFrente()
        if S.cantidad > 1 then
            S.cantidad = S.cantidad - 1
            FN.ActualizarBotones()
        end
    end)

    S.btnMas:SetScript("OnClick", function()
        FN.TraerAlFrente()
        local disp = S.seleccion and FN.Disponibles(S.seleccion) or 1
        if S.cantidad < math.max(1, disp) then
            S.cantidad = S.cantidad + 1
            FN.ActualizarBotones()
        end
    end)

    S.btnMax:SetScript("OnClick", function()
        FN.TraerAlFrente()
        local disp = S.seleccion and FN.Disponibles(S.seleccion) or 1
        if disp > 0 then
            S.cantidad = disp
            FN.ActualizarBotones()
        end
    end)

    S.btnCrear:SetScript("OnClick", function()
        FN.TraerAlFrente()
        FN.HacerCraft(S.cantidad)
    end)

    S.btnTodos:SetScript("OnClick", function()
        FN.TraerAlFrente()
        local disp = S.seleccion and FN.Disponibles(S.seleccion) or 0
        FN.HacerCraft(disp)
    end)
end
