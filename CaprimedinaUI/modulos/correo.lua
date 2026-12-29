local _G = _G or getfenv(0)
local unpack = _G.unpack or _G.table.unpack
local C = _G.CapriUI

local M = C.BAG_MEDIA
local T = C.media
local CrearBorde9 = C.CrearBorde9
local ColocarBorde9 = C.ColocarBorde9
local StyleLeatherButton = C.StyleLeatherButton
local SetOutlineFont = C.SetOutlineFont

local W, H         = 880, 560
local TOP_H        = 66
local PAD          = 22
local LEFT_W       = 446
local RIGHT_W      = 374
local BODY_Y       = 112
local BODY_H       = 376
local ROW_H        = 52
local SCROLL_W     = 22
local SCROLL_BTN_H = 24
local EDGE_PX      = 2
local LIST_W       = LEFT_W - (10 + 6 + SCROLL_W + 8)
local DET_SCROLL_W = RIGHT_W - (14 + 6 + SCROLL_W + 8)
local LIST_TOP     = 100
local LIST_H       = BODY_H - LIST_TOP - 8
local MAX_ATTACH   = 12

local ICONO_CARTA   = "Interface\\Icons\\INV_Letter_15"
local ICONO_MONEDA  = "Interface\\Icons\\INV_Misc_Coin_01"
local ICONO_MONEDAS = "Interface\\Icons\\INV_Misc_Coin_02"

local ORO         = { 0.86, 0.70, 0.36 }
local ORO_CLARO   = { 1.00, 0.90, 0.65 }
local TEXTO       = { 0.94, 0.90, 0.82 }
local TEXTO_SUAVE = { 0.70, 0.64, 0.54 }
local ROJO        = { 0.95, 0.38, 0.30 }
local VERDE       = { 0.45, 0.90, 0.45 }
local AZUL_GM     = { 0.25, 0.75, 1.00 }
local BLANCO      = { 1.00, 1.00, 1.00 }

local UI = {}
local ST = {
    tab = "INBOX",
    filtro = "ALL",
    sel = nil,
    busqueda = "",
    resetScroll = false,
    cerrando = false,
    habilitado = true,
    modoDinero = "SEND",
    codPendienteIdx = nil,
    recogiendoTodo = false,
    recogerTimer = 0,
    recogidosCont = 0,
    recogidoOroTotal = 0,
    recogidoObjTotal = 0,
    pickerAbierto = false,
    pendienteActualizar = false,
    timerActualizar = 0,
    enviando = false,
    enviandoTimer = 0,
}

local Actualizar, ConstruirInbox, ActualizarDetalle, ActualizarEnviar, ActualizarBotones

local function Sonido(id)
    if PlaySound and id then
        pcall(PlaySound, id)
    end
end

local function TraerAlFrente()
    local frame = UI.frame
    if not frame or not frame:IsShown() then return end
    if C and type(C.AlFrente) == "function" then
        C.AlFrente(frame)
    else
        frame:SetFrameStrata("FULLSCREEN")
        if frame.Raise then pcall(frame.Raise, frame) end
    end
end

local function ConectarFrente(f)
    if not f or f._capriCorreoFrente or not f.HookScript then return end
    f._capriCorreoFrente = true
    pcall(f.HookScript, f, "OnMouseDown", TraerAlFrente)
end

local function AplicarMarco(f, br, bg, bb, ba, fr, fg, fb, fa)
    if not f or not f.SetBackdrop then return end
    f:SetBackdrop({
        bgFile = "Interface\\Buttons\\WHITE8X8",
        edgeFile = "Interface\\Buttons\\WHITE8X8",
        tile = false,
        edgeSize = EDGE_PX,
        insets = { left = EDGE_PX, right = EDGE_PX, top = EDGE_PX, bottom = EDGE_PX },
    })
    f:SetBackdropColor(fr or 0.055, fg or 0.054, fb or 0.054, fa or 1)
    f._marcoColor = { br or 0.40, bg or 0.39, bb or 0.38, ba or 1 }
    f:SetBackdropBorderColor(unpack(f._marcoColor))
end

local function ColorearMarco(f, r, g, b, a)
    if not f then return end
    f._marcoColor = { r, g, b, a or 0.98 }
    if f.SetBackdropBorderColor then
        f:SetBackdropBorderColor(r, g, b, a or 0.98)
    end
end

local function Texto(parent, tam, color, unaLinea)
    local fs = parent:CreateFontString(nil, "OVERLAY")
    SetOutlineFont(fs, tam)
    fs:SetTextColor(unpack(color or TEXTO))
    if unaLinea then
        if fs.SetWordWrap then fs:SetWordWrap(false) end
        fs:SetHeight(tam + 4)
    end
    return fs
end

local function CrearScrollTactil(parent, scrollFrame, scrollChild, stepWheel)
    local DRAG_THRESHOLD = 8
    local ctrl = {
        activo = false,
        arrastrando = false,
        ignorarClick = false,
        ignorarTimer = 0,
        startY = 0,
        lastY = 0,
        velocidad = 0,
        viewH = scrollFrame:GetHeight() or 200,
    }

    scrollFrame:EnableMouse(true)
    scrollFrame:EnableMouseWheel(true)
    ConectarFrente(scrollFrame)
    ConectarFrente(scrollChild)

    local function CursorYLocal()
        local _, cy = GetCursorPosition()
        local escala = (scrollFrame and scrollFrame:GetEffectiveScale()) or 1
        if escala <= 0 then escala = 1 end
        return cy / escala
    end

    local function CrearBotonFlecha(arriba)
        local b = CreateFrame("Button", nil, parent)
        b:SetSize(SCROLL_W, SCROLL_BTN_H)
        b:RegisterForClicks("AnyUp")
        if arriba then
            b:SetPoint("TOPLEFT", scrollFrame, "TOPRIGHT", 6, 0)
        else
            b:SetPoint("BOTTOMLEFT", scrollFrame, "BOTTOMRIGHT", 6, 0)
        end

        AplicarMarco(b, 0.78, 0.64, 0.30, 1, 0.16, 0.16, 0.17, 1)

        local brillo = b:CreateTexture(nil, "BORDER")
        brillo:SetTexture("Interface\\Buttons\\WHITE8X8")
        brillo:SetPoint("TOPLEFT", EDGE_PX, -EDGE_PX)
        brillo:SetPoint("TOPRIGHT", -EDGE_PX, -EDGE_PX)
        brillo:SetHeight(5)
        brillo:SetVertexColor(0.85, 0.80, 0.70, 0.18)

        local icono = b:CreateTexture(nil, "ARTWORK")
        icono:SetSize(16, 16)
        icono:SetPoint("CENTER", 0, 0)
        icono:SetTexture(arriba and "Interface\\Buttons\\UI-ScrollBar-ScrollUpButton-Up"
            or "Interface\\Buttons\\UI-ScrollBar-ScrollDownButton-Down")
        icono:SetTexCoord(0.20, 0.80, 0.22, 0.78)
        icono:SetVertexColor(1.0, 0.88, 0.50, 1)

        local hl = b:CreateTexture(nil, "HIGHLIGHT")
        hl:SetPoint("TOPLEFT", EDGE_PX, -EDGE_PX)
        hl:SetPoint("BOTTOMRIGHT", -EDGE_PX, EDGE_PX)
        hl:SetTexture("Interface\\Buttons\\WHITE8X8")
        hl:SetVertexColor(1.0, 0.86, 0.50, 0.18)

        b:SetScript("OnMouseDown", function(self)
            TraerAlFrente()
            self:SetBackdropColor(0.24, 0.23, 0.21, 1)
            icono:SetPoint("CENTER", 0, -1)
        end)
        b:SetScript("OnMouseUp", function(self)
            self:SetBackdropColor(0.16, 0.16, 0.17, 1)
            icono:SetPoint("CENTER", 0, 0)
        end)
        b:SetScript("OnClick", function()
            TraerAlFrente()
            ctrl:DetenerInercia()
            local delta = math.max(ROW_H, (ctrl.viewH or 200) * 0.75)
            local cur = ctrl.slider:GetValue() or 0
            local _, maxVal = ctrl.slider:GetMinMaxValues()
            maxVal = maxVal or 0
            if arriba then
                ctrl.slider:SetValue(math.max(0, cur - delta))
            else
                ctrl.slider:SetValue(math.min(maxVal, cur + delta))
            end
        end)

        ConectarFrente(b)
        b:Hide()
        return b
    end

    ctrl.btnSubir = CrearBotonFlecha(true)
    ctrl.btnBajar = CrearBotonFlecha(false)

    local slider = CreateFrame("Slider", nil, parent)
    slider:SetOrientation("VERTICAL")
    slider:SetPoint("TOP", ctrl.btnSubir, "BOTTOM", 0, -3)
    slider:SetPoint("BOTTOM", ctrl.btnBajar, "TOP", 0, 3)
    slider:SetWidth(SCROLL_W)
    slider:SetMinMaxValues(0, 0)
    slider:SetValueStep(1)
    slider:SetValue(0)
    slider:EnableMouse(true)
    AplicarMarco(slider, 0.42, 0.41, 0.40, 1, 0.05, 0.05, 0.05, 1)
    ctrl.slider = slider

    local thumb = slider:CreateTexture(nil, "OVERLAY")
    thumb:SetTexture("Interface\\Buttons\\WHITE8X8")
    thumb:SetVertexColor(0.82, 0.68, 0.32, 0.96)
    thumb:SetSize(SCROLL_W - 6, 38)
    slider:SetThumbTexture(thumb)
    ctrl.thumb = thumb

    function ctrl:ObtenerMaxScroll()
        local _, maxVal = self.slider:GetMinMaxValues()
        return maxVal or 0
    end

    function ctrl:DetenerInercia()
        self.velocidad = 0
    end

    function ctrl:Resetear()
        self.activo = false
        self.arrastrando = false
        self.ignorarClick = false
        self.ignorarTimer = 0
        self.velocidad = 0
    end

    function ctrl:DebeIgnorarClick()
        if self.arrastrando or self.ignorarClick then
            self.ignorarClick = false
            self.ignorarTimer = 0
            return true
        end
        return false
    end

    function ctrl:ActualizarBotones(valor)
        if not self.slider:IsShown() then return end
        local maxScroll = self:ObtenerMaxScroll()
        valor = valor or self.slider:GetValue() or 0
        if valor > 0.5 then
            self.btnSubir:SetAlpha(1)
            ColorearMarco(self.btnSubir, 0.90, 0.72, 0.36, 1)
        else
            self.btnSubir:SetAlpha(0.42)
            ColorearMarco(self.btnSubir, 0.50, 0.38, 0.18, 0.85)
        end
        if valor < (maxScroll - 0.5) then
            self.btnBajar:SetAlpha(1)
            ColorearMarco(self.btnBajar, 0.90, 0.72, 0.36, 1)
        else
            self.btnBajar:SetAlpha(0.42)
            ColorearMarco(self.btnBajar, 0.50, 0.38, 0.18, 0.85)
        end
    end

    function ctrl:Iniciar()
        self:DetenerInercia()
        if self:ObtenerMaxScroll() <= 0 then
            self.activo = false
            self.arrastrando = false
            self.ignorarClick = false
            self.ignorarTimer = 0
            return
        end
        local cy = CursorYLocal()
        self.activo = true
        self.arrastrando = false
        self.ignorarClick = false
        self.ignorarTimer = 0
        self.startY = cy
        self.lastY = cy
    end

    function ctrl:Finalizar()
        if not self.activo then return end
        self.activo = false
        if self.arrastrando then
            self.arrastrando = false
            self.ignorarClick = true
            self.ignorarTimer = 0.08
            if math.abs(self.velocidad) < 40 then
                self.velocidad = 0
            elseif self.velocidad > 2400 then
                self.velocidad = 2400
            elseif self.velocidad < -2400 then
                self.velocidad = -2400
            end
        else
            self.velocidad = 0
        end
    end

    function ctrl:ConectarElemento(btn)
        if not btn or btn._capriTouchConectado or not btn.HookScript then return end
        btn._capriTouchConectado = true
        btn:HookScript("OnMouseDown", function(_, b)
            if b == "LeftButton" then
                self:Iniciar()
            end
        end)
        btn:HookScript("OnMouseUp", function(_, b)
            if b == "LeftButton" then
                self:Finalizar()
            end
        end)
    end

    function ctrl:ActualizarLayout(totalH, viewH, reset)
        self.viewH = viewH or scrollFrame:GetHeight() or 200
        scrollChild:SetHeight(math.max(1, totalH))
        local maxScroll = math.max(0, totalH - self.viewH)
        self.slider:SetMinMaxValues(0, maxScroll)

        if maxScroll > 0 then
            local altoPista = math.max(36, self.viewH - (SCROLL_BTN_H * 2) - 6)
            local ratio = math.min(1, self.viewH / math.max(1, totalH))
            local altoThumb = math.max(32, math.floor(altoPista * ratio))
            self.thumb:SetSize(SCROLL_W - 6, altoThumb)
            self.slider:Show()
            self.btnSubir:Show()
            self.btnBajar:Show()
        else
            self:Resetear()
            self.slider:Hide()
            self.btnSubir:Hide()
            self.btnBajar:Hide()
        end

        if reset then
            self:Resetear()
            self.slider:SetValue(0)
            scrollFrame:SetVerticalScroll(0)
        elseif (self.slider:GetValue() or 0) > maxScroll then
            self:DetenerInercia()
            self.slider:SetValue(maxScroll)
        end

        self:ActualizarBotones(self.slider:GetValue() or 0)
    end

    slider:SetScript("OnMouseDown", function()
        TraerAlFrente()
        ctrl:DetenerInercia()
        thumb:SetVertexColor(1.0, 0.86, 0.46, 1)
    end)
    slider:SetScript("OnMouseUp", function()
        thumb:SetVertexColor(0.84, 0.66, 0.30, 0.96)
    end)
    slider:SetScript("OnEnter", function()
        thumb:SetVertexColor(0.96, 0.78, 0.38, 1)
    end)
    slider:SetScript("OnLeave", function()
        if not IsMouseButtonDown("LeftButton") then
            thumb:SetVertexColor(0.84, 0.66, 0.30, 0.96)
        end
    end)
    slider:SetScript("OnValueChanged", function(_, valor)
        scrollFrame:SetVerticalScroll(valor)
        ctrl:ActualizarBotones(valor)
    end)

    scrollFrame:SetScript("OnMouseWheel", function(_, delta)
        if not slider:IsShown() then return end
        ctrl:DetenerInercia()
        local cur = slider:GetValue() or 0
        local maxScroll = ctrl:ObtenerMaxScroll()
        slider:SetValue(math.max(0, math.min(maxScroll, cur - delta * (stepWheel or ROW_H))))
    end)

    scrollFrame:SetScript("OnMouseDown", function(_, b)
        TraerAlFrente()
        if b == "LeftButton" then
            ctrl:Iniciar()
        end
    end)

    scrollFrame:SetScript("OnMouseUp", function(_, b)
        if b == "LeftButton" then
            ctrl:Finalizar()
        end
    end)

    scrollFrame:SetScript("OnUpdate", function(_, elapsed)
        elapsed = elapsed or 0
        if elapsed <= 0 then return end
        if elapsed > 0.05 then elapsed = 0.05 end

        if ctrl.ignorarClick and not ctrl.activo then
            ctrl.ignorarTimer = ctrl.ignorarTimer - elapsed
            if ctrl.ignorarTimer <= 0 then
                ctrl.ignorarClick = false
                ctrl.ignorarTimer = 0
            end
        end

        local maxScroll = ctrl:ObtenerMaxScroll()
        if maxScroll <= 0 then
            ctrl.activo = false
            ctrl.arrastrando = false
            ctrl.velocidad = 0
            return
        end

        if ctrl.activo then
            if not IsMouseButtonDown("LeftButton") then
                ctrl:Finalizar()
                return
            end

            local cy = CursorYLocal()
            if not ctrl.arrastrando then
                if math.abs(cy - ctrl.startY) >= DRAG_THRESHOLD then
                    ctrl.arrastrando = true
                    ctrl.ignorarClick = true
                    ctrl.lastY = cy
                    if GameTooltip then GameTooltip:Hide() end
                end
            end

            if ctrl.arrastrando then
                local dy = cy - ctrl.lastY
                ctrl.lastY = cy
                if dy ~= 0 then
                    local actual = slider:GetValue() or 0
                    local nuevo = math.max(0, math.min(maxScroll, actual + dy))
                    slider:SetValue(nuevo)
                    local velInst = dy / elapsed
                    ctrl.velocidad = ctrl.velocidad * 0.45 + velInst * 0.55
                else
                    ctrl.velocidad = ctrl.velocidad * 0.65
                end
            end
        elseif math.abs(ctrl.velocidad) > 5 then
            local actual = slider:GetValue() or 0
            local nuevo = actual + ctrl.velocidad * elapsed
            if nuevo <= 0 then
                slider:SetValue(0)
                ctrl.velocidad = 0
            elseif nuevo >= maxScroll then
                slider:SetValue(maxScroll)
                ctrl.velocidad = 0
            else
                slider:SetValue(nuevo)
                local decaimiento = math.exp and math.exp(-6.5 * elapsed) or math.max(0, 1 - 6.5 * elapsed)
                ctrl.velocidad = ctrl.velocidad * decaimiento
            end
        else
            ctrl.velocidad = 0
        end
    end)

    return ctrl
end

local function Icono(parent, tam)
    local f = CreateFrame("Frame", nil, parent)
    f:SetSize(tam, tam)
    AplicarMarco(f, 0.62, 0.48, 0.24, 0.98, 0.05, 0.04, 0.03, 1)

    f.icon = f:CreateTexture(nil, "ARTWORK")
    f.icon:SetPoint("TOPLEFT", EDGE_PX, -EDGE_PX)
    f.icon:SetPoint("BOTTOMRIGHT", -EDGE_PX, EDGE_PX)
    f.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)

    f.marco = f:CreateTexture(nil, "OVERLAY")
    f.marco:SetTexture("Interface\\Buttons\\UI-Quickslot2")
    f.marco:SetPoint("CENTER", f, "CENTER", 0, 0)
    f.marco:SetSize(tam * 1.56, tam * 1.56)
    f.marco:SetVertexColor(0.85, 0.75, 0.55, 0.42)

    f.SetCalidad = function(self, rarity, usable)
        if usable == false then
            self.icon:SetVertexColor(1, 0.35, 0.35)
            ColorearMarco(self, 0.90, 0.28, 0.24, 1)
        else
            self.icon:SetVertexColor(1, 1, 1)
            if rarity and rarity >= 2 and GetItemQualityColor then
                local r, g, b = GetItemQualityColor(rarity)
                ColorearMarco(self, r, g, b, 1)
            else
                ColorearMarco(self, 0.62, 0.48, 0.24, 0.98)
            end
        end
    end
    return f
end

local function Boton(parent, texto, w, h, primario)
    local b = C.CreateStyledButton(parent, texto, w, h, primario)
    if C.StyleWotLKButton then
        C.StyleWotLKButton(b, primario)
    else
        StyleLeatherButton(b)
    end
    SetOutlineFont(b.text, 13)
    b:RegisterForClicks("AnyUp")
    if b._capriBordeBoton then
        for _, t in ipairs(b._capriBordeBoton) do
            t:Hide()
        end
    end

    local br = primario and 0.86 or 0.48
    local bg = primario and 0.70 or 0.47
    local bb = primario and 0.32 or 0.46
    local fR = primario and 0.46 or 0.15
    local fG = primario and 0.07 or 0.15
    local fB = primario and 0.07 or 0.16

    AplicarMarco(b, br, bg, bb, 1, fR, fG, fB, 1)

    if b.HookScript then
        b:HookScript("OnEnter", function(self)
            local c = self._marcoColor
            if c and self.SetBackdropBorderColor then
                self:SetBackdropBorderColor(math.min(1, c[1] + 0.14), math.min(1, c[2] + 0.14), math.min(1, c[3] + 0.10), 1)
            end
        end)
        b:HookScript("OnLeave", function(self)
            local c = self._marcoColor
            if c and self.SetBackdropBorderColor then
                self:SetBackdropBorderColor(unpack(c))
            end
        end)
        b:HookScript("OnMouseUp", function(self)
            local c = self._marcoColor
            if c and self.SetBackdropBorderColor then
                self:SetBackdropBorderColor(unpack(c))
            end
        end)
    end

    ConectarFrente(b)
    return b
end

local function Panel(parent, x, y, w, h)
    local f = CreateFrame("Frame", nil, parent)
    f:SetPoint("TOPLEFT", x, -y)
    f:SetSize(w, h)
    AplicarMarco(f, 0.40, 0.39, 0.38, 1, 0.055, 0.054, 0.054, 1)
    f:EnableMouse(true)
    ConectarFrente(f)
    return f
end

local function Habilitar(b, activo)
    if not b then return end
    if activo then
        b:EnableMouse(true)
        b:SetAlpha(1)
    else
        b:EnableMouse(false)
        b:SetAlpha(0.42)
    end
end

local function FormatearDinero(cobre, compacto)
    cobre = tonumber(cobre) or 0
    if cobre <= 0 then
        return compacto and "0" or "0|TInterface\\MoneyFrame\\UI-CopperIcon:12:12:0:0|t"
    end
    local oro = math.floor(cobre / 10000)
    local plata = math.floor((cobre % 10000) / 100)
    local bron = cobre % 100
    local partes = {}
    if oro > 0 then
        partes[#partes + 1] = oro .. "|TInterface\\MoneyFrame\\UI-GoldIcon:12:12:0:0|t"
    end
    if plata > 0 then
        partes[#partes + 1] = plata .. "|TInterface\\MoneyFrame\\UI-SilverIcon:12:12:0:0|t"
    end
    if bron > 0 or #partes == 0 then
        partes[#partes + 1] = bron .. "|TInterface\\MoneyFrame\\UI-CopperIcon:12:12:0:0|t"
    end
    return table.concat(partes, " ")
end

local function FormatearDias(dias, detallado)
    dias = tonumber(dias) or 0
    if dias >= 1 then
        local d = math.floor(dias)
        if detallado then
            local h = math.floor((dias - d) * 24)
            if h > 0 then
                return string.format("%d d %d h", d, h)
            end
        end
        return string.format("%d d", d)
    end
    local totalMin = math.max(1, math.floor(dias * 24 * 60))
    if totalMin < 60 then
        return totalMin .. " min"
    end
    local horas = math.floor(totalMin / 60)
    if detallado then
        local mins = totalMin % 60
        if mins > 0 then
            return string.format("%d h %d min", horas, mins)
        end
    end
    return horas .. " h"
end

local function ColorearNombreObjeto(nombre, calidad)
    if not nombre or nombre == "" then return "Objeto" end
    if calidad and calidad >= 1 and GetItemQualityColor then
        local _, _, _, hex = GetItemQualityColor(calidad)
        if hex then
            return "|c" .. hex .. "[" .. nombre .. "]|r"
        end
    end
    return "[" .. nombre .. "]"
end

local function ObtenerResumenAdjuntos(mailIndex)
    local primerNombre, primerTex, primerQual, primerCanUse
    local totalStacks = 0
    local slotsOcupados = 0
    local lista = {}

    if GetInboxItem then
        for s = 1, MAX_ATTACH do
            local nom, tex, cnt, qual, canUse = GetInboxItem(mailIndex, s)
            if nom then
                cnt = cnt or 1
                slotsOcupados = slotsOcupados + 1
                totalStacks = totalStacks + cnt
                if not primerNombre then
                    primerNombre = nom
                    primerTex = tex
                    primerQual = qual
                    primerCanUse = canUse
                end
                lista[#lista + 1] = {
                    slot = s,
                    nombre = nom,
                    tex = tex,
                    count = cnt,
                    qual = qual,
                    canUse = canUse,
                }
            end
        end
    end

    return {
        primerNombre = primerNombre,
        primerTex = primerTex,
        primerQual = primerQual,
        primerCanUse = primerCanUse,
        totalStacks = totalStacks,
        slotsOcupados = slotsOcupados,
        lista = lista,
    }
end

local function ConstruirTextoFactura(invoiceType, itemName, playerName, bid, buyout, deposit, consignment, moneyDelay, etaHour, etaMin, count, money)
    if not invoiceType or invoiceType == "" then return nil end

    local nomObj = itemName and itemName ~= "" and itemName or "Objeto de subasta"
    if count and count > 1 then
        nomObj = nomObj .. " x" .. count
    end
    local otroJugador = (playerName and playerName ~= "") and playerName or "Desconocido"
    local importeBruto = (buyout and buyout > 0) and buyout or (bid or 0)
    local lineas = {}

    if invoiceType == "seller" then
        lineas[#lineas + 1] = "|cffffd266=== Venta en Casa de Subastas ===|r"
        lineas[#lineas + 1] = "Objeto vendido: |cffffffff" .. nomObj .. "|r"
        lineas[#lineas + 1] = "Comprador: |cffffffff" .. otroJugador .. "|r"
        if importeBruto > 0 then
            lineas[#lineas + 1] = "Precio de venta: " .. FormatearDinero(importeBruto)
        end
        if deposit and deposit > 0 then
            lineas[#lineas + 1] = "Depósito devuelto: |cff6ee06e+" .. FormatearDinero(deposit) .. "|r"
        end
        if consignment and consignment > 0 then
            lineas[#lineas + 1] = "Comisión de subasta: |cffff6e5a-" .. FormatearDinero(consignment) .. "|r"
        end
        local neto = (money and money > 0) and money or math.max(0, importeBruto + (deposit or 0) - (consignment or 0))
        if neto > 0 then
            lineas[#lineas + 1] = "Oro listo para recoger: |cffffe680" .. FormatearDinero(neto) .. "|r"
        end
    elseif invoiceType == "seller_temp_invoice" then
        lineas[#lineas + 1] = "|cffffb84d=== Venta en Subasta (Pago pendiente) ===|r"
        lineas[#lineas + 1] = "Objeto vendido: |cffffffff" .. nomObj .. "|r"
        lineas[#lineas + 1] = "Comprador: |cffffffff" .. otroJugador .. "|r"
        if importeBruto > 0 then
            lineas[#lineas + 1] = "Oro en camino: " .. FormatearDinero(importeBruto)
        end
        if etaHour and etaMin then
            lineas[#lineas + 1] = string.format("Llegada estimada: |cffffffff%02d:%02d|r", etaHour, etaMin)
        elseif moneyDelay and moneyDelay > 0 then
            lineas[#lineas + 1] = "Demora estimada: |cffffffff" .. moneyDelay .. " min|r"
        end
    elseif invoiceType == "buyer" then
        lineas[#lineas + 1] = "|cff7ac5ff=== Compra en Casa de Subastas ===|r"
        lineas[#lineas + 1] = "Objeto ganado: |cffffffff" .. nomObj .. "|r"
        lineas[#lineas + 1] = "Vendedor: |cffffffff" .. otroJugador .. "|r"
        if importeBruto > 0 then
            lineas[#lineas + 1] = "Importe pagado: " .. FormatearDinero(importeBruto)
        end
    else
        return nil
    end

    return table.concat(lineas, "\n")
end

local function CrearInput(parent, w, h, maxLetters, numeric)
    local box = CreateFrame("Frame", nil, parent)
    box:SetSize(w, h)
    AplicarMarco(box, 0.52, 0.40, 0.22, 0.96, 0.018, 0.014, 0.01, 0.96)
    box:EnableMouse(true)

    local eb = CreateFrame("EditBox", nil, box)
    eb:SetPoint("TOPLEFT", 8, -3)
    eb:SetPoint("BOTTOMRIGHT", -8, 3)
    eb:SetAutoFocus(false)
    eb:SetMaxLetters(maxLetters or 64)
    if numeric and eb.SetNumeric then eb:SetNumeric(true) end
    SetOutlineFont(eb, 13)
    eb:SetTextColor(unpack(TEXTO))
    eb:SetScript("OnEscapePressed", function(self) self:ClearFocus() end)
    eb:SetScript("OnEditFocusGained", function()
        TraerAlFrente()
        ColorearMarco(box, 0.95, 0.78, 0.42, 1)
    end)
    eb:SetScript("OnEditFocusLost", function()
        ColorearMarco(box, 0.52, 0.40, 0.22, 0.96)
    end)
    box:SetScript("OnMouseDown", function()
        TraerAlFrente()
        eb:SetFocus()
    end)
    ConectarFrente(box)
    ConectarFrente(eb)
    box.eb = eb
    return box, eb
end

local frame = CreateFrame("Frame", "CapriCorreoFrame", UIParent)
UI.frame = frame
frame:SetSize(W, H)
frame:SetPoint("CENTER", UIParent, "CENTER", 0, 0)
frame:SetFrameStrata("DIALOG")
frame:SetClampedToScreen(true)
frame:SetMovable(true)
frame:EnableMouse(true)
if C.StyleWotLKWindow then
    C.StyleWotLKWindow(frame)
end
frame:Hide()
tinsert(UISpecialFrames, "CapriCorreoFrame")
ConectarFrente(frame)

local banda = CreateFrame("Frame", nil, frame)
banda:SetPoint("TOPLEFT", 6, -6)
banda:SetPoint("TOPRIGHT", -6, -6)
banda:SetHeight(TOP_H - 4)
banda:SetFrameLevel(frame:GetFrameLevel() + 1)
if C.StyleWotLKHeader then
    C.StyleWotLKHeader(banda)
end
banda:EnableMouse(true)
banda:RegisterForDrag("LeftButton")
banda:SetScript("OnMouseDown", TraerAlFrente)
banda:SetScript("OnDragStart", function()
    TraerAlFrente()
    if _G.CapriUIState then
        _G.CapriUIState.dragging = true
        _G.CapriUIState.dragOwner = "correo"
    end
    frame:StartMoving()
end)
banda:SetScript("OnDragStop", function()
    frame:StopMovingOrSizing()
    if _G.CapriUIState and _G.CapriUIState.dragOwner == "correo" then
        _G.CapriUIState.dragging = false
        _G.CapriUIState.dragOwner = nil
    end
    if type(CaprimedinaUIDB) == "table" then
        local p, _, rp, x, y = frame:GetPoint(1)
        CaprimedinaUIDB.correoPos = { p = p, rp = rp, x = x, y = y }
    end
end)

UI.iconoTop = Icono(banda, 44)
UI.iconoTop:SetPoint("LEFT", banda, "LEFT", 14, 0)
UI.iconoTop.icon:SetTexture(ICONO_CARTA)

local glowTop = banda:CreateTexture(nil, "BACKGROUND")
glowTop:SetTexture(T .. "glow")
glowTop:SetPoint("CENTER", UI.iconoTop, "CENTER", 0, 0)
glowTop:SetSize(74, 74)
glowTop:SetVertexColor(0.88, 0.70, 0.30, 0.22)

UI.titulo = Texto(banda, 20, ORO_CLARO)
UI.titulo:SetPoint("TOPLEFT", UI.iconoTop, "TOPRIGHT", 12, -3)
UI.titulo:SetText("Buzón de Correo")

UI.subtitulo = Texto(banda, 12, TEXTO_SUAVE)
UI.subtitulo:SetPoint("TOPLEFT", UI.titulo, "BOTTOMLEFT", 0, -2)
UI.subtitulo:SetText("Sin mensajes")

UI.btnCerrar = Boton(banda, "X", 32, 32, true)
UI.btnCerrar:SetPoint("TOPRIGHT", -12, -15)
UI.btnCerrar:SetScript("OnClick", function() frame:Hide() end)

local moneyPill = CreateFrame("Frame", nil, banda)
moneyPill:SetPoint("RIGHT", UI.btnCerrar, "LEFT", -12, 0)
moneyPill:SetSize(236, 32)
AplicarMarco(moneyPill, 0.54, 0.48, 0.34, 1, 0.06, 0.06, 0.06, 1)

local moneyLbl = Texto(moneyPill, 11, ORO)
moneyLbl:SetPoint("LEFT", 12, 0)
moneyLbl:SetText("Tu oro")

UI.dineroTexto = Texto(moneyPill, 13, BLANCO)
UI.dineroTexto:SetPoint("RIGHT", -12, 0)
UI.dineroTexto:SetJustifyH("RIGHT")

UI.tabInbox = Boton(frame, "Bandeja de entrada", 210, 32, false)
UI.tabInbox:SetPoint("TOPLEFT", PAD, -(TOP_H + 8))
UI.tabSend = Boton(frame, "Enviar correo", 200, 32, false)
UI.tabSend:SetPoint("LEFT", UI.tabInbox, "RIGHT", 10, 0)

UI.inboxIzq = Panel(frame, PAD, BODY_Y, LEFT_W, BODY_H)
UI.inboxDer = Panel(frame, PAD + LEFT_W + 16, BODY_Y, RIGHT_W, BODY_H)

local searchBoxWrap, searchEB = CrearInput(UI.inboxIzq, 260, 30, 48, false)
searchBoxWrap:SetPoint("TOPLEFT", 12, -10)
UI.searchEB = searchEB
searchEB:SetPoint("RIGHT", -24, 3)

UI.searchPH = Texto(searchBoxWrap, 11, TEXTO_SUAVE)
UI.searchPH:SetPoint("LEFT", 8, 0)
UI.searchPH:SetText("Buscar remitente o asunto...")

UI.btnClearSearch = CreateFrame("Button", nil, searchBoxWrap)
UI.btnClearSearch:SetSize(20, 20)
UI.btnClearSearch:SetPoint("RIGHT", -4, 0)
local clearSearchTxt = Texto(UI.btnClearSearch, 11, TEXTO_SUAVE)
clearSearchTxt:SetPoint("CENTER", 0, 0)
clearSearchTxt:SetText("x")
UI.btnClearSearch:Hide()
UI.btnClearSearch:SetScript("OnClick", function()
    TraerAlFrente()
    searchEB:SetText("")
    searchEB:ClearFocus()
    ST.busqueda = ""
    ST.resetScroll = true
    Actualizar()
end)

searchEB:SetScript("OnTextChanged", function(self)
    local txt = self:GetText() or ""
    ST.busqueda = string.lower(txt)
    if txt ~= "" then
        UI.searchPH:Hide()
        UI.btnClearSearch:Show()
    else
        UI.searchPH:Show()
        UI.btnClearSearch:Hide()
    end
    ST.resetScroll = true
    ConstruirInbox()
    ActualizarDetalle()
    ActualizarBotones()
end)

UI.btnRecogerTodo = Boton(UI.inboxIzq, "Recoger todo", 154, 30, true)
UI.btnRecogerTodo:SetPoint("TOPRIGHT", -12, -10)
SetOutlineFont(UI.btnRecogerTodo.text, 12)

UI.btnFiltroTodos = Boton(UI.inboxIzq, "Todos", 88, 24, false)
UI.btnFiltroTodos:SetPoint("TOPLEFT", 12, -45)
SetOutlineFont(UI.btnFiltroTodos.text, 11)

UI.btnFiltroAdj = Boton(UI.inboxIzq, "Con oro / objetos", 146, 24, false)
UI.btnFiltroAdj:SetPoint("LEFT", UI.btnFiltroTodos, "RIGHT", 6, 0)
SetOutlineFont(UI.btnFiltroAdj.text, 11)

UI.btnFiltroNoLeido = Boton(UI.inboxIzq, "Sin leer", 98, 24, false)
UI.btnFiltroNoLeido:SetPoint("LEFT", UI.btnFiltroAdj, "RIGHT", 6, 0)
SetOutlineFont(UI.btnFiltroNoLeido.text, 11)

local function SetFiltroInbox(f)
    Sonido("igMainMenuOptionCheckBoxOn")
    ST.filtro = f
    ST.resetScroll = true
    Actualizar()
end

UI.btnFiltroTodos:SetScript("OnClick", function() TraerAlFrente(); SetFiltroInbox("ALL") end)
UI.btnFiltroAdj:SetScript("OnClick", function() TraerAlFrente(); SetFiltroInbox("ITEMS") end)
UI.btnFiltroNoLeido:SetScript("OnClick", function() TraerAlFrente(); SetFiltroInbox("UNREAD") end)

UI.resumenInboxBox = CreateFrame("Frame", nil, UI.inboxIzq)
UI.resumenInboxBox:SetPoint("TOPLEFT", 12, -73)
UI.resumenInboxBox:SetSize(LEFT_W - 24, 22)
AplicarMarco(UI.resumenInboxBox, 0.45, 0.36, 0.18, 0.85, 0.06, 0.05, 0.03, 0.90)

UI.resumenInboxTxt = Texto(UI.resumenInboxBox, 11, ORO_CLARO, true)
UI.resumenInboxTxt:SetPoint("LEFT", 8, 0)
UI.resumenInboxTxt:SetPoint("RIGHT", -8, 0)
UI.resumenInboxTxt:SetJustifyH("LEFT")
UI.resumenInboxTxt:SetText("Sin oro ni objetos pendientes por recoger")

UI.lista = CreateFrame("ScrollFrame", nil, UI.inboxIzq)
UI.lista:SetPoint("TOPLEFT", 10, -LIST_TOP)
UI.lista:SetSize(LIST_W, LIST_H)

UI.listaHija = CreateFrame("Frame", nil, UI.lista)
UI.listaHija:SetSize(LIST_W, 1)
UI.lista:SetScrollChild(UI.listaHija)

UI.listaScroll = CrearScrollTactil(UI.inboxIzq, UI.lista, UI.listaHija, ROW_H * 1.5)
UI.listaScroll:ActualizarLayout(1, LIST_H, true)

UI.listaVacia = Texto(UI.inboxIzq, 14, TEXTO_SUAVE)
UI.listaVacia:SetPoint("CENTER", UI.lista, "CENTER", 0, 0)
UI.listaVacia:SetText("El buzón está vacío")
UI.listaVacia:Hide()

local function PedirConfirmacionCOD(idx, cod)
    ST.codPendienteIdx = idx
    StaticPopup_Show("CAPRI_CORREO_COD", FormatearDinero(cod))
    for i = 1, 4 do
        local p = _G["StaticPopup" .. i]
        if p and p:IsShown() then
            pcall(p.SetFrameStrata, p, "FULLSCREEN_DIALOG")
            pcall(p.Raise, p)
        end
    end
end

local function RecogerCorreoDirecto(idx)
    if not idx then return end
    local _, _, _, _, money, cod, _, hasItem = GetInboxHeaderInfo(idx)
    if cod and cod > 0 then
        PedirConfirmacionCOD(idx, cod)
        return
    end
    if (money and money > 0) or (hasItem and hasItem > 0) then
        if money and money > 0 then
            Sonido("LOOTWINDOWCOINSOUND")
        else
            Sonido("igMainMenuOptionCheckBoxOn")
        end
        if AutoLootMailItem then
            AutoLootMailItem(idx)
        else
            if money and money > 0 and TakeInboxMoney then TakeInboxMoney(idx) end
            if hasItem and hasItem > 0 and TakeInboxItem then TakeInboxItem(idx, 1) end
        end
    end
end

UI.inboxFilas = {}
local function CrearFilaInbox()
    local fila = CreateFrame("Button", nil, UI.listaHija)
    fila:SetSize(LIST_W, ROW_H - 4)
    fila:RegisterForClicks("AnyUp")
    ConectarFrente(fila)
    UI.listaScroll:ConectarElemento(fila)

    AplicarMarco(fila, 0.38, 0.29, 0.16, 0.85, 0.07, 0.055, 0.04, 0.94)

    fila.icono = Icono(fila, 38)
    fila.icono:SetPoint("LEFT", 6, 0)

    fila.badge = Texto(fila.icono, 11, ORO_CLARO, true)
    fila.badge:SetPoint("BOTTOMRIGHT", -2, 2)

    fila.dias = Texto(fila, 11, TEXTO_SUAVE, true)
    fila.dias:SetPoint("TOPRIGHT", -8, -6)
    fila.dias:SetJustifyH("RIGHT")

    fila.remitente = Texto(fila, 13, ORO_CLARO, true)
    fila.remitente:SetPoint("TOPLEFT", fila.icono, "TOPRIGHT", 8, -1)
    fila.remitente:SetWidth(LIST_W - 110)
    fila.remitente:SetJustifyH("LEFT")

    fila.extra = Texto(fila, 11, VERDE, true)
    fila.extra:SetPoint("BOTTOMRIGHT", -8, 6)
    fila.extra:SetJustifyH("RIGHT")

    fila.asunto = Texto(fila, 11, TEXTO_SUAVE, true)
    fila.asunto:SetPoint("BOTTOMLEFT", fila.icono, "BOTTOMRIGHT", 8, 1)
    fila.asunto:SetWidth(LIST_W - 150)
    fila.asunto:SetJustifyH("LEFT")

    fila.hl = fila:CreateTexture(nil, "HIGHLIGHT")
    fila.hl:SetPoint("TOPLEFT", EDGE_PX, -EDGE_PX)
    fila.hl:SetPoint("BOTTOMRIGHT", -EDGE_PX, EDGE_PX)
    fila.hl:SetTexture("Interface\\Buttons\\WHITE8X8")
    fila.hl:SetVertexColor(1.0, 0.86, 0.50, 0.10)

    fila.Marcar = function(self, activo)
        if activo then
            ColorearMarco(self, 0.90, 0.74, 0.34, 1)
            self:SetBackdropColor(0.20, 0.16, 0.09, 1)
        else
            ColorearMarco(self, 0.36, 0.35, 0.34, 1)
            self:SetBackdropColor(0.065, 0.064, 0.064, 1)
        end
    end

    fila:SetScript("OnClick", function(self, btn)
        TraerAlFrente()
        if UI.listaScroll:DebeIgnorarClick() then return end
        if not self.mailIndex then return end

        if btn == "RightButton" then
            ST.sel = self.mailIndex
            for _, f in ipairs(UI.inboxFilas) do
                f:Marcar(f.mailIndex == ST.sel)
            end
            ActualizarDetalle()
            ActualizarBotones()
            RecogerCorreoDirecto(self.mailIndex)
            return
        end

        if ST.sel == self.mailIndex then
            local _, _, _, _, money, cod, _, hasItem = GetInboxHeaderInfo(self.mailIndex)
            if (not cod or cod == 0) and ((money and money > 0) or (hasItem and hasItem > 0)) then
                RecogerCorreoDirecto(self.mailIndex)
                return
            end
        end

        Sonido("igMainMenuOptionCheckBoxOn")
        ST.sel = self.mailIndex
        for _, f in ipairs(UI.inboxFilas) do
            f:Marcar(f.mailIndex == ST.sel)
        end
        ActualizarDetalle()
        ActualizarBotones()
    end)

    fila:SetScript("OnEnter", function(self)
        if UI.listaScroll.arrastrando then return end
        if not self.mailIndex then return end
        local _, _, sender, subject, money, cod, daysLeft, hasItem = GetInboxHeaderInfo(self.mailIndex)
        money = money or 0
        cod = cod or 0
        hasItem = hasItem or 0

        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        GameTooltip:ClearLines()
        GameTooltip:AddLine(subject or "(Sin asunto)", 1, 0.86, 0.45, true)
        GameTooltip:AddDoubleLine("De: " .. (sender or "Desconocido"), "Expira: " .. FormatearDias(daysLeft, true), 0.78, 0.74, 0.66, 0.70, 0.64, 0.54)

        if GetInboxInvoiceInfo then
            local invType, itemName, playerName, bid, buyout, deposit, consignment, moneyDelay, etaHour, etaMin, count =
                GetInboxInvoiceInfo(self.mailIndex)
            if invType == "seller" then
                GameTooltip:AddLine(" ", 1, 1, 1)
                local nomVenta = (itemName or "Objeto") .. ((count and count > 1) and (" x" .. count) or "")
                GameTooltip:AddLine("Venta en subasta: " .. nomVenta, 0.45, 0.90, 0.45, true)
                if playerName and playerName ~= "" then
                    GameTooltip:AddLine("Comprador: " .. playerName, 0.9, 0.9, 0.9)
                end
                local bruto = (buyout and buyout > 0) and buyout or (bid or 0)
                if bruto > 0 then
                    GameTooltip:AddDoubleLine("Precio de venta:", FormatearDinero(bruto), 0.8, 0.8, 0.8, 1, 1, 1)
                end
                if consignment and consignment > 0 then
                    GameTooltip:AddDoubleLine("Comisión subasta:", "-" .. FormatearDinero(consignment), 0.8, 0.8, 0.8, 0.95, 0.45, 0.40)
                end
            elseif invType == "seller_temp_invoice" then
                GameTooltip:AddLine(" ", 1, 1, 1)
                GameTooltip:AddLine("Pago de subasta en camino", 1, 0.75, 0.30)
                if itemName and itemName ~= "" then
                    GameTooltip:AddLine("Objeto: " .. itemName, 0.9, 0.9, 0.9)
                end
                local bruto = (buyout and buyout > 0) and buyout or (bid or 0)
                if bruto > 0 then
                    GameTooltip:AddDoubleLine("Oro pendiente:", FormatearDinero(bruto), 0.8, 0.8, 0.8, 1, 0.90, 0.65)
                end
                if etaHour and etaMin then
                    GameTooltip:AddDoubleLine("Llegada estimada:", string.format("%02d:%02d", etaHour, etaMin), 0.8, 0.8, 0.8, 1, 1, 1)
                elseif moneyDelay and moneyDelay > 0 then
                    GameTooltip:AddDoubleLine("Demora:", moneyDelay .. " min", 0.8, 0.8, 0.8, 1, 1, 1)
                end
            elseif invType == "buyer" then
                GameTooltip:AddLine(" ", 1, 1, 1)
                GameTooltip:AddLine("Compra en Casa de Subastas", 0.48, 0.78, 1.0)
                if playerName and playerName ~= "" then
                    GameTooltip:AddLine("Vendedor: " .. playerName, 0.9, 0.9, 0.9)
                end
            end
        end

        if cod > 0 then
            GameTooltip:AddLine(" ", 1, 1, 1)
            GameTooltip:AddDoubleLine("Pago contra reembolso:", FormatearDinero(cod), 0.95, 0.38, 0.30, 1, 1, 1)
        elseif money > 0 then
            GameTooltip:AddLine(" ", 1, 1, 1)
            GameTooltip:AddDoubleLine("Oro por recoger:", FormatearDinero(money), 0.45, 0.90, 0.45, 1, 0.90, 0.65)
        end

        if hasItem > 0 then
            local adj = ObtenerResumenAdjuntos(self.mailIndex)
            if #adj.lista > 0 then
                GameTooltip:AddLine(" ", 1, 1, 1)
                GameTooltip:AddLine("Objetos adjuntos (" .. #adj.lista .. "):", 0.86, 0.70, 0.36)
                for _, it in ipairs(adj.lista) do
                    local nomCol = ColorearNombreObjeto(it.nombre, it.qual)
                    local cantTxt = (it.count and it.count > 1) and (" x" .. it.count) or ""
                    GameTooltip:AddLine("  • " .. nomCol .. cantTxt, 1, 1, 1)
                end
            end
        end

        if (cod > 0) or (money > 0) or (hasItem > 0) then
            GameTooltip:AddLine(" ", 1, 1, 1)
            GameTooltip:AddLine("Clic derecho o doble toque para recoger", 0.65, 0.60, 0.50)
        end

        GameTooltip:Show()
    end)
    fila:SetScript("OnLeave", function() GameTooltip:Hide() end)

    return fila
end

UI.detSin = Texto(UI.inboxDer, 14, TEXTO_SUAVE)
UI.detSin:SetPoint("CENTER", 0, 0)
UI.detSin:SetText("Selecciona un mensaje para leerlo\n(toca dos veces para recoger rápido)")

UI.detIcono = Icono(UI.inboxDer, 46)
UI.detIcono:SetPoint("TOPLEFT", 14, -14)

UI.detRemitente = Texto(UI.inboxDer, 16, ORO_CLARO, true)
UI.detRemitente:SetPoint("TOPLEFT", 70, -14)
UI.detRemitente:SetWidth(RIGHT_W - 84)
UI.detRemitente:SetJustifyH("LEFT")

UI.detAsunto = Texto(UI.inboxDer, 12, TEXTO, true)
UI.detAsunto:SetPoint("TOPLEFT", 70, -35)
UI.detAsunto:SetWidth(RIGHT_W - 84)
UI.detAsunto:SetJustifyH("LEFT")

UI.detDias = Texto(UI.inboxDer, 11, TEXTO_SUAVE, true)
UI.detDias:SetPoint("TOPLEFT", 70, -52)
UI.detDias:SetWidth(RIGHT_W - 84)
UI.detDias:SetJustifyH("LEFT")

local detLinea = UI.inboxDer:CreateTexture(nil, "ARTWORK")
detLinea:SetTexture("Interface\\Buttons\\WHITE8X8")
detLinea:SetVertexColor(0.55, 0.42, 0.20, 0.70)
detLinea:SetPoint("TOPLEFT", 14, -70)
detLinea:SetPoint("TOPRIGHT", -14, -70)
detLinea:SetHeight(1)
UI.detLinea = detLinea

UI.detDineroBox = CreateFrame("Button", nil, UI.inboxDer)
UI.detDineroBox:SetPoint("TOPLEFT", 14, -78)
UI.detDineroBox:SetSize(RIGHT_W - 28, 28)
UI.detDineroBox:RegisterForClicks("AnyUp")
AplicarMarco(UI.detDineroBox, 0.50, 0.75, 0.30, 0.90, 0.10, 0.14, 0.06, 0.90)
UI.detDineroBox.hl = UI.detDineroBox:CreateTexture(nil, "HIGHLIGHT")
UI.detDineroBox.hl:SetPoint("TOPLEFT", EDGE_PX, -EDGE_PX)
UI.detDineroBox.hl:SetPoint("BOTTOMRIGHT", -EDGE_PX, EDGE_PX)
UI.detDineroBox.hl:SetTexture("Interface\\Buttons\\WHITE8X8")
UI.detDineroBox.hl:SetVertexColor(1, 0.90, 0.55, 0.10)
UI.detDineroTxt = Texto(UI.detDineroBox, 12, ORO_CLARO, true)
UI.detDineroTxt:SetPoint("LEFT", 8, 0)
UI.detDineroTxt:SetPoint("RIGHT", -8, 0)
UI.detDineroTxt:SetJustifyH("CENTER")
UI.detDineroBox:SetScript("OnClick", function()
    TraerAlFrente()
    if ST.sel then
        RecogerCorreoDirecto(ST.sel)
    end
end)
UI.detDineroBox:Hide()

UI.detScroll = CreateFrame("ScrollFrame", nil, UI.inboxDer)
UI.detScroll:SetPoint("TOPLEFT", 14, -112)
UI.detScroll:SetSize(DET_SCROLL_W, 134)
local detBodyChild = CreateFrame("Frame", nil, UI.detScroll)
detBodyChild:SetSize(DET_SCROLL_W, 134)
UI.detScroll:SetScrollChild(detBodyChild)

UI.detBody = Texto(detBodyChild, 12, TEXTO)
UI.detBody:SetPoint("TOPLEFT", 0, 0)
UI.detBody:SetWidth(DET_SCROLL_W - 4)
UI.detBody:SetJustifyH("LEFT")
UI.detBody:SetJustifyV("TOP")
UI.detBody:SetSpacing(3)

UI.detScrollCtrl = CrearScrollTactil(UI.inboxDer, UI.detScroll, detBodyChild, 24)
UI.detScrollCtrl.slider:Hide()
UI.detScrollCtrl.btnSubir:Hide()
UI.detScrollCtrl.btnBajar:Hide()

UI.detAdjTitulo = Texto(UI.inboxDer, 12, ORO, true)
UI.detAdjTitulo:SetPoint("BOTTOMLEFT", 14, 112)
UI.detAdjTitulo:SetWidth(RIGHT_W - 28)
UI.detAdjTitulo:SetJustifyH("LEFT")
UI.detAdjTitulo:SetText("Adjuntos (toca para recoger):")

UI.inboxAdjSlots = {}
for i = 1, MAX_ATTACH do
    local col = (i - 1) % 6
    local row = math.floor((i - 1) / 6)
    local s = CreateFrame("Button", nil, UI.inboxDer)
    s:SetSize(44, 44)
    s:SetPoint("BOTTOMLEFT", 14 + col * 58, 60 - row * 48)
    s:RegisterForClicks("AnyUp")
    ConectarFrente(s)

    s.icono = Icono(s, 44)
    s.icono:SetAllPoints()
    s.cnt = Texto(s.icono, 12, ORO_CLARO, true)
    s.cnt:SetPoint("BOTTOMRIGHT", -2, 2)

    s.hl = s:CreateTexture(nil, "HIGHLIGHT")
    s.hl:SetPoint("TOPLEFT", EDGE_PX, -EDGE_PX)
    s.hl:SetPoint("BOTTOMRIGHT", -EDGE_PX, EDGE_PX)
    s.hl:SetTexture("Interface\\Buttons\\WHITE8X8")
    s.hl:SetVertexColor(1, 0.85, 0.45, 0.16)

    s:SetScript("OnClick", function(self)
        TraerAlFrente()
        if not ST.sel or not self.hasItem then return end
        if IsShiftKeyDown and IsShiftKeyDown() and GetInboxItemLink and ChatEdit_InsertLink then
            local link = GetInboxItemLink(ST.sel, i)
            if link and ChatEdit_InsertLink(link) then
                return
            end
        end
        local _, _, _, _, _, cod = GetInboxHeaderInfo(ST.sel)
        if cod and cod > 0 then
            PedirConfirmacionCOD(ST.sel, cod)
            return
        end
        Sonido("igMainMenuOptionCheckBoxOn")
        TakeInboxItem(ST.sel, i)
    end)
    s:SetScript("OnEnter", function(self)
        if not ST.sel or not self.hasItem then return end
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        if GameTooltip.SetInboxItem then
            GameTooltip:SetInboxItem(ST.sel, i)
        end
        GameTooltip:Show()
    end)
    s:SetScript("OnLeave", function() GameTooltip:Hide() end)
    s:Hide()
    UI.inboxAdjSlots[i] = s
end

UI.btnRecoger   = Boton(frame, "Recoger", 150, 38, true)
UI.btnRecoger:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", -PAD, 22)
UI.btnResponder = Boton(frame, "Responder", 116, 38, false)
UI.btnResponder:SetPoint("RIGHT", UI.btnRecoger, "LEFT", -8, 0)
UI.btnDevolver  = Boton(frame, "Devolver", 102, 38, false)
UI.btnDevolver:SetPoint("RIGHT", UI.btnResponder, "LEFT", -8, 0)
UI.btnBorrar    = Boton(frame, "Borrar", 96, 38, false)
UI.btnBorrar:SetPoint("BOTTOMLEFT", frame, "BOTTOMLEFT", PAD, 22)

UI.sendIzq = Panel(frame, PAD, BODY_Y, LEFT_W, BODY_H)
UI.sendDer = Panel(frame, PAD + LEFT_W + 16, BODY_Y, RIGHT_W, BODY_H)
UI.sendIzq:Hide()
UI.sendDer:Hide()

local lblPara = Texto(UI.sendIzq, 13, ORO)
lblPara:SetPoint("TOPLEFT", 14, -14)
lblPara:SetText("Para:")
local paraBox, paraEB = CrearInput(UI.sendIzq, LEFT_W - 178, 30, 256, false)
paraBox:SetPoint("TOPLEFT", 74, -8)
UI.sendParaEB = paraEB

UI.btnRecientes = Boton(UI.sendIzq, "Recientes", 86, 30, false)
UI.btnRecientes:SetPoint("TOPRIGHT", -12, -8)
SetOutlineFont(UI.btnRecientes.text, 11)

UI.recientesCatcher = CreateFrame("Button", nil, frame)
UI.recientesCatcher:SetAllPoints()
UI.recientesCatcher:SetFrameLevel(frame:GetFrameLevel() + 25)
UI.recientesCatcher:Hide()
UI.recientesCatcher:SetScript("OnClick", function()
    UI.recientesMenu:Hide()
    UI.recientesCatcher:Hide()
end)

UI.recientesMenu = CreateFrame("Frame", nil, frame)
UI.recientesMenu:SetSize(220, 120)
UI.recientesMenu:SetFrameLevel(frame:GetFrameLevel() + 30)
AplicarMarco(UI.recientesMenu, 0.86, 0.70, 0.36, 1, 0.03, 0.022, 0.015, 0.98)
UI.recientesMenu:Hide()
UI.recientesFilas = {}

local function GuardarDestinatarioReciente(nombre)
    if not nombre or nombre == "" or type(CaprimedinaUIDB) ~= "table" then return end
    local limpio = string.gsub(nombre, "^%s*(.-)%s*$", "%1")
    if limpio == "" then return end
    CaprimedinaUIDB.correoRecientes = CaprimedinaUIDB.correoRecientes or {}
    local lista = CaprimedinaUIDB.correoRecientes
    local low = string.lower(limpio)
    for i = #lista, 1, -1 do
        if string.lower(lista[i]) == low then
            table.remove(lista, i)
        end
    end
    table.insert(lista, 1, limpio)
    while #lista > 8 do
        table.remove(lista)
    end
end

UI.btnRecientes:SetScript("OnClick", function(self)
    TraerAlFrente()
    if UI.recientesMenu:IsShown() then
        UI.recientesMenu:Hide()
        UI.recientesCatcher:Hide()
        return
    end
    Sonido("igMainMenuOptionCheckBoxOn")
    local lista = (type(CaprimedinaUIDB) == "table" and CaprimedinaUIDB.correoRecientes) or {}
    local items = {}
    for _, nom in ipairs(lista) do
        items[#items + 1] = {
            label = nom,
            color = ORO_CLARO,
            onPick = function()
                paraEB:SetText(nom)
                if UI.sendAsuntoEB then UI.sendAsuntoEB:SetFocus() end
            end,
        }
    end
    if #items == 0 then
        items[1] = {
            label = "Sin destinatarios recientes",
            color = TEXTO_SUAVE,
            onPick = function() end,
        }
    else
        items[#items + 1] = {
            label = "Borrar historial",
            color = ROJO,
            onPick = function()
                if type(CaprimedinaUIDB) == "table" then
                    CaprimedinaUIDB.correoRecientes = {}
                end
            end,
        }
    end

    UI.recientesMenu:ClearAllPoints()
    UI.recientesMenu:SetPoint("TOPRIGHT", self, "BOTTOMRIGHT", 0, -2)
    UI.recientesMenu:SetSize(210, #items * 26 + 8)

    for i, it in ipairs(items) do
        local b = UI.recientesFilas[i]
        if not b then
            b = CreateFrame("Button", nil, UI.recientesMenu)
            b:SetHeight(24)
            b.hl = b:CreateTexture(nil, "HIGHLIGHT")
            b.hl:SetAllPoints()
            b.hl:SetTexture("Interface\\Buttons\\WHITE8X8")
            b.hl:SetVertexColor(1, 0.82, 0.36, 0.16)
            b.txt = Texto(b, 12, TEXTO, true)
            b.txt:SetPoint("LEFT", 10, 0)
            b.txt:SetPoint("RIGHT", -10, 0)
            b.txt:SetJustifyH("LEFT")
            UI.recientesFilas[i] = b
        end
        b:SetWidth(202)
        b:ClearAllPoints()
        b:SetPoint("TOPLEFT", 4, -4 - (i - 1) * 26)
        b.txt:SetText(it.label)
        b.txt:SetTextColor(unpack(it.color))
        b:SetScript("OnClick", function()
            Sonido("igMainMenuOptionCheckBoxOn")
            it.onPick()
            UI.recientesMenu:Hide()
            UI.recientesCatcher:Hide()
        end)
        b:Show()
    end
    for i = #items + 1, #UI.recientesFilas do
        UI.recientesFilas[i]:Hide()
    end

    UI.recientesCatcher:Show()
    UI.recientesMenu:Show()
    if UI.autoMenu then UI.autoMenu:Hide() end
end)

-- Autocompletado de destinatarios (Recientes, Amigos, Hermandad y Grupo/Banda)
UI.autoMenu = CreateFrame("Frame", nil, UI.sendIzq)
UI.autoMenu:SetSize(LEFT_W - 178, 34)
UI.autoMenu:SetPoint("TOPLEFT", paraBox, "BOTTOMLEFT", 0, -2)
UI.autoMenu:SetFrameLevel(frame:GetFrameLevel() + 32)
AplicarMarco(UI.autoMenu, 0.86, 0.70, 0.36, 1, 0.03, 0.022, 0.015, 0.98)
UI.autoMenu:Hide()
UI.autoFilas = {}

local AUTO_MAX_ROWS = 6
local AUTO_ROW_H = 30
local AUTO_COLORS = {
    Sugerido  = ORO_CLARO,
    Reciente  = ORO_CLARO,
    Amigo     = { 0.48, 0.95, 0.52 },
    Hermandad = { 0.45, 0.85, 1.00 },
    Grupo     = { 1.00, 0.78, 0.38 },
}

local function RecolectarSugerenciasCorreo(query)
    local q = string.lower((string.gsub(query or "", "^%s*(.-)%s*$", "%1")))
    if q == "" then return {} end

    local miNombre = UnitName and UnitName("player")
    local miLow = miNombre and string.lower(miNombre) or nil
    local vistos = {}
    local prefijos = {}
    local parciales = {}

    local function Agregar(nombre, fuente)
        if not nombre or nombre == "" then return end
        local low = string.lower(nombre)
        if low == miLow or vistos[low] then return end
        vistos[low] = true
        if low == q then return end -- ya esta escrito exacto
        local pos = string.find(low, q, 1, true)
        if not pos then return end
        local entry = { nombre = nombre, fuente = fuente }
        if pos == 1 then
            prefijos[#prefijos + 1] = entry
        else
            parciales[#parciales + 1] = entry
        end
    end

    -- 0. API nativa de Blizzard (incluye alts propios, hermandad, amigos y susurros)
    if type(GetAutoCompleteResults) == "function" then
        local inc, exc
        if type(AUTOCOMPLETE_LIST) == "table" and AUTOCOMPLETE_LIST.MAIL then
            inc = AUTOCOMPLETE_LIST.MAIL.include
            exc = AUTOCOMPLETE_LIST.MAIL.exclude
        elseif type(AUTOCOMPLETE_FLAG_ALL) == "number" then
            inc = AUTOCOMPLETE_FLAG_ALL
            exc = 0
        else
            inc = 0xFFFFFFFF
            exc = 0
        end
        local ok, results = pcall(function()
            return { GetAutoCompleteResults(q, inc, exc, AUTO_MAX_ROWS + 2, #q) }
        end)
        if ok and type(results) == "table" then
            for i = 1, #results do
                local nom = results[i]
                if type(nom) == "string" and nom ~= "" then
                    Agregar(nom, "Sugerido")
                end
            end
        end
    end

    -- 1. Recientes
    local rec = type(CaprimedinaUIDB) == "table" and CaprimedinaUIDB.correoRecientes
    if type(rec) == "table" then
        for i = 1, #rec do
            Agregar(rec[i], "Reciente")
        end
    end

    -- 2. Amigos
    if type(GetNumFriends) == "function" and type(GetFriendInfo) == "function" then
        local nf = GetNumFriends() or 0
        for i = 1, nf do
            local nom = GetFriendInfo(i)
            if nom then Agregar(nom, "Amigo") end
        end
    end

    -- 3. Hermandad (incluye desconectados en 3.3.5a)
    if (not IsInGuild or IsInGuild()) and type(GetNumGuildMembers) == "function" and type(GetGuildRosterInfo) == "function" then
        local ng = GetNumGuildMembers(true) or 0
        if ng == 0 then ng = GetNumGuildMembers() or 0 end
        for i = 1, ng do
            local nom = GetGuildRosterInfo(i)
            if nom and nom ~= "" then
                Agregar(nom, "Hermandad")
            end
        end
    end

    -- 4. Grupo / Banda
    local nr = (type(GetNumRaidMembers) == "function" and GetNumRaidMembers()) or 0
    if nr > 0 and type(GetRaidRosterInfo) == "function" then
        for i = 1, nr do
            local nom = GetRaidRosterInfo(i)
            if nom then Agregar(nom, "Grupo") end
        end
    else
        local np = (type(GetNumPartyMembers) == "function" and GetNumPartyMembers()) or 0
        if np > 0 and type(UnitName) == "function" then
            for i = 1, np do
                local nom = UnitName("party" .. i)
                if nom then Agregar(nom, "Grupo") end
            end
        end
    end

    local res = {}
    for i = 1, #prefijos do
        res[#res + 1] = prefijos[i]
        if #res >= AUTO_MAX_ROWS then return res end
    end
    for i = 1, #parciales do
        res[#res + 1] = parciales[i]
        if #res >= AUTO_MAX_ROWS then return res end
    end
    return res
end

local function OcultarAutoCorreo()
    if UI.autoMenu then UI.autoMenu:Hide() end
end

local function ActualizarAutoCorreo(self, isUserInput)
    if not UI.autoMenu then return end
    if UI.recientesMenu and UI.recientesMenu:IsShown() then
        UI.autoMenu:Hide()
        return
    end
    local txt = self and self:GetText() or ""
    if isUserInput == false and (txt == "" or not self:HasFocus()) then
        UI.autoMenu:Hide()
        return
    end
    local lista = RecolectarSugerenciasCorreo(txt)
    if #lista == 0 then
        UI.autoMenu:Hide()
        return
    end

    local menuW = paraBox:GetWidth() or (LEFT_W - 178)
    UI.autoMenu:SetSize(menuW, #lista * AUTO_ROW_H + 8)
    UI.autoMenu:SetFrameLevel(frame:GetFrameLevel() + 32)

    for i, it in ipairs(lista) do
        local b = UI.autoFilas[i]
        if not b then
            b = CreateFrame("Button", nil, UI.autoMenu)
            b:SetHeight(AUTO_ROW_H - 2)
            b.hl = b:CreateTexture(nil, "HIGHLIGHT")
            b.hl:SetAllPoints()
            b.hl:SetTexture("Interface\\Buttons\\WHITE8X8")
            b.hl:SetVertexColor(1, 0.82, 0.36, 0.18)

            b.txt = Texto(b, 13, ORO_CLARO, true)
            b.txt:SetPoint("LEFT", 10, 0)
            b.txt:SetJustifyH("LEFT")

            b.tag = Texto(b, 10, TEXTO_SUAVE, true)
            b.tag:SetPoint("RIGHT", -10, 0)
            b.tag:SetJustifyH("RIGHT")

            b.txt:SetPoint("RIGHT", b.tag, "LEFT", -6, 0)
            UI.autoFilas[i] = b
        end
        b:SetWidth(menuW - 8)
        b:ClearAllPoints()
        b:SetPoint("TOPLEFT", 4, -4 - (i - 1) * AUTO_ROW_H)
        b.txt:SetText(it.nombre)
        b.tag:SetText(it.fuente)
        local c = AUTO_COLORS[it.fuente] or TEXTO_SUAVE
        b.tag:SetTextColor(unpack(c))
        b._nombre = it.nombre
        -- OnMouseDown se dispara antes que OnEditFocusLost en 3.3.5a (fiable con dedo y raton)
        b:SetScript("OnMouseDown", function(btn)
            local elegido = btn._nombre
            if elegido then
                Sonido("igMainMenuOptionCheckBoxOn")
                paraEB:SetText(elegido)
                paraEB:SetCursorPosition(#elegido)
                UI.autoMenu:Hide()
            end
        end)
        b:Show()
    end
    for i = #lista + 1, #UI.autoFilas do
        UI.autoFilas[i]:Hide()
    end

    UI.autoMenu:Show()
end

local lastRosterRequest = 0
local function PedirListasAutoCorreo()
    local ahora = (type(GetTime) == "function" and GetTime()) or 0
    if lastRosterRequest > 0 and (ahora - lastRosterRequest) < 30 then return end
    lastRosterRequest = ahora
    if (not IsInGuild or IsInGuild()) and type(GuildRoster) == "function" then
        pcall(GuildRoster)
    end
    if type(ShowFriends) == "function" then
        pcall(ShowFriends)
    end
end

local autoRosterEv = CreateFrame("Frame")
autoRosterEv:RegisterEvent("GUILD_ROSTER_UPDATE")
autoRosterEv:RegisterEvent("FRIENDLIST_UPDATE")
autoRosterEv:SetScript("OnEvent", function()
    if UI.sendIzq and UI.sendIzq:IsShown() and paraEB and paraEB:HasFocus() then
        ActualizarAutoCorreo(paraEB, true)
    end
end)

if paraEB.HookScript then
    paraEB:HookScript("OnEditFocusGained", function(self)
        PedirListasAutoCorreo()
        ActualizarAutoCorreo(self, true)
    end)
    paraEB:HookScript("OnEditFocusLost", OcultarAutoCorreo)
    paraEB:HookScript("OnHide", OcultarAutoCorreo)
end
UI.sendIzq:HookScript("OnShow", PedirListasAutoCorreo)
UI.sendIzq:HookScript("OnHide", OcultarAutoCorreo)

local lblAsunto = Texto(UI.sendIzq, 13, ORO)
lblAsunto:SetPoint("TOPLEFT", 14, -50)
lblAsunto:SetText("Asunto:")
local asuntoBox, asuntoEB = CrearInput(UI.sendIzq, LEFT_W - 86, 30, 64, false)
asuntoBox:SetPoint("TOPLEFT", 74, -44)
UI.sendAsuntoEB = asuntoEB

local lblMsg = Texto(UI.sendIzq, 13, ORO)
lblMsg:SetPoint("TOPLEFT", 14, -84)
lblMsg:SetText("Mensaje:")

local msgBg = CreateFrame("Frame", nil, UI.sendIzq)
msgBg:SetPoint("TOPLEFT", 14, -102)
msgBg:SetSize(LEFT_W - 28, 128)
AplicarMarco(msgBg, 0.52, 0.40, 0.22, 0.96, 0.018, 0.014, 0.01, 0.96)
msgBg:EnableMouse(true)
ConectarFrente(msgBg)

local msgScroll = CreateFrame("ScrollFrame", nil, msgBg)
msgScroll:SetPoint("TOPLEFT", 6, -6)
msgScroll:SetPoint("BOTTOMRIGHT", -6, 6)

local cuerpoEB = CreateFrame("EditBox", nil, msgScroll)
cuerpoEB:SetMultiLine(true)
cuerpoEB:SetAutoFocus(false)
cuerpoEB:SetMaxLetters(500)
cuerpoEB:SetWidth(LEFT_W - 44)
SetOutlineFont(cuerpoEB, 13)
cuerpoEB:SetTextColor(unpack(TEXTO))
cuerpoEB:SetScript("OnEscapePressed", function(self) self:ClearFocus() end)
cuerpoEB:SetScript("OnEditFocusGained", function()
    TraerAlFrente()
    ColorearMarco(msgBg, 0.95, 0.78, 0.42, 1)
end)
cuerpoEB:SetScript("OnEditFocusLost", function()
    ColorearMarco(msgBg, 0.52, 0.40, 0.22, 0.96)
end)
msgBg:SetScript("OnMouseDown", function()
    TraerAlFrente()
    cuerpoEB:SetFocus()
end)
msgScroll:SetScrollChild(cuerpoEB)
ConectarFrente(cuerpoEB)
UI.sendCuerpoEB = cuerpoEB

paraEB:SetScript("OnTabPressed", function() asuntoEB:SetFocus() end)
asuntoEB:SetScript("OnTabPressed", function() cuerpoEB:SetFocus() end)
paraEB:SetScript("OnTextChanged", function(self, isUserInput)
    ActualizarEnviar()
    ActualizarBotones()
    if ActualizarAutoCorreo then
        ActualizarAutoCorreo(self, isUserInput)
    end
end)
asuntoEB:SetScript("OnTextChanged", function() ActualizarBotones() end)

local lblAdjSend = Texto(UI.sendIzq, 12, ORO)
lblAdjSend:SetPoint("TOPLEFT", 14, -240)
lblAdjSend:SetText("Adjuntos (toca casilla o elige de mochila):")

UI.btnElegirMochila = Boton(UI.sendIzq, "De mochila", 114, 24, true)
UI.btnElegirMochila:SetPoint("TOPRIGHT", -14, -236)
SetOutlineFont(UI.btnElegirMochila.text, 11)

UI.sendAdjSlots = {}
for i = 1, MAX_ATTACH do
    local col = (i - 1) % 6
    local row = math.floor((i - 1) / 6)
    local s = CreateFrame("Button", nil, UI.sendIzq)
    s:SetSize(46, 46)
    s:SetPoint("TOPLEFT", 14 + col * 70, -266 - row * 50)
    s:RegisterForClicks("AnyUp")
    ConectarFrente(s)

    s.icono = Icono(s, 46)
    s.icono:SetAllPoints()
    s.icono.icon:SetTexture("")

    s.cnt = Texto(s.icono, 12, ORO_CLARO, true)
    s.cnt:SetPoint("BOTTOMRIGHT", -2, 2)

    s.hl = s:CreateTexture(nil, "HIGHLIGHT")
    s.hl:SetPoint("TOPLEFT", EDGE_PX, -EDGE_PX)
    s.hl:SetPoint("BOTTOMRIGHT", -EDGE_PX, EDGE_PX)
    s.hl:SetTexture("Interface\\Buttons\\WHITE8X8")
    s.hl:SetVertexColor(1, 0.85, 0.45, 0.16)

    s:SetScript("OnClick", function(self)
        TraerAlFrente()
        if IsShiftKeyDown and IsShiftKeyDown() and self.hasItem and GetSendMailItemLink and ChatEdit_InsertLink then
            local link = GetSendMailItemLink(i)
            if link and ChatEdit_InsertLink(link) then
                return
            end
        end
        if ClickSendMailItemButton then
            Sonido("igMainMenuOptionCheckBoxOn")
            ClickSendMailItemButton(i)
        end
    end)
    s:SetScript("OnReceiveDrag", function()
        TraerAlFrente()
        if ClickSendMailItemButton then
            ClickSendMailItemButton(i)
        end
    end)
    s:SetScript("OnEnter", function(self)
        if not self.hasItem then return end
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        if GameTooltip.SetSendMailItem then
            GameTooltip:SetSendMailItem(i)
        end
        GameTooltip:Show()
    end)
    s:SetScript("OnLeave", function() GameTooltip:Hide() end)
    UI.sendAdjSlots[i] = s
end

local lblDineroEnv = Texto(UI.sendDer, 14, ORO)
lblDineroEnv:SetPoint("TOPLEFT", 14, -14)
lblDineroEnv:SetText("Dinero del envío:")

UI.btnModoEnviar = Boton(UI.sendDer, "Enviar oro", 168, 30, false)
UI.btnModoEnviar:SetPoint("TOPLEFT", 14, -38)
UI.btnModoCOD = Boton(UI.sendDer, "Contra reembolso", 168, 30, false)
UI.btnModoCOD:SetPoint("LEFT", UI.btnModoEnviar, "RIGHT", 10, 0)

local function LeerDineroInputs()
    local g = tonumber(UI.sendOroEB:GetText()) or 0
    local s = tonumber(UI.sendPlataEB:GetText()) or 0
    local c = tonumber(UI.sendCobreEB:GetText()) or 0
    return math.max(0, g * 10000 + s * 100 + c)
end

local function SincronizarDineroCorreo()
    local total = LeerDineroInputs()
    if ST.modoDinero == "COD" then
        if SetSendMailMoney then SetSendMailMoney(0) end
        if SetSendMailCOD then SetSendMailCOD(total) end
    else
        if SetSendMailCOD then SetSendMailCOD(0) end
        if SetSendMailMoney then SetSendMailMoney(total) end
    end
    ActualizarEnviar()
    ActualizarBotones()
end

local oroBox, oroEB = CrearInput(UI.sendDer, 90, 32, 6, true)
oroBox:SetPoint("TOPLEFT", 14, -80)
UI.sendOroEB = oroEB
local oroIcon = UI.sendDer:CreateTexture(nil, "OVERLAY")
oroIcon:SetTexture("Interface\\MoneyFrame\\UI-GoldIcon")
oroIcon:SetSize(14, 14)
oroIcon:SetPoint("LEFT", oroBox, "RIGHT", 4, 0)

local plataBox, plataEB = CrearInput(UI.sendDer, 64, 32, 2, true)
plataBox:SetPoint("LEFT", oroIcon, "RIGHT", 12, 0)
UI.sendPlataEB = plataEB
local plataIcon = UI.sendDer:CreateTexture(nil, "OVERLAY")
plataIcon:SetTexture("Interface\\MoneyFrame\\UI-SilverIcon")
plataIcon:SetSize(14, 14)
plataIcon:SetPoint("LEFT", plataBox, "RIGHT", 4, 0)

local cobreBox, cobreEB = CrearInput(UI.sendDer, 64, 32, 2, true)
cobreBox:SetPoint("LEFT", plataIcon, "RIGHT", 12, 0)
UI.sendCobreEB = cobreEB
local cobreIcon = UI.sendDer:CreateTexture(nil, "OVERLAY")
cobreIcon:SetTexture("Interface\\MoneyFrame\\UI-CopperIcon")
cobreIcon:SetSize(14, 14)
cobreIcon:SetPoint("LEFT", cobreBox, "RIGHT", 4, 0)

oroEB:SetScript("OnTextChanged", SincronizarDineroCorreo)
plataEB:SetScript("OnTextChanged", SincronizarDineroCorreo)
cobreEB:SetScript("OnTextChanged", SincronizarDineroCorreo)

UI.btnModoEnviar:SetScript("OnClick", function()
    TraerAlFrente()
    Sonido("igMainMenuOptionCheckBoxOn")
    ST.modoDinero = "SEND"
    SincronizarDineroCorreo()
end)
UI.btnModoCOD:SetScript("OnClick", function()
    TraerAlFrente()
    Sonido("igMainMenuOptionCheckBoxOn")
    ST.modoDinero = "COD"
    SincronizarDineroCorreo()
end)

UI.sendResumenBox = CreateFrame("Frame", nil, UI.sendDer)
UI.sendResumenBox:SetPoint("TOPLEFT", 14, -124)
UI.sendResumenBox:SetSize(RIGHT_W - 28, 232)
AplicarMarco(UI.sendResumenBox, 0.45, 0.35, 0.18, 0.85, 0.05, 0.04, 0.03, 0.88)

UI.sendResumenTxt = Texto(UI.sendResumenBox, 12, TEXTO)
UI.sendResumenTxt:SetPoint("TOPLEFT", 12, -12)
UI.sendResumenTxt:SetWidth(RIGHT_W - 52)
UI.sendResumenTxt:SetJustifyH("LEFT")
UI.sendResumenTxt:SetSpacing(4)
UI.sendResumenTxt:SetText("")

UI.picker = CreateFrame("Frame", nil, UI.sendDer)
UI.picker:SetAllPoints()
UI.picker:SetFrameLevel(UI.sendDer:GetFrameLevel() + 10)
AplicarMarco(UI.picker, 0.86, 0.70, 0.36, 1, 0.03, 0.022, 0.014, 1)
UI.picker:EnableMouse(true)
UI.picker:Hide()
ConectarFrente(UI.picker)

local pickerTitle = Texto(UI.picker, 13, ORO_CLARO)
pickerTitle:SetPoint("TOPLEFT", 12, -12)
pickerTitle:SetText("Toca un objeto para adjuntar:")

local pickerCerrar = Boton(UI.picker, "Cerrar", 74, 24, false)
pickerCerrar:SetPoint("TOPRIGHT", -10, -8)
pickerCerrar:SetScript("OnClick", function()
    TraerAlFrente()
    Sonido("igBackPackClose")
    ST.pickerAbierto = false
    if UI.pickerScrollCtrl then
        UI.pickerScrollCtrl:Resetear()
    end
    UI.picker:Hide()
end)

local PICKER_W = RIGHT_W - (12 + 6 + SCROLL_W + 8)
local PICKER_H = BODY_H - 54

UI.pickerScroll = CreateFrame("ScrollFrame", nil, UI.picker)
UI.pickerScroll:SetPoint("TOPLEFT", 12, -42)
UI.pickerScroll:SetSize(PICKER_W, PICKER_H)

UI.pickerHija = CreateFrame("Frame", nil, UI.pickerScroll)
UI.pickerHija:SetSize(PICKER_W, 1)
UI.pickerScroll:SetScrollChild(UI.pickerHija)

UI.pickerScrollCtrl = CrearScrollTactil(UI.picker, UI.pickerScroll, UI.pickerHija, 48 * 1.5)

UI.pickerVacia = Texto(UI.picker, 13, TEXTO_SUAVE)
UI.pickerVacia:SetPoint("CENTER", UI.pickerScroll, "CENTER", 0, 0)
UI.pickerVacia:SetText("No tienes objetos disponibles en la mochila")
UI.pickerVacia:Hide()

UI.pickerSlots = {}
local function PrimerSlotLibreEnvio()
    for i = 1, MAX_ATTACH do
        local nombre = GetSendMailItem and GetSendMailItem(i)
        if not nombre then return i end
    end
    return nil
end

local function RefrescarPicker()
    if not UI.picker:IsShown() then return end
    local idx = 0
    for bag = 0, 4 do
        local slots = GetContainerNumSlots and GetContainerNumSlots(bag) or 0
        for slot = 1, slots do
            local tex, count, locked, quality = GetContainerItemInfo(bag, slot)
            if tex and not locked then
                idx = idx + 1
                local col = (idx - 1) % 7
                local row = math.floor((idx - 1) / 7)
                local b = UI.pickerSlots[idx]
                if not b then
                    b = CreateFrame("Button", nil, UI.pickerHija)
                    b:SetSize(43, 43)
                    b:RegisterForClicks("AnyUp")
                    ConectarFrente(b)
                    UI.pickerScrollCtrl:ConectarElemento(b)
                    b.icono = Icono(b, 43)
                    b.icono:SetAllPoints()
                    b.cnt = Texto(b.icono, 11, ORO_CLARO, true)
                    b.cnt:SetPoint("BOTTOMRIGHT", -2, 2)
                    b.hl = b:CreateTexture(nil, "HIGHLIGHT")
                    b.hl:SetPoint("TOPLEFT", EDGE_PX, -EDGE_PX)
                    b.hl:SetPoint("BOTTOMRIGHT", -EDGE_PX, EDGE_PX)
                    b.hl:SetTexture("Interface\\Buttons\\WHITE8X8")
                    b.hl:SetVertexColor(1, 0.85, 0.45, 0.18)
                    b:SetScript("OnClick", function(self)
                        TraerAlFrente()
                        if UI.pickerScrollCtrl:DebeIgnorarClick() then return end
                        if IsShiftKeyDown and IsShiftKeyDown() and GetContainerItemLink and ChatEdit_InsertLink then
                            local link = GetContainerItemLink(self.bag, self.slot)
                            if link and ChatEdit_InsertLink(link) then
                                return
                            end
                        end
                        local libre = PrimerSlotLibreEnvio()
                        if not libre then
                            if C and C.Print then
                                C.Print("|cffff4a4aYa tienes 12 adjuntos en el correo.|r")
                            end
                            return
                        end
                        Sonido("igMainMenuOptionCheckBoxOn")
                        if ClearCursor then ClearCursor() end
                        PickupContainerItem(self.bag, self.slot)
                        if (not CursorHasItem or CursorHasItem()) and ClickSendMailItemButton then
                            ClickSendMailItemButton(libre)
                            if CursorHasItem and CursorHasItem() and GetSendMailItem
                                and not GetSendMailItem(libre) then
                                pcall(ClickSendMailItemButton)
                            end
                        end
                        if ClearCursor then ClearCursor() end
                        RefrescarPicker()
                    end)
                    b:SetScript("OnEnter", function(self)
                        if UI.pickerScrollCtrl.arrastrando then return end
                        GameTooltip:SetOwner(self, "ANCHOR_LEFT")
                        GameTooltip:SetBagItem(self.bag, self.slot)
                        GameTooltip:Show()
                    end)
                    b:SetScript("OnLeave", function() GameTooltip:Hide() end)
                    UI.pickerSlots[idx] = b
                end
                b:ClearAllPoints()
                b:SetPoint("TOPLEFT", col * 46, -row * 48)
                b.bag = bag
                b.slot = slot
                b.icono.icon:SetTexture(tex)
                b.icono:SetCalidad(quality)
                b.cnt:SetText((count and count > 1) and tostring(count) or "")
                b:Show()
            end
        end
    end
    for i = idx + 1, #UI.pickerSlots do
        UI.pickerSlots[i]:Hide()
    end

    if idx == 0 then
        UI.pickerVacia:Show()
    else
        UI.pickerVacia:Hide()
    end

    local totalRows = math.ceil(idx / 7)
    local totalH = math.max(1, totalRows * 48)
    UI.pickerScrollCtrl:ActualizarLayout(totalH, PICKER_H, false)
end

UI.btnElegirMochila:SetScript("OnClick", function()
    TraerAlFrente()
    ST.pickerAbierto = not ST.pickerAbierto
    if ST.pickerAbierto then
        Sonido("igBackPackOpen")
        UI.picker:Show()
        UI.pickerScrollCtrl:Resetear()
        UI.pickerScrollCtrl.slider:SetValue(0)
        UI.pickerScroll:SetVerticalScroll(0)
        RefrescarPicker()
    else
        Sonido("igBackPackClose")
        UI.pickerScrollCtrl:Resetear()
        UI.picker:Hide()
    end
end)

UI.btnEnviarCorreo = Boton(frame, "Enviar correo", 174, 38, true)
UI.btnEnviarCorreo:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", -PAD, 22)
UI.btnEnviarCorreo:Hide()

UI.btnLimpiarEnvio = Boton(frame, "Limpiar", 110, 38, false)
UI.btnLimpiarEnvio:SetPoint("RIGHT", UI.btnEnviarCorreo, "LEFT", -10, 0)
UI.btnLimpiarEnvio:Hide()

StaticPopupDialogs = StaticPopupDialogs or {}
StaticPopupDialogs["CAPRI_CORREO_COD"] = {
    text = "¿Aceptar pago contra reembolso de %s y recoger este correo?",
    button1 = "Pagar y recoger",
    button2 = "Cancelar",
    OnAccept = function()
        if ST.codPendienteIdx then
            Sonido("LOOTWINDOWCOINSOUND")
            AutoLootMailItem(ST.codPendienteIdx)
            ST.codPendienteIdx = nil
        end
    end,
    timeout = 0,
    whileDead = true,
    hideOnEscape = true,
}

local lootDriver = CreateFrame("Frame")
lootDriver:Hide()

local function DetenerRecogerTodo()
    local huboRecogidos = ST.recogidosCont > 0
    local oroTotal = ST.recogidoOroTotal
    local objTotal = ST.recogidoObjTotal

    ST.recogiendoTodo = false
    ST.recogerTimer = 0
    ST.recogidosCont = 0
    ST.recogidoOroTotal = 0
    ST.recogidoObjTotal = 0
    lootDriver:Hide()

    if huboRecogidos then
        Sonido("LOOTWINDOWCOINSOUND")
        if C and C.Print and (oroTotal > 0 or objTotal > 0) then
            local partes = {}
            if oroTotal > 0 then
                partes[#partes + 1] = FormatearDinero(oroTotal)
            end
            if objTotal > 0 then
                partes[#partes + 1] = objTotal .. (objTotal == 1 and " objeto" or " objetos")
            end
            C.Print("|cffffd266Buzón:|r Recogido " .. table.concat(partes, " y ") .. ".")
        end
    end
    ActualizarBotones()
end

local function PasoRecogerTodo()
    local total = GetInboxNumItems and GetInboxNumItems() or 0
    if total <= 0 then
        DetenerRecogerTodo()
        return
    end
    for i = total, 1, -1 do
        local _, _, _, _, money, cod, _, hasItem = GetInboxHeaderInfo(i)
        if (not cod or cod == 0) and ((money and money > 0) or (hasItem and hasItem > 0)) then
            if money and money > 0 and TakeInboxMoney then
                ST.recogidosCont = ST.recogidosCont + 1
                ST.recogidoOroTotal = ST.recogidoOroTotal + money
                TakeInboxMoney(i)
                return
            end
            if hasItem and hasItem > 0 then
                for slot = 1, MAX_ATTACH do
                    local nom, _, cnt = GetInboxItem(i, slot)
                    if nom then
                        ST.recogidosCont = ST.recogidosCont + 1
                        ST.recogidoObjTotal = ST.recogidoObjTotal + (cnt or 1)
                        TakeInboxItem(i, slot)
                        return
                    end
                end
            end
        end
    end
    DetenerRecogerTodo()
end

lootDriver:SetScript("OnUpdate", function(_, dt)
    if not ST.recogiendoTodo or not frame:IsShown() then
        DetenerRecogerTodo()
        return
    end
    ST.recogerTimer = ST.recogerTimer + (dt or 0)
    if ST.recogerTimer >= 0.25 then
        ST.recogerTimer = 0
        PasoRecogerTodo()
    end
end)

UI.btnRecogerTodo:SetScript("OnClick", function()
    TraerAlFrente()
    if ST.recogiendoTodo then
        DetenerRecogerTodo()
        return
    end
    Sonido("igMainMenuOptionCheckBoxOn")
    ST.recogiendoTodo = true
    ST.recogidosCont = 0
    ST.recogidoOroTotal = 0
    ST.recogidoObjTotal = 0
    ST.recogerTimer = 0.25
    lootDriver:Show()
    ActualizarBotones()
end)

function ConstruirInbox()
    local total, serverTotal = GetInboxNumItems()
    total = total or 0
    serverTotal = serverTotal or total

    local visibles = {}
    local noLeidos = 0
    local recogibles = 0
    local totalOroRecoger = 0
    local totalObjRecoger = 0

    for i = 1, total do
        local pkg, stat, sender, subject, money, cod, daysLeft, hasItem, wasRead, wasReturned, _, canReply, isGM =
            GetInboxHeaderInfo(i)
        money = money or 0
        cod = cod or 0
        hasItem = hasItem or 0

        if not wasRead then noLeidos = noLeidos + 1 end
        if cod == 0 and (money > 0 or hasItem > 0) then
            recogibles = recogibles + 1
            totalOroRecoger = totalOroRecoger + money
            totalObjRecoger = totalObjRecoger + hasItem
        end

        local pasa = true
        if ST.filtro == "ITEMS" then
            pasa = (money > 0 or hasItem > 0 or cod > 0)
        elseif ST.filtro == "UNREAD" then
            pasa = not wasRead
        end

        if pasa and ST.busqueda ~= "" then
            local ls = string.lower(sender or "")
            local la = string.lower(subject or "")
            pasa = string.find(ls, ST.busqueda, 1, true) ~= nil
                or string.find(la, ST.busqueda, 1, true) ~= nil
        end

        if pasa then
            visibles[#visibles + 1] = {
                idx = i,
                tex = pkg or stat or ICONO_CARTA,
                sender = sender or "Desconocido",
                subject = subject or "(Sin asunto)",
                money = money,
                cod = cod,
                days = daysLeft or 0,
                hasItem = hasItem,
                wasRead = wasRead,
                wasReturned = wasReturned,
                canReply = canReply,
                isGM = isGM,
            }
        end
    end

    UI.tabInbox:SetText(total > 0 and string.format("Bandeja (%d)", total) or "Bandeja de entrada")
    if serverTotal > total then
        UI.subtitulo:SetText(string.format("%d sin leer · Mostrando %d de %d", noLeidos, total, serverTotal))
    else
        UI.subtitulo:SetText(string.format("%d mensajes (%d sin leer · %d por recoger)", total, noLeidos, recogibles))
    end

    if totalOroRecoger > 0 and totalObjRecoger > 0 then
        UI.resumenInboxTxt:SetText(string.format(
            "Por recoger: %s  |  %d %s",
            FormatearDinero(totalOroRecoger),
            totalObjRecoger,
            totalObjRecoger == 1 and "objeto" or "objetos"
        ))
        UI.resumenInboxTxt:SetTextColor(unpack(ORO_CLARO))
        ColorearMarco(UI.resumenInboxBox, 0.72, 0.58, 0.25, 0.95)
    elseif totalOroRecoger > 0 then
        UI.resumenInboxTxt:SetText("Oro total por recoger: " .. FormatearDinero(totalOroRecoger))
        UI.resumenInboxTxt:SetTextColor(unpack(ORO_CLARO))
        ColorearMarco(UI.resumenInboxBox, 0.72, 0.58, 0.25, 0.95)
    elseif totalObjRecoger > 0 then
        UI.resumenInboxTxt:SetText(string.format(
            "Pendiente por recoger: %d %s",
            totalObjRecoger,
            totalObjRecoger == 1 and "objeto adjunto" or "objetos adjuntos"
        ))
        UI.resumenInboxTxt:SetTextColor(unpack(VERDE))
        ColorearMarco(UI.resumenInboxBox, 0.45, 0.72, 0.35, 0.90)
    else
        UI.resumenInboxTxt:SetText("Sin oro ni objetos pendientes por recoger")
        UI.resumenInboxTxt:SetTextColor(unpack(TEXTO_SUAVE))
        ColorearMarco(UI.resumenInboxBox, 0.45, 0.36, 0.18, 0.85)
    end

    local sigueSel = false
    for _, m in ipairs(visibles) do
        if m.idx == ST.sel then sigueSel = true; break end
    end
    if not sigueSel then
        ST.sel = visibles[1] and visibles[1].idx or nil
    end

    local y = 0
    for i, m in ipairs(visibles) do
        local fila = UI.inboxFilas[i] or CrearFilaInbox()
        UI.inboxFilas[i] = fila
        fila.mailIndex = m.idx
        fila:ClearAllPoints()
        fila:SetPoint("TOPLEFT", 0, -y)

        local adj = (m.hasItem > 0) and ObtenerResumenAdjuntos(m.idx) or nil

        if adj and adj.primerTex then
            fila.icono.icon:SetTexture(adj.primerTex)
            fila.icono:SetCalidad(adj.primerQual or 1, adj.primerCanUse ~= false)
            if adj.slotsOcupados > 1 then
                fila.badge:SetText("x" .. adj.slotsOcupados)
            elseif adj.totalStacks > 1 then
                fila.badge:SetText("x" .. adj.totalStacks)
            else
                fila.badge:SetText("")
            end
        elseif m.money > 0 then
            fila.icono.icon:SetTexture(m.money >= 10000 and ICONO_MONEDAS or ICONO_MONEDA)
            fila.icono:SetCalidad(3, true)
            ColorearMarco(fila.icono, 0.95, 0.78, 0.32, 1)
            fila.badge:SetText("")
        else
            fila.icono.icon:SetTexture(m.tex)
            fila.icono:SetCalidad(m.wasRead and 1 or 2, true)
            fila.badge:SetText("")
        end

        local prefijo = ""
        if m.isGM then
            prefijo = "|cff00b4ff[GM] |r"
        elseif m.wasReturned then
            prefijo = "|cffffa84a[Devuelto] |r"
        elseif m.canReply == false and (m.money > 0 or m.hasItem > 0) then
            prefijo = "|cffe0c068[Subasta] |r"
        end

        fila.remitente:SetText(prefijo .. m.sender)
        fila.remitente:SetTextColor(unpack(m.wasRead and TEXTO or ORO_CLARO))
        fila.asunto:SetText(m.subject)
        fila.dias:SetText(FormatearDias(m.days))
        fila.dias:SetTextColor(unpack(m.days < 2 and ROJO or TEXTO_SUAVE))

        if m.cod > 0 then
            fila.extra:SetText("C.O.D. " .. FormatearDinero(m.cod, true))
            fila.extra:SetTextColor(unpack(ROJO))
        elseif m.money > 0 and m.hasItem > 0 then
            fila.extra:SetText("+" .. FormatearDinero(m.money, true) .. " + " .. m.hasItem .. " obj.")
            fila.extra:SetTextColor(unpack(ORO_CLARO))
        elseif m.money > 0 then
            fila.extra:SetText("+" .. FormatearDinero(m.money, true))
            fila.extra:SetTextColor(unpack(ORO_CLARO))
        elseif m.hasItem > 0 then
            if adj and adj.primerNombre then
                local sufijo = (adj.slotsOcupados > 1) and (" (+" .. (adj.slotsOcupados - 1) .. ")") or ""
                fila.extra:SetText(ColorearNombreObjeto(adj.primerNombre, adj.primerQual) .. sufijo)
            else
                fila.extra:SetText(m.hasItem .. (m.hasItem == 1 and " objeto" or " objetos"))
                fila.extra:SetTextColor(unpack(VERDE))
            end
        else
            fila.extra:SetText(m.wasRead and "" or "|cff6ee06eNuevo|r")
        end

        local extraW = fila.extra:GetStringWidth() or 0
        local anchoAsunto = math.max(95, (LIST_W - 62) - extraW - (extraW > 0 and 10 or 0))
        fila.asunto:SetWidth(anchoAsunto)

        fila:Marcar(m.idx == ST.sel)
        fila:Show()
        y = y + ROW_H
    end

    for i = #visibles + 1, #UI.inboxFilas do
        UI.inboxFilas[i].mailIndex = nil
        UI.inboxFilas[i]:Hide()
    end

    if #visibles == 0 then
        UI.listaVacia:Show()
        UI.listaVacia:SetText(total > 0 and "Ningún mensaje coincide con el filtro" or "El buzón está vacío")
    else
        UI.listaVacia:Hide()
    end

    UI.listaScroll:ActualizarLayout(math.max(1, y), LIST_H, ST.resetScroll)
    ST.resetScroll = false
end

function ActualizarDetalle()
    local show = ST.sel ~= nil
    if not show then
        UI.detSin:Show()
        UI.detIcono:Hide()
        UI.detRemitente:Hide()
        UI.detAsunto:Hide()
        UI.detDias:Hide()
        UI.detLinea:Hide()
        UI.detDineroBox:Hide()
        UI.detScroll:Hide()
        UI.detScrollCtrl:Resetear()
        UI.detScrollCtrl.slider:Hide()
        UI.detScrollCtrl.btnSubir:Hide()
        UI.detScrollCtrl.btnBajar:Hide()
        UI.detAdjTitulo:Hide()
        for i = 1, MAX_ATTACH do UI.inboxAdjSlots[i]:Hide() end
        return
    end

    local pkg, stat, sender, subject, money, cod, daysLeft, hasItem, _, wasReturned, _, canReply, isGM =
        GetInboxHeaderInfo(ST.sel)
    if not sender and not subject then
        ST.sel = nil
        ActualizarDetalle()
        return
    end

    money = money or 0
    cod = cod or 0
    hasItem = hasItem or 0
    local adj = (hasItem > 0) and ObtenerResumenAdjuntos(ST.sel) or nil

    UI.detSin:Hide()
    UI.detIcono:Show()
    UI.detRemitente:Show()
    UI.detAsunto:Show()
    UI.detDias:Show()
    UI.detLinea:Show()
    UI.detDineroBox:Show()
    UI.detScroll:Show()

    if adj and adj.primerTex then
        UI.detIcono.icon:SetTexture(adj.primerTex)
        UI.detIcono:SetCalidad(adj.primerQual or 1, adj.primerCanUse ~= false)
    elseif money > 0 then
        UI.detIcono.icon:SetTexture(money >= 10000 and ICONO_MONEDAS or ICONO_MONEDA)
        UI.detIcono:SetCalidad(3, true)
        ColorearMarco(UI.detIcono, 0.95, 0.78, 0.32, 1)
    else
        UI.detIcono.icon:SetTexture(pkg or stat or ICONO_CARTA)
        UI.detIcono:SetCalidad(1)
    end

    UI.detRemitente:SetText(sender or "Desconocido")
    UI.detAsunto:SetText(subject or "(Sin asunto)")

    local origen = "Mensaje"
    if isGM then
        origen = "Maestro de Juego"
    elseif wasReturned then
        origen = "Correo devuelto"
    elseif canReply == false and (money > 0 or hasItem > 0) then
        origen = "Casa de subastas"
    elseif cod > 0 then
        origen = "Contra reembolso"
    end
    UI.detDias:SetText(origen .. "  ·  Expira en: " .. FormatearDias(daysLeft, true))
    UI.detDias:SetTextColor(unpack((daysLeft or 0) < 2 and ROJO or TEXTO_SUAVE))

    if cod > 0 then
        UI.detDineroBox:EnableMouse(true)
        UI.detDineroBox:SetBackdropColor(0.22, 0.06, 0.05, 0.92)
        ColorearMarco(UI.detDineroBox, 0.88, 0.30, 0.24, 0.95)
        UI.detDineroTxt:SetText("Pagar contra reembolso: " .. FormatearDinero(cod))
        UI.detDineroTxt:SetTextColor(unpack(ROJO))
    elseif money > 0 and hasItem > 0 then
        UI.detDineroBox:EnableMouse(true)
        UI.detDineroBox:SetBackdropColor(0.10, 0.15, 0.06, 0.92)
        ColorearMarco(UI.detDineroBox, 0.65, 0.82, 0.32, 0.95)
        UI.detDineroTxt:SetText(string.format("Por recoger: %s y %d obj. (toca aquí)", FormatearDinero(money), hasItem))
        UI.detDineroTxt:SetTextColor(unpack(ORO_CLARO))
    elseif money > 0 then
        UI.detDineroBox:EnableMouse(true)
        UI.detDineroBox:SetBackdropColor(0.12, 0.15, 0.06, 0.92)
        ColorearMarco(UI.detDineroBox, 0.86, 0.70, 0.36, 0.95)
        UI.detDineroTxt:SetText("Oro por recoger: " .. FormatearDinero(money) .. "  (toca para recoger)")
        UI.detDineroTxt:SetTextColor(unpack(ORO_CLARO))
    elseif hasItem > 0 then
        UI.detDineroBox:EnableMouse(true)
        UI.detDineroBox:SetBackdropColor(0.08, 0.14, 0.07, 0.92)
        ColorearMarco(UI.detDineroBox, 0.45, 0.78, 0.35, 0.95)
        UI.detDineroTxt:SetText(string.format(
            "Por recoger: %d %s (toca para recoger)",
            hasItem,
            hasItem == 1 and "objeto adjunto" or "objetos adjuntos"
        ))
        UI.detDineroTxt:SetTextColor(unpack(VERDE))
    else
        UI.detDineroBox:EnableMouse(false)
        UI.detDineroBox:SetBackdropColor(0.05, 0.04, 0.03, 0.85)
        ColorearMarco(UI.detDineroBox, 0.42, 0.34, 0.18, 0.80)
        UI.detDineroTxt:SetText("Sin oro ni objetos pendientes por recoger")
        UI.detDineroTxt:SetTextColor(unpack(TEXTO_SUAVE))
    end

    local bodyText, _, _, isInvoice = "", nil, nil, false
    if GetInboxText then
        bodyText, _, _, isInvoice = GetInboxText(ST.sel)
    end

    local facturaTexto = nil
    if GetInboxInvoiceInfo then
        local invType, itemName, playerName, bid, buyout, deposit, consignment, moneyDelay, etaHour, etaMin, count =
            GetInboxInvoiceInfo(ST.sel)
        if invType or isInvoice then
            facturaTexto = ConstruirTextoFactura(
                invType, itemName, playerName, bid, buyout, deposit, consignment, moneyDelay, etaHour, etaMin, count, money
            )
        end
    end

    local partesCuerpo = {}
    if facturaTexto and facturaTexto ~= "" then
        partesCuerpo[#partesCuerpo + 1] = facturaTexto
    end
    if bodyText and bodyText ~= "" then
        partesCuerpo[#partesCuerpo + 1] = bodyText
    end
    if #partesCuerpo == 0 then
        partesCuerpo[1] = "(Este mensaje no contiene texto adicional)"
    end
    UI.detBody:SetText(table.concat(partesCuerpo, "\n\n"))

    local maxSlotActivo = 0
    for i = 1, MAX_ATTACH do
        local s = UI.inboxAdjSlots[i]
        local nom, tex, cnt, qual, canUse = GetInboxItem(ST.sel, i)
        if nom then
            maxSlotActivo = i
            s.hasItem = true
            s.icono.icon:SetTexture(tex or "Interface\\Icons\\INV_Misc_QuestionMark")
            s.icono:SetCalidad(qual, canUse ~= false)
            s.cnt:SetText((cnt and cnt > 1) and tostring(cnt) or "")
            s:Show()
        else
            s.hasItem = false
            s:Hide()
        end
    end

    if maxSlotActivo > 0 then
        UI.detAdjTitulo:Show()
        local accionAdj = (cod > 0) and "toca para pagar C.O.D." or "toca para recoger"
        UI.detAdjTitulo:SetText(string.format("Objetos adjuntos (%d) — %s:", hasItem > 0 and hasItem or maxSlotActivo, accionAdj))

        if maxSlotActivo <= 6 then
            UI.detAdjTitulo:ClearAllPoints()
            UI.detAdjTitulo:SetPoint("BOTTOMLEFT", 14, 64)
            for i = 1, 6 do
                local col = i - 1
                UI.inboxAdjSlots[i]:ClearAllPoints()
                UI.inboxAdjSlots[i]:SetPoint("BOTTOMLEFT", 14 + col * 58, 14)
            end
            UI.detScroll:SetPoint("TOPLEFT", 14, -112)
            UI.detScroll:SetSize(DET_SCROLL_W, 180)
        else
            UI.detAdjTitulo:ClearAllPoints()
            UI.detAdjTitulo:SetPoint("BOTTOMLEFT", 14, 112)
            for i = 1, MAX_ATTACH do
                local col = (i - 1) % 6
                local row = math.floor((i - 1) / 6)
                UI.inboxAdjSlots[i]:ClearAllPoints()
                UI.inboxAdjSlots[i]:SetPoint("BOTTOMLEFT", 14 + col * 58, 60 - row * 48)
            end
            UI.detScroll:SetPoint("TOPLEFT", 14, -112)
            UI.detScroll:SetSize(DET_SCROLL_W, 134)
        end
    else
        UI.detAdjTitulo:Hide()
        UI.detScroll:SetPoint("TOPLEFT", 14, -112)
        UI.detScroll:SetSize(DET_SCROLL_W, 248)
    end

    UI.detScrollCtrl:ActualizarLayout(math.max(1, (UI.detBody:GetStringHeight() or 0) + 8), UI.detScroll:GetHeight(), true)
end

function ActualizarEnviar()
    local adjCount = 0
    local primerNombre = nil
    local nombresAdj = {}
    for i = 1, MAX_ATTACH do
        local s = UI.sendAdjSlots[i]
        local nom, tex, cnt, qual = GetSendMailItem(i)
        if nom then
            adjCount = adjCount + 1
            if not primerNombre then primerNombre = nom end
            if #nombresAdj < 3 then
                local cant = (cnt and cnt > 1) and (" x" .. cnt) or ""
                nombresAdj[#nombresAdj + 1] = ColorearNombreObjeto(nom, qual) .. cant
            end
            s.hasItem = true
            s.icono.icon:SetTexture(tex or "Interface\\Icons\\INV_Misc_QuestionMark")
            s.icono:SetCalidad(qual)
            s.cnt:SetText((cnt and cnt > 1) and tostring(cnt) or "")
        else
            s.hasItem = false
            s.icono.icon:SetTexture("")
            s.icono:SetCalidad(1)
            s.cnt:SetText("")
        end
    end

    if adjCount == 0 and ST.modoDinero == "COD" then
        ST.modoDinero = "SEND"
    end
    Habilitar(UI.btnModoCOD, adjCount > 0)

    if ST.modoDinero == "COD" then
        ColorearMarco(UI.btnModoCOD, 0.94, 0.76, 0.36, 1)
        UI.btnModoCOD:SetBackdropColor(0.24, 0.19, 0.10, 1)
        ColorearMarco(UI.btnModoEnviar, 0.46, 0.45, 0.44, 1)
        UI.btnModoEnviar:SetBackdropColor(0.15, 0.15, 0.16, 1)
    else
        ColorearMarco(UI.btnModoEnviar, 0.94, 0.76, 0.36, 1)
        UI.btnModoEnviar:SetBackdropColor(0.24, 0.19, 0.10, 1)
        ColorearMarco(UI.btnModoCOD, 0.46, 0.45, 0.44, 1)
        UI.btnModoCOD:SetBackdropColor(0.15, 0.15, 0.16, 1)
    end

    if primerNombre and (UI.sendAsuntoEB:GetText() or "") == "" then
        UI.sendAsuntoEB:SetText(primerNombre)
    end

    local coste = GetSendMailPrice and GetSendMailPrice() or 30
    local importe = LeerDineroInputs()
    local dineroJugador = (GetMoney and GetMoney()) or 0
    local totalRequerido = coste + (ST.modoDinero == "SEND" and importe or 0)
    local saldoSuficiente = dineroJugador >= totalRequerido

    local para = UI.sendParaEB:GetText() or ""
    local tipoTxt = (ST.modoDinero == "COD")
        and "Contra reembolso (el destinatario paga para retirar)"
        or "Envío directo (regalas el oro indicado)"
    local listaAdjTxt = "Ninguno (adjunta un objeto para habilitar C.O.D.)"
    if adjCount > 0 then
        listaAdjTxt = table.concat(nombresAdj, ", ")
        if adjCount > 3 then
            listaAdjTxt = listaAdjTxt .. string.format(" y %d más", adjCount - 3)
        end
    end

    local estadoSaldoTxt = saldoSuficiente
        and ("|cff6ee06eSaldo suficiente|r")
        or ("|cffff5a4aOro insuficiente (te faltan " .. FormatearDinero(totalRequerido - dineroJugador, true) .. ")|r")

    if saldoSuficiente then
        ColorearMarco(UI.sendResumenBox, 0.45, 0.35, 0.18, 0.85)
    else
        ColorearMarco(UI.sendResumenBox, 0.88, 0.30, 0.24, 0.95)
    end

    UI.sendResumenTxt:SetText(string.format(
        "Destinatario: %s\nAdjuntos (%d / %d): %s\nModalidad: %s\nImporte: %s  |  Franqueo: %s\n%s",
        para ~= "" and para or "|cff888888(sin especificar)|r",
        adjCount, MAX_ATTACH, listaAdjTxt,
        tipoTxt,
        FormatearDinero(importe),
        FormatearDinero(coste),
        estadoSaldoTxt
    ))

    if ST.pickerAbierto then
        RefrescarPicker()
    end
end

function ActualizarBotones()
    local tabs = {
        { btn = UI.tabInbox, key = "INBOX" },
        { btn = UI.tabSend,  key = "SEND" },
    }
    for _, t in ipairs(tabs) do
        if ST.tab == t.key then
            ColorearMarco(t.btn, 0.94, 0.76, 0.36, 1)
            t.btn.defaultColor = { 0.24, 0.19, 0.10, 1 }
            t.btn:SetBackdropColor(0.24, 0.19, 0.10, 1)
            t.btn.text:SetTextColor(unpack(ORO_CLARO))
        else
            ColorearMarco(t.btn, 0.46, 0.45, 0.44, 1)
            t.btn.defaultColor = { 0.15, 0.15, 0.16, 1 }
            t.btn:SetBackdropColor(0.15, 0.15, 0.16, 1)
            t.btn.text:SetTextColor(unpack(TEXTO))
        end
    end

    local filtros = {
        { btn = UI.btnFiltroTodos,   key = "ALL" },
        { btn = UI.btnFiltroAdj,     key = "ITEMS" },
        { btn = UI.btnFiltroNoLeido, key = "UNREAD" },
    }
    for _, f in ipairs(filtros) do
        if ST.filtro == f.key then
            ColorearMarco(f.btn, 0.94, 0.76, 0.36, 1)
            f.btn.defaultColor = { 0.24, 0.19, 0.10, 1 }
            f.btn:SetBackdropColor(0.24, 0.19, 0.10, 1)
            f.btn.text:SetTextColor(unpack(ORO_CLARO))
        else
            ColorearMarco(f.btn, 0.46, 0.45, 0.44, 1)
            f.btn.defaultColor = { 0.15, 0.15, 0.16, 1 }
            f.btn:SetBackdropColor(0.15, 0.15, 0.16, 1)
            f.btn.text:SetTextColor(unpack(TEXTO))
        end
    end

    if ST.tab == "INBOX" then
        local total = GetInboxNumItems and GetInboxNumItems() or 0
        local recogibles = 0
        for i = 1, total do
            local _, _, _, _, m, c, _, hi = GetInboxHeaderInfo(i)
            if (not c or c == 0) and ((m and m > 0) or (hi and hi > 0)) then
                recogibles = recogibles + 1
            end
        end

        if ST.recogiendoTodo then
            UI.btnRecogerTodo:SetText("Detener")
        elseif recogibles > 0 then
            UI.btnRecogerTodo:SetText(string.format("Recoger todo (%d)", recogibles))
        else
            UI.btnRecogerTodo:SetText("Recoger todo")
        end
        Habilitar(UI.btnRecogerTodo, recogibles > 0 or ST.recogiendoTodo)

        local tieneSel = ST.sel ~= nil
        local money, cod, hasItem, canReply, wasReturned, isGM = 0, 0, 0, false, false, false
        if tieneSel then
            local _, _, _, _, m, c, _, hi, _, wr, _, cr, gm = GetInboxHeaderInfo(ST.sel)
            money = m or 0
            cod = c or 0
            hasItem = hi or 0
            wasReturned = wr
            canReply = cr
            isGM = gm
        end

        if cod > 0 then
            UI.btnRecoger:SetText("Pagar C.O.D.")
        elseif money > 0 and hasItem > 0 then
            UI.btnRecoger:SetText("Recoger todo")
        elseif money > 0 then
            UI.btnRecoger:SetText("Recoger oro")
        elseif hasItem > 0 then
            UI.btnRecoger:SetText("Recoger objetos")
        else
            UI.btnRecoger:SetText("Recoger")
        end

        Habilitar(UI.btnRecoger, tieneSel and (money > 0 or hasItem > 0))
        Habilitar(UI.btnResponder, tieneSel and canReply ~= false and not isGM)
        Habilitar(UI.btnDevolver, tieneSel and not wasReturned and not isGM and (hasItem > 0 or money > 0))
        local puedeBorrar = tieneSel and (not InboxItemCanDelete or InboxItemCanDelete(ST.sel))
        Habilitar(UI.btnBorrar, puedeBorrar)
    else
        local para = UI.sendParaEB:GetText() or ""
        local asunto = UI.sendAsuntoEB:GetText() or ""
        local adj = 0
        for i = 1, MAX_ATTACH do
            if GetSendMailItem(i) then adj = adj + 1 end
        end
        local importe = LeerDineroInputs()
        local coste = GetSendMailPrice and GetSendMailPrice() or 30
        local dineroJugador = (GetMoney and GetMoney()) or 0
        local totalRequerido = coste + (ST.modoDinero == "SEND" and importe or 0)
        local saldoOk = dineroJugador >= totalRequerido
        local puedeEnviar = (not ST.enviando) and saldoOk and (para ~= "") and (asunto ~= "" or adj > 0 or importe > 0)

        if ST.enviando then
            UI.btnEnviarCorreo:SetText("Enviando...")
        else
            UI.btnEnviarCorreo:SetText(saldoOk and "Enviar correo" or "Oro insuficiente")
        end
        Habilitar(UI.btnEnviarCorreo, puedeEnviar)
        Habilitar(UI.btnLimpiarEnvio, not ST.enviando)
    end
end

-- Mantiene la pestaña interna de MailFrame sincronizada con la nuestra:
-- Blizzard solo permite adjuntar y enviar objetos cuando SendMailFrame
-- esta activo (Tab 2).
local function ActivarTabBlizzard(codigo)
    local boton = _G["MailFrameTab" .. tostring(codigo)]
    if boton and type(MailFrameTab_OnClick) == "function" then
        pcall(MailFrameTab_OnClick, boton, codigo)
    end
    if _G.MailFrame and type(PanelTemplates_SetTab) == "function" then
        pcall(PanelTemplates_SetTab, _G.MailFrame, codigo)
    end
    if codigo == 2 then
        if InboxFrame and InboxFrame.Hide then pcall(InboxFrame.Hide, InboxFrame) end
        if SendMailFrame and SendMailFrame.Show then pcall(SendMailFrame.Show, SendMailFrame) end
        if type(SetSendMailShowing) == "function" then pcall(SetSendMailShowing, true) end
        if type(SendMailFrame_Update) == "function" then pcall(SendMailFrame_Update) end
    else
        if SendMailFrame and SendMailFrame.Hide then pcall(SendMailFrame.Hide, SendMailFrame) end
        if InboxFrame and InboxFrame.Show then pcall(InboxFrame.Show, InboxFrame) end
        if type(SetSendMailShowing) == "function" then pcall(SetSendMailShowing, false) end
    end
end

local function CambiarTab(tab)
    UI.recientesMenu:Hide()
    UI.recientesCatcher:Hide()
    ST.pickerAbierto = false
    if UI.pickerScrollCtrl then
        UI.pickerScrollCtrl:Resetear()
    end
    UI.picker:Hide()
    ST.tab = tab
    local esInbox = (tab == "INBOX")
    ActivarTabBlizzard(esInbox and 1 or 2)
    if esInbox then
        UI.inboxIzq:Show(); UI.inboxDer:Show()
        UI.sendIzq:Hide();  UI.sendDer:Hide()
        UI.btnRecoger:Show(); UI.btnResponder:Show(); UI.btnDevolver:Show(); UI.btnBorrar:Show()
        UI.btnEnviarCorreo:Hide(); UI.btnLimpiarEnvio:Hide()
    else
        UI.inboxIzq:Hide(); UI.inboxDer:Hide()
        UI.sendIzq:Show();  UI.sendDer:Show()
        UI.btnRecoger:Hide(); UI.btnResponder:Hide(); UI.btnDevolver:Hide(); UI.btnBorrar:Hide()
        UI.btnEnviarCorreo:Show(); UI.btnLimpiarEnvio:Show()
    end
    Actualizar()
end

function Actualizar()
    if not frame:IsShown() then return end
    UI.dineroTexto:SetText(FormatearDinero(GetMoney and GetMoney() or 0))
    if ST.tab == "INBOX" then
        ConstruirInbox()
        ActualizarDetalle()
    else
        ActualizarEnviar()
    end
    ActualizarBotones()
end

UI.tabInbox:SetScript("OnClick", function() TraerAlFrente(); Sonido("igCharacterInfoTab"); CambiarTab("INBOX") end)
UI.tabSend:SetScript("OnClick", function() TraerAlFrente(); Sonido("igCharacterInfoTab"); CambiarTab("SEND") end)

UI.btnRecoger:SetScript("OnClick", function()
    TraerAlFrente()
    if not ST.sel then return end
    RecogerCorreoDirecto(ST.sel)
end)

UI.btnResponder:SetScript("OnClick", function()
    TraerAlFrente()
    if not ST.sel then return end
    Sonido("igMainMenuOptionCheckBoxOn")
    local _, _, sender, subject = GetInboxHeaderInfo(ST.sel)
    CambiarTab("SEND")
    UI.sendParaEB:SetText(sender or "")
    UI.sendAsuntoEB:SetText("RE: " .. (subject or ""))
    UI.sendCuerpoEB:SetFocus()
end)

UI.btnDevolver:SetScript("OnClick", function()
    TraerAlFrente()
    if ST.sel and ReturnInboxItem then
        Sonido("igMainMenuOptionCheckBoxOn")
        ReturnInboxItem(ST.sel)
    end
end)

UI.btnBorrar:SetScript("OnClick", function()
    TraerAlFrente()
    if ST.sel and DeleteInboxItem then
        Sonido("igMainMenuOptionCheckBoxOn")
        DeleteInboxItem(ST.sel)
    end
end)

local function LimpiarFormularioEnvio()
    ST.enviando = false
    ST.enviandoTimer = 0
    if ClearSendMail then pcall(ClearSendMail) end
    UI.sendParaEB:SetText("")
    UI.sendAsuntoEB:SetText("")
    UI.sendCuerpoEB:SetText("")
    UI.sendOroEB:SetText("")
    UI.sendPlataEB:SetText("")
    UI.sendCobreEB:SetText("")
    ST.modoDinero = "SEND"
    Actualizar()
end

UI.btnLimpiarEnvio:SetScript("OnClick", function()
    TraerAlFrente()
    Sonido("igMainMenuOptionCheckBoxOn")
    LimpiarFormularioEnvio()
end)

UI.btnEnviarCorreo:SetScript("OnClick", function()
    TraerAlFrente()
    if ST.enviando then return end
    local para = UI.sendParaEB:GetText() or ""
    if para == "" then return end
    local asunto = UI.sendAsuntoEB:GetText() or ""
    if asunto == "" then asunto = "Sin asunto" end
    local cuerpo = UI.sendCuerpoEB:GetText() or ""

    ActivarTabBlizzard(2)
    local importe = LeerDineroInputs()
    if SetSendMailCOD then SetSendMailCOD(0) end
    if SetSendMailMoney then SetSendMailMoney(0) end
    if importe > 0 then
        if ST.modoDinero == "COD" then
            if SetSendMailCOD then SetSendMailCOD(importe) end
        else
            if SetSendMailMoney then SetSendMailMoney(importe) end
        end
    end
    GuardarDestinatarioReciente(para)

    if SendMail then
        ST.enviando = true
        ST.enviandoTimer = 4.0
        ActualizarBotones()
        local ok, err = pcall(SendMail, para, asunto, cuerpo)
        if not ok then
            ST.enviando = false
            ST.enviandoTimer = 0
            ActualizarBotones()
            if C and C.Print then
                C.Print("|cffff6a5a[Correo] No se pudo enviar:|r " .. tostring(err))
            end
        end
    end
end)

frame:SetScript("OnUpdate", function(_, elapsed)
    local dt = elapsed or 0
    if ST.enviando then
        ST.enviandoTimer = ST.enviandoTimer - dt
        if ST.enviandoTimer <= 0 then
            ST.enviando = false
            ST.enviandoTimer = 0
            ActualizarBotones()
        end
    end
    if not ST.pendienteActualizar then return end
    ST.timerActualizar = ST.timerActualizar - dt
    if ST.timerActualizar <= 0 then
        ST.pendienteActualizar = false
        Actualizar()
    end
end)

local blizzard = _G.MailFrame

local function OcultarBlizzard()
    if not ST.habilitado then return end
    if not blizzard then blizzard = _G.MailFrame end
    if not blizzard then return end
    blizzard.capriOculto = true
    blizzard:SetAlpha(0)
    blizzard:EnableMouse(false)
    blizzard:ClearAllPoints()
    blizzard:SetPoint("TOPLEFT", UIParent, "TOPLEFT", -9999, 9999)
end

local function RestaurarBlizzard()
    if not blizzard then blizzard = _G.MailFrame end
    if not blizzard then return end
    blizzard.capriOculto = false
    blizzard:SetAlpha(1)
    blizzard:EnableMouse(true)
    blizzard:ClearAllPoints()
    blizzard:SetPoint("TOPLEFT", UIParent, "TOPLEFT", 16, -116)
end

local function EngancharBlizzard()
    if not blizzard or blizzard.capriCorreoEnganchado then return end
    blizzard.capriCorreoEnganchado = true
    local antiguoShow = blizzard.Show
    blizzard.Show = function(self)
        antiguoShow(self)
        if self.capriOculto then
            self:SetAlpha(0)
            self:EnableMouse(false)
            self:ClearAllPoints()
            self:SetPoint("TOPLEFT", UIParent, "TOPLEFT", -9999, 9999)
        end
    end
    local antiguoSetPoint = blizzard.SetPoint
    blizzard.SetPoint = function(self, ...)
        if self.capriOculto then
            return antiguoSetPoint(self, "TOPLEFT", UIParent, "TOPLEFT", -9999, 9999)
        end
        return antiguoSetPoint(self, ...)
    end
end
EngancharBlizzard()

local function AplicarHabilitado()
    ST.habilitado = not (type(CaprimedinaUIDB) == "table" and CaprimedinaUIDB.enableCorreo == false)
    if ST.habilitado then
        if blizzard and blizzard:IsShown() then
            OcultarBlizzard()
            frame:Show()
            TraerAlFrente()
            Actualizar()
        end
    else
        DetenerRecogerTodo()
        RestaurarBlizzard()
        ST.cerrando = true
        frame:Hide()
        ST.cerrando = false
    end
end
C.CorreoAplicar = AplicarHabilitado

local ev = CreateFrame("Frame")
ev:RegisterEvent("VARIABLES_LOADED")
ev:RegisterEvent("MAIL_SHOW")
ev:RegisterEvent("MAIL_CLOSED")
ev:RegisterEvent("MAIL_INBOX_UPDATE")
ev:RegisterEvent("MAIL_SEND_INFO_UPDATE")
ev:RegisterEvent("MAIL_SEND_SUCCESS")
ev:RegisterEvent("MAIL_FAILED")
ev:RegisterEvent("CLOSE_INBOX_ITEM")
ev:RegisterEvent("PLAYER_MONEY")
ev:RegisterEvent("BAG_UPDATE")
ev:RegisterEvent("ITEM_UNLOCKED")
ev:RegisterEvent("UI_ERROR_MESSAGE")

local function SolicitarActualizacion()
    if not frame:IsShown() then return end
    ST.pendienteActualizar = true
    ST.timerActualizar = 0.06
end

ev:SetScript("OnEvent", function(_, evento, arg1)
    if evento == "VARIABLES_LOADED" then
        AplicarHabilitado()
        return
    end
    if not ST.habilitado then return end

    if evento == "MAIL_SHOW" then
        if not blizzard then
            blizzard = _G.MailFrame
            EngancharBlizzard()
        end
        OcultarBlizzard()
        ST.sel = nil
        ST.filtro = "ALL"
        ST.resetScroll = true
        ST.pickerAbierto = false
        ST.enviando = false
        ST.enviandoTimer = 0
        ST.pendienteActualizar = false
        if UI.pickerScrollCtrl then
            UI.pickerScrollCtrl:Resetear()
        end
        UI.picker:Hide()
        UI.recientesMenu:Hide()
        UI.recientesCatcher:Hide()
        frame:Show()
        CambiarTab("INBOX")
        TraerAlFrente()
        if CheckInbox then CheckInbox() end
    elseif evento == "MAIL_CLOSED" then
        DetenerRecogerTodo()
        UI.recientesMenu:Hide()
        UI.recientesCatcher:Hide()
        ST.pickerAbierto = false
        if UI.pickerScrollCtrl then
            UI.pickerScrollCtrl:Resetear()
        end
        UI.picker:Hide()
        ST.enviando = false
        ST.enviandoTimer = 0
        ST.pendienteActualizar = false
        ST.cerrando = true
        frame:Hide()
        ST.cerrando = false
    elseif evento == "MAIL_SEND_SUCCESS" then
        -- Igual que el correo original de Blizzard (que reproduce el sonido
        -- nativo igAbiliityPageTurn en su propio frame): limpia el formulario,
        -- vuelve a la bandeja de entrada y actualiza el buzon.
        LimpiarFormularioEnvio()
        CambiarTab("INBOX")
        if CheckInbox then CheckInbox() end
    elseif evento == "MAIL_FAILED" then
        ST.enviando = false
        ST.enviandoTimer = 0
        if frame:IsShown() then
            Actualizar()
        end
    elseif evento == "UI_ERROR_MESSAGE" then
        if ST.recogiendoTodo and arg1 and _G.ERR_INV_FULL and arg1 == _G.ERR_INV_FULL then
            DetenerRecogerTodo()
        end
    elseif evento == "MAIL_INBOX_UPDATE" or evento == "MAIL_SEND_INFO_UPDATE" or evento == "CLOSE_INBOX_ITEM" then
        if frame:IsShown() then
            Actualizar()
        end
    elseif evento == "PLAYER_MONEY" or evento == "BAG_UPDATE" or evento == "ITEM_UNLOCKED" then
        SolicitarActualizacion()
    end
end)

frame:SetScript("OnShow", function()
    if CaprimedinaUIDB and CaprimedinaUIDB.correoPos then
        local pos = CaprimedinaUIDB.correoPos
        frame:ClearAllPoints()
        frame:SetPoint(pos.p or "CENTER", UIParent, pos.rp or "CENTER", pos.x or 0, pos.y or 0)
    end
    OcultarBlizzard()
    TraerAlFrente()
end)

frame:SetScript("OnHide", function()
    DetenerRecogerTodo()
    UI.recientesMenu:Hide()
    UI.recientesCatcher:Hide()
    ST.pickerAbierto = false
    if UI.pickerScrollCtrl then
        UI.pickerScrollCtrl:Resetear()
    end
    UI.picker:Hide()
    frame:SetFrameStrata("DIALOG")
    if not ST.cerrando and CloseMail then
        pcall(CloseMail)
    end
end)

C.Correo = {
    frame = frame,
    Actualizar = Actualizar,
}