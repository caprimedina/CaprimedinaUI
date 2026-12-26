local _G = _G or getfenv(0)
local unpack = _G.unpack or _G.table.unpack
local C = _G.CapriUI

local M = C.BAG_MEDIA
local T = C.media
local CrearBorde9 = C.CrearBorde9
local ColocarBorde9 = C.ColocarBorde9
local StyleLeatherButton = C.StyleLeatherButton
local SetOutlineFont = C.SetOutlineFont

local W, H          = 840, 530
local TOP_H         = 66
local PAD           = 22
local LEFT_W        = 404
local RIGHT_W       = 374
local BODY_Y        = 78
local BODY_H        = 368

local SCROLL_W      = 22
local SCROLL_BTN_H  = 26
local SWIPE_UMBRAL  = 7
local EDGE_PX       = 2

local ORO           = { 0.86, 0.70, 0.36 }
local ORO_CLARO     = { 1.00, 0.90, 0.65 }
local TEXTO         = { 0.94, 0.90, 0.82 }
local TEXTO_SUAVE   = { 0.70, 0.64, 0.54 }
local ROJO          = { 0.95, 0.38, 0.30 }
local VERDE         = { 0.45, 0.90, 0.45 }
local AZUL_DIARIA   = { 0.35, 0.75, 1.00 }

local frame, banda, panelIzq, panelDer
local portraitFrame, portraitTex, portraitFallback, tituloNpc, subtituloNpc
local scrollTexto, textoHija, sliderTexto, btnSubirTxt, btnBajarTxt
local txtTituloMision, txtCuerpo, txtObjTitulo, txtObjetivos, txtReqDinero
local rightHeader, rightVacio
local scrollLista, listaHija, sliderLista, btnSubirLst, btnBajarLst
local btnSecundario, btnPrincipal

local opcionFilas = {}
local rewardFilas = {}
local seccionHeaders = {}

local modoActual = nil
local selectedChoice = 0
local numChoicesActual = 0
local cerrando = false
local habilitado = true

local RenderGossip, RenderGreeting, RenderDetail, RenderProgress, RenderComplete

local function TraerAlFrente()
    if not frame or not frame:IsShown() then return end
    if C and type(C.AlFrente) == "function" then
        C.AlFrente(frame)
    else
        frame:SetFrameStrata("FULLSCREEN")
        if frame.Raise then
            pcall(frame.Raise, frame)
        end
    end
end

local function ConectarFrente(f)
    if not f or f._capriDlgFrente or not f.HookScript then return end
    f._capriDlgFrente = true
    pcall(f.HookScript, f, "OnMouseDown", TraerAlFrente)
end

local function AplicarMarco(f, br, bg, bb, ba, fr, fg, fb, fa)
    if not f or not f.SetBackdrop then return end
    f:SetBackdrop({
        bgFile = "Interface\\ChatFrame\\ChatFrameBackground",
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

    f.SetCalidad = function(self, rarity)
        if rarity and rarity >= 2 and GetItemQualityColor then
            local r, g, b = GetItemQualityColor(rarity)
            ColorearMarco(self, r, g, b, 1)
        else
            ColorearMarco(self, 0.62, 0.48, 0.24, 0.98)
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
    SetOutlineFont(b.text, 14)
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

local function Remache(x, y)
end

local function Habilitar(b, activo)
    if activo then
        b:EnableMouse(true)
        b:SetAlpha(1)
    else
        b:EnableMouse(false)
        b:SetAlpha(0.42)
    end
end

local function FormatearDinero(cobre)
    cobre = tonumber(cobre) or 0
    if cobre <= 0 then return "" end
    local oro = math.floor(cobre / 10000)
    local plata = math.floor((cobre % 10000) / 100)
    local bron = cobre % 100
    local partes = {}
    if oro > 0 then
        partes[#partes + 1] = oro .. "|TInterface\\MoneyFrame\\UI-GoldIcon:13:13:2:0|t"
    end
    if plata > 0 then
        partes[#partes + 1] = plata .. "|TInterface\\MoneyFrame\\UI-SilverIcon:13:13:2:0|t"
    end
    if bron > 0 or #partes == 0 then
        partes[#partes + 1] = bron .. "|TInterface\\MoneyFrame\\UI-CopperIcon:13:13:2:0|t"
    end
    return table.concat(partes, "  ")
end

local GOSSIP_ICONS = {
    gossip       = "Interface\\GossipFrame\\GossipGossipIcon",
    vendor       = "Interface\\GossipFrame\\VendorGossipIcon",
    taxi         = "Interface\\GossipFrame\\TaxiGossipIcon",
    trainer      = "Interface\\GossipFrame\\TrainerGossipIcon",
    binder       = "Interface\\GossipFrame\\BinderGossipIcon",
    healer       = "Interface\\GossipFrame\\HealerGossipIcon",
    banker       = "Interface\\GossipFrame\\BankerGossipIcon",
    petition     = "Interface\\GossipFrame\\PetitionGossipIcon",
    tabard       = "Interface\\GossipFrame\\TabardGossipIcon",
    battlemaster = "Interface\\GossipFrame\\BattleMasterGossipIcon",
}

local function IconoGossip(tipo)
    if not tipo then return "Interface\\GossipFrame\\GossipGossipIcon" end
    local clave = string.lower(tostring(tipo))
    return GOSSIP_ICONS[clave] or "Interface\\GossipFrame\\GossipGossipIcon"
end

local function CrearFlechaScroll(parent, anchor, sliderRef, scrollRef, arriba, salto)
    local b = CreateFrame("Button", nil, parent)
    b:SetSize(SCROLL_W, SCROLL_BTN_H)
    b:RegisterForClicks("AnyUp")
    if arriba then
        b:SetPoint("TOPLEFT", anchor, "TOPRIGHT", 4, 0)
    else
        b:SetPoint("BOTTOMLEFT", anchor, "BOTTOMRIGHT", 4, 0)
    end

    AplicarMarco(b, 0.78, 0.64, 0.30, 1, 0.16, 0.16, 0.17, 1)

    local ico = b:CreateTexture(nil, "ARTWORK")
    ico:SetSize(16, 16)
    ico:SetPoint("CENTER", 0, 0)
    ico:SetTexture(arriba and "Interface\\Buttons\\UI-ScrollBar-ScrollUpButton-Up"
        or "Interface\\Buttons\\UI-ScrollBar-ScrollDownButton-Down")
    ico:SetTexCoord(0.22, 0.78, 0.24, 0.76)
    ico:SetVertexColor(1.0, 0.88, 0.50, 1)
    b.ico = ico

    local hl = b:CreateTexture(nil, "HIGHLIGHT")
    hl:SetPoint("TOPLEFT", EDGE_PX, -EDGE_PX)
    hl:SetPoint("BOTTOMRIGHT", -EDGE_PX, EDGE_PX)
    hl:SetTexture("Interface\\Buttons\\WHITE8X8")
    hl:SetVertexColor(1.0, 0.86, 0.50, 0.18)

    b:SetScript("OnEnter", function(self)
        local c = self._marcoColor
        if c and self.SetBackdropBorderColor then
            self:SetBackdropBorderColor(math.min(1, c[1] + 0.14), math.min(1, c[2] + 0.14), math.min(1, c[3] + 0.10), 1)
        end
    end)

    b:SetScript("OnLeave", function(self)
        local c = self._marcoColor
        if c and self.SetBackdropBorderColor then
            self:SetBackdropBorderColor(unpack(c))
        end
    end)

    b:SetScript("OnMouseDown", function(self)
        TraerAlFrente()
        if scrollRef and scrollRef.DetenerInercia then
            scrollRef.DetenerInercia()
        end
        self:SetBackdropColor(0.24, 0.23, 0.21, 1)
        self.ico:SetPoint("CENTER", 0, -1)
    end)

    b:SetScript("OnMouseUp", function(self)
        self:SetBackdropColor(0.16, 0.16, 0.17, 1)
        self.ico:SetPoint("CENTER", 0, 0)
        local c = self._marcoColor
        if c and self.SetBackdropBorderColor then
            self:SetBackdropBorderColor(unpack(c))
        end
    end)

    b:SetScript("OnClick", function()
        TraerAlFrente()
        if scrollRef and scrollRef.DetenerInercia then
            scrollRef.DetenerInercia()
        end
        local minVal, maxVal = sliderRef:GetMinMaxValues()
        if arriba then
            sliderRef:SetValue(math.max(minVal or 0, sliderRef:GetValue() - salto))
        else
            sliderRef:SetValue(math.min(maxVal or 0, sliderRef:GetValue() + salto))
        end
    end)

    b:Hide()
    return b
end

local function CrearBarraScroll(parent, scrollRef, salto)
    local slider = CreateFrame("Slider", nil, parent)
    slider:SetOrientation("VERTICAL")
    slider:SetPoint("TOPLEFT", scrollRef, "TOPRIGHT", 4, -SCROLL_BTN_H)
    slider:SetPoint("BOTTOMLEFT", scrollRef, "BOTTOMRIGHT", 4, SCROLL_BTN_H)
    slider:SetWidth(SCROLL_W)
    slider:SetMinMaxValues(0, 0)
    slider:SetValueStep(1)

    AplicarMarco(slider, 0.42, 0.41, 0.40, 1, 0.05, 0.05, 0.05, 1)

    slider:SetThumbTexture("Interface\\Buttons\\WHITE8X8")
    local thumb = slider:GetThumbTexture()
    if thumb then
        thumb:SetSize(SCROLL_W - EDGE_PX * 2, 38)
        thumb:SetVertexColor(0.80, 0.62, 0.28, 0.95)
    end

    local btnUp = CrearFlechaScroll(parent, scrollRef, slider, scrollRef, true, salto)
    local btnDown = CrearFlechaScroll(parent, scrollRef, slider, scrollRef, false, salto)

    local function ActualizarEstadoBotones(valor)
        local minVal, maxVal = slider:GetMinMaxValues()
        minVal = minVal or 0
        maxVal = maxVal or 0
        local actual = valor ~= nil and valor or slider:GetValue()
        if btnUp:IsShown() then
            btnUp:SetAlpha(actual <= minVal + 0.5 and 0.42 or 1)
        end
        if btnDown:IsShown() then
            btnDown:SetAlpha(actual >= maxVal - 0.5 and 0.42 or 1)
        end
    end

    slider:SetScript("OnMouseDown", function()
        TraerAlFrente()
        if scrollRef and scrollRef.DetenerInercia then
            scrollRef.DetenerInercia()
        end
    end)

    slider:SetScript("OnValueChanged", function(_, valor)
        scrollRef:SetVerticalScroll(valor)
        ActualizarEstadoBotones(valor)
    end)

    slider.ActualizarEstadoBotones = ActualizarEstadoBotones
    return slider, btnUp, btnDown
end

local function ConfigurarScrollTactil(scrollFrame, childFrame, sliderRef)
    local presionado = false
    local arrastrando = false
    local yInicio = 0
    local yAnterior = 0
    local velocidad = 0
    local limpiarBloqueoSiguiente = false

    scrollFrame._bloqueoClic = false

    local function ObtenerMaxScroll()
        local _, maxVal = sliderRef:GetMinMaxValues()
        return maxVal or 0
    end

    local function FijarScroll(valor)
        local maxVal = ObtenerMaxScroll()
        if valor < 0 then
            valor = 0
        elseif valor > maxVal then
            valor = maxVal
        end
        sliderRef:SetValue(valor)
    end

    local function IniciarToque(_, button)
        if button and button ~= "LeftButton" then return end
        TraerAlFrente()
        velocidad = 0
        limpiarBloqueoSiguiente = false
        scrollFrame._bloqueoClic = false

        if ObtenerMaxScroll() <= 0 then
            presionado = false
            arrastrando = false
            return
        end

        local _, cy = GetCursorPosition()
        local escala = scrollFrame:GetEffectiveScale() or 1
        yInicio = cy / escala
        yAnterior = yInicio
        presionado = true
        arrastrando = false
    end

    scrollFrame.ConectarTactil = function(target)
        if not target or target._capriTactilConectado or not target.HookScript then return end
        target._capriTactilConectado = true
        target:HookScript("OnMouseDown", IniciarToque)
    end

    scrollFrame.DetenerInercia = function()
        velocidad = 0
        presionado = false
        arrastrando = false
    end

    scrollFrame.ConectarTactil(scrollFrame)
    scrollFrame.ConectarTactil(childFrame)

    scrollFrame:HookScript("OnUpdate", function(_, elapsed)
        if limpiarBloqueoSiguiente then
            scrollFrame._bloqueoClic = false
            limpiarBloqueoSiguiente = false
        end

        if presionado then
            if not IsMouseButtonDown("LeftButton") then
                presionado = false
                if arrastrando then
                    arrastrando = false
                    scrollFrame._bloqueoClic = true
                    limpiarBloqueoSiguiente = true
                    if math.abs(velocidad) < 35 then
                        velocidad = 0
                    end
                end
                return
            end

            local _, cy = GetCursorPosition()
            local escala = scrollFrame:GetEffectiveScale() or 1
            local yActual = cy / escala

            if not arrastrando and math.abs(yActual - yInicio) >= SWIPE_UMBRAL then
                arrastrando = true
                scrollFrame._bloqueoClic = true
                if GameTooltip and GameTooltip:IsShown() then
                    GameTooltip:Hide()
                end
            end

            if arrastrando then
                local dy = yActual - yAnterior
                if dy ~= 0 then
                    FijarScroll(sliderRef:GetValue() + dy)
                    local dt = (elapsed and elapsed > 0) and elapsed or 0.016
                    local instVel = dy / dt
                    if instVel > 2400 then instVel = 2400 end
                    if instVel < -2400 then instVel = -2400 end
                    velocidad = instVel * 0.65 + velocidad * 0.35
                end
                yAnterior = yActual
            end
        elseif math.abs(velocidad) > 1 then
            local maxVal = ObtenerMaxScroll()
            if maxVal <= 0 then
                velocidad = 0
                return
            end

            local dt = (elapsed and elapsed > 0) and elapsed or 0.016
            local actual = sliderRef:GetValue()
            local siguiente = actual + velocidad * dt

            if siguiente <= 0 then
                sliderRef:SetValue(0)
                velocidad = 0
            elseif siguiente >= maxVal then
                sliderRef:SetValue(maxVal)
                velocidad = 0
            else
                sliderRef:SetValue(siguiente)
                velocidad = velocidad * (0.04 ^ dt)
                if math.abs(velocidad) < 8 then
                    velocidad = 0
                end
            end
        end
    end)
end

frame = CreateFrame("Frame", "CapriDialogoFrame", UIParent)
frame:SetSize(W, H)
frame:SetScale(1.25)
frame:SetPoint("CENTER")
frame:SetFrameStrata("DIALOG")
frame:SetFrameLevel(100)
frame:SetMovable(true)
frame:SetClampedToScreen(true)
frame:EnableMouse(true)
if C.StyleWotLKWindow then
    C.StyleWotLKWindow(frame)
end
ConectarFrente(frame)
frame:Hide()

tinsert(UISpecialFrames, "CapriDialogoFrame")

banda = CreateFrame("Frame", nil, frame)
banda:SetPoint("TOPLEFT", 6, -6)
banda:SetSize(W - 12, TOP_H - 4)
if C.StyleWotLKHeader then
    C.StyleWotLKHeader(banda)
end
banda:EnableMouse(true)
banda:RegisterForDrag("LeftButton")
ConectarFrente(banda)
banda:SetScript("OnDragStart", function()
    TraerAlFrente()
    frame:StartMoving()
end)
banda:SetScript("OnDragStop", function()
    frame:StopMovingOrSizing()
    if CaprimedinaUIDB then
        local p, _, rp, x, y = frame:GetPoint()
        CaprimedinaUIDB.dialogoPos = { p = p, rp = rp, x = x, y = y }
    end
end)

portraitFrame = CreateFrame("Frame", nil, banda)
portraitFrame:SetSize(48, 48)
portraitFrame:SetPoint("TOPLEFT", 14, -7)
AplicarMarco(portraitFrame, 0.72, 0.58, 0.30, 1, 0.05, 0.05, 0.05, 1)

portraitTex = portraitFrame:CreateTexture(nil, "ARTWORK")
portraitTex:SetPoint("TOPLEFT", EDGE_PX, -EDGE_PX)
portraitTex:SetPoint("BOTTOMRIGHT", -EDGE_PX, EDGE_PX)

portraitFallback = portraitFrame:CreateTexture(nil, "ARTWORK")
portraitFallback:SetPoint("TOPLEFT", EDGE_PX, -EDGE_PX)
portraitFallback:SetPoint("BOTTOMRIGHT", -EDGE_PX, EDGE_PX)
portraitFallback:SetTexture("Interface\\Icons\\INV_Misc_Book_09")
portraitFallback:SetTexCoord(0.08, 0.92, 0.08, 0.92)
portraitFallback:Hide()

local glowTop = banda:CreateTexture(nil, "BACKGROUND")
glowTop:SetTexture(T .. "glow")
glowTop:SetPoint("CENTER", portraitFrame, "CENTER", 0, 0)
glowTop:SetSize(78, 78)
glowTop:SetVertexColor(0.88, 0.70, 0.30, 0.22)

tituloNpc = Texto(banda, 22, ORO_CLARO)
tituloNpc:SetPoint("TOPLEFT", 74, -10)
tituloNpc:SetWidth(W - 150)
tituloNpc:SetJustifyH("LEFT")

subtituloNpc = Texto(banda, 11, TEXTO_SUAVE)
subtituloNpc:SetPoint("TOPLEFT", 74, -38)
subtituloNpc:SetText("Conversación")

local btnCerrar = Boton(banda, "X", 32, 32, true)
btnCerrar:SetPoint("TOPRIGHT", -12, -15)
btnCerrar:SetScript("OnClick", function()
    frame:Hide()
end)

Remache(10, 10)
Remache(W - 20, 10)
Remache(10, H - 20)
Remache(W - 20, H - 20)

panelIzq = Panel(frame, PAD, BODY_Y, LEFT_W, BODY_H)

local TXT_W = LEFT_W - 46
local TXT_H = BODY_H - 24

scrollTexto = CreateFrame("ScrollFrame", nil, panelIzq)
scrollTexto:SetPoint("TOPLEFT", 12, -12)
scrollTexto:SetSize(TXT_W, TXT_H)
scrollTexto:EnableMouse(true)
scrollTexto:EnableMouseWheel(true)
ConectarFrente(scrollTexto)

textoHija = CreateFrame("Frame", nil, scrollTexto)
textoHija:SetWidth(TXT_W)
textoHija:SetHeight(1)
textoHija:EnableMouse(true)
scrollTexto:SetScrollChild(textoHija)
ConectarFrente(textoHija)

sliderTexto, btnSubirTxt, btnBajarTxt = CrearBarraScroll(panelIzq, scrollTexto, 120)
ConfigurarScrollTactil(scrollTexto, textoHija, sliderTexto)

scrollTexto:SetScript("OnMouseWheel", function(_, delta)
    if not sliderTexto:IsShown() then return end
    scrollTexto.DetenerInercia()
    sliderTexto:SetValue(sliderTexto:GetValue() - delta * 42)
end)

txtTituloMision = Texto(textoHija, 18, ORO_CLARO)
txtTituloMision:SetPoint("TOPLEFT", 2, -2)
txtTituloMision:SetWidth(TXT_W - 6)
txtTituloMision:SetJustifyH("LEFT")

txtCuerpo = Texto(textoHija, 13, TEXTO)
txtCuerpo:SetWidth(TXT_W - 6)
txtCuerpo:SetJustifyH("LEFT")
txtCuerpo:SetSpacing(3)

txtObjTitulo = Texto(textoHija, 15, ORO)
txtObjTitulo:SetWidth(TXT_W - 6)
txtObjTitulo:SetJustifyH("LEFT")
txtObjTitulo:SetText("Objetivos")

txtObjetivos = Texto(textoHija, 13, TEXTO)
txtObjetivos:SetWidth(TXT_W - 6)
txtObjetivos:SetJustifyH("LEFT")
txtObjetivos:SetSpacing(3)

txtReqDinero = Texto(textoHija, 13, ORO_CLARO)
txtReqDinero:SetWidth(TXT_W - 6)
txtReqDinero:SetJustifyH("LEFT")

local function AplicarScrollTexto(alturaTotal)
    scrollTexto.DetenerInercia()
    textoHija:SetHeight(math.max(1, alturaTotal))
    local maxScroll = math.max(0, alturaTotal - TXT_H)
    sliderTexto:SetMinMaxValues(0, maxScroll)
    sliderTexto:SetValue(0)
    scrollTexto:SetVerticalScroll(0)
    if maxScroll > 0 then
        sliderTexto:Show()
        btnSubirTxt:Show()
        btnBajarTxt:Show()
    else
        sliderTexto:Hide()
        btnSubirTxt:Hide()
        btnBajarTxt:Hide()
    end
    sliderTexto.ActualizarEstadoBotones(0)
end

panelDer = Panel(frame, PAD + LEFT_W + 18, BODY_Y, RIGHT_W, BODY_H)

rightHeader = Texto(panelDer, 15, ORO)
rightHeader:SetPoint("TOPLEFT", 14, -12)
rightHeader:SetText("Opciones disponibles")

local rightLinea = panelDer:CreateTexture(nil, "ARTWORK")
rightLinea:SetTexture("Interface\\Buttons\\WHITE8X8")
rightLinea:SetVertexColor(0.55, 0.42, 0.20, 0.70)
rightLinea:SetPoint("TOPLEFT", 14, -34)
rightLinea:SetPoint("TOPRIGHT", -14, -34)
rightLinea:SetHeight(1)

rightVacio = Texto(panelDer, 13, TEXTO_SUAVE)
rightVacio:SetPoint("CENTER", panelDer, "CENTER", 0, -10)
rightVacio:SetText("Sin opciones adicionales.")
rightVacio:Hide()

local LST_W = RIGHT_W - 46
local LST_H = BODY_H - 52

scrollLista = CreateFrame("ScrollFrame", nil, panelDer)
scrollLista:SetPoint("TOPLEFT", 12, -42)
scrollLista:SetSize(LST_W, LST_H)
scrollLista:EnableMouse(true)
scrollLista:EnableMouseWheel(true)
ConectarFrente(scrollLista)

listaHija = CreateFrame("Frame", nil, scrollLista)
listaHija:SetWidth(LST_W)
listaHija:SetHeight(1)
listaHija:EnableMouse(true)
scrollLista:SetScrollChild(listaHija)
ConectarFrente(listaHija)

sliderLista, btnSubirLst, btnBajarLst = CrearBarraScroll(panelDer, scrollLista, 140)
ConfigurarScrollTactil(scrollLista, listaHija, sliderLista)

scrollLista:SetScript("OnMouseWheel", function(_, delta)
    if not sliderLista:IsShown() then return end
    scrollLista.DetenerInercia()
    sliderLista:SetValue(sliderLista:GetValue() - delta * 50)
end)

local function AplicarScrollLista(alturaTotal)
    scrollLista.DetenerInercia()
    listaHija:SetHeight(math.max(1, alturaTotal))
    local maxScroll = math.max(0, alturaTotal - LST_H)
    sliderLista:SetMinMaxValues(0, maxScroll)
    sliderLista:SetValue(0)
    scrollLista:SetVerticalScroll(0)
    if maxScroll > 0 then
        sliderLista:Show()
        btnSubirLst:Show()
        btnBajarLst:Show()
    else
        sliderLista:Hide()
        btnSubirLst:Hide()
        btnBajarLst:Hide()
    end
    sliderLista.ActualizarEstadoBotones(0)
end

local function ObtenerSeccionHeader(idx, texto, y)
    local h = seccionHeaders[idx]
    if not h then
        h = CreateFrame("Frame", nil, listaHija)
        h:SetSize(LST_W, 24)
        h:EnableMouse(true)
        scrollLista.ConectarTactil(h)
        AplicarMarco(h, 0.42, 0.32, 0.16, 0.78, 0.11, 0.08, 0.05, 0.92)

        h.texto = Texto(h, 12, ORO)
        h.texto:SetPoint("LEFT", 8, 0)
        seccionHeaders[idx] = h
    end
    h:ClearAllPoints()
    h:SetPoint("TOPLEFT", 0, -y)
    h.texto:SetText(texto)
    h:Show()
    return h
end

local function ObtenerFilaOpcion(idx)
    local b = opcionFilas[idx]
    if not b then
        b = CreateFrame("Button", nil, listaHija)
        b:SetSize(LST_W, 44)
        b:RegisterForClicks("AnyUp")
        ConectarFrente(b)
        scrollLista.ConectarTactil(b)

        AplicarMarco(b, 0.48, 0.38, 0.18, 0.92, 0.08, 0.06, 0.045, 0.95)

        b.icono = b:CreateTexture(nil, "ARTWORK")
        b.icono:SetSize(22, 22)
        b.icono:SetPoint("LEFT", 10, 0)

        b.texto = Texto(b, 13, TEXTO)
        b.texto:SetPoint("LEFT", 40, 0)
        b.texto:SetPoint("RIGHT", -10, 0)
        b.texto:SetJustifyH("LEFT")

        b.hl = b:CreateTexture(nil, "HIGHLIGHT")
        b.hl:SetPoint("TOPLEFT", EDGE_PX, -EDGE_PX)
        b.hl:SetPoint("BOTTOMRIGHT", -EDGE_PX, EDGE_PX)
        b.hl:SetTexture("Interface\\Buttons\\WHITE8X8")
        b.hl:SetVertexColor(1, 0.85, 0.45, 0.12)

        b:SetScript("OnClick", function(self)
            if scrollLista._bloqueoClic then
                scrollLista._bloqueoClic = false
                return
            end
            TraerAlFrente()
            if self.accion then
                self.accion()
            end
        end)

        opcionFilas[idx] = b
    end
    return b
end

local function ObtenerFilaReward(idx)
    local b = rewardFilas[idx]
    if not b then
        b = CreateFrame("Button", nil, listaHija)
        b:SetSize(LST_W, 48)
        b:RegisterForClicks("AnyUp")
        ConectarFrente(b)
        scrollLista.ConectarTactil(b)

        AplicarMarco(b, 0.48, 0.38, 0.18, 0.92, 0.08, 0.06, 0.045, 0.95)

        b.glow = b:CreateTexture(nil, "BACKGROUND")
        b.glow:SetTexture(T .. "glow")
        b.glow:SetPoint("TOPLEFT", EDGE_PX, -EDGE_PX)
        b.glow:SetPoint("BOTTOMRIGHT", -EDGE_PX, EDGE_PX)
        b.glow:SetVertexColor(1, 0.78, 0.35, 0.20)
        b.glow:Hide()

        b.icono = Icono(b, 36)
        b.icono:SetPoint("LEFT", 7, 0)

        b.nombre = Texto(b, 13, TEXTO)
        b.nombre:SetPoint("TOPLEFT", 52, -8)
        b.nombre:SetWidth(LST_W - 110)
        b.nombre:SetJustifyH("LEFT")

        b.sub = Texto(b, 10, TEXTO_SUAVE)
        b.sub:SetPoint("TOPLEFT", 52, -27)
        b.sub:SetWidth(LST_W - 110)
        b.sub:SetJustifyH("LEFT")

        b.cant = Texto(b, 13, ORO_CLARO)
        b.cant:SetPoint("RIGHT", -10, 0)

        b.hl = b:CreateTexture(nil, "HIGHLIGHT")
        b.hl:SetPoint("TOPLEFT", EDGE_PX, -EDGE_PX)
        b.hl:SetPoint("BOTTOMRIGHT", -EDGE_PX, EDGE_PX)
        b.hl:SetTexture("Interface\\Buttons\\WHITE8X8")
        b.hl:SetVertexColor(1.0, 0.86, 0.50, 0.12)

        b.Marcar = function(self, elegido)
            if elegido then
                ColorearMarco(self, 0.90, 0.74, 0.34, 1)
                self:SetBackdropColor(0.20, 0.16, 0.09, 1)
                self.glow:Show()
            else
                ColorearMarco(self, 0.38, 0.37, 0.36, 1)
                self:SetBackdropColor(0.065, 0.064, 0.064, 1)
                self.glow:Hide()
            end
        end

        b:SetScript("OnClick", function(self)
            if scrollLista._bloqueoClic then
                scrollLista._bloqueoClic = false
                return
            end
            TraerAlFrente()
            if self.itemType and self.itemIndex and IsShiftKeyDown and IsShiftKeyDown() and ChatEdit_InsertLink then
                local link = GetQuestItemLink and GetQuestItemLink(self.itemType, self.itemIndex)
                if link and ChatEdit_InsertLink(link) then
                    return
                end
            end
            if self.esEleccion and modoActual == "COMPLETE" then
                selectedChoice = self.itemIndex or 0
                for _, f in ipairs(rewardFilas) do
                    if f:IsShown() and f.esEleccion then
                        f:Marcar(f.itemIndex == selectedChoice)
                    end
                end
                Habilitar(btnPrincipal, selectedChoice > 0)
            end
        end)

        b:SetScript("OnEnter", function(self)
            if scrollLista._bloqueoClic then return end
            if not self.itemType or not self.itemIndex then return end
            GameTooltip:SetOwner(self, "ANCHOR_LEFT")
            if GameTooltip.SetQuestItem then
                GameTooltip:SetQuestItem(self.itemType, self.itemIndex)
            else
                local link = GetQuestItemLink and GetQuestItemLink(self.itemType, self.itemIndex)
                if link then GameTooltip:SetHyperlink(link) end
            end
            if self.esEleccion and modoActual == "COMPLETE" then
                GameTooltip:AddLine("Toca para elegir esta recompensa", 0.45, 0.90, 0.45)
            end
            GameTooltip:Show()
        end)
        b:SetScript("OnLeave", function()
            GameTooltip:Hide()
        end)

        rewardFilas[idx] = b
    end
    return b
end

local function LimpiarPaneles()
    txtTituloMision:Hide()
    txtCuerpo:Hide()
    txtObjTitulo:Hide()
    txtObjetivos:Hide()
    txtReqDinero:Hide()
    rightVacio:SetText("Sin opciones adicionales.")
    rightVacio:Hide()

    for _, h in ipairs(seccionHeaders) do h:Hide() end
    for _, b in ipairs(opcionFilas) do
        b.accion = nil
        b:Hide()
    end
    for _, b in ipairs(rewardFilas) do
        b.itemType = nil
        b.itemIndex = nil
        b.esEleccion = false
        b:Marcar(false)
        b:Hide()
    end
end

local lineaInferior = frame:CreateTexture(nil, "ARTWORK")
lineaInferior:SetTexture("Interface\\Buttons\\WHITE8X8")
lineaInferior:SetVertexColor(0.55, 0.42, 0.20, 0.65)
lineaInferior:SetPoint("TOPLEFT", PAD, -(H - 76))
lineaInferior:SetPoint("TOPRIGHT", -PAD, -(H - 76))
lineaInferior:SetHeight(1)

btnSecundario = Boton(frame, "Adiós", 160, 40, false)
btnSecundario:SetPoint("BOTTOMLEFT", frame, "BOTTOMLEFT", PAD, 20)

btnPrincipal = Boton(frame, "Aceptar", 190, 40, true)
btnPrincipal:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", -PAD, 20)

local function ActualizarRetrato()
    local nombre = (UnitName and UnitName("npc")) or (GetTitleText and GetTitleText()) or "Personaje"
    tituloNpc:SetText(nombre)
    if UnitExists and UnitExists("npc") and SetPortraitTexture then
        portraitFallback:Hide()
        portraitTex:Show()
        SetPortraitTexture(portraitTex, "npc")
    else
        portraitTex:Hide()
        portraitFallback:Show()
    end
end

local function AgregarBloqueRecompensas(yInicial, nSecInicial, nRewInicial, permitirEleccion)
    local y = yInicial
    local nSec = nSecInicial
    local nRew = nRewInicial

    local numChoices = (GetNumQuestChoices and GetNumQuestChoices()) or 0
    local numRewards = (GetNumQuestRewards and GetNumQuestRewards()) or 0
    local money = (GetRewardMoney and GetRewardMoney()) or 0
    local xp = (GetRewardXP and GetRewardXP()) or 0
    local spellIcon, spellName
    if GetRewardSpell then
        spellIcon, spellName = GetRewardSpell()
    end

    numChoicesActual = numChoices
    if permitirEleccion and numChoices == 1 and selectedChoice == 0 then
        selectedChoice = 1
    end

    if numChoices > 0 then
        nSec = nSec + 1
        ObtenerSeccionHeader(nSec, permitirEleccion and "Elige una recompensa:" or "Podrás elegir una recompensa:", y)
        y = y + 28

        for i = 1, numChoices do
            local name, tex, count, quality, isUsable = GetQuestItemInfo("choice", i)
            local link = GetQuestItemLink and GetQuestItemLink("choice", i)
            local rarity = quality
            if link then
                local _, _, r = GetItemInfo(link)
                if r then rarity = r end
            end

            nRew = nRew + 1
            local fila = ObtenerFilaReward(nRew)
            fila.itemType = "choice"
            fila.itemIndex = i
            fila.esEleccion = permitirEleccion
            fila:ClearAllPoints()
            fila:SetPoint("TOPLEFT", 0, -y)
            fila.icono.icon:SetTexture(tex or "Interface\\Icons\\INV_Misc_QuestionMark")
            fila.icono:SetCalidad(rarity)
            fila.nombre:SetText(name or "Objeto")
            if rarity and rarity >= 2 and GetItemQualityColor then
                local r, g, b = GetItemQualityColor(rarity)
                fila.nombre:SetTextColor(r, g, b)
            else
                fila.nombre:SetTextColor(unpack(ORO_CLARO))
            end

            if isUsable == false then
                fila.sub:SetText("No puedes usar este objeto")
                fila.sub:SetTextColor(unpack(ROJO))
            else
                fila.sub:SetText(permitirEleccion and "Toca para seleccionar" or "Recompensa opcional")
                fila.sub:SetTextColor(unpack(TEXTO_SUAVE))
            end

            fila.cant:SetText((count and count > 1) and ("x" .. count) or "")
            fila:Marcar(permitirEleccion and selectedChoice == i)
            fila:Show()
            y = y + 52
        end
    end

    if numRewards > 0 or spellName or money > 0 or xp > 0 then
        nSec = nSec + 1
        ObtenerSeccionHeader(nSec, "Recibirás:", y)
        y = y + 28

        for i = 1, numRewards do
            local name, tex, count, quality, isUsable = GetQuestItemInfo("reward", i)
            local link = GetQuestItemLink and GetQuestItemLink("reward", i)
            local rarity = quality
            if link then
                local _, _, r = GetItemInfo(link)
                if r then rarity = r end
            end

            nRew = nRew + 1
            local fila = ObtenerFilaReward(nRew)
            fila.itemType = "reward"
            fila.itemIndex = i
            fila.esEleccion = false
            fila:ClearAllPoints()
            fila:SetPoint("TOPLEFT", 0, -y)
            fila.icono.icon:SetTexture(tex or "Interface\\Icons\\INV_Misc_QuestionMark")
            fila.icono:SetCalidad(rarity)
            fila.nombre:SetText(name or "Objeto")
            fila.nombre:SetTextColor(unpack(TEXTO))
            fila.sub:SetText(isUsable == false and "No puedes usar este objeto" or "Recompensa asegurada")
            fila.sub:SetTextColor(unpack(isUsable == false and ROJO or TEXTO_SUAVE))
            fila.cant:SetText((count and count > 1) and ("x" .. count) or "")
            fila:Marcar(false)
            fila:Show()
            y = y + 52
        end

        if spellName and spellName ~= "" then
            nRew = nRew + 1
            local fila = ObtenerFilaReward(nRew)
            fila.itemType = nil
            fila.itemIndex = nil
            fila.esEleccion = false
            fila:ClearAllPoints()
            fila:SetPoint("TOPLEFT", 0, -y)
            fila.icono.icon:SetTexture(spellIcon or "Interface\\Icons\\Spell_Holy_MagicalSentry")
            fila.icono:SetCalidad(3)
            fila.nombre:SetText(spellName)
            fila.nombre:SetTextColor(unpack(ORO_CLARO))
            fila.sub:SetText("Hechizo aprendido")
            fila.sub:SetTextColor(unpack(TEXTO_SUAVE))
            fila.cant:SetText("")
            fila:Marcar(false)
            fila:Show()
            y = y + 52
        end

        if money > 0 or xp > 0 then
            local resumen = {}
            if money > 0 then
                resumen[#resumen + 1] = FormatearDinero(money)
            end
            if xp > 0 then
                resumen[#resumen + 1] = "|cff88ccff" .. xp .. " PX|r"
            end
            nSec = nSec + 1
            ObtenerSeccionHeader(nSec, table.concat(resumen, "     "), y)
            y = y + 28
        end
    end

    return y, nSec, nRew
end

function RenderGossip()
    LimpiarPaneles()
    ActualizarRetrato()
    rightHeader:SetText("Opciones disponibles")

    local textoGossip = (GetGossipText and GetGossipText()) or ""
    txtCuerpo:ClearAllPoints()
    txtCuerpo:SetPoint("TOPLEFT", 2, -4)
    txtCuerpo:SetText(textoGossip)
    txtCuerpo:Show()
    AplicarScrollTexto((txtCuerpo:GetStringHeight() or 40) + 16)

    local y = 0
    local nSec = 0
    local nOpc = 0

    local active = { GetGossipActiveQuests() }
    local numActive = (GetNumGossipActiveQuests and GetNumGossipActiveQuests()) or math.floor(#active / 4)
    -- 4 valores por mision activa (titulo, nivel, isTrivial, isComplete). El
    -- operador # no sirve aqui: los flags nil dejan huecos en la tabla.
    local strideAct = 4
    if numActive > 0 then
        nSec = nSec + 1
        ObtenerSeccionHeader(nSec, "Misiones activas", y)
        y = y + 28
        for i = 1, numActive do
            local base = (i - 1) * strideAct
            local title = active[base + 1]
            local level = active[base + 2]
            local isComplete = active[base + 4]
            local questIdx = i

            nOpc = nOpc + 1
            local fila = ObtenerFilaOpcion(nOpc)
            fila:ClearAllPoints()
            fila:SetPoint("TOPLEFT", 0, -y)
            fila.icono:SetTexture(isComplete
                and "Interface\\GossipFrame\\ActiveQuestIcon"
                or "Interface\\GossipFrame\\IncompleteQuestIcon")
            local prefijo = (level and level > 0) and ("[" .. level .. "] ") or ""
            fila.texto:SetText(prefijo .. (title or "Misión"))
            fila.texto:SetTextColor(unpack(isComplete and VERDE or ORO_CLARO))
            fila.accion = function()
                SelectGossipActiveQuest(questIdx)
            end
            fila:Show()
            y = y + 48
        end
    end

    local avail = { GetGossipAvailableQuests() }
    local numAvail = (GetNumGossipAvailableQuests and GetNumGossipAvailableQuests()) or math.floor(#avail / 5)
    -- 5 valores por mision disponible; `#avail` no es fiable por los flags nil.
    local strideAvail = 5
    if numAvail > 0 then
        nSec = nSec + 1
        ObtenerSeccionHeader(nSec, "Misiones disponibles", y)
        y = y + 28
        for i = 1, numAvail do
            local base = (i - 1) * strideAvail
            local title = avail[base + 1]
            local level = avail[base + 2]
            local isDaily = avail[base + 4]
            local isRepeatable = avail[base + 5]
            local questIdx = i

            nOpc = nOpc + 1
            local fila = ObtenerFilaOpcion(nOpc)
            fila:ClearAllPoints()
            fila:SetPoint("TOPLEFT", 0, -y)
            fila.icono:SetTexture((isDaily or isRepeatable)
                and "Interface\\GossipFrame\\DailyQuestIcon"
                or "Interface\\GossipFrame\\AvailableQuestIcon")
            local prefijo = (level and level > 0) and ("[" .. level .. "] ") or ""
            fila.texto:SetText(prefijo .. (title or "Misión"))
            fila.texto:SetTextColor(unpack((isDaily or isRepeatable) and AZUL_DIARIA or ORO_CLARO))
            fila.accion = function()
                SelectGossipAvailableQuest(questIdx)
            end
            fila:Show()
            y = y + 48
        end
    end

    local opts = { GetGossipOptions() }
    local numOpts = math.floor(#opts / 2)
    if numOpts > 0 then
        if nSec > 0 then
            nSec = nSec + 1
            ObtenerSeccionHeader(nSec, "Servicios y preguntas", y)
            y = y + 28
        end
        for i = 1, numOpts do
            local base = (i - 1) * 2
            local text = opts[base + 1]
            local gType = opts[base + 2]
            local optIdx = i

            nOpc = nOpc + 1
            local fila = ObtenerFilaOpcion(nOpc)
            fila:ClearAllPoints()
            fila:SetPoint("TOPLEFT", 0, -y)
            fila.icono:SetTexture(IconoGossip(gType))
            fila.texto:SetText(text or "Continuar")
            fila.texto:SetTextColor(unpack(TEXTO))
            fila.accion = function()
                SelectGossipOption(optIdx)
            end
            fila:Show()
            y = y + 48
        end
    end

    if y == 0 then
        subtituloNpc:SetText("Respuesta del personaje")
        rightVacio:SetText("Sin opciones adicionales.")
        rightVacio:Show()
    else
        subtituloNpc:SetText("Conversación y servicios")
    end
    AplicarScrollLista(y)

    btnSecundario:Hide()
    btnPrincipal:Show()
    btnPrincipal:SetText("Adiós")
    Habilitar(btnPrincipal, true)
    btnPrincipal:SetScript("OnClick", function()
        frame:Hide()
    end)
end

function RenderGreeting()
    LimpiarPaneles()
    ActualizarRetrato()
    subtituloNpc:SetText("Misiones del personaje")
    rightHeader:SetText("Selecciona una misión")

    local saludo = (GetGreetingText and GetGreetingText()) or ""
    txtCuerpo:ClearAllPoints()
    txtCuerpo:SetPoint("TOPLEFT", 2, -4)
    txtCuerpo:SetText(saludo)
    txtCuerpo:Show()
    AplicarScrollTexto((txtCuerpo:GetStringHeight() or 40) + 16)

    local y = 0
    local nSec = 0
    local nOpc = 0

    local numAct = (GetNumActiveQuests and GetNumActiveQuests()) or 0
    if numAct > 0 then
        nSec = nSec + 1
        ObtenerSeccionHeader(nSec, "Misiones activas", y)
        y = y + 28
        for i = 1, numAct do
            local title = GetActiveTitle(i)
            local level = GetActiveLevel(i)
            local idx = i
            nOpc = nOpc + 1
            local fila = ObtenerFilaOpcion(nOpc)
            fila:ClearAllPoints()
            fila:SetPoint("TOPLEFT", 0, -y)
            fila.icono:SetTexture("Interface\\GossipFrame\\ActiveQuestIcon")
            local prefijo = (level and level > 0) and ("[" .. level .. "] ") or ""
            fila.texto:SetText(prefijo .. (title or "Misión"))
            fila.texto:SetTextColor(unpack(ORO_CLARO))
            fila.accion = function()
                SelectActiveQuest(idx)
            end
            fila:Show()
            y = y + 48
        end
    end

    local numAvail = (GetNumAvailableQuests and GetNumAvailableQuests()) or 0
    if numAvail > 0 then
        nSec = nSec + 1
        ObtenerSeccionHeader(nSec, "Misiones disponibles", y)
        y = y + 28
        for i = 1, numAvail do
            local title = GetAvailableTitle(i)
            local level = GetAvailableLevel(i)
            -- GetAvailableQuestInfo devuelve (isTrivial, isDaily, isRepeatable)
            local isTrivial, isDaily, isRepeatable = GetAvailableQuestInfo and GetAvailableQuestInfo(i)
            if isRepeatable then isDaily = 1 end
            local idx = i
            nOpc = nOpc + 1
            local fila = ObtenerFilaOpcion(nOpc)
            fila:ClearAllPoints()
            fila:SetPoint("TOPLEFT", 0, -y)
            fila.icono:SetTexture(isDaily
                and "Interface\\GossipFrame\\DailyQuestIcon"
                or "Interface\\GossipFrame\\AvailableQuestIcon")
            local prefijo = (level and level > 0) and ("[" .. level .. "] ") or ""
            fila.texto:SetText(prefijo .. (title or "Misión"))
            fila.texto:SetTextColor(unpack(isDaily and AZUL_DIARIA or ORO_CLARO))
            fila.accion = function()
                SelectAvailableQuest(idx)
            end
            fila:Show()
            y = y + 48
        end
    end

    if y == 0 then
        rightVacio:SetText("Sin opciones adicionales.")
        rightVacio:Show()
    end
    AplicarScrollLista(y)

    btnSecundario:Hide()
    btnPrincipal:Show()
    btnPrincipal:SetText("Adiós")
    Habilitar(btnPrincipal, true)
    btnPrincipal:SetScript("OnClick", function()
        frame:Hide()
    end)
end

function RenderDetail()
    LimpiarPaneles()
    ActualizarRetrato()
    subtituloNpc:SetText("Nueva misión")
    rightHeader:SetText("Recompensas")

    local titulo = (GetTitleText and GetTitleText()) or "Misión"
    local desc = (GetQuestText and GetQuestText()) or ""
    local obj = (GetObjectiveText and GetObjectiveText()) or ""

    txtTituloMision:SetText(titulo)
    txtTituloMision:Show()
    local yTxt = (txtTituloMision:GetStringHeight() or 22) + 12

    txtCuerpo:ClearAllPoints()
    txtCuerpo:SetPoint("TOPLEFT", 2, -yTxt)
    txtCuerpo:SetText(desc)
    txtCuerpo:Show()
    yTxt = yTxt + (txtCuerpo:GetStringHeight() or 40) + 16

    if obj ~= "" then
        txtObjTitulo:ClearAllPoints()
        txtObjTitulo:SetPoint("TOPLEFT", 2, -yTxt)
        txtObjTitulo:Show()
        yTxt = yTxt + 22

        txtObjetivos:ClearAllPoints()
        txtObjetivos:SetPoint("TOPLEFT", 2, -yTxt)
        txtObjetivos:SetText(obj)
        txtObjetivos:Show()
        yTxt = yTxt + (txtObjetivos:GetStringHeight() or 24) + 12
    end

    AplicarScrollTexto(yTxt)

    selectedChoice = 0
    local yLst = AgregarBloqueRecompensas(0, 0, 0, false)
    if yLst == 0 then
        rightVacio:SetText("Esta misión no otorga objetos.")
        rightVacio:Show()
    end
    AplicarScrollLista(yLst)

    btnSecundario:Show()
    btnSecundario:SetText("Rechazar")
    Habilitar(btnSecundario, true)
    btnSecundario:SetScript("OnClick", function()
        DeclineQuest()
    end)

    btnPrincipal:Show()
    btnPrincipal:SetText("Aceptar misión")
    Habilitar(btnPrincipal, true)
    btnPrincipal:SetScript("OnClick", function()
        AcceptQuest()
    end)
end

function RenderProgress()
    LimpiarPaneles()
    ActualizarRetrato()
    subtituloNpc:SetText("Progreso de misión")
    rightHeader:SetText("Requisitos de entrega")

    local titulo = (GetTitleText and GetTitleText()) or "Misión"
    local prog = (GetProgressText and GetProgressText()) or ""
    local reqMoney = (GetQuestMoneyToGet and GetQuestMoneyToGet()) or 0

    txtTituloMision:SetText(titulo)
    txtTituloMision:Show()
    local yTxt = (txtTituloMision:GetStringHeight() or 22) + 12

    txtCuerpo:ClearAllPoints()
    txtCuerpo:SetPoint("TOPLEFT", 2, -yTxt)
    txtCuerpo:SetText(prog)
    txtCuerpo:Show()
    yTxt = yTxt + (txtCuerpo:GetStringHeight() or 40) + 14

    if reqMoney > 0 then
        local tienes = (GetMoney and GetMoney()) or 0
        txtReqDinero:ClearAllPoints()
        txtReqDinero:SetPoint("TOPLEFT", 2, -yTxt)
        txtReqDinero:SetText("Dinero requerido: " .. FormatearDinero(reqMoney))
        txtReqDinero:SetTextColor(unpack(tienes >= reqMoney and VERDE or ROJO))
        txtReqDinero:Show()
        yTxt = yTxt + 24
    end

    AplicarScrollTexto(yTxt)

    local y = 0
    local nRew = 0
    local numItems = (GetNumQuestItems and GetNumQuestItems()) or 0
    if numItems > 0 then
        ObtenerSeccionHeader(1, "Objetos necesarios:", y)
        y = y + 28
        for i = 1, numItems do
            local name, tex, count, quality = GetQuestItemInfo("required", i)
            local link = GetQuestItemLink and GetQuestItemLink("required", i)
            local rarity = quality
            if link then
                local _, _, r = GetItemInfo(link)
                if r then rarity = r end
            end

            nRew = nRew + 1
            local fila = ObtenerFilaReward(nRew)
            fila.itemType = "required"
            fila.itemIndex = i
            fila.esEleccion = false
            fila:ClearAllPoints()
            fila:SetPoint("TOPLEFT", 0, -y)
            fila.icono.icon:SetTexture(tex or "Interface\\Icons\\INV_Misc_QuestionMark")
            fila.icono:SetCalidad(rarity)
            fila.nombre:SetText(name or "Objeto requerido")
            fila.nombre:SetTextColor(unpack(TEXTO))
            fila.sub:SetText("Objeto de misión")
            fila.sub:SetTextColor(unpack(TEXTO_SUAVE))
            fila.cant:SetText((count and count > 0) and ("x" .. count) or "")
            fila:Marcar(false)
            fila:Show()
            y = y + 52
        end
    else
        rightVacio:SetText("Habla para continuar con la misión.")
        rightVacio:Show()
    end

    AplicarScrollLista(y)

    local completable = (IsQuestCompletable and IsQuestCompletable()) and true or false

    btnSecundario:Show()
    btnSecundario:SetText("Cancelar")
    Habilitar(btnSecundario, true)
    btnSecundario:SetScript("OnClick", function()
        frame:Hide()
    end)

    btnPrincipal:Show()
    btnPrincipal:SetText("Continuar")
    Habilitar(btnPrincipal, completable)
    btnPrincipal:SetScript("OnClick", function()
        CompleteQuest()
    end)
end

function RenderComplete()
    LimpiarPaneles()
    ActualizarRetrato()
    subtituloNpc:SetText("Misión completada")
    rightHeader:SetText("Recompensas")

    local titulo = (GetTitleText and GetTitleText()) or "Misión"
    local rewardTxt = (GetRewardText and GetRewardText()) or ""

    txtTituloMision:SetText(titulo)
    txtTituloMision:Show()
    local yTxt = (txtTituloMision:GetStringHeight() or 22) + 12

    txtCuerpo:ClearAllPoints()
    txtCuerpo:SetPoint("TOPLEFT", 2, -yTxt)
    txtCuerpo:SetText(rewardTxt)
    txtCuerpo:Show()
    yTxt = yTxt + (txtCuerpo:GetStringHeight() or 40) + 16

    AplicarScrollTexto(yTxt)

    selectedChoice = 0
    local yLst = AgregarBloqueRecompensas(0, 0, 0, true)
    if yLst == 0 then
        rightVacio:SetText("Pulsa Completar misión para finalizar.")
        rightVacio:Show()
    end
    AplicarScrollLista(yLst)

    btnSecundario:Show()
    btnSecundario:SetText("Cancelar")
    Habilitar(btnSecundario, true)
    btnSecundario:SetScript("OnClick", function()
        frame:Hide()
    end)

    btnPrincipal:Show()
    btnPrincipal:SetText("Completar misión")
    local listo = (numChoicesActual == 0) or (selectedChoice > 0)
    Habilitar(btnPrincipal, listo)
    btnPrincipal:SetScript("OnClick", function()
        if numChoicesActual > 0 and selectedChoice <= 0 then
            if C and C.Print then
                C.Print("|cffffd200Elige primero una recompensa.|r")
            end
            return
        end
        GetQuestReward(selectedChoice)
    end)
end

local function OcultarFrameBlizzard(f)
    if not habilitado or not f then return end
    f.capriOculto = true
    f:SetAlpha(0)
    f:EnableMouse(false)
    f:ClearAllPoints()
    f:SetPoint("TOPLEFT", UIParent, "TOPLEFT", -9999, 9999)

    if not f.capriEnganchado then
        f.capriEnganchado = true
        local oldShow = f.Show
        f.Show = function(self)
            oldShow(self)
            if self.capriOculto then
                self:SetAlpha(0)
                self:EnableMouse(false)
                self:ClearAllPoints()
                self:SetPoint("TOPLEFT", UIParent, "TOPLEFT", -9999, 9999)
            end
        end
        local oldSetPoint = f.SetPoint
        f.SetPoint = function(self, ...)
            if self.capriOculto then
                return oldSetPoint(self, "TOPLEFT", UIParent, "TOPLEFT", -9999, 9999)
            end
            return oldSetPoint(self, ...)
        end
        local oldSetAlpha = f.SetAlpha
        f.SetAlpha = function(self, a)
            if self.capriOculto then
                return oldSetAlpha(self, 0)
            end
            return oldSetAlpha(self, a)
        end
    end
end

local function RestaurarFrameBlizzard(f)
    if not f then return end
    f.capriOculto = false
    f:SetAlpha(1)
    f:EnableMouse(true)
    f:ClearAllPoints()
    f:SetPoint("TOPLEFT", UIParent, "TOPLEFT", 16, -116)
end

local function OcultarNativos()
    OcultarFrameBlizzard(_G.GossipFrame)
    OcultarFrameBlizzard(_G.QuestFrame)
end

local function AplicarHabilitado()
    habilitado = not (type(CaprimedinaUIDB) == "table" and CaprimedinaUIDB.enableDialogo == false)
    if habilitado then
        OcultarNativos()
    else
        RestaurarFrameBlizzard(_G.GossipFrame)
        RestaurarFrameBlizzard(_G.QuestFrame)
        cerrando = true
        if frame then frame:Hide() end
        cerrando = false
    end
end

C.DialogoAplicar = AplicarHabilitado

local ev = CreateFrame("Frame")
ev:RegisterEvent("VARIABLES_LOADED")
ev:RegisterEvent("GOSSIP_SHOW")
ev:RegisterEvent("GOSSIP_CLOSED")
ev:RegisterEvent("BANKFRAME_OPENED")
ev:RegisterEvent("TAXIMAP_OPENED")
ev:RegisterEvent("MERCHANT_SHOW")
ev:RegisterEvent("TRAINER_SHOW")
ev:RegisterEvent("QUEST_GREETING")
ev:RegisterEvent("QUEST_DETAIL")
ev:RegisterEvent("QUEST_PROGRESS")
ev:RegisterEvent("QUEST_COMPLETE")
ev:RegisterEvent("QUEST_FINISHED")
ev:RegisterEvent("QUEST_ITEM_UPDATE")
ev:RegisterEvent("UNIT_PORTRAIT_UPDATE")

local function AbrirModo(modo, renderFn)
    if not habilitado then return end
    OcultarNativos()
    modoActual = modo
    frame:Show()
    TraerAlFrente()
    renderFn()
end

local pendingGossipFrame = CreateFrame("Frame")
local pendingGossipTimer = 0
local pendingGossipActive = false

local function CancelarGossipPendiente()
    pendingGossipActive = false
    pendingGossipTimer = 0
    if pendingGossipFrame:GetScript("OnUpdate") ~= nil then
        pendingGossipFrame:SetScript("OnUpdate", nil)
    end
end

local function PendingGossipOnUpdate(self, elapsed)
    if not pendingGossipActive then
        self:SetScript("OnUpdate", nil)
        return
    end
    pendingGossipTimer = pendingGossipTimer - (elapsed or 0)
    if pendingGossipTimer <= 0 then
        CancelarGossipPendiente()
        if not habilitado then return end
        if (_G.BankFrame and _G.BankFrame:IsShown())
            or (_G.UnifiedBankFrame and _G.UnifiedBankFrame:IsVisible())
            or (_G.MerchantFrame and _G.MerchantFrame:IsShown())
            or (_G.CapriVendedorFrame and _G.CapriVendedorFrame:IsVisible())
            or (_G.TaxiFrame and _G.TaxiFrame:IsShown())
            or (_G.ClassTrainerFrame and _G.ClassTrainerFrame:IsShown()) then
            return
        end
        AbrirModo("GOSSIP", RenderGossip)
    end
end

local function ProgramarGossip(delay)
    pendingGossipTimer = delay or 0.25
    pendingGossipActive = true
    if pendingGossipFrame:GetScript("OnUpdate") ~= PendingGossipOnUpdate then
        pendingGossipFrame:SetScript("OnUpdate", PendingGossipOnUpdate)
    end
end

local function CerrarPorTransicion()
    CancelarGossipPendiente()
    if modoActual == "GOSSIP" then
        modoActual = nil
        cerrando = true
        frame:Hide()
        cerrando = false
    end
end

ev:SetScript("OnEvent", function(_, evento, arg1)
    if evento == "VARIABLES_LOADED" then
        AplicarHabilitado()
        return
    end

    if not habilitado then return end

    if evento == "GOSSIP_SHOW" then
        CancelarGossipPendiente()
        if (_G.BankFrame and _G.BankFrame:IsShown())
            or (_G.UnifiedBankFrame and _G.UnifiedBankFrame:IsVisible()) then
            return
        end

        local numAct = (GetNumGossipActiveQuests and GetNumGossipActiveQuests()) or 0
        local numAvail = (GetNumGossipAvailableQuests and GetNumGossipAvailableQuests()) or 0
        local opts = { GetGossipOptions() }
        local numOpts = math.floor(#opts / 2)
        local textoGossip = (GetGossipText and GetGossipText()) or ""
        local tieneTexto = string.match(textoGossip, "%S") ~= nil

        if numAct == 0 and numAvail == 0 then
            if numOpts == 0 and not tieneTexto then
                return
            elseif numOpts == 1 then
                local gType = string.lower(tostring(opts[2] or ""))
                local forzado = ForceGossip and ForceGossip()
                if gType ~= "gossip" and gType ~= "" and not forzado then
                    if not (_G.GossipFrame and _G.GossipFrame:IsEventRegistered("GOSSIP_SHOW")) then
                        SelectGossipOption(1)
                    end
                    return
                end
            end
            ProgramarGossip(numOpts == 0 and 0.30 or 0.25)
            return
        end

        AbrirModo("GOSSIP", RenderGossip)
    elseif evento == "GOSSIP_CLOSED" or evento == "BANKFRAME_OPENED"
        or evento == "TAXIMAP_OPENED" or evento == "MERCHANT_SHOW" or evento == "TRAINER_SHOW" then
        CerrarPorTransicion()
    elseif evento == "QUEST_GREETING" then
        CancelarGossipPendiente()
        AbrirModo("GREETING", RenderGreeting)
    elseif evento == "QUEST_DETAIL" then
        CancelarGossipPendiente()
        AbrirModo("DETAIL", RenderDetail)
    elseif evento == "QUEST_PROGRESS" then
        CancelarGossipPendiente()
        AbrirModo("PROGRESS", RenderProgress)
    elseif evento == "QUEST_COMPLETE" then
        CancelarGossipPendiente()
        AbrirModo("COMPLETE", RenderComplete)
    elseif evento == "QUEST_FINISHED" then
        CancelarGossipPendiente()
        if modoActual and modoActual ~= "GOSSIP" then
            modoActual = nil
            cerrando = true
            frame:Hide()
            cerrando = false
        end
    elseif evento == "QUEST_ITEM_UPDATE" then
        if frame:IsShown() then
            if modoActual == "PROGRESS" then RenderProgress()
            elseif modoActual == "COMPLETE" then RenderComplete() end
        end
    elseif evento == "UNIT_PORTRAIT_UPDATE" and arg1 == "npc" then
        if frame:IsShown() then
            ActualizarRetrato()
        end
    end
end)

frame:SetScript("OnShow", function()
    if CaprimedinaUIDB and CaprimedinaUIDB.dialogoPos then
        local pos = CaprimedinaUIDB.dialogoPos
        frame:ClearAllPoints()
        frame:SetPoint(pos.p or "CENTER", UIParent, pos.rp or "CENTER", pos.x or 0, pos.y or 0)
    end
    OcultarNativos()
    TraerAlFrente()
end)

frame:SetScript("OnHide", function()
    frame:SetFrameStrata("DIALOG")
    if scrollTexto and scrollTexto.DetenerInercia then scrollTexto.DetenerInercia() end
    if scrollLista and scrollLista.DetenerInercia then scrollLista.DetenerInercia() end
    if not cerrando then
        modoActual = nil
        if CloseGossip then pcall(CloseGossip) end
        if CloseQuest then pcall(CloseQuest) end
    end
end)

C.Dialogo = {
    frame = frame,
    tituloNpc = tituloNpc,
    subtituloNpc = subtituloNpc,
}
