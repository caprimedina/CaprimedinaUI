local _G = _G or getfenv(0)
local unpack = _G.unpack or _G.table.unpack
local C = _G.CapriUI

local M = C.BAG_MEDIA
local T = C.media
local CrearBorde9 = C.CrearBorde9
local ColocarBorde9 = C.ColocarBorde9
local StyleLeatherButton = C.StyleLeatherButton
local SetOutlineFont = C.SetOutlineFont

local W, H         = 880, 556
local TOP_H        = 66
local PAD          = 22
local LEFT_W       = 456
local RIGHT_W      = 364
local BODY_Y       = 78
local BODY_H       = 388
local ROW_H        = 52
local SCROLL_W     = 22
local SCROLL_BTN_H = 24
local LIST_W       = LEFT_W - (10 + 6 + SCROLL_W + 8)
local LIST_TOP     = 74
local LIST_H       = BODY_H - LIST_TOP - 8
local EDGE_PX      = 2

local ORO         = { 0.86, 0.70, 0.36 }
local ORO_CLARO   = { 1.00, 0.90, 0.65 }
local TEXTO       = { 0.94, 0.90, 0.82 }
local TEXTO_SUAVE = { 0.70, 0.64, 0.54 }
local ROJO        = { 0.95, 0.38, 0.30 }
local VERDE       = { 0.45, 0.90, 0.45 }
local BLANCO      = { 1.00, 1.00, 1.00 }

local frame, banda, panelIzq, panelDer
local portraitFrame, portraitTex, portraitFallback, tituloNpc, subtituloNpc, dineroTexto
local tabComprar, tabRecomprar, tabVender
local searchContainer, searchBox, searchPlaceholder, btnClearSearch, btnSoloUsable
local lista, listaHija, slider, sliderTrack, sliderThumb, btnSubirLista, btnBajarLista, listaVacia
local detIcono, detNombre, detSub, detBagsCount, detLinea, detDesc, detSin
local detPrecioBox, detPrecioTitulo, detPrecioValor, detTotalValor
local qtyLabel, btnMenos, qtyCampo, qtyTexto, btnMas, btnMax, btnAccionDer
local btnRepararTodo, txtRepararCosto, btnRepararUno, btnRepararGuild, btnVenderBasura

local filas = {}
local tabActiva = "COMPRAR"
local seleccion = nil
local cantidad = 1
local textoBusqueda = ""
local soloUsables = false
local resetScroll = false
local cerrando = false
local habilitado = true
local pendienteActualizar = false
local timerActualizar = 0

local Actualizar, ConstruirLista, ActualizarDetalle, ActualizarBotonesInferiores

local scanTip = CreateFrame("GameTooltip", "CapriVendedorScanTooltip", nil, "GameTooltipTemplate")
scanTip:SetOwner(UIParent, "ANCHOR_NONE")

local function ColorHex(r, g, b)
    r = math.floor((r or 1) * 255 + 0.5)
    g = math.floor((g or 1) * 255 + 0.5)
    b = math.floor((b or 1) * 255 + 0.5)
    return string.format("|cff%02x%02x%02x", r, g, b)
end

local function ExtraerTooltipObjeto(item)
    if not item or not scanTip then return {} end

    scanTip:SetOwner(UIParent, "ANCHOR_NONE")
    scanTip:ClearLines()

    local cargado = false
    if item.modo == "COMPRAR" and scanTip.SetMerchantItem then
        cargado = pcall(scanTip.SetMerchantItem, scanTip, item.index)
    elseif item.modo == "RECOMPRAR" and scanTip.SetBuybackItem then
        cargado = pcall(scanTip.SetBuybackItem, scanTip, item.index)
    elseif item.modo == "VENDER" and scanTip.SetBagItem then
        cargado = pcall(scanTip.SetBagItem, scanTip, item.bag, item.slot)
    end
    if not cargado and item.link and scanTip.SetHyperlink then
        pcall(scanTip.SetHyperlink, scanTip, item.link)
    end

    local lineas = {}
    local total = scanTip:NumLines() or 0
    for i = 2, total do
        local fs = _G["CapriVendedorScanTooltipTextLeft" .. i]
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
                    if #lineas >= 5 then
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
    if not f or f._capriVendFrente or not f.HookScript then return end
    f._capriVendFrente = true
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
        else
            self.icon:SetVertexColor(1, 1, 1)
        end

        if usable == false then
            ColorearMarco(self, 0.90, 0.28, 0.24, 1)
        elseif rarity and rarity >= 2 and GetItemQualityColor then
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

local function FormatearDinero(cobre, compacto)
    cobre = tonumber(cobre) or 0
    if cobre <= 0 then
        return compacto and "Gratis" or "0|TInterface\\MoneyFrame\\UI-CopperIcon:12:12:1:0|t"
    end
    local oro = math.floor(cobre / 10000)
    local plata = math.floor((cobre % 10000) / 100)
    local bron = cobre % 100
    local partes = {}
    if oro > 0 then
        partes[#partes + 1] = oro .. "|TInterface\\MoneyFrame\\UI-GoldIcon:12:12:1:0|t"
    end
    if plata > 0 then
        partes[#partes + 1] = plata .. "|TInterface\\MoneyFrame\\UI-SilverIcon:12:12:1:0|t"
    end
    if bron > 0 or #partes == 0 then
        partes[#partes + 1] = bron .. "|TInterface\\MoneyFrame\\UI-CopperIcon:12:12:1:0|t"
    end
    return table.concat(partes, " ")
end

local function PuedeCostear(price, extendedCost, mult)
    mult = mult or 1
    if extendedCost then
        return true
    end
    local total = (price or 0) * mult
    if total <= 0 then
        return true
    end
    local dineroActual = (GetMoney and GetMoney()) or 0
    return dineroActual >= total
end

local function TextoCostoMercader(index, price, extendedCost, mult)
    mult = mult or 1
    local partes = {}
    if price and price > 0 then
        local txtDinero = FormatearDinero(price * mult)
        if not PuedeCostear(price, false, mult) then
            txtDinero = "|cffff5544" .. txtDinero .. "|r"
        end
        partes[#partes + 1] = txtDinero
    end
    if extendedCost and GetMerchantItemCostInfo then
        local honor, arena, itemCount = GetMerchantItemCostInfo(index)
        if honor and honor > 0 then
            local faccion = (UnitFactionGroup and UnitFactionGroup("player")) or "Horde"
            local texHonor = (faccion == "Alliance")
                and "Interface\\TargetingFrame\\UI-PVP-Alliance"
                or "Interface\\TargetingFrame\\UI-PVP-Horde"
            partes[#partes + 1] = (honor * mult) .. "|T" .. texHonor .. ":14:14:1:0|t"
        end
        if arena and arena > 0 then
            partes[#partes + 1] = (arena * mult) .. "|TInterface\\PVPFrame\\PVP-ArenaPoints-Icon:13:13:1:0|t"
        end
        if itemCount and itemCount > 0 and GetMerchantItemCostItem then
            for c = 1, itemCount do
                local tex, val = GetMerchantItemCostItem(index, c)
                if tex and val and val > 0 then
                    partes[#partes + 1] = (val * mult) .. "|T" .. tex .. ":13:13:1:0|t"
                end
            end
        end
    end
    if #partes == 0 then
        return "Gratis"
    end
    return table.concat(partes, "  ")
end

local function ContarBasura()
    local totalObjetos = 0
    local totalCobre = 0
    local numSlotsFn = GetContainerNumSlots
    local infoFn = GetContainerItemInfo
    local linkFn = GetContainerItemLink
    if not numSlotsFn or not infoFn then return 0, 0 end

    for bag = 0, 4 do
        local slots = numSlotsFn(bag) or 0
        for slot = 1, slots do
            local _, count, locked, quality, _, _, link = infoFn(bag, slot)
            if not link and linkFn then
                link = linkFn(bag, slot)
            end
            if link and not locked then
                local rarity = quality
                local sellPrice = 0
                if GetItemInfo then
                    local _, _, r, _, _, _, _, _, _, _, sp = GetItemInfo(link)
                    if r ~= nil then rarity = r end
                    sellPrice = sp or 0
                end
                if rarity == 0 and sellPrice > 0 then
                    local c = count or 1
                    totalObjetos = totalObjetos + 1
                    totalCobre = totalCobre + (sellPrice * c)
                end
            end
        end
    end
    return totalObjetos, totalCobre
end

local function VenderTodaLaBasura()
    if not GetContainerNumSlots or not GetContainerItemInfo or not UseContainerItem then return end
    local vendidos = 0
    local ganancia = 0

    for bag = 0, 4 do
        local slots = GetContainerNumSlots(bag) or 0
        for slot = 1, slots do
            local _, count, locked, quality, _, _, link = GetContainerItemInfo(bag, slot)
            if not link and GetContainerItemLink then
                link = GetContainerItemLink(bag, slot)
            end
            if link and not locked then
                local rarity = quality
                local sellPrice = 0
                if GetItemInfo then
                    local _, _, r, _, _, _, _, _, _, _, sp = GetItemInfo(link)
                    if r ~= nil then rarity = r end
                    sellPrice = sp or 0
                end
                if rarity == 0 and sellPrice > 0 then
                    local c = count or 1
                    UseContainerItem(bag, slot)
                    vendidos = vendidos + 1
                    ganancia = ganancia + (sellPrice * c)
                end
            end
        end
    end

    if vendidos > 0 then
        if DEFAULT_CHAT_FRAME then
            DEFAULT_CHAT_FRAME:AddMessage("|cffffd200CaprimedinaUI:|r Basura vendida ("
                .. vendidos .. (vendidos == 1 and " pila): " or " pilas): ")
                .. FormatearDinero(ganancia))
        end
    else
        if DEFAULT_CHAT_FRAME then
            DEFAULT_CHAT_FRAME:AddMessage("|cffffd200CaprimedinaUI:|r No tienes objetos grises para vender.")
        end
    end
end

frame = CreateFrame("Frame", "CapriVendedorFrame", UIParent)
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

tinsert(UISpecialFrames, "CapriVendedorFrame")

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
        CaprimedinaUIDB.vendedorPos = { p = p, rp = rp, x = x, y = y }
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
portraitFallback:SetTexture("Interface\\Icons\\INV_Misc_Coin_01")
portraitFallback:SetTexCoord(0.08, 0.92, 0.08, 0.92)
portraitFallback:Hide()

local glowTop = banda:CreateTexture(nil, "BACKGROUND")
glowTop:SetTexture(T .. "glow")
glowTop:SetPoint("CENTER", portraitFrame, "CENTER", 0, 0)
glowTop:SetSize(78, 78)
glowTop:SetVertexColor(0.88, 0.70, 0.30, 0.22)

tituloNpc = Texto(banda, 22, ORO_CLARO)
tituloNpc:SetPoint("TOPLEFT", 74, -10)
tituloNpc:SetWidth(W - 390)
tituloNpc:SetJustifyH("LEFT")

subtituloNpc = Texto(banda, 11, TEXTO_SUAVE)
subtituloNpc:SetPoint("TOPLEFT", 74, -38)
subtituloNpc:SetText("Mercader")

local moneyPill = CreateFrame("Frame", nil, banda)
moneyPill:SetPoint("TOPRIGHT", -56, -15)
moneyPill:SetSize(230, 32)
AplicarMarco(moneyPill, 0.54, 0.48, 0.34, 1, 0.06, 0.06, 0.06, 1)

local moneyLbl = Texto(moneyPill, 11, ORO)
moneyLbl:SetPoint("LEFT", 10, 0)
moneyLbl:SetText("Oro")

dineroTexto = Texto(moneyPill, 12, BLANCO)
dineroTexto:SetPoint("RIGHT", -10, 0)
dineroTexto:SetJustifyH("RIGHT")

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

local function CrearTab(texto, x, ancho, idTab)
    local b = Boton(panelIzq, texto, ancho, 26, false)
    b:SetPoint("TOPLEFT", x, -8)
    SetOutlineFont(b.text, 11)
    b:SetScript("OnClick", function()
        TraerAlFrente()
        tabActiva = idTab
        seleccion = nil
        cantidad = 1
        resetScroll = true
        Actualizar()
    end)
    return b
end

tabComprar = CrearTab("Comprar", 10, 138, "COMPRAR")
tabRecomprar = CrearTab("Recomprar", 154, 152, "RECOMPRAR")
tabVender = CrearTab("Vender", 312, 134, "VENDER")

searchContainer = CreateFrame("Frame", nil, panelIzq)
searchContainer:SetPoint("TOPLEFT", 10, -40)
searchContainer:SetSize(336, 26)
AplicarMarco(searchContainer, 0.52, 0.40, 0.22, 0.96, 0.018, 0.014, 0.01, 0.96)
searchContainer:EnableMouse(true)
ConectarFrente(searchContainer)

local searchIcon = searchContainer:CreateTexture(nil, "ARTWORK")
searchIcon:SetTexture("Interface\\Common\\UI-Searchbox-Icon")
searchIcon:SetSize(14, 14)
searchIcon:SetPoint("LEFT", 7, -1)
searchIcon:SetVertexColor(0.85, 0.78, 0.62, 0.85)

searchPlaceholder = Texto(searchContainer, 11, TEXTO_SUAVE)
searchPlaceholder:SetPoint("LEFT", 26, 0)
searchPlaceholder:SetText("Buscar objeto...")

searchBox = CreateFrame("EditBox", "CapriVendedorSearchBox", searchContainer)
searchBox:SetPoint("LEFT", 26, 0)
searchBox:SetPoint("RIGHT", -24, 0)
searchBox:SetHeight(24)
searchBox:SetAutoFocus(false)
SetOutlineFont(searchBox, 11)
searchBox:SetTextColor(unpack(TEXTO))
searchBox:SetMaxLetters(50)

btnClearSearch = CreateFrame("Button", nil, searchContainer)
btnClearSearch:SetSize(18, 18)
btnClearSearch:SetPoint("RIGHT", -4, 0)
local clearTxt = Texto(btnClearSearch, 11, TEXTO_SUAVE)
clearTxt:SetPoint("CENTER", 0, 0)
clearTxt:SetText("x")
btnClearSearch:Hide()
btnClearSearch:SetScript("OnClick", function()
    searchBox:SetText("")
    searchBox:ClearFocus()
end)

searchContainer:SetScript("OnMouseDown", function()
    TraerAlFrente()
    searchBox:SetFocus()
end)
searchBox:SetScript("OnMouseDown", function() TraerAlFrente() end)
searchBox:SetScript("OnEditFocusGained", function()
    TraerAlFrente()
    ColorearMarco(searchContainer, 0.95, 0.78, 0.42, 1)
end)
searchBox:SetScript("OnEditFocusLost", function()
    ColorearMarco(searchContainer, 0.52, 0.40, 0.22, 0.96)
end)
searchBox:SetScript("OnEscapePressed", function(self) self:ClearFocus() end)
searchBox:SetScript("OnEnterPressed", function(self) self:ClearFocus() end)
searchBox:SetScript("OnTextChanged", function(self)
    local txt = self:GetText() or ""
    textoBusqueda = string.lower(txt)
    if txt ~= "" then
        searchPlaceholder:Hide()
        btnClearSearch:Show()
    else
        searchPlaceholder:Show()
        btnClearSearch:Hide()
    end
    resetScroll = true
    Actualizar()
end)

btnSoloUsable = Boton(panelIzq, "Usables", 94, 26, false)
btnSoloUsable:SetPoint("TOPLEFT", 352, -40)
SetOutlineFont(btnSoloUsable.text, 11)
btnSoloUsable:SetScript("OnClick", function()
    TraerAlFrente()
    soloUsables = not soloUsables
    resetScroll = true
    Actualizar()
end)

lista = CreateFrame("ScrollFrame", nil, panelIzq)
lista:SetPoint("TOPLEFT", 10, -LIST_TOP)
lista:SetSize(LIST_W, LIST_H)
lista:EnableMouse(true)
lista:EnableMouseWheel(true)
ConectarFrente(lista)

listaHija = CreateFrame("Frame", nil, lista)
listaHija:SetWidth(LIST_W)
listaHija:SetHeight(1)
lista:SetScrollChild(listaHija)
ConectarFrente(listaHija)

listaVacia = Texto(panelIzq, 13, TEXTO_SUAVE)
listaVacia:SetPoint("CENTER", lista, "CENTER", 0, 0)
listaVacia:SetText("No hay objetos disponibles.")
listaVacia:Hide()

local DRAG_THRESHOLD = 8
local touchActivo = false
local touchArrastrando = false
local touchIgnorarClick = false
local touchStartY = 0
local touchLastY = 0
local touchVelocidad = 0

local function ObtenerMaxScroll()
    if not slider then return 0 end
    local _, maxVal = slider:GetMinMaxValues()
    return maxVal or 0
end

local function DetenerInercia()
    touchVelocidad = 0
end

local function ResetearEstadoTouch()
    touchActivo = false
    touchArrastrando = false
    touchIgnorarClick = false
    touchVelocidad = 0
end

local function CursorYLocal()
    local _, cy = GetCursorPosition()
    local escala = (lista and lista:GetEffectiveScale()) or 1
    if escala <= 0 then escala = 1 end
    return cy / escala
end

local function ActualizarEstadoBotonesScroll(valor)
    if not slider or not slider:IsShown() then return end
    local maxScroll = ObtenerMaxScroll()
    valor = valor or slider:GetValue() or 0
    if btnSubirLista then
        if valor > 0.5 then
            btnSubirLista:SetAlpha(1)
            ColorearMarco(btnSubirLista, 0.88, 0.70, 0.34, 0.98)
        else
            btnSubirLista:SetAlpha(0.45)
            ColorearMarco(btnSubirLista, 0.52, 0.40, 0.20, 0.85)
        end
    end
    if btnBajarLista then
        if valor < (maxScroll - 0.5) then
            btnBajarLista:SetAlpha(1)
            ColorearMarco(btnBajarLista, 0.88, 0.70, 0.34, 0.98)
        else
            btnBajarLista:SetAlpha(0.45)
            ColorearMarco(btnBajarLista, 0.52, 0.40, 0.20, 0.85)
        end
    end
end

local function IniciarTouchScroll()
    DetenerInercia()
    if ObtenerMaxScroll() <= 0 then
        touchActivo = false
        touchArrastrando = false
        touchIgnorarClick = false
        return
    end
    local cy = CursorYLocal()
    touchActivo = true
    touchArrastrando = false
    touchIgnorarClick = false
    touchStartY = cy
    touchLastY = cy
end

local function FinalizarTouchScroll()
    if not touchActivo then return end
    touchActivo = false
    if touchArrastrando then
        touchArrastrando = false
        touchIgnorarClick = true
        if math.abs(touchVelocidad) < 40 then
            touchVelocidad = 0
        elseif touchVelocidad > 2400 then
            touchVelocidad = 2400
        elseif touchVelocidad < -2400 then
            touchVelocidad = -2400
        end
    else
        touchVelocidad = 0
    end
end

local function CrearFlechaLista(arriba)
    local b = CreateFrame("Button", nil, panelIzq)
    b:SetSize(SCROLL_W, SCROLL_BTN_H)
    b:RegisterForClicks("AnyUp")
    if arriba then
        b:SetPoint("TOPLEFT", lista, "TOPRIGHT", 6, 0)
    else
        b:SetPoint("BOTTOMLEFT", lista, "BOTTOMRIGHT", 6, 0)
    end

    AplicarMarco(b, 0.78, 0.64, 0.30, 1, 0.16, 0.16, 0.17, 1)

    local brillo = b:CreateTexture(nil, "BORDER")
    brillo:SetTexture("Interface\\Buttons\\WHITE8X8")
    brillo:SetPoint("TOPLEFT", EDGE_PX, -EDGE_PX)
    brillo:SetPoint("TOPRIGHT", -EDGE_PX, -EDGE_PX)
    brillo:SetHeight(6)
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
        self:SetBackdropColor(0.24, 0.23, 0.21, 1)
        icono:SetPoint("CENTER", 0, -1)
    end)
    b:SetScript("OnMouseUp", function(self)
        self:SetBackdropColor(0.16, 0.16, 0.17, 1)
        icono:SetPoint("CENTER", 0, 0)
        local c = self._marcoColor
        if c and self.SetBackdropBorderColor then
            self:SetBackdropBorderColor(unpack(c))
        end
    end)
    b:SetScript("OnClick", function()
        TraerAlFrente()
        DetenerInercia()
        local delta = LIST_H * 0.75
        if arriba then
            slider:SetValue(math.max(0, (slider:GetValue() or 0) - delta))
        else
            slider:SetValue((slider:GetValue() or 0) + delta)
        end
    end)

    ConectarFrente(b)
    b:Hide()
    return b
end

btnSubirLista = CrearFlechaLista(true)
btnBajarLista = CrearFlechaLista(false)

slider = CreateFrame("Slider", nil, panelIzq)
slider:SetOrientation("VERTICAL")
slider:SetPoint("TOP", btnSubirLista, "BOTTOM", 0, -3)
slider:SetPoint("BOTTOM", btnBajarLista, "TOP", 0, 3)
slider:SetWidth(SCROLL_W)
slider:SetMinMaxValues(0, 0)
slider:SetValueStep(1)
slider:EnableMouse(true)
AplicarMarco(slider, 0.42, 0.41, 0.40, 1, 0.05, 0.05, 0.05, 1)

sliderThumb = slider:CreateTexture(nil, "OVERLAY")
sliderThumb:SetTexture("Interface\\Buttons\\WHITE8X8")
sliderThumb:SetVertexColor(0.80, 0.62, 0.28, 0.96)
sliderThumb:SetSize(SCROLL_W - EDGE_PX * 2, 38)
slider:SetThumbTexture(sliderThumb)

slider:SetScript("OnMouseDown", function()
    TraerAlFrente()
    DetenerInercia()
    sliderThumb:SetVertexColor(1.0, 0.82, 0.42, 1)
end)
slider:SetScript("OnMouseUp", function()
    sliderThumb:SetVertexColor(0.80, 0.62, 0.28, 0.96)
end)
slider:SetScript("OnEnter", function()
    sliderThumb:SetVertexColor(0.95, 0.76, 0.36, 1)
end)
slider:SetScript("OnLeave", function()
    if not IsMouseButtonDown("LeftButton") then
        sliderThumb:SetVertexColor(0.80, 0.62, 0.28, 0.96)
    end
end)
slider:SetScript("OnValueChanged", function(_, valor)
    lista:SetVerticalScroll(valor)
    ActualizarEstadoBotonesScroll(valor)
end)

lista:SetScript("OnMouseWheel", function(_, delta)
    if not slider:IsShown() then return end
    DetenerInercia()
    slider:SetValue((slider:GetValue() or 0) - delta * ROW_H * 1.5)
end)

lista:SetScript("OnMouseDown", function(_, btn)
    TraerAlFrente()
    if btn == "LeftButton" then
        IniciarTouchScroll()
    end
end)

lista:SetScript("OnMouseUp", function(_, btn)
    if btn == "LeftButton" then
        FinalizarTouchScroll()
    end
end)

lista:SetScript("OnUpdate", function(_, elapsed)
    elapsed = elapsed or 0
    if elapsed <= 0 then return end
    if elapsed > 0.05 then elapsed = 0.05 end

    local maxScroll = ObtenerMaxScroll()
    if maxScroll <= 0 then
        touchActivo = false
        touchArrastrando = false
        touchVelocidad = 0
        return
    end

    if touchActivo then
        if not IsMouseButtonDown("LeftButton") then
            FinalizarTouchScroll()
            return
        end

        local cy = CursorYLocal()
        if not touchArrastrando then
            if math.abs(cy - touchStartY) >= DRAG_THRESHOLD then
                touchArrastrando = true
                touchIgnorarClick = true
                touchLastY = cy
                if GameTooltip then GameTooltip:Hide() end
            end
        end

        if touchArrastrando then
            local dy = cy - touchLastY
            touchLastY = cy
            if dy ~= 0 then
                local actual = slider:GetValue() or 0
                local nuevo = math.max(0, math.min(maxScroll, actual + dy))
                slider:SetValue(nuevo)
                local velInst = dy / elapsed
                touchVelocidad = touchVelocidad * 0.45 + velInst * 0.55
            else
                touchVelocidad = touchVelocidad * 0.65
            end
        end
    elseif math.abs(touchVelocidad) > 5 then
        local actual = slider:GetValue() or 0
        local nuevo = actual + touchVelocidad * elapsed
        if nuevo <= 0 then
            slider:SetValue(0)
            touchVelocidad = 0
        elseif nuevo >= maxScroll then
            slider:SetValue(maxScroll)
            touchVelocidad = 0
        else
            slider:SetValue(nuevo)
            local decaimiento = math.exp and math.exp(-6.5 * elapsed) or math.max(0, 1 - 6.5 * elapsed)
            touchVelocidad = touchVelocidad * decaimiento
        end
    else
        touchVelocidad = 0
    end
end)

local function ObtenerPasoCompra(item)
    return math.max(1, (item and item.quantity) or 1)
end

local function ObtenerMaxUnidadesCompra(item)
    local step = ObtenerPasoCompra(item)
    local maxLotes = math.max(1, (item and item.maxStack) or 1)
    if item and item.itemStackCount and item.itemStackCount > step then
        maxLotes = math.max(maxLotes, math.floor(item.itemStackCount / step))
    end
    if item and item.numAvailable and item.numAvailable > 0 then
        maxLotes = math.min(maxLotes, item.numAvailable)
    end
    return math.max(step, maxLotes * step)
end

local function EjecutarAccionItem(item)
    if not item then return end
    if item.modo == "COMPRAR" then
        local step = ObtenerPasoCompra(item)
        local maxStk = ObtenerMaxUnidadesCompra(item)
        local cant = math.max(step, math.min(cantidad, maxStk))
        local lotesTotales = math.max(1, math.floor((cant + step - 1) / step))
        local maxLotesPorCompra = math.max(1, (item and item.maxStack) or 1)
        local lotesRestantes = lotesTotales
        while lotesRestantes > 0 do
            local lotesComprar = math.min(lotesRestantes, maxLotesPorCompra)
            BuyMerchantItem(item.index, lotesComprar)
            lotesRestantes = lotesRestantes - lotesComprar
        end
    elseif item.modo == "RECOMPRAR" and BuybackItem then
        BuybackItem(item.index)
    elseif item.modo == "VENDER" and UseContainerItem then
        UseContainerItem(item.bag, item.slot)
    end
end

local function CrearFila()
    local fila = CreateFrame("Button", nil, listaHija)
    fila:SetSize(LIST_W, ROW_H - 2)
    fila:RegisterForClicks("AnyUp")
    ConectarFrente(fila)

    AplicarMarco(fila, 0.38, 0.29, 0.16, 0.85, 0.07, 0.055, 0.04, 0.94)

    fila.icono = Icono(fila, 36)
    fila.icono:SetPoint("LEFT", 7, 0)

    fila.cantIcono = Texto(fila.icono, 11, BLANCO)
    fila.cantIcono:SetPoint("BOTTOMRIGHT", -2, 1)

    fila.nombre = Texto(fila, 13, TEXTO)
    fila.nombre:SetPoint("TOPLEFT", 52, -8)
    fila.nombre:SetWidth(LIST_W - 165)
    fila.nombre:SetJustifyH("LEFT")

    fila.sub = Texto(fila, 10, TEXTO_SUAVE)
    fila.sub:SetPoint("TOPLEFT", 52, -28)
    fila.sub:SetWidth(LIST_W - 165)
    fila.sub:SetJustifyH("LEFT")

    fila.precio = Texto(fila, 12, ORO_CLARO)
    fila.precio:SetPoint("RIGHT", -10, 0)
    fila.precio:SetJustifyH("RIGHT")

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

    fila:SetScript("OnMouseDown", function(_, btn)
        TraerAlFrente()
        if btn == "LeftButton" then
            IniciarTouchScroll()
        end
    end)

    fila:SetScript("OnMouseUp", function(_, btn)
        if btn == "LeftButton" then
            FinalizarTouchScroll()
        end
    end)

    fila:SetScript("OnClick", function(self, btn)
        TraerAlFrente()
        if touchArrastrando or touchIgnorarClick then
            touchIgnorarClick = false
            return
        end
        local item = self.datos
        if not item then return end
        if IsShiftKeyDown and IsShiftKeyDown() and item.link and ChatEdit_InsertLink then
            if ChatEdit_InsertLink(item.link) then
                return
            end
        end
        if btn == "RightButton" then
            seleccion = item.id
            cantidad = ObtenerPasoCompra(item)
            EjecutarAccionItem(item)
            return
        end
        if seleccion == item.id then
            EjecutarAccionItem(item)
        else
            seleccion = item.id
            cantidad = ObtenerPasoCompra(item)
            for _, f in ipairs(filas) do
                f:Marcar(f.datos and f.datos.id == seleccion)
            end
            ActualizarDetalle()
        end
    end)

    fila:SetScript("OnEnter", function(self)
        if touchArrastrando then return end
        local item = self.datos
        if not item then return end
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        if item.modo == "COMPRAR" and GameTooltip.SetMerchantItem then
            GameTooltip:SetMerchantItem(item.index)
        elseif item.modo == "RECOMPRAR" and GameTooltip.SetBuybackItem then
            GameTooltip:SetBuybackItem(item.index)
        elseif item.modo == "VENDER" and GameTooltip.SetBagItem then
            GameTooltip:SetBagItem(item.bag, item.slot)
        elseif item.link then
            GameTooltip:SetHyperlink(item.link)
        end
        GameTooltip:Show()
    end)
    fila:SetScript("OnLeave", function()
        GameTooltip:Hide()
    end)

    return fila
end

panelDer = Panel(frame, PAD + LEFT_W + 18, BODY_Y, RIGHT_W, BODY_H)

detIcono = Icono(panelDer, 54)
detIcono:SetPoint("TOPLEFT", 14, -14)

detNombre = Texto(panelDer, 17, ORO_CLARO)
detNombre:SetPoint("TOPLEFT", 80, -14)
detNombre:SetWidth(RIGHT_W - 94)
detNombre:SetJustifyH("LEFT")

detSub = Texto(panelDer, 11, TEXTO_SUAVE)
detSub:SetPoint("TOPLEFT", 80, -40)
detSub:SetWidth(RIGHT_W - 94)
detSub:SetJustifyH("LEFT")

detBagsCount = Texto(panelDer, 10, VERDE)
detBagsCount:SetPoint("TOPLEFT", 80, -56)
detBagsCount:SetWidth(RIGHT_W - 94)
detBagsCount:SetJustifyH("LEFT")

detLinea = panelDer:CreateTexture(nil, "ARTWORK")
detLinea:SetTexture("Interface\\Buttons\\WHITE8X8")
detLinea:SetVertexColor(0.55, 0.42, 0.20, 0.75)
detLinea:SetPoint("TOPLEFT", 14, -76)
detLinea:SetPoint("TOPRIGHT", -14, -76)
detLinea:SetHeight(1)

detDesc = Texto(panelDer, 11, TEXTO)
detDesc:SetPoint("TOPLEFT", 16, -84)
detDesc:SetWidth(RIGHT_W - 32)
detDesc:SetJustifyH("LEFT")
detDesc:SetSpacing(3)

detSin = Texto(panelDer, 13, TEXTO_SUAVE)
detSin:SetPoint("CENTER", panelDer, "CENTER", 0, 10)
detSin:SetText("Selecciona un objeto de la lista\n(toca dos veces para comprar o vender)")
detSin:Hide()

detPrecioBox = CreateFrame("Frame", nil, panelDer)
detPrecioBox:SetPoint("BOTTOMLEFT", 14, 106)
detPrecioBox:SetSize(RIGHT_W - 28, 64)
AplicarMarco(detPrecioBox, 0.48, 0.38, 0.18, 0.92, 0.05, 0.04, 0.03, 0.94)

detPrecioTitulo = Texto(detPrecioBox, 11, TEXTO_SUAVE)
detPrecioTitulo:SetPoint("TOPLEFT", 10, -10)
detPrecioTitulo:SetText("Precio por unidad:")

detPrecioValor = Texto(detPrecioBox, 12, TEXTO)
detPrecioValor:SetPoint("TOPRIGHT", -10, -10)
detPrecioValor:SetJustifyH("RIGHT")

local detTotalTitulo = Texto(detPrecioBox, 12, ORO)
detTotalTitulo:SetPoint("BOTTOMLEFT", 10, 10)
detTotalTitulo:SetText("Total:")

detTotalValor = Texto(detPrecioBox, 14, ORO_CLARO)
detTotalValor:SetPoint("BOTTOMRIGHT", -10, 10)
detTotalValor:SetJustifyH("RIGHT")

qtyLabel = Texto(panelDer, 11, TEXTO_SUAVE)
qtyLabel:SetPoint("BOTTOMLEFT", 14, 72)
qtyLabel:SetText("Cantidad:")

btnMenos = Boton(panelDer, "-", 34, 32, false)
btnMenos:SetPoint("BOTTOMLEFT", 82, 62)
SetOutlineFont(btnMenos.text, 17)

qtyCampo = CreateFrame("Frame", nil, panelDer)
qtyCampo:SetPoint("BOTTOMLEFT", 120, 62)
qtyCampo:SetSize(56, 32)
qtyCampo:SetFrameLevel(panelDer:GetFrameLevel() + 2)
AplicarMarco(qtyCampo, 0.55, 0.42, 0.20, 0.96, 0.02, 0.015, 0.01, 0.96)
qtyTexto = Texto(qtyCampo, 14, ORO_CLARO)
qtyTexto:SetPoint("TOPLEFT", qtyCampo, "TOPLEFT", 2, 0)
qtyTexto:SetPoint("BOTTOMRIGHT", qtyCampo, "BOTTOMRIGHT", -2, 0)
qtyTexto:SetJustifyH("CENTER")
qtyTexto:SetJustifyV("MIDDLE")
qtyTexto:SetText("1")

btnMas = Boton(panelDer, "+", 34, 32, false)
btnMas:SetPoint("BOTTOMLEFT", 180, 62)
SetOutlineFont(btnMas.text, 17)

btnMax = Boton(panelDer, "Max", 54, 32, false)
btnMax:SetPoint("BOTTOMLEFT", 220, 62)
SetOutlineFont(btnMax.text, 11)

btnAccionDer = Boton(panelDer, "Comprar", RIGHT_W - 28, 38, true)
btnAccionDer:SetPoint("BOTTOMLEFT", 14, 14)

local lineaInferior = frame:CreateTexture(nil, "ARTWORK")
lineaInferior:SetTexture("Interface\\Buttons\\WHITE8X8")
lineaInferior:SetVertexColor(0.55, 0.42, 0.20, 0.65)
lineaInferior:SetPoint("TOPLEFT", PAD, -(H - 76))
lineaInferior:SetPoint("TOPRIGHT", -PAD, -(H - 76))
lineaInferior:SetHeight(1)

btnRepararTodo = Boton(frame, "Reparar todo", 230, 40, false)
btnRepararTodo:SetPoint("BOTTOMLEFT", frame, "BOTTOMLEFT", PAD, 20)
btnRepararTodo.text:ClearAllPoints()
btnRepararTodo.text:SetPoint("TOP", 0, -6)
SetOutlineFont(btnRepararTodo.text, 12)

txtRepararCosto = Texto(btnRepararTodo, 11, ORO_CLARO)
txtRepararCosto:SetPoint("BOTTOM", 0, 5)
txtRepararCosto:SetText("Sin daños")

btnRepararTodo:SetScript("OnClick", function()
    TraerAlFrente()
    if RepairAllItems then
        RepairAllItems()
    end
end)

btnRepararUno = Boton(frame, "Rep. 1 pieza", 132, 40, false)
btnRepararUno:SetPoint("LEFT", btnRepararTodo, "RIGHT", 10, 0)
SetOutlineFont(btnRepararUno.text, 12)
btnRepararUno:SetScript("OnClick", function()
    TraerAlFrente()
    if InRepairMode and InRepairMode() then
        if HideRepairCursor then HideRepairCursor() end
    else
        if ShowRepairCursor then ShowRepairCursor() end
    end
end)

btnRepararGuild = Boton(frame, "Hermandad", 122, 40, false)
btnRepararGuild:SetPoint("LEFT", btnRepararUno, "RIGHT", 10, 0)
SetOutlineFont(btnRepararGuild.text, 12)
btnRepararGuild:SetScript("OnClick", function()
    TraerAlFrente()
    if RepairAllItems then
        RepairAllItems(1)
    end
end)

btnVenderBasura = Boton(frame, "Vender basura", 230, 40, true)
btnVenderBasura:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", -PAD, 20)
btnVenderBasura:SetScript("OnClick", function()
    TraerAlFrente()
    VenderTodaLaBasura()
end)
btnVenderBasura:SetScript("OnEnter", function(self)
    local cant, cobre = ContarBasura()
    GameTooltip:SetOwner(self, "ANCHOR_TOPLEFT")
    GameTooltip:SetText("Vender toda la basura", 1, 0.82, 0.3)
    if cant > 0 then
        GameTooltip:AddLine("Vende automáticamente los objetos grises de tus bolsas (" .. cant .. " pilas).", 0.9, 0.85, 0.75, true)
        GameTooltip:AddLine("Valor estimado: " .. FormatearDinero(cobre), 0.45, 0.90, 0.45)
    else
        GameTooltip:AddLine("No tienes objetos grises en las bolsas.", 0.70, 0.64, 0.54, true)
    end
    GameTooltip:Show()
end)
btnVenderBasura:SetScript("OnLeave", function()
    GameTooltip:Hide()
end)

local itemsActuales = {}

local function ObtenerItems()
    local listaItems = {}

    if tabActiva == "COMPRAR" then
        local total = (GetMerchantNumItems and GetMerchantNumItems()) or 0
        for i = 1, total do
            local name, tex, price, quantity, numAvailable, isUsable, extendedCost = GetMerchantItemInfo(i)
            local link = GetMerchantItemLink and GetMerchantItemLink(i)
            local rarity, itemType, itemSubType, itemEquipLoc, itemLevel, itemStackCount = 1, nil, nil, nil, nil, nil
            if link and GetItemInfo then
                local _, _, r, ilvl, _, itype, isub, istack, equip = GetItemInfo(link)
                if r ~= nil then rarity = r end
                itemLevel = ilvl
                itemType = itype
                itemSubType = isub
                itemStackCount = istack
                itemEquipLoc = equip
            end
            local maxStack = (GetMerchantItemMaxStack and GetMerchantItemMaxStack(i)) or 1
            local nombreReal = name or "Objeto"
            local pasaBusq = (textoBusqueda == "") or string.find(string.lower(nombreReal), textoBusqueda, 1, true)
            local pasaUsable = (not soloUsables) or (isUsable ~= false)

            if pasaBusq and pasaUsable then
                listaItems[#listaItems + 1] = {
                    id = "C_" .. i,
                    modo = "COMPRAR",
                    index = i,
                    nombre = nombreReal,
                    textura = tex,
                    price = price or 0,
                    quantity = quantity or 1,
                    numAvailable = numAvailable or -1,
                    isUsable = (isUsable ~= false),
                    extendedCost = extendedCost,
                    link = link,
                    rarity = rarity,
                    maxStack = maxStack,
                    itemStackCount = itemStackCount,
                    itemType = itemType,
                    itemSubType = itemSubType,
                    itemEquipLoc = itemEquipLoc,
                    itemLevel = itemLevel,
                }
            end
        end

    elseif tabActiva == "RECOMPRAR" then
        local total = (GetNumBuybackItems and GetNumBuybackItems()) or 0
        for i = 1, total do
            local name, tex, price, quantity, numAvailable, isUsable = GetBuybackItemInfo(i)
            local link = GetBuybackItemLink and GetBuybackItemLink(i)
            local rarity, itemType, itemSubType, itemLevel = 1, nil, nil, nil
            if link and GetItemInfo then
                local _, _, r, ilvl, _, itype, isub = GetItemInfo(link)
                if r ~= nil then rarity = r end
                itemLevel = ilvl
                itemType = itype
                itemSubType = isub
            end
            local nombreReal = name or "Objeto"
            local pasaBusq = (textoBusqueda == "") or string.find(string.lower(nombreReal), textoBusqueda, 1, true)
            if pasaBusq then
                listaItems[#listaItems + 1] = {
                    id = "R_" .. i,
                    modo = "RECOMPRAR",
                    index = i,
                    nombre = nombreReal,
                    textura = tex,
                    price = price or 0,
                    quantity = quantity or 1,
                    numAvailable = numAvailable or 1,
                    isUsable = (isUsable ~= false),
                    link = link,
                    rarity = rarity,
                    maxStack = 1,
                    itemType = itemType,
                    itemSubType = itemSubType,
                    itemLevel = itemLevel,
                }
            end
        end

    elseif tabActiva == "VENDER" then
        if GetContainerNumSlots and GetContainerItemInfo then
            for bag = 0, 4 do
                local slots = GetContainerNumSlots(bag) or 0
                for slot = 1, slots do
                    local tex, count, locked, quality, _, _, link = GetContainerItemInfo(bag, slot)
                    if not link and GetContainerItemLink then
                        link = GetContainerItemLink(bag, slot)
                    end
                    if link then
                        local nombreReal, _, r, ilvl, _, itype, isub, _, _, texInfo, sellPrice = GetItemInfo(link)
                        local fallbackQuality = (quality and quality >= 0) and quality or 1
                        local rarity = (r ~= nil) and r or fallbackQuality
                        local precio = sellPrice or 0
                        nombreReal = nombreReal or "Objeto"
                        local pasaBusq = (textoBusqueda == "") or string.find(string.lower(nombreReal), textoBusqueda, 1, true)
                        if precio > 0 and pasaBusq then
                            listaItems[#listaItems + 1] = {
                                id = "V_" .. bag .. "_" .. slot,
                                modo = "VENDER",
                                bag = bag,
                                slot = slot,
                                nombre = nombreReal,
                                textura = tex or texInfo,
                                price = precio,
                                quantity = count or 1,
                                locked = locked,
                                isUsable = true,
                                link = link,
                                rarity = rarity,
                                maxStack = 1,
                                itemType = itype,
                                itemSubType = isub,
                                itemLevel = ilvl,
                            }
                        end
                    end
                end
            end

            table.sort(listaItems, function(a, b)
                if a.rarity ~= b.rarity then
                    return a.rarity < b.rarity
                end
                local valA = (a.price or 0) * (a.quantity or 1)
                local valB = (b.price or 0) * (b.quantity or 1)
                if valA ~= valB then
                    return valA > valB
                end
                return a.nombre < b.nombre
            end)
        end
    end

    return listaItems
end

local function ObtenerItemSeleccionado()
    for _, item in ipairs(itemsActuales) do
        if item.id == seleccion then
            return item
        end
    end
    return nil
end

function ConstruirLista()
    itemsActuales = ObtenerItems()

    local existeSel = false
    for _, item in ipairs(itemsActuales) do
        if item.id == seleccion then
            existeSel = true
            break
        end
    end
    if not existeSel then
        seleccion = itemsActuales[1] and itemsActuales[1].id or nil
        cantidad = itemsActuales[1] and ObtenerPasoCompra(itemsActuales[1]) or 1
    end

    local y = 0
    for i, item in ipairs(itemsActuales) do
        local fila = filas[i] or CrearFila()
        filas[i] = fila
        fila.datos = item
        fila:ClearAllPoints()
        fila:SetPoint("TOPLEFT", 0, -y)

        fila.icono.icon:SetTexture(item.textura or "Interface\\Icons\\INV_Misc_QuestionMark")
        fila.icono:SetCalidad(item.rarity, item.isUsable)
        fila.cantIcono:SetText((item.quantity and item.quantity > 1) and ("x" .. item.quantity) or "")

        fila.nombre:SetText(item.nombre)
        if not item.isUsable then
            fila.nombre:SetTextColor(unpack(ROJO))
        elseif item.rarity == 0 then
            fila.nombre:SetTextColor(0.62, 0.62, 0.62)
        elseif item.rarity and item.rarity >= 2 and GetItemQualityColor then
            local r, g, b = GetItemQualityColor(item.rarity)
            fila.nombre:SetTextColor(r, g, b)
        else
            fila.nombre:SetTextColor(unpack(TEXTO))
        end

        local partesSub = {}
        if item.itemSubType and item.itemSubType ~= "" then
            partesSub[#partesSub + 1] = item.itemSubType
        elseif item.itemType and item.itemType ~= "" then
            partesSub[#partesSub + 1] = item.itemType
        end
        if item.modo == "COMPRAR" and item.numAvailable and item.numAvailable >= 0 then
            partesSub[#partesSub + 1] = "Stock: " .. item.numAvailable
        elseif item.modo == "VENDER" then
            partesSub[#partesSub + 1] = "Bolsa " .. (item.bag + 1)
        end
        fila.sub:SetText(table.concat(partesSub, " · "))

        if item.modo == "COMPRAR" then
            fila.precio:SetText(TextoCostoMercader(item.index, item.price, item.extendedCost, 1))
        elseif item.modo == "VENDER" then
            fila.precio:SetText(FormatearDinero((item.price or 0) * (item.quantity or 1)))
        else
            fila.precio:SetText(FormatearDinero(item.price or 0))
        end

        fila:Marcar(item.id == seleccion)
        fila:Show()
        y = y + ROW_H
    end

    for i = #itemsActuales + 1, #filas do
        filas[i].datos = nil
        filas[i]:Hide()
    end

    if #itemsActuales == 0 then
        if tabActiva == "RECOMPRAR" then
            listaVacia:SetText("No hay objetos para recomprar.")
        elseif tabActiva == "VENDER" then
            listaVacia:SetText("No tienes objetos vendibles en las bolsas.")
        else
            listaVacia:SetText("No hay objetos que coincidan.")
        end
        listaVacia:Show()
    else
        listaVacia:Hide()
    end

    listaHija:SetHeight(math.max(1, y))
    local maxScroll = math.max(0, y - LIST_H)
    slider:SetMinMaxValues(0, maxScroll)
    if maxScroll > 0 then
        local altoPista = math.max(40, LIST_H - (SCROLL_BTN_H * 2) - 6)
        local ratio = math.min(1, LIST_H / math.max(1, y))
        local altoThumb = math.max(32, math.floor(altoPista * ratio))
        sliderThumb:SetSize(SCROLL_W - EDGE_PX * 2, altoThumb)
        slider:Show()
        btnSubirLista:Show()
        btnBajarLista:Show()
    else
        ResetearEstadoTouch()
        slider:Hide()
        btnSubirLista:Hide()
        btnBajarLista:Hide()
    end

    if resetScroll then
        ResetearEstadoTouch()
        slider:SetValue(0)
        lista:SetVerticalScroll(0)
        resetScroll = false
    elseif (slider:GetValue() or 0) > maxScroll then
        DetenerInercia()
        slider:SetValue(maxScroll)
    end

    ActualizarEstadoBotonesScroll(slider:GetValue() or 0)
end

function ActualizarDetalle()
    local item = ObtenerItemSeleccionado()

    detIcono:Hide()
    detNombre:Hide()
    detSub:Hide()
    detBagsCount:Hide()
    detLinea:Hide()
    detDesc:Hide()
    detPrecioBox:Hide()
    qtyLabel:Hide()
    btnMenos:Hide()
    qtyCampo:Hide()
    btnMas:Hide()
    btnMax:Hide()
    btnAccionDer:Hide()
    detSin:Hide()

    if not item then
        detSin:Show()
        return
    end

    detIcono:Show()
    detIcono.icon:SetTexture(item.textura or "Interface\\Icons\\INV_Misc_QuestionMark")
    detIcono:SetCalidad(item.rarity, item.isUsable)

    detNombre:Show()
    detNombre:SetText(item.nombre)
    if not item.isUsable then
        detNombre:SetTextColor(unpack(ROJO))
    elseif item.rarity == 0 then
        detNombre:SetTextColor(0.65, 0.65, 0.65)
    elseif item.rarity and item.rarity >= 2 and GetItemQualityColor then
        local r, g, b = GetItemQualityColor(item.rarity)
        detNombre:SetTextColor(r, g, b)
    else
        detNombre:SetTextColor(unpack(ORO_CLARO))
    end

    detSub:Show()
    local subPartes = {}
    if item.itemType and item.itemType ~= "" then subPartes[#subPartes + 1] = item.itemType end
    if item.itemSubType and item.itemSubType ~= "" and item.itemSubType ~= item.itemType then
        subPartes[#subPartes + 1] = item.itemSubType
    end
    if item.itemLevel and item.itemLevel > 1 then
        subPartes[#subPartes + 1] = "Nivel " .. item.itemLevel
    end
    detSub:SetText(table.concat(subPartes, " · "))

    if item.link and GetItemCount then
        local enBolsas = GetItemCount(item.link, true) or 0
        if enBolsas > 0 then
            detBagsCount:SetText("En tus bolsas/banco: " .. enBolsas)
            detBagsCount:Show()
        end
    end

    detLinea:Show()

    local infoLineas = ExtraerTooltipObjeto(item)
    if item.quantity and item.quantity > 1 then
        if item.modo == "COMPRAR" then
            infoLineas[#infoLineas + 1] = "|cffb5a68eSe vende en lotes de " .. item.quantity .. " unidades.|r"
        elseif item.modo == "VENDER" then
            infoLineas[#infoLineas + 1] = "|cffb5a68ePila completa de " .. item.quantity .. " unidades.|r"
        end
    end
    if item.modo == "COMPRAR" and item.numAvailable and item.numAvailable >= 0 then
        infoLineas[#infoLineas + 1] = "|cffffd24dDisponibles en tienda: " .. item.numAvailable .. "|r"
    end
    if not item.isUsable then
        infoLineas[#infoLineas + 1] = "|cffff5544Tu personaje no cumple los requisitos para este objeto.|r"
    end
    if #infoLineas == 0 then
        if item.modo == "COMPRAR" then
            infoLineas[1] = "Toca dos veces en la lista o usa Comprar para adquirirlo."
        elseif item.modo == "VENDER" then
            infoLineas[1] = "Toca Vender objeto para venderlo al mercader."
        else
            infoLineas[1] = "Toca Recomprar para recuperar este objeto."
        end
    end
    detDesc:SetText(table.concat(infoLineas, "\n"))
    detDesc:Show()

    detPrecioBox:Show()
    btnAccionDer:Show()

    if item.modo == "COMPRAR" then
        local step = ObtenerPasoCompra(item)
        local maxPermitido = ObtenerMaxUnidadesCompra(item)
        if cantidad > maxPermitido then cantidad = maxPermitido end
        if cantidad < step then cantidad = step end

        local lotes = math.max(1, math.ceil(cantidad / step))

        detPrecioTitulo:SetText(step > 1 and ("Precio por lote (x" .. step .. "):") or "Precio por unidad:")
        detPrecioValor:SetText(TextoCostoMercader(item.index, item.price, item.extendedCost, 1))
        detTotalValor:SetText(TextoCostoMercader(item.index, item.price, item.extendedCost, lotes))

        qtyLabel:Show()
        btnMenos:Show()
        qtyCampo:Show()
        btnMas:Show()
        btnMax:Show()
        qtyTexto:SetText(tostring(cantidad))
        qtyTexto:Show()

        local agotado = (item.numAvailable == 0)
        Habilitar(btnMenos, not agotado and cantidad > step)
        Habilitar(btnMas, not agotado and cantidad < maxPermitido)
        Habilitar(btnMax, not agotado and maxPermitido > step and cantidad < maxPermitido)

        btnAccionDer:SetText(agotado and "Agotado" or "Comprar")
        Habilitar(btnAccionDer, not agotado)
    elseif item.modo == "RECOMPRAR" then
        detPrecioTitulo:SetText("Costo de recompra:")
        detPrecioValor:SetText(FormatearDinero(item.price or 0))
        detTotalValor:SetText(TextoCostoMercader(item.index, item.price, false, 1))
        btnAccionDer:SetText("Recomprar")
        Habilitar(btnAccionDer, true)
    elseif item.modo == "VENDER" then
        local totalVenta = (item.price or 0) * (item.quantity or 1)
        detPrecioTitulo:SetText("Valor unitario:")
        detPrecioValor:SetText(FormatearDinero(item.price or 0))
        detTotalValor:SetText(FormatearDinero(totalVenta))
        btnAccionDer:SetText(item.quantity and item.quantity > 1 and ("Vender pila (x" .. item.quantity .. ")") or "Vender objeto")
        Habilitar(btnAccionDer, not item.locked)
    end
end

function ActualizarBotonesInferiores()
    local puedeRepararNpc = CanMerchantRepair and CanMerchantRepair()
    if puedeRepararNpc then
        btnRepararTodo:Show()
        btnRepararUno:Show()

        local costoRep, puedeReparar = 0, false
        if GetRepairAllCost then
            costoRep, puedeReparar = GetRepairAllCost()
        end

        if puedeReparar and costoRep and costoRep > 0 then
            txtRepararCosto:SetText(FormatearDinero(costoRep))
            txtRepararCosto:SetTextColor(unpack(ORO_CLARO))
            Habilitar(btnRepararTodo, (GetMoney and GetMoney() or 0) >= costoRep)
        else
            txtRepararCosto:SetText("Equipo intacto")
            txtRepararCosto:SetTextColor(unpack(VERDE))
            Habilitar(btnRepararTodo, false)
        end

        Habilitar(btnRepararUno, true)

        if CanGuildBankRepair and CanGuildBankRepair() then
            btnRepararTodo:SetWidth(230)
            btnRepararGuild:Show()
            Habilitar(btnRepararGuild, puedeReparar and costoRep and costoRep > 0)
        else
            btnRepararGuild:Hide()
            btnRepararTodo:SetWidth(260)
        end
    else
        btnRepararTodo:Hide()
        btnRepararUno:Hide()
        btnRepararGuild:Hide()
    end

    local cantBasura = ContarBasura()
    if cantBasura > 0 then
        btnVenderBasura:SetText("Vender basura (" .. cantBasura .. ")")
        Habilitar(btnVenderBasura, true)
    else
        btnVenderBasura:SetText("Vender basura")
        Habilitar(btnVenderBasura, false)
    end
end

local function ActualizarTabsYCabecera()
    local nombre = (UnitName and UnitName("npc")) or "Mercader"
    tituloNpc:SetText(nombre)
    if CanMerchantRepair and CanMerchantRepair() then
        subtituloNpc:SetText("Mercader y reparaciones")
    else
        subtituloNpc:SetText("Mercader")
    end

    if UnitExists and UnitExists("npc") and SetPortraitTexture then
        portraitFallback:Hide()
        portraitTex:Show()
        SetPortraitTexture(portraitTex, "npc")
    else
        portraitTex:Hide()
        portraitFallback:Show()
    end

    if dineroTexto and GetMoney then
        dineroTexto:SetText(FormatearDinero(GetMoney()))
    end

    local numTienda = (GetMerchantNumItems and GetMerchantNumItems()) or 0
    local numRecomp = (GetNumBuybackItems and GetNumBuybackItems()) or 0
    tabComprar:SetText(numTienda > 0 and ("Comprar (" .. numTienda .. ")") or "Comprar")
    tabRecomprar:SetText(numRecomp > 0 and ("Recomprar (" .. numRecomp .. ")") or "Recomprar")

    local tabs = {
        { btn = tabComprar, id = "COMPRAR" },
        { btn = tabRecomprar, id = "RECOMPRAR" },
        { btn = tabVender, id = "VENDER" },
    }
    for _, t in ipairs(tabs) do
        if tabActiva == t.id then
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

    if tabActiva == "COMPRAR" then
        btnSoloUsable:Show()
        searchContainer:SetWidth(336)
        if soloUsables then
            ColorearMarco(btnSoloUsable, 0.94, 0.76, 0.36, 1)
            btnSoloUsable.defaultColor = { 0.24, 0.19, 0.10, 1 }
            btnSoloUsable:SetBackdropColor(0.24, 0.19, 0.10, 1)
            btnSoloUsable.text:SetTextColor(unpack(ORO_CLARO))
        else
            ColorearMarco(btnSoloUsable, 0.46, 0.45, 0.44, 1)
            btnSoloUsable.defaultColor = { 0.15, 0.15, 0.16, 1 }
            btnSoloUsable:SetBackdropColor(0.15, 0.15, 0.16, 1)
            btnSoloUsable.text:SetTextColor(unpack(TEXTO))
        end
    else
        btnSoloUsable:Hide()
        searchContainer:SetWidth(436)
    end
end

function Actualizar()
    if not frame:IsShown() then return end
    ActualizarTabsYCabecera()
    ConstruirLista()
    ActualizarDetalle()
    ActualizarBotonesInferiores()
end

btnMenos:SetScript("OnClick", function()
    TraerAlFrente()
    local item = ObtenerItemSeleccionado()
    if not item then return end
    local step = ObtenerPasoCompra(item)
    if cantidad > step then
        cantidad = math.max(step, cantidad - step)
        ActualizarDetalle()
    end
end)

btnMas:SetScript("OnClick", function()
    TraerAlFrente()
    local item = ObtenerItemSeleccionado()
    if not item then return end
    local step = ObtenerPasoCompra(item)
    local maxPermitido = ObtenerMaxUnidadesCompra(item)
    if cantidad < maxPermitido then
        cantidad = math.min(maxPermitido, cantidad + step)
        ActualizarDetalle()
    end
end)

btnMax:SetScript("OnClick", function()
    TraerAlFrente()
    local item = ObtenerItemSeleccionado()
    if not item then return end
    cantidad = ObtenerMaxUnidadesCompra(item)
    ActualizarDetalle()
end)

btnAccionDer:SetScript("OnClick", function()
    TraerAlFrente()
    local item = ObtenerItemSeleccionado()
    if item then
        EjecutarAccionItem(item)
    end
end)

local blizzard = _G.MerchantFrame

local function OcultarBlizzard()
    if not habilitado or not blizzard then return end
    blizzard.capriOculto = true
    blizzard:SetAlpha(0)
    blizzard:EnableMouse(false)
    blizzard:ClearAllPoints()
    blizzard:SetPoint("TOPLEFT", UIParent, "TOPLEFT", -9999, 9999)

    if not blizzard.capriEnganchado then
        blizzard.capriEnganchado = true
        local oldShow = blizzard.Show
        blizzard.Show = function(self)
            oldShow(self)
            if self.capriOculto then
                self:SetAlpha(0)
                self:EnableMouse(false)
                self:ClearAllPoints()
                self:SetPoint("TOPLEFT", UIParent, "TOPLEFT", -9999, 9999)
            end
        end
        local oldSetPoint = blizzard.SetPoint
        blizzard.SetPoint = function(self, ...)
            if self.capriOculto then
                return oldSetPoint(self, "TOPLEFT", UIParent, "TOPLEFT", -9999, 9999)
            end
            return oldSetPoint(self, ...)
        end
    end
end

local function RestaurarBlizzard()
    if not blizzard then blizzard = _G.MerchantFrame end
    if not blizzard then return end
    blizzard.capriOculto = false
    blizzard:SetAlpha(1)
    blizzard:EnableMouse(true)
    blizzard:ClearAllPoints()
    blizzard:SetPoint("TOPLEFT", UIParent, "TOPLEFT", 16, -116)
end

local function AplicarHabilitado()
    habilitado = not (type(CaprimedinaUIDB) == "table" and CaprimedinaUIDB.enableVendedor == false)
    if habilitado then
        OcultarBlizzard()
    else
        RestaurarBlizzard()
        cerrando = true
        if frame then frame:Hide() end
        cerrando = false
    end
end

C.VendedorAplicar = AplicarHabilitado

local ev = CreateFrame("Frame")
ev:RegisterEvent("VARIABLES_LOADED")
ev:RegisterEvent("MERCHANT_SHOW")
ev:RegisterEvent("MERCHANT_CLOSED")
ev:RegisterEvent("MERCHANT_UPDATE")
ev:RegisterEvent("BAG_UPDATE")
ev:RegisterEvent("PLAYER_MONEY")
ev:RegisterEvent("UNIT_PORTRAIT_UPDATE")

local function SolicitarActualizacion()
    if not frame:IsShown() then return end
    pendienteActualizar = true
    timerActualizar = 0.06
end

ev:SetScript("OnUpdate", function(_, elapsed)
    if not pendienteActualizar then return end
    timerActualizar = timerActualizar - (elapsed or 0)
    if timerActualizar <= 0 then
        pendienteActualizar = false
        Actualizar()
    end
end)

ev:SetScript("OnEvent", function(_, evento, arg1)
    if evento == "VARIABLES_LOADED" then
        AplicarHabilitado()
        return
    end

    if not habilitado then return end

    if evento == "MERCHANT_SHOW" then
        if not blizzard then blizzard = _G.MerchantFrame end
        OcultarBlizzard()
        tabActiva = "COMPRAR"
        seleccion = nil
        cantidad = 1
        resetScroll = true
        pendienteActualizar = false
        if searchBox and searchBox:GetText() ~= "" then
            searchBox:SetText("")
            textoBusqueda = ""
        end
        frame:Show()
        TraerAlFrente()
        Actualizar()
    elseif evento == "MERCHANT_CLOSED" then
        pendienteActualizar = false
        cerrando = true
        frame:Hide()
        cerrando = false
    elseif evento == "MERCHANT_UPDATE" or evento == "BAG_UPDATE" or evento == "PLAYER_MONEY" then
        SolicitarActualizacion()
    elseif evento == "UNIT_PORTRAIT_UPDATE" and arg1 == "npc" then
        if frame:IsShown() then
            ActualizarTabsYCabecera()
        end
    end
end)

frame:SetScript("OnShow", function()
    if CaprimedinaUIDB and CaprimedinaUIDB.vendedorPos then
        local pos = CaprimedinaUIDB.vendedorPos
        frame:ClearAllPoints()
        frame:SetPoint(pos.p or "CENTER", UIParent, pos.rp or "CENTER", pos.x or 0, pos.y or 0)
    end
    OcultarBlizzard()
    TraerAlFrente()
end)

frame:SetScript("OnHide", function()
    ResetearEstadoTouch()
    frame:SetFrameStrata("DIALOG")
    if scanTip then scanTip:Hide() end
    if InRepairMode and InRepairMode() and HideRepairCursor then
        HideRepairCursor()
    end
    if not cerrando and CloseMerchant then
        pcall(CloseMerchant)
    end
end)

C.Vendedor = {
    frame = frame,
    Actualizar = Actualizar,
    VenderBasura = VenderTodaLaBasura,
    btnVenderBasura = btnVenderBasura,
    btnRepararTodo = btnRepararTodo,
}