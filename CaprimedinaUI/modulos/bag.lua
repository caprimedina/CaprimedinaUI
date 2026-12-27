local _G = _G or getfenv(0)
local unpack = _G.unpack or (_G.table and _G.table.unpack)
local wipe = _G.wipe or function(t)
    for k in pairs(t) do t[k] = nil end
end
local C = _G.CapriUI
local S = C and C.BagShared
if not S then return end

_G.CapriUIState = _G.CapriUIState or {}
_G.CapriHighlightRegistry = _G.CapriHighlightRegistry or {}
local CapriHighlightRegistry = _G.CapriHighlightRegistry

local KEYRING_ID = S.KEYRING_ID
local mainBagsList = S.mainBagsList

local BAG_MEDIA = S.media
local ORO = S.colors.ORO
local ORO_CLARO = S.colors.ORO_CLARO
local TEXTO = S.colors.TEXTO
local TEXTO_SUAVE = S.colors.TEXTO_SUAVE
local VERDE = S.colors.VERDE

local BagsEnabled = S.BagsEnabled
local CrearBorde9 = S.CrearBorde9
local ColocarBorde9 = S.ColocarBorde9
local BordeFino = S.BordeFino
local ColorearBorde = S.ColorearBorde
local CrearPanelOscuro = S.CrearPanelOscuro
local CrearBotonCapri = S.CrearBotonCapri
local CrearIconoCabecera = S.CrearIconoCabecera
local CrearBuscador = S.CrearBuscador
local GetBagIcon = S.GetBagIcon
local GetSlotButton = S.GetSlotButton
local AplicarFiltroBusquedaSlot = S.AplicarFiltroBusquedaSlot
local AplicarFiltroBusquedaLista = S.AplicarFiltroBusquedaLista
local EnhanceSlot = S.EnhanceSlot
local StripFrameTextures = S.StripFrameTextures
local ForceOpenBags = S.ForceOpenBags
local RaiseFamily = S.RaiseFamily
local CreateCfgRow = S.CreateCfgRow
local CreateToggleRow = S.CreateToggleRow
local EstilizarConfigFrame = S.EstilizarConfigFrame

local NormalizarTexto = C.NormalizarTexto

-- Ordenador propio y exclusivo de la mochila
local bagSorter = S.CrearOrdenador()

local currentScale = 1.0
local currentCols = 10
local showBagTitles = true
local showProfessions = true
local isBagLocked = false
local showSideBags = true
local keyringPage = false
local wardrobePage = false
local selectedEquipSlotId = nil
local selectedEquipSlotName = nil
local KR_MAX = 32
local btnKeyring
local btnWardrobe
local btnToggleSideBags
local btnToggleProfs

local bagSearchText = ""
local bagSearchBox, bagSearchEB

local updatePending = false
local updateTimer = 0
local currentBagStrata = "HIGH"

local BAG_LISTA_KEYRING = { KEYRING_ID }
-- Orden del rail de bolsas: de arriba hacia abajo (mochila primero).
local BAG_SIDE_ORDER = { 0, 1, 2, 3, 4 }

local orig_OpenAllBags = OpenAllBags
local orig_CloseAllBags = CloseAllBags
local orig_ToggleBackpack = ToggleBackpack
local orig_ToggleBag = ToggleBag
local orig_updateContainerFrameAnchors = updateContainerFrameAnchors
local orig_OpenBackpack = OpenBackpack
local orig_CloseBackpack = CloseBackpack
local orig_ToggleKeyRing = ToggleKeyRing
C.OrigToggleKeyRing = orig_ToggleKeyRing

S.ACTION_BAR_H = 42

local RaiseBagWindow
local OrganizeItems
local ActualizarVestuarioBolsa

-- Contenedor único para Desencantar (evita superar el límite de 60 upvalues de Lua 5.1)
local DE = {
    activo = false,
    spellID = 13262,
    spellName = nil,
    MAX_ROWS = 8,
    panelW = 476,
    panelH = 428,
    scrollOffset = 0,
    itemsList = {},
    selectedMap = {},
    selectedQueue = {},
    rows = {},
    NON_DE_EQUIP = {
        INVTYPE_BAG = true,
        INVTYPE_AMMO = true,
        INVTYPE_QUIVER = true,
        INVTYPE_BODY = true,
        INVTYPE_TABARD = true,
    },
}

local frame = CreateFrame("Frame", "UnifiedBagFrame", UIParent)
tinsert(UISpecialFrames, "UnifiedBagFrame")
frame:SetPoint("CENTER", 100, 0)
frame:SetFrameStrata("HIGH")
frame:SetFrameLevel(10)
frame:EnableMouse(true)
frame:SetMovable(true)
frame:SetClampedToScreen(true)
frame:SetUserPlaced(true)
frame:RegisterForDrag("LeftButton")

local function GuardarPosicionMochila()
    if not CaprimedinaUIDB then return end
    local point, _, relativePoint, xOfs, yOfs = frame:GetPoint()
    if point and relativePoint and xOfs and yOfs then
        CaprimedinaUIDB.bagPos = { p = point, rp = relativePoint, x = xOfs, y = yOfs }
    end
end

local function IniciarArrastreMochila()
    _G.CapriUIState = _G.CapriUIState or {}
    if RaiseBagWindow then RaiseBagWindow() end
    if isBagLocked then return end
    _G.CapriUIState.dragging = true
    _G.CapriUIState.dragOwner = "bag"
    frame:StartMoving()
end

local function DetenerArrastreMochila()
    frame:StopMovingOrSizing()
    if _G.CapriUIState and _G.CapriUIState.dragOwner == "bag" then
        _G.CapriUIState.dragging = false
        _G.CapriUIState.dragOwner = nil
    end
    GuardarPosicionMochila()
    if updatePending and frame:IsVisible() and OrganizeItems then
        updatePending = false
        updateTimer = 0
        OrganizeItems()
    end
end

frame:SetScript("OnDragStart", IniciarArrastreMochila)
frame:SetScript("OnDragStop", DetenerArrastreMochila)

frame:SetScript("OnHide", function()
    if _G.CapriUIState and _G.CapriUIState.dragOwner == "bag" then
        frame:StopMovingOrSizing()
        _G.CapriUIState.dragging = false
        _G.CapriUIState.dragOwner = nil
    end
    if bagSorter and bagSorter.EstaActivo() then
        bagSorter.Detener(nil)
    end
    bagSearchText = ""
    if bagSearchBox and bagSearchBox.Limpiar then
        bagSearchBox.Limpiar(true)
    end
    AplicarFiltroBusquedaLista(mainBagsList, "", true, false)
    AplicarFiltroBusquedaLista(BAG_LISTA_KEYRING, "", true, false)

    keyringPage = false
    wardrobePage = false
    DE.activo = false
    wipe(DE.selectedMap)
    wipe(DE.selectedQueue)
    DE.scrollOffset = 0
    if CaprimedinaUIDB then
        CaprimedinaUIDB.showKeyringPage = false
        CaprimedinaUIDB.showWardrobePage = false
    end
    for i = 0, 4 do
        if CloseBag then pcall(CloseBag, i) end
    end
    for i = 1, 15 do
        local f = _G["ContainerFrame" .. i]
        if f and f:IsVisible() and f:GetID() == KEYRING_ID then
            if orig_ToggleKeyRing then pcall(orig_ToggleKeyRing) end
            break
        end
    end
    if DE and DE.btnCast and not (InCombatLockdown and InCombatLockdown()) then
        DE.btnCast:Hide()
    end
end)
frame:Hide()

local BAG_TOP_H = 56
local BAG_PAD = 16

frame:SetBackdrop({
    bgFile   = BAG_MEDIA .. "bolsa_cuerpo",
    tile     = true,
    tileSize = 128,
})
frame:SetBackdropColor(1, 1, 1, 1)
local bagBorde = CrearBorde9(frame, BAG_MEDIA .. "bolsa_borde", 128, 32)

local bagRivets = {}
for i = 1, 4 do
    local t = frame:CreateTexture(nil, "OVERLAY")
    t:SetTexture(BAG_MEDIA .. "remache")
    t:SetSize(11, 11)
    bagRivets[i] = t
end

local bagFlap = CreateFrame("Frame", "UnifiedBagFlap", frame)
bagFlap:SetPoint("TOPLEFT", 2, -2)
bagFlap:SetPoint("TOPRIGHT", -2, -2)
bagFlap:SetHeight(BAG_TOP_H)
bagFlap:SetFrameStrata(frame:GetFrameStrata())
bagFlap:SetFrameLevel(frame:GetFrameLevel() + 2)
bagFlap:SetBackdrop({
    bgFile   = BAG_MEDIA .. "bolsa_solapa_cuerpo",
    tile     = true,
    tileSize = 128,
})
bagFlap:SetBackdropColor(1, 1, 1, 1)
local flapBorde = CrearBorde9(bagFlap, BAG_MEDIA .. "bolsa_solapa_borde", 64, 16)
bagFlap:EnableMouse(true)
bagFlap:RegisterForDrag("LeftButton")
bagFlap:SetScript("OnMouseDown", function() if RaiseBagWindow then RaiseBagWindow() end end)
bagFlap:SetScript("OnDragStart", IniciarArrastreMochila)
bagFlap:SetScript("OnDragStop", DetenerArrastreMochila)

local bagHeaderIcon = CrearIconoCabecera(bagFlap, 38, "Interface\\Buttons\\Button-Backpack-Up")
bagHeaderIcon:SetPoint("LEFT", bagFlap, "LEFT", 14, 0)

local title = bagFlap:CreateFontString("UnifiedBagTitle", "OVERLAY")
C.SetOutlineFont(title, 18)
title:SetPoint("TOPLEFT", bagHeaderIcon, "TOPRIGHT", 10, -2)
title:SetTextColor(unpack(ORO_CLARO))
title:SetText("Mochila")

local bagSubtitle = bagFlap:CreateFontString(nil, "OVERLAY")
C.SetOutlineFont(bagSubtitle, 11)
bagSubtitle:SetPoint("TOPLEFT", title, "BOTTOMLEFT", 0, -2)
bagSubtitle:SetJustifyH("LEFT")
bagSubtitle:SetTextColor(unpack(TEXTO_SUAVE))
bagSubtitle:SetText("Inventario")

local close = CrearBotonCapri(bagFlap, "X", 40, 34, true)
close:SetPoint("RIGHT", bagFlap, "RIGHT", -12, 0)
close:SetScript("OnClick", function() CloseAllBags() end)

local gearBag = CrearBotonCapri(bagFlap, "Ajustes", 72, 34, false)
gearBag:SetPoint("RIGHT", close, "LEFT", -6, 0)
gearBag:SetScript("OnClick", function()
    if RaiseBagWindow then RaiseBagWindow() end
    local cfg = _G.CapriBagConfigFrame
    if cfg then
        if cfg:IsVisible() then cfg:Hide() else cfg:Show() end
    end
end)

bagSubtitle:SetPoint("RIGHT", gearBag, "LEFT", -12, 0)

local bagActionBar = CrearPanelOscuro(frame, "UnifiedBagActionBar")
bagActionBar:SetHeight(S.ACTION_BAR_H)
bagActionBar:SetFrameLevel(frame:GetFrameLevel() + 2)
bagActionBar:EnableMouse(true)
bagActionBar:RegisterForDrag("LeftButton")
bagActionBar:SetScript("OnMouseDown", function() if RaiseBagWindow then RaiseBagWindow() end end)
bagActionBar:SetScript("OnDragStart", IniciarArrastreMochila)
bagActionBar:SetScript("OnDragStop", DetenerArrastreMochila)
S.actionBar = bagActionBar

btnToggleProfs = CrearBotonCapri(bagActionBar, "Profesiones", 96, 30, false)
_G["UnifiedBagProfessionsButton"] = btnToggleProfs

btnToggleSideBags = CrearBotonCapri(bagActionBar, "Bolsas", 72, 30, false)
_G["UnifiedBagSideExtrasButton"] = btnToggleSideBags

btnWardrobe = CrearBotonCapri(bagActionBar, "Vestuario", 84, 30, false)
_G["UnifiedBagWardrobeButton"] = btnWardrobe

btnKeyring = CrearBotonCapri(bagActionBar, "Llavero", 74, 30, false)
_G["UnifiedBagKeyringButton"] = btnKeyring

DE.btnHeader = CrearBotonCapri(bagActionBar, "Desencantar", 96, 30, false)
_G["UnifiedBagDisenchantPageButton"] = DE.btnHeader
DE.btnHeader:Hide()

S.LayoutBagActionBar = function()
    local bar = S.actionBar
    if not bar then return end
    local bw = bar:GetWidth()
    if not bw or bw < 100 then return end

    local pad = 8
    local gap = 6
    local botones = { btnToggleProfs, btnToggleSideBags, btnWardrobe, btnKeyring }
    if DE.btnHeader and DE.btnHeader:IsShown() then
        botones[#botones + 1] = DE.btnHeader
    end

    local n = #botones
    if n == 0 then return end
    local btnW = math.floor((bw - (pad * 2) - (gap * (n - 1))) / n)
    if btnW < 48 then btnW = 48 end

    for i, b in ipairs(botones) do
        b:ClearAllPoints()
        b:SetSize(btnW, 30)
        b:SetPoint("LEFT", bar, "LEFT", pad + (i - 1) * (btnW + gap), 0)
    end
end

DE.TieneEncantamiento = function()
    local spellName, _, spellIcon = GetSpellInfo(DE.spellID)
    if GetSpellName then
        local bookType = BOOKTYPE_SPELL or "spell"
        for i = 1, 300 do
            local sName = GetSpellName(i, bookType)
            if not sName then break end
            if (spellName and sName == spellName) or sName == "Desencantar" or sName == "Disenchant" then
                DE.spellName = sName
                return true, sName, spellIcon
            end
        end
    end
    if IsSpellKnown and IsSpellKnown(DE.spellID) then
        DE.spellName = spellName or "Desencantar"
        return true, DE.spellName, spellIcon
    end
    DE.spellName = nil
    return false, nil, nil
end

DE.ActualizarBotonHeader = function()
    if not DE.btnHeader then return end
    local tieneEnchant = DE.TieneEncantamiento()
    bagSubtitle:ClearAllPoints()
    bagSubtitle:SetPoint("TOPLEFT", title, "BOTTOMLEFT", 0, -2)
    bagSubtitle:SetPoint("RIGHT", gearBag, "LEFT", -12, 0)
    if tieneEnchant then
        DE.btnHeader:Show()
        if DE.btnHeader._capriBordeBoton then
            if DE.activo then
                ColorearBorde(DE.btnHeader._capriBordeBoton, 0.95, 0.78, 0.42, 1)
                if DE.btnHeader.text then DE.btnHeader.text:SetTextColor(1, 0.92, 0.55) end
            else
                ColorearBorde(DE.btnHeader._capriBordeBoton, 0.48, 0.38, 0.20, 0.9)
                if DE.btnHeader.text then DE.btnHeader.text:SetTextColor(1, 0.94, 0.70) end
            end
        end
    else
        DE.btnHeader:Hide()
        DE.activo = false
    end
    if S.LayoutBagActionBar then S.LayoutBagActionBar() end
end

local function ActualizarTecla()
    if not btnKeyring or not btnKeyring._capriBordeBoton then return end
    if keyringPage then
        ColorearBorde(btnKeyring._capriBordeBoton, 0.95, 0.78, 0.42, 1)
        if btnKeyring.text then btnKeyring.text:SetTextColor(1, 0.92, 0.55) end
    else
        ColorearBorde(btnKeyring._capriBordeBoton, 0.48, 0.38, 0.20, 0.9)
        if btnKeyring.text then btnKeyring.text:SetTextColor(1, 0.94, 0.70) end
    end
end

local function ActualizarBotonVestuario()
    if not btnWardrobe or not btnWardrobe._capriBordeBoton then return end
    if wardrobePage then
        ColorearBorde(btnWardrobe._capriBordeBoton, 0.95, 0.78, 0.42, 1)
        if btnWardrobe.text then btnWardrobe.text:SetTextColor(1, 0.92, 0.55) end
    else
        ColorearBorde(btnWardrobe._capriBordeBoton, 0.48, 0.38, 0.20, 0.9)
        if btnWardrobe.text then btnWardrobe.text:SetTextColor(1, 0.94, 0.70) end
    end
end

local function ActualizarBotonEquipo()
    if not btnToggleSideBags or not btnToggleSideBags._capriBordeBoton then return end
    if showSideBags and not wardrobePage and not DE.activo then
        ColorearBorde(btnToggleSideBags._capriBordeBoton, 0.95, 0.78, 0.42, 1)
        if btnToggleSideBags.text then btnToggleSideBags.text:SetTextColor(1, 0.92, 0.55) end
    else
        ColorearBorde(btnToggleSideBags._capriBordeBoton, 0.48, 0.38, 0.20, 0.9)
        if btnToggleSideBags.text then btnToggleSideBags.text:SetTextColor(1, 0.94, 0.70) end
    end
end

-- Global a proposito: las funciones grandes del archivo ya estan en el limite
-- de upvalues de Lua 5.1 (60).
function _G.CapriActualizarBotonProfesiones()
    if not btnToggleProfs or not btnToggleProfs._capriBordeBoton then return end
    if showProfessions then
        ColorearBorde(btnToggleProfs._capriBordeBoton, 0.95, 0.78, 0.42, 1)
        if btnToggleProfs.text then btnToggleProfs.text:SetTextColor(1, 0.92, 0.55) end
    else
        ColorearBorde(btnToggleProfs._capriBordeBoton, 0.48, 0.38, 0.20, 0.9)
        if btnToggleProfs.text then btnToggleProfs.text:SetTextColor(1, 0.94, 0.70) end
    end
end

local bagToolBar = CrearPanelOscuro(frame)
bagToolBar:SetHeight(38)

bagSearchBox, bagSearchEB = CrearBuscador(bagToolBar, "Buscar en mochila...", function(txt)
    bagSearchText = NormalizarTexto(txt)
    if not frame:IsVisible() or wardrobePage or DE.activo then return end
    local listaActiva = keyringPage and BAG_LISTA_KEYRING or mainBagsList
    AplicarFiltroBusquedaLista(listaActiva, bagSearchText, true, false)
end, function()
    if RaiseBagWindow then RaiseBagWindow() end
end)
bagSearchBox:SetPoint("LEFT", bagToolBar, "LEFT", 8, 0)

local btnSortBag = CrearBotonCapri(bagToolBar, "Organizar", 96, 26, true)
btnSortBag:SetPoint("RIGHT", bagToolBar, "RIGHT", -8, 0)
bagSearchBox:SetPoint("RIGHT", btnSortBag, "LEFT", -8, 0)

local bagGridPanel = CrearPanelOscuro(frame)

-- Los botones de objeto son hijos de los ContainerFrame de Blizzard, no del
-- panel de la rejilla. Cuando la ventana sube de estrato/nivel (RaiseFamily,
-- AlFrente) los paneles se dibujan por encima de ellos y los objetos se ven
-- oscurecidos hasta el siguiente refresco. Esta funcion los devuelve siempre
-- justo encima del panel y con el estrato correcto.
local function SincronizarSlotsMochila()
    if not bagGridPanel or not frame or not frame:IsShown() then return end
    local nivel = bagGridPanel:GetFrameLevel() + 3
    -- El estrato de referencia es el real de la ventana (los paneles son sus
    -- hijos); currentBagStrata puede quedarse atras si otro modulo la sube.
    local strata = (frame.GetFrameStrata and frame:GetFrameStrata()) or currentBagStrata

    -- Se lee el buscador de verdad (no solo la copia cacheada) para que un
    -- texto borrado sin aviso no deje los objetos atenuados.
    local q = bagSearchText
    if bagSearchBox and bagSearchBox.ObtenerQuery then
        q = bagSearchBox.ObtenerQuery()
        bagSearchText = q
    end

    local function ajustar(lista)
        if not lista then return end
        for _, b in ipairs(lista) do
            if b and b.SetFrameLevel then
                if strata and b.GetFrameStrata and b:GetFrameStrata() ~= strata then
                    b:SetFrameStrata(strata)
                end
                if b:GetFrameLevel() ~= nivel then
                    b:SetFrameLevel(nivel)
                end
                -- Red de seguridad del filtro: sin texto de busqueda ningun
                -- objeto debe quedar atenuado.
                if q == "" and b._capriSearchState == "dim" then
                    b._capriSearchState = "none"
                    b:SetAlpha(1)
                end
            end
        end
    end

    for _, bag in ipairs(mainBagsList) do ajustar(CapriHighlightRegistry[bag]) end
    ajustar(CapriHighlightRegistry[KEYRING_ID])
end

-- Se expone como global para no gastar upvalues en las funciones grandes del
-- archivo (Lua 5.1 limita a 60 por funcion).
_G.CapriSyncBagSlots = SincronizarSlotsMochila

local sincronizarTimer = 0
frame:HookScript("OnUpdate", function(_, elapsed)
    sincronizarTimer = sincronizarTimer + (elapsed or 0)
    if sincronizarTimer < 0.5 then return end
    sincronizarTimer = 0
    if _G.CapriSyncBagSlots then _G.CapriSyncBagSlots() end
end)

local bagFooterPanel = CrearPanelOscuro(frame)
bagFooterPanel:SetHeight(36)

local bagStatusText = bagFooterPanel:CreateFontString(nil, "OVERLAY")
C.SetOutlineFont(bagStatusText, 12)
bagStatusText:SetPoint("LEFT", bagFooterPanel, "LEFT", 12, 0)
bagStatusText:SetTextColor(unpack(TEXTO_SUAVE))
bagStatusText:SetText("Listo")

local bagMoneyPlaque = CreateFrame("Frame", "UnifiedBagMoneyPlaque", bagFooterPanel)
bagMoneyPlaque:SetSize(186, 28)
bagMoneyPlaque:SetPoint("RIGHT", bagFooterPanel, "RIGHT", -8, 0)
bagMoneyPlaque:SetBackdrop({ bgFile = "Interface\\ChatFrame\\ChatFrameBackground" })
bagMoneyPlaque:SetBackdropColor(0.015, 0.012, 0.008, 0.95)
BordeFino(bagMoneyPlaque, 0.45, 0.35, 0.18, 0.85)

local moneyFrame = CreateFrame("Frame", "UnifiedBagMoneyFrame", bagMoneyPlaque, "SmallMoneyFrameTemplate")
moneyFrame:SetPoint("CENTER", bagMoneyPlaque, "CENTER", 0, 0)

btnSortBag:SetScript("OnClick", function()
    if RaiseBagWindow then RaiseBagWindow() end
    local listaOrden = keyringPage and { KEYRING_ID } or mainBagsList
    bagSorter.Iniciar("bag", listaOrden, function(msg)
        bagStatusText:SetText(msg)
        bagStatusText:SetTextColor(unpack(ORO_CLARO))
    end, function()
        updatePending = true
        updateTimer = 0
    end)
end)

local function LayoutBagSkin()
    local w = frame:GetWidth()
    local h = frame:GetHeight()
    if not w or not h or w < 80 or h < 80 then return end

    ColocarBorde9(bagBorde, w, h, 32)
    bagFlap:ClearAllPoints()
    bagFlap:SetPoint("TOPLEFT", frame, "TOPLEFT", 2, -2)
    bagFlap:SetPoint("TOPRIGHT", frame, "TOPRIGHT", -2, -2)
    bagFlap:SetHeight(BAG_TOP_H)
    ColocarBorde9(flapBorde, w - 4, BAG_TOP_H, 16)

    local rPos = { { 10, 10 }, { w - 21, 10 }, { 10, h - 21 }, { w - 21, h - 21 } }
    for i, pos in ipairs(rPos) do
        bagRivets[i]:ClearAllPoints()
        bagRivets[i]:SetPoint("TOPLEFT", frame, "TOPLEFT", pos[1], -pos[2])
    end

    if DE.activo then
        title:SetText("Desencantar")
        bagHeaderIcon.icon:SetTexture("Interface\\Icons\\INV_Enchant_Disenchant")
    elseif wardrobePage then
        title:SetText("Vestuario")
        bagHeaderIcon.icon:SetTexture("Interface\\Icons\\INV_Chest_Chain_07")
    elseif keyringPage then
        title:SetText("Llavero")
        bagHeaderIcon.icon:SetTexture("Interface\\Icons\\INV_Misc_Key_03")
    else
        title:SetText("Mochila")
        bagHeaderIcon.icon:SetTexture("Interface\\Buttons\\Button-Backpack-Up")
    end

    bagToolBar:ClearAllPoints()
    bagToolBar:SetPoint("TOPLEFT", frame, "TOPLEFT", BAG_PAD, -(BAG_TOP_H + 8))
    bagToolBar:SetPoint("TOPRIGHT", frame, "TOPRIGHT", -BAG_PAD, -(BAG_TOP_H + 8))

    if S.actionBar then
        S.actionBar:ClearAllPoints()
        S.actionBar:SetPoint("BOTTOMLEFT", frame, "BOTTOMLEFT", BAG_PAD, BAG_PAD + 36 + 8)
        S.actionBar:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", -BAG_PAD, BAG_PAD + 36 + 8)
        S.actionBar:SetHeight(S.ACTION_BAR_H)
        if S.LayoutBagActionBar then S.LayoutBagActionBar() end
    end

    bagFooterPanel:ClearAllPoints()
    bagFooterPanel:SetPoint("BOTTOMLEFT", frame, "BOTTOMLEFT", BAG_PAD, BAG_PAD)
    bagFooterPanel:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", -BAG_PAD, BAG_PAD)
end

-- ============================================================================
-- PANEL DEDICADO DE DESENCANTAR
-- ============================================================================
DE.panel = CrearPanelOscuro(frame, "UnifiedDisenchantPanel")
DE.panel:SetWidth(DE.panelW)
DE.panel:SetHeight(DE.panelH)
DE.panel:EnableMouse(true)
DE.panel:EnableMouseWheel(true)
DE.panel:Hide()

DE.headerIcon = CrearIconoCabecera(DE.panel, 30, "Interface\\Icons\\INV_Enchant_Disenchant")
DE.headerIcon:SetPoint("TOPLEFT", DE.panel, "TOPLEFT", 12, -10)

DE.panelTitle = DE.panel:CreateFontString(nil, "OVERLAY")
C.SetOutlineFont(DE.panelTitle, 13)
DE.panelTitle:SetPoint("TOPLEFT", DE.headerIcon, "TOPRIGHT", 8, -1)
DE.panelTitle:SetTextColor(unpack(ORO_CLARO))
DE.panelTitle:SetText("Objetos desencantables")

DE.panelSub = DE.panel:CreateFontString(nil, "OVERLAY")
C.SetOutlineFont(DE.panelSub, 11)
DE.panelSub:SetPoint("TOPLEFT", DE.panelTitle, "BOTTOMLEFT", 0, -2)
DE.panelSub:SetTextColor(unpack(TEXTO_SUAVE))
DE.panelSub:SetText("Selecciona los objetos que deseas desencantar")

DE.btnSelectAll = CrearBotonCapri(DE.panel, "Todo", 54, 24, false)
DE.btnSelectAll:SetPoint("TOPRIGHT", DE.panel, "TOPRIGHT", -12, -13)

DE.btnFilterGreens = CrearBotonCapri(DE.panel, "Verdes", 60, 24, false)
DE.btnFilterGreens:SetPoint("RIGHT", DE.btnSelectAll, "LEFT", -5, 0)

DE.panelSub:SetPoint("RIGHT", DE.btnFilterGreens, "LEFT", -8, 0)

DE.sep = DE.panel:CreateTexture(nil, "ARTWORK")
DE.sep:SetTexture("Interface\\Buttons\\WHITE8X8")
DE.sep:SetVertexColor(0.55, 0.42, 0.20, 0.45)
DE.sep:SetPoint("TOPLEFT", DE.panel, "TOPLEFT", 12, -48)
DE.sep:SetPoint("TOPRIGHT", DE.panel, "TOPRIGHT", -12, -48)
DE.sep:SetHeight(1)

DE.emptyMsg = DE.panel:CreateFontString(nil, "OVERLAY")
C.SetOutlineFont(DE.emptyMsg, 12)
DE.emptyMsg:SetPoint("TOPLEFT", DE.panel, "TOPLEFT", 20, -110)
DE.emptyMsg:SetPoint("TOPRIGHT", DE.panel, "TOPRIGHT", -20, -110)
DE.emptyMsg:SetJustifyH("CENTER")
DE.emptyMsg:SetTextColor(unpack(TEXTO_SUAVE))
DE.emptyMsg:SetText("No tienes objetos verdes, azules o épicos desencantables en tus bolsas.")
DE.emptyMsg:Hide()

DE.btnScrollUp = CrearBotonCapri(DE.panel, "-", 28, 22, false)
DE.btnScrollUp:SetPoint("BOTTOMLEFT", DE.panel, "BOTTOMLEFT", 12, 42)
DE.btnScrollUp:Hide()

DE.btnScrollDown = CrearBotonCapri(DE.panel, "+", 28, 22, false)
DE.btnScrollDown:SetPoint("LEFT", DE.btnScrollUp, "RIGHT", 4, 0)
DE.btnScrollDown:Hide()

DE.scrollLabel = DE.panel:CreateFontString(nil, "OVERLAY")
C.SetOutlineFont(DE.scrollLabel, 11)
DE.scrollLabel:SetPoint("LEFT", DE.btnScrollDown, "RIGHT", 8, 0)
DE.scrollLabel:SetTextColor(unpack(TEXTO_SUAVE))
DE.scrollLabel:Hide()

-- Boton seguro parentado a UIParent (no a DE.panel ni UnifiedBagFrame) para
-- que la mochila nunca herede proteccion en combate ni bloquee su apertura.
DE.btnCast = CreateFrame("Button", "UnifiedDisenchantCastButton", UIParent, "SecureActionButtonTemplate")
DE.btnCast:SetSize(DE.panelW - 24, 28)
DE.btnCast:RegisterForClicks("LeftButtonUp")
DE.btnCast:SetBackdrop({ bgFile = "Interface\\ChatFrame\\ChatFrameBackground" })
DE.btnCast:SetBackdropColor(0.24, 0.16, 0.08, 0.96)
DE.btnCast._capriBordeBoton = BordeFino(DE.btnCast, 0.85, 0.65, 0.28, 1.0)
DE.btnCast:Hide()

DE.SincronizarBtnCast = function(panelW)
    if not DE.btnCast then return end
    if InCombatLockdown and InCombatLockdown() then return end
    if frame and frame:IsVisible() and DE.activo and DE.panel and DE.panel:IsVisible() then
        local w = panelW or DE.panel:GetWidth() or DE.panelW
        DE.btnCast:ClearAllPoints()
        DE.btnCast:SetScale(currentScale)
        DE.btnCast:SetSize(w - 24, 28)
        DE.btnCast:SetPoint("BOTTOMLEFT", DE.panel, "BOTTOMLEFT", 12, 10)
        DE.btnCast:SetFrameStrata((frame.GetFrameStrata and frame:GetFrameStrata()) or currentBagStrata)
        DE.btnCast:SetFrameLevel((DE.panel:GetFrameLevel() or 10) + 3)
        DE.btnCast:Show()
    else
        DE.btnCast:Hide()
    end
end

DE.panel:HookScript("OnHide", function()
    if DE.btnCast and not (InCombatLockdown and InCombatLockdown()) then
        DE.btnCast:Hide()
    end
end)

DE.castHL = DE.btnCast:CreateTexture(nil, "HIGHLIGHT")
DE.castHL:SetTexture("Interface\\Buttons\\WHITE8X8")
DE.castHL:SetVertexColor(0.85, 0.55, 1.0, 0.16)
DE.castHL:SetAllPoints()

DE.btnCast.text = DE.btnCast:CreateFontString(nil, "OVERLAY")
C.SetOutlineFont(DE.btnCast.text, 12)
DE.btnCast.text:SetPoint("CENTER", 0, 0)
DE.btnCast.text:SetText("Selecciona objetos para desencantar")
DE.btnCast.text:SetTextColor(1, 0.94, 0.70)

DE.EsItemDesencantable = function(bag, slot)
    if not bag or bag < 0 or bag > 4 or not slot then return false end
    local tex, _, _, _, _, _, itemLink = GetContainerItemInfo(bag, slot)
    local link = itemLink or (GetContainerItemLink and GetContainerItemLink(bag, slot))
    if not tex or not link or not GetItemInfo then return false end

    local name, _, quality, iLevel, reqLevel, itemType, itemSubType, _, equipLoc, texture = GetItemInfo(link)
    if not name or not quality or quality < 2 or quality > 4 then
        return false
    end
    if not equipLoc or equipLoc == "" or DE.NON_DE_EQUIP[equipLoc] then
        return false
    end

    local itemID = tonumber(string.match(link, "item:(%d+)"))
    return true, itemID, name, quality, iLevel or 0, itemSubType or "", texture or tex
end

DE.EscanearItems = function()
    wipe(DE.itemsList)
    local validKeys = {}

    for _, bag in ipairs(mainBagsList) do
        local numSlots = GetContainerNumSlots(bag) or 0
        for slot = 1, numSlots do
            local ok, itemID, name, quality, iLevel, itemSubType, texture = DE.EsItemDesencantable(bag, slot)
            if ok then
                local key = tostring(bag) .. ":" .. tostring(slot)
                validKeys[key] = itemID or true
                DE.itemsList[#DE.itemsList + 1] = {
                    key = key,
                    bag = bag,
                    slot = slot,
                    itemID = itemID,
                    name = name,
                    quality = quality,
                    iLevel = iLevel,
                    itemSubType = itemSubType,
                    texture = texture,
                }
            end
        end
    end

    for key, savedID in pairs(DE.selectedMap) do
        local curID = validKeys[key]
        if not curID or (type(savedID) == "number" and type(curID) == "number" and savedID ~= curID) then
            DE.selectedMap[key] = nil
        end
    end

    wipe(DE.selectedQueue)
    for _, item in ipairs(DE.itemsList) do
        if DE.selectedMap[item.key] then
            DE.selectedQueue[#DE.selectedQueue + 1] = item
        end
    end
end

DE.ActualizarVista = function()
    DE.EscanearItems()

    local totalItems = #DE.itemsList
    local totalSel = #DE.selectedQueue

    if totalItems > 0 then
        DE.panelSub:SetText(string.format("%d desencantable%s · %d seleccionado%s",
            totalItems, totalItems == 1 and "" or "s",
            totalSel, totalSel == 1 and "" or "s"))
        DE.emptyMsg:Hide()
    else
        DE.panelSub:SetText("Sin objetos desencantables en bolsa")
        DE.emptyMsg:Show()
    end

    local maxOffset = math.max(0, totalItems - DE.MAX_ROWS)
    if DE.scrollOffset > maxOffset then DE.scrollOffset = maxOffset end
    if DE.scrollOffset < 0 then DE.scrollOffset = 0 end

    if totalItems > DE.MAX_ROWS then
        DE.btnScrollUp:Show()
        DE.btnScrollDown:Show()
        DE.scrollLabel:Show()
        local firstIdx = DE.scrollOffset + 1
        local lastIdx = math.min(totalItems, DE.scrollOffset + DE.MAX_ROWS)
        DE.scrollLabel:SetText(string.format("Mostrando %d-%d de %d (desliza para ver más)", firstIdx, lastIdx, totalItems))
    else
        DE.btnScrollUp:Hide()
        DE.btnScrollDown:Hide()
        DE.scrollLabel:Hide()
    end

    for idx = 1, DE.MAX_ROWS do
        local row = DE.rows[idx]
        local item = DE.itemsList[DE.scrollOffset + idx]
        if item then
            local seleccionado = DE.selectedMap[item.key] ~= nil
            row.item = item
            row.bag = item.bag
            row.slot = item.slot
            row.icon:SetTexture(item.texture)
            row.nameText:SetText(item.name)

            local r, g, b = GetItemQualityColor(item.quality or 2)
            row.nameText:SetTextColor(r, g, b)
            ColorearBorde(row.iconBorder.borde, r, g, b, 0.95)

            local bagLabel = (item.bag == 0) and "Mochila" or ("Bolsa " .. item.bag)
            row.subText:SetText(string.format("Nivel %d · %s · %s", item.iLevel, item.itemSubType, bagLabel))

            if seleccionado then
                row:SetBackdropColor(0.14, 0.08, 0.20, 0.96)
                ColorearBorde(row.borde, 0.85, 0.45, 1.0, 1.0)
                ColorearBorde(row.checkBox.borde, 0.85, 0.45, 1.0, 1.0)
                row.checkMark:Show()
            else
                row:SetBackdropColor(0.06, 0.045, 0.03, 0.92)
                ColorearBorde(row.borde, 0.48, 0.38, 0.20, 0.85)
                ColorearBorde(row.checkBox.borde, 0.55, 0.42, 0.20, 0.85)
                row.checkMark:Hide()
            end
            row:Show()
        else
            row.item = nil
            row.bag = nil
            row.slot = nil
            row:Hide()
        end
    end

    local _, spellName = DE.TieneEncantamiento()
    if DE.btnCast then
        if DE.btnCast.text then
            if totalSel > 0 then
                DE.btnCast.text:SetText(string.format("Desencantar (%d)", totalSel))
                DE.btnCast.text:SetTextColor(0.95, 0.78, 1.0)
            else
                DE.btnCast.text:SetText("Selecciona objetos para desencantar")
                DE.btnCast.text:SetTextColor(0.75, 0.68, 0.55)
            end
        end
        if DE.btnCast._capriBordeBoton then
            if totalSel > 0 then
                ColorearBorde(DE.btnCast._capriBordeBoton, 0.85, 0.45, 1.0, 1.0)
            else
                ColorearBorde(DE.btnCast._capriBordeBoton, 0.48, 0.38, 0.20, 0.85)
            end
        end
        if not InCombatLockdown() then
            if totalSel > 0 then
                local nextItem = DE.selectedQueue[1]
                DE.btnCast:SetAttribute("type", "macro")
                DE.btnCast:SetAttribute("macrotext", "/cast " .. (spellName or "Desencantar") .. "\n/use " .. nextItem.bag .. " " .. nextItem.slot)
            else
                DE.btnCast:SetAttribute("type", nil)
                DE.btnCast:SetAttribute("macrotext", nil)
            end
        end
    end
end

DE.MostrarVista = function(minHeaderW)
    local deTopY = -(BAG_TOP_H + 8)
    local panelW = math.max(DE.panelW, minHeaderW - (BAG_PAD * 2))
    DE.panel:SetWidth(panelW)
    DE.panel:SetHeight(DE.panelH)
    DE.panel:Show()
    DE.panel:ClearAllPoints()
    DE.panel:SetPoint("TOPLEFT", frame, "TOPLEFT", BAG_PAD, deTopY)

    for idx = 1, DE.MAX_ROWS do
        DE.rows[idx]:SetWidth(panelW - 24)
    end
    DE.btnCast:SetWidth(panelW - 24)

    DE.ActualizarVista()

    bagSubtitle:SetText(string.format("%d desencantable%s · %d seleccionado%s",
        #DE.itemsList, #DE.itemsList == 1 and "" or "s",
        #DE.selectedQueue, #DE.selectedQueue == 1 and "" or "s"))

    if not bagSorter.TieneMensajeActivo() then
        if #DE.selectedQueue > 0 then
            bagStatusText:SetTextColor(0.95, 0.72, 1.0)
            bagStatusText:SetText(string.format("%d listo%s · Pulsa Desencantar",
                #DE.selectedQueue, #DE.selectedQueue == 1 and "" or "s"))
        else
            bagStatusText:SetTextColor(unpack(TEXTO_SUAVE))
            bagStatusText:SetText("Toca los objetos a desencantar")
        end
    end

    MoneyFrame_Update("UnifiedBagMoneyFrame", GetMoney())

    local totalW = BAG_PAD + panelW + BAG_PAD
    local totalH = (BAG_TOP_H + 8) + DE.panelH + 8 + S.ACTION_BAR_H + 8 + 36 + BAG_PAD

    frame:SetScale(currentScale)
    frame:SetWidth(totalW)
    frame:SetHeight(totalH)
    LayoutBagSkin()
    if DE.SincronizarBtnCast then DE.SincronizarBtnCast(panelW) end
    SincronizarSlotsMochila()
end

for idx = 1, DE.MAX_ROWS do
    local row = CreateFrame("Button", "UnifiedDisenchantRow" .. idx, DE.panel)
    row:SetSize(DE.panelW - 24, 36)
    row:SetPoint("TOPLEFT", DE.panel, "TOPLEFT", 12, -55 - (idx - 1) * 38)
    row:SetBackdrop({ bgFile = "Interface\\ChatFrame\\ChatFrameBackground" })
    row:SetBackdropColor(0.06, 0.045, 0.03, 0.92)
    row.borde = BordeFino(row, 0.48, 0.38, 0.20, 0.85)
    row:RegisterForClicks("LeftButtonUp", "RightButtonUp")

    local hl = row:CreateTexture(nil, "HIGHLIGHT")
    hl:SetTexture("Interface\\Buttons\\WHITE8X8")
    hl:SetVertexColor(0.85, 0.55, 1.0, 0.14)
    hl:SetAllPoints()

    local chk = CreateFrame("Frame", nil, row)
    chk:SetSize(18, 18)
    chk:SetPoint("LEFT", row, "LEFT", 7, 0)
    chk:SetBackdrop({ bgFile = "Interface\\ChatFrame\\ChatFrameBackground" })
    chk:SetBackdropColor(0.02, 0.015, 0.01, 0.95)
    chk.borde = BordeFino(chk, 0.55, 0.42, 0.20, 0.85)
    row.checkBox = chk

    local chkMark = chk:CreateFontString(nil, "OVERLAY")
    C.SetOutlineFont(chkMark, 10)
    chkMark:SetPoint("CENTER", 0, 0)
    chkMark:SetTextColor(0.95, 0.72, 1.0)
    chkMark:SetText("OK")
    chkMark:Hide()
    row.checkMark = chkMark

    row.icon = row:CreateTexture(nil, "ARTWORK")
    row.icon:SetSize(28, 28)
    row.icon:SetPoint("LEFT", chk, "RIGHT", 7, 0)
    row.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)

    row.iconBorder = CreateFrame("Frame", nil, row)
    row.iconBorder:SetPoint("TOPLEFT", row.icon, "TOPLEFT", -1, 1)
    row.iconBorder:SetPoint("BOTTOMRIGHT", row.icon, "BOTTOMRIGHT", 1, -1)
    row.iconBorder.borde = BordeFino(row.iconBorder, 0.65, 0.50, 0.25, 0.95)

    row.nameText = row:CreateFontString(nil, "OVERLAY")
    C.SetOutlineFont(row.nameText, 11)
    row.nameText:SetPoint("TOPLEFT", row.icon, "TOPRIGHT", 8, -1)
    row.nameText:SetPoint("RIGHT", row, "RIGHT", -8, 0)
    row.nameText:SetJustifyH("LEFT")

    row.subText = row:CreateFontString(nil, "OVERLAY")
    C.SetOutlineFont(row.subText, 10)
    row.subText:SetPoint("BOTTOMLEFT", row.icon, "BOTTOMRIGHT", 8, 1)
    row.subText:SetPoint("RIGHT", row, "RIGHT", -8, 0)
    row.subText:SetJustifyH("LEFT")
    row.subText:SetTextColor(unpack(TEXTO_SUAVE))

    row:SetScript("OnEnter", function(self)
        if self.bag ~= nil and self.slot ~= nil then
            GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
            GameTooltip:SetBagItem(self.bag, self.slot)
            GameTooltip:Show()
        end
    end)

    row:SetScript("OnLeave", function()
        GameTooltip:Hide()
    end)

    row:SetScript("OnClick", function(self)
        if RaiseBagWindow then RaiseBagWindow() end
        if not self.item then return end
        local key = self.item.key
        if DE.selectedMap[key] then
            DE.selectedMap[key] = nil
        else
            DE.selectedMap[key] = self.item.itemID or true
        end
        DE.ActualizarVista()
        local selCount = #DE.selectedQueue
        if selCount > 0 then
            bagStatusText:SetTextColor(0.95, 0.72, 1.0)
            bagStatusText:SetText(string.format("%d objeto%s listo%s para desencantar",
                selCount, selCount == 1 and "" or "s", selCount == 1 and "" or "s"))
        else
            bagStatusText:SetTextColor(unpack(TEXTO_SUAVE))
            bagStatusText:SetText("Toca los objetos de la lista")
        end
    end)

    row:Hide()
    DE.rows[idx] = row
end

DE.panel:SetScript("OnMouseWheel", function(self, delta)
    if #DE.itemsList <= DE.MAX_ROWS then return end
    DE.scrollOffset = DE.scrollOffset - delta
    DE.ActualizarVista()
end)

DE.panel:SetScript("OnMouseDown", function(self, button)
    if RaiseBagWindow then RaiseBagWindow() end
    if button == "LeftButton" and #DE.itemsList > DE.MAX_ROWS then
        local _, y = GetCursorPosition()
        self._touchScrollStartY = y
        self._touchScrollStartOff = DE.scrollOffset
        self:SetScript("OnUpdate", function(panel)
            if not IsMouseButtonDown("LeftButton") then
                panel:SetScript("OnUpdate", nil)
                return
            end
            local _, curY = GetCursorPosition()
            local scale = panel:GetEffectiveScale() or 1
            local deltaRows = math.floor(((curY - panel._touchScrollStartY) / scale) / 36)
            local newOff = panel._touchScrollStartOff + deltaRows
            local maxOff = math.max(0, #DE.itemsList - DE.MAX_ROWS)
            if newOff < 0 then newOff = 0 end
            if newOff > maxOff then newOff = maxOff end
            if newOff ~= DE.scrollOffset then
                DE.scrollOffset = newOff
                DE.ActualizarVista()
            end
        end)
    end
end)

DE.panel:SetScript("OnMouseUp", function(self)
    self:SetScript("OnUpdate", nil)
end)

DE.btnScrollUp:SetScript("OnClick", function()
    if RaiseBagWindow then RaiseBagWindow() end
    DE.scrollOffset = DE.scrollOffset - 1
    DE.ActualizarVista()
end)

DE.btnScrollDown:SetScript("OnClick", function()
    if RaiseBagWindow then RaiseBagWindow() end
    DE.scrollOffset = DE.scrollOffset + 1
    DE.ActualizarVista()
end)

DE.btnFilterGreens:SetScript("OnClick", function()
    if RaiseBagWindow then RaiseBagWindow() end
    DE.EscanearItems()
    local hayVerdesSinMarcar = false
    for _, item in ipairs(DE.itemsList) do
        if item.quality == 2 and not DE.selectedMap[item.key] then
            hayVerdesSinMarcar = true
            break
        end
    end
    for _, item in ipairs(DE.itemsList) do
        if item.quality == 2 then
            if hayVerdesSinMarcar then
                DE.selectedMap[item.key] = item.itemID or true
            else
                DE.selectedMap[item.key] = nil
            end
        end
    end
    DE.ActualizarVista()
end)

DE.btnSelectAll:SetScript("OnClick", function()
    if RaiseBagWindow then RaiseBagWindow() end
    DE.EscanearItems()
    if #DE.selectedQueue < #DE.itemsList then
        for _, item in ipairs(DE.itemsList) do
            DE.selectedMap[item.key] = item.itemID or true
        end
    else
        wipe(DE.selectedMap)
    end
    DE.ActualizarVista()
end)

DE.btnCast:SetScript("PreClick", function()
    if RaiseBagWindow then RaiseBagWindow() end
end)

DE.btnCast:SetScript("PostClick", function()
    if InCombatLockdown() then
        bagStatusText:SetTextColor(1, 0.45, 0.45)
        bagStatusText:SetText("No puedes desencantar en combate")
        return
    end
    if #DE.selectedQueue > 0 then
        local target = DE.selectedQueue[1]
        bagStatusText:SetTextColor(0.95, 0.72, 1.0)
        bagStatusText:SetText("Desencantando: " .. (target.name or "objeto") .. "...")
    else
        bagStatusText:SetTextColor(unpack(TEXTO_SUAVE))
        bagStatusText:SetText("Selecciona al menos un objeto de la lista")
    end
end)

-- ============================================================================
-- PANEL DE VESTUARIO
-- ============================================================================
local pdWidth = 276
local pdHeight = 392
local pdSlotSize = 36
local pdSpacing = 5
local wardrobeBagPanelW = 248

UnifiedPaperDollPanel = CreateFrame("Frame", "UnifiedPaperDollPanel", frame)
UnifiedPaperDollPanel:SetWidth(pdWidth)
UnifiedPaperDollPanel:SetHeight(pdHeight)
UnifiedPaperDollPanel:SetBackdrop({
    bgFile = "Interface\\ChatFrame\\ChatFrameBackground",
    tile = false,
})
UnifiedPaperDollPanel:SetBackdropColor(0.025, 0.018, 0.012, 0.94)
BordeFino(UnifiedPaperDollPanel, 0.55, 0.42, 0.20, 0.9)
UnifiedPaperDollPanel:Hide()

local pdPadding = 12
local innerW = pdWidth - (pdPadding * 2)
local innerH = pdHeight - (pdPadding * 2)

local bgTL = UnifiedPaperDollPanel:CreateTexture("UnifiedPaperDollBgTL", "BORDER")
bgTL:SetPoint("TOPLEFT", UnifiedPaperDollPanel, "TOPLEFT", pdPadding, -pdPadding)
bgTL:SetWidth(innerW * (256 / 384))
bgTL:SetHeight(innerH * 0.65)

local bgTR = UnifiedPaperDollPanel:CreateTexture("UnifiedPaperDollBgTR", "BORDER")
bgTR:SetPoint("TOPLEFT", bgTL, "TOPRIGHT")
bgTR:SetWidth(innerW * (128 / 384))
bgTR:SetHeight(innerH * 0.65)

local bgBL = UnifiedPaperDollPanel:CreateTexture("UnifiedPaperDollBgBL", "BORDER")
bgBL:SetPoint("TOPLEFT", bgTL, "BOTTOMLEFT")
bgBL:SetWidth(innerW * (256 / 384))
bgBL:SetHeight(innerH * 0.35)
bgBL:SetTexCoord(0, 1, 0, 0.6)

local bgBR = UnifiedPaperDollPanel:CreateTexture("UnifiedPaperDollBgBR", "BORDER")
bgBR:SetPoint("TOPLEFT", bgTL, "BOTTOMRIGHT")
bgBR:SetWidth(innerW * (128 / 384))
bgBR:SetHeight(innerH * 0.35)
bgBR:SetTexCoord(0, 1, 0, 0.6)

local function UpdatePaperDollClassBackground()
    if not UnifiedPaperDollPanel then return end
    local _, raceEn = UnitRace("player")
    if raceEn then
        local basePath = "Interface\\DressUpFrame\\DressUpBackground-" .. raceEn
        bgTL:SetTexture(basePath .. "1")
        bgTR:SetTexture(basePath .. "2")
        bgBL:SetTexture(basePath .. "3")
        bgBR:SetTexture(basePath .. "4")
        bgTL:Show(); bgTR:Show(); bgBL:Show(); bgBR:Show()
    else
        bgTL:Hide(); bgTR:Hide(); bgBL:Hide(); bgBR:Hide()
    end
end

UnifiedPaperDollModel = CreateFrame("PlayerModel", "UnifiedPaperDollModel", UnifiedPaperDollPanel)
UnifiedPaperDollModel:SetFrameLevel(UnifiedPaperDollPanel:GetFrameLevel() + 1)
UnifiedPaperDollModel:SetPoint("TOPLEFT", UnifiedPaperDollPanel, "TOPLEFT", 52, -16)
UnifiedPaperDollModel:SetPoint("BOTTOMRIGHT", UnifiedPaperDollPanel, "BOTTOMRIGHT", -52, 52)
UnifiedPaperDollModel:SetUnit("player")
UnifiedPaperDollModel:SetRotation(0)
UnifiedPaperDollModel:EnableMouse(true)
UnifiedPaperDollModel:SetBackdrop(nil)

local function PaperDollDragUpdate(self)
    if self.isDragging then
        local x = GetCursorPosition()
        self:SetFacing(self.startRot + (x - self.startX) / 50)
    else
        self:SetScript("OnUpdate", nil)
    end
end

UnifiedPaperDollModel:SetScript("OnMouseDown", function(self, button)
    if button == "LeftButton" then
        if RaiseBagWindow then RaiseBagWindow() end
        self.isDragging = true
        self.startX = GetCursorPosition()
        self.startRot = self:GetFacing()
        self:SetScript("OnUpdate", PaperDollDragUpdate)
    end
end)
UnifiedPaperDollModel:SetScript("OnMouseUp", function(self, button)
    if button == "LeftButton" then
        self.isDragging = false
        self:SetScript("OnUpdate", nil)
    end
end)
UnifiedPaperDollModel:SetScript("OnHide", function(self)
    self.isDragging = false
    self:SetScript("OnUpdate", nil)
end)

local wardrobeDirty = true
local profDirty = true

UnifiedPaperDollPanel:SetScript("OnShow", function()
    UpdatePaperDollClassBackground()
    local currentRot = UnifiedPaperDollModel:GetFacing() or 0
    UnifiedPaperDollModel:ClearModel()
    UnifiedPaperDollModel:SetUnit("player")
    UnifiedPaperDollModel:SetFacing(currentRot)
    UnifiedPaperDollModel:SetLight(1, 0, 0, 0, 0, 1.0, 1.0, 1.0, 1.0, 1.0)
end)

UnifiedPaperDollPanel:RegisterEvent("UNIT_MODEL_CHANGED")
UnifiedPaperDollPanel:SetScript("OnEvent", function(self, event, unit)
    if unit == "player" and self:IsVisible() then
        UnifiedPaperDollModel:SetUnit("player")
    end
end)
UpdatePaperDollClassBackground()

local equipSlots = {
    "HeadSlot", "NeckSlot", "ShoulderSlot", "BackSlot", "ChestSlot", "ShirtSlot", "TabardSlot", "WristSlot",
    "HandsSlot", "WaistSlot", "LegsSlot", "FeetSlot", "Finger0Slot", "Finger1Slot", "Trinket0Slot", "Trinket1Slot",
    "MainHandSlot", "SecondaryHandSlot", "RangedSlot"
}

local SLOT_SPANISH_NAMES = {
    HeadSlot = "Cabeza",
    NeckSlot = "Cuello",
    ShoulderSlot = "Hombros",
    BackSlot = "Espalda",
    ChestSlot = "Pecho",
    ShirtSlot = "Camisa",
    TabardSlot = "Tabardo",
    WristSlot = "Muñecas",
    HandsSlot = "Manos",
    WaistSlot = "Cintura",
    LegsSlot = "Piernas",
    FeetSlot = "Pies",
    Finger0Slot = "Anillo 1",
    Finger1Slot = "Anillo 2",
    Trinket0Slot = "Abalorio 1",
    Trinket1Slot = "Abalorio 2",
    MainHandSlot = "Mano derecha",
    SecondaryHandSlot = "Mano izquierda",
    RangedSlot = "A distancia / Reliquia",
}

local SLOT_INVTYPES = {
    HeadSlot = { INVTYPE_HEAD = true },
    NeckSlot = { INVTYPE_NECK = true },
    ShoulderSlot = { INVTYPE_SHOULDER = true },
    BackSlot = { INVTYPE_CLOAK = true },
    ChestSlot = { INVTYPE_CHEST = true, INVTYPE_ROBE = true },
    ShirtSlot = { INVTYPE_BODY = true },
    TabardSlot = { INVTYPE_TABARD = true },
    WristSlot = { INVTYPE_WRIST = true },
    HandsSlot = { INVTYPE_HAND = true },
    WaistSlot = { INVTYPE_WAIST = true },
    LegsSlot = { INVTYPE_LEGS = true },
    FeetSlot = { INVTYPE_FEET = true },
    Finger0Slot = { INVTYPE_FINGER = true },
    Finger1Slot = { INVTYPE_FINGER = true },
    Trinket0Slot = { INVTYPE_TRINKET = true },
    Trinket1Slot = { INVTYPE_TRINKET = true },
    MainHandSlot = { INVTYPE_WEAPON = true, INVTYPE_2HWEAPON = true, INVTYPE_WEAPONMAINHAND = true },
    SecondaryHandSlot = { INVTYPE_WEAPON = true, INVTYPE_WEAPONOFFHAND = true, INVTYPE_SHIELD = true, INVTYPE_HOLDABLE = true },
    RangedSlot = { INVTYPE_RANGED = true, INVTYPE_RANGEDRIGHT = true, INVTYPE_THROWN = true, INVTYPE_RELIC = true },
}

local function PiezaEncajaEnSlot(slotName, equipLoc)
    if not slotName or not equipLoc or equipLoc == "" then return false end
    local valid = SLOT_INVTYPES[slotName]
    if valid and valid[equipLoc] then return true end
    if slotName == "SecondaryHandSlot" and equipLoc == "INVTYPE_2HWEAPON" then
        if IsSpellKnown and IsSpellKnown(46917) then
            return true
        end
    end
    return false
end

local pdSlotMatchCounts = {}
local function ContarPiezasEnBolsaPorSlot()
    wipe(pdSlotMatchCounts)
    if not GetItemInfo then return end
    local knowTitansGrip = IsSpellKnown and IsSpellKnown(46917)
    for _, bag in ipairs(mainBagsList) do
        local numSlots = GetContainerNumSlots(bag) or 0
        for slot = 1, numSlots do
            local link = GetContainerItemLink and GetContainerItemLink(bag, slot)
            if link then
                local name, _, _, _, _, _, _, _, equipLoc = GetItemInfo(link)
                if name and equipLoc and equipLoc ~= "" then
                    for _, sName in ipairs(equipSlots) do
                        local valid = SLOT_INVTYPES[sName]
                        if (valid and valid[equipLoc])
                            or (sName == "SecondaryHandSlot" and equipLoc == "INVTYPE_2HWEAPON" and knowTitansGrip) then
                            pdSlotMatchCounts[sName] = (pdSlotMatchCounts[sName] or 0) + 1
                        end
                    end
                end
            end
        end
    end
    wardrobeDirty = false
end

local function ObtenerPiezasEnBolsaParaSlot(slotName)
    local lista = {}
    if not slotName then return lista end
    for _, bag in ipairs(mainBagsList) do
        local numSlots = GetContainerNumSlots(bag) or 0
        for slot = 1, numSlots do
            local link = GetContainerItemLink and GetContainerItemLink(bag, slot)
            if link and GetItemInfo then
                local name, _, quality, iLevel, reqLevel, itemType, itemSubType, _, equipLoc, texture = GetItemInfo(link)
                if name and PiezaEncajaEnSlot(slotName, equipLoc) then
                    lista[#lista + 1] = {
                        bag = bag,
                        slot = slot,
                        link = link,
                        name = name,
                        quality = quality or 1,
                        iLevel = iLevel or 0,
                        reqLevel = reqLevel or 0,
                        itemSubType = itemSubType or "",
                        texture = texture or GetContainerItemInfo(bag, slot),
                    }
                end
            end
        end
    end
    table.sort(lista, function(a, b)
        if a.quality ~= b.quality then return a.quality > b.quality end
        if a.iLevel ~= b.iLevel then return a.iLevel > b.iLevel end
        return a.name < b.name
    end)
    return lista
end

local function GuardarCursorEnBolsaLibre()
    if not (CursorHasItem and CursorHasItem()) then return false end
    for _, bag in ipairs(mainBagsList) do
        if GetContainerNumFreeSlots then
            local freeSlots, bagFam = GetContainerNumFreeSlots(bag)
            if freeSlots and freeSlots > 0 and (not bagFam or bagFam == 0) then
                if bag == 0 then
                    PutItemInBackpack()
                else
                    PutItemInBag(ContainerIDToInventoryID(bag))
                end
                return true
            end
        end
    end
    PutItemInBackpack()
    return true
end

local UnifiedWardrobeBagPanel = CrearPanelOscuro(frame, "UnifiedWardrobeBagPanel")
UnifiedWardrobeBagPanel:SetWidth(wardrobeBagPanelW)
UnifiedWardrobeBagPanel:SetHeight(pdHeight)
UnifiedWardrobeBagPanel:Hide()

local wardrobeSlotIcon = CrearIconoCabecera(UnifiedWardrobeBagPanel, 30, "Interface\\PaperDoll\\UI-PaperDoll-Slot-Chest")
wardrobeSlotIcon:SetPoint("TOPLEFT", UnifiedWardrobeBagPanel, "TOPLEFT", 12, -10)

local wardrobeBagTitle = UnifiedWardrobeBagPanel:CreateFontString(nil, "OVERLAY")
C.SetOutlineFont(wardrobeBagTitle, 13)
wardrobeBagTitle:SetPoint("TOPLEFT", wardrobeSlotIcon, "TOPRIGHT", 8, -1)
wardrobeBagTitle:SetPoint("RIGHT", UnifiedWardrobeBagPanel, "RIGHT", -10, 0)
wardrobeBagTitle:SetJustifyH("LEFT")
wardrobeBagTitle:SetTextColor(unpack(ORO_CLARO))
wardrobeBagTitle:SetText("Selecciona una ranura")

local wardrobeBagSub = UnifiedWardrobeBagPanel:CreateFontString(nil, "OVERLAY")
C.SetOutlineFont(wardrobeBagSub, 11)
wardrobeBagSub:SetPoint("TOPLEFT", wardrobeBagTitle, "BOTTOMLEFT", 0, -2)
wardrobeBagSub:SetTextColor(unpack(TEXTO_SUAVE))
wardrobeBagSub:SetText("Toca un slot para ver equipo en bolsa")

local wardrobeSep = UnifiedWardrobeBagPanel:CreateTexture(nil, "ARTWORK")
wardrobeSep:SetTexture("Interface\\Buttons\\WHITE8X8")
wardrobeSep:SetVertexColor(0.55, 0.42, 0.20, 0.45)
wardrobeSep:SetPoint("TOPLEFT", UnifiedWardrobeBagPanel, "TOPLEFT", 12, -48)
wardrobeSep:SetPoint("TOPRIGHT", UnifiedWardrobeBagPanel, "TOPRIGHT", -12, -48)
wardrobeSep:SetHeight(1)

local btnUnequipSlot = CrearBotonCapri(UnifiedWardrobeBagPanel, "Desequipar ranura", wardrobeBagPanelW - 24, 26, false)
btnUnequipSlot:SetPoint("BOTTOMLEFT", UnifiedWardrobeBagPanel, "BOTTOMLEFT", 12, 10)
btnUnequipSlot:Hide()

local wardrobeEmptyMsg = UnifiedWardrobeBagPanel:CreateFontString(nil, "OVERLAY")
C.SetOutlineFont(wardrobeEmptyMsg, 12)
wardrobeEmptyMsg:SetPoint("TOPLEFT", UnifiedWardrobeBagPanel, "TOPLEFT", 14, -64)
wardrobeEmptyMsg:SetPoint("TOPRIGHT", UnifiedWardrobeBagPanel, "TOPRIGHT", -14, -64)
wardrobeEmptyMsg:SetJustifyH("CENTER")
wardrobeEmptyMsg:SetTextColor(unpack(TEXTO_SUAVE))
wardrobeEmptyMsg:SetText("No tienes piezas compatibles en tus bolsas para esta ranura.")

local MAX_WARDROBE_ROWS = 7
local wardrobeItemRows = {}

for idx = 1, MAX_WARDROBE_ROWS do
    local row = CreateFrame("Button", "UnifiedWardrobeBagRow" .. idx, UnifiedWardrobeBagPanel)
    row:SetSize(wardrobeBagPanelW - 24, 38)
    row:SetPoint("TOPLEFT", UnifiedWardrobeBagPanel, "TOPLEFT", 12, -56 - (idx - 1) * 41)
    row:SetBackdrop({ bgFile = "Interface\\ChatFrame\\ChatFrameBackground" })
    row:SetBackdropColor(0.06, 0.045, 0.03, 0.92)
    row.borde = BordeFino(row, 0.48, 0.38, 0.20, 0.85)
    row:RegisterForClicks("LeftButtonUp", "RightButtonUp")

    local hl = row:CreateTexture(nil, "HIGHLIGHT")
    hl:SetTexture("Interface\\Buttons\\WHITE8X8")
    hl:SetVertexColor(1, 0.84, 0.40, 0.14)
    hl:SetAllPoints()

    row.icon = row:CreateTexture(nil, "ARTWORK")
    row.icon:SetSize(30, 30)
    row.icon:SetPoint("LEFT", row, "LEFT", 5, 0)
    row.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)

    row.iconBorder = CreateFrame("Frame", nil, row)
    row.iconBorder:SetPoint("TOPLEFT", row.icon, "TOPLEFT", -1, 1)
    row.iconBorder:SetPoint("BOTTOMRIGHT", row.icon, "BOTTOMRIGHT", 1, -1)
    row.iconBorder.borde = BordeFino(row.iconBorder, 0.65, 0.50, 0.25, 0.95)

    row.nameText = row:CreateFontString(nil, "OVERLAY")
    C.SetOutlineFont(row.nameText, 11)
    row.nameText:SetPoint("TOPLEFT", row.icon, "TOPRIGHT", 7, -2)
    row.nameText:SetPoint("RIGHT", row, "RIGHT", -6, 0)
    row.nameText:SetJustifyH("LEFT")

    row.subText = row:CreateFontString(nil, "OVERLAY")
    C.SetOutlineFont(row.subText, 10)
    row.subText:SetPoint("BOTTOMLEFT", row.icon, "BOTTOMRIGHT", 7, 2)
    row.subText:SetPoint("RIGHT", row, "RIGHT", -6, 0)
    row.subText:SetJustifyH("LEFT")
    row.subText:SetTextColor(unpack(TEXTO_SUAVE))

    row:SetScript("OnEnter", function(self)
        if self.bag ~= nil and self.slot ~= nil then
            GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
            GameTooltip:SetBagItem(self.bag, self.slot)
            if GameTooltip_ShowCompareItem then
                GameTooltip_ShowCompareItem()
            end
            GameTooltip:Show()
        end
    end)

    row:SetScript("OnLeave", function()
        GameTooltip:Hide()
    end)

    row:SetScript("OnClick", function(self)
        if RaiseBagWindow then RaiseBagWindow() end
        if not (self.bag ~= nil and self.slot ~= nil and selectedEquipSlotId) then return end
        if CursorHasItem and CursorHasItem() then
            ClearCursor()
        end
        PickupContainerItem(self.bag, self.slot)
        if CursorHasItem and CursorHasItem() then
            PickupInventoryItem(selectedEquipSlotId)
        end
    end)

    row:Hide()
    wardrobeItemRows[idx] = row
end

btnUnequipSlot:SetScript("OnClick", function()
    if RaiseBagWindow then RaiseBagWindow() end
    if not selectedEquipSlotId then return end
    if InCombatLockdown and InCombatLockdown() then
        bagStatusText:SetText("No puedes desequipar en combate")
        bagStatusText:SetTextColor(1, 0.4, 0.4)
        return
    end
    if not GetInventoryItemTexture("player", selectedEquipSlotId) then return end
    ClearCursor()
    PickupInventoryItem(selectedEquipSlotId)
    if CursorHasItem and CursorHasItem() then
        GuardarCursorEnBolsaLibre()
    end
end)

local bottomWeaponsW = (pdSlotSize * 3) + (pdSpacing * 2)
local bottomWeaponsStartX = math.floor((pdWidth - bottomWeaponsW) / 2)

for i, slotName in ipairs(equipSlots) do
    local slotId, emptyTexture = GetInventorySlotInfo(slotName)

    local btn = CreateFrame("Button", "CapriPDSlot" .. slotId, UnifiedPaperDollPanel)
    btn:SetFrameLevel(UnifiedPaperDollPanel:GetFrameLevel() + 3)
    btn:SetWidth(pdSlotSize)
    btn:SetHeight(pdSlotSize)
    btn.capriSlotId = slotId
    btn.capriSlotName = slotName
    btn.capriEmptyTex = emptyTexture

    local bg = btn:CreateTexture(nil, "BACKGROUND")
    bg:SetAllPoints()
    bg:SetTexture(emptyTexture)

    btn.icon = btn:CreateTexture(nil, "ARTWORK")
    btn.icon:SetAllPoints()

    local border = btn:CreateTexture(nil, "OVERLAY")
    border:SetTexture("Interface\\Buttons\\UI-Quickslot2")
    border:SetWidth(pdSlotSize * 1.6)
    border:SetHeight(pdSlotSize * 1.6)
    border:SetPoint("CENTER", 0, 0)

    local rBorder = btn:CreateTexture(nil, "OVERLAY")
    rBorder:SetTexture("Interface\\Buttons\\UI-ActionButton-Border")
    rBorder:SetBlendMode("ADD")
    rBorder:SetWidth(pdSlotSize * 1.8)
    rBorder:SetHeight(pdSlotSize * 1.8)
    rBorder:SetPoint("CENTER", 0, 0)
    rBorder:Hide()
    btn.rarityBorder = rBorder

    btn.selGlow = BordeFino(btn, 1.0, 0.86, 0.36, 1)
    for _, t in ipairs(btn.selGlow) do t:Hide() end

    local bagCountText = btn:CreateFontString(nil, "OVERLAY")
    C.SetOutlineFont(bagCountText, 10)
    bagCountText:SetPoint("TOPRIGHT", btn, "TOPRIGHT", -1, -1)
    bagCountText:SetTextColor(unpack(ORO_CLARO))
    btn.bagCountText = bagCountText

    local durText = btn:CreateFontString(nil, "OVERLAY")
    C.SetOutlineFont(durText, 10)
    durText:SetPoint("BOTTOM", btn, "BOTTOM", 0, -3)
    btn.durability = durText

    if i <= 8 then
        btn:SetPoint("TOPLEFT", UnifiedPaperDollPanel, "TOPLEFT", 14, -14 - (i - 1) * (pdSlotSize + pdSpacing))
    elseif i <= 16 then
        btn:SetPoint("TOPRIGHT", UnifiedPaperDollPanel, "TOPRIGHT", -14, -14 - (i - 9) * (pdSlotSize + pdSpacing))
    else
        local bottomIndex = i - 16
        btn:SetPoint("BOTTOMLEFT", UnifiedPaperDollPanel, "BOTTOMLEFT",
            bottomWeaponsStartX + (bottomIndex - 1) * (pdSlotSize + pdSpacing), 12)
    end

    btn:RegisterEvent("UNIT_INVENTORY_CHANGED")
    btn:RegisterEvent("UPDATE_INVENTORY_DURABILITY")
    btn:SetScript("OnEvent", function(self, event, unit)
        if event == "UNIT_INVENTORY_CHANGED" and unit ~= "player" then return end
        if not UnifiedPaperDollPanel:IsVisible() then
            wardrobeDirty = true
            return
        end
        if event == "UNIT_INVENTORY_CHANGED" then
            wardrobeDirty = true
        end
        self:Update(event == "UPDATE_INVENTORY_DURABILITY")
        if wardrobePage and selectedEquipSlotId == slotId and ActualizarVestuarioBolsa then
            ActualizarVestuarioBolsa()
        end
    end)

    btn.Update = function(self, skipCount)
        local texture = GetInventoryItemTexture("player", slotId)
        if texture then
            self.icon:SetTexture(texture)
            self.icon:Show()

            local quality = GetInventoryItemQuality("player", slotId)
            if quality and quality > 1 then
                local r, g, b = GetItemQualityColor(quality)
                self.rarityBorder:SetVertexColor(r, g, b, 1)
                self.rarityBorder:Show()
            else
                self.rarityBorder:Hide()
            end

            local v1, v2 = GetInventoryItemDurability(slotId)
            if v1 and v2 and v2 > 0 then
                local pct = math.floor((v1 / v2) * 100)
                self.durability:SetText(v1 .. "/" .. v2)
                if pct > 50 then self.durability:SetTextColor(0, 1, 0)
                elseif pct > 20 then self.durability:SetTextColor(1, 1, 0)
                else self.durability:SetTextColor(1, 0, 0) end
            else
                self.durability:SetText("")
            end
        else
            self.icon:Hide()
            self.durability:SetText("")
            self.rarityBorder:Hide()
        end

        if not skipCount and wardrobeDirty then
            ContarPiezasEnBolsaPorSlot()
        end
        local cnt = pdSlotMatchCounts[slotName] or 0
        if cnt > 0 then
            self.bagCountText:SetText("+" .. cnt)
        else
            self.bagCountText:SetText("")
        end

        local seleccionado = (wardrobePage and selectedEquipSlotId == slotId)
        for _, t in ipairs(self.selGlow) do
            if seleccionado then t:Show() else t:Hide() end
        end
    end

    btn:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    btn:RegisterForDrag("LeftButton")
    btn:SetScript("OnDragStart", function(self)
        if RaiseBagWindow then RaiseBagWindow() end
        PickupInventoryItem(slotId)
    end)
    btn:SetScript("OnClick", function(self, button)
        if RaiseBagWindow then RaiseBagWindow() end
        if button == "RightButton" then
            UseInventoryItem(slotId)
            return
        end
        if CursorHasItem and CursorHasItem() then
            PickupInventoryItem(slotId)
            return
        end
        selectedEquipSlotId = slotId
        selectedEquipSlotName = slotName
        if ActualizarVestuarioBolsa then ActualizarVestuarioBolsa() end
    end)
    btn:SetScript("OnReceiveDrag", function()
        PickupInventoryItem(slotId)
    end)
    btn:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        local hasItem = GameTooltip:SetInventoryItem("player", slotId)
        if not hasItem then
            GameTooltip:SetText(SLOT_SPANISH_NAMES[slotName] or _G[string.upper(slotName)] or slotName)
        end
        GameTooltip:AddLine("Clic para ver piezas compatibles de la bolsa.", 0.95, 0.82, 0.42)
        GameTooltip:Show()
    end)
    btn:SetScript("OnLeave", function() GameTooltip:Hide() end)
end

ActualizarVestuarioBolsa = function()
    ContarPiezasEnBolsaPorSlot()
    for _, sName in ipairs(equipSlots) do
        local sId = GetInventorySlotInfo(sName)
        local b = _G["CapriPDSlot" .. sId]
        if b and b.Update then b:Update(true) end
    end

    if not selectedEquipSlotId or not selectedEquipSlotName then
        selectedEquipSlotName = "HeadSlot"
        selectedEquipSlotId = GetInventorySlotInfo("HeadSlot")
    end

    local slotBtn = _G["CapriPDSlot" .. selectedEquipSlotId]
    local eqTex = GetInventoryItemTexture("player", selectedEquipSlotId)
    wardrobeSlotIcon.icon:SetTexture(eqTex or (slotBtn and slotBtn.capriEmptyTex) or "Interface\\PaperDoll\\UI-PaperDoll-Slot-Chest")

    local tituloSlot = SLOT_SPANISH_NAMES[selectedEquipSlotName] or selectedEquipSlotName
    wardrobeBagTitle:SetText("Equipo: " .. tituloSlot)

    local piezas = ObtenerPiezasEnBolsaParaSlot(selectedEquipSlotName)
    if #piezas > 0 then
        wardrobeBagSub:SetText(string.format("%d pieza%s en bolsa (clic para equipar)", #piezas, #piezas == 1 and "" or "s"))
        wardrobeEmptyMsg:Hide()
    else
        wardrobeBagSub:SetText("Sin piezas alternativas en bolsa")
        wardrobeEmptyMsg:Show()
    end

    for idx = 1, MAX_WARDROBE_ROWS do
        local row = wardrobeItemRows[idx]
        local item = piezas[idx]
        if item then
            row.bag = item.bag
            row.slot = item.slot
            row.icon:SetTexture(item.texture)
            row.nameText:SetText(item.name)
            local r, g, b = GetItemQualityColor(item.quality or 1)
            row.nameText:SetTextColor(r, g, b)
            ColorearBorde(row.iconBorder.borde, r, g, b, 0.95)
            row.subText:SetText(string.format("Nivel %d · %s", item.iLevel or 0, item.itemSubType or ""))
            row:Show()
        else
            row.bag = nil
            row.slot = nil
            row:Hide()
        end
    end

    if eqTex then
        btnUnequipSlot:Show()
    else
        btnUnequipSlot:Hide()
    end
end

local bagSlotPanelH = 72
local bagSlotPanel = CreateFrame("Frame", "UnifiedBagSlotPanel", frame)
bagSlotPanel:SetWidth(pdWidth)
bagSlotPanel:SetHeight(bagSlotPanelH)
bagSlotPanel:SetBackdrop({ bgFile = "Interface\\ChatFrame\\ChatFrameBackground" })
bagSlotPanel:SetBackdropColor(0.025, 0.018, 0.012, 0.92)
BordeFino(bagSlotPanel, 0.55, 0.42, 0.20, 0.9)
bagSlotPanel:SetFrameLevel(frame:GetFrameLevel() + 2)

local bagSlotHeader = bagSlotPanel:CreateFontString(nil, "OVERLAY")
C.SetOutlineFont(bagSlotHeader, 11)
bagSlotHeader:SetPoint("TOPLEFT", bagSlotPanel, "TOPLEFT", 12, -7)
bagSlotHeader:SetTextColor(unpack(ORO))
bagSlotHeader:SetText("Bolsas equipadas")

UnifiedProfSlots = {}

-- Panel de profesiones con iconos (como el rail de la ventana de profesiones)
local PROF_MAIN_H = 80
local PROF_SEC_H = 80

UnifiedProfMainPanel = CreateFrame("Frame", "UnifiedProfMainPanel", frame)
UnifiedProfMainPanel:SetWidth(pdWidth)
UnifiedProfMainPanel:SetHeight(PROF_MAIN_H)
UnifiedProfMainPanel:SetBackdrop({ bgFile = "Interface\\ChatFrame\\ChatFrameBackground" })
UnifiedProfMainPanel:SetBackdropColor(0.025, 0.018, 0.012, 0.92)
BordeFino(UnifiedProfMainPanel, 0.55, 0.42, 0.20, 0.9)
UnifiedProfMainPanel:SetFrameLevel(frame:GetFrameLevel() + 2)
UnifiedProfMainPanel:Hide()

local headerMain = UnifiedProfMainPanel:CreateFontString(nil, "OVERLAY")
C.SetOutlineFont(headerMain, 11)
headerMain:SetPoint("TOPLEFT", UnifiedProfMainPanel, "TOPLEFT", 12, -9)
headerMain:SetText("Profesiones principales")
headerMain:SetTextColor(unpack(ORO))

UnifiedProfSecPanel = CreateFrame("Frame", "UnifiedProfSecPanel", frame)
UnifiedProfSecPanel:SetWidth(pdWidth)
UnifiedProfSecPanel:SetHeight(PROF_SEC_H)
UnifiedProfSecPanel:SetBackdrop({ bgFile = "Interface\\ChatFrame\\ChatFrameBackground" })
UnifiedProfSecPanel:SetBackdropColor(0.025, 0.018, 0.012, 0.92)
BordeFino(UnifiedProfSecPanel, 0.55, 0.42, 0.20, 0.9)
UnifiedProfSecPanel:SetFrameLevel(frame:GetFrameLevel() + 2)
UnifiedProfSecPanel:Hide()

local headerSec = UnifiedProfSecPanel:CreateFontString(nil, "OVERLAY")
C.SetOutlineFont(headerSec, 11)
headerSec:SetPoint("TOPLEFT", UnifiedProfSecPanel, "TOPLEFT", 12, -9)
headerSec:SetText("Profesiones secundarias")
headerSec:SetTextColor(unpack(ORO))

local function CrearLineaSeparadora(panel, y)
    local linea = panel:CreateTexture(nil, "ARTWORK")
    linea:SetTexture("Interface\\Buttons\\WHITE8X8")
    linea:SetVertexColor(0.55, 0.42, 0.20, 0.45)
    linea:SetPoint("TOPLEFT", panel, "TOPLEFT", 12, y)
    linea:SetPoint("TOPRIGHT", panel, "TOPRIGHT", -12, y)
    linea:SetHeight(1)
end

CrearLineaSeparadora(UnifiedProfMainPanel, -24)
CrearLineaSeparadora(UnifiedProfSecPanel, -24)

-- Rail vertical de profesiones, pegado al borde izquierdo de la ventana
-- (mismo concepto que el rail de la ventana de recetas).
local PROF_RAIL_W = 66
local PROF_RAIL_H = 254
local profRail = CreateFrame("Frame", "UnifiedProfRail", frame)
profRail:SetSize(PROF_RAIL_W, PROF_RAIL_H)
profRail:SetFrameLevel(frame:GetFrameLevel() + 2)
profRail:SetBackdrop({ bgFile = BAG_MEDIA .. "bolsa_solapa_cuerpo", tile = true, tileSize = 64 })
profRail:SetBackdropColor(1, 1, 1, 1)
local bordeRail = CrearBorde9(profRail, BAG_MEDIA .. "bolsa_solapa_borde", 64, 16)
ColocarBorde9(bordeRail, PROF_RAIL_W, PROF_RAIL_H, 16)
profRail:Hide()

-- Rail vertical de bolsas equipadas (a la izquierda del rail de profesiones).
local BAG_RAIL_W = 66
local BAG_RAIL_H = 254
local bagRail = CreateFrame("Frame", "UnifiedBagRail", frame)
bagRail:SetSize(BAG_RAIL_W, BAG_RAIL_H)
bagRail:SetFrameLevel(frame:GetFrameLevel() + 2)
bagRail:SetBackdrop({ bgFile = BAG_MEDIA .. "bolsa_solapa_cuerpo", tile = true, tileSize = 64 })
bagRail:SetBackdropColor(1, 1, 1, 1)
local bordeBagRail = CrearBorde9(bagRail, BAG_MEDIA .. "bolsa_solapa_borde", 64, 16)
ColocarBorde9(bordeBagRail, BAG_RAIL_W, BAG_RAIL_H, 16)
bagRail:Hide()

-- Iconos de profesion (mismo lenguaje visual que el rail de recetas): boton
-- cuadrado con borde, icono del hechizo y el rango en la esquina.
local PROF_ICON = 42
local PROF_GAP = 4

-- Datos de la profesion desde el registro de recetas: icono real, hechizo a
-- lanzar y si tiene ventana propia. El registro ya incluye alias como
-- Mineria/Fundicion y Smelting, asi que el icono siempre es el correcto.
local function DatosProfesion(nombre)
    local R = C and C.RecetasMod
    if not nombre or not R or not R.PROFESIONES then return nil end
    for _, def in ipairs(R.PROFESIONES) do
        for _, n in ipairs(def.nombres or {}) do
            if n == nombre then return def end
        end
    end
    return nil
end

-- Icono del hechizo de la profesion tal como lo muestra el libro de hechizos
-- (por ejemplo Desollar). GetSpellInfo no lo devuelve porque es una linea de
-- habilidad, asi que se busca por nombre en el libro.
local function IconoDesdeLibro(nombres)
    if not nombres or not GetSpellName or not GetSpellTexture then return nil end
    if type(nombres) == "string" then nombres = { nombres } end
    local bookType = BOOKTYPE_SPELL or "spell"
    for i = 1, 500 do
        local n = GetSpellName(i, bookType)
        if not n then break end
        for _, buscado in ipairs(nombres) do
            if n == buscado then
                return GetSpellTexture(i, bookType)
            end
        end
    end
    return nil
end

-- Barra azul de progreso DENTRO del tooltip: se reserva una linea en blanco
-- en la descripcion y la barra se dibuja encima de esa linea, dentro del
-- borde del tooltip.
local PROF_BAR_H = 15
local profTooltip = CreateFrame("Frame", "CapriProfTooltipBar", UIParent)
profTooltip:SetFrameStrata("TOOLTIP")
profTooltip:SetHeight(PROF_BAR_H)
profTooltip:SetBackdrop({ bgFile = "Interface\\Buttons\\WHITE8X8" })
profTooltip:SetBackdropColor(0.03, 0.05, 0.10, 1)
profTooltip:Hide()

profTooltip.fill = profTooltip:CreateTexture(nil, "ARTWORK")
profTooltip.fill:SetTexture("Interface\\Buttons\\WHITE8X8")
profTooltip.fill:SetVertexColor(0.22, 0.52, 1.0, 1)
profTooltip.fill:SetPoint("TOPLEFT", 1, -1)
profTooltip.fill:SetPoint("BOTTOMLEFT", 1, 1)
profTooltip.fill:SetWidth(1)

profTooltip.texto = profTooltip:CreateFontString(nil, "OVERLAY")
C.SetOutlineFont(profTooltip.texto, 10)
profTooltip.texto:SetPoint("CENTER", profTooltip, "CENTER", 0, 0)
profTooltip.texto:SetTextColor(1, 1, 1)
profTooltip.texto:SetText("")

local function MostrarTooltipProfesion(btn)
    if not btn then
        profTooltip:Hide()
        return
    end

    local nombre = btn.profNombre or btn.skillName
    GameTooltip:SetOwner(btn, "ANCHOR_RIGHT")
    if not nombre then
        GameTooltip:SetText("Sin aprender", 0.60, 0.60, 0.60)
        GameTooltip:AddLine("Aprende esta profesión.", 0.78, 0.78, 0.72, true)
        GameTooltip:Show()
        profTooltip:Hide()
        return
    end

    GameTooltip:SetText(nombre, 1, 0.82, 0.30)
    -- Linea reservada (espacios en negro) que fija el ancho del tooltip y
    -- deja el hueco donde se dibuja la barra.
    GameTooltip:AddLine(string.rep(" ", 52), 0, 0, 0, false)
    if btn.profConVentana == false then
        GameTooltip:AddLine("Sin ventana propia · Solo informativa.", 0.80, 0.80, 0.76, true)
    else
        GameTooltip:AddLine("Toca para abrir su ventana.", 0.80, 0.80, 0.76, true)
    end
    GameTooltip:Show()

    local rango = tonumber(btn.profRank) or 0
    local maximo = tonumber(btn.profMax) or 0
    local frac = 0
    if maximo > 0 then
        frac = math.min(1, rango / maximo)
    end

    profTooltip:SetFrameLevel((GameTooltip:GetFrameLevel() or 1) + 5)
    profTooltip:ClearAllPoints()
    local linea = _G["GameTooltipTextLeft2"]
    if linea then
        profTooltip:SetPoint("TOPLEFT", linea, "TOPLEFT", 0, 2)
        profTooltip:SetPoint("TOPRIGHT", linea, "TOPRIGHT", 0, 2)
    else
        profTooltip:SetPoint("TOPLEFT", GameTooltip, "TOPLEFT", 14, -30)
        profTooltip:SetWidth(180)
    end
    profTooltip:SetHeight(PROF_BAR_H)
    profTooltip:Show()

    local ancho = profTooltip:GetWidth() or 0
    if ancho <= 0 then ancho = 180 end
    profTooltip.fill:SetWidth(math.max(1, (ancho - 2) * frac))
    if maximo > 0 then
        profTooltip.texto:SetText(string.format("%d / %d  (%d%%)", rango, maximo,
            math.floor(frac * 100 + 0.5)))
    else
        profTooltip.texto:SetText(tostring(rango))
    end
end

local function OcultarTooltipProfesion()
    profTooltip:Hide()
    GameTooltip:Hide()
end

if not profTooltip.hookHecho then
    profTooltip.hookHecho = true
    if frame and frame.HookScript then
        frame:HookScript("OnHide", OcultarTooltipProfesion)
    end
end

local function CreateProfSlot(index, yOffset)
    local pBtn = CreateFrame("Button", nil, profRail)
    pBtn:SetSize(PROF_ICON, PROF_ICON)
    pBtn:SetPoint("TOPLEFT", profRail, "TOPLEFT", 12, yOffset)

    local hl = pBtn:CreateTexture(nil, "HIGHLIGHT")
    hl:SetTexture("Interface\\Buttons\\WHITE8X8")
    hl:SetVertexColor(1, 0.85, 0.45, 0.16)
    hl:SetAllPoints()

    local icon = pBtn:CreateTexture(nil, "ARTWORK")
    icon:SetPoint("TOPLEFT", pBtn, "TOPLEFT", 2, -2)
    icon:SetPoint("BOTTOMRIGHT", pBtn, "BOTTOMRIGHT", -2, 2)
    icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)

    local borde = BordeFino(pBtn, 0.55, 0.42, 0.20, 0.95)

    local rank = pBtn:CreateFontString(nil, "OVERLAY")
    C.SetOutlineFont(rank, 9)
    rank:SetPoint("BOTTOMRIGHT", pBtn, "BOTTOMRIGHT", -3, 3)
    rank:SetTextColor(1, 1, 1)

    pBtn:SetScript("OnClick", function(self)
        -- Las profesiones sin ventana (Pesca) son solo informativas: no abren
        -- ni lanzan nada, solo muestran el icono y el rango.
        if self.profConVentana == false then return end
        local spellToCast = self.hechizo or self.skillName
        if not spellToCast then return end
        CastSpellByName(spellToCast)
    end)

    pBtn:SetScript("OnEnter", function(self)
        MostrarTooltipProfesion(self)
    end)
    pBtn:SetScript("OnLeave", OcultarTooltipProfesion)

    UnifiedProfSlots[index] = { btn = pBtn, icon = icon, text = rank, borde = borde }
end

CreateProfSlot(1, -10)
CreateProfSlot(2, -56)
CreateProfSlot(3, -106)
CreateProfSlot(4, -152)
CreateProfSlot(5, -198)

-- Separador entre profesiones principales y secundarias.
local railSep = profRail:CreateTexture(nil, "ARTWORK")
railSep:SetTexture("Interface\\Buttons\\WHITE8X8")
railSep:SetVertexColor(0.55, 0.42, 0.20, 0.45)
railSep:SetPoint("TOPLEFT", profRail, "TOPLEFT", 10, -100)
railSep:SetPoint("TOPRIGHT", profRail, "TOPRIGHT", -10, -100)
railSep:SetHeight(1)

local profPrimary1 = {}
local profPrimary2 = {}
local profFa = {}
local profCook = {}
local profFish = {}

local function ApplyProfData(slotIndex, data, defaultName, defaultIcon)
    local slot = UnifiedProfSlots[slotIndex]
    if not slot then return end
    if data and data.name then
        local def = DatosProfesion(data.name)
        local hechizo = (def and def.hechizo and def.hechizo[data.name]) or data.name
        local conVentana = not (def and def.conVentana == false)

        -- El icono debe ser el del hechizo real de la profesion (el que abre
        -- su ventana): para Mineria el hechizo es Fundicion, y su icono no es
        -- el pico de mineria. Solo si el cliente no tiene ese hechizo se usa
        -- el icono del registro o el de por defecto.
        local icono = select(3, GetSpellInfo(hechizo))
        if not icono then
            -- Se buscan todos los alias conocidos en el libro de hechizos:
            -- la habilidad se llama "Desollar" pero el hechizo "Desuello".
            local buscar = { hechizo, data.name }
            if def then
                for _, n in ipairs(def.nombres or {}) do
                    buscar[#buscar + 1] = n
                end
            end
            icono = IconoDesdeLibro(buscar)
        end
        if not icono then icono = select(3, GetSpellInfo(data.name)) end
        if not icono and def then icono = def.icono end
        icono = icono or defaultIcon

        slot.btn.skillName = data.name
        slot.btn.profNombre = data.name
        slot.btn.profRank = data.rank
        slot.btn.profMax = data.max
        slot.btn.hechizo = hechizo
        slot.btn.profConVentana = conVentana
        slot.icon:SetTexture(icono)
        slot.text:SetText(tostring(data.rank or ""))
        slot.text:SetTextColor(unpack(VERDE))
        if slot.borde then ColorearBorde(slot.borde, 0.55, 0.42, 0.20, 0.95) end
        if slot.icon.SetDesaturated then slot.icon:SetDesaturated(false) end
        -- Todas las profesiones responden al raton, tambien Pesca (no tiene
        -- ventana pero si se puede usar directamente).
        slot.btn:EnableMouse(true)
        if not conVentana and slot.borde then
            ColorearBorde(slot.borde, 0.42, 0.52, 0.40, 0.85)
        end
    else
        slot.btn.skillName = nil
        slot.btn.profNombre = nil
        slot.btn.profRank = nil
        slot.btn.profMax = nil
        slot.btn.hechizo = nil
        slot.btn.profConVentana = nil
        slot.icon:SetTexture(defaultIcon)
        slot.text:SetText("")
        if slot.borde then ColorearBorde(slot.borde, 0.30, 0.26, 0.20, 0.55) end
        if slot.icon.SetDesaturated then slot.icon:SetDesaturated(true) end
        slot.btn:EnableMouse(true)
    end
end

local function UpdateProfSlots()
    profDirty = false
    profPrimary1.name = nil
    profPrimary2.name = nil
    profFa.name = nil
    profCook.name = nil
    profFish.name = nil

    for i = 1, GetNumSkillLines() do
        local skillName, header, _, skillRank, _, _, skillMaxRank, isAbandonable = GetSkillLineInfo(i)
        if not header then
            if isAbandonable then
                local dst = not profPrimary1.name and profPrimary1 or (not profPrimary2.name and profPrimary2 or nil)
                if dst then
                    dst.name = skillName
                    dst.rank = skillRank
                    dst.max = skillMaxRank
                end
            elseif skillName == "First Aid" or skillName == "Primeros auxilios" then
                profFa.name, profFa.rank, profFa.max = skillName, skillRank, skillMaxRank
            elseif skillName == "Cooking" or skillName == "Cocina" then
                profCook.name, profCook.rank, profCook.max = skillName, skillRank, skillMaxRank
            elseif skillName == "Fishing" or skillName == "Pesca" then
                profFish.name, profFish.rank, profFish.max = skillName, skillRank, skillMaxRank
            end
        end
    end

    ApplyProfData(1, profPrimary1, "Profesión 1", "Interface\\Icons\\INV_Scroll_03")
    ApplyProfData(2, profPrimary2, "Profesión 2", "Interface\\Icons\\INV_Scroll_03")
    ApplyProfData(3, profFa, "Primeros Aux.", "Interface\\Icons\\Spell_Holy_SealOfSacrifice")
    ApplyProfData(4, profCook, "Cocina", "Interface\\Icons\\INV_Misc_Food_15")
    ApplyProfData(5, profFish, "Pesca", "Interface\\Icons\\Trade_Fishing")
end

UnifiedProfMainPanel:RegisterEvent("SKILL_LINES_CHANGED")
UnifiedProfMainPanel:SetScript("OnEvent", function()
    profDirty = true
    if UnifiedProfMainPanel:IsVisible() then UpdateProfSlots() end
end)

local function SetBagStrata(strata)
    if currentBagStrata == strata and frame and frame:GetFrameStrata() == strata then
        if _G.CapriSyncBagSlots then _G.CapriSyncBagSlots() end
        return
    end
    currentBagStrata = strata

    if frame then frame:SetFrameStrata(strata) end
    if bagSlotPanel then bagSlotPanel:SetFrameStrata(strata) end
    if bagFlap then bagFlap:SetFrameStrata(strata) end
    if bagToolBar then bagToolBar:SetFrameStrata(strata) end
    if bagGridPanel then bagGridPanel:SetFrameStrata(strata) end
    if bagFooterPanel then bagFooterPanel:SetFrameStrata(strata) end
    if S.actionBar then S.actionBar:SetFrameStrata(strata) end
    if bagMoneyPlaque then bagMoneyPlaque:SetFrameStrata(strata) end
    if UnifiedPaperDollPanel then UnifiedPaperDollPanel:SetFrameStrata(strata) end
    if UnifiedWardrobeBagPanel then UnifiedWardrobeBagPanel:SetFrameStrata(strata) end
    if DE.panel then DE.panel:SetFrameStrata(strata) end
    if DE.btnCast and DE.btnCast:IsShown() and not (InCombatLockdown and InCombatLockdown()) then
        DE.btnCast:SetFrameStrata(strata)
    end
    if UnifiedProfMainPanel then UnifiedProfMainPanel:SetFrameStrata(strata) end
    if UnifiedProfSecPanel then UnifiedProfSecPanel:SetFrameStrata(strata) end
    if profRail then profRail:SetFrameStrata(strata) end
    if bagRail then bagRail:SetFrameStrata(strata) end

    for _, bag in ipairs(mainBagsList) do
        local list = CapriHighlightRegistry[bag]
        if list then
            for _, b in ipairs(list) do
                if b then b:SetFrameStrata(strata) end
            end
        end
    end
    local listaKr = CapriHighlightRegistry[KEYRING_ID]
    if listaKr then
        for _, b in ipairs(listaKr) do
            if b then b:SetFrameStrata(strata) end
        end
    end

    for i = 0, 4 do
        local c = _G["UnifiedBagSideClone" .. i]
        if c then c:SetFrameStrata(strata) end
    end

    if _G.CapriSyncBagSlots then _G.CapriSyncBagSlots() end

    if C and type(C.BankSetStrata) == "function" then
        pcall(C.BankSetStrata, strata)
    end

    if not (C and type(C.AlFrente) == "function") then
        local vkb = _G.AndroidTouchKeyboard
        if vkb then
            if strata == "DIALOG" then vkb:SetFrameStrata("HIGH")
            elseif strata == "HIGH" then vkb:SetFrameStrata("FULLSCREEN_DIALOG") end
        end
    end
end

_G.CapriSetBagStrata = SetBagStrata
local vkbHooked = false

local function TryHookVKB()
    if vkbHooked then return end
    local vkb = _G.AndroidTouchKeyboard
    if not vkb then return end
    vkbHooked = true

    local function BagBelow()
        if C and type(C.AlFrente) == "function" then
            pcall(C.AlFrente, vkb)
        else
            SetBagStrata("HIGH")
        end
    end
    vkb:HookScript("OnShow", BagBelow)
    vkb:HookScript("OnMouseDown", BagBelow)
end

local function LlaveroAbierto()
    for i = 1, 15 do
        local f = _G["ContainerFrame" .. i]
        if f and f:IsVisible() and f:GetID() == KEYRING_ID then
            return true
        end
    end
    return false
end

local function CerrarLlavero()
    if LlaveroAbierto() and orig_ToggleKeyRing then
        pcall(orig_ToggleKeyRing)
    end
end

local function CrearBotonLlavero(contenedor, slot)
    if not contenedor or not contenedor.GetName then return nil end
    local nombre = contenedor:GetName()
    if not nombre then return nil end
    nombre = nombre .. "Item" .. slot
    local b = _G[nombre]
    if not b then
        b = CreateFrame("Button", nombre, contenedor, "ContainerFrameItemButtonTemplate")
        b:SetSize(44, 44)
    end
    -- ContainerFrame_GenerateFrame asigna IDs invertidos a los botones del
    -- llavero; el ID debe quedar alineado con la ranura que dibujamos.
    b:SetID(slot)
    return b
end

local function ActualizarBotonLlavero(b, slot)
    if not b then return end
    local textura, cantidad
    if GetContainerItemInfo then
        textura, cantidad = GetContainerItemInfo(KEYRING_ID, slot)
    end
    if SetItemButtonTexture then SetItemButtonTexture(b, textura) end
    if SetItemButtonCount then SetItemButtonCount(b, cantidad or 0) end
    if b.icon and type(b.icon) ~= "function" and b.icon.SetTexture then
        b.icon:SetTexture(textura)
    end
    if b.Count and type(b.Count) ~= "function" and b.Count.SetText then
        if cantidad and cantidad > 1 then b.Count:SetText(cantidad) else b.Count:SetText("") end
    end
    b.hasItem = textura ~= nil
end

local function OcultarRejillaMochila()
    for _, bag in ipairs(mainBagsList) do
        local lbl = _G["UnifiedBagLabel" .. tostring(bag)]
        local ic = _G["UnifiedBagIcon" .. tostring(bag)]
        local sep = _G["UnifiedBagSep" .. tostring(bag)]
        if lbl then lbl:Hide() end
        if ic then ic:Hide() end
        if sep then sep:Hide() end
        local listaVieja = CapriHighlightRegistry[bag]
        if listaVieja then
            for _, btn in ipairs(listaVieja) do btn:Hide() end
            wipe(listaVieja)
        else
            CapriHighlightRegistry[bag] = {}
        end
    end
    local lbl = _G["UnifiedBagLabelKeyring"]
    local ic = _G["UnifiedBagIconKeyring"]
    local sep = _G["UnifiedBagSepKeyring"]
    if lbl then lbl:Hide() end
    if ic then ic:Hide() end
    if sep then sep:Hide() end
    local listaKr = CapriHighlightRegistry[KEYRING_ID]
    if listaKr then
        for _, btn in ipairs(listaKr) do btn:Hide() end
        wipe(listaKr)
    else
        CapriHighlightRegistry[KEYRING_ID] = {}
    end
end

OrganizeItems = function()
    if not frame:IsVisible() then return end
    if _G.CapriUIState and _G.CapriUIState.dragging and _G.CapriUIState.dragOwner == "bag" then
        updatePending = true
        return
    end

    if bagSearchBox and bagSearchBox.ObtenerQuery then
        bagSearchText = bagSearchBox.ObtenerQuery()
    end

    -- El rail de profesiones solo se muestra en la vista de bolsas.
    if profRail then profRail:Hide() end
    if bagRail then bagRail:Hide() end

    if keyringPage then
        ForceOpenBags(BAG_LISTA_KEYRING)
    end
    ActualizarTecla()
    ActualizarBotonVestuario()
    ActualizarBotonEquipo()
    if _G.CapriActualizarBotonProfesiones then _G.CapriActualizarBotonProfesiones() end
    DE.ActualizarBotonHeader()

    local MIN_HEADER_W = DE.TieneEncantamiento() and 510 or 460
    if S.actionBar then S.actionBar:Show() end

    if DE.activo then
        OcultarRejillaMochila()
        bagToolBar:Hide()
        bagGridPanel:Hide()
        UnifiedPaperDollPanel:Hide()
        UnifiedWardrobeBagPanel:Hide()
        return DE.MostrarVista(MIN_HEADER_W)
    end

    DE.panel:Hide()

    if wardrobePage then
        local wasPaperDollShown = UnifiedPaperDollPanel:IsShown()
        OcultarRejillaMochila()
        bagToolBar:Hide()
        bagGridPanel:Hide()

        local wardrobeTopY = -(BAG_TOP_H + 8)
        UnifiedPaperDollPanel:Show()
        UnifiedPaperDollPanel:ClearAllPoints()
        UnifiedPaperDollPanel:SetPoint("TOPLEFT", frame, "TOPLEFT", BAG_PAD, wardrobeTopY)

        UnifiedWardrobeBagPanel:Show()
        UnifiedWardrobeBagPanel:ClearAllPoints()
        UnifiedWardrobeBagPanel:SetPoint("TOPLEFT", UnifiedPaperDollPanel, "TOPRIGHT", 10, 0)

        ActualizarVestuarioBolsa()

        local piezasAct = ObtenerPiezasEnBolsaParaSlot(selectedEquipSlotName or "HeadSlot")
        bagSubtitle:SetText(string.format("%s · %d pieza%s en bolsa",
            SLOT_SPANISH_NAMES[selectedEquipSlotName or "HeadSlot"] or "Equipo",
            #piezasAct, #piezasAct == 1 and "" or "s"))

        if not bagSorter.TieneMensajeActivo() then
            bagStatusText:SetTextColor(unpack(TEXTO_SUAVE))
            bagStatusText:SetText("Clic en ranura para ver equipo")
        end

        MoneyFrame_Update("UnifiedBagMoneyFrame", GetMoney())

        local contentW = pdWidth + 10 + wardrobeBagPanelW
        local totalW = math.max(MIN_HEADER_W, BAG_PAD + contentW + BAG_PAD)
        local totalH = (BAG_TOP_H + 8) + pdHeight + 8 + S.ACTION_BAR_H + 8 + 36 + BAG_PAD

        frame:SetScale(currentScale)
        frame:SetWidth(totalW)
        frame:SetHeight(totalH)
        LayoutBagSkin()

        if not wasPaperDollShown and UnifiedPaperDollModel and UnifiedPaperDollModel:IsVisible() then
            local rot = UnifiedPaperDollModel:GetFacing() or 0
            UnifiedPaperDollModel:ClearModel()
            UnifiedPaperDollModel:SetUnit("player")
            UnifiedPaperDollModel:SetFacing(rot)
        end
        return
    end

    UnifiedPaperDollPanel:Hide()
    UnifiedWardrobeBagPanel:Hide()
    bagToolBar:Show()
    bagGridPanel:Show()

    local buttonSize = 48
    local gridPad = 10
    local contentTopY = -(BAG_TOP_H + 8 + 38 + 8)
    local startX = BAG_PAD
    local totalLeftHeight = 0

    local lista = keyringPage and BAG_LISTA_KEYRING or mainBagsList

    if keyringPage then
        for _, bag in ipairs(mainBagsList) do
            local lbl = _G["UnifiedBagLabel" .. tostring(bag)]
            local ic = _G["UnifiedBagIcon" .. tostring(bag)]
            local sep = _G["UnifiedBagSep" .. tostring(bag)]
            if lbl then lbl:Hide() end
            if ic then ic:Hide() end
            if sep then sep:Hide() end
            local listaVieja = CapriHighlightRegistry[bag]
            if listaVieja then
                for _, btn in ipairs(listaVieja) do btn:Hide() end
            end
        end
    else
        local lbl = _G["UnifiedBagLabelKeyring"]
        local ic = _G["UnifiedBagIconKeyring"]
        local sep = _G["UnifiedBagSepKeyring"]
        if lbl then lbl:Hide() end
        if ic then ic:Hide() end
        if sep then sep:Hide() end
        local listaVieja = CapriHighlightRegistry[KEYRING_ID]
        if listaVieja then
            for _, btn in ipairs(listaVieja) do btn:Hide() end
        end
    end

    for _, bag in ipairs(mainBagsList) do
        local reg = CapriHighlightRegistry[bag]
        if reg then wipe(reg) else CapriHighlightRegistry[bag] = {} end
    end
    if keyringPage then
        local reg = CapriHighlightRegistry[KEYRING_ID]
        if reg then wipe(reg) else CapriHighlightRegistry[KEYRING_ID] = {} end
    end

    -- Rails verticales FUERA de la ventana, a la izquierda: bolsas y
    -- profesiones (mismo concepto que el rail de la ventana de recetas).
    if showSideBags then
        bagRail:Show()
        bagRail:ClearAllPoints()
        bagRail:SetPoint("TOPRIGHT", frame, "TOPLEFT", -4, -BAG_TOP_H)
    else
        bagRail:Hide()
    end

    if showProfessions then
        profRail:Show()
        profRail:ClearAllPoints()
        if showSideBags then
            profRail:SetPoint("TOPRIGHT", bagRail, "TOPLEFT", -4, 0)
        else
            profRail:SetPoint("TOPRIGHT", frame, "TOPLEFT", -4, -BAG_TOP_H)
        end
        if profDirty then
            UpdateProfSlots()
        end
    else
        profRail:Hide()
    end

    -- Ya no hay columna dentro de la ventana: la rejilla ocupa todo el ancho.
    startX = BAG_PAD
    totalLeftHeight = 0

    local sideBagSize = 42
    local sideLvl = bagRail:GetFrameLevel() + 2

        for i, bag in ipairs(BAG_SIDE_ORDER) do
            local btnName = "UnifiedBagSideClone" .. tostring(bag)
            local bagSlotBtn = _G[btnName] or CreateFrame("Button", btnName, bagRail)
            if bagSlotBtn:GetParent() ~= bagRail then
                bagSlotBtn:SetParent(bagRail)
            end
            bagSlotBtn.capriBagID = bag

            if bag == 0 then bagSlotBtn.capriInvID = nil
            else bagSlotBtn.capriInvID = ContainerIDToInventoryID(bag) end

            bagSlotBtn:SetSize(sideBagSize, sideBagSize)
            bagSlotBtn:ClearAllPoints()
            bagSlotBtn:SetPoint("TOPLEFT", bagRail, "TOPLEFT", 12, -10 - (i - 1) * 48)
            if bagSlotBtn:GetFrameLevel() ~= sideLvl then
                bagSlotBtn:SetFrameLevel(sideLvl)
            end

            if not bagSlotBtn.capriIcon then
                bagSlotBtn.capriIcon = bagSlotBtn:CreateTexture(nil, "ARTWORK")
                bagSlotBtn.capriIcon:SetPoint("TOPLEFT", bagSlotBtn, "TOPLEFT", 2, -2)
                bagSlotBtn.capriIcon:SetPoint("BOTTOMRIGHT", bagSlotBtn, "BOTTOMRIGHT", -2, 2)
                bagSlotBtn.capriIcon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
            end

            bagSlotBtn.capriIcon:SetTexture(GetBagIcon(bag))
            EnhanceSlot(bagSlotBtn, bag)
            bagSlotBtn:EnableMouse(true)
            bagSlotBtn:RegisterForClicks("LeftButtonUp", "RightButtonUp")
            bagSlotBtn:RegisterForDrag("LeftButton")
            bagSlotBtn:Show()

            if not bagSlotBtn.capriHoverHooked then
                bagSlotBtn:SetScript("OnEnter", function(self)
                    if self.capriBagID and CapriHighlightRegistry[self.capriBagID] then
                        for _, slotBtn in ipairs(CapriHighlightRegistry[self.capriBagID]) do
                            if slotBtn.LockHighlight and slotBtn:IsVisible() then slotBtn:LockHighlight() end
                        end
                    end
                    GameTooltip:SetOwner(self, "ANCHOR_TOP")
                    if self.capriBagID == 0 then GameTooltip:SetText("Mochila principal", 1.0, 0.9, 0.65)
                    elseif self.capriInvID then
                        local hasItem = GameTooltip:SetInventoryItem("player", self.capriInvID)
                        if not hasItem then GameTooltip:SetText("Bolsa " .. self.capriBagID, 1.0, 0.9, 0.65) end
                    end
                    GameTooltip:Show()
                end)

                bagSlotBtn:SetScript("OnLeave", function(self)
                    if self.capriBagID and CapriHighlightRegistry[self.capriBagID] then
                        for _, slotBtn in ipairs(CapriHighlightRegistry[self.capriBagID]) do
                            if slotBtn.UnlockHighlight then slotBtn:UnlockHighlight() end
                        end
                    end
                    GameTooltip:Hide()
                end)

                bagSlotBtn:SetScript("OnClick", function(self)
                    if keyringPage then
                        keyringPage = false
                        if CaprimedinaUIDB then CaprimedinaUIDB.showKeyringPage = false end
                        CerrarLlavero()
                        OrganizeItems()
                        return
                    end
                    if self.capriInvID then
                        if CursorHasItem() then PutItemInBag(self.capriInvID)
                        else PickupBagFromSlot(self.capriInvID) end
                    end
                end)

                bagSlotBtn:SetScript("OnReceiveDrag", function(self)
                    if self.capriInvID then PutItemInBag(self.capriInvID) end
                end)

                bagSlotBtn:SetScript("OnDragStart", function(self)
                    if self.capriInvID then
                        _G.CapriUIState = _G.CapriUIState or {}
                        _G.CapriUIState.dragging = true
                        _G.CapriUIState.dragOwner = "bagitem"
                        PickupBagFromSlot(self.capriInvID)
                    end
                end)

                bagSlotBtn:SetScript("OnDragStop", function()
                    if _G.CapriUIState and _G.CapriUIState.dragOwner == "bagitem" then
                        _G.CapriUIState.dragging = false
                        _G.CapriUIState.dragOwner = nil
                    end
                end)
                bagSlotBtn.capriHoverHooked = true
            end
        end

    local minGridW = MIN_HEADER_W - (BAG_PAD * 2)
    local gridW = math.max(minGridW, (currentCols * buttonSize - 4) + (gridPad * 2))
    bagGridPanel:ClearAllPoints()
    bagGridPanel:SetPoint("TOPLEFT", frame, "TOPLEFT", startX, contentTopY)
    bagGridPanel:SetWidth(gridW)

    local innerOffsetX = math.floor((gridW - (currentCols * buttonSize - 4)) / 2)
    local curGridY = -gridPad
    local globalSlotIndex = 0
    local totalSlots = 0
    local usedSlots = 0
    local slotTargetLevel = bagGridPanel:GetFrameLevel() + 3

    for _, bag in ipairs(lista) do
        local slots = GetContainerNumSlots(bag)
        if bag == KEYRING_ID then
            slots = KR_MAX
        end

        local bagContainer = nil
        for i = 1, 15 do
            local f = _G["ContainerFrame" .. i]
            if f and f:IsVisible() and f:GetID() == bag then
                bagContainer = f
                break
            end
        end

        local idStr = (bag == KEYRING_ID) and "Keyring" or tostring(bag)
        local label = _G["UnifiedBagLabel" .. idStr]
        if not label then
            label = bagGridPanel:CreateFontString("UnifiedBagLabel" .. idStr, "OVERLAY")
            if label.SetFont then C.SetOutlineFont(label, 11) end
        end
        local icon = _G["UnifiedBagIcon" .. idStr] or bagGridPanel:CreateTexture("UnifiedBagIcon" .. idStr, "OVERLAY")
        local sep = _G["UnifiedBagSep" .. idStr] or bagGridPanel:CreateTexture("UnifiedBagSep" .. idStr, "ARTWORK")

        if slots and slots > 0 and bagContainer then
            bagContainer:ClearAllPoints()
            bagContainer:SetPoint("TOPLEFT", bagGridPanel, "TOPLEFT", 0, 0)
            bagContainer:SetSize(1, 1)
            bagContainer:EnableMouse(false)
            bagContainer:SetScale(currentScale)
            StripFrameTextures(bagContainer:GetName())

            if showBagTitles then
                icon:SetWidth(15)
                icon:SetHeight(15)
                icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
                icon:SetTexture(GetBagIcon(bag))
                icon:ClearAllPoints()
                icon:SetPoint("TOPLEFT", bagGridPanel, "TOPLEFT", innerOffsetX, curGridY)
                icon:Show()

                label:ClearAllPoints()
                label:SetPoint("LEFT", icon, "RIGHT", 6, 0)
                label:SetTextColor(unpack(ORO))
                if bag == 0 then label:SetText("Mochila principal")
                elseif bag == KEYRING_ID then label:SetText("Llavero")
                else label:SetText("Bolsa " .. bag) end
                label:Show()

                sep:SetTexture("Interface\\Buttons\\WHITE8X8")
                sep:SetVertexColor(0.55, 0.42, 0.20, 0.35)
                sep:SetHeight(1)
                sep:ClearAllPoints()
                sep:SetPoint("LEFT", label, "RIGHT", 8, 0)
                sep:SetPoint("RIGHT", bagGridPanel, "RIGHT", -innerOffsetX, 0)
                sep:Show()

                curGridY = curGridY - 20
                local localSlotIndex = 0

                for slot = 1, slots do
                    local itemButton = (bag == KEYRING_ID) and CrearBotonLlavero(bagContainer, slot) or GetSlotButton(bagContainer, slot, slots)
                    if itemButton then
                        tinsert(CapriHighlightRegistry[bag], itemButton)
                        itemButton:ClearAllPoints()

                        local row = math.floor(localSlotIndex / currentCols)
                        local col = localSlotIndex % currentCols

                        itemButton:SetPoint("TOPLEFT", bagGridPanel, "TOPLEFT", innerOffsetX + (col * buttonSize), curGridY - (row * buttonSize))
                        if itemButton:GetFrameStrata() ~= currentBagStrata then
                            itemButton:SetFrameStrata(currentBagStrata)
                        end
                        if itemButton:GetFrameLevel() ~= slotTargetLevel then
                            itemButton:SetFrameLevel(slotTargetLevel)
                        end
                        itemButton:EnableMouse(true)
                        itemButton:Show()
                        EnhanceSlot(itemButton, bag)
                        if bag == KEYRING_ID then
                            ActualizarBotonLlavero(itemButton, slot)
                        end
                        AplicarFiltroBusquedaSlot(itemButton, bag, slot, bagSearchText, true)

                        totalSlots = totalSlots + 1
                        if GetContainerItemInfo(bag, slot) then usedSlots = usedSlots + 1 end
                        localSlotIndex = localSlotIndex + 1
                    end
                end

                local numRows = math.ceil(slots / currentCols)
                curGridY = curGridY - (numRows * buttonSize) - 8
            else
                label:Hide()
                icon:Hide()
                sep:Hide()

                for slot = 1, slots do
                    local itemButton = (bag == KEYRING_ID) and CrearBotonLlavero(bagContainer, slot) or GetSlotButton(bagContainer, slot, slots)
                    if itemButton then
                        tinsert(CapriHighlightRegistry[bag], itemButton)
                        itemButton:ClearAllPoints()

                        local row = math.floor(globalSlotIndex / currentCols)
                        local col = globalSlotIndex % currentCols

                        itemButton:SetPoint("TOPLEFT", bagGridPanel, "TOPLEFT", innerOffsetX + (col * buttonSize), -gridPad - (row * buttonSize))
                        if itemButton:GetFrameStrata() ~= currentBagStrata then
                            itemButton:SetFrameStrata(currentBagStrata)
                        end
                        if itemButton:GetFrameLevel() ~= slotTargetLevel then
                            itemButton:SetFrameLevel(slotTargetLevel)
                        end
                        itemButton:EnableMouse(true)
                        itemButton:Show()
                        EnhanceSlot(itemButton, bag)
                        if bag == KEYRING_ID then
                            ActualizarBotonLlavero(itemButton, slot)
                        end
                        AplicarFiltroBusquedaSlot(itemButton, bag, slot, bagSearchText, true)

                        totalSlots = totalSlots + 1
                        if GetContainerItemInfo(bag, slot) then usedSlots = usedSlots + 1 end
                        globalSlotIndex = globalSlotIndex + 1
                    end
                end
            end
        else
            label:Hide()
            icon:Hide()
            sep:Hide()
        end
    end

    local gridPanelH
    if showBagTitles then
        gridPanelH = math.max(120, math.abs(curGridY) + 4)
    else
        local totalRows = math.max(1, math.ceil(globalSlotIndex / currentCols))
        gridPanelH = (totalRows * buttonSize - 4) + (gridPad * 2)
    end
    bagGridPanel:SetHeight(gridPanelH)

    local freeSlots = math.max(0, totalSlots - usedSlots)
    bagSubtitle:SetText(string.format("%d/%d ocupados · %d libres", usedSlots, totalSlots, freeSlots))
    if not bagSorter.TieneMensajeActivo() then
        bagStatusText:SetTextColor(unpack(TEXTO_SUAVE))
        bagStatusText:SetText(string.format("Libres: %d de %d", freeSlots, totalSlots))
    end

    MoneyFrame_Update("UnifiedBagMoneyFrame", GetMoney())

    local finalContentH = math.max(totalLeftHeight, gridPanelH)
    local totalW = math.max(MIN_HEADER_W, startX + gridW + BAG_PAD)
    local totalH = (BAG_TOP_H + 8 + 38 + 8) + finalContentH + 8 + S.ACTION_BAR_H + 8 + 36 + BAG_PAD

    frame:SetScale(currentScale)
    frame:SetWidth(totalW)
    frame:SetHeight(totalH)
    LayoutBagSkin()
end

DE.btnHeader:SetScript("OnClick", function()
    if RaiseBagWindow then RaiseBagWindow() end
    DE.activo = not DE.activo
    if DE.activo then
        if wardrobePage then
            wardrobePage = false
            if CaprimedinaUIDB then CaprimedinaUIDB.showWardrobePage = false end
        end
        if keyringPage then
            keyringPage = false
            if CaprimedinaUIDB then CaprimedinaUIDB.showKeyringPage = false end
            CerrarLlavero()
        end
    end
    DE.ActualizarBotonHeader()
    if frame:IsVisible() then
        OrganizeItems()
        if RaiseBagWindow then RaiseBagWindow() end
    end
end)
DE.btnHeader:SetScript("OnEnter", function(self)
    GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
    GameTooltip:SetText("Desencantar", 0.95, 0.72, 1.0)
    GameTooltip:AddLine(DE.activo and "Volver a las bolsas." or "Abrir lista de objetos para seleccionar y desencantar.", 1, 1, 1)
    GameTooltip:Show()
end)
DE.btnHeader:SetScript("OnLeave", function() GameTooltip:Hide() end)

-- Declarados antes de los botones de la barra para poder refrescar su texto
-- desde aqui (Lua 5.1: un local solo existe despues de su declaracion).
local btnTitlesBag, btnLockBag

btnToggleSideBags:SetScript("OnClick", function()
    if RaiseBagWindow then RaiseBagWindow() end
    if wardrobePage or DE.activo then
        wardrobePage = false
        DE.activo = false
        showSideBags = true
        if CaprimedinaUIDB then
            CaprimedinaUIDB.showWardrobePage = false
            CaprimedinaUIDB.showSideBags = true
        end
    else
        showSideBags = not showSideBags
        if CaprimedinaUIDB then CaprimedinaUIDB.showSideBags = showSideBags end
    end
    OrganizeItems()
end)
btnToggleSideBags:SetScript("OnEnter", function(self)
    GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
    GameTooltip:SetText("Bolsas equipadas", 1, 0.86, 0.42)
    GameTooltip:AddLine("Muestra u oculta el rail de bolsas equipadas.", 1, 1, 1)
    GameTooltip:Show()
end)
btnToggleSideBags:SetScript("OnLeave", function() GameTooltip:Hide() end)

btnToggleProfs:SetScript("OnClick", function()
    if RaiseBagWindow then RaiseBagWindow() end
    showProfessions = not showProfessions
    if CaprimedinaUIDB then CaprimedinaUIDB.showProfessions = showProfessions end
    OrganizeItems()
end)
btnToggleProfs:SetScript("OnEnter", function(self)
    GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
    GameTooltip:SetText("Profesiones", 1, 0.86, 0.42)
    GameTooltip:AddLine("Muestra u oculta el rail de profesiones.", 1, 1, 1)
    GameTooltip:AddLine("Icono y rango de cada profesión aprendida.", 0.8, 0.8, 0.75)
    GameTooltip:Show()
end)
btnToggleProfs:SetScript("OnLeave", function() GameTooltip:Hide() end)

btnWardrobe:SetScript("OnClick", function()
    if RaiseBagWindow then RaiseBagWindow() end
    wardrobePage = not wardrobePage
    if wardrobePage then
        DE.activo = false
        if keyringPage then
            keyringPage = false
            if CaprimedinaUIDB then CaprimedinaUIDB.showKeyringPage = false end
            CerrarLlavero()
        end
    end
    if CaprimedinaUIDB then CaprimedinaUIDB.showWardrobePage = wardrobePage end
    ActualizarBotonVestuario()
    if frame:IsVisible() then
        OrganizeItems()
        if RaiseBagWindow then RaiseBagWindow() end
    end
end)
btnWardrobe:SetScript("OnEnter", function(self)
    GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
    GameTooltip:SetText("Vestuario", 1, 0.86, 0.42)
    GameTooltip:AddLine(wardrobePage and "Volver a las bolsas." or "Abrir ventana de equipo y piezas de la bolsa.", 1, 1, 1)
    GameTooltip:Show()
end)
btnWardrobe:SetScript("OnLeave", function() GameTooltip:Hide() end)

btnKeyring:SetScript("OnClick", function()
    if RaiseBagWindow then RaiseBagWindow() end
    keyringPage = not keyringPage
    if keyringPage then
        DE.activo = false
        if wardrobePage then
            wardrobePage = false
            if CaprimedinaUIDB then CaprimedinaUIDB.showWardrobePage = false end
        end
    end
    if CaprimedinaUIDB then CaprimedinaUIDB.showKeyringPage = keyringPage end
    if keyringPage then
        ForceOpenBags({ KEYRING_ID })
    else
        CerrarLlavero()
    end
    ActualizarTecla()
    if frame:IsVisible() then
        OrganizeItems()
        if RaiseBagWindow then RaiseBagWindow() end
    end
end)
btnKeyring:SetScript("OnEnter", function(self)
    GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
    GameTooltip:SetText("Llavero", 1, 0.86, 0.42)
    GameTooltip:AddLine(keyringPage and "Volver a las bolsas." or "Ver las ranuras del llavero.", 1, 1, 1)
    GameTooltip:Show()
end)
btnKeyring:SetScript("OnLeave", function() GameTooltip:Hide() end)

local CapriBagConfigFrame = CreateFrame("Frame", "CapriBagConfigFrame", UIParent)
CapriBagConfigFrame:SetFrameStrata("FULLSCREEN_DIALOG")
CapriBagConfigFrame:SetWidth(360)
CapriBagConfigFrame:SetHeight(268)
CapriBagConfigFrame:SetScale(1.25)
CapriBagConfigFrame:SetPoint("CENTER", 0, 0)
CapriBagConfigFrame:SetMovable(true)
CapriBagConfigFrame:SetClampedToScreen(true)
CapriBagConfigFrame:EnableMouse(true)
CapriBagConfigFrame:RegisterForDrag("LeftButton")
CapriBagConfigFrame:SetScript("OnDragStart", function(self) self:StartMoving() end)
CapriBagConfigFrame:SetScript("OnDragStop", function(self) self:StopMovingOrSizing() end)
CapriBagConfigFrame:Hide()

local cfgBagTitle = CapriBagConfigFrame:CreateFontString(nil, "OVERLAY")
C.SetOutlineFont(cfgBagTitle, 17)
cfgBagTitle:SetText("Ajustes de Mochila")

local cfgBagClose = CrearBotonCapri(CapriBagConfigFrame, "X", 28, 26, true)
cfgBagClose:SetScript("OnClick", function() CapriBagConfigFrame:Hide() end)

CreateCfgRow(CapriBagConfigFrame, -72, "Tamaño:", "-", "+",
    function()
        currentScale = math.max(currentScale - 0.1, 0.6)
        if CaprimedinaUIDB then CaprimedinaUIDB.bagScale = currentScale end
        OrganizeItems()
    end,
    function()
        currentScale = math.min(currentScale + 0.1, 1.8)
        if CaprimedinaUIDB then CaprimedinaUIDB.bagScale = currentScale end
        OrganizeItems()
    end
)

CreateCfgRow(CapriBagConfigFrame, -108, "Columnas:", "<", ">",
    function()
        currentCols = math.max(currentCols - 1, 5)
        if CaprimedinaUIDB then CaprimedinaUIDB.bagCols = currentCols end
        OrganizeItems()
    end,
    function()
        currentCols = math.min(currentCols + 1, 20)
        if CaprimedinaUIDB then CaprimedinaUIDB.bagCols = currentCols end
        OrganizeItems()
    end
)

btnTitlesBag = CreateToggleRow(CapriBagConfigFrame, -144, "Separar bolsas:", function(self)
    showBagTitles = not showBagTitles
    if CaprimedinaUIDB then CaprimedinaUIDB.showBagTitles = showBagTitles end
    if showBagTitles then self:SetText("|cff6ee06eSeparadas|r") else self:SetText("|cffb0a088Unificadas|r") end
    OrganizeItems()
end)

btnLockBag = CreateToggleRow(CapriBagConfigFrame, -180, "Posición:", function(self)
    isBagLocked = not isBagLocked
    if CaprimedinaUIDB then CaprimedinaUIDB.isBagLocked = isBagLocked end
    if isBagLocked then self:SetText("|cffff6a5aBloqueada|r") else self:SetText("|cff6ee06eLibre|r") end
end)

EstilizarConfigFrame(CapriBagConfigFrame, cfgBagTitle, cfgBagClose)

local bagMembers = {}
local bagMemberPool = {}
local function AddBagMember(idx, f, off)
    if not f then return idx end
    idx = idx + 1
    local entry = bagMemberPool[idx]
    if not entry then
        entry = { f, off }
        bagMemberPool[idx] = entry
    else
        entry[1] = f
        entry[2] = off
    end
    bagMembers[idx] = entry
    return idx
end

RaiseBagWindow = function()
    local idx = 0
    idx = AddBagMember(idx, frame, 0)
    idx = AddBagMember(idx, bagFlap, 2)
    idx = AddBagMember(idx, bagToolBar, 2)
    idx = AddBagMember(idx, bagGridPanel, 1)
    idx = AddBagMember(idx, bagFooterPanel, 2)
    idx = AddBagMember(idx, S.actionBar, 2)
    idx = AddBagMember(idx, bagMoneyPlaque, 3)
    idx = AddBagMember(idx, moneyFrame, 4)
    idx = AddBagMember(idx, DE.btnHeader, 4)
    idx = AddBagMember(idx, btnToggleProfs, 4)
    idx = AddBagMember(idx, btnToggleSideBags, 4)
    idx = AddBagMember(idx, btnWardrobe, 4)
    idx = AddBagMember(idx, close, 4)
    idx = AddBagMember(idx, gearBag, 4)
    idx = AddBagMember(idx, btnKeyring, 4)
    idx = AddBagMember(idx, btnSortBag, 4)
    idx = AddBagMember(idx, DE.panel, 1)
    idx = AddBagMember(idx, DE.headerIcon, 3)
    idx = AddBagMember(idx, DE.btnFilterGreens, 3)
    idx = AddBagMember(idx, DE.btnSelectAll, 3)
    idx = AddBagMember(idx, DE.btnScrollUp, 3)
    idx = AddBagMember(idx, DE.btnScrollDown, 3)
    if DE.btnCast and DE.btnCast:IsShown() and not (InCombatLockdown and InCombatLockdown()) then
        idx = AddBagMember(idx, DE.btnCast, 4)
    end
    idx = AddBagMember(idx, UnifiedPaperDollPanel, 1)
    idx = AddBagMember(idx, UnifiedPaperDollModel, 2)
    idx = AddBagMember(idx, UnifiedWardrobeBagPanel, 1)
    idx = AddBagMember(idx, wardrobeSlotIcon, 3)
    idx = AddBagMember(idx, btnUnequipSlot, 3)
    idx = AddBagMember(idx, bagSlotPanel, 1)
    idx = AddBagMember(idx, profRail, 2)
    idx = AddBagMember(idx, bagRail, 2)

    for dIdx = 1, DE.MAX_ROWS do
        local r = DE.rows[dIdx]
        if r then
            idx = AddBagMember(idx, r, 3)
            idx = AddBagMember(idx, r.checkBox, 4)
            idx = AddBagMember(idx, r.iconBorder, 4)
        end
    end

    for rIdx = 1, MAX_WARDROBE_ROWS do
        local r = wardrobeItemRows[rIdx]
        if r then
            idx = AddBagMember(idx, r, 3)
            idx = AddBagMember(idx, r.iconBorder, 4)
        end
    end

    for i = 1, 5 do
        local s = UnifiedProfSlots[i]
        if s and s.btn then idx = AddBagMember(idx, s.btn, 3) end
    end

    for _, slotName in ipairs(equipSlots) do
        local slotId = GetInventorySlotInfo(slotName)
        local btn = _G["CapriPDSlot" .. slotId]
        idx = AddBagMember(idx, btn, 3)
    end

    for i = 0, 4 do
        idx = AddBagMember(idx, _G["UnifiedBagSideClone" .. i], 3)
    end

    for _, bag in ipairs(mainBagsList) do
        local list = CapriHighlightRegistry[bag]
        if list then
            for _, b in ipairs(list) do idx = AddBagMember(idx, b, 4) end
        end
    end

    local listaKr = CapriHighlightRegistry[KEYRING_ID]
    if listaKr then
        for _, b in ipairs(listaKr) do idx = AddBagMember(idx, b, 4) end
    end

    for k = idx + 1, #bagMembers do
        bagMembers[k] = nil
    end

    RaiseFamily(bagMembers)
    if C and type(C.AlFrente) == "function" then
        pcall(C.AlFrente, frame)
    else
        SetBagStrata("DIALOG")
    end
    SincronizarSlotsMochila()
end
_G.CapriRaiseBagWindow = RaiseBagWindow
frame:SetScript("OnMouseDown", function() RaiseBagWindow() end)

local uiBagsHooked = false

local function HookUIBags()
    if uiBagsHooked then return end

    local bagButtonsMap = {
        ["MainMenuBarBackpackButton"] = 0, ["CharacterBag0Slot"] = 1,
        ["CharacterBag1Slot"] = 2, ["CharacterBag2Slot"] = 3,
        ["CharacterBag3Slot"] = 4, ["KeyRingButton"] = KEYRING_ID,
    }

    for btnName, bagID in pairs(bagButtonsMap) do
        local btn = _G[btnName]
        if btn then
            btn.capriBagID = bagID
            local oldEnter = btn:GetScript("OnEnter")

            btn:SetScript("OnEnter", function(self)
                if oldEnter then oldEnter(self) end
                if self.capriBagID and CapriHighlightRegistry[self.capriBagID] then
                    for _, slotBtn in ipairs(CapriHighlightRegistry[self.capriBagID]) do
                        if slotBtn.LockHighlight and slotBtn:IsVisible() then slotBtn:LockHighlight() end
                    end
                end
            end)

            local oldLeave = btn:GetScript("OnLeave")

            btn:SetScript("OnLeave", function(self)
                if oldLeave then oldLeave(self) end
                if self.capriBagID and CapriHighlightRegistry[self.capriBagID] then
                    for _, slotBtn in ipairs(CapriHighlightRegistry[self.capriBagID]) do
                        if slotBtn.UnlockHighlight then slotBtn:UnlockHighlight() end
                    end
                end
            end)
        end
    end
    uiBagsHooked = true
end

function OpenAllBags(...)
    if not BagsEnabled() then
        if orig_OpenAllBags then orig_OpenAllBags(...) end
        return
    end

    frame:Show()
    ForceOpenBags(mainBagsList)
    OrganizeItems()
    if RaiseBagWindow then RaiseBagWindow() end
end

function CloseAllBags(...)
    if not BagsEnabled() then
        if orig_CloseAllBags then orig_CloseAllBags(...) end
        return
    end
    frame:Hide()
end

function OpenBackpack()
    if not BagsEnabled() then
        if orig_OpenBackpack then orig_OpenBackpack() end
        return
    end
    OpenAllBags()
end

function CloseBackpack()
    if not BagsEnabled() then
        if orig_CloseBackpack then orig_CloseBackpack() end
        return
    end
    CloseAllBags()
end

ToggleBackpack = function(...)
    if not BagsEnabled() then
        if orig_ToggleBackpack then orig_ToggleBackpack(...) end
        return
    end
    if frame:IsVisible() then CloseAllBags()
    else OpenAllBags() end
end

ToggleBag = function(id, ...)
    if not BagsEnabled() then
        if orig_ToggleBag then orig_ToggleBag(id, ...) end
        return
    end
    if id == KEYRING_ID then
        ToggleKeyRing()
        return
    end
    ToggleBackpack()
end

ToggleKeyRing = function(...)
    if not BagsEnabled() then
        if orig_ToggleKeyRing then orig_ToggleKeyRing(...) end
        return
    end
    if frame:IsVisible() and keyringPage then
        CloseAllBags()
        return
    end
    keyringPage = true
    wardrobePage = false
    DE.activo = false
    if CaprimedinaUIDB then
        CaprimedinaUIDB.showKeyringPage = true
        CaprimedinaUIDB.showWardrobePage = false
    end
    frame:Show()
    ForceOpenBags({ KEYRING_ID })
    OrganizeItems()
    if RaiseBagWindow then RaiseBagWindow() end
end

updateContainerFrameAnchors = function(...)
    if BagsEnabled() then return end
    if orig_updateContainerFrameAnchors then orig_updateContainerFrameAnchors(...) end
end

local oldUpdate = ContainerFrame_Update
ContainerFrame_Update = function(self)
    if oldUpdate then oldUpdate(self) end
    if BagsEnabled() and self and self.GetID and self.GetName then
        local bid = self:GetID()
        if bid and ((bid >= 0 and bid <= 4) or bid == KEYRING_ID) then
            StripFrameTextures(self:GetName())
        end
    end
    if keyringPage and self and self.GetID and self:GetID() == KEYRING_ID then
        local nombre = self:GetName()
        if nombre then
            for slot = 1, KR_MAX do
                local b = _G[nombre .. "Item" .. slot]
                if b then b:Show() end
            end
        end
    end
end

local eventHandler = CreateFrame("Frame")
eventHandler:RegisterEvent("VARIABLES_LOADED")
eventHandler:RegisterEvent("PLAYER_ENTERING_WORLD")
eventHandler:RegisterEvent("BAG_UPDATE")
eventHandler:RegisterEvent("PLAYER_MONEY")
eventHandler:RegisterEvent("SPELLS_CHANGED")
eventHandler:RegisterEvent("PLAYER_REGEN_ENABLED")

local initialBagLoadDone = false

eventHandler:SetScript("OnEvent", function(self, event)
    if event == "VARIABLES_LOADED" then
        if type(CaprimedinaUIDB) ~= "table" then CaprimedinaUIDB = {} end
        if CaprimedinaUIDB.enableBags == false then return end

        if CaprimedinaUIDB.bagScale then currentScale = CaprimedinaUIDB.bagScale end
        if CaprimedinaUIDB.bagCols then currentCols = CaprimedinaUIDB.bagCols end
        if CaprimedinaUIDB.showBagTitles ~= nil then showBagTitles = CaprimedinaUIDB.showBagTitles end
        if CaprimedinaUIDB.showProfessions ~= nil then showProfessions = CaprimedinaUIDB.showProfessions end
        if CaprimedinaUIDB.isBagLocked ~= nil then isBagLocked = CaprimedinaUIDB.isBagLocked end
        if CaprimedinaUIDB.showSideBags ~= nil then showSideBags = CaprimedinaUIDB.showSideBags end
        keyringPage = false
        wardrobePage = false
        DE.activo = false
        ActualizarTecla()
        ActualizarBotonVestuario()
        ActualizarBotonEquipo()
        if _G.CapriActualizarBotonProfesiones then _G.CapriActualizarBotonProfesiones() end
        DE.ActualizarBotonHeader()

        local pos = CaprimedinaUIDB.bagPos
        if pos and pos.p and pos.rp and pos.x and pos.y then
            frame:ClearAllPoints()
            frame:SetPoint(pos.p, UIParent, pos.rp, pos.x, pos.y)
        end

        if showBagTitles then btnTitlesBag:SetText("|cff6ee06eSeparadas|r") else btnTitlesBag:SetText("|cffb0a088Unificadas|r") end
        if isBagLocked then btnLockBag:SetText("|cffff6a5aBloqueada|r") else btnLockBag:SetText("|cff6ee06eLibre|r") end

        HookUIBags()

    elseif event == "PLAYER_ENTERING_WORLD" then
        if BagsEnabled() and not initialBagLoadDone then
            local oldAlpha = frame:GetAlpha()
            frame:SetAlpha(0)

            local originalPlaySound = _G.PlaySound
            _G.PlaySound = function() end

            pcall(function()
                frame:Show()
                ForceOpenBags(mainBagsList)
                OrganizeItems()
                frame:Hide()
            end)

            _G.PlaySound = originalPlaySound
            frame:SetAlpha(oldAlpha)
            initialBagLoadDone = true
        end

    elseif BagsEnabled() then
        if event == "PLAYER_MONEY" then
            MoneyFrame_Update("UnifiedBagMoneyFrame", GetMoney())

        elseif event == "SPELLS_CHANGED" then
            if frame:IsVisible() then
                OrganizeItems()
            else
                DE.ActualizarBotonHeader()
            end

        elseif event == "PLAYER_REGEN_ENABLED" then
            if frame:IsVisible() and DE.activo then
                DE.ActualizarVista()
            end
            if DE.SincronizarBtnCast then DE.SincronizarBtnCast() end

        elseif event == "BAG_UPDATE" then
            wardrobeDirty = true
            if bagSorter.EstaActivo() then
                bagSorter.NotificarUpdate()
                return
            end
            if frame:IsVisible() then
                updatePending = true
                updateTimer = 0
            end
        end
    end
end)

local vkbTryTimer = 0

eventHandler:SetScript("OnUpdate", function(self, elapsed)
    local st = _G.CapriUIState
    local isDragging = st and st.dragging
    if not updatePending and vkbHooked and not isDragging then
        return
    end

    if isDragging and not IsMouseButtonDown("LeftButton") then
        if st.dragOwner == "bag" then
            DetenerArrastreMochila()
        elseif st.dragOwner == "bagitem" then
            st.dragging = false
            st.dragOwner = nil
        end
    end

    if CaprimedinaUIDB and CaprimedinaUIDB.enableBags == false then return end

    if not vkbHooked then
        vkbTryTimer = vkbTryTimer + elapsed
        if vkbTryTimer > 1.0 then
            vkbTryTimer = 0
            TryHookVKB()
        end
    end

    if updatePending then
        if st and st.dragging and st.dragOwner == "bag" then
            return
        end
        updateTimer = updateTimer + elapsed
        if updateTimer >= 0.05 then
            if frame:IsVisible() then
                if DE.activo then
                    local quedaban = #DE.selectedQueue
                    DE.ActualizarVista()
                    bagSubtitle:SetText(string.format("%d desencantable%s · %d seleccionado%s",
                        #DE.itemsList, #DE.itemsList == 1 and "" or "s",
                        #DE.selectedQueue, #DE.selectedQueue == 1 and "" or "s"))
                    if quedaban > 0 and #DE.selectedQueue == 0 then
                        bagStatusText:SetTextColor(unpack(VERDE))
                        bagStatusText:SetText("¡Desencantado completado!")
                    elseif #DE.selectedQueue > 0 then
                        bagStatusText:SetTextColor(0.95, 0.72, 1.0)
                        bagStatusText:SetText(string.format("%d restante%s · Pulsa Desencantar",
                            #DE.selectedQueue, #DE.selectedQueue == 1 and "" or "s"))
                    end
                elseif wardrobePage then
                    ActualizarVestuarioBolsa()
                else
                    ForceOpenBags(mainBagsList)
                    OrganizeItems()
                end
            end
            updatePending = false
            updateTimer = 0
        end
    end
end)
