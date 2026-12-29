local addonName, C = ...
local _G = _G or getfenv(0)
local unpack = _G.unpack or (_G.table and _G.table.unpack)
C = C or _G.CapriUI or {}

local SmartClickFrame = CreateFrame("Frame")

SmartClickDB = SmartClickDB or {}
if SmartClickDB.smartClickOn == nil then SmartClickDB.smartClickOn = false end
if SmartClickDB.autoCamOn == nil then SmartClickDB.autoCamOn = false end
local isSmartActive = false
local autoCamTriggered = false

local ORO = { 0.86, 0.70, 0.36 }
local ORO_CLARO = { 1.00, 0.90, 0.65 }
local TEXTO = { 0.94, 0.90, 0.82 }
local TEXTO_SUAVE = { 0.70, 0.64, 0.54 }
local VERDE = { 0.45, 0.90, 0.45 }
local ROJO = { 0.95, 0.40, 0.40 }
local AMBAR = { 1.00, 0.72, 0.28 }

local BordeFino = C.BordeFino
local ColorearBorde = C.ColorearBorde

local function CrearTexto(parent, tam, color)
    local fs = parent:CreateFontString(nil, "OVERLAY")
    if C and C.SetOutlineFont then
        C.SetOutlineFont(fs, tam)
    else
        fs:SetFont("Fonts\\FRIZQT__.TTF", tam, "OUTLINE")
    end
    fs:SetTextColor(unpack(color or TEXTO))
    return fs
end

local function CrearBoton(parent, texto, w, h, primario)
    local b
    if C and C.CreateStyledButton then
        b = C.CreateStyledButton(parent, texto, w, h, primario)
        if C.StyleLeatherButton then
            C.StyleLeatherButton(b)
        end
    else
        b = CreateFrame("Button", nil, parent, "UIPanelButtonTemplate")
        b:SetSize(w, h)
        b:SetText(texto)
    end

    if b.text and C and C.SetOutlineFont then
        C.SetOutlineFont(b.text, 13)
    end

    b.borde = BordeFino(
        b,
        primario and 0.86 or 0.48,
        primario and 0.70 or 0.38,
        primario and 0.36 or 0.20,
        0.92
    )

    if primario and C and C.media then
        local glow = b:CreateTexture(nil, "BACKGROUND")
        glow:SetTexture(C.media .. "glow")
        glow:SetPoint("CENTER", b, "CENTER", 0, 0)
        glow:SetSize(w * 1.35, h * 1.7)
        glow:SetVertexColor(1, 0.78, 0.35, 0.18)
        b.glow = glow
    end

    return b
end

local W, H = 384, 336
CapriSmartClickMenu = CreateFrame("Frame", "CapriSmartClickMenu", UIParent)
CapriSmartClickMenu:SetFrameStrata("DIALOG")
CapriSmartClickMenu:SetFrameLevel(110)
CapriSmartClickMenu:SetToplevel(true)
CapriSmartClickMenu:SetSize(W, H)
CapriSmartClickMenu:SetPoint("CENTER")
CapriSmartClickMenu:EnableMouse(true)
CapriSmartClickMenu:SetMovable(true)
CapriSmartClickMenu:SetClampedToScreen(true)
CapriSmartClickMenu:Hide()

if type(UISpecialFrames) == "table" then
    local existe = false
    for _, nombre in ipairs(UISpecialFrames) do
        if nombre == "CapriSmartClickMenu" then
            existe = true
            break
        end
    end
    if not existe then
        table.insert(UISpecialFrames, "CapriSmartClickMenu")
    end
end

local function TraerAlFrente()
    if C and type(C.AlFrente) == "function" then
        C.AlFrente(CapriSmartClickMenu)
    elseif CapriSmartClickMenu.Raise then
        pcall(CapriSmartClickMenu.Raise, CapriSmartClickMenu)
    end
end

local tieneTexturasCapri = C and C.BAG_MEDIA and C.CrearBorde9 and C.ColocarBorde9
if tieneTexturasCapri then
    local M = C.BAG_MEDIA
    CapriSmartClickMenu:SetBackdrop({ bgFile = M .. "bolsa_cuerpo", tile = true, tileSize = 128 })
    CapriSmartClickMenu:SetBackdropColor(1, 1, 1, 1)
    local borde = C.CrearBorde9(CapriSmartClickMenu, M .. "bolsa_borde", 128, 32)
    C.ColocarBorde9(borde, W, H, 32)

    if C.media then
        local posiciones = {
            { 10, -10 },
            { W - 20, -10 },
            { 10, -(H - 20) },
            { W - 20, -(H - 20) },
        }
        for _, pos in ipairs(posiciones) do
            local r = CapriSmartClickMenu:CreateTexture(nil, "OVERLAY")
            r:SetTexture(C.media .. "remache")
            r:SetSize(11, 11)
            r:SetPoint("TOPLEFT", pos[1], pos[2])
        end
    end
elseif C and C.StyleWindow then
    C.StyleWindow(CapriSmartClickMenu)
end

local banda = CreateFrame("Frame", nil, CapriSmartClickMenu)
banda:SetPoint("TOPLEFT", 2, 0)
banda:SetSize(W - 4, 56)
banda:EnableMouse(true)
banda:RegisterForDrag("LeftButton")

if tieneTexturasCapri then
    local M = C.BAG_MEDIA
    banda:SetBackdrop({ bgFile = M .. "bolsa_solapa_cuerpo", tile = true, tileSize = 128 })
    banda:SetBackdropColor(1, 1, 1, 1)
    local bordeBanda = C.CrearBorde9(banda, M .. "bolsa_solapa_borde", 64, 16)
    C.ColocarBorde9(bordeBanda, W - 4, 56, 16)
end

banda:SetScript("OnMouseDown", TraerAlFrente)
banda:SetScript("OnDragStart", function()
    TraerAlFrente()
    CapriSmartClickMenu:StartMoving()
end)
banda:SetScript("OnDragStop", function()
    CapriSmartClickMenu:StopMovingOrSizing()
    SmartClickDB = SmartClickDB or {}
    local p, _, rp, x, y = CapriSmartClickMenu:GetPoint()
    SmartClickDB.menuPos = { p = p, rp = rp, x = x, y = y }
end)

local iconoFrame = CreateFrame("Frame", nil, banda)
iconoFrame:SetSize(38, 38)
iconoFrame:SetPoint("TOPLEFT", 14, -9)
local iconoFondo = iconoFrame:CreateTexture(nil, "BACKGROUND")
iconoFondo:SetAllPoints()
iconoFondo:SetTexture("Interface\\Buttons\\WHITE8X8")
iconoFondo:SetVertexColor(0.05, 0.04, 0.03, 1)
local iconoTex = iconoFrame:CreateTexture(nil, "ARTWORK")
iconoTex:SetPoint("TOPLEFT", 1, -1)
iconoTex:SetPoint("BOTTOMRIGHT", -1, 1)
iconoTex:SetTexture("Interface\\Icons\\INV_Misc_Gear_01")
iconoTex:SetTexCoord(0.08, 0.92, 0.08, 0.92)
BordeFino(iconoFrame, 0.72, 0.56, 0.26, 0.95)

local title = CrearTexto(banda, 18, ORO_CLARO)
title:SetPoint("TOPLEFT", 60, -10)
title:SetText("Ajustes SmartClick")

local subtitulo = CrearTexto(banda, 10, TEXTO_SUAVE)
subtitulo:SetPoint("TOPLEFT", 60, -33)
subtitulo:SetText("Control táctil inteligente y cámara automática")

local closeBtn = CrearBoton(banda, "X", 32, 32, true)
closeBtn:SetPoint("TOPRIGHT", -12, -12)
closeBtn:SetScript("OnClick", function()
    CapriSmartClickMenu:Hide()
end)

local function CrearTarjetaOpcion(parent, yOffset, iconoRuta, tituloTxt, descTxt)
    local card = CreateFrame("Button", nil, parent)
    card:SetPoint("TOPLEFT", 18, yOffset)
    card:SetSize(W - 36, 72)
    card:SetBackdrop({ bgFile = "Interface\\ChatFrame\\ChatFrameBackground" })
    card:SetBackdropColor(0.03, 0.022, 0.015, 0.94)
    card.borde = BordeFino(card, 0.52, 0.40, 0.20, 0.88)

    local hl = card:CreateTexture(nil, "HIGHLIGHT")
    hl:SetAllPoints()
    hl:SetTexture("Interface\\Buttons\\WHITE8X8")
    hl:SetVertexColor(1, 0.85, 0.45, 0.06)

    local icoBox = CreateFrame("Frame", nil, card)
    icoBox:SetSize(40, 40)
    icoBox:SetPoint("LEFT", 14, 0)
    local icoBg = icoBox:CreateTexture(nil, "BACKGROUND")
    icoBg:SetAllPoints()
    icoBg:SetTexture("Interface\\Buttons\\WHITE8X8")
    icoBg:SetVertexColor(0.05, 0.04, 0.03, 1)
    local ico = icoBox:CreateTexture(nil, "ARTWORK")
    ico:SetPoint("TOPLEFT", 1, -1)
    ico:SetPoint("BOTTOMRIGHT", -1, 1)
    ico:SetTexture(iconoRuta)
    ico:SetTexCoord(0.08, 0.92, 0.08, 0.92)
    card.icoBorde = BordeFino(icoBox, 0.55, 0.42, 0.20, 0.90)

    local badge = CreateFrame("Frame", nil, card)
    badge:SetSize(84, 28)
    badge:SetPoint("RIGHT", -14, 0)
    badge:SetBackdrop({ bgFile = "Interface\\ChatFrame\\ChatFrameBackground" })
    badge:SetBackdropColor(0.08, 0.04, 0.04, 0.96)
    badge.borde = BordeFino(badge, 0.65, 0.25, 0.25, 0.90)

    local badgeText = CrearTexto(badge, 11, ROJO)
    badgeText:SetPoint("CENTER", 0, 0)
    badgeText:SetText("APAGADO")

    local lblTitulo = CrearTexto(card, 14, ORO_CLARO)
    lblTitulo:SetPoint("TOPLEFT", icoBox, "TOPRIGHT", 12, -2)
    lblTitulo:SetPoint("RIGHT", badge, "LEFT", -8, 0)
    lblTitulo:SetJustifyH("LEFT")
    lblTitulo:SetText(tituloTxt)

    local lblDesc = CrearTexto(card, 10, TEXTO_SUAVE)
    lblDesc:SetPoint("TOPLEFT", lblTitulo, "BOTTOMLEFT", 0, -4)
    lblDesc:SetPoint("RIGHT", badge, "LEFT", -8, 0)
    lblDesc:SetJustifyH("LEFT")
    lblDesc:SetText(descTxt)

    card.SetVisualState = function(_, activo)
        if activo then
            card:SetBackdropColor(0.045, 0.036, 0.018, 0.96)
            ColorearBorde(card.borde, 0.86, 0.70, 0.36, 0.98)
            ColorearBorde(card.icoBorde, 0.86, 0.70, 0.36, 0.95)
            badge:SetBackdropColor(0.05, 0.14, 0.06, 0.96)
            ColorearBorde(badge.borde, 0.40, 0.82, 0.40, 0.95)
            badgeText:SetText("ACTIVO")
            badgeText:SetTextColor(unpack(VERDE))
        else
            card:SetBackdropColor(0.025, 0.018, 0.012, 0.94)
            ColorearBorde(card.borde, 0.46, 0.36, 0.18, 0.80)
            ColorearBorde(card.icoBorde, 0.46, 0.36, 0.18, 0.80)
            badge:SetBackdropColor(0.14, 0.04, 0.04, 0.96)
            ColorearBorde(badge.borde, 0.78, 0.32, 0.32, 0.88)
            badgeText:SetText("APAGADO")
            badgeText:SetTextColor(unpack(ROJO))
        end
    end

    return card
end

local btnToggleClick = CrearTarjetaOpcion(
    CapriSmartClickMenu,
    -68,
    "Interface\\Icons\\INV_Sword_04",
    "Click Inteligente",
    "Toque directo para interactuar y girar cámara"
)

local btnToggleCam = CrearTarjetaOpcion(
    CapriSmartClickMenu,
    -148,
    "Interface\\Icons\\INV_Misc_Spyglass_03",
    "Auto Cámara",
    "Activa vista libre automáticamente al caminar"
)

local cardEstado = CreateFrame("Frame", nil, CapriSmartClickMenu)
cardEstado:SetPoint("TOPLEFT", 18, -228)
cardEstado:SetSize(W - 36, 36)
cardEstado:SetBackdrop({ bgFile = "Interface\\ChatFrame\\ChatFrameBackground" })
cardEstado:SetBackdropColor(0.022, 0.016, 0.010, 0.94)
BordeFino(cardEstado, 0.48, 0.38, 0.18, 0.85)

local textoEstado = CrearTexto(cardEstado, 11, TEXTO_SUAVE)
textoEstado:SetPoint("CENTER", 0, 0)
textoEstado:SetText("Estado: Esperando configuración")

local btnToggleAll = CrearBoton(CapriSmartClickMenu, "Activar Todo", 168, 38, true)
btnToggleAll:SetPoint("BOTTOMLEFT", 18, 18)

local btnCerrar = CrearBoton(CapriSmartClickMenu, "Listo", 168, 38, false)
btnCerrar:SetPoint("BOTTOMRIGHT", -18, 18)
btnCerrar:SetScript("OnClick", function()
    CapriSmartClickMenu:Hide()
end)

local function ActualizarEstadoVisual()
    btnToggleClick:SetVisualState(SmartClickDB.smartClickOn)
    btnToggleCam:SetVisualState(SmartClickDB.autoCamOn)

    local ambosActivos = SmartClickDB.smartClickOn and SmartClickDB.autoCamOn
    if ambosActivos then
        btnToggleAll:SetText("Apagar Todo")
        ColorearBorde(btnToggleAll.borde, 0.65, 0.45, 0.24, 0.90)
        if btnToggleAll.glow then btnToggleAll.glow:SetAlpha(0.35) end
    else
        btnToggleAll:SetText("Activar Todo")
        ColorearBorde(btnToggleAll.borde, 0.95, 0.76, 0.34, 1)
        if btnToggleAll.glow then btnToggleAll.glow:SetAlpha(1) end
    end

    if not SmartClickDB.smartClickOn and not SmartClickDB.autoCamOn then
        textoEstado:SetText("Ambas funciones están apagadas")
        textoEstado:SetTextColor(unpack(TEXTO_SUAVE))
    elseif InCombatLockdown() then
        textoEstado:SetText("En combate: el cambio se aplicará al salir")
        textoEstado:SetTextColor(unpack(AMBAR))
    elseif SmartClickDB.smartClickOn then
        textoEstado:SetText("En pausa mientras este menú está abierto")
        textoEstado:SetTextColor(unpack(VERDE))
    else
        textoEstado:SetText("Auto Cámara listo para usarse al caminar")
        textoEstado:SetTextColor(unpack(VERDE))
    end
end

btnToggleClick.UpdateState = ActualizarEstadoVisual
btnToggleCam.UpdateState = ActualizarEstadoVisual

btnToggleClick:SetScript("OnClick", function()
    TraerAlFrente()
    SmartClickDB.smartClickOn = not SmartClickDB.smartClickOn
    if not SmartClickDB.smartClickOn and not InCombatLockdown() and isSmartActive then
        ClearOverrideBindings(SmartClickFrame)
        isSmartActive = false
    end
    ActualizarEstadoVisual()
end)

btnToggleCam:SetScript("OnClick", function()
    TraerAlFrente()
    SmartClickDB.autoCamOn = not SmartClickDB.autoCamOn
    if not SmartClickDB.autoCamOn and autoCamTriggered
        and type(IsMouselooking) == "function" and type(MouselookStop) == "function"
        and IsMouselooking() then
        MouselookStop()
        autoCamTriggered = false
    end
    ActualizarEstadoVisual()
end)

btnToggleAll:SetScript("OnClick", function()
    TraerAlFrente()
    local activar = not (SmartClickDB.smartClickOn and SmartClickDB.autoCamOn)
    SmartClickDB.smartClickOn = activar
    SmartClickDB.autoCamOn = activar

    if not activar then
        if not InCombatLockdown() and isSmartActive then
            ClearOverrideBindings(SmartClickFrame)
            isSmartActive = false
        end
        if autoCamTriggered and type(IsMouselooking) == "function"
            and type(MouselookStop) == "function" and IsMouselooking() then
            MouselookStop()
            autoCamTriggered = false
        end
    end

    ActualizarEstadoVisual()
end)

CapriSmartClickMenu:SetScript("OnShow", function()
    if SmartClickDB and SmartClickDB.menuPos then
        CapriSmartClickMenu:ClearAllPoints()
        CapriSmartClickMenu:SetPoint(
            SmartClickDB.menuPos.p or "CENTER",
            UIParent,
            SmartClickDB.menuPos.rp or "CENTER",
            SmartClickDB.menuPos.x or 0,
            SmartClickDB.menuPos.y or 0
        )
    end
    TraerAlFrente()
    ActualizarEstadoVisual()
end)

if C then
    C.SmartClick = CapriSmartClickMenu
end

SLASH_SMARTCLICKMENU1 = "/sc"
SLASH_SMARTCLICKMENU2 = "/smartclick"
SlashCmdList["SMARTCLICKMENU"] = function()
    if type(CaprimedinaUIDB) == "table" and CaprimedinaUIDB.enableSmartClick == false then
        if C and C.Print then
            C.Print("El módulo SmartClick está apagado en la configuración principal.")
        end
        return
    end
    if CapriSmartClickMenu:IsVisible() then
        CapriSmartClickMenu:Hide()
    else
        CapriSmartClickMenu:Show()
    end
end

local function IsSmartClickEnabledGlobally()
    return type(CaprimedinaUIDB) ~= "table" or CaprimedinaUIDB.enableSmartClick ~= false
end

local function ApplySmartClicks()
    if isSmartActive or InCombatLockdown() then return end
    SetOverrideBinding(SmartClickFrame, true, "BUTTON1", "TURNORACTION")
    SetOverrideBinding(SmartClickFrame, true, "BUTTON2", "CAMERAORSELECTORMOVE")
    isSmartActive = true
end

local function RemoveSmartClicks()
    if not isSmartActive or InCombatLockdown() then return end
    ClearOverrideBindings(SmartClickFrame)
    isSmartActive = false
end

local BLOCK_FRAME_NAMES = {
    "CharacterFrame", "SpellBookFrame", "QuestLogFrame", "GossipFrame",
    "QuestFrame", "MerchantFrame", "MailFrame", "FriendsFrame",
    "LFGParentFrame", "WorldMapFrame", "GameMenuFrame", "TaxiFrame",
    "TradeFrame", "LootFrame", "TalentFrame", "MacroFrame",
    "CapriRecetasFrame", "CapriDialogoFrame", "CapriVendedorFrame",
    "CapriCorreoFrame", "CapriSubastaFrame",
}

local function CheckUIElements()
    if not SmartClickDB.smartClickOn or not IsSmartClickEnabledGlobally() or InCombatLockdown() then
        if not SmartClickDB.smartClickOn and isSmartActive and not InCombatLockdown() then
            RemoveSmartClicks()
        end
        return
    end
    if SpellIsTargeting() or GetCursorInfo() then RemoveSmartClicks(); return end

    for i = 1, STATICPOPUP_NUMDIALOGS do
        local popup = _G["StaticPopup" .. i]
        if popup and popup:IsVisible() then RemoveSmartClicks(); return end
    end

    for i = 1, NUM_CONTAINER_FRAMES do
        local bag = _G["ContainerFrame" .. i]
        if bag and bag:IsVisible() then RemoveSmartClicks(); return end
    end

    if BankFrame and BankFrame:IsVisible() then RemoveSmartClicks(); return end
    if UnifiedBagFrame and UnifiedBagFrame:IsVisible() then RemoveSmartClicks(); return end
    if UnifiedBankFrame and UnifiedBankFrame:IsVisible() then RemoveSmartClicks(); return end
    if CapriMasterConfigMenu and CapriMasterConfigMenu:IsVisible() then RemoveSmartClicks(); return end
    if CapriSmartClickMenu and CapriSmartClickMenu:IsVisible() then RemoveSmartClicks(); return end

    for i = 1, #BLOCK_FRAME_NAMES do
        local f = _G[BLOCK_FRAME_NAMES[i]]
        if f and f:IsVisible() then RemoveSmartClicks(); return end
    end

    ApplySmartClicks()
end

SmartClickFrame:RegisterEvent("PLAYER_REGEN_DISABLED")
SmartClickFrame:RegisterEvent("PLAYER_REGEN_ENABLED")
SmartClickFrame:SetScript("OnEvent", function(_, event)
    if event == "PLAYER_REGEN_DISABLED" then
        RemoveSmartClicks()
    elseif event == "PLAYER_REGEN_ENABLED" then
        CheckUIElements()
    end
    if CapriSmartClickMenu:IsVisible() then
        ActualizarEstadoVisual()
    end
end)

local timer = 0
local camTimer = 0
local mouselookOk = (type(IsMouselooking) == "function")
    and (type(MouselookStart) == "function")
    and (type(MouselookStop) == "function")
local hasGetUnitSpeed = (type(GetUnitSpeed) == "function")

SmartClickFrame:SetScript("OnUpdate", function(_, elapsed)
    local enabled = IsSmartClickEnabledGlobally()
    if not enabled then
        if isSmartActive then RemoveSmartClicks() end
        if autoCamTriggered and mouselookOk and IsMouselooking() then
            MouselookStop()
            autoCamTriggered = false
        end
        return
    end

    if SmartClickDB.autoCamOn and mouselookOk then
        camTimer = camTimer + elapsed
        if camTimer >= 0.10 then
            camTimer = 0
            local speed = hasGetUnitSpeed and GetUnitSpeed("player") or 0
            if speed > 0 then
                if not IsMouselooking() then
                    MouselookStart()
                    autoCamTriggered = true
                end
            elseif autoCamTriggered and IsMouselooking() then
                MouselookStop()
                autoCamTriggered = false
            end
        end
    elseif autoCamTriggered and mouselookOk and IsMouselooking() then
        MouselookStop()
        autoCamTriggered = false
    end

    if not SmartClickDB.smartClickOn then
        if isSmartActive then RemoveSmartClicks() end
        return
    end

    timer = timer + elapsed
    if timer >= 0.25 then
        timer = 0
        CheckUIElements()
    end
end)