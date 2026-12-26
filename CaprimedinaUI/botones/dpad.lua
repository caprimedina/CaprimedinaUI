local addonName, C = ...
local _G = _G or getfenv(0)

local MAX_OFFSET = 85

local DPAD_TEXTURE = "Interface\\AddOns\\CaprimedinaUI\\texturas\\ring_thin"

local function DpadDB()
    if type(CaprimedinaUIDB) ~= "table" then CaprimedinaUIDB = {} end
    local db = CaprimedinaUIDB
    if db.dpadVisible == nil then db.dpadVisible = true end
    if not db.dpadScale or db.dpadScale <= 0 then db.dpadScale = 0.65 end
    if not db.dpadAlpha or db.dpadAlpha <= 0 then db.dpadAlpha = 1.0 end
    return db
end

local function CreateJoystickTexture(parent, size, texturePath, alpha, layer)
    local t = parent:CreateTexture(nil, layer or "ARTWORK")
    t:SetTexture(texturePath)
    t:SetSize(size, size)
    t:SetPoint("CENTER", parent, "CENTER", 0, 0)
    t:SetVertexColor(1, 1, 1, alpha or 1)
    return t
end

local dpadAnchor = CreateFrame("Frame", "CapriDPadAnchor", UIParent)
dpadAnchor:SetSize(290, 290)
dpadAnchor:SetPoint("BOTTOMLEFT", UIParent, "BOTTOMLEFT", 186.538405950938, 160.282111106347)
dpadAnchor:SetFrameStrata("BACKGROUND")
dpadAnchor:SetBackdrop({
    bgFile = "Interface\\Tooltips\\UI-Tooltip-Background",
    tile = true, tileSize = 8
})
dpadAnchor:SetBackdropColor(0, 1, 0, 0)
dpadAnchor:SetBackdropBorderColor(0, 1, 0, 0)
dpadAnchor.marcoEdicion = C.CrearMarcoEdicion and C.CrearMarcoEdicion(dpadAnchor, 0.25, 0.90, 0.35, 2)
dpadAnchor:SetMovable(true)
dpadAnchor:SetClampedToScreen(true)
dpadAnchor:EnableMouse(false)
dpadAnchor:RegisterForDrag("LeftButton")

dpadAnchor.text = dpadAnchor:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
dpadAnchor.text:SetPoint("CENTER", dpadAnchor, "CENTER", 0, 0)
dpadAnchor.text:SetText("JOYSTICK\n(Click Der)")
dpadAnchor.text:Hide()

local stick = CreateFrame("Frame", "CapriDPad", UIParent)
stick:SetSize(290, 290)
stick:SetPoint("CENTER", dpadAnchor, "CENTER")
stick:SetFrameStrata("LOW")
stick:EnableMouse(false)

local outerRing = CreateJoystickTexture(stick, 270, DPAD_TEXTURE, 0.95, "ARTWORK")
outerRing:SetVertexColor(1, 0.86, 0.40, 0.95)

local knobFrame = CreateFrame("Frame", nil, stick)
knobFrame:SetSize(106, 106)
knobFrame:SetPoint("CENTER", stick, "CENTER", 0, 0)
knobFrame:SetFrameLevel(stick:GetFrameLevel() + 2)

local knobRing = CreateJoystickTexture(knobFrame, 96, DPAD_TEXTURE, 0.95, "OVERLAY")
knobRing:SetVertexColor(1, 0.86, 0.40, 0.95)

local knobShadow = CreateJoystickTexture(knobFrame, 100,
    "Interface\\AddOns\\CaprimedinaUI\\texturas\\disc", 0, "BACKGROUND")
knobShadow:SetVertexColor(0, 0, 0, 0)
knobShadow:SetPoint("CENTER", knobFrame, "CENTER", 0, -4)

local knobGlow = CreateJoystickTexture(knobFrame, 132,
    "Interface\\AddOns\\CaprimedinaUI\\texturas\\glow", 0, "ARTWORK")
knobGlow:SetVertexColor(1, 0.86, 0.40, 0)

local knobPop, knobPopTarget = 0, 0
local KNOB_POP_SCALE = 0.16

local function ApplyKnobPop()
    knobFrame:SetScale(1 + KNOB_POP_SCALE * knobPop)
    knobRing:SetVertexColor(
        1,
        0.86 + 0.12 * knobPop,
        0.40 + 0.30 * knobPop,
        0.95 + 0.05 * knobPop
    )
    knobGlow:SetVertexColor(1, 0.86, 0.40, 0.55 * knobPop)
    knobShadow:SetVertexColor(0, 0, 0, 0.45 * knobPop)
end

ApplyKnobPop()

local kUp, kDown, kLeft, kRight = false, false, false, false

local function KeyboardKnob()
    local dx, dy = 0, 0
    if kUp then dy = dy + 1 end
    if kDown then dy = dy - 1 end
    if kLeft then dx = dx - 1 end
    if kRight then dx = dx + 1 end

    if dx ~= 0 and dy ~= 0 then
        dx = dx * 0.7071
        dy = dy * 0.7071
    end
    knobFrame:ClearAllPoints()
    knobFrame:SetPoint("CENTER", stick, "CENTER", dx * MAX_OFFSET, dy * MAX_OFFSET)

    local m = math.sqrt(dx * dx + dy * dy)
    if m > 1 then m = 1 end
    knobPopTarget = m
end

stick:SetScript("OnUpdate", function(self, elapsed)
    if knobPop == knobPopTarget then return end
    local step = (elapsed or 0.016) * 9
    local diff = knobPopTarget - knobPop
    if math.abs(diff) <= step then
        knobPop = knobPopTarget
    else
        knobPop = knobPop + (diff > 0 and step or -step)
    end
    ApplyKnobPop()
end)

hooksecurefunc("MoveForwardStart",  function() kUp = true    KeyboardKnob() end)
hooksecurefunc("MoveForwardStop",   function() kUp = false   KeyboardKnob() end)
hooksecurefunc("MoveBackwardStart", function() kDown = true  KeyboardKnob() end)
hooksecurefunc("MoveBackwardStop",  function() kDown = false KeyboardKnob() end)
hooksecurefunc("TurnLeftStart",     function() kLeft = true  KeyboardKnob() end)
hooksecurefunc("TurnLeftStop",      function() kLeft = false KeyboardKnob() end)
hooksecurefunc("StrafeLeftStart",   function() kLeft = true  KeyboardKnob() end)
hooksecurefunc("StrafeLeftStop",    function() kLeft = false KeyboardKnob() end)
hooksecurefunc("TurnRightStart",    function() kRight = true  KeyboardKnob() end)
hooksecurefunc("TurnRightStop",     function() kRight = false KeyboardKnob() end)
hooksecurefunc("StrafeRightStart",  function() kRight = true  KeyboardKnob() end)
hooksecurefunc("StrafeRightStop",   function() kRight = false KeyboardKnob() end)

local function ApplyDPadLayout()
    local db = DpadDB()
    if db.dpadVisible then stick:Show() else stick:Hide() end
    stick:SetScale(db.dpadScale)
    stick:SetAlpha(db.dpadAlpha)
    dpadAnchor:SetScale(db.dpadScale)
end

C.DPadAplicar = ApplyDPadLayout

local dpadMenu = CreateFrame("Frame", "CapriDPadMenu", UIParent)
dpadMenu:SetFrameStrata("TOOLTIP")
dpadMenu:SetClampedToScreen(true)
dpadMenu:SetSize(480, 278)
dpadMenu:SetPoint("CENTER", UIParent, "CENTER", 0, 0)
C.StyleWindow(dpadMenu)
dpadMenu:SetMovable(true)
dpadMenu:EnableMouse(true)
dpadMenu:RegisterForDrag("LeftButton")
dpadMenu:SetScript("OnDragStart", function(self) self:StartMoving() end)
dpadMenu:SetScript("OnDragStop", function(self) self:StopMovingOrSizing() end)
dpadMenu:Hide()

local dmTitle = dpadMenu:CreateFontString(nil, "OVERLAY")
C.SetOutlineFont(dmTitle, 22)
dmTitle:SetPoint("TOP", dpadMenu, "TOP", 0, -18)
dmTitle:SetText("AJUSTES DE JOYSTICK")
dmTitle:SetTextColor(1, 1, 1)

local dmClose = C.CreateStyledClose(dpadMenu)
dmClose:SetSize(54, 46)
if dmClose.text then C.SetOutlineFont(dmClose.text, 20) end

local dmScaleVal = dpadMenu:CreateFontString(nil, "OVERLAY")
C.SetOutlineFont(dmScaleVal, 19)
dmScaleVal:SetJustifyH("RIGHT")
local dmAlphaVal = dpadMenu:CreateFontString(nil, "OVERLAY")
C.SetOutlineFont(dmAlphaVal, 19)
dmAlphaVal:SetJustifyH("RIGHT")

local dmToggle = C.CreateStyledButton(dpadMenu, "Visible", 260, 50, true)
if dmToggle.text then C.SetOutlineFont(dmToggle.text, 17) end

local function DpadMenuUpdate()
    local db = DpadDB()
    dmScaleVal:SetText(string.format("%.2f", db.dpadScale))
    dmAlphaVal:SetText(string.format("%.0f%%", db.dpadAlpha * 100))
    dmToggle:SetText(db.dpadVisible and "|cff00ff00Visible|r" or "|cffff0000Oculto|r")
end

local function DpadAdjustScale(delta)
    local db = DpadDB()
    local v = db.dpadScale + delta
    if v < 0.5 then v = 0.5 end
    if v > 2.0 then v = 2.0 end
    db.dpadScale = v
    ApplyDPadLayout(); DpadMenuUpdate()
end

local function DpadAdjustAlpha(delta)
    local db = DpadDB()
    local v = db.dpadAlpha + delta
    if v < 0.1 then v = 0.1 end
    if v > 1.0 then v = 1.0 end
    db.dpadAlpha = v
    ApplyDPadLayout(); DpadMenuUpdate()
end

local dmLabel1 = dpadMenu:CreateFontString(nil, "OVERLAY")
C.SetOutlineFont(dmLabel1, 18); dmLabel1:SetPoint("TOPLEFT", 24, -96); dmLabel1:SetText("Escala:")
dmScaleVal:SetPoint("TOPRIGHT", -178, -96)

local dmScaleMinus = C.CreateStyledButton(dpadMenu, "-", 64, 46); dmScaleMinus:SetPoint("TOPRIGHT", -98, -82)
if dmScaleMinus.text then C.SetOutlineFont(dmScaleMinus.text, 24) end
dmScaleMinus:SetScript("OnClick", function() DpadAdjustScale(-0.05) end)

local dmScalePlus = C.CreateStyledButton(dpadMenu, "+", 64, 46); dmScalePlus:SetPoint("TOPRIGHT", -22, -82)
if dmScalePlus.text then C.SetOutlineFont(dmScalePlus.text, 24) end
dmScalePlus:SetScript("OnClick", function() DpadAdjustScale(0.05) end)

local dmLabel2 = dpadMenu:CreateFontString(nil, "OVERLAY")
C.SetOutlineFont(dmLabel2, 18); dmLabel2:SetPoint("TOPLEFT", 24, -156); dmLabel2:SetText("Opacidad:")
dmAlphaVal:SetPoint("TOPRIGHT", -178, -156)

local dmAlphaMinus = C.CreateStyledButton(dpadMenu, "-", 64, 46); dmAlphaMinus:SetPoint("TOPRIGHT", -98, -142)
if dmAlphaMinus.text then C.SetOutlineFont(dmAlphaMinus.text, 24) end
dmAlphaMinus:SetScript("OnClick", function() DpadAdjustAlpha(-0.05) end)

local dmAlphaPlus = C.CreateStyledButton(dpadMenu, "+", 64, 46); dmAlphaPlus:SetPoint("TOPRIGHT", -22, -142)
if dmAlphaPlus.text then C.SetOutlineFont(dmAlphaPlus.text, 24) end
dmAlphaPlus:SetScript("OnClick", function() DpadAdjustAlpha(0.05) end)

dmToggle:SetPoint("TOP", dpadMenu, "TOP", 0, -206)
dmToggle:SetScript("OnClick", function()
    local db = DpadDB()
    db.dpadVisible = not db.dpadVisible
    ApplyDPadLayout(); DpadMenuUpdate()
end)

local function EstilizarDPadMenu()
    if not C.BAG_MEDIA or not C.CrearBorde9 then
        return
    end

    local M = C.BAG_MEDIA
    local CrearBorde9 = C.CrearBorde9
    local ColocarBorde9 = C.ColocarBorde9
    local StyleLeatherButton = C.StyleLeatherButton

    dpadAnchor:SetBackdrop({
        bgFile = M .. "bolsa_cuerpo",
        tile = true,
        tileSize = 64,
    })
    dpadAnchor:SetBackdropColor(0.16, 0.11, 0.07, 0)
    dpadAnchor:SetBackdropBorderColor(0.25, 0.90, 0.35, 0)
    dpadAnchor.marcoEdicion = C.CrearMarcoEdicion and C.CrearMarcoEdicion(dpadAnchor, 0.25, 0.90, 0.35, 2)
    if dpadAnchor.text then
        C.SetOutlineFont(dpadAnchor.text, 12)
        dpadAnchor.text:SetTextColor(1, 0.86, 0.48)
    end

    dpadMenu:SetSize(480, 278)
    dpadMenu:SetBackdrop({ bgFile = M .. "bolsa_cuerpo", tile = true, tileSize = 128 })
    dpadMenu:SetBackdropColor(1, 1, 1, 1)
    local borde = CrearBorde9(dpadMenu, M .. "bolsa_borde", 128, 32)
    ColocarBorde9(borde, 480, 278, 32)

    local banda = CreateFrame("Frame", nil, dpadMenu)
    banda:SetPoint("TOPLEFT", 2, -2)
    banda:SetPoint("TOPRIGHT", -2, -2)
    banda:SetHeight(62)
    banda:SetFrameLevel(dpadMenu:GetFrameLevel())
    banda:SetBackdrop({ bgFile = M .. "bolsa_solapa_cuerpo", tile = true, tileSize = 128 })
    local bordeBanda = CrearBorde9(banda, M .. "bolsa_solapa_borde", 64, 16)
    ColocarBorde9(bordeBanda, 476, 62, 16)

    dmTitle:SetParent(banda)
    dmTitle:ClearAllPoints()
    dmTitle:SetPoint("LEFT", banda, "LEFT", 22, 0)
    dmTitle:SetPoint("RIGHT", banda, "RIGHT", -84, 0)
    dmTitle:SetJustifyH("LEFT")
    C.SetOutlineFont(dmTitle, 22)
    dmTitle:SetTextColor(1, 0.90, 0.65)

    dmClose:ClearAllPoints()
    dmClose:SetPoint("TOPRIGHT", -10, -10)
    dmClose:SetSize(54, 46)
    dmClose:SetFrameLevel(banda:GetFrameLevel() + 2)
    StyleLeatherButton(dmClose)
    if dmClose.text then C.SetOutlineFont(dmClose.text, 20) end

    dmLabel1:ClearAllPoints(); dmLabel1:SetPoint("TOPLEFT", 24, -96)
    dmScaleVal:ClearAllPoints(); dmScaleVal:SetPoint("TOPRIGHT", -178, -96)
    dmScaleMinus:ClearAllPoints(); dmScaleMinus:SetPoint("TOPRIGHT", -98, -82)
    dmScalePlus:ClearAllPoints(); dmScalePlus:SetPoint("TOPRIGHT", -22, -82)

    dmLabel2:ClearAllPoints(); dmLabel2:SetPoint("TOPLEFT", 24, -156)
    dmAlphaVal:ClearAllPoints(); dmAlphaVal:SetPoint("TOPRIGHT", -178, -156)
    dmAlphaMinus:ClearAllPoints(); dmAlphaMinus:SetPoint("TOPRIGHT", -98, -142)
    dmAlphaPlus:ClearAllPoints(); dmAlphaPlus:SetPoint("TOPRIGHT", -22, -142)

    dmToggle:ClearAllPoints(); dmToggle:SetPoint("TOP", dpadMenu, "TOP", 0, -206)

    C.SetOutlineFont(dmLabel1, 18); dmLabel1:SetTextColor(0.85, 0.78, 0.65)
    C.SetOutlineFont(dmLabel2, 18); dmLabel2:SetTextColor(0.85, 0.78, 0.65)
    C.SetOutlineFont(dmScaleVal, 19); dmScaleVal:SetTextColor(0.96, 0.92, 0.84)
    C.SetOutlineFont(dmAlphaVal, 19); dmAlphaVal:SetTextColor(0.96, 0.92, 0.84)

    StyleLeatherButton(dmScaleMinus)
    StyleLeatherButton(dmScalePlus)
    StyleLeatherButton(dmAlphaMinus)
    StyleLeatherButton(dmAlphaPlus)
    StyleLeatherButton(dmToggle)
    if dmScaleMinus.text then C.SetOutlineFont(dmScaleMinus.text, 24) end
    if dmScalePlus.text then C.SetOutlineFont(dmScalePlus.text, 24) end
    if dmAlphaMinus.text then C.SetOutlineFont(dmAlphaMinus.text, 24) end
    if dmAlphaPlus.text then C.SetOutlineFont(dmAlphaPlus.text, 24) end
    if dmToggle.text then C.SetOutlineFont(dmToggle.text, 17) end
end

EstilizarDPadMenu()

dpadAnchor:SetScript("OnDragStart", function(self) self:StartMoving() end)
dpadAnchor:SetScript("OnDragStop", function(self)
    self:StopMovingOrSizing()
    local point, _, relPoint, x, y = self:GetPoint()
    CaprimedinaUIDB.dpadPoint, CaprimedinaUIDB.dpadRelPoint, CaprimedinaUIDB.dpadX, CaprimedinaUIDB.dpadY = point, relPoint, x, y
end)
dpadAnchor:SetScript("OnMouseUp", function(self, button)
    if button == "RightButton" and CapriMasterEditControl and CapriMasterEditControl:IsVisible() then
        DpadMenuUpdate()
        if C.CerrarMenusEdicion then C.CerrarMenusEdicion(dpadMenu) end
        dpadMenu:Show()
    end
end)

C.RegisterEditMode(function(editing)
    dpadAnchor:EnableMouse(editing)
    local alpha = editing and 0.72 or 0
    dpadAnchor:SetBackdropColor(0.16, 0.11, 0.07, alpha)
    dpadAnchor:SetBackdropBorderColor(0.25, 0.90, 0.35, editing and 0.95 or 0)
    if dpadAnchor.marcoEdicion then
        if editing then dpadAnchor.marcoEdicion:Mostrar(0.25, 0.90, 0.35, 1) else dpadAnchor.marcoEdicion:Ocultar() end
    end
    if editing then dpadAnchor:SetFrameStrata("DIALOG"); dpadAnchor.text:Show(); stick:EnableMouse(false)
    else dpadAnchor:SetFrameStrata("BACKGROUND"); dpadAnchor.text:Hide(); dpadMenu:Hide(); stick:EnableMouse(false) end
end)

SLASH_CAPRIDPAD1 = "/dpad"
SlashCmdList["CAPRIDPAD"] = function()
    local db = DpadDB(); db.dpadVisible = not db.dpadVisible
    ApplyDPadLayout()
    C.Print("Joystick: " .. (db.dpadVisible and "|cff00ff00Visible|r" or "|cffff0000Oculto|r"))
end

local dpadInit = CreateFrame("Frame")
dpadInit:RegisterEvent("VARIABLES_LOADED")
dpadInit:SetScript("OnEvent", function()
    local db = DpadDB()

    if db.dpadPoint == "LEFT" then
        db.dpadPoint = "BOTTOMLEFT"
        db.dpadRelPoint = "BOTTOMLEFT"
        db.dpadX = 29
        db.dpadY = 29
    end

    if db.dpadPoint == "BOTTOMLEFT" and db.dpadX == 55 and db.dpadY == 110 then
        db.dpadX = 29
        db.dpadY = 29
    end

    if (db.dpadDefaultsVersion or 0) < 2 then
        if db.dpadAlpha == nil or db.dpadAlpha <= 0.3 then db.dpadAlpha = 1.0 end
        if db.dpadScale == nil or db.dpadScale == 1 then db.dpadScale = 0.65 end
        if db.dpadPoint == nil or (db.dpadPoint == "BOTTOMLEFT" and db.dpadX == 29 and db.dpadY == 29) then
            db.dpadPoint, db.dpadRelPoint = "BOTTOMLEFT", "BOTTOMLEFT"
            db.dpadX, db.dpadY = 186.538405950938, 160.282111106347
        end
        db.dpadDefaultsVersion = 2
    end

    if db.dpadPoint then
        dpadAnchor:ClearAllPoints()
        dpadAnchor:SetPoint(db.dpadPoint, UIParent, db.dpadRelPoint, db.dpadX, db.dpadY)
    end
    ApplyDPadLayout()
end)
