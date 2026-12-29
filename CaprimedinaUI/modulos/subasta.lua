local _G = _G or getfenv(0)
local unpack = _G.unpack or _G.table.unpack
local C = _G.CapriUI

local M = C.BAG_MEDIA
local T = C.media
local CrearBorde9 = C.CrearBorde9
local ColocarBorde9 = C.ColocarBorde9
local StyleLeatherButton = C.StyleLeatherButton
local SetOutlineFont = C.SetOutlineFont
local NormalizarTexto = C.NormalizarTexto or function(s) return string.lower(tostring(s or "")) end

local W, H         = 980, 620
local TOP_H        = 68
local PAD          = 22
local LEFT_W       = 510
local RIGHT_W      = 410
local ROW_H        = 54
local SCROLL_W     = 22
local SCROLL_BTN_H = 24
local EDGE_PX      = 2

local ORO         = { 0.86, 0.70, 0.36 }
local ORO_CLARO   = { 1.00, 0.90, 0.65 }
local TEXTO       = { 0.94, 0.90, 0.82 }
local TEXTO_SUAVE = { 0.70, 0.64, 0.54 }
local ROJO        = { 0.95, 0.38, 0.30 }
local VERDE       = { 0.45, 0.90, 0.45 }
local BLANCO      = { 1.00, 1.00, 1.00 }

local UI = {}
local ST = {
    tab = "BROWSE",
    sel = nil,
    pagina = 0,
    catIdx = 0,
    subCatIdx = 0,
    invTypeIdx = 0,
    catNombre = nil,
    subCatNombre = nil,
    invTypeNombre = nil,
    calidadMin = -1,
    soloUsables = false,
    ordenPrecio = "CHEAPEST",
    resetScroll = false,
    cerrando = false,
    habilitado = true,
    sellDur = 2,
    sellStack = 1,
    sellCount = 1,
    ultimoSellItem = nil,
    ultimoScanSellItem = nil,
    pendienteScanSell = nil,
    pendienteScanSellPag = nil,
    sellScanPage = 0,
    sellScanBuscando = false,
    sellScanResultados = {},
    pendienteBusqueda = nil,
    sellMinUnit = 0,
    sellAvgUnit = 0,
    sellUnitRef = 0,
    precioManualSet = false,
    actualizandoInputs = false,
    mochilaAbierta = false,
    confirmData = nil,
    menuTipo = nil,
    listH = 302,
    pendienteActualizar = false,
    timerActualizar = 0,
}

local TIEMPOS = {
    [1] = "Queda poco (<30m)",
    [2] = "Queda medio (30m-2h)",
    [3] = "Queda largo (2h-12h)",
    [4] = "Queda mucho (12h-48h)",
}

local ORDENES_COMPRA = {
    { key = "CHEAPEST",    nombre = "Más barato a más caro" },
    { key = "EXPENSIVE",   nombre = "Más caro a más barato" },
    { key = "BUYOUT_ONLY", nombre = "Solo compra directa" },
    { key = "BID_ASC",     nombre = "Puja más barata" },
}

local CALIDADES_COMPRA = {
    { val = -1, label = "Todas las calidades", corto = "Calidad: Todas" },
    { val = 1,  label = "|cffffffffComún o superior|r", corto = "Común+" },
    { val = 2,  label = "|cff1eff00Poco común (Verde)|r", corto = "Poco común+" },
    { val = 3,  label = "|cff0070ddRaro (Azul)|r", corto = "Raro+" },
    { val = 4,  label = "|cffa335eeÉpico (Morado)|r", corto = "Épico+" },
}

local Actualizar, ConstruirLista, ActualizarDetalle, ActualizarVender, ActualizarBotones
local RefrescarMercadoVenta, ConsultarPreciosVenta, MostrarMochilaVenta
local CerrarMenu, AbrirMenu, EjecutarBusqueda, ActualizarControlesCategoria

local function Sonido(id)
    if PlaySound and id then
        pcall(PlaySound, id)
    end
end

local scanTip = CreateFrame("GameTooltip", "CapriSubastaScanTooltip", nil, "GameTooltipTemplate")
scanTip:SetOwner(UIParent, "ANCHOR_NONE")

local function ColorHex(r, g, b)
    r = math.floor((r or 1) * 255 + 0.5)
    g = math.floor((g or 1) * 255 + 0.5)
    b = math.floor((b or 1) * 255 + 0.5)
    return string.format("|cff%02x%02x%02x", r, g, b)
end

local function ExtraerTooltipSubasta(tipo, idx)
    if not tipo or not idx or not scanTip then return {} end

    scanTip:SetOwner(UIParent, "ANCHOR_NONE")
    scanTip:ClearLines()

    local ok = false
    if scanTip.SetAuctionItem then
        ok = pcall(scanTip.SetAuctionItem, scanTip, tipo, idx)
    end
    if not ok then
        scanTip:Hide()
        return {}
    end

    local lineas = {}
    local total = scanTip:NumLines() or 0
    for i = 2, total do
        local fs = _G["CapriSubastaScanTooltipTextLeft" .. i]
        if fs then
            local txt = fs:GetText()
            if txt and txt ~= "" then
                local low = string.lower(txt)
                local ignorar = string.find(low, "precio de venta", 1, true)
                    or string.find(low, "sell price", 1, true)
                    or string.find(low, "nivel de objeto", 1, true)
                    or string.find(low, "item level", 1, true)
                if not ignorar then
                    local r, g, b = fs:GetTextColor()
                    lineas[#lineas + 1] = ColorHex(r, g, b) .. txt .. "|r"
                    if #lineas >= 4 then
                        break
                    end
                end
            end
        end
    end

    scanTip:Hide()
    return lineas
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
    if not f or f._capriSubFrente or not f.HookScript then return end
    f._capriSubFrente = true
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

local function Texto(parent, tam, color)
    local fs = parent:CreateFontString(nil, "OVERLAY")
    SetOutlineFont(fs, tam)
    fs:SetTextColor(unpack(color or TEXTO))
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
        return compacto and "—" or "0|TInterface\\MoneyFrame\\UI-CopperIcon:12:12:0:0|t"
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

local function CrearGrupoMoneda(parent, x, y, onChange)
    local holder = CreateFrame("Frame", nil, parent)
    holder:SetPoint("TOPLEFT", x, y)
    holder:SetSize(276, 30)

    local oroBox, oroEB = CrearInput(holder, 86, 30, 6, true)
    oroBox:SetPoint("TOPLEFT", 0, 0)
    local oroI = holder:CreateTexture(nil, "OVERLAY")
    oroI:SetTexture("Interface\\MoneyFrame\\UI-GoldIcon")
    oroI:SetSize(14, 14)
    oroI:SetPoint("LEFT", oroBox, "RIGHT", 4, 0)

    local plataBox, plataEB = CrearInput(holder, 56, 30, 2, true)
    plataBox:SetPoint("LEFT", oroI, "RIGHT", 8, 0)
    local plataI = holder:CreateTexture(nil, "OVERLAY")
    plataI:SetTexture("Interface\\MoneyFrame\\UI-SilverIcon")
    plataI:SetSize(14, 14)
    plataI:SetPoint("LEFT", plataBox, "RIGHT", 4, 0)

    local cobreBox, cobreEB = CrearInput(holder, 56, 30, 2, true)
    cobreBox:SetPoint("LEFT", plataI, "RIGHT", 8, 0)
    local cobreI = holder:CreateTexture(nil, "OVERLAY")
    cobreI:SetTexture("Interface\\MoneyFrame\\UI-CopperIcon")
    cobreI:SetSize(14, 14)
    cobreI:SetPoint("LEFT", cobreBox, "RIGHT", 4, 0)

    if onChange then
        oroEB:SetScript("OnTextChanged", onChange)
        plataEB:SetScript("OnTextChanged", onChange)
        cobreEB:SetScript("OnTextChanged", onChange)
    end

    return {
        frame = holder,
        oro = oroEB,
        plata = plataEB,
        cobre = cobreEB,
        Show = function() holder:Show() end,
        Hide = function() holder:Hide() end,
        Set = function(cobreTotal)
            ST.actualizandoInputs = true
            cobreTotal = math.max(0, math.floor(tonumber(cobreTotal) or 0))
            oroEB:SetText(tostring(math.floor(cobreTotal / 10000)))
            plataEB:SetText(tostring(math.floor((cobreTotal % 10000) / 100)))
            cobreEB:SetText(tostring(cobreTotal % 100))
            ST.actualizandoInputs = false
        end,
        Get = function()
            local g = tonumber(oroEB:GetText()) or 0
            local s = tonumber(plataEB:GetText()) or 0
            local c = tonumber(cobreEB:GetText()) or 0
            return math.max(0, g * 10000 + s * 100 + c)
        end,
    }
end

local function ObtenerSubcategorias(classIdx)
    local res = {}
    if not classIdx or classIdx <= 0 or not GetAuctionItemSubClasses then
        return res
    end
    local lista = { GetAuctionItemSubClasses(classIdx) }
    for idx, nombre in ipairs(lista) do
        if type(nombre) == "string" and nombre ~= "" then
            res[#res + 1] = {
                idx = idx,
                nombre = nombre,
            }
        end
    end
    return res
end

local function ObtenerRanurasSubcategoria(classIdx, subCatIdx)
    local res = {}
    if not classIdx or classIdx <= 0 or not subCatIdx or subCatIdx <= 0 or not GetAuctionInvTypes then
        return res
    end
    local raw = { GetAuctionInvTypes(classIdx, subCatIdx) }
    if #raw == 0 then
        return res
    end
    local paso = (type(raw[2]) == "number" or type(raw[2]) == "boolean") and 2 or 1
    local slotIdx = 0
    for i = 1, #raw, paso do
        local token = raw[i]
        if type(token) == "string" and token ~= "" then
            slotIdx = slotIdx + 1
            local nombre = _G[token]
            if type(nombre) ~= "string" or nombre == "" then
                nombre = token
            end
            res[#res + 1] = {
                idx = slotIdx,
                token = token,
                nombre = nombre,
            }
        end
    end
    return res
end

local frame = CreateFrame("Frame", "CapriSubastaFrame", UIParent)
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
tinsert(UISpecialFrames, "CapriSubastaFrame")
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
        _G.CapriUIState.dragOwner = "subasta"
    end
    frame:StartMoving()
end)
banda:SetScript("OnDragStop", function()
    frame:StopMovingOrSizing()
    if _G.CapriUIState and _G.CapriUIState.dragOwner == "subasta" then
        _G.CapriUIState.dragging = false
        _G.CapriUIState.dragOwner = nil
    end
    if type(CaprimedinaUIDB) == "table" then
        local p, _, rp, x, y = frame:GetPoint(1)
        CaprimedinaUIDB.subastaPos = { p = p, rp = rp, x = x, y = y }
    end
end)

UI.portraitFrame = CreateFrame("Frame", nil, banda)
UI.portraitFrame:SetSize(48, 48)
UI.portraitFrame:SetPoint("LEFT", banda, "LEFT", 14, 0)
AplicarMarco(UI.portraitFrame, 0.72, 0.58, 0.30, 1, 0.05, 0.05, 0.05, 1)

UI.portraitTex = UI.portraitFrame:CreateTexture(nil, "ARTWORK")
UI.portraitTex:SetPoint("TOPLEFT", EDGE_PX, -EDGE_PX)
UI.portraitTex:SetPoint("BOTTOMRIGHT", -EDGE_PX, EDGE_PX)

UI.portraitFallback = UI.portraitFrame:CreateTexture(nil, "ARTWORK")
UI.portraitFallback:SetPoint("TOPLEFT", EDGE_PX, -EDGE_PX)
UI.portraitFallback:SetPoint("BOTTOMRIGHT", -EDGE_PX, EDGE_PX)
UI.portraitFallback:SetTexture("Interface\\Icons\\INV_Misc_Coin_02")
UI.portraitFallback:SetTexCoord(0.08, 0.92, 0.08, 0.92)
UI.portraitFallback:Hide()

local glowTop = banda:CreateTexture(nil, "BACKGROUND")
glowTop:SetTexture(T .. "glow")
glowTop:SetPoint("CENTER", UI.portraitFrame, "CENTER", 0, 0)
glowTop:SetSize(78, 78)
glowTop:SetVertexColor(0.88, 0.70, 0.30, 0.22)

UI.titulo = Texto(banda, 21, ORO_CLARO)
UI.titulo:SetPoint("TOPLEFT", UI.portraitFrame, "TOPRIGHT", 12, -3)
UI.titulo:SetText("Casa de Subastas")

UI.subtitulo = Texto(banda, 12, TEXTO_SUAVE)
UI.subtitulo:SetPoint("TOPLEFT", UI.titulo, "BOTTOMLEFT", 0, -3)
UI.subtitulo:SetText("Compra y vende objetos fácilmente")

UI.btnCerrar = Boton(banda, "X", 32, 32, true)
UI.btnCerrar:SetPoint("TOPRIGHT", -12, -16)
UI.btnCerrar:SetScript("OnClick", function() frame:Hide() end)

local moneyPill = CreateFrame("Frame", nil, banda)
moneyPill:SetPoint("RIGHT", UI.btnCerrar, "LEFT", -12, 0)
moneyPill:SetSize(244, 32)
AplicarMarco(moneyPill, 0.54, 0.48, 0.34, 1, 0.06, 0.06, 0.06, 1)

local moneyLbl = Texto(moneyPill, 11, ORO)
moneyLbl:SetPoint("LEFT", 12, 0)
moneyLbl:SetText("Oro")

UI.dineroTexto = Texto(moneyPill, 13, BLANCO)
UI.dineroTexto:SetPoint("RIGHT", -12, 0)
UI.dineroTexto:SetJustifyH("RIGHT")

UI.tabBrowse = Boton(frame, "Comprar", 148, 32, false)
UI.tabBrowse:SetPoint("TOPLEFT", PAD, -(TOP_H + 8))
SetOutlineFont(UI.tabBrowse.text, 13)

UI.tabBids = Boton(frame, "Mis pujas", 162, 32, false)
UI.tabBids:SetPoint("LEFT", UI.tabBrowse, "RIGHT", 8, 0)
SetOutlineFont(UI.tabBids.text, 13)

UI.tabOwner = Boton(frame, "Mis ventas", 162, 32, false)
UI.tabOwner:SetPoint("LEFT", UI.tabBids, "RIGHT", 8, 0)
SetOutlineFont(UI.tabOwner.text, 13)

UI.tabSell = Boton(frame, "Vender", 148, 32, false)
UI.tabSell:SetPoint("LEFT", UI.tabOwner, "RIGHT", 8, 0)
SetOutlineFont(UI.tabSell.text, 13)

UI.filtroBar = Panel(frame, PAD, 116, W - PAD * 2, 84)

-- Fila 1 de filtros: Nombre + Categoría + Subcategoría + Ranura + Buscar + Limpiar
local nomBox, nomEB = CrearInput(UI.filtroBar, 230, 32, 63, false)
nomBox:SetPoint("TOPLEFT", 8, -8)
UI.nomEB = nomEB
nomEB:SetPoint("RIGHT", -24, 3)

UI.nomPH = Texto(nomBox, 11, TEXTO_SUAVE)
UI.nomPH:SetPoint("LEFT", 8, 0)
UI.nomPH:SetText("Buscar objeto...")

UI.btnClearSearch = CreateFrame("Button", nil, nomBox)
UI.btnClearSearch:SetSize(20, 20)
UI.btnClearSearch:SetPoint("RIGHT", -4, 0)
local clearTxt = Texto(UI.btnClearSearch, 11, TEXTO_SUAVE)
clearTxt:SetPoint("CENTER", 0, 0)
clearTxt:SetText("x")
UI.btnClearSearch:Hide()
UI.btnClearSearch:SetScript("OnClick", function()
    nomEB:SetText("")
    nomEB:ClearFocus()
    ST.resetScroll = true
    if ST.tab == "BROWSE" then
        ConstruirLista()
        ActualizarDetalle()
    end
end)

nomEB:SetScript("OnTextChanged", function(self)
    local txt = self:GetText() or ""
    if txt ~= "" then
        UI.nomPH:Hide()
        UI.btnClearSearch:Show()
    else
        UI.nomPH:Show()
        UI.btnClearSearch:Hide()
    end
end)

UI.btnCat = Boton(UI.filtroBar, "Todas las categorías", 178, 32, false)
UI.btnCat:SetPoint("LEFT", nomBox, "RIGHT", 6, 0)
SetOutlineFont(UI.btnCat.text, 11)

UI.btnSubCat = Boton(UI.filtroBar, "Subcategoría", 178, 32, false)
UI.btnSubCat:SetPoint("LEFT", UI.btnCat, "RIGHT", 6, 0)
SetOutlineFont(UI.btnSubCat.text, 11)

UI.btnInvType = Boton(UI.filtroBar, "Ranura", 160, 32, false)
UI.btnInvType:SetPoint("LEFT", UI.btnSubCat, "RIGHT", 6, 0)
SetOutlineFont(UI.btnInvType.text, 11)

UI.btnBuscar = Boton(UI.filtroBar, "Buscar", 110, 32, true)
UI.btnBuscar:SetPoint("LEFT", UI.btnInvType, "RIGHT", 6, 0)
SetOutlineFont(UI.btnBuscar.text, 12)

UI.btnLimpiarFiltros = Boton(UI.filtroBar, "X", 32, 32, false)
UI.btnLimpiarFiltros:SetPoint("LEFT", UI.btnBuscar, "RIGHT", 6, 0)
SetOutlineFont(UI.btnLimpiarFiltros.text, 11)

-- Fila 2 de filtros: Calidad + Solo usables + Orden + Rango de nivel + Ruta activa
UI.btnCalidad = Boton(UI.filtroBar, "Calidad: Todas", 156, 32, false)
UI.btnCalidad:SetPoint("TOPLEFT", 8, -46)
SetOutlineFont(UI.btnCalidad.text, 11)

UI.btnUsables = Boton(UI.filtroBar, "Solo usables", 106, 32, false)
UI.btnUsables:SetPoint("LEFT", UI.btnCalidad, "RIGHT", 6, 0)
SetOutlineFont(UI.btnUsables.text, 11)

UI.btnOrden = Boton(UI.filtroBar, "Más barato a más caro", 186, 32, false)
UI.btnOrden:SetPoint("LEFT", UI.btnUsables, "RIGHT", 6, 0)
SetOutlineFont(UI.btnOrden.text, 11)

local lblNivel = Texto(UI.filtroBar, 11, ORO)
lblNivel:SetPoint("LEFT", UI.btnOrden, "RIGHT", 10, 0)
lblNivel:SetText("Nivel:")

local minNivelBox, minNivelEB = CrearInput(UI.filtroBar, 46, 32, 3, true)
minNivelBox:SetPoint("LEFT", lblNivel, "RIGHT", 6, 0)
minNivelEB:ClearAllPoints()
minNivelEB:SetPoint("TOPLEFT", 5, -3)
minNivelEB:SetPoint("BOTTOMRIGHT", -5, 3)
minNivelEB:SetJustifyH("CENTER")
UI.minNivelEB = minNivelEB

UI.minNivelPH = Texto(minNivelBox, 11, TEXTO_SUAVE)
UI.minNivelPH:SetPoint("CENTER", 0, 0)
UI.minNivelPH:SetText("Mín")

local lblNivelSep = Texto(UI.filtroBar, 12, TEXTO_SUAVE)
lblNivelSep:SetPoint("LEFT", minNivelBox, "RIGHT", 4, 0)
lblNivelSep:SetText("-")

local maxNivelBox, maxNivelEB = CrearInput(UI.filtroBar, 46, 32, 3, true)
maxNivelBox:SetPoint("LEFT", lblNivelSep, "RIGHT", 4, 0)
maxNivelEB:ClearAllPoints()
maxNivelEB:SetPoint("TOPLEFT", 5, -3)
maxNivelEB:SetPoint("BOTTOMRIGHT", -5, 3)
maxNivelEB:SetJustifyH("CENTER")
UI.maxNivelEB = maxNivelEB

UI.btnBuscarMochila = Boton(UI.filtroBar, "De mochila", 128, 32, true)
UI.btnBuscarMochila:SetPoint("TOPRIGHT", -8, -46)
SetOutlineFont(UI.btnBuscarMochila.text, 11)

UI.maxNivelPH = Texto(maxNivelBox, 11, TEXTO_SUAVE)
UI.maxNivelPH:SetPoint("CENTER", 0, 0)
UI.maxNivelPH:SetText("Máx")

local function ActualizarVisualNivel(box, eb, ph)
    local val = tonumber(eb:GetText() or "")
    if val and val > 0 then
        ph:Hide()
        if not eb:HasFocus() then
            ColorearMarco(box, 0.86, 0.70, 0.36, 0.98)
        end
    else
        if (eb:GetText() or "") ~= "" then
            ph:Hide()
        else
            ph:Show()
        end
        if not eb:HasFocus() then
            ColorearMarco(box, 0.52, 0.40, 0.22, 0.96)
        end
    end
end

local function ObtenerRangoNivel()
    local minLvl = tonumber(UI.minNivelEB and UI.minNivelEB:GetText() or "")
    local maxLvl = tonumber(UI.maxNivelEB and UI.maxNivelEB:GetText() or "")

    if not minLvl or minLvl <= 0 then minLvl = nil end
    if not maxLvl or maxLvl <= 0 then maxLvl = nil end

    if minLvl and maxLvl and minLvl > maxLvl then
        minLvl, maxLvl = maxLvl, minLvl
        if UI.minNivelEB then UI.minNivelEB:SetText(tostring(minLvl)) end
        if UI.maxNivelEB then UI.maxNivelEB:SetText(tostring(maxLvl)) end
    end

    return minLvl, maxLvl
end

minNivelEB:SetScript("OnTextChanged", function(self)
    ActualizarVisualNivel(minNivelBox, self, UI.minNivelPH)
    if ActualizarControlesCategoria then ActualizarControlesCategoria() end
end)
minNivelEB:SetScript("OnEditFocusLost", function(self)
    ActualizarVisualNivel(minNivelBox, self, UI.minNivelPH)
end)
minNivelEB:SetScript("OnEnterPressed", function(self)
    self:ClearFocus()
    EjecutarBusqueda(0)
end)
minNivelEB:SetScript("OnTabPressed", function()
    maxNivelEB:SetFocus()
end)

maxNivelEB:SetScript("OnTextChanged", function(self)
    ActualizarVisualNivel(maxNivelBox, self, UI.maxNivelPH)
    if ActualizarControlesCategoria then ActualizarControlesCategoria() end
end)
maxNivelEB:SetScript("OnEditFocusLost", function(self)
    ActualizarVisualNivel(maxNivelBox, self, UI.maxNivelPH)
end)
maxNivelEB:SetScript("OnEnterPressed", function(self)
    self:ClearFocus()
    EjecutarBusqueda(0)
end)
maxNivelEB:SetScript("OnTabPressed", function()
    self:ClearFocus()
end)

UI.filtroRutaTxt = Texto(UI.filtroBar, 11, TEXTO_SUAVE)
UI.filtroRutaTxt:SetPoint("LEFT", maxNivelBox, "RIGHT", 10, 0)
UI.filtroRutaTxt:SetPoint("RIGHT", -10, 0)
UI.filtroRutaTxt:SetJustifyH("RIGHT")
UI.filtroRutaTxt:SetText("Filtro: Todas las categorías")

function ActualizarControlesCategoria()
    local subs = ObtenerSubcategorias(ST.catIdx)
    local tieneSubs = (ST.catIdx and ST.catIdx > 0 and #subs > 0)

    if ST.catIdx and ST.catIdx > 0 then
        UI.btnCat:SetText(ST.catNombre or "Categoría")
        ColorearMarco(UI.btnCat, 0.94, 0.76, 0.36, 1)
        UI.btnCat:SetBackdropColor(0.24, 0.19, 0.10, 1)
        UI.btnCat.text:SetTextColor(unpack(ORO_CLARO))
    else
        UI.btnCat:SetText("Todas las categorías")
        ColorearMarco(UI.btnCat, 0.46, 0.45, 0.44, 1)
        UI.btnCat:SetBackdropColor(0.14, 0.14, 0.15, 1)
        UI.btnCat.text:SetTextColor(unpack(TEXTO))
    end

    if tieneSubs then
        Habilitar(UI.btnSubCat, true)
        if ST.subCatIdx and ST.subCatIdx > 0 then
            UI.btnSubCat:SetText(ST.subCatNombre or "Subcategoría")
            ColorearMarco(UI.btnSubCat, 0.94, 0.76, 0.36, 1)
            UI.btnSubCat:SetBackdropColor(0.24, 0.19, 0.10, 1)
            UI.btnSubCat.text:SetTextColor(unpack(ORO_CLARO))
        else
            UI.btnSubCat:SetText("Todas las subcategorías")
            ColorearMarco(UI.btnSubCat, 0.46, 0.45, 0.44, 1)
            UI.btnSubCat:SetBackdropColor(0.14, 0.14, 0.15, 1)
            UI.btnSubCat.text:SetTextColor(unpack(TEXTO))
        end
    else
        ST.subCatIdx = 0
        ST.subCatNombre = nil
        Habilitar(UI.btnSubCat, false)
        UI.btnSubCat:SetText("Subcategoría")
        ColorearMarco(UI.btnSubCat, 0.38, 0.37, 0.36, 1)
        UI.btnSubCat:SetBackdropColor(0.10, 0.10, 0.10, 1)
        UI.btnSubCat.text:SetTextColor(unpack(TEXTO_SUAVE))
    end

    local ranuras = ObtenerRanurasSubcategoria(ST.catIdx, ST.subCatIdx)
    local tieneRanuras = (tieneSubs and ST.subCatIdx and ST.subCatIdx > 0 and #ranuras > 0)

    if tieneRanuras then
        Habilitar(UI.btnInvType, true)
        if ST.invTypeIdx and ST.invTypeIdx > 0 then
            UI.btnInvType:SetText(ST.invTypeNombre or "Ranura")
            ColorearMarco(UI.btnInvType, 0.94, 0.76, 0.36, 1)
            UI.btnInvType:SetBackdropColor(0.24, 0.19, 0.10, 1)
            UI.btnInvType.text:SetTextColor(unpack(ORO_CLARO))
        else
            UI.btnInvType:SetText("Todas las ranuras")
            ColorearMarco(UI.btnInvType, 0.46, 0.45, 0.44, 1)
            UI.btnInvType:SetBackdropColor(0.14, 0.14, 0.15, 1)
            UI.btnInvType.text:SetTextColor(unpack(TEXTO))
        end
    else
        ST.invTypeIdx = 0
        ST.invTypeNombre = nil
        Habilitar(UI.btnInvType, false)
        UI.btnInvType:SetText("Ranura")
        ColorearMarco(UI.btnInvType, 0.38, 0.37, 0.36, 1)
        UI.btnInvType:SetBackdropColor(0.10, 0.10, 0.10, 1)
        UI.btnInvType.text:SetTextColor(unpack(TEXTO_SUAVE))
    end

    if UI.filtroRutaTxt then
        local minLvl, maxLvl = ObtenerRangoNivel()
        local nivelTxt = nil
        if minLvl and maxLvl then
            nivelTxt = string.format("Nv. %d-%d", minLvl, maxLvl)
        elseif minLvl then
            nivelTxt = string.format("Nv. %d+", minLvl)
        elseif maxLvl then
            nivelTxt = string.format("Nv. 1-%d", maxLvl)
        end

        if ST.catIdx and ST.catIdx > 0 then
            local ruta = { ST.catNombre or "Categoría" }
            if ST.subCatIdx and ST.subCatIdx > 0 and ST.subCatNombre then
                ruta[#ruta + 1] = ST.subCatNombre
            end
            if ST.invTypeIdx and ST.invTypeIdx > 0 and ST.invTypeNombre then
                ruta[#ruta + 1] = ST.invTypeNombre
            end
            if nivelTxt then
                ruta[#ruta + 1] = nivelTxt
            end
            UI.filtroRutaTxt:SetText("Filtro: " .. table.concat(ruta, " > "))
            UI.filtroRutaTxt:SetTextColor(unpack(ORO_CLARO))
        elseif nivelTxt then
            UI.filtroRutaTxt:SetText("Filtro: " .. nivelTxt)
            UI.filtroRutaTxt:SetTextColor(unpack(ORO_CLARO))
        else
            UI.filtroRutaTxt:SetText("Filtro: Todas las categorías")
            UI.filtroRutaTxt:SetTextColor(unpack(TEXTO_SUAVE))
        end
    end
end

UI.menuCatcher = CreateFrame("Button", nil, frame)
UI.menuCatcher:SetAllPoints()
UI.menuCatcher:SetFrameLevel(frame:GetFrameLevel() + 30)
UI.menuCatcher:Hide()
UI.menuCatcher:SetScript("OnClick", function() CerrarMenu() end)

UI.menu = CreateFrame("Frame", nil, frame)
UI.menu:SetSize(250, 220)
UI.menu:SetFrameLevel(frame:GetFrameLevel() + 35)
AplicarMarco(UI.menu, 0.86, 0.70, 0.36, 1, 0.03, 0.022, 0.015, 0.98)
UI.menu:Hide()
UI.menuFilas = {}

UI.menuScroll = CreateFrame("ScrollFrame", nil, UI.menu)
UI.menuScroll:SetPoint("TOPLEFT", 4, -4)
UI.menuScroll:SetSize(242, 212)

UI.menuHija = CreateFrame("Frame", nil, UI.menuScroll)
UI.menuHija:SetSize(242, 1)
UI.menuScroll:SetScrollChild(UI.menuHija)

UI.menuScrollCtrl = CrearScrollTactil(UI.menu, UI.menuScroll, UI.menuHija, 28 * 2)

function CerrarMenu()
    ST.menuTipo = nil
    if UI.menuScrollCtrl then
        UI.menuScrollCtrl:Resetear()
    end
    UI.menu:Hide()
    UI.menuCatcher:Hide()
end

function AbrirMenu(tipo, anchorBtn, items)
    if ST.menuTipo == tipo and UI.menu:IsShown() then
        CerrarMenu()
        return
    end
    Sonido("igMainMenuOptionCheckBoxOn")
    ST.menuTipo = tipo
    UI.menu:ClearAllPoints()
    UI.menu:SetPoint("TOPLEFT", anchorBtn, "BOTTOMLEFT", 0, -2)

    local maxVisibles = 10
    local necesitaScroll = #items > maxVisibles
    local filasVisibles = math.min(maxVisibles, math.max(1, #items))
    local h = filasVisibles * 28 + 8
    local w = math.max(220, anchorBtn:GetWidth())
    UI.menu:SetSize(w, h)

    local scrollW = necesitaScroll and (w - 8 - SCROLL_W - 6) or (w - 8)
    local viewH = h - 8
    UI.menuScroll:SetSize(scrollW, viewH)
    UI.menuHija:SetWidth(scrollW)

    for i, item in ipairs(items) do
        local b = UI.menuFilas[i]
        if not b then
            b = CreateFrame("Button", nil, UI.menuHija)
            b:SetHeight(26)
            b:RegisterForClicks("AnyUp")
            ConectarFrente(b)
            UI.menuScrollCtrl:ConectarElemento(b)
            b.hl = b:CreateTexture(nil, "HIGHLIGHT")
            b.hl:SetAllPoints()
            b.hl:SetTexture("Interface\\Buttons\\WHITE8X8")
            b.hl:SetVertexColor(1, 0.82, 0.36, 0.16)
            b.txt = Texto(b, 12, TEXTO)
            b.txt:SetPoint("LEFT", 10, 0)
            b.txt:SetPoint("RIGHT", -8, 0)
            b.txt:SetJustifyH("LEFT")
            UI.menuFilas[i] = b
        end
        b:SetWidth(scrollW)
        b:ClearAllPoints()
        b:SetPoint("TOPLEFT", 0, -(i - 1) * 28)
        b.txt:SetText(item.label)
        b:SetScript("OnClick", function()
            if UI.menuScrollCtrl:DebeIgnorarClick() then return end
            Sonido("igMainMenuOptionCheckBoxOn")
            item.onPick()
            CerrarMenu()
        end)
        b:Show()
    end
    for i = #items + 1, #UI.menuFilas do
        UI.menuFilas[i]:Hide()
    end

    local totalH = math.max(1, #items * 28)
    UI.menuScrollCtrl:ActualizarLayout(totalH, viewH, true)

    UI.menuCatcher:Show()
    UI.menu:Show()
end

UI.panelIzq = Panel(frame, PAD, 206, LEFT_W, 348)
UI.panelDer = Panel(frame, PAD + LEFT_W + 16, 206, RIGHT_W, 348)

local LIST_W = LEFT_W - (8 + 6 + SCROLL_W + 8)
local LIST_H = 348 - 46

UI.lista = CreateFrame("ScrollFrame", nil, UI.panelIzq)
UI.lista:SetPoint("TOPLEFT", 8, -8)
UI.lista:SetSize(LIST_W, LIST_H)

UI.listaHija = CreateFrame("Frame", nil, UI.lista)
UI.listaHija:SetSize(LIST_W, 1)
UI.lista:SetScrollChild(UI.listaHija)

UI.listScroll = CrearScrollTactil(UI.panelIzq, UI.lista, UI.listaHija, ROW_H * 1.5)

UI.listaVacia = Texto(UI.panelIzq, 14, TEXTO_SUAVE)
UI.listaVacia:SetPoint("CENTER", UI.lista, "CENTER", 0, 0)
UI.listaVacia:SetText("Pulsa Buscar para ver los objetos en venta")
UI.listaVacia:Hide()

UI.btnAntPag = Boton(UI.panelIzq, "< Anterior", 98, 28, false)
UI.btnAntPag:SetPoint("BOTTOMLEFT", 10, 7)
UI.btnSigPag = Boton(UI.panelIzq, "Siguiente >", 102, 28, false)
UI.btnSigPag:SetPoint("BOTTOMRIGHT", -10, 7)
UI.pagTexto = Texto(UI.panelIzq, 12, TEXTO_SUAVE)
UI.pagTexto:SetPoint("CENTER", UI.panelIzq, "BOTTOM", 0, 21)
UI.pagTexto:SetText("Página 1")

UI.ownerResumen = Texto(UI.panelIzq, 12, ORO_CLARO)
UI.ownerResumen:SetPoint("CENTER", UI.panelIzq, "BOTTOM", 0, 21)
UI.ownerResumen:Hide()

local function PedirConfirmacion(mensaje, tipo, idx, monto)
    ST.confirmData = { tipo = tipo, idx = idx, monto = monto }
    StaticPopup_Show("CAPRI_SUBASTA_CONFIRMAR", mensaje)
    for i = 1, 4 do
        local p = _G["StaticPopup" .. i]
        if p and p:IsShown() then
            pcall(p.SetFrameStrata, p, "FULLSCREEN_DIALOG")
            pcall(p.Raise, p)
        end
    end
end

local function ListaActualTipo()
    if ST.tab == "BIDS" then return "bidder"
    elseif ST.tab == "OWNER" then return "owner"
    else return "list" end
end

local function EjecutarCompraRapida(idx)
    if not idx then return end
    local tipo = ListaActualTipo()
    if tipo == "owner" then return end
    local name, _, count, _, _, _, minBid, minInc, buyout, bidAmt = GetAuctionItemInfo(tipo, idx)
    if not name then return end
    if buyout and buyout > 0 then
        PedirConfirmacion(
            string.format("¿Comprar %s%s por %s?", name, (count and count > 1) and (" x" .. count) or "", FormatearDinero(buyout)),
            tipo, idx, buyout
        )
    else
        local minReq = (bidAmt and bidAmt > 0) and (bidAmt + (minInc or 0)) or (minBid or 0)
        if minReq > 0 then
            PedirConfirmacion(
                string.format("¿Pujar %s por %s%s?", FormatearDinero(minReq), name, (count and count > 1) and (" x" .. count) or ""),
                tipo, idx, minReq
            )
        end
    end
end

UI.filas = {}
local function CrearFila()
    local fila = CreateFrame("Button", nil, UI.listaHija)
    fila:SetSize(LIST_W, ROW_H - 4)
    fila:RegisterForClicks("AnyUp")
    ConectarFrente(fila)
    UI.listScroll:ConectarElemento(fila)

    AplicarMarco(fila, 0.38, 0.29, 0.16, 0.85, 0.07, 0.055, 0.04, 0.94)

    fila.icono = Icono(fila, 40)
    fila.icono:SetPoint("LEFT", 6, 0)

    fila.cnt = Texto(fila.icono, 11, ORO_CLARO)
    fila.cnt:SetPoint("BOTTOMRIGHT", -2, 2)

    fila.nombre = Texto(fila, 13, ORO_CLARO)
    fila.nombre:SetPoint("TOPLEFT", fila.icono, "TOPRIGHT", 8, -3)
    fila.nombre:SetWidth(LIST_W - 205)
    fila.nombre:SetJustifyH("LEFT")

    fila.sub = Texto(fila, 11, TEXTO_SUAVE)
    fila.sub:SetPoint("BOTTOMLEFT", fila.icono, "BOTTOMRIGHT", 8, 3)
    fila.sub:SetWidth(LIST_W - 205)
    fila.sub:SetJustifyH("LEFT")

    fila.compra = Texto(fila, 12, ORO_CLARO)
    fila.compra:SetPoint("TOPRIGHT", -8, -5)
    fila.compra:SetJustifyH("RIGHT")

    fila.extra = Texto(fila, 10, TEXTO_SUAVE)
    fila.extra:SetPoint("BOTTOMRIGHT", -8, 5)
    fila.extra:SetJustifyH("RIGHT")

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
        if UI.listScroll:DebeIgnorarClick() then return end
        if not self.aucIndex then return end

        local tipo = ListaActualTipo()
        if IsShiftKeyDown and IsShiftKeyDown() and GetAuctionItemLink and ChatEdit_InsertLink then
            local link = GetAuctionItemLink(tipo, self.aucIndex)
            if link and ChatEdit_InsertLink(link) then
                return
            end
        end

        if btn == "RightButton" then
            ST.sel = self.aucIndex
            for _, f in ipairs(UI.filas) do
                f:Marcar(f.aucIndex == ST.sel)
            end
            ActualizarDetalle()
            ActualizarBotones()
            EjecutarCompraRapida(self.aucIndex)
            return
        end

        if ST.sel == self.aucIndex and tipo ~= "owner" then
            EjecutarCompraRapida(self.aucIndex)
            return
        end

        Sonido("igMainMenuOptionCheckBoxOn")
        ST.sel = self.aucIndex
        for _, f in ipairs(UI.filas) do
            f:Marcar(f.aucIndex == ST.sel)
        end
        ActualizarDetalle()
        ActualizarBotones()
    end)

    fila:SetScript("OnEnter", function(self)
        if UI.listScroll.arrastrando then return end
        if not self.aucIndex then return end
        local tipo = ListaActualTipo()
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        if GameTooltip.SetAuctionItem then
            GameTooltip:SetAuctionItem(tipo, self.aucIndex)
        end
        GameTooltip:Show()
    end)
    fila:SetScript("OnLeave", function() GameTooltip:Hide() end)

    return fila
end

UI.detSin = Texto(UI.panelDer, 14, TEXTO_SUAVE)
UI.detSin:SetPoint("CENTER", 0, 0)
UI.detSin:SetText("Toca un objeto de la lista\npara ver sus estadísticas y pujar")

UI.detIcono = Icono(UI.panelDer, 50)
UI.detIcono:SetPoint("TOPLEFT", 14, -14)
UI.detIconoBtn = CreateFrame("Button", nil, UI.detIcono)
UI.detIconoBtn:SetAllPoints()
UI.detIconoBtn:SetScript("OnClick", function()
    if not ST.sel then return end
    local tipo = ListaActualTipo()
    if IsShiftKeyDown and IsShiftKeyDown() and GetAuctionItemLink and ChatEdit_InsertLink then
        local link = GetAuctionItemLink(tipo, ST.sel)
        if link then ChatEdit_InsertLink(link) end
    end
end)
UI.detIconoBtn:SetScript("OnEnter", function(self)
    if not ST.sel then return end
    local tipo = ListaActualTipo()
    GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
    if GameTooltip.SetAuctionItem then GameTooltip:SetAuctionItem(tipo, ST.sel) end
    GameTooltip:Show()
end)
UI.detIconoBtn:SetScript("OnLeave", function() GameTooltip:Hide() end)

UI.detNombre = Texto(UI.panelDer, 16, ORO_CLARO)
UI.detNombre:SetPoint("TOPLEFT", 74, -12)
UI.detNombre:SetWidth(RIGHT_W - 90)
UI.detNombre:SetJustifyH("LEFT")

UI.detSub = Texto(UI.panelDer, 11, TEXTO_SUAVE)
UI.detSub:SetPoint("TOPLEFT", 74, -36)
UI.detSub:SetWidth(RIGHT_W - 90)
UI.detSub:SetJustifyH("LEFT")

UI.detBagsCount = Texto(UI.panelDer, 10, VERDE)
UI.detBagsCount:SetPoint("TOPLEFT", 74, -52)
UI.detBagsCount:SetWidth(RIGHT_W - 90)
UI.detBagsCount:SetJustifyH("LEFT")

UI.detPrecioBox = CreateFrame("Frame", nil, UI.panelDer)
UI.detPrecioBox:SetPoint("TOPLEFT", 14, -70)
UI.detPrecioBox:SetSize(RIGHT_W - 28, 82)
AplicarMarco(UI.detPrecioBox, 0.45, 0.35, 0.18, 0.94, 0.05, 0.04, 0.03, 0.90)

UI.detPrecioTxt = Texto(UI.detPrecioBox, 12, TEXTO)
UI.detPrecioTxt:SetPoint("TOPLEFT", 12, -7)
UI.detPrecioTxt:SetWidth(RIGHT_W - 52)
UI.detPrecioTxt:SetJustifyH("LEFT")
UI.detPrecioTxt:SetSpacing(2)

UI.detStatsBox = CreateFrame("Frame", nil, UI.panelDer)
UI.detStatsBox:SetPoint("TOPLEFT", 14, -158)
UI.detStatsBox:SetSize(RIGHT_W - 28, 66)
AplicarMarco(UI.detStatsBox, 0.38, 0.30, 0.16, 0.90, 0.04, 0.032, 0.024, 0.82)

UI.detStatsTxt = Texto(UI.detStatsBox, 11, TEXTO)
UI.detStatsTxt:SetPoint("TOPLEFT", 10, -6)
UI.detStatsTxt:SetWidth(RIGHT_W - 48)
UI.detStatsTxt:SetJustifyH("LEFT")
UI.detStatsTxt:SetSpacing(2)

UI.btnPujar = Boton(UI.panelDer, "Pujar", 184, 38, false)
UI.btnPujar:SetPoint("BOTTOMLEFT", 14, 12)

UI.btnComprar = Boton(UI.panelDer, "Comprar ya", 188, 38, true)
UI.btnComprar:SetPoint("BOTTOMRIGHT", -14, 12)

UI.btnCancelarSub = Boton(UI.panelDer, "Cancelar venta", 230, 38, false)
UI.btnCancelarSub:SetPoint("BOTTOM", 0, 12)
UI.btnCancelarSub:Hide()

UI.bidMoneda = CrearGrupoMoneda(UI.panelDer, 14, -274)
UI.bidMoneda.frame:ClearAllPoints()
UI.bidMoneda.frame:SetPoint("BOTTOMLEFT", 14, 56)

UI.btnBidMin = Boton(UI.panelDer, "+Mín", 96, 30, false)
UI.btnBidMin:SetPoint("LEFT", UI.bidMoneda.frame, "RIGHT", 10, 0)
SetOutlineFont(UI.btnBidMin.text, 11)

UI.lblTuPuja = Texto(UI.panelDer, 11, ORO)
UI.lblTuPuja:SetPoint("BOTTOMLEFT", UI.bidMoneda.frame, "TOPLEFT", 0, 4)
UI.lblTuPuja:SetText("Tu puja (toca +Mín para subir):")

UI.sellIzq = Panel(frame, PAD, 116, LEFT_W, 438)
UI.sellDer = Panel(frame, PAD + LEFT_W + 16, 116, RIGHT_W, 438)
UI.sellIzq:Hide()
UI.sellDer:Hide()

local sellMktTitle = Texto(UI.sellIzq, 13, ORO)
sellMktTitle:SetPoint("TOPLEFT", 14, -14)
sellMktTitle:SetText("Precios (más barato a más caro)")

UI.btnSellScan = Boton(UI.sellIzq, "Actualizar", 88, 28, false)
UI.btnSellScan:SetPoint("TOPRIGHT", -12, -10)
SetOutlineFont(UI.btnSellScan.text, 11)

UI.btnAbrirMochila = Boton(UI.sellIzq, "Elegir de mochila", 156, 28, true)
UI.btnAbrirMochila:SetPoint("RIGHT", UI.btnSellScan, "LEFT", -8, 0)
SetOutlineFont(UI.btnAbrirMochila.text, 12)

UI.sellConsejoBox = CreateFrame("Frame", nil, UI.sellIzq)
UI.sellConsejoBox:SetPoint("TOPLEFT", 12, -46)
UI.sellConsejoBox:SetSize(LEFT_W - 24, 66)
AplicarMarco(UI.sellConsejoBox, 0.48, 0.68, 0.30, 0.94, 0.06, 0.08, 0.04, 0.92)

UI.sellConsejoTxt = Texto(UI.sellConsejoBox, 12, TEXTO)
UI.sellConsejoTxt:SetPoint("TOPLEFT", 10, -8)
UI.sellConsejoTxt:SetWidth(LEFT_W - 44)
UI.sellConsejoTxt:SetJustifyH("LEFT")
UI.sellConsejoTxt:SetText("Pulsa «Elegir de mochila» para seleccionar un objeto y ver a qué mejor precio venderlo.")

local btnW3 = math.floor((LEFT_W - 40) / 3)
UI.btnSellUndercut = Boton(UI.sellIzq, "Vender más barato", btnW3, 28, true)
UI.btnSellUndercut:SetPoint("TOPLEFT", 12, -118)
SetOutlineFont(UI.btnSellUndercut.text, 11)

UI.btnSellMatch = Boton(UI.sellIzq, "Igualar mínimo", btnW3, 28, false)
UI.btnSellMatch:SetPoint("LEFT", UI.btnSellUndercut, "RIGHT", 8, 0)
SetOutlineFont(UI.btnSellMatch.text, 11)

UI.btnSellAvg = Boton(UI.sellIzq, "Precio promedio", btnW3, 28, false)
UI.btnSellAvg:SetPoint("LEFT", UI.btnSellMatch, "RIGHT", 8, 0)
SetOutlineFont(UI.btnSellAvg.text, 11)

local lblListaComp = Texto(UI.sellIzq, 11, TEXTO_SUAVE)
lblListaComp:SetPoint("TOPLEFT", 14, -153)
lblListaComp:SetText("Otros jugadores vendiendo este objeto (toca una fila para mejorar su precio):")

local SELL_MKT_W = LEFT_W - (12 + 6 + SCROLL_W + 8)
local SELL_MKT_H = 438 - 182
local SELL_MKT_ROW = 42

UI.sellMktScroll = CreateFrame("ScrollFrame", nil, UI.sellIzq)
UI.sellMktScroll:SetPoint("TOPLEFT", 12, -170)
UI.sellMktScroll:SetSize(SELL_MKT_W, SELL_MKT_H)

UI.sellMktHija = CreateFrame("Frame", nil, UI.sellMktScroll)
UI.sellMktHija:SetSize(SELL_MKT_W, 1)
UI.sellMktScroll:SetScrollChild(UI.sellMktHija)

UI.sellMktScrollCtrl = CrearScrollTactil(UI.sellIzq, UI.sellMktScroll, UI.sellMktHija, SELL_MKT_ROW * 1.5)

UI.sellMktFilas = {}
local function CrearFilaMercadoVenta()
    local f = CreateFrame("Button", nil, UI.sellMktHija)
    f:SetSize(SELL_MKT_W, SELL_MKT_ROW - 2)
    f:RegisterForClicks("AnyUp")
    ConectarFrente(f)
    UI.sellMktScrollCtrl:ConectarElemento(f)

    AplicarMarco(f, 0.38, 0.29, 0.16, 0.85, 0.07, 0.055, 0.04, 0.94)

    f.nombre = Texto(f, 12, ORO_CLARO)
    f.nombre:SetPoint("TOPLEFT", 8, -4)
    f.nombre:SetWidth(SELL_MKT_W - 190)
    f.nombre:SetJustifyH("LEFT")

    f.sub = Texto(f, 10, TEXTO_SUAVE)
    f.sub:SetPoint("BOTTOMLEFT", 8, 4)
    f.sub:SetWidth(SELL_MKT_W - 190)
    f.sub:SetJustifyH("LEFT")

    f.der = Texto(f, 11, ORO_CLARO)
    f.der:SetPoint("TOPRIGHT", -8, -4)
    f.der:SetWidth(176)
    f.der:SetJustifyH("RIGHT")

    f.derSub = Texto(f, 10, TEXTO_SUAVE)
    f.derSub:SetPoint("BOTTOMRIGHT", -8, 4)
    f.derSub:SetWidth(176)
    f.derSub:SetJustifyH("RIGHT")

    f.hl = f:CreateTexture(nil, "HIGHLIGHT")
    f.hl:SetPoint("TOPLEFT", EDGE_PX, -EDGE_PX)
    f.hl:SetPoint("BOTTOMRIGHT", -EDGE_PX, EDGE_PX)
    f.hl:SetTexture("Interface\\Buttons\\WHITE8X8")
    f.hl:SetVertexColor(1, 0.85, 0.45, 0.12)

    f:SetScript("OnClick", function(self)
        TraerAlFrente()
        if UI.sellMktScrollCtrl:DebeIgnorarClick() then return end
        if not self.unitPrice or self.unitPrice <= 0 then return end
        Sonido("igMainMenuOptionCheckBoxOn")
        local ref = math.max(1, self.unitPrice - 1)
        ST.sellUnitRef = ref
        ST.precioManualSet = true
        local buy = math.max(1, ref * ST.sellStack)
        local bid = math.max(1, math.floor(buy * 0.90))
        UI.sellBuyMoneda.Set(buy)
        UI.sellBidMoneda.Set(bid)
        ActualizarVender()
    end)

    f:SetScript("OnEnter", function(self)
        if UI.sellMktScrollCtrl.arrastrando then return end
        if not self.aucIndex or ST.ultimoScanSellItem ~= ST.ultimoSellItem then return end
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        if GameTooltip.SetAuctionItem then
            GameTooltip:SetAuctionItem("list", self.aucIndex)
        end
        GameTooltip:Show()
    end)
    f:SetScript("OnLeave", function() GameTooltip:Hide() end)

    return f
end

UI.sellBagOverlay = CreateFrame("Frame", nil, UI.sellIzq)
UI.sellBagOverlay:SetAllPoints()
UI.sellBagOverlay:SetFrameLevel(UI.sellIzq:GetFrameLevel() + 20)
AplicarMarco(UI.sellBagOverlay, 0.86, 0.70, 0.36, 0.98, 0.03, 0.022, 0.014, 1)
UI.sellBagOverlay:EnableMouse(true)
UI.sellBagOverlay:Hide()
ConectarFrente(UI.sellBagOverlay)

local bagOvTitle = Texto(UI.sellBagOverlay, 13, ORO_CLARO)
bagOvTitle:SetPoint("TOPLEFT", 14, -14)
bagOvTitle:SetText("Tu mochila — toca un objeto para venderlo:")

UI.btnCerrarMochila = Boton(UI.sellBagOverlay, "Cerrar", 86, 28, false)
UI.btnCerrarMochila:SetPoint("TOPRIGHT", -12, -10)
SetOutlineFont(UI.btnCerrarMochila.text, 12)

local SELL_BAG_W = LEFT_W - (12 + 6 + SCROLL_W + 8)
local SELL_BAG_H = 438 - 58

UI.sellBagScroll = CreateFrame("ScrollFrame", nil, UI.sellBagOverlay)
UI.sellBagScroll:SetPoint("TOPLEFT", 12, -46)
UI.sellBagScroll:SetSize(SELL_BAG_W, SELL_BAG_H)

UI.sellBagHija = CreateFrame("Frame", nil, UI.sellBagScroll)
UI.sellBagHija:SetSize(SELL_BAG_W, 1)
UI.sellBagScroll:SetScrollChild(UI.sellBagHija)

UI.sellBagScrollCtrl = CrearScrollTactil(UI.sellBagOverlay, UI.sellBagScroll, UI.sellBagHija, 57 * 1.5)

UI.sellBagVacia = Texto(UI.sellBagOverlay, 13, TEXTO_SUAVE)
UI.sellBagVacia:SetPoint("CENTER", UI.sellBagScroll, "CENTER", 0, 0)
UI.sellBagVacia:SetText("No tienes objetos disponibles en tu mochila")
UI.sellBagVacia:Hide()

UI.sellBagSlots = {}
local function RefrescarMochilaVenta()
    if not UI.sellBagOverlay:IsShown() then return end
    local idx = 0
    for bag = 0, 4 do
        local slots = GetContainerNumSlots and GetContainerNumSlots(bag) or 0
        for slot = 1, slots do
            local tex, count, locked, quality = GetContainerItemInfo(bag, slot)
            if tex and not locked then
                idx = idx + 1
                local col = (idx - 1) % 8
                local row = math.floor((idx - 1) / 8)
                local b = UI.sellBagSlots[idx]
                if not b then
                    b = CreateFrame("Button", nil, UI.sellBagHija)
                    b:SetSize(50, 50)
                    b:RegisterForClicks("AnyUp")
                    ConectarFrente(b)
                    UI.sellBagScrollCtrl:ConectarElemento(b)
                    b.icono = Icono(b, 50)
                    b.icono:SetAllPoints()
                    b.cnt = Texto(b.icono, 12, ORO_CLARO)
                    b.cnt:SetPoint("BOTTOMRIGHT", -2, 2)
                    b.hl = b:CreateTexture(nil, "HIGHLIGHT")
                    b.hl:SetPoint("TOPLEFT", EDGE_PX, -EDGE_PX)
                    b.hl:SetPoint("BOTTOMRIGHT", -EDGE_PX, EDGE_PX)
                    b.hl:SetTexture("Interface\\Buttons\\WHITE8X8")
                    b.hl:SetVertexColor(1, 0.85, 0.45, 0.18)
                    b:SetScript("OnClick", function(self)
                        TraerAlFrente()
                        if UI.sellBagScrollCtrl:DebeIgnorarClick() then return end
                        if InCombatLockdown and InCombatLockdown() then return end
                        Sonido("igMainMenuOptionCheckBoxOn")
                        if ClearCursor then ClearCursor() end
                        PickupContainerItem(self.bag, self.slot)
                        if ClickAuctionSellItemButton then
                            ClickAuctionSellItemButton()
                        end
                        if ClearCursor then ClearCursor() end
                        MostrarMochilaVenta(false)
                    end)
                    b:SetScript("OnEnter", function(self)
                        if UI.sellBagScrollCtrl.arrastrando then return end
                        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
                        GameTooltip:SetBagItem(self.bag, self.slot)
                        GameTooltip:Show()
                    end)
                    b:SetScript("OnLeave", function() GameTooltip:Hide() end)
                    UI.sellBagSlots[idx] = b
                end
                b:ClearAllPoints()
                b:SetPoint("TOPLEFT", col * 57, -row * 57)
                b.bag = bag
                b.slot = slot
                b.icono.icon:SetTexture(tex)
                b.icono:SetCalidad(quality)
                b.cnt:SetText((count and count > 1) and tostring(count) or "")
                b:Show()
            end
        end
    end
    for i = idx + 1, #UI.sellBagSlots do
        UI.sellBagSlots[i]:Hide()
    end

    if idx == 0 then
        UI.sellBagVacia:Show()
    else
        UI.sellBagVacia:Hide()
    end

    local totalRows = math.ceil(idx / 8)
    local totalH = math.max(1, totalRows * 57)
    UI.sellBagScrollCtrl:ActualizarLayout(totalH, SELL_BAG_H, false)
end

function MostrarMochilaVenta(mostrar)
    local prev = ST.mochilaAbierta
    ST.mochilaAbierta = mostrar and true or false
    if ST.mochilaAbierta then
        if not prev then Sonido("igBackPackOpen") end
        UI.sellBagOverlay:Show()
        UI.sellBagScrollCtrl:Resetear()
        UI.sellBagScrollCtrl.slider:SetValue(0)
        UI.sellBagScroll:SetVerticalScroll(0)
        RefrescarMochilaVenta()
    else
        if prev then Sonido("igBackPackClose") end
        UI.sellBagScrollCtrl:Resetear()
        UI.sellBagOverlay:Hide()
    end
end

UI.btnAbrirMochila:SetScript("OnClick", function()
    TraerAlFrente()
    MostrarMochilaVenta(not ST.mochilaAbierta)
end)

UI.btnCerrarMochila:SetScript("OnClick", function()
    TraerAlFrente()
    MostrarMochilaVenta(false)
end)

UI.sellSlotBtn = CreateFrame("Button", nil, UI.sellDer)
UI.sellSlotBtn:SetSize(54, 54)
UI.sellSlotBtn:SetPoint("TOPLEFT", 14, -14)
UI.sellSlotBtn.icono = Icono(UI.sellSlotBtn, 54)
UI.sellSlotBtn.icono:SetAllPoints()
UI.sellSlotBtn.cnt = Texto(UI.sellSlotBtn.icono, 12, ORO_CLARO)
UI.sellSlotBtn.cnt:SetPoint("BOTTOMRIGHT", -2, 2)
UI.sellSlotBtn:SetScript("OnClick", function()
    TraerAlFrente()
    local hayObjeto = GetAuctionSellItemInfo and GetAuctionSellItemInfo()
    if not hayObjeto then
        MostrarMochilaVenta(true)
        return
    end
    if ClickAuctionSellItemButton then ClickAuctionSellItemButton() end
end)
UI.sellSlotBtn:SetScript("OnReceiveDrag", function()
    TraerAlFrente()
    if ClickAuctionSellItemButton then ClickAuctionSellItemButton() end
end)
UI.sellSlotBtn:SetScript("OnEnter", function(self)
    GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
    if GameTooltip.SetAuctionSellItem then GameTooltip:SetAuctionSellItem() end
    GameTooltip:Show()
end)
UI.sellSlotBtn:SetScript("OnLeave", function() GameTooltip:Hide() end)

UI.sellItemNombre = Texto(UI.sellDer, 16, ORO_CLARO)
UI.sellItemNombre:SetPoint("TOPLEFT", 78, -14)
UI.sellItemNombre:SetWidth(RIGHT_W - 94)
UI.sellItemNombre:SetJustifyH("LEFT")
UI.sellItemNombre:SetText("Ningún objeto elegido")

UI.sellItemInfo = Texto(UI.sellDer, 12, TEXTO_SUAVE)
UI.sellItemInfo:SetPoint("TOPLEFT", 78, -40)

local lblPila = Texto(UI.sellDer, 12, ORO)
lblPila:SetPoint("TOPLEFT", 14, -84)
lblPila:SetText("Por paquete:")

UI.btnPilaMenos = Boton(UI.sellDer, "-", 28, 28, false)
UI.btnPilaMenos:SetPoint("TOPLEFT", 104, -78)

UI.txtPila = Texto(UI.sellDer, 14, ORO_CLARO)
UI.txtPila:SetPoint("LEFT", UI.btnPilaMenos, "RIGHT", 8, 0)
UI.txtPila:SetWidth(26)
UI.txtPila:SetJustifyH("CENTER")
UI.txtPila:SetText("1")

UI.btnPilaMas = Boton(UI.sellDer, "+", 28, 28, false)
UI.btnPilaMas:SetPoint("LEFT", UI.txtPila, "RIGHT", 6, 0)

UI.btnPilaMax = Boton(UI.sellDer, "Max", 44, 28, false)
UI.btnPilaMax:SetPoint("LEFT", UI.btnPilaMas, "RIGHT", 6, 0)
SetOutlineFont(UI.btnPilaMax.text, 11)

local lblNumSub = Texto(UI.sellDer, 12, ORO)
lblNumSub:SetPoint("TOPLEFT", 14, -120)
lblNumSub:SetText("Paquetes:")

UI.btnLoteMenos = Boton(UI.sellDer, "-", 28, 28, false)
UI.btnLoteMenos:SetPoint("TOPLEFT", 104, -114)

UI.txtLotes = Texto(UI.sellDer, 14, ORO_CLARO)
UI.txtLotes:SetPoint("LEFT", UI.btnLoteMenos, "RIGHT", 8, 0)
UI.txtLotes:SetWidth(26)
UI.txtLotes:SetJustifyH("CENTER")
UI.txtLotes:SetText("1")

UI.btnLoteMas = Boton(UI.sellDer, "+", 28, 28, false)
UI.btnLoteMas:SetPoint("LEFT", UI.txtLotes, "RIGHT", 6, 0)

UI.btnLoteTodos = Boton(UI.sellDer, "Todos", 54, 28, false)
UI.btnLoteTodos:SetPoint("LEFT", UI.btnLoteMas, "RIGHT", 6, 0)
SetOutlineFont(UI.btnLoteTodos.text, 11)

local lblDur = Texto(UI.sellDer, 12, ORO)
lblDur:SetPoint("TOPLEFT", 14, -156)
lblDur:SetText("Duración:")

UI.btnDur12 = Boton(UI.sellDer, "12 horas", 88, 28, false)
UI.btnDur12:SetPoint("TOPLEFT", 92, -150)

UI.btnDur24 = Boton(UI.sellDer, "24 horas", 88, 28, false)
UI.btnDur24:SetPoint("LEFT", UI.btnDur12, "RIGHT", 8, 0)

UI.btnDur48 = Boton(UI.sellDer, "48 horas", 88, 28, false)
UI.btnDur48:SetPoint("LEFT", UI.btnDur24, "RIGHT", 8, 0)

local function OnCambioCompraVenta()
    if ST.actualizandoInputs then return end
    ST.precioManualSet = true
    local buy = UI.sellBuyMoneda.Get()
    if buy > 0 then
        ST.sellUnitRef = math.max(1, math.floor(buy / math.max(1, ST.sellStack)))
        UI.sellBidMoneda.Set(math.max(1, math.floor(buy * 0.90)))
    end
    ActualizarVender()
end

local function OnCambioPujaVenta()
    if ST.actualizandoInputs then return end
    ST.precioManualSet = true
    ActualizarVender()
end

local lblBuySell = Texto(UI.sellDer, 12, ORO)
lblBuySell:SetPoint("TOPLEFT", 14, -188)
lblBuySell:SetText("Precio de venta directo (por paquete):")
UI.sellBuyMoneda = CrearGrupoMoneda(UI.sellDer, 14, -206, OnCambioCompraVenta)

local lblBidSell = Texto(UI.sellDer, 12, TEXTO_SUAVE)
lblBidSell:SetPoint("TOPLEFT", 14, -246)
lblBidSell:SetText("Puja inicial mínima (por paquete):")
UI.sellBidMoneda = CrearGrupoMoneda(UI.sellDer, 14, -264, OnCambioPujaVenta)

UI.sellTotalGanancia = Texto(UI.sellDer, 13, ORO_CLARO)
UI.sellTotalGanancia:SetPoint("TOPLEFT", 14, -306)
UI.sellTotalGanancia:SetText("Ganancia total al vender: —")

UI.sellDeposito = Texto(UI.sellDer, 12, TEXTO_SUAVE)
UI.sellDeposito:SetPoint("TOPLEFT", 14, -330)
UI.sellDeposito:SetText("Costo de publicación: —")

UI.btnCrearSubasta = Boton(UI.sellDer, "Publicar subasta", RIGHT_W - 28, 40, true)
UI.btnCrearSubasta:SetPoint("BOTTOMLEFT", 14, 14)

UI.estadoTexto = Texto(frame, 12, TEXTO_SUAVE)
UI.estadoTexto:SetPoint("BOTTOMLEFT", PAD, 26)
UI.estadoTexto:SetText("Listo")

StaticPopupDialogs = StaticPopupDialogs or {}
StaticPopupDialogs["CAPRI_SUBASTA_CONFIRMAR"] = {
    text = "%s",
    button1 = "Sí, confirmar",
    button2 = "Cancelar",
    OnAccept = function()
        local d = ST.confirmData
        ST.confirmData = nil
        if d and PlaceAuctionBid then
            Sonido("LOOTWINDOWCOINSOUND")
            PlaceAuctionBid(d.tipo, d.idx, d.monto)
        end
    end,
    OnCancel = function() ST.confirmData = nil end,
    timeout = 0,
    whileDead = true,
    hideOnEscape = true,
}

function EjecutarBusqueda(pagina)
    if not QueryAuctionItems then return end
    local targetPag = math.max(0, pagina or 0)
    if CanSendAuctionQuery and not CanSendAuctionQuery("list") then
        ST.pendienteBusqueda = targetPag
        UI.estadoTexto:SetText("Esperando 1-2 segundos para enviar la búsqueda...")
        return
    end
    ST.pendienteBusqueda = nil
    ST.pagina = targetPag
    ST.sel = nil
    ST.resetScroll = true
    ST.ultimoScanSellItem = nil

    if SortAuctionClearSort and SortAuctionSetSort and SortAuctionApplySort then
        SortAuctionClearSort("list")
        if ST.ordenPrecio == "EXPENSIVE" then
            SortAuctionSetSort("list", "buyout", true)
        elseif ST.ordenPrecio == "BID_ASC" then
            SortAuctionSetSort("list", "bid", false)
        else
            SortAuctionSetSort("list", "buyout", false)
        end
        SortAuctionApplySort("list")
    end

    local nom = UI.nomEB:GetText() or ""
    local minLvl, maxLvl = ObtenerRangoNivel()
    local invTypeIdx = (ST.invTypeIdx and ST.invTypeIdx > 0) and ST.invTypeIdx or 0
    local classIdx = (ST.catIdx and ST.catIdx > 0) and ST.catIdx or 0
    local subCatIdx = (ST.subCatIdx and ST.subCatIdx > 0) and ST.subCatIdx or 0
    local minQual = (ST.calidadMin and ST.calidadMin >= 0) and ST.calidadMin or -1

    UI.estadoTexto:SetText("Buscando objetos en la subasta...")
    QueryAuctionItems(
        nom,
        minLvl,
        maxLvl,
        invTypeIdx,
        classIdx,
        subCatIdx,
        ST.pagina,
        ST.soloUsables and 1 or nil,
        minQual
    )
end

local function BuscarPorNombreItem(nombre)
    if not nombre or nombre == "" then return end
    if ST.tab ~= "BROWSE" and CambiarTab then
        CambiarTab("BROWSE")
    end
    UI.nomEB:SetText(nombre)
    UI.nomEB:ClearFocus()
    if UI.minNivelEB then UI.minNivelEB:SetText("") end
    if UI.maxNivelEB then UI.maxNivelEB:SetText("") end
    ST.catIdx = 0
    ST.subCatIdx = 0
    ST.invTypeIdx = 0
    ST.catNombre = nil
    ST.subCatNombre = nil
    ST.invTypeNombre = nil
    ST.calidadMin = -1
    ST.soloUsables = false
    if UI.btnCalidad then UI.btnCalidad:SetText("Calidad: Todas") end
    if ActualizarControlesCategoria then ActualizarControlesCategoria() end
    if ActualizarBotones then ActualizarBotones() end
    EjecutarBusqueda(0)
end

-- Selector tactil "De mochila" para buscar en Subasta (Android/Winlator)
UI.browseBagOverlay = CreateFrame("Frame", nil, frame)
UI.browseBagOverlay:SetSize(560, 420)
UI.browseBagOverlay:SetPoint("CENTER", frame, "CENTER", 0, -20)
UI.browseBagOverlay:SetFrameLevel(frame:GetFrameLevel() + 45)
AplicarMarco(UI.browseBagOverlay, 0.86, 0.70, 0.36, 0.98, 0.03, 0.022, 0.014, 0.98)
UI.browseBagOverlay:EnableMouse(true)
UI.browseBagOverlay:Hide()
ConectarFrente(UI.browseBagOverlay)

local bBagTitle = Texto(UI.browseBagOverlay, 14, ORO_CLARO)
bBagTitle:SetPoint("TOPLEFT", 16, -14)
bBagTitle:SetText("Toca un objeto de tu mochila para buscarlo:")

local btnCerrarBuscarBag = Boton(UI.browseBagOverlay, "Cerrar", 86, 30, false)
btnCerrarBuscarBag:SetPoint("TOPRIGHT", -12, -10)
SetOutlineFont(btnCerrarBuscarBag.text, 12)
btnCerrarBuscarBag:SetScript("OnClick", function()
    UI.browseBagOverlay:Hide()
end)

local B_BAG_W = 560 - (14 + 6 + SCROLL_W + 10)
local B_BAG_H = 420 - 60

UI.browseBagScroll = CreateFrame("ScrollFrame", nil, UI.browseBagOverlay)
UI.browseBagScroll:SetPoint("TOPLEFT", 14, -48)
UI.browseBagScroll:SetSize(B_BAG_W, B_BAG_H)

UI.browseBagHija = CreateFrame("Frame", nil, UI.browseBagScroll)
UI.browseBagHija:SetSize(B_BAG_W, 1)
UI.browseBagScroll:SetScrollChild(UI.browseBagHija)

UI.browseBagScrollCtrl = CrearScrollTactil(UI.browseBagOverlay, UI.browseBagScroll, UI.browseBagHija, 58 * 1.5)

UI.browseBagVacia = Texto(UI.browseBagOverlay, 13, TEXTO_SUAVE)
UI.browseBagVacia:SetPoint("CENTER", UI.browseBagScroll, "CENTER", 0, 0)
UI.browseBagVacia:SetText("No tienes objetos en la mochila")
UI.browseBagVacia:Hide()

UI.browseBagSlots = {}
local function RefrescarMochilaBuscar()
    local vistos = {}
    local idx = 0
    local cols = 8
    local step = 62
    for bag = 0, 4 do
        local slots = GetContainerNumSlots and GetContainerNumSlots(bag) or 0
        for slot = 1, slots do
            local tex, count, _, quality, _, _, link = GetContainerItemInfo(bag, slot)
            link = link or (GetContainerItemLink and GetContainerItemLink(bag, slot))
            if tex and link then
                local nombre = (GetItemInfo and GetItemInfo(link)) or string.match(link, "%[(.-)%]")
                local key = nombre and string.lower(nombre)
                if key and not vistos[key] then
                    vistos[key] = true
                    idx = idx + 1
                    local col = (idx - 1) % cols
                    local row = math.floor((idx - 1) / cols)
                    local b = UI.browseBagSlots[idx]
                    if not b then
                        b = CreateFrame("Button", nil, UI.browseBagHija)
                        b:SetSize(54, 54)
                        b:RegisterForClicks("AnyUp")
                        ConectarFrente(b)
                        UI.browseBagScrollCtrl:ConectarElemento(b)
                        b.icono = Icono(b, 54)
                        b.icono:SetAllPoints()
                        b.hl = b:CreateTexture(nil, "HIGHLIGHT")
                        b.hl:SetPoint("TOPLEFT", EDGE_PX, -EDGE_PX)
                        b.hl:SetPoint("BOTTOMRIGHT", -EDGE_PX, EDGE_PX)
                        b.hl:SetTexture("Interface\\Buttons\\WHITE8X8")
                        b.hl:SetVertexColor(1, 0.85, 0.45, 0.22)
                        b:SetScript("OnClick", function(self)
                            TraerAlFrente()
                            if UI.browseBagScrollCtrl:DebeIgnorarClick() then return end
                            if self._itemNombre then
                                Sonido("igMainMenuOptionCheckBoxOn")
                                UI.browseBagOverlay:Hide()
                                BuscarPorNombreItem(self._itemNombre)
                            end
                        end)
                        b:SetScript("OnEnter", function(self)
                            if UI.browseBagScrollCtrl.arrastrando then return end
                            GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
                            GameTooltip:SetBagItem(self.bag, self.slot)
                            GameTooltip:Show()
                        end)
                        b:SetScript("OnLeave", function() GameTooltip:Hide() end)
                        UI.browseBagSlots[idx] = b
                    end
                    b:ClearAllPoints()
                    b:SetPoint("TOPLEFT", col * step, -row * step)
                    b.bag = bag
                    b.slot = slot
                    b._itemNombre = nombre
                    b.icono.icon:SetTexture(tex)
                    b.icono:SetCalidad(quality)
                    b:Show()
                end
            end
        end
    end
    for i = idx + 1, #UI.browseBagSlots do
        UI.browseBagSlots[i]:Hide()
    end
    if idx == 0 then
        UI.browseBagVacia:Show()
        UI.browseBagHija:SetHeight(1)
    else
        UI.browseBagVacia:Hide()
        local totalRows = math.ceil(idx / cols)
        UI.browseBagHija:SetHeight(totalRows * step)
    end
    if UI.browseBagScrollCtrl.Actualizar then
        UI.browseBagScrollCtrl:Actualizar(true)
    end
end

UI.btnBuscarMochila:SetScript("OnClick", function()
    TraerAlFrente()
    Sonido("igMainMenuOptionCheckBoxOn")
    if UI.browseBagOverlay:IsShown() then
        UI.browseBagOverlay:Hide()
    else
        RefrescarMochilaBuscar()
        UI.browseBagOverlay:Show()
    end
end)

frame:HookScript("OnHide", function()
    if UI.browseBagOverlay then UI.browseBagOverlay:Hide() end
end)

-- Windows / PC: Shift + Click sobre un objeto de la mochila busca su nombre en la Subasta
if type(HandleModifiedItemClick) == "function" then
    hooksecurefunc("HandleModifiedItemClick", function(link)
        if not link or not frame:IsShown() then return end
        if not (IsShiftKeyDown and IsShiftKeyDown()) then return end
        -- Si el usuario esta escribiendo en el chat, dejar el comportamiento normal de link en chat
        if type(GetCurrentKeyBoardFocus) == "function" then
            local foc = GetCurrentKeyBoardFocus()
            if foc and foc ~= UI.nomEB and foc.GetName then
                local fn = foc:GetName()
                if fn and string.find(fn, "ChatFrame", 1, true) then return end
            end
        end
        if ST.tab == "BROWSE" or (UI.nomEB and UI.nomEB:HasFocus()) then
            local nombre = (GetItemInfo and GetItemInfo(link)) or string.match(link, "%[(.-)%]")
            if nombre and nombre ~= "" then
                BuscarPorNombreItem(nombre)
            end
        end
    end)
end

UI.btnBuscar:SetScript("OnClick", function()
    TraerAlFrente()
    Sonido("igMainMenuOptionCheckBoxOn")
    EjecutarBusqueda(0)
end)
nomEB:SetScript("OnEnterPressed", function(self)
    self:ClearFocus()
    EjecutarBusqueda(0)
end)

UI.btnLimpiarFiltros:SetScript("OnClick", function()
    TraerAlFrente()
    Sonido("igMainMenuOptionCheckBoxOn")
    UI.nomEB:SetText("")
    if UI.minNivelEB then UI.minNivelEB:SetText("") end
    if UI.maxNivelEB then UI.maxNivelEB:SetText("") end
    ST.catIdx = 0
    ST.subCatIdx = 0
    ST.invTypeIdx = 0
    ST.catNombre = nil
    ST.subCatNombre = nil
    ST.invTypeNombre = nil
    ST.calidadMin = -1
    ST.soloUsables = false
    ST.ordenPrecio = "CHEAPEST"
    UI.btnCalidad:SetText("Calidad: Todas")
    UI.btnOrden:SetText("Más barato a más caro")
    ActualizarBotones()
    if ST.tab == "BROWSE" then
        ST.resetScroll = true
        ConstruirLista()
        ActualizarDetalle()
    end
end)

UI.btnCat:SetScript("OnClick", function(self)
    TraerAlFrente()
    local items = {
        { label = "Todas las categorías", onPick = function()
            ST.catIdx = 0
            ST.subCatIdx = 0
            ST.invTypeIdx = 0
            ST.catNombre = nil
            ST.subCatNombre = nil
            ST.invTypeNombre = nil
            ActualizarControlesCategoria()
        end },
    }
    if GetAuctionItemClasses then
        local clases = { GetAuctionItemClasses() }
        for idx, nombre in ipairs(clases) do
            items[#items + 1] = {
                label = nombre,
                onPick = function()
                    ST.catIdx = idx
                    ST.catNombre = nombre
                    ST.subCatIdx = 0
                    ST.invTypeIdx = 0
                    ST.subCatNombre = nil
                    ST.invTypeNombre = nil
                    ActualizarControlesCategoria()
                end,
            }
        end
    end
    AbrirMenu("CAT", self, items)
end)

UI.btnSubCat:SetScript("OnClick", function(self)
    TraerAlFrente()
    if not ST.catIdx or ST.catIdx <= 0 then return end
    local subs = ObtenerSubcategorias(ST.catIdx)
    if #subs == 0 then return end

    local items = {
        { label = "Todas las subcategorías", onPick = function()
            ST.subCatIdx = 0
            ST.subCatNombre = nil
            ST.invTypeIdx = 0
            ST.invTypeNombre = nil
            ActualizarControlesCategoria()
        end },
    }
    for _, sub in ipairs(subs) do
        items[#items + 1] = {
            label = sub.nombre,
            onPick = function()
                ST.subCatIdx = sub.idx
                ST.subCatNombre = sub.nombre
                ST.invTypeIdx = 0
                ST.invTypeNombre = nil
                ActualizarControlesCategoria()
            end,
        }
    end
    AbrirMenu("SUBCAT", self, items)
end)

UI.btnInvType:SetScript("OnClick", function(self)
    TraerAlFrente()
    if not ST.catIdx or ST.catIdx <= 0 or not ST.subCatIdx or ST.subCatIdx <= 0 then return end
    local ranuras = ObtenerRanurasSubcategoria(ST.catIdx, ST.subCatIdx)
    if #ranuras == 0 then return end

    local items = {
        { label = "Todas las ranuras", onPick = function()
            ST.invTypeIdx = 0
            ST.invTypeNombre = nil
            ActualizarControlesCategoria()
        end },
    }
    for _, r in ipairs(ranuras) do
        items[#items + 1] = {
            label = r.nombre,
            onPick = function()
                ST.invTypeIdx = r.idx
                ST.invTypeNombre = r.nombre
                ActualizarControlesCategoria()
            end,
        }
    end
    AbrirMenu("INVTYPE", self, items)
end)

UI.btnCalidad:SetScript("OnClick", function(self)
    TraerAlFrente()
    local items = {}
    for _, q in ipairs(CALIDADES_COMPRA) do
        items[#items + 1] = {
            label = q.label,
            onPick = function()
                ST.calidadMin = q.val
                self:SetText(q.corto)
                ST.resetScroll = true
                if ST.tab == "BROWSE" then
                    ConstruirLista()
                    ActualizarDetalle()
                end
            end,
        }
    end
    AbrirMenu("QUAL", self, items)
end)

UI.btnUsables:SetScript("OnClick", function()
    TraerAlFrente()
    Sonido("igMainMenuOptionCheckBoxOn")
    ST.soloUsables = not ST.soloUsables
    ST.resetScroll = true
    ActualizarBotones()
    if ST.tab == "BROWSE" then
        ConstruirLista()
        ActualizarDetalle()
    end
end)

UI.btnOrden:SetScript("OnClick", function(self)
    TraerAlFrente()
    local items = {}
    for _, o in ipairs(ORDENES_COMPRA) do
        items[#items + 1] = {
            label = o.nombre,
            onPick = function()
                ST.ordenPrecio = o.key
                self:SetText(o.nombre)
                ST.resetScroll = true
                if ST.tab == "BROWSE" then
                    ConstruirLista()
                    ActualizarDetalle()
                end
            end,
        }
    end
    AbrirMenu("ORD", self, items)
end)

UI.btnAntPag:SetScript("OnClick", function()
    TraerAlFrente()
    if ST.pagina > 0 then EjecutarBusqueda(ST.pagina - 1) end
end)

UI.btnSigPag:SetScript("OnClick", function()
    TraerAlFrente()
    EjecutarBusqueda(ST.pagina + 1)
end)

function ConstruirLista()
    local tipo = ListaActualTipo()
    local numBatch, total = GetNumAuctionItems(tipo)
    numBatch = numBatch or 0
    total = total or 0

    local dineroJugador = (GetMoney and GetMoney()) or 0
    local entradas = {}
    local totalVendidosOwner = 0
    local oroVendidosOwner = 0

    local queryNorm = (tipo == "list" and UI.nomEB) and NormalizarTexto(UI.nomEB:GetText() or "") or ""

    for i = 1, numBatch do
        local name, tex, count, quality, canUse, _, minBid, minInc, buyout, bidAmt, highBidder, owner, saleStatus =
            GetAuctionItemInfo(tipo, i)
        local timeLeft = GetAuctionItemTimeLeft and GetAuctionItemTimeLeft(tipo, i) or 2
        local c = math.max(1, count or 1)
        local bo = buyout or 0
        local pujaAct = (bidAmt and bidAmt > 0) and bidAmt or (minBid or 0)
        local unitBo = (bo > 0) and math.floor(bo / c) or 0
        local unitPuja = math.floor(pujaAct / c)

        if tipo == "owner" and saleStatus == 1 then
            totalVendidosOwner = totalVendidosOwner + 1
            oroVendidosOwner = oroVendidosOwner + pujaAct
        end

        local pasaFiltro = true
        if tipo == "list" then
            if ST.soloUsables and canUse == false then
                pasaFiltro = false
            end
            if ST.calidadMin and ST.calidadMin >= 0 and (quality or 0) < ST.calidadMin then
                pasaFiltro = false
            end
        end

        if pasaFiltro then
            local matchTier = 0
            if queryNorm ~= "" then
                local normName = NormalizarTexto(name or "")
                if normName == queryNorm then
                    matchTier = 0
                elseif string.sub(normName, 1, #queryNorm) == queryNorm then
                    matchTier = 1
                else
                    matchTier = 2
                end
            end

            entradas[#entradas + 1] = {
                idx = i,
                name = name or "Objeto",
                tex = tex,
                count = c,
                quality = quality,
                canUse = (canUse ~= false),
                minBid = minBid or 0,
                minInc = minInc or 0,
                buyout = bo,
                bidAmt = bidAmt or 0,
                pujaAct = pujaAct,
                unitBo = unitBo,
                unitPuja = unitPuja,
                unitRef = (unitBo > 0) and unitBo or unitPuja,
                matchTier = matchTier,
                highBidder = highBidder,
                owner = owner or "?",
                saleStatus = saleStatus,
                timeLeft = timeLeft,
            }
        end
    end

    if tipo == "list" then
        local ord = ST.ordenPrecio or "CHEAPEST"
        if ord == "BUYOUT_ONLY" then
            local filtradas = {}
            for _, e in ipairs(entradas) do
                if e.buyout > 0 then
                    filtradas[#filtradas + 1] = e
                end
            end
            entradas = filtradas
        end

        if ord == "EXPENSIVE" then
            table.sort(entradas, function(a, b)
                if a.matchTier ~= b.matchTier then return a.matchTier < b.matchTier end
                if a.unitRef ~= b.unitRef then return a.unitRef > b.unitRef end
                return a.idx < b.idx
            end)
        elseif ord == "BID_ASC" then
            table.sort(entradas, function(a, b)
                if a.matchTier ~= b.matchTier then return a.matchTier < b.matchTier end
                if a.unitPuja ~= b.unitPuja then return a.unitPuja < b.unitPuja end
                return a.idx < b.idx
            end)
        else
            table.sort(entradas, function(a, b)
                if a.matchTier ~= b.matchTier then return a.matchTier < b.matchTier end
                local aHas = a.unitBo > 0
                local bHas = b.unitBo > 0
                if aHas ~= bHas then return aHas end
                if a.unitRef ~= b.unitRef then return a.unitRef < b.unitRef end
                return a.idx < b.idx
            end)
        end
    end

    local existeSel = false
    for _, e in ipairs(entradas) do
        if e.idx == ST.sel then existeSel = true; break end
    end
    if not existeSel then
        ST.sel = entradas[1] and entradas[1].idx or nil
    end

    local y = 0
    for rowIdx, e in ipairs(entradas) do
        local fila = UI.filas[rowIdx] or CrearFila()
        UI.filas[rowIdx] = fila
        fila.aucIndex = e.idx
        fila:ClearAllPoints()
        fila:SetPoint("TOPLEFT", 0, -y)

        fila.icono.icon:SetTexture(e.tex or "Interface\\Icons\\INV_Misc_QuestionMark")
        fila.icono:SetCalidad(e.quality, e.canUse)
        fila.cnt:SetText((e.count > 1) and tostring(e.count) or "")

        fila.nombre:SetText(e.name)
        if not e.canUse then
            fila.nombre:SetTextColor(unpack(ROJO))
        elseif e.quality and GetItemQualityColor then
            local r, g, b = GetItemQualityColor(e.quality)
            fila.nombre:SetTextColor(r, g, b)
        else
            fila.nombre:SetTextColor(unpack(ORO_CLARO))
        end

        if tipo == "owner" then
            fila.sub:SetText(e.saleStatus == 1 and "|cff6ee06e¡Vendido! (revisa tu buzón)|r" or (TIEMPOS[e.timeLeft] or ""))
        elseif tipo == "bidder" then
            fila.sub:SetText(e.highBidder and "|cff6ee06eVas ganando la puja|r" or "|cffff5a4aTe superaron|r")
        else
            local infoCant = (e.count > 1) and ("Paquete de " .. e.count) or "1 unidad"
            if e.highBidder then
                infoCant = infoCant .. " · |cff6ee06eTu puja|r"
            elseif not e.canUse then
                infoCant = infoCant .. " · |cffff5a4aNo usable|r"
            end
            fila.sub:SetText(infoCant)
        end

        if e.buyout > 0 then
            fila.compra:SetText(FormatearDinero(e.buyout, true))
            if tipo ~= "owner" and dineroJugador < e.buyout then
                fila.compra:SetTextColor(unpack(ROJO))
            else
                fila.compra:SetTextColor(unpack(ORO_CLARO))
            end
            if e.count > 1 then
                fila.extra:SetText(FormatearDinero(e.unitBo, true) .. " c/u")
            else
                fila.extra:SetText("Compra directa")
            end
        else
            fila.compra:SetText("Puja: " .. FormatearDinero(e.pujaAct, true))
            fila.compra:SetTextColor(unpack(TEXTO))
            fila.extra:SetText("Solo puja")
        end

        fila:Marcar(e.idx == ST.sel)
        fila:Show()
        y = y + ROW_H
    end

    for i = #entradas + 1, #UI.filas do
        UI.filas[i].aucIndex = nil
        UI.filas[i]:Hide()
    end

    if #entradas == 0 then
        UI.listaVacia:Show()
        if tipo == "list" then
            UI.listaVacia:SetText(numBatch > 0 and "Ningún objeto cumple los filtros actuales" or "Sin resultados (pulsa Buscar)")
        else
            UI.listaVacia:SetText("No tienes objetos aquí")
        end
    else
        UI.listaVacia:Hide()
    end

    UI.listScroll:ActualizarLayout(y, ST.listH or LIST_H, ST.resetScroll)
    ST.resetScroll = false

    local totalPag = math.max(1, math.ceil(total / 50))
    if tipo == "list" then
        UI.ownerResumen:Hide()
        UI.pagTexto:SetText(string.format("Página %d de %d", ST.pagina + 1, totalPag))
        Habilitar(UI.btnAntPag, ST.pagina > 0)
        Habilitar(UI.btnSigPag, (ST.pagina + 1) < totalPag)
        UI.btnAntPag:Show(); UI.btnSigPag:Show(); UI.pagTexto:Show()
        UI.estadoTexto:SetText(string.format("%d objetos encontrados (mostrando %d)", total, #entradas))
    else
        UI.btnAntPag:Hide(); UI.btnSigPag:Hide(); UI.pagTexto:Hide()
        if tipo == "owner" and totalVendidosOwner > 0 then
            UI.ownerResumen:SetText(string.format("Vendidos (%d): %s", totalVendidosOwner, FormatearDinero(oroVendidosOwner, true)))
            UI.ownerResumen:Show()
        else
            UI.ownerResumen:Hide()
        end
        UI.estadoTexto:SetText(string.format("Total: %d", total))
    end
end

function ActualizarDetalle()
    local tipo = ListaActualTipo()
    local numBatch = GetNumAuctionItems(tipo) or 0
    if not ST.sel or ST.sel < 1 or ST.sel > numBatch then
        UI.detSin:Show()
        UI.detIcono:Hide()
        UI.detNombre:Hide()
        UI.detSub:Hide()
        UI.detBagsCount:Hide()
        UI.detPrecioBox:Hide()
        UI.detStatsBox:Hide()
        UI.lblTuPuja:Hide()
        UI.bidMoneda.Hide()
        UI.btnBidMin:Hide()
        UI.btnPujar:Hide()
        UI.btnComprar:Hide()
        UI.btnCancelarSub:Hide()
        return
    end

    local name, tex, count, quality, canUse, _, minBid, minInc, buyout, bidAmt, highBidder, owner, saleStatus =
        GetAuctionItemInfo(tipo, ST.sel)
    if not name then
        ST.sel = nil
        ActualizarDetalle()
        return
    end

    local timeLeft = GetAuctionItemTimeLeft and GetAuctionItemTimeLeft(tipo, ST.sel) or 2
    local link = GetAuctionItemLink and GetAuctionItemLink(tipo, ST.sel)
    local dineroJugador = (GetMoney and GetMoney()) or 0
    count = math.max(1, count or 1)
    minBid = minBid or 0
    minInc = minInc or 0
    buyout = buyout or 0
    bidAmt = bidAmt or 0

    UI.detSin:Hide()
    UI.detIcono:Show()
    UI.detNombre:Show()
    UI.detSub:Show()
    UI.detPrecioBox:Show()
    UI.detStatsBox:Show()

    UI.detIcono.icon:SetTexture(tex or "Interface\\Icons\\INV_Misc_QuestionMark")
    UI.detIcono:SetCalidad(quality, canUse ~= false)

    if canUse == false then
        UI.detNombre:SetTextColor(unpack(ROJO))
    elseif quality and GetItemQualityColor then
        local r, g, b = GetItemQualityColor(quality)
        UI.detNombre:SetTextColor(r, g, b)
    else
        UI.detNombre:SetTextColor(unpack(ORO_CLARO))
    end
    UI.detNombre:SetText(name .. (count > 1 and (" x" .. count) or ""))
    UI.detSub:SetText(string.format("Vendedor: %s · %s", owner or "?", TIEMPOS[timeLeft] or ""))

    if link and GetItemCount then
        local enBolsas = GetItemCount(link, true) or 0
        if enBolsas > 0 then
            UI.detBagsCount:SetText("En tus bolsas/banco: " .. enBolsas)
            UI.detBagsCount:Show()
        else
            UI.detBagsCount:Hide()
        end
    else
        UI.detBagsCount:Hide()
    end

    local pujaActual = (bidAmt > 0) and bidAmt or minBid
    local pujaSiguiente = (bidAmt > 0) and (bidAmt + minInc) or minBid
    local compraTxt = (buyout > 0) and FormatearDinero(buyout) or "No tiene (solo puja)"
    local porUnidadTxt = ""
    if buyout > 0 and count > 1 then
        porUnidadTxt = " (" .. FormatearDinero(math.floor(buyout / count), true) .. " c/u)"
    end
    local estadoPujaTxt = highBidder and " |cff6ee06e(Ganando)|r" or ""

    UI.detPrecioTxt:SetText(string.format(
        "Compra directa: %s%s\nPuja actual: %s%s\nPuja mínima siguiente: %s",
        compraTxt, porUnidadTxt,
        FormatearDinero(pujaActual), estadoPujaTxt,
        FormatearDinero(pujaSiguiente)
    ))

    local statsLineas = ExtraerTooltipSubasta(tipo, ST.sel)
    if #statsLineas > 0 then
        UI.detStatsTxt:SetText(table.concat(statsLineas, "\n"))
    else
        UI.detStatsTxt:SetText("|cffb5a68eToca dos veces en la lista para comprar o pujar rápido.|r")
    end

    if tipo == "owner" then
        UI.lblTuPuja:Hide()
        UI.bidMoneda.Hide()
        UI.btnBidMin:Hide()
        UI.btnPujar:Hide()
        UI.btnComprar:Hide()
        UI.btnCancelarSub:Show()
        UI.btnCancelarSub:SetText(saleStatus == 1 and "Vendido (en buzón)" or "Cancelar venta")
        Habilitar(UI.btnCancelarSub, saleStatus ~= 1)
    else
        UI.btnCancelarSub:Hide()
        UI.lblTuPuja:Show()
        UI.bidMoneda.Show()
        UI.btnBidMin:Show()
        UI.btnPujar:Show()
        UI.btnComprar:Show()
        UI.bidMoneda.Set(pujaSiguiente)

        local puedePujar = (not highBidder) and pujaSiguiente > 0 and dineroJugador >= pujaSiguiente
        local puedeComprar = buyout > 0 and dineroJugador >= buyout

        Habilitar(UI.btnBidMin, not highBidder and (minInc > 0 or pujaSiguiente > 0))
        Habilitar(UI.btnPujar, puedePujar)
        Habilitar(UI.btnComprar, puedeComprar)

        if buyout > 0 and not puedeComprar then
            UI.btnComprar:SetText("Oro insuficiente")
        else
            UI.btnComprar:SetText("Comprar ya")
        end
    end
end

UI.btnBidMin:SetScript("OnClick", function()
    TraerAlFrente()
    if not ST.sel then return end
    Sonido("igMainMenuOptionCheckBoxOn")
    local tipo = ListaActualTipo()
    local _, _, _, _, _, _, minBid, minInc, buyout, bidAmt = GetAuctionItemInfo(tipo, ST.sel)
    local minReq = (bidAmt and bidAmt > 0) and (bidAmt + (minInc or 0)) or (minBid or 0)
    local actual = UI.bidMoneda.Get()
    local paso = math.max(1, minInc or 1)
    local nuevo = (actual < minReq) and minReq or (actual + paso)
    if buyout and buyout > 0 and nuevo > buyout then
        nuevo = buyout
    end
    UI.bidMoneda.Set(nuevo)
end)

UI.btnPujar:SetScript("OnClick", function()
    TraerAlFrente()
    if not ST.sel then return end
    local tipo = ListaActualTipo()
    local name, _, count, _, _, _, minBid, minInc, buyout, bidAmt = GetAuctionItemInfo(tipo, ST.sel)
    if not name then return end
    local minReq = (bidAmt and bidAmt > 0) and (bidAmt + (minInc or 0)) or (minBid or 0)
    local monto = math.max(minReq, UI.bidMoneda.Get())
    if buyout and buyout > 0 and monto >= buyout then
        monto = buyout
    end
    PedirConfirmacion(
        string.format("¿Pujar %s por %s%s?", FormatearDinero(monto), name, (count and count > 1) and (" x" .. count) or ""),
        tipo, ST.sel, monto
    )
end)

UI.btnComprar:SetScript("OnClick", function()
    TraerAlFrente()
    if not ST.sel then return end
    local tipo = ListaActualTipo()
    local name, _, count, _, _, _, _, _, buyout = GetAuctionItemInfo(tipo, ST.sel)
    if not name or not buyout or buyout <= 0 then return end
    PedirConfirmacion(
        string.format("¿Comprar %s%s por %s?", name, (count and count > 1) and (" x" .. count) or "", FormatearDinero(buyout)),
        tipo, ST.sel, buyout
    )
end)

UI.btnCancelarSub:SetScript("OnClick", function()
    TraerAlFrente()
    if ST.sel and CancelAuction then
        Sonido("igMainMenuOptionCheckBoxOn")
        CancelAuction(ST.sel)
    end
end)

local function TotalEnBolsasPorNombre(nombreObjetivo)
    if not nombreObjetivo then return 0 end
    local total = 0
    for bag = 0, 4 do
        local slots = GetContainerNumSlots and GetContainerNumSlots(bag) or 0
        for slot = 1, slots do
            local link = GetContainerItemLink and GetContainerItemLink(bag, slot)
            if link then
                local itemName = GetItemInfo and GetItemInfo(link)
                if itemName == nombreObjetivo then
                    local _, cnt = GetContainerItemInfo(bag, slot)
                    total = total + (cnt or 1)
                end
            end
        end
    end
    return total
end

function ConsultarPreciosVenta(nombreItem, pagina)
    if not nombreItem or nombreItem == "" or not QueryAuctionItems then return end
    pagina = pagina or 0
    if pagina == 0 then
        ST.sellScanResultados = {}
        ST.sellScanPage = 0
        ST.sellScanBuscando = true
    end
    if CanSendAuctionQuery and not CanSendAuctionQuery("list") then
        ST.pendienteScanSell = nombreItem
        ST.pendienteScanSellPag = pagina
        UI.sellConsejoTxt:SetText("Esperando 1-2 segundos para revisar los precios en subasta...")
        return
    end
    ST.pendienteScanSell = nil
    ST.pendienteScanSellPag = nil
    ST.ultimoScanSellItem = nombreItem
    ST.sellScanPage = pagina
    ST.sellScanBuscando = true
    if SortAuctionClearSort and SortAuctionSetSort and SortAuctionApplySort then
        SortAuctionClearSort("list")
        SortAuctionSetSort("list", "buyout", false)
        SortAuctionApplySort("list")
    end
    UI.sellConsejoTxt:SetText("Buscando a qué precio venden otros jugadores este objeto...")
    QueryAuctionItems(nombreItem, nil, nil, 0, 0, 0, pagina, nil, -1, false, true)
end

local function RecolectarMercadoVentaDesdeLista()
    local itemObjetivo = ST.ultimoSellItem
    if not itemObjetivo or ST.ultimoScanSellItem ~= itemObjetivo then return end

    local normObjetivo = NormalizarTexto(itemObjetivo)
    local jugador = (UnitName and UnitName("player")) or ""
    local numBatch, total = 0, 0
    if GetNumAuctionItems then
        numBatch, total = GetNumAuctionItems("list")
        numBatch = numBatch or 0
        total = total or 0
    end

    if (ST.sellScanPage or 0) == 0 then
        ST.sellScanResultados = {}
    end

    local exactEnPagina = 0
    for i = 1, numBatch do
        local name, _, count, quality, _, _, minBid, _, buyout, bidAmt, _, owner = GetAuctionItemInfo("list", i)
        if name and (name == itemObjetivo or NormalizarTexto(name) == normObjetivo) then
            exactEnPagina = exactEnPagina + 1
            local c = math.max(1, count or 1)
            local bo = buyout or 0
            local puja = (bidAmt and bidAmt > 0) and bidAmt or (minBid or 0)
            local unitBo = (bo > 0) and math.floor(bo / c) or 0
            local unitPuja = math.floor(puja / c)

            ST.sellScanResultados[#ST.sellScanResultados + 1] = {
                aucIndex = i,
                name = name,
                quality = quality,
                count = c,
                buyout = bo,
                puja = puja,
                unitBo = unitBo,
                unitPuja = unitPuja,
                unitSort = (unitBo > 0) and unitBo or unitPuja,
                esMia = (owner ~= nil and owner == jugador),
            }
        end
    end

    local nextPag = (ST.sellScanPage or 0) + 1
    if exactEnPagina == 0 and numBatch >= 50 and total > (nextPag * 50) and nextPag <= 4 then
        ST.pendienteScanSell = itemObjetivo
        ST.pendienteScanSellPag = nextPag
        ST.sellScanBuscando = true
    else
        ST.sellScanBuscando = false
    end
end

function RefrescarMercadoVenta(desdeEventoLista)
    if not UI.sellIzq or not UI.sellIzq:IsShown() then return end

    local itemObjetivo = ST.ultimoSellItem
    if not itemObjetivo then
        for i = 1, #UI.sellMktFilas do UI.sellMktFilas[i]:Hide() end
        UI.sellMktScrollCtrl:ActualizarLayout(1, SELL_MKT_H, true)
        UI.sellConsejoTxt:SetText("Pulsa «Elegir de mochila» para seleccionar un objeto y ver a qué mejor precio venderlo.")
        ColorearMarco(UI.sellConsejoBox, 0.48, 0.68, 0.30, 0.94)
        ST.sellMinUnit = 0
        ST.sellAvgUnit = 0
        Habilitar(UI.btnSellUndercut, false)
        Habilitar(UI.btnSellMatch, false)
        Habilitar(UI.btnSellAvg, false)
        Habilitar(UI.btnSellScan, false)
        return
    end

    Habilitar(UI.btnSellScan, true)

    if desdeEventoLista then
        RecolectarMercadoVentaDesdeLista()
    end

    local filasMkt = ST.sellScanResultados or {}
    local sumaUnit, contUnit, minUnit = 0, 0, nil

    for _, r in ipairs(filasMkt) do
        if r.unitBo > 0 then
            sumaUnit = sumaUnit + r.unitBo
            contUnit = contUnit + 1
            if not minUnit or r.unitBo < minUnit then
                minUnit = r.unitBo
            end
        end
    end

    table.sort(filasMkt, function(a, b)
        local aHas = a.unitBo > 0
        local bHas = b.unitBo > 0
        if aHas ~= bHas then return aHas end
        return a.unitSort < b.unitSort
    end)

    local avgUnit = (contUnit > 0) and math.floor(sumaUnit / contUnit) or 0
    ST.sellMinUnit = minUnit or 0
    ST.sellAvgUnit = avgUnit

    local y = 0
    for idx, r in ipairs(filasMkt) do
        local f = UI.sellMktFilas[idx] or CrearFilaMercadoVenta()
        UI.sellMktFilas[idx] = f
        f:ClearAllPoints()
        f:SetPoint("TOPLEFT", 0, -y)
        f.unitPrice = (r.unitBo > 0) and r.unitBo or r.unitPuja
        f.aucIndex = r.aucIndex

        f.nombre:SetText(string.format("#%d · %s", idx, r.name or itemObjetivo))
        if r.quality and GetItemQualityColor then
            local qr, qg, qb = GetItemQualityColor(r.quality)
            f.nombre:SetTextColor(qr, qg, qb)
        else
            f.nombre:SetTextColor(unpack(ORO_CLARO))
        end

        local tagMia = r.esMia and "|cff6ee06e[Tuya] |r" or ""
        local tagMin = (minUnit and minUnit > 0 and r.unitBo == minUnit) and "|cff6ee06eMás barato · |r" or ""
        local cantTxt = (r.count > 1) and ("Paquete de " .. r.count) or "1 unidad"
        f.sub:SetText(string.format("%s%s%s", tagMia, tagMin, cantTxt))

        if r.esMia then
            f:SetBackdropColor(0.06, 0.14, 0.07, 1)
        else
            f:SetBackdropColor(0.065, 0.064, 0.064, 1)
        end

        if r.buyout > 0 then
            f.der:SetText(FormatearDinero(r.unitBo, true) .. " c/u")
            f.der:SetTextColor(unpack(ORO_CLARO))
            if r.count > 1 then
                f.derSub:SetText("Paquete: " .. FormatearDinero(r.buyout, true))
            else
                f.derSub:SetText("Compra directa")
            end
        else
            f.der:SetText(FormatearDinero(r.unitPuja, true) .. " c/u")
            f.der:SetTextColor(unpack(TEXTO_SUAVE))
            f.derSub:SetText("Solo puja")
        end

        f:Show()
        y = y + SELL_MKT_ROW
    end

    for i = #filasMkt + 1, #UI.sellMktFilas do
        UI.sellMktFilas[i].aucIndex = nil
        UI.sellMktFilas[i]:Hide()
    end

    UI.sellMktScrollCtrl:ActualizarLayout(y, SELL_MKT_H, false)

    if ST.sellMinUnit > 0 then
        local mejorPrecio = math.max(1, ST.sellMinUnit - 1)
        if not ST.precioManualSet and ST.ultimoScanSellItem == itemObjetivo then
            ST.sellUnitRef = mejorPrecio
            local buy = math.max(1, mejorPrecio * ST.sellStack)
            local bid = math.max(1, math.floor(buy * 0.90))
            UI.sellBuyMoneda.Set(buy)
            UI.sellBidMoneda.Set(bid)
            local dep = CalculateAuctionDeposit and CalculateAuctionDeposit(ST.sellDur, ST.sellStack, ST.sellCount) or 0
            local dineroJugador = (GetMoney and GetMoney()) or 0
            UI.sellTotalGanancia:SetText("Ganancia total al vender: " .. FormatearDinero(buy * ST.sellCount))
            UI.sellDeposito:SetText("Costo de publicación: " .. FormatearDinero(dep))
            if dineroJugador < dep then
                UI.sellDeposito:SetTextColor(unpack(ROJO))
            else
                UI.sellDeposito:SetTextColor(unpack(TEXTO_SUAVE))
            end
            Habilitar(UI.btnCrearSubasta, bid > 0 and dineroJugador >= dep)
        end

        ColorearMarco(UI.sellConsejoBox, 0.45, 0.85, 0.40, 0.98)
        UI.sellConsejoTxt:SetText(string.format(
            "Ahora se vende desde %s cada uno (promedio: %s).\n|cff6ee06eMejor precio para vender rápido:|r %s cada uno.",
            FormatearDinero(ST.sellMinUnit, true),
            FormatearDinero(ST.sellAvgUnit, true),
            FormatearDinero(mejorPrecio, true)
        ))
        Habilitar(UI.btnSellUndercut, true)
        Habilitar(UI.btnSellMatch, true)
        Habilitar(UI.btnSellAvg, ST.sellAvgUnit > 0)
    else
        ColorearMarco(UI.sellConsejoBox, 0.86, 0.70, 0.36, 0.96)
        if ST.pendienteScanSell == itemObjetivo or ST.sellScanBuscando then
            UI.sellConsejoTxt:SetText("Buscando a qué precio venden otros jugadores este objeto...")
        elseif ST.ultimoScanSellItem ~= itemObjetivo then
            UI.sellConsejoTxt:SetText("Pulsa Actualizar para ver a qué precio se vende este objeto.")
        else
            UI.sellConsejoTxt:SetText("Nadie más está vendiendo este objeto ahora mismo.\n|cff6ee06e¡Puedes elegir el precio que quieras!|r")
        end
        Habilitar(UI.btnSellUndercut, false)
        Habilitar(UI.btnSellMatch, false)
        Habilitar(UI.btnSellAvg, false)
    end
end

UI.btnSellScan:SetScript("OnClick", function()
    TraerAlFrente()
    Sonido("igMainMenuOptionCheckBoxOn")
    if ST.ultimoSellItem then
        ConsultarPreciosVenta(ST.ultimoSellItem)
    end
end)

local function AplicarPrecioUnitarioVenta(precioUnitario)
    if not precioUnitario or precioUnitario <= 0 then return end
    Sonido("igMainMenuOptionCheckBoxOn")
    ST.sellUnitRef = precioUnitario
    ST.precioManualSet = true
    local buy = math.max(1, math.floor(precioUnitario * ST.sellStack))
    local bid = math.max(1, math.floor(buy * 0.90))
    UI.sellBuyMoneda.Set(buy)
    UI.sellBidMoneda.Set(bid)
    ActualizarVender()
end

UI.btnSellUndercut:SetScript("OnClick", function()
    TraerAlFrente()
    if ST.sellMinUnit > 0 then
        AplicarPrecioUnitarioVenta(math.max(1, ST.sellMinUnit - 1))
    end
end)

UI.btnSellMatch:SetScript("OnClick", function()
    TraerAlFrente()
    if ST.sellMinUnit > 0 then
        AplicarPrecioUnitarioVenta(ST.sellMinUnit)
    end
end)

UI.btnSellAvg:SetScript("OnClick", function()
    TraerAlFrente()
    if ST.sellAvgUnit > 0 then
        AplicarPrecioUnitarioVenta(ST.sellAvgUnit)
    end
end)

local function ObtenerLimitesVenta()
    local name, _, count = GetAuctionSellItemInfo()
    if not name then return 1, 1 end
    count = math.max(1, count or 1)
    local totalBolsas = math.max(count, TotalEnBolsasPorNombre(name))
    local itemMaxStack = count
    if GetItemInfo then
        local _, _, _, _, _, _, _, stackMax = GetItemInfo(name)
        if stackMax and stackMax > 0 then
            itemMaxStack = stackMax
        end
    end
    local maxPila = math.max(1, math.min(itemMaxStack, totalBolsas))
    local maxLotes = math.max(1, math.floor(totalBolsas / math.max(1, ST.sellStack)))
    return maxPila, maxLotes
end

function ActualizarVender()
    RefrescarMochilaVenta()

    local name, tex, count, quality, _, price = GetAuctionSellItemInfo()
    if not name then
        ST.ultimoSellItem = nil
        ST.ultimoScanSellItem = nil
        ST.pendienteScanSell = nil
        ST.pendienteScanSellPag = nil
        ST.sellScanPage = 0
        ST.sellScanBuscando = false
        ST.sellScanResultados = {}
        ST.sellUnitRef = 0
        ST.precioManualSet = false
        UI.sellSlotBtn.icono.icon:SetTexture("")
        UI.sellSlotBtn.icono:SetCalidad(1)
        UI.sellSlotBtn.cnt:SetText("")
        UI.sellItemNombre:SetText("Ningún objeto elegido")
        UI.sellItemNombre:SetTextColor(unpack(TEXTO_SUAVE))
        UI.sellItemInfo:SetText("Toca aquí o en «Elegir de mochila»")
        UI.sellTotalGanancia:SetText("Ganancia total al vender: —")
        UI.sellDeposito:SetText("Costo de publicación: —")
        UI.sellDeposito:SetTextColor(unpack(TEXTO_SUAVE))
        Habilitar(UI.btnPilaMenos, false)
        Habilitar(UI.btnPilaMas, false)
        Habilitar(UI.btnPilaMax, false)
        Habilitar(UI.btnLoteMenos, false)
        Habilitar(UI.btnLoteMas, false)
        Habilitar(UI.btnLoteTodos, false)
        Habilitar(UI.btnCrearSubasta, false)
        RefrescarMercadoVenta()
        return
    end

    count = math.max(1, count or 1)
    local totalBolsas = math.max(count, TotalEnBolsasPorNombre(name))
    local itemMaxStack = count
    if GetItemInfo then
        local _, _, _, _, _, _, _, stackMax = GetItemInfo(name)
        if stackMax and stackMax > 0 then
            itemMaxStack = stackMax
        end
    end
    local maxPila = math.max(1, math.min(itemMaxStack, totalBolsas))

    if ST.ultimoSellItem ~= name then
        ST.ultimoSellItem = name
        ST.sellScanResultados = {}
        ST.sellScanPage = 0
        ST.sellScanBuscando = false
        ST.sellStack = count
        ST.sellCount = 1
        ST.sellUnitRef = 0
        ST.precioManualSet = false
        local sug = math.max(100, math.floor((price or 100) * count * 1.5))
        UI.sellBidMoneda.Set(sug)
        UI.sellBuyMoneda.Set(math.floor(sug * 1.5))
        ConsultarPreciosVenta(name)
    end

    ST.sellStack = math.max(1, math.min(ST.sellStack, maxPila))
    local maxLotes = math.max(1, math.floor(totalBolsas / ST.sellStack))
    ST.sellCount = math.max(1, math.min(ST.sellCount, maxLotes))

    UI.sellSlotBtn.icono.icon:SetTexture(tex or "Interface\\Icons\\INV_Misc_QuestionMark")
    UI.sellSlotBtn.icono:SetCalidad(quality)
    UI.sellSlotBtn.cnt:SetText(count > 1 and tostring(count) or "")

    local r, g, b = 1, 0.9, 0.65
    if quality and GetItemQualityColor then r, g, b = GetItemQualityColor(quality) end
    UI.sellItemNombre:SetText(name)
    UI.sellItemNombre:SetTextColor(r, g, b)
    UI.sellItemInfo:SetText(string.format("Tienes %d en tu mochila", totalBolsas))

    UI.txtPila:SetText(tostring(ST.sellStack))
    UI.txtLotes:SetText(tostring(ST.sellCount))

    Habilitar(UI.btnPilaMenos, ST.sellStack > 1)
    Habilitar(UI.btnPilaMas, ST.sellStack < maxPila)
    Habilitar(UI.btnPilaMax, maxPila > 1 and ST.sellStack < maxPila)
    Habilitar(UI.btnLoteMenos, ST.sellCount > 1)
    Habilitar(UI.btnLoteMas, ST.sellCount < maxLotes)
    Habilitar(UI.btnLoteTodos, maxLotes > 1 and ST.sellCount < maxLotes)

    local buyLote = UI.sellBuyMoneda.Get()
    local bidLote = UI.sellBidMoneda.Get()
    local valorLote = (buyLote > 0) and buyLote or bidLote
    UI.sellTotalGanancia:SetText("Ganancia total al vender: " .. FormatearDinero(valorLote * ST.sellCount))

    local dep = CalculateAuctionDeposit and CalculateAuctionDeposit(ST.sellDur, ST.sellStack, ST.sellCount) or 0
    local dineroJugador = (GetMoney and GetMoney()) or 0
    UI.sellDeposito:SetText("Costo de publicación: " .. FormatearDinero(dep))
    if dineroJugador < dep then
        UI.sellDeposito:SetTextColor(unpack(ROJO))
        UI.btnCrearSubasta:SetText("Oro insuficiente (depósito)")
    else
        UI.sellDeposito:SetTextColor(unpack(TEXTO_SUAVE))
        UI.btnCrearSubasta:SetText(ST.sellCount > 1 and ("Publicar " .. ST.sellCount .. " subastas") or "Publicar subasta")
    end
    Habilitar(UI.btnCrearSubasta, bidLote > 0 and dineroJugador >= dep)

    RefrescarMercadoVenta()
end

local function RecalcularPorCambioDePila()
    if ST.sellUnitRef and ST.sellUnitRef > 0 then
        local buy = math.max(1, math.floor(ST.sellUnitRef * ST.sellStack))
        local bid = math.max(1, math.floor(buy * 0.90))
        UI.sellBuyMoneda.Set(buy)
        UI.sellBidMoneda.Set(bid)
    end
    ActualizarVender()
end

UI.btnPilaMenos:SetScript("OnClick", function()
    TraerAlFrente()
    if ST.sellStack > 1 then
        Sonido("igMainMenuOptionCheckBoxOn")
        ST.sellStack = ST.sellStack - 1
        RecalcularPorCambioDePila()
    end
end)
UI.btnPilaMas:SetScript("OnClick", function()
    TraerAlFrente()
    Sonido("igMainMenuOptionCheckBoxOn")
    ST.sellStack = ST.sellStack + 1
    RecalcularPorCambioDePila()
end)
UI.btnPilaMax:SetScript("OnClick", function()
    TraerAlFrente()
    Sonido("igMainMenuOptionCheckBoxOn")
    local maxPila = ObtenerLimitesVenta()
    ST.sellStack = maxPila
    RecalcularPorCambioDePila()
end)

UI.btnLoteMenos:SetScript("OnClick", function()
    TraerAlFrente()
    if ST.sellCount > 1 then
        Sonido("igMainMenuOptionCheckBoxOn")
        ST.sellCount = ST.sellCount - 1
        ActualizarVender()
    end
end)
UI.btnLoteMas:SetScript("OnClick", function()
    TraerAlFrente()
    Sonido("igMainMenuOptionCheckBoxOn")
    ST.sellCount = ST.sellCount + 1
    ActualizarVender()
end)
UI.btnLoteTodos:SetScript("OnClick", function()
    TraerAlFrente()
    Sonido("igMainMenuOptionCheckBoxOn")
    local _, maxLotes = ObtenerLimitesVenta()
    ST.sellCount = maxLotes
    ActualizarVender()
end)

local function SetDuracion(d)
    Sonido("igMainMenuOptionCheckBoxOn")
    ST.sellDur = d
    ActualizarBotones()
    ActualizarVender()
end
UI.btnDur12:SetScript("OnClick", function() TraerAlFrente(); SetDuracion(1) end)
UI.btnDur24:SetScript("OnClick", function() TraerAlFrente(); SetDuracion(2) end)
UI.btnDur48:SetScript("OnClick", function() TraerAlFrente(); SetDuracion(3) end)

UI.btnCrearSubasta:SetScript("OnClick", function()
    TraerAlFrente()
    local bid = UI.sellBidMoneda.Get()
    local buy = UI.sellBuyMoneda.Get()
    if bid <= 0 then return end
    if buy > 0 and buy < bid then buy = bid end
    if StartAuction then
        Sonido("LOOTWINDOWCOINSOUND")
        StartAuction(bid, buy, ST.sellDur, ST.sellStack, ST.sellCount)
    end
end)

function ActualizarBotones()
    local _, totalBids = GetNumAuctionItems and GetNumAuctionItems("bidder") or 0, 0
    local _, totalOwner = GetNumAuctionItems and GetNumAuctionItems("owner") or 0, 0
    totalBids = totalBids or 0
    totalOwner = totalOwner or 0

    UI.tabBids:SetText(totalBids > 0 and ("Mis pujas (" .. totalBids .. ")") or "Mis pujas")
    UI.tabOwner:SetText(totalOwner > 0 and ("Mis ventas (" .. totalOwner .. ")") or "Mis ventas")

    local tabs = {
        { btn = UI.tabBrowse, key = "BROWSE" },
        { btn = UI.tabBids,   key = "BIDS" },
        { btn = UI.tabOwner,  key = "OWNER" },
        { btn = UI.tabSell,   key = "SELL" },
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

    if ST.soloUsables then
        ColorearMarco(UI.btnUsables, 0.94, 0.76, 0.36, 1)
        UI.btnUsables.defaultColor = { 0.24, 0.19, 0.10, 1 }
        UI.btnUsables:SetBackdropColor(0.24, 0.19, 0.10, 1)
        UI.btnUsables.text:SetTextColor(unpack(ORO_CLARO))
    else
        ColorearMarco(UI.btnUsables, 0.46, 0.45, 0.44, 1)
        UI.btnUsables.defaultColor = { 0.15, 0.15, 0.16, 1 }
        UI.btnUsables:SetBackdropColor(0.15, 0.15, 0.16, 1)
        UI.btnUsables.text:SetTextColor(unpack(TEXTO))
    end

    ActualizarControlesCategoria()

    local durs = { { UI.btnDur12, 1 }, { UI.btnDur24, 2 }, { UI.btnDur48, 3 } }
    for _, d in ipairs(durs) do
        if ST.sellDur == d[2] then
            ColorearMarco(d[1], 0.94, 0.76, 0.36, 1)
            d[1].defaultColor = { 0.24, 0.19, 0.10, 1 }
            d[1]:SetBackdropColor(0.24, 0.19, 0.10, 1)
            d[1].text:SetTextColor(unpack(ORO_CLARO))
        else
            ColorearMarco(d[1], 0.46, 0.45, 0.44, 1)
            d[1].defaultColor = { 0.15, 0.15, 0.16, 1 }
            d[1]:SetBackdropColor(0.15, 0.15, 0.16, 1)
            d[1].text:SetTextColor(unpack(TEXTO))
        end
    end
end

local function CambiarTab(tab)
    CerrarMenu()
    UI.listScroll:Resetear()
    UI.sellMktScrollCtrl:Resetear()
    ST.tab = tab
    ST.sel = nil
    ST.resetScroll = true

    if tab == "SELL" then
        UI.filtroBar:Hide()
        UI.panelIzq:Hide(); UI.panelDer:Hide()
        UI.sellIzq:Show();  UI.sellDer:Show()
        local hayObjeto = GetAuctionSellItemInfo and GetAuctionSellItemInfo()
        MostrarMochilaVenta(not hayObjeto)
    elseif tab == "BROWSE" then
        MostrarMochilaVenta(false)
        UI.sellIzq:Hide();  UI.sellDer:Hide()
        UI.filtroBar:Show()
        UI.panelIzq:Show(); UI.panelDer:Show()
        UI.panelIzq:SetPoint("TOPLEFT", PAD, -206)
        UI.panelIzq:SetSize(LEFT_W, 348)
        UI.panelDer:SetPoint("TOPLEFT", PAD + LEFT_W + 16, -206)
        UI.panelDer:SetSize(RIGHT_W, 348)
        ST.listH = 348 - 46
        UI.lista:SetHeight(ST.listH)
    else
        MostrarMochilaVenta(false)
        UI.sellIzq:Hide();  UI.sellDer:Hide()
        UI.filtroBar:Hide()
        UI.panelIzq:Show(); UI.panelDer:Show()
        UI.panelIzq:SetPoint("TOPLEFT", PAD, -116)
        UI.panelIzq:SetSize(LEFT_W, 438)
        UI.panelDer:SetPoint("TOPLEFT", PAD + LEFT_W + 16, -116)
        UI.panelDer:SetSize(RIGHT_W, 438)
        ST.listH = 438 - 46
        UI.lista:SetHeight(ST.listH)
        if tab == "BIDS" and GetBidderAuctionItems then
            GetBidderAuctionItems(0)
        elseif tab == "OWNER" and GetOwnerAuctionItems then
            GetOwnerAuctionItems(0)
        end
    end
    Actualizar()
end

local function ActualizarCabeceraNpc()
    local npc = (UnitName and UnitName("npc"))
    if npc and npc ~= "" then
        UI.titulo:SetText("Casa de Subastas")
        UI.subtitulo:SetText("Subastador: " .. npc)
    else
        UI.titulo:SetText("Casa de Subastas")
        UI.subtitulo:SetText("Compra y vende objetos fácilmente")
    end

    if UnitExists and UnitExists("npc") and SetPortraitTexture then
        UI.portraitFallback:Hide()
        UI.portraitTex:Show()
        SetPortraitTexture(UI.portraitTex, "npc")
    else
        UI.portraitTex:Hide()
        UI.portraitFallback:Show()
    end
end

function Actualizar()
    if not frame:IsShown() then return end
    ActualizarCabeceraNpc()
    UI.dineroTexto:SetText(FormatearDinero(GetMoney and GetMoney() or 0))
    ActualizarBotones()
    if ST.tab == "SELL" then
        ActualizarVender()
    else
        ConstruirLista()
        ActualizarDetalle()
    end
end

UI.tabBrowse:SetScript("OnClick", function() TraerAlFrente(); Sonido("igCharacterInfoTab"); CambiarTab("BROWSE") end)
UI.tabBids:SetScript("OnClick",   function() TraerAlFrente(); Sonido("igCharacterInfoTab"); CambiarTab("BIDS") end)
UI.tabOwner:SetScript("OnClick",  function() TraerAlFrente(); Sonido("igCharacterInfoTab"); CambiarTab("OWNER") end)
UI.tabSell:SetScript("OnClick",   function() TraerAlFrente(); Sonido("igCharacterInfoTab"); CambiarTab("SELL") end)

local scanRetryTimer = 0
frame:SetScript("OnUpdate", function(_, elapsed)
    local dt = elapsed or 0

    if ST.pendienteActualizar then
        ST.timerActualizar = ST.timerActualizar - dt
        if ST.timerActualizar <= 0 then
            ST.pendienteActualizar = false
            Actualizar()
        end
    end

    if not ST.pendienteScanSell and ST.pendienteBusqueda == nil then return end
    scanRetryTimer = scanRetryTimer + dt
    if scanRetryTimer < 0.35 then return end
    scanRetryTimer = 0

    if CanSendAuctionQuery and CanSendAuctionQuery("list") then
        if ST.pendienteScanSell and ST.tab == "SELL" then
            ConsultarPreciosVenta(ST.pendienteScanSell, ST.pendienteScanSellPag or 0)
        elseif ST.pendienteBusqueda ~= nil and ST.tab == "BROWSE" then
            EjecutarBusqueda(ST.pendienteBusqueda)
        end
    end
end)

local blizzard = _G.AuctionFrame

local function OcultarBlizzard()
    if not ST.habilitado then return end
    if not blizzard then blizzard = _G.AuctionFrame end
    if not blizzard then return end
    blizzard.capriOculto = true
    blizzard:SetAlpha(0)
    blizzard:EnableMouse(false)
    blizzard:ClearAllPoints()
    blizzard:SetPoint("TOPLEFT", UIParent, "TOPLEFT", -9999, 9999)
end

local function RestaurarBlizzard()
    if not blizzard then blizzard = _G.AuctionFrame end
    if not blizzard then return end
    blizzard.capriOculto = false
    blizzard:SetAlpha(1)
    blizzard:EnableMouse(true)
    blizzard:ClearAllPoints()
    blizzard:SetPoint("TOPLEFT", UIParent, "TOPLEFT", 16, -116)
end

local function EngancharBlizzard()
    if not blizzard or blizzard.capriSubEnganchado then return end
    blizzard.capriSubEnganchado = true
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
    ST.habilitado = not (type(CaprimedinaUIDB) == "table" and CaprimedinaUIDB.enableSubasta == false)
    if ST.habilitado then
        if blizzard and blizzard:IsShown() then
            OcultarBlizzard()
            frame:Show()
            TraerAlFrente()
            Actualizar()
        end
    else
        RestaurarBlizzard()
        ST.cerrando = true
        frame:Hide()
        ST.cerrando = false
    end
end
C.SubastaAplicar = AplicarHabilitado

local ev = CreateFrame("Frame")
ev:RegisterEvent("VARIABLES_LOADED")
ev:RegisterEvent("AUCTION_HOUSE_SHOW")
ev:RegisterEvent("AUCTION_HOUSE_CLOSED")
ev:RegisterEvent("AUCTION_ITEM_LIST_UPDATE")
ev:RegisterEvent("AUCTION_BIDDER_LIST_UPDATE")
ev:RegisterEvent("AUCTION_OWNED_LIST_UPDATE")
ev:RegisterEvent("NEW_AUCTION_UPDATE")
ev:RegisterEvent("PLAYER_MONEY")
ev:RegisterEvent("BAG_UPDATE")
ev:RegisterEvent("UNIT_PORTRAIT_UPDATE")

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

    if evento == "AUCTION_HOUSE_SHOW" then
        if not blizzard then
            blizzard = _G.AuctionFrame
            EngancharBlizzard()
        end
        OcultarBlizzard()
        ST.pendienteActualizar = false
        ST.pendienteBusqueda = nil
        frame:Show()
        CambiarTab("BROWSE")
        TraerAlFrente()
    elseif evento == "AUCTION_HOUSE_CLOSED" then
        CerrarMenu()
        ST.pendienteActualizar = false
        ST.pendienteBusqueda = nil
        ST.pendienteScanSell = nil
        ST.pendienteScanSellPag = nil
        ST.sellScanBuscando = false
        ST.cerrando = true
        frame:Hide()
        ST.cerrando = false
    elseif evento == "AUCTION_ITEM_LIST_UPDATE" then
        if frame:IsShown() then
            if ST.tab == "BROWSE" then
                Actualizar()
            elseif ST.tab == "SELL" then
                RefrescarMercadoVenta(true)
            end
        end
    elseif evento == "AUCTION_BIDDER_LIST_UPDATE" then
        if frame:IsShown() and ST.tab == "BIDS" then Actualizar() end
    elseif evento == "AUCTION_OWNED_LIST_UPDATE" then
        if frame:IsShown() and ST.tab == "OWNER" then Actualizar() end
    elseif evento == "NEW_AUCTION_UPDATE" then
        if frame:IsShown() and ST.tab == "SELL" then ActualizarVender() end
    elseif evento == "PLAYER_MONEY" or evento == "BAG_UPDATE" then
        SolicitarActualizacion()
    elseif evento == "UNIT_PORTRAIT_UPDATE" and arg1 == "npc" then
        if frame:IsShown() then ActualizarCabeceraNpc() end
    end
end)

frame:SetScript("OnShow", function()
    if CaprimedinaUIDB and CaprimedinaUIDB.subastaPos then
        local pos = CaprimedinaUIDB.subastaPos
        frame:ClearAllPoints()
        frame:SetPoint(pos.p or "CENTER", UIParent, pos.rp or "CENTER", pos.x or 0, pos.y or 0)
    end
    OcultarBlizzard()
    TraerAlFrente()
end)

frame:SetScript("OnHide", function()
    CerrarMenu()
    UI.listScroll:Resetear()
    UI.sellMktScrollCtrl:Resetear()
    UI.sellBagScrollCtrl:Resetear()
    MostrarMochilaVenta(false)
    if scanTip then scanTip:Hide() end
    frame:SetFrameStrata("DIALOG")
    if not ST.cerrando and CloseAuctionHouse then
        pcall(CloseAuctionHouse)
    end
end)

C.Subasta = {
    frame = frame,
    Actualizar = Actualizar,
}
