local _G = _G or getfenv(0)
local unpack = _G.unpack or (_G.table and _G.table.unpack)
local C = _G.CapriUI

local ADDON_NAME = "UI Escalador"
local ESCALA_MIN = 0.50
local ESCALA_MAX = 2.00
local ESCALA_PASO = 0.05

local valorSeleccionado = 1.0
local escalaActiva = 1.0

local ORO = { 0.86, 0.70, 0.36 }
local ORO_CLARO = { 1.00, 0.90, 0.65 }
local TEXTO = { 0.94, 0.90, 0.82 }
local TEXTO_SUAVE = { 0.70, 0.64, 0.54 }
local VERDE = { 0.45, 0.90, 0.45 }
local AMBAR = { 1.00, 0.72, 0.28 }

local function GetDB()
    if type(CaprimedinaUIDB) ~= "table" then
        CaprimedinaUIDB = {}
    end
    if CaprimedinaUIDB.enableEscala == nil then
        CaprimedinaUIDB.enableEscala = true
    end
    if CaprimedinaUIDB.escalaValor == nil then
        CaprimedinaUIDB.escalaValor = 1.0
    end
    return CaprimedinaUIDB
end

local function ClampScale(value)
    value = tonumber(value) or 1.0
    if value < ESCALA_MIN then
        value = ESCALA_MIN
    elseif value > ESCALA_MAX then
        value = ESCALA_MAX
    end
    return math.floor(value * 100 + 0.5) / 100
end

local function Percent(value)
    return math.floor(ClampScale(value) * 100 + 0.5)
end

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

local W, H = 384, 332
local frame = CreateFrame("Frame", "UIEscaladorFrame", UIParent)
frame:SetSize(W, H)
frame:SetPoint("CENTER")
frame:SetFrameStrata("DIALOG")
frame:SetFrameLevel(110)
frame:SetToplevel(true)
frame:EnableMouse(true)
frame:SetMovable(true)
frame:SetClampedToScreen(true)
frame:Hide()

if type(UISpecialFrames) == "table" then
    local existe = false
    for _, nombre in ipairs(UISpecialFrames) do
        if nombre == "UIEscaladorFrame" then
            existe = true
            break
        end
    end
    if not existe then
        table.insert(UISpecialFrames, "UIEscaladorFrame")
    end
end

local function TraerAlFrente()
    if C and type(C.AlFrente) == "function" then
        C.AlFrente(frame)
    elseif frame.Raise then
        pcall(frame.Raise, frame)
    end
end

local tieneTexturasCapri = C and C.BAG_MEDIA and C.CrearBorde9 and C.ColocarBorde9
if tieneTexturasCapri then
    local M = C.BAG_MEDIA
    frame:SetBackdrop({ bgFile = M .. "bolsa_cuerpo", tile = true, tileSize = 128 })
    frame:SetBackdropColor(1, 1, 1, 1)
    local borde = C.CrearBorde9(frame, M .. "bolsa_borde", 128, 32)
    C.ColocarBorde9(borde, W, H, 32)

    if C.media then
        local posiciones = {
            { 10, -10 },
            { W - 20, -10 },
            { 10, -(H - 20) },
            { W - 20, -(H - 20) },
        }
        for _, pos in ipairs(posiciones) do
            local r = frame:CreateTexture(nil, "OVERLAY")
            r:SetTexture(C.media .. "remache")
            r:SetSize(11, 11)
            r:SetPoint("TOPLEFT", pos[1], pos[2])
        end
    end
elseif C and C.StyleWindow then
    C.StyleWindow(frame)
end

local banda = CreateFrame("Frame", nil, frame)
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
    frame:StartMoving()
end)
banda:SetScript("OnDragStop", function()
    frame:StopMovingOrSizing()
    local db = GetDB()
    local p, _, rp, x, y = frame:GetPoint()
    db.escalaPos = { p = p, rp = rp, x = x, y = y }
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
iconoTex:SetTexture("Interface\\Icons\\INV_Misc_Spyglass_03")
iconoTex:SetTexCoord(0.08, 0.92, 0.08, 0.92)
BordeFino(iconoFrame, 0.72, 0.56, 0.26, 0.95)

local titulo = CrearTexto(banda, 18, ORO_CLARO)
titulo:SetPoint("TOPLEFT", 60, -10)
titulo:SetText("Escala de Interfaz")

local subtitulo = CrearTexto(banda, 10, TEXTO_SUAVE)
subtitulo:SetPoint("TOPLEFT", 60, -33)
subtitulo:SetText("Ajusta el tamaño visual de la pantalla")

local closeX = CrearBoton(banda, "X", 32, 32, true)
closeX:SetPoint("TOPRIGHT", -12, -12)
closeX:SetScript("OnClick", function()
    frame:Hide()
end)

local cardEstado = CreateFrame("Frame", nil, frame)
cardEstado:SetPoint("TOPLEFT", 18, -68)
cardEstado:SetSize(W - 36, 68)
cardEstado:SetBackdrop({ bgFile = "Interface\\ChatFrame\\ChatFrameBackground" })
cardEstado:SetBackdropColor(0.025, 0.018, 0.012, 0.94)
BordeFino(cardEstado, 0.55, 0.42, 0.20, 0.90)

local divisor = cardEstado:CreateTexture(nil, "ARTWORK")
divisor:SetTexture("Interface\\Buttons\\WHITE8X8")
divisor:SetVertexColor(0.45, 0.35, 0.18, 0.55)
divisor:SetPoint("TOP", cardEstado, "TOP", 0, -10)
divisor:SetPoint("BOTTOM", cardEstado, "BOTTOM", 0, 10)
divisor:SetWidth(1)

local lblActiva = CrearTexto(cardEstado, 10, TEXTO_SUAVE)
lblActiva:SetPoint("TOP", cardEstado, "TOPLEFT", (W - 36) * 0.25, -10)
lblActiva:SetText("ESCALA ACTIVA")

local valActiva = CrearTexto(cardEstado, 22, VERDE)
valActiva:SetPoint("TOP", lblActiva, "BOTTOM", 0, -6)
valActiva:SetText("100%")

local lblSel = CrearTexto(cardEstado, 10, ORO)
lblSel:SetPoint("TOP", cardEstado, "TOPLEFT", (W - 36) * 0.75, -10)
lblSel:SetText("SELECCIONADA")

local valSel = CrearTexto(cardEstado, 22, ORO_CLARO)
valSel:SetPoint("TOP", lblSel, "BOTTOM", 0, -6)
valSel:SetText("100%")

local badgeEstado = CrearTexto(frame, 11, TEXTO_SUAVE)
badgeEstado:SetPoint("TOP", cardEstado, "BOTTOM", 0, -6)
badgeEstado:SetText("La escala seleccionada ya está aplicada")

local ctrlRow = CreateFrame("Frame", nil, frame)
ctrlRow:SetPoint("TOPLEFT", 18, -162)
ctrlRow:SetSize(W - 36, 48)

local btnMenos = CrearBoton(ctrlRow, "-", 34, 34, false)
btnMenos:SetPoint("LEFT", 0, 6)
if btnMenos.text and C and C.SetOutlineFont then
    C.SetOutlineFont(btnMenos.text, 18)
end

local btnMas = CrearBoton(ctrlRow, "+", 34, 34, false)
btnMas:SetPoint("RIGHT", 0, 6)
if btnMas.text and C and C.SetOutlineFont then
    C.SetOutlineFont(btnMas.text, 18)
end

local slider = CreateFrame("Slider", "UIEscaladorSlider", ctrlRow)
slider:SetOrientation("HORIZONTAL")
slider:SetPoint("LEFT", btnMenos, "RIGHT", 10, 0)
slider:SetPoint("RIGHT", btnMas, "LEFT", -10, 0)
slider:SetHeight(24)
slider:SetMinMaxValues(ESCALA_MIN, ESCALA_MAX)
slider:SetValueStep(ESCALA_PASO)
slider:EnableMouse(true)
slider:EnableMouseWheel(true)

local trackBg = slider:CreateTexture(nil, "BACKGROUND")
trackBg:SetTexture("Interface\\Buttons\\WHITE8X8")
trackBg:SetVertexColor(0.04, 0.03, 0.02, 0.96)
trackBg:SetPoint("LEFT", 8, 0)
trackBg:SetPoint("RIGHT", -8, 0)
trackBg:SetHeight(10)

local trackBorder = CreateFrame("Frame", nil, slider)
trackBorder:SetPoint("LEFT", 8, 0)
trackBorder:SetPoint("RIGHT", -8, 0)
trackBorder:SetHeight(10)
BordeFino(trackBorder, 0.55, 0.42, 0.20, 0.90)

local trackFill = slider:CreateTexture(nil, "ARTWORK")
trackFill:SetTexture("Interface\\TargetingFrame\\UI-StatusBar")
trackFill:SetVertexColor(0.92, 0.65, 0.16, 0.95)
trackFill:SetPoint("LEFT", trackBorder, "LEFT", 1, 0)
trackFill:SetHeight(8)
trackFill:SetWidth(1)

local tick100 = slider:CreateTexture(nil, "OVERLAY")
tick100:SetTexture("Interface\\Buttons\\WHITE8X8")
tick100:SetVertexColor(1, 0.90, 0.65, 0.75)
tick100:SetSize(2, 14)

slider:SetThumbTexture("Interface\\Buttons\\UI-SliderBar-Button")
local thumb = slider:GetThumbTexture()
if thumb then
    thumb:SetSize(28, 28)
    thumb:SetVertexColor(1.0, 0.84, 0.38, 1)
    thumb:SetAlpha(1)
end

local lblMin = CrearTexto(ctrlRow, 10, TEXTO_SUAVE)
lblMin:SetPoint("TOPLEFT", trackBorder, "BOTTOMLEFT", 0, -4)
lblMin:SetText("50%")

local lblMid = CrearTexto(ctrlRow, 10, ORO)
lblMid:SetPoint("TOP", tick100, "BOTTOM", 0, -2)
lblMid:SetText("100%")

local lblMax = CrearTexto(ctrlRow, 10, TEXTO_SUAVE)
lblMax:SetPoint("TOPRIGHT", trackBorder, "BOTTOMRIGHT", 0, -4)
lblMax:SetText("200%")

local function ActualizarBarraSlider(value)
    local anchoTrack = (trackBorder:GetWidth() or 240) - 2
    if anchoTrack < 10 then anchoTrack = 240 end
    local t = (ClampScale(value) - ESCALA_MIN) / (ESCALA_MAX - ESCALA_MIN)
    t = math.max(0, math.min(1, t))
    trackFill:SetWidth(math.max(1, anchoTrack * t))

    local t100 = (1.0 - ESCALA_MIN) / (ESCALA_MAX - ESCALA_MIN)
    tick100:ClearAllPoints()
    tick100:SetPoint("CENTER", trackBorder, "LEFT", 1 + anchoTrack * t100, 0)
end

slider:HookScript("OnSizeChanged", function()
    ActualizarBarraSlider(valorSeleccionado)
end)

local PRESETS = { 0.70, 0.85, 1.00, 1.15, 1.30 }
local presetBtns = {}

local presetRow = CreateFrame("Frame", nil, frame)
presetRow:SetPoint("TOPLEFT", 18, -220)
presetRow:SetSize(W - 36, 32)

local gapPreset = 6
local anchoPreset = math.floor(((W - 36) - gapPreset * (#PRESETS - 1)) / #PRESETS)

for i, val in ipairs(PRESETS) do
    local pBtn = CrearBoton(presetRow, Percent(val) .. "%", anchoPreset, 30, false)
    pBtn:SetPoint("LEFT", (i - 1) * (anchoPreset + gapPreset), 0)
    if pBtn.text and C and C.SetOutlineFont then
        C.SetOutlineFont(pBtn.text, 11)
    end
    pBtn.presetVal = val
    pBtn:SetScript("OnClick", function()
        TraerAlFrente()
        slider:SetValue(val)
    end)
    presetBtns[i] = pBtn
end

local btnAplicar = CrearBoton(frame, "Aplicar", 166, 38, true)
btnAplicar:SetPoint("BOTTOMLEFT", 18, 18)

local btnReset = CrearBoton(frame, "Reset 100%", 166, 38, false)
btnReset:SetPoint("BOTTOMRIGHT", -18, 18)

local function UpdateValueText(value)
    value = ClampScale(value)
    local pctSel = Percent(value)
    local pctAct = Percent(escalaActiva)

    valActiva:SetText(pctAct .. "%")
    valSel:SetText(pctSel .. "%")
    ActualizarBarraSlider(value)

    if pctSel ~= pctAct then
        valSel:SetTextColor(unpack(AMBAR))
        badgeEstado:SetText("Pulsa «Aplicar» para cambiar de " .. pctAct .. "% a " .. pctSel .. "%")
        badgeEstado:SetTextColor(unpack(AMBAR))
        ColorearBorde(btnAplicar.borde, 0.98, 0.78, 0.32, 1)
        if btnAplicar.glow then btnAplicar.glow:SetAlpha(1) end
    else
        valSel:SetTextColor(unpack(ORO_CLARO))
        badgeEstado:SetText("Escala actual aplicada (" .. pctAct .. "%)")
        badgeEstado:SetTextColor(unpack(VERDE))
        ColorearBorde(btnAplicar.borde, 0.72, 0.56, 0.26, 0.85)
        if btnAplicar.glow then btnAplicar.glow:SetAlpha(0.45) end
    end

    for _, pBtn in ipairs(presetBtns) do
        local esSel = (Percent(pBtn.presetVal) == pctSel)
        if esSel then
            ColorearBorde(pBtn.borde, 0.95, 0.76, 0.34, 1)
            if pBtn.text then pBtn.text:SetTextColor(unpack(ORO_CLARO)) end
        else
            ColorearBorde(pBtn.borde, 0.48, 0.38, 0.18, 0.80)
            if pBtn.text then pBtn.text:SetTextColor(unpack(TEXTO)) end
        end
    end
end

slider:SetScript("OnValueChanged", function(_, value)
    valorSeleccionado = ClampScale(value)
    UpdateValueText(valorSeleccionado)
end)

slider:SetScript("OnMouseWheel", function(_, delta)
    local nuevo = ClampScale(valorSeleccionado + (delta > 0 and ESCALA_PASO or -ESCALA_PASO))
    slider:SetValue(nuevo)
end)

local function ConectarAutoRepeticion(btn, deltaDir)
    local mant = false
    local espera = 0
    local repFrame = CreateFrame("Frame", nil, btn)
    repFrame:SetScript("OnUpdate", function(_, dt)
        if not mant then return end
        if IsMouseButtonDown and not IsMouseButtonDown("LeftButton") then
            mant = false
            return
        end
        espera = espera - (dt or 0)
        if espera <= 0 then
            local nuevo = ClampScale(valorSeleccionado + deltaDir * ESCALA_PASO)
            if nuevo ~= valorSeleccionado then
                slider:SetValue(nuevo)
            end
            espera = 0.09
        end
    end)
    btn:HookScript("OnMouseDown", function(_, boton)
        if boton == "LeftButton" then
            TraerAlFrente()
            mant = true
            espera = 0.38
        end
    end)
    btn:HookScript("OnMouseUp", function() mant = false end)
    btn:HookScript("OnHide", function() mant = false end)
end

ConectarAutoRepeticion(btnMenos, -1)
ConectarAutoRepeticion(btnMas, 1)

btnMenos:SetScript("OnClick", function()
    TraerAlFrente()
    slider:SetValue(ClampScale(valorSeleccionado - ESCALA_PASO))
end)

btnMas:SetScript("OnClick", function()
    TraerAlFrente()
    slider:SetValue(ClampScale(valorSeleccionado + ESCALA_PASO))
end)

function frame:Refresh()
    local actual = ClampScale(UIParent:GetScale())
    escalaActiva = actual
    valorSeleccionado = actual
    slider:SetValue(actual)
    UpdateValueText(actual)
end

function frame:UpdateFromDB()
    local db = GetDB()
    local actual = ClampScale(UIParent:GetScale())
    escalaActiva = actual

    local value = db.enableEscala and ClampScale(db.escalaValor or actual) or 1.0
    valorSeleccionado = value
    slider:SetValue(value)
    UpdateValueText(value)
end

local function ApplyScale(value, showMessage)
    local db = GetDB()
    value = ClampScale(value)

    db.enableEscala = true
    db.escalaValor = value
    valorSeleccionado = value
    escalaActiva = value

    UIParent:SetScale(value)
    pcall(SetCVar, "useUiScale", "1")
    pcall(SetCVar, "uiscale", tostring(value))

    if showMessage and C and C.Print then
        C.Print("[" .. ADDON_NAME .. "] Escala aplicada: " .. Percent(value) .. "%")
    end

    UpdateValueText(value)
end

btnAplicar:SetScript("OnClick", function()
    TraerAlFrente()
    ApplyScale(valorSeleccionado, true)
end)

btnReset:SetScript("OnClick", function()
    TraerAlFrente()
    slider:SetValue(1.0)
    ApplyScale(1.0, false)
    if C and C.Print then
        C.Print("[" .. ADDON_NAME .. "] Escala reiniciada a 100%")
    end
end)

frame:SetScript("OnShow", function()
    local db = GetDB()
    if db.escalaPos then
        frame:ClearAllPoints()
        frame:SetPoint(
            db.escalaPos.p or "CENTER",
            UIParent,
            db.escalaPos.rp or "CENTER",
            db.escalaPos.x or 0,
            db.escalaPos.y or 0
        )
    end
    TraerAlFrente()
    frame:Refresh()
end)

function CaprimedinaApplyEscala(enabled, value)
    local db = GetDB()
    db.enableEscala = (enabled ~= false)
    if db.enableEscala then
        ApplyScale(value or db.escalaValor or 1.0, false)
    else
        UIParent:SetScale(1.0)
        pcall(SetCVar, "useUiScale", "0")
        pcall(SetCVar, "uiscale", "1")
        escalaActiva = 1.0
        valorSeleccionado = 1.0
        slider:SetValue(1.0)
        UpdateValueText(1.0)
    end
end

if C then
    C.Escala = frame
end

SLASH_UIESCALADOR1 = "/escala"
SLASH_UIESCALADOR2 = "/uiscale"
SlashCmdList["UIESCALADOR"] = function()
    local db = GetDB()
    if not db.enableEscala then
        if C and C.Print then
            C.Print("[" .. ADDON_NAME .. "] La escala está desactivada en la configuración.")
        end
        return
    end
    if frame:IsShown() then
        frame:Hide()
    else
        frame:Refresh()
        frame:Show()
    end
end

local loader = CreateFrame("Frame")
loader:RegisterEvent("VARIABLES_LOADED")
loader:SetScript("OnEvent", function()
    local db = GetDB()

    if db.enableEscala then
        local value = ClampScale(db.escalaValor or UIParent:GetScale())
        UIParent:SetScale(value)
        pcall(SetCVar, "useUiScale", "1")
        pcall(SetCVar, "uiscale", tostring(value))
        escalaActiva = value
    else
        UIParent:SetScale(1.0)
        pcall(SetCVar, "useUiScale", "0")
        pcall(SetCVar, "uiscale", "1")
        escalaActiva = 1.0
    end

    frame:UpdateFromDB()

    if C and C.Print then
        C.Print("[" .. ADDON_NAME .. "] Cargado. Usa /escala o /uiscale")
    end
end)