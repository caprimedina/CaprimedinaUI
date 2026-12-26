-- ============================================================
--  Recetas: filas de la lista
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

function FN.CrearFila()
    local fila = CreateFrame("Button", nil, S.listaHija)
    fila:SetSize(S.LIST_W, S.ROW_H)
    fila:RegisterForClicks("AnyUp")
    FN.ConectarFrente(fila)
    SCROLL.listaCtrl:Conectar(fila)

    fila.bg = fila:CreateTexture(nil, "BACKGROUND")
    fila.bg:SetAllPoints()
    fila.bg:SetTexture("Interface\\Buttons\\WHITE8X8")
    fila.bg:SetVertexColor(0.065, 0.064, 0.064, 1)

    fila.sep = fila:CreateTexture(nil, "ARTWORK")
    fila.sep:SetTexture("Interface\\Buttons\\WHITE8X8")
    fila.sep:SetVertexColor(0.28, 0.27, 0.26, 0.65)
    fila.sep:SetPoint("BOTTOMLEFT", 0, 0)
    fila.sep:SetPoint("BOTTOMRIGHT", 0, 0)
    fila.sep:SetHeight(1)

    fila.selBorde = FN.BordeFino(fila, 0.86, 0.70, 0.36, 1)
    FN.MostrarBorde(fila.selBorde, false)

    fila.icono = FN.Icono(fila, 38)
    fila.icono:SetPoint("LEFT", 7, 0)

    fila.nombre = FN.Texto(fila, 14, S.TEXTO)
    fila.nombre:SetPoint("TOPLEFT", 54, -9)
    fila.nombre:SetWidth(S.LIST_W - 116)
    fila.nombre:SetJustifyH("LEFT")

    fila.sub = FN.Texto(fila, 10, S.TEXTO_SUAVE)
    fila.sub:SetPoint("TOPLEFT", 54, -30)
    fila.sub:SetWidth(S.LIST_W - 116)
    fila.sub:SetJustifyH("LEFT")

    fila.cantidad = FN.Texto(fila, 13, S.ORO_CLARO)
    fila.cantidad:SetPoint("RIGHT", -10, 7)

    fila.skillUp = FN.Texto(fila, 11, { 1.0, 0.58, 0.22 })
    fila.skillUp:SetPoint("RIGHT", -10, -10)

    fila.hl = fila:CreateTexture(nil, "HIGHLIGHT")
    fila.hl:SetAllPoints()
    fila.hl:SetTexture("Interface\\Buttons\\WHITE8X8")
    fila.hl:SetVertexColor(1.0, 0.86, 0.50, 0.10)

    fila.Marcar = function(self, activo)
        FN.MostrarBorde(self.selBorde, activo)
        if activo then
            self.bg:SetVertexColor(0.20, 0.16, 0.09, 1)
        else
            self.bg:SetVertexColor(0.065, 0.064, 0.064, 1)
        end
    end

    fila:SetScript("OnClick", function(self)
        FN.TraerAlFrente()
        if SCROLL.listaCtrl:FueArrastre() then return end
        if not self.recIndex then return end
        if self.recIndex == HOGUERA.INDEX then
            if IsShiftKeyDown and IsShiftKeyDown() and GetSpellLink and ChatEdit_InsertLink then
                local _, spellIdx = HOGUERA.ObtenerInfo()
                if spellIdx and BOOKTYPE_SPELL then
                    local link = GetSpellLink(spellIdx, BOOKTYPE_SPELL)
                    if link and ChatEdit_InsertLink(link) then return end
                end
            end
            FN.Seleccionar(self.recIndex)
            return
        end
        if IsShiftKeyDown and IsShiftKeyDown() and ChatEdit_InsertLink then
            local link = GetTradeSkillItemLink and GetTradeSkillItemLink(self.recIndex)
            if link and ChatEdit_InsertLink(link) then
                return
            end
        end
        FN.Seleccionar(self.recIndex)
    end)
    fila:SetScript("OnEnter", function(self)
        if SCROLL.listaCtrl.arrastrando or not self.recIndex then return end
        GameTooltip:SetOwner(S.panelIzq, "ANCHOR_TOPLEFT", 0, 6)
        if self.recIndex == HOGUERA.INDEX then
            local nombre, spellIdx = HOGUERA.ObtenerInfo()
            if spellIdx and GameTooltip.SetSpell and BOOKTYPE_SPELL then
                GameTooltip:SetSpell(spellIdx, BOOKTYPE_SPELL)
            else
                GameTooltip:SetText(nombre, 1, 0.82, 0.3)
                GameTooltip:AddLine("Invoca una hoguera básica para poder cocinar.", 0.85, 0.80, 0.70, true)
            end
            GameTooltip:Show()
            return
        end
        if GameTooltip.SetTradeSkillItem then
            GameTooltip:SetTradeSkillItem(self.recIndex)
        else
            local link = GetTradeSkillItemLink and GetTradeSkillItemLink(self.recIndex)
            if link then GameTooltip:SetHyperlink(link) end
        end
        GameTooltip:Show()
    end)
    fila:SetScript("OnLeave", function()
        GameTooltip:Hide()
    end)
    return fila
end

function FN.CrearCabecera()
    local h = CreateFrame("Button", nil, S.listaHija)
    h:SetSize(S.LIST_W, 36)
    h:RegisterForClicks("AnyUp")
    FN.ConectarFrente(h)
    SCROLL.listaCtrl:Conectar(h)

    h.bg = h:CreateTexture(nil, "BACKGROUND")
    h.bg:SetAllPoints()
    h.bg:SetTexture("Interface\\Buttons\\WHITE8X8")
    h.bg:SetVertexColor(0.12, 0.085, 0.055, 0.96)

    h.linea = h:CreateTexture(nil, "ARTWORK")
    h.linea:SetTexture("Interface\\Buttons\\WHITE8X8")
    h.linea:SetVertexColor(0.55, 0.42, 0.20, 0.65)
    h.linea:SetPoint("TOPLEFT", 0, 0)
    h.linea:SetPoint("TOPRIGHT", 0, 0)
    h.linea:SetHeight(1)

    h.lineaInf = h:CreateTexture(nil, "ARTWORK")
    h.lineaInf:SetTexture("Interface\\Buttons\\WHITE8X8")
    h.lineaInf:SetVertexColor(0.45, 0.35, 0.18, 0.45)
    h.lineaInf:SetPoint("BOTTOMLEFT", 0, 0)
    h.lineaInf:SetPoint("BOTTOMRIGHT", 0, 0)
    h.lineaInf:SetHeight(1)

    h.simbolo = h:CreateTexture(nil, "ARTWORK")
    h.simbolo:SetSize(16, 16)
    h.simbolo:SetPoint("LEFT", 8, 0)
    h.simbolo:SetTexture("Interface\\Buttons\\UI-MinusButton-Up")

    h.texto = FN.Texto(h, 14, S.ORO)
    h.texto:SetPoint("LEFT", 30, 0)

    h.conteo = FN.Texto(h, 11, S.TEXTO_SUAVE)
    h.conteo:SetPoint("RIGHT", -10, 0)

    h:SetScript("OnClick", function(self)
        FN.TraerAlFrente()
        if SCROLL.listaCtrl:FueArrastre() then return end
        if self.catNombre then
            S.colapsadas[self.catNombre] = not S.colapsadas[self.catNombre]
            S.todoExpandido = nil
            FN.Actualizar()
        end
    end)
    return h
end

do
    local panelDer = S.panelDer
    S.detIcono = FN.Icono(panelDer, 54)
    S.detIcono:SetPoint("TOPLEFT", 14, -14)

    S.detNombre = FN.Texto(panelDer, 20, S.ORO_CLARO)
    S.detNombre:SetPoint("TOPLEFT", 80, -16)
    S.detNombre:SetWidth(S.RIGHT_W - 96)
    S.detNombre:SetJustifyH("LEFT")

    S.detSub = FN.Texto(panelDer, 11, S.TEXTO_SUAVE)
    S.detSub:SetPoint("TOPLEFT", 80, -44)
    S.detSub:SetWidth(S.RIGHT_W - 96)
    S.detSub:SetJustifyH("LEFT")

    S.detLinea = panelDer:CreateTexture(nil, "ARTWORK")
    S.detLinea:SetTexture("Interface\\Buttons\\WHITE8X8")
    S.detLinea:SetVertexColor(0.55, 0.42, 0.20, 0.75)
    S.detLinea:SetPoint("TOPLEFT", 14, -76)
    S.detLinea:SetPoint("TOPRIGHT", -14, -76)
    S.detLinea:SetHeight(1)

    local detScroll = CreateFrame("ScrollFrame", nil, panelDer)
    S.detScroll = detScroll
    detScroll:SetPoint("TOPLEFT", 10, -82)
    detScroll:SetPoint("BOTTOMRIGHT", -10, 8)
    detScroll:EnableMouse(true)
    detScroll:EnableMouseWheel(true)
    FN.ConectarFrente(detScroll)

    local detHija = CreateFrame("Frame", nil, detScroll)
    S.detHija = detHija
    detHija:SetWidth(S.RIGHT_W - 20)
    detHija:SetHeight(298)
    detHija:EnableMouse(true)
    detScroll:SetScrollChild(detHija)
    FN.ConectarFrente(detHija)

    SCROLL.detCtrl = SCROLL.Crear(detScroll, nil, { umbral = 8 })
    detScroll:SetScript("OnMouseWheel", function(_, delta)
        SCROLL.detCtrl:Detener()
        SCROLL.detCtrl:SetValor(SCROLL.detCtrl:GetValor() - delta * 34)
    end)

    local detEstadoBox = CreateFrame("Frame", nil, detHija)
    S.detEstadoBox = detEstadoBox
    detEstadoBox:SetPoint("TOPLEFT", 4, -2)
    detEstadoBox:SetSize(S.RIGHT_W - 28, 24)
    detEstadoBox:SetBackdrop({ bgFile = "Interface\\Buttons\\WHITE8X8" })
    detEstadoBox:SetBackdropColor(0.18, 0.05, 0.04, 0.85)
    detEstadoBox.borde = FN.BordeFino(detEstadoBox, 0.75, 0.25, 0.20, 0.85)
    detEstadoBox:Hide()

    S.detEstado = FN.Texto(detEstadoBox, 11, S.ROJO)
    S.detEstado:SetPoint("LEFT", 8, 0)
    S.detEstado:SetPoint("RIGHT", -8, 0)
    S.detEstado:SetJustifyH("LEFT")

    S.compTitulo = FN.Texto(detHija, 14, S.ORO)
    S.compTitulo:SetPoint("TOPLEFT", 4, -4)
    S.compTitulo:SetText("Componentes:")

    S.hogueraDesc = FN.Texto(detHija, 12, S.TEXTO)
    S.hogueraDesc:SetPoint("TOPLEFT", 4, -26)
    S.hogueraDesc:SetWidth(S.RIGHT_W - 32)
    S.hogueraDesc:SetJustifyH("LEFT")
    S.hogueraDesc:SetText("No requiere componentes. Crea una hoguera básica en el suelo que permite cocinar recetas en cualquier lugar.")
    S.hogueraDesc:Hide()

    S.toolTitulo = FN.Texto(detHija, 14, S.ORO)
    S.toolTitulo:SetText("Herramientas:")
    S.toolTitulo:Hide()

    S.resTitulo = FN.Texto(detHija, 14, S.ORO)
    S.resTitulo:SetPoint("TOPLEFT", 4, -234)
    S.resTitulo:SetText("Resultado:")
    S.resTitulo:Hide()

    PROBADOR.btnProbar = FN.Boton(detHija, "Probar", 84, 24, true)
    SetOutlineFont(PROBADOR.btnProbar.text, 11)
    PROBADOR.btnProbar:Hide()
    PROBADOR.btnProbar:SetScript("OnClick", function()
        FN.TraerAlFrente()
        if S.seleccion then
            PROBADOR.ProbarReceta(S.seleccion)
        end
    end)

    S.detSin = FN.Texto(panelDer, 14, S.TEXTO_SUAVE)
    S.detSin:SetPoint("CENTER", panelDer, "CENTER", 0, 0)
    S.detSin:SetText("Selecciona una receta")
    S.detSin:Hide()

    local filaResultado = CreateFrame("Button", nil, detHija)
    S.filaResultado = filaResultado
    filaResultado:SetSize(S.RIGHT_W - 28, 46)
    filaResultado:RegisterForClicks("AnyUp")
    FN.ConectarFrente(filaResultado)
    SCROLL.detCtrl:Conectar(filaResultado)

    filaResultado.bg = filaResultado:CreateTexture(nil, "BACKGROUND")
    filaResultado.bg:SetAllPoints()
    filaResultado.bg:SetTexture("Interface\\Buttons\\WHITE8X8")
    filaResultado.bg:SetVertexColor(0.08, 0.06, 0.04, 0.85)
    FN.BordeFino(filaResultado, 0.48, 0.38, 0.18, 0.75)

    filaResultado.icono = FN.Icono(filaResultado, 38)
    filaResultado.icono:SetPoint("LEFT", 4, 0)

    filaResultado.nombre = FN.Texto(filaResultado, 14, S.ORO_CLARO)
    filaResultado.nombre:SetPoint("LEFT", filaResultado.icono, "RIGHT", 8, 0)
    filaResultado.nombre:SetWidth(S.RIGHT_W - 125)
    filaResultado.nombre:SetJustifyH("LEFT")

    filaResultado.cantidad = FN.Texto(filaResultado, 13, S.TEXTO)
    filaResultado.cantidad:SetPoint("RIGHT", filaResultado, "RIGHT", -10, 0)

    filaResultado:SetScript("OnClick", function()
        FN.TraerAlFrente()
        if SCROLL.detCtrl:FueArrastre() then return end
        if not S.seleccion then return end
        if S.seleccion == HOGUERA.INDEX then
            HOGUERA.NotificarEstado()
            return
        end
        if IsShiftKeyDown and IsShiftKeyDown() and ChatEdit_InsertLink then
            local link = GetTradeSkillItemLink and GetTradeSkillItemLink(S.seleccion)
            if link and ChatEdit_InsertLink(link) then
                return
            end
        end
        local _, _, _, equip = FN.InfoItem(S.seleccion)
        if equip and S.EQUIP_PROBABLE[equip] then
            PROBADOR.ProbarReceta(S.seleccion)
        end
    end)
    filaResultado:SetScript("OnEnter", function()
        if SCROLL.detCtrl.arrastrando or not S.seleccion then return end
        GameTooltip:SetOwner(panelDer, "ANCHOR_TOPLEFT", 0, 6)
        if S.seleccion == HOGUERA.INDEX then
            local nombre, spellIdx = HOGUERA.ObtenerInfo()
            if spellIdx and GameTooltip.SetSpell and BOOKTYPE_SPELL then
                GameTooltip:SetSpell(spellIdx, BOOKTYPE_SPELL)
            else
                GameTooltip:SetText(nombre, 1, 0.82, 0.3)
            end
            GameTooltip:AddLine("Toca para invocar la hoguera", 0.45, 0.90, 0.45)
            GameTooltip:Show()
            return
        end
        if GameTooltip.SetTradeSkillItem then
            GameTooltip:SetTradeSkillItem(S.seleccion)
        else
            local link = GetTradeSkillItemLink and GetTradeSkillItemLink(S.seleccion)
            if link then
                GameTooltip:SetHyperlink(link)
            else
                GameTooltip:SetText(filaResultado.nombre:GetText() or "")
            end
        end
        local _, _, _, equip = FN.InfoItem(S.seleccion)
        if equip and S.EQUIP_PROBABLE[equip] then
            GameTooltip:AddLine("Toca para probar cómo queda en tu personaje", 0.45, 0.90, 0.45)
        end
        GameTooltip:Show()
    end)
    filaResultado:SetScript("OnLeave", function()
        GameTooltip:Hide()
    end)

    HOGUERA.secBtnRes = HOGUERA.CrearBotonSeguro("CapriRecetasHogueraResSecBtn", filaResultado)
    SCROLL.detCtrl:Conectar(HOGUERA.secBtnRes)
    HOGUERA.secBtnRes:Hide()

    detEstadoBox:SetScript("OnUpdate", function(_, dt)
        if not UI_AUX.cdExpira then return end
        UI_AUX.cdTick = (UI_AUX.cdTick or 0) + (dt or 0)
        if UI_AUX.cdTick < 0.25 then return end
        UI_AUX.cdTick = 0
        local resta = UI_AUX.cdExpira - GetTime()
        if resta <= 0 then
            UI_AUX.cdExpira = nil
            FN.ActualizarDetalle()
            FN.ActualizarBotones()
        else
            S.detEstado:SetText("Enfriamiento: " .. UI_AUX.FormatearTiempo(resta))
        end
    end)
end

function FN.CrearFilaComponente()
    local f = CreateFrame("Button", nil, S.detHija)
    f:SetSize(S.RIGHT_W - 28, 32)
    f:RegisterForClicks("AnyUp")
    FN.ConectarFrente(f)
    SCROLL.detCtrl:Conectar(f)

    f.bg = f:CreateTexture(nil, "BACKGROUND")
    f.bg:SetAllPoints()
    f.bg:SetTexture("Interface\\Buttons\\WHITE8X8")
    f.bg:SetVertexColor(0.06, 0.045, 0.032, 0.65)

    f.icono = FN.Icono(f, 28)
    f.icono:SetPoint("LEFT", 2, 0)

    f.nombre = FN.Texto(f, 13, S.TEXTO)
    f.nombre:SetPoint("LEFT", f.icono, "RIGHT", 8, 0)
    f.nombre:SetWidth(S.RIGHT_W - 165)
    f.nombre:SetJustifyH("LEFT")

    f.tagReceta = FN.Texto(f, 10, S.VERDE)
    f.tagReceta:SetPoint("RIGHT", f, "RIGHT", -56, 0)
    f.tagReceta:SetText("[Receta]")
    f.tagReceta:Hide()

    f.req = FN.Texto(f, 12, S.TEXTO)
    f.req:SetPoint("RIGHT", f, "RIGHT", -6, 0)

    f.hl = f:CreateTexture(nil, "HIGHLIGHT")
    f.hl:SetAllPoints()
    f.hl:SetTexture("Interface\\Buttons\\WHITE8X8")
    f.hl:SetVertexColor(1, 0.85, 0.45, 0.10)

    f:SetScript("OnClick", function(self)
        FN.TraerAlFrente()
        if SCROLL.detCtrl:FueArrastre() then return end
        if not self.reagentIndex or not S.seleccion or S.seleccion == HOGUERA.INDEX then return end
        if IsShiftKeyDown and IsShiftKeyDown() and ChatEdit_InsertLink then
            local link = GetTradeSkillReagentItemLink and GetTradeSkillReagentItemLink(S.seleccion, self.reagentIndex)
            if link and ChatEdit_InsertLink(link) then
                return
            end
        end
        if self.subRecIndex then
            FN.Seleccionar(self.subRecIndex)
        end
    end)

    f:SetScript("OnEnter", function(self)
        if SCROLL.detCtrl.arrastrando or not self.reagentIndex or not S.seleccion or S.seleccion == HOGUERA.INDEX then return end
        GameTooltip:SetOwner(S.panelDer, "ANCHOR_TOPLEFT", 0, 6)
        if GameTooltip.SetTradeSkillItem then
            GameTooltip:SetTradeSkillItem(S.seleccion, self.reagentIndex)
        else
            local link = GetTradeSkillReagentItemLink and GetTradeSkillReagentItemLink(S.seleccion, self.reagentIndex)
            if link then
                GameTooltip:SetHyperlink(link)
            else
                GameTooltip:SetText(self.nombre:GetText() or "")
            end
        end
        if self.subRecIndex then
            GameTooltip:AddLine("Toca para ver la receta de este material", 0.45, 0.90, 0.45)
        end
        GameTooltip:Show()
    end)
    f:SetScript("OnLeave", function()
        GameTooltip:Hide()
    end)
    return f
end

function FN.CrearFilaHerramienta()
    local f = CreateFrame("Button", nil, S.detHija)
    f:SetSize(S.RIGHT_W - 28, 30)
    FN.ConectarFrente(f)
    SCROLL.detCtrl:Conectar(f)

    f.icono = FN.Icono(f, 26)
    f.icono:SetPoint("LEFT", 2, 0)

    f.nombre = FN.Texto(f, 13, S.TEXTO)
    f.nombre:SetPoint("LEFT", f.icono, "RIGHT", 8, 0)

    f:SetScript("OnEnter", function(self)
        if SCROLL.detCtrl.arrastrando then return end
        GameTooltip:SetOwner(S.panelDer, "ANCHOR_TOPLEFT", 0, 6)
        GameTooltip:SetText(self.nombre:GetText() or "")
        GameTooltip:Show()
    end)
    f:SetScript("OnLeave", function()
        GameTooltip:Hide()
    end)
    return f
end
