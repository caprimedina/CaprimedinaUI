local _G = _G or getfenv(0)
local unpack = _G.unpack or _G.table.unpack
local C = _G.CapriUI

_G.CapriUIState = _G.CapriUIState or {}
if _G.CapriUIState.dragging == nil then _G.CapriUIState.dragging = false end
if _G.CapriUIState.dragOwner == nil then _G.CapriUIState.dragOwner = nil end

local function G(name)
    return _G[name]
end

local KB_W, KB_H = 1060, 390
local TOP_H      = 56

local colChassis      = { 0.06, 0.055, 0.05, 0.96 }
local colKey          = { 0.16, 0.155, 0.15, 0.98 }
local colKeyHover     = { 0.26, 0.24,  0.21, 1.00 }
local colKeyPress     = { 0.60, 0.45,  0.18, 1.00 }
local colSpecial      = { 0.24, 0.19,  0.13, 0.98 }
local colSpecHover    = { 0.36, 0.28,  0.18, 1.00 }
local colSpecPress    = { 0.72, 0.52,  0.22, 1.00 }
local colEnter        = { 0.14, 0.34,  0.18, 0.98 }
local colEnterHover   = { 0.20, 0.48,  0.25, 1.00 }
local colEnterPress   = { 0.32, 0.66,  0.38, 1.00 }
local colShiftActive  = { 0.56, 0.40,  0.14, 1.00 }

local function BordeFino(f, r, g, b, a)
    local t1 = f:CreateTexture(nil, "OVERLAY")
    t1:SetTexture("Interface\\Buttons\\WHITE8X8")
    t1:SetPoint("TOPLEFT", 0, 0)
    t1:SetPoint("TOPRIGHT", 0, 0)
    t1:SetHeight(1)

    local t2 = f:CreateTexture(nil, "OVERLAY")
    t2:SetTexture("Interface\\Buttons\\WHITE8X8")
    t2:SetPoint("BOTTOMLEFT", 0, 0)
    t2:SetPoint("BOTTOMRIGHT", 0, 0)
    t2:SetHeight(1)

    local t3 = f:CreateTexture(nil, "OVERLAY")
    t3:SetTexture("Interface\\Buttons\\WHITE8X8")
    t3:SetPoint("TOPLEFT", 0, -1)
    t3:SetPoint("BOTTOMLEFT", 0, 1)
    t3:SetWidth(1)

    local t4 = f:CreateTexture(nil, "OVERLAY")
    t4:SetTexture("Interface\\Buttons\\WHITE8X8")
    t4:SetPoint("TOPRIGHT", 0, -1)
    t4:SetPoint("BOTTOMRIGHT", 0, 1)
    t4:SetWidth(1)

    local borders = { t1, t2, t3, t4 }
    local function setColor(cr, cg, cb, ca)
        for i = 1, 4 do
            borders[i]:SetVertexColor(cr, cg, cb, ca or 1)
        end
    end
    setColor(r or 0.48, g or 0.38, b or 0.22, a or 0.85)
    f._capriBorders = borders
    f._setBorderColor = setColor
end

local VKB = CreateFrame("Frame", "AndroidTouchKeyboard", UIParent)
VKB:SetSize(KB_W, KB_H)
VKB:SetPoint("BOTTOM", UIParent, "BOTTOM", 0, 0)
VKB:SetFrameStrata("FULLSCREEN_DIALOG")
VKB:SetBackdrop({ bgFile = "Interface\\Buttons\\WHITE8X8" })
VKB:SetBackdropColor(unpack(colChassis))
BordeFino(VKB, 0.72, 0.56, 0.26, 0.92)
VKB:SetMovable(true)
VKB:SetClampedToScreen(true)
VKB:Hide()

local topDivider = VKB:CreateTexture(nil, "ARTWORK")
topDivider:SetTexture("Interface\\Buttons\\WHITE8X8")
topDivider:SetVertexColor(0.65, 0.50, 0.24, 0.55)
topDivider:SetPoint("TOPLEFT", 8, -TOP_H)
topDivider:SetPoint("TOPRIGHT", -8, -TOP_H)
topDivider:SetHeight(1)

local isKeyboardEnabled = true
local activeEditBox = nil
local loginDone = false
local suppressShowUntil = 0

local function CapriOtherWindowDragging()
    local s = _G.CapriUIState
    return s and s.dragging and s.dragOwner ~= "vkb"
end

local function RaiseKeyboardTop()
    if CapriOtherWindowDragging() then return end
    if C and type(C.AlFrente) == "function" then
        C.AlFrente(VKB)
        return
    end
    local ub = G("UnifiedBagFrame")
    if ub then ub:SetFrameStrata("HIGH") end
    local ubk = G("UnifiedBankFrame")
    if ubk then ubk:SetFrameStrata("HIGH") end
    for _, n in ipairs({"UnifiedBagSlotPanel", "UnifiedBankSlotPanel"}) do
        local p = G(n)
        if p then p:SetFrameStrata("HIGH") end
    end
    for i = 1, 4 do
        local c = G("UnifiedBagSideClone" .. i)
        if c then c:SetFrameStrata("HIGH") end
    end
    for i = 1, 7 do
        local b = G("BankFrameBag" .. i)
        if b then b:SetFrameStrata("HIGH") end
    end
    for i = 1, 28 do
        local b = G("BankFrameItem" .. i)
        if b then b:SetFrameStrata("HIGH") end
    end
    local reg = _G.CapriHighlightRegistry
    if reg then
        for _, list in pairs(reg) do
            for _, b in ipairs(list) do
                if b then b:SetFrameStrata("HIGH") end
            end
        end
    end
    if _G.CapriSetBagStrata then
        _G.CapriSetBagStrata("HIGH")
    end
    VKB:SetFrameStrata("FULLSCREEN_DIALOG")
    if VKB.Raise then VKB:Raise() end
end

VKB:EnableMouse(true)
VKB:SetScript("OnMouseDown", function()
    if CapriOtherWindowDragging() then return end
    RaiseKeyboardTop()
    if activeEditBox then
        activeEditBox:SetFocus()
    end
end)

SLASH_VKB_TOGGLE1 = "/vkb"
SlashCmdList["VKB_TOGGLE"] = function()
    isKeyboardEnabled = not isKeyboardEnabled
    if type(CaprimedinaUIDB) ~= "table" then
        CaprimedinaUIDB = {}
    end
    CaprimedinaUIDB.enabled = isKeyboardEnabled
    if isKeyboardEnabled then
        C.Print("|cff00ff00Teclado Virtual activado.|r Aparecerá al escribir.")
    else
        C.Print("|cffff0000Teclado Virtual desactivado.|r Ya no aparecerá automáticamente.")
        if VKB:IsShown() then
            VKB:Hide()
        end
    end
end

local function CreateKeyButton(parent, text, w, h, kind)
    local btn = CreateFrame("Button", nil, parent)
    btn:SetSize(w, h)
    btn:SetBackdrop({ bgFile = "Interface\\Buttons\\WHITE8X8" })

    btn.text = btn:CreateFontString(nil, "OVERLAY")
    C.SetOutlineFont(btn.text, 16)
    btn.text:SetPoint("CENTER", btn, "CENTER", 0, 0)
    btn.text:SetText(text or "")

    btn.bevel = btn:CreateTexture(nil, "ARTWORK")
    btn.bevel:SetTexture("Interface\\Buttons\\WHITE8X8")
    btn.bevel:SetVertexColor(1, 0.95, 0.85, 0.12)
    btn.bevel:SetPoint("TOPLEFT", 1, -1)
    btn.bevel:SetPoint("TOPRIGHT", -1, -1)
    btn.bevel:SetHeight(1)

    BordeFino(btn, 0.42, 0.36, 0.25, 0.78)

    btn.SetTextOriginal = btn.SetText
    btn.SetText = function(self, t) self.text:SetText(t or "") end

    btn.ApplyPalette = function(self, base, hov, prs, br, bg, bb, ba)
        self.defaultColor = base
        self.hoverColor   = hov
        self.pressColor   = prs
        self:SetBackdropColor(unpack(base))
        if self._setBorderColor then
            self._setBorderColor(br, bg, bb, ba)
        end
    end

    if kind == "special" then
        btn:ApplyPalette(colSpecial, colSpecHover, colSpecPress, 0.68, 0.54, 0.28, 0.88)
        btn.text:SetTextColor(1.00, 0.88, 0.52)
    elseif kind == "enter" then
        btn:ApplyPalette(colEnter, colEnterHover, colEnterPress, 0.40, 0.78, 0.45, 0.92)
        btn.text:SetTextColor(0.92, 1.00, 0.92)
    else
        btn:ApplyPalette(colKey, colKeyHover, colKeyPress, 0.40, 0.35, 0.26, 0.78)
        btn.text:SetTextColor(0.98, 0.96, 0.90)
    end

    btn:SetScript("OnEnter", function(self)
        self:SetBackdropColor(unpack(self.hoverColor or colKeyHover))
    end)
    btn:SetScript("OnLeave", function(self)
        self:SetBackdropColor(unpack(self.defaultColor or colKey))
    end)
    btn:SetScript("OnMouseDown", function(self)
        self:SetBackdropColor(unpack(self.pressColor or colKeyPress))
    end)
    btn:SetScript("OnMouseUp", function(self)
        if self:IsMouseOver() then
            self:SetBackdropColor(unpack(self.hoverColor or colKeyHover))
        else
            self:SetBackdropColor(unpack(self.defaultColor or colKey))
        end
    end)

    return btn
end

local keyPreview = CreateFrame("Frame", nil, VKB)
keyPreview:SetSize(64, 68)
keyPreview:SetFrameLevel(VKB:GetFrameLevel() + 40)
keyPreview:SetBackdrop({ bgFile = "Interface\\Buttons\\WHITE8X8" })
keyPreview:SetBackdropColor(0.14, 0.11, 0.08, 0.98)
BordeFino(keyPreview, 0.95, 0.76, 0.34, 1)
keyPreview:EnableMouse(false)
keyPreview:Hide()

keyPreview.text = keyPreview:CreateFontString(nil, "OVERLAY")
C.SetOutlineFont(keyPreview.text, 34)
keyPreview.text:SetPoint("CENTER", keyPreview, "CENTER", 0, 0)
keyPreview.text:SetTextColor(1.00, 0.94, 0.72)

local keyPreviewTimer = 0
keyPreview:SetScript("OnUpdate", function(self, elapsed)
    keyPreviewTimer = keyPreviewTimer - (elapsed or 0)
    if keyPreviewTimer <= 0 then
        self:Hide()
    end
end)

local function ShowKeyPreview(btn, label)
    if not btn or not label or label == "" then return end
    keyPreview:ClearAllPoints()
    keyPreview:SetPoint("BOTTOM", btn, "TOP", 0, 6)
    keyPreview.text:SetText(label)
    keyPreviewTimer = 0.14
    keyPreview:Show()
end

local DragOverlay = CreateFrame("Button", nil, VKB)
DragOverlay:SetSize(KB_W, TOP_H)
DragOverlay:SetPoint("TOPLEFT", VKB, "TOPLEFT", 0, 0)
DragOverlay:SetFrameLevel(VKB:GetFrameLevel() + 25)
DragOverlay:SetBackdrop({ bgFile = "Interface\\BUTTONS\\WHITE8X8" })
DragOverlay:SetBackdropColor(0.18, 0.56, 0.28, 0.92)
BordeFino(DragOverlay, 0.55, 0.95, 0.62, 1)
DragOverlay.text = DragOverlay:CreateFontString(nil, "OVERLAY")
C.SetOutlineFont(DragOverlay.text, 17)
DragOverlay.text:SetPoint("CENTER", 0, 0)
DragOverlay.text:SetText("ARRASTRA DESDE AQUI PARA MOVER - TOCA PARA FIJAR")
DragOverlay:Hide()
DragOverlay:RegisterForDrag("LeftButton")
DragOverlay:SetScript("OnDragStart", function()
    _G.CapriUIState.dragging = true
    _G.CapriUIState.dragOwner = "vkb"
    VKB:StartMoving()
end)
DragOverlay:SetScript("OnDragStop", function()
    VKB:StopMovingOrSizing()
    VKB._capriAutoTop = false
    _G.CapriUIState.dragging = false
    _G.CapriUIState.dragOwner = nil
    local point, _, _, xOfs, yOfs = VKB:GetPoint()
    if type(CaprimedinaUIDB) ~= "table" then
        CaprimedinaUIDB = {}
    end
    CaprimedinaUIDB.point = point
    CaprimedinaUIDB.xOfs = xOfs
    CaprimedinaUIDB.yOfs = yOfs
end)
DragOverlay:SetScript("OnClick", function(self)
    self:Hide()
end)

local optBtn = CreateKeyButton(VKB, "Ajustes", 104, 38, "special")
C.SetOutlineFont(optBtn.text, 15)
optBtn:SetPoint("TOPLEFT", VKB, "TOPLEFT", 10, -9)

local canalesTop = {
    { "Decir",     "/s ",  1.00, 1.00, 1.00 },
    { "Grupo",     "/p ",  0.65, 0.72, 1.00 },
    { "Hermandad", "/g ",  0.35, 1.00, 0.35 },
    { "Banda",     "/ra ", 1.00, 0.55, 0.15 },
    { "CdB",       "/bg ", 1.00, 0.48, 0.30 },
    { "Gritar",    "/y ",  1.00, 0.28, 0.28 },
    { "Susurrar",  "/w ",  1.00, 0.52, 1.00 },
}
local cStartX = 122
for _, cmd in ipairs(canalesTop) do
    local cBtn = CreateKeyButton(VKB, cmd[1], 88, 38, "normal")
    C.SetOutlineFont(cBtn.text, 14)
    cBtn.text:SetTextColor(cmd[3], cmd[4], cmd[5])
    cBtn:SetPoint("TOPLEFT", VKB, "TOPLEFT", cStartX, -9)
    cBtn:SetScript("OnClick", function()
        RaiseKeyboardTop()
        local eb = activeEditBox or ChatFrame1EditBox
        if eb then
            if not eb:IsShown() then
                eb:Show()
            end
            eb:SetText(cmd[2])
            eb:SetFocus()
        end
    end)
    cStartX = cStartX + 94
end

local clearBtn = CreateKeyButton(VKB, "Limpiar", 92, 38, "special")
C.SetOutlineFont(clearBtn.text, 14)
clearBtn:SetPoint("TOPLEFT", VKB, "TOPLEFT", cStartX + 4, -9)
clearBtn:SetScript("OnClick", function()
    RaiseKeyboardTop()
    local eb = activeEditBox or ChatFrame1EditBox
    if eb and eb:IsVisible() then
        eb:SetText("")
        eb:SetFocus()
    end
end)

local moveBtn = CreateKeyButton(VKB, "Mover", 82, 38, "special")
C.SetOutlineFont(moveBtn.text, 14)
moveBtn:SetPoint("TOPLEFT", VKB, "TOPLEFT", cStartX + 102, -9)
moveBtn:SetScript("OnClick", function()
    if DragOverlay:IsShown() then
        DragOverlay:Hide()
    else
        DragOverlay:Show()
    end
end)

local closeBtn = CreateKeyButton(VKB, "X", 56, 38, "special")
C.SetOutlineFont(closeBtn.text, 18)
closeBtn.text:SetTextColor(1.00, 0.45, 0.40)
closeBtn:SetPoint("TOPRIGHT", VKB, "TOPRIGHT", -10, -9)
closeBtn:SetScript("OnClick", function()
    if activeEditBox then
        local onEsc = activeEditBox:GetScript("OnEscapePressed")
        if onEsc then
            onEsc(activeEditBox)
        end
        activeEditBox:ClearFocus()
    end
    VKB:Hide()
end)

local SettingsPanel = CreateFrame("Frame", nil, VKB)
SettingsPanel:SetPoint("TOPLEFT", VKB, "TOPLEFT", 0, -TOP_H)
SettingsPanel:SetPoint("BOTTOMRIGHT", VKB, "BOTTOMRIGHT", 0, 0)
SettingsPanel:SetBackdrop({ bgFile = "Interface\\Buttons\\WHITE8X8" })
SettingsPanel:SetBackdropColor(0.06, 0.055, 0.05, 0.98)
SettingsPanel:SetFrameLevel(VKB:GetFrameLevel() + 10)
SettingsPanel:Hide()

optBtn:SetScript("OnClick", function()
    if SettingsPanel:IsShown() then
        SettingsPanel:Hide()
    else
        SettingsPanel:Show()
    end
end)

local function CreateSettingsButton(text, x, y, w, h, onClickFunc)
    local btn = CreateKeyButton(SettingsPanel, text, w, h, "special")
    C.SetOutlineFont(btn.text, 16)
    btn:SetPoint("TOPLEFT", SettingsPanel, "TOPLEFT", x, y)
    btn:SetScript("OnClick", function()
        onClickFunc()
    end)
    return btn
end

local function CreateTitle(text, x, y)
    local t = SettingsPanel:CreateFontString(nil, "OVERLAY")
    C.SetOutlineFont(t, 16)
    t:SetTextColor(1.00, 0.86, 0.48)
    t:SetPoint("TOPLEFT", SettingsPanel, "TOPLEFT", x, y)
    t:SetText(text)
    return t
end

CreateTitle("1. Tamano del Teclado (Escala Libre):", 24, -18)
CreateTitle("2. Posicion en Pantalla:", 24, -112)
CreateTitle("3. Emociones / Acciones Rapidas:", 24, -206)

local scaleDisplay = SettingsPanel:CreateFontString(nil, "OVERLAY")
C.SetOutlineFont(scaleDisplay, 18)
scaleDisplay:SetPoint("TOPLEFT", SettingsPanel, "TOPLEFT", 104, -56)
scaleDisplay:SetText("95%")

local function UpdateScaleDisplay()
    local current = VKB:GetScale()
    scaleDisplay:SetText(math.floor(current * 100 + 0.5) .. "%")
    if type(CaprimedinaUIDB) ~= "table" then
        CaprimedinaUIDB = {}
    end
    CaprimedinaUIDB.scale = current
end

CreateSettingsButton("-", 24, -46, 62, 42, function()
    VKB:SetScale(math.max(0.4, VKB:GetScale() - 0.05))
    UpdateScaleDisplay()
end)
CreateSettingsButton("+", 172, -46, 62, 42, function()
    VKB:SetScale(math.min(2.5, VKB:GetScale() + 0.05))
    UpdateScaleDisplay()
end)
CreateSettingsButton("Restablecer", 252, -46, 150, 42, function()
    VKB:SetScale(0.95)
    UpdateScaleDisplay()
end)

CreateSettingsButton("Desbloquear / Mover", 24, -140, 240, 42, function()
    SettingsPanel:Hide()
    DragOverlay:Show()
end)
CreateSettingsButton("Restaurar al Centro", 280, -140, 240, 42, function()
    VKB:ClearAllPoints()
    VKB:SetPoint("BOTTOM", UIParent, "BOTTOM", 0, 0)
    if type(CaprimedinaUIDB) ~= "table" then
        CaprimedinaUIDB = {}
    end
    CaprimedinaUIDB.point = "BOTTOM"
    CaprimedinaUIDB.xOfs = 0
    CaprimedinaUIDB.yOfs = 0
end)

local emociones = {
    { "Bailar",   "/bailar " },
    { "Aplaudir", "/aplaudir " },
    { "Reir",     "/risa " },
    { "Saludar",  "/saludar " },
    { "Llorar",   "/llorar " },
    { "Burla",    "/burla " },
}
local startX = 24
for _, emote in ipairs(emociones) do
    CreateSettingsButton(emote[1], startX, -234, 154, 44, function()
        local eb = activeEditBox or ChatFrame1EditBox
        if eb then
            eb:SetText(emote[2])
            local onEnter = eb:GetScript("OnEnterPressed")
            if onEnter then
                onEnter(eb)
            elseif ChatEdit_SendText then
                ChatEdit_SendText(eb)
            end
            eb:ClearFocus()
        end
        SettingsPanel:Hide()
        VKB:Hide()
    end)
    startX = startX + 168
end

local pages = {
    lower = {
        { "1", "2", "3", "4", "5", "6", "7", "8", "9", "0" },
        { "q", "w", "e", "r", "t", "y", "u", "i", "o", "p" },
        { "a", "s", "d", "f", "g", "h", "j", "k", "l", "ñ" },
        { "Mayus", "z", "x", "c", "v", "b", "n", "m", "<-" },
        { "?123", ",", "Espacio", ".", "Enter" },
    },
    upper = {
        { "1", "2", "3", "4", "5", "6", "7", "8", "9", "0" },
        { "Q", "W", "E", "R", "T", "Y", "U", "I", "O", "P" },
        { "A", "S", "D", "F", "G", "H", "J", "K", "L", "Ñ" },
        { "Mayus", "Z", "X", "C", "V", "B", "N", "M", "<-" },
        { "?123", ",", "Espacio", ".", "Enter" },
    },
    sym1 = {
        { "1", "2", "3", "4", "5", "6", "7", "8", "9", "0" },
        { "@", "#", "$", "%", "&", "-", "+", "(", ")", "/" },
        { "\"", "'", ":", ";", "!", "?", "~", "*", "|", "_" },
        { "=\\<", "\\", "^", "=", "{", "}", "[", "]", "<-" },
        { "ABC", ",", "Espacio", ".", "Enter" },
    },
    sym2 = {
        { "~", "`", "|", "+", "-", "_", "/", "<", ">", "=" },
        { "[", "]", "{", "}", "\\", "^", "\"", "@", "#", "$" },
        { "%", "&", "(", ")", "'", "\"", ":", ";", "!", "?" },
        { "?123", "á", "é", "í", "ó", "ú", "¡", "¿", "<-" },
        { "ABC", ",", "Espacio", ".", "Enter" },
    },
}

local rowWeights = {
    { 1, 1, 1, 1, 1, 1, 1, 1, 1, 1 },
    { 1, 1, 1, 1, 1, 1, 1, 1, 1, 1 },
    { 1, 1, 1, 1, 1, 1, 1, 1, 1, 1 },
    { 1.5, 1, 1, 1, 1, 1, 1, 1, 1.5 },
    { 1.4, 1, 4.4, 1, 1.6 },
}

local buttons = {}
local currentPage = "lower"
local shiftMode = "off"

local function SafeBackspace(editBox)
    local text = editBox:GetText()
    local len = string.len(text)
    if len <= 0 then return end
    local pos = len
    while pos > 1 do
        local b = string.byte(text, pos)
        if b >= 128 and b <= 191 then
            pos = pos - 1
        else
            break
        end
    end
    editBox:SetText(string.sub(text, 1, pos - 1))
end

local function IsActionKey(keyText)
    return keyText == "Mayus"
        or keyText == "<-"
        or keyText == "Enter"
        or keyText == "?123"
        or keyText == "ABC"
        or keyText == "=\\<"
end

local function UpdateKeyboard()
    for r, row in ipairs(pages[currentPage]) do
        for c, keyText in ipairs(row) do
            local btn = buttons[r][c]
            if btn then
                btn.keyAction = keyText
                local label = keyText
                if keyText == "Mayus" then
                    if shiftMode == "caps" then
                        label = "BLOQ"
                    elseif shiftMode == "once" then
                        label = "MAYUS"
                    else
                        label = "Mayus"
                    end
                end
                btn:SetText(label)

                if keyText == "Enter" then
                    C.SetOutlineFont(btn.text, 20)
                    btn:ApplyPalette(colEnter, colEnterHover, colEnterPress, 0.40, 0.78, 0.45, 0.92)
                    btn.text:SetTextColor(0.92, 1.00, 0.92)
                elseif keyText == "Mayus" and (shiftMode == "once" or shiftMode == "caps") then
                    C.SetOutlineFont(btn.text, 18)
                    btn:ApplyPalette(colShiftActive, colSpecHover, colSpecPress, 1.00, 0.82, 0.34, 1.00)
                    btn.text:SetTextColor(1.00, 0.95, 0.75)
                elseif IsActionKey(keyText) then
                    C.SetOutlineFont(btn.text, keyText == "<-" and 22 or 18)
                    btn:ApplyPalette(colSpecial, colSpecHover, colSpecPress, 0.68, 0.54, 0.28, 0.88)
                    btn.text:SetTextColor(1.00, 0.88, 0.52)
                elseif keyText == "Espacio" then
                    C.SetOutlineFont(btn.text, 20)
                    btn:ApplyPalette(colKey, colKeyHover, colKeyPress, 0.42, 0.36, 0.26, 0.80)
                    btn.text:SetTextColor(0.90, 0.86, 0.76)
                else
                    C.SetOutlineFont(btn.text, 25)
                    btn:ApplyPalette(colKey, colKeyHover, colKeyPress, 0.42, 0.36, 0.26, 0.80)
                    btn.text:SetTextColor(0.98, 0.96, 0.90)
                end
            end
        end
    end
end

local repeatDriver = CreateFrame("Frame", nil, VKB)
repeatDriver:Hide()
repeatDriver.action = nil
repeatDriver.wait = 0
repeatDriver.step = 0

local function ExecuteRepeatAction(action)
    local eb = activeEditBox
    if not eb or not eb:IsVisible() then
        repeatDriver:Hide()
        return
    end
    if action == "<-" then
        SafeBackspace(eb)
        eb:SetFocus()
    elseif action == "Espacio" then
        eb:Insert(" ")
        eb:SetFocus()
    end
end

repeatDriver:SetScript("OnUpdate", function(self, elapsed)
    if not self.action or not VKB:IsShown() then
        self:Hide()
        return
    end
    elapsed = elapsed or 0
    if self.wait > 0 then
        self.wait = self.wait - elapsed
        return
    end
    self.step = self.step + elapsed
    if self.step >= 0.055 then
        self.step = 0
        ExecuteRepeatAction(self.action)
    end
end)

local function StopRepeat()
    repeatDriver.action = nil
    repeatDriver:Hide()
end

local function BuildKeyboard()
    local padX, padY, spacing = 12, TOP_H + 8, 7
    local availWidth = KB_W - (padX * 2)
    local rowHeight = (KB_H - padY - 12 - (spacing * 4)) / 5

    for r, weights in ipairs(rowWeights) do
        buttons[r] = {}
        local totalWeight = 0
        for _, w in ipairs(weights) do
            totalWeight = totalWeight + w
        end
        local widthToShare = availWidth - (spacing * (#weights - 1))
        local currentX = padX
        local currentY = -padY - ((r - 1) * (rowHeight + spacing))

        for c, weight in ipairs(weights) do
            local btnWidth = (weight / totalWeight) * widthToShare
            local btn = CreateKeyButton(VKB, "", btnWidth, rowHeight, "normal")
            btn:SetPoint("TOPLEFT", VKB, "TOPLEFT", currentX, currentY)

            local oldDown = btn:GetScript("OnMouseDown")
            local oldUp   = btn:GetScript("OnMouseUp")
            local oldLeave = btn:GetScript("OnLeave")

            btn:SetScript("OnMouseDown", function(self, button)
                if oldDown then oldDown(self, button) end
                RaiseKeyboardTop()
                local key = self.keyAction
                if key == "<-" or key == "Espacio" then
                    ExecuteRepeatAction(key)
                    repeatDriver.action = key
                    repeatDriver.wait = 0.38
                    repeatDriver.step = 0
                    repeatDriver:Show()
                elseif key and not IsActionKey(key) then
                    ShowKeyPreview(self, key)
                end
            end)

            btn:SetScript("OnMouseUp", function(self, button)
                if oldUp then oldUp(self, button) end
                StopRepeat()
            end)

            btn:SetScript("OnLeave", function(self)
                if oldLeave then oldLeave(self) end
                StopRepeat()
            end)

            btn:SetScript("OnClick", function(self)
                local eb = activeEditBox
                if not eb or not eb:IsVisible() then
                    return
                end
                local key = self.keyAction
                if key == "<-" or key == "Espacio" then
                    return
                elseif key == "Mayus" then
                    if shiftMode == "off" then
                        shiftMode = "once"
                        currentPage = "upper"
                    elseif shiftMode == "once" then
                        shiftMode = "caps"
                        currentPage = "upper"
                    else
                        shiftMode = "off"
                        currentPage = "lower"
                    end
                    UpdateKeyboard()
                elseif key == "?123" then
                    shiftMode = "off"
                    currentPage = "sym1"
                    UpdateKeyboard()
                elseif key == "=\\<" then
                    shiftMode = "off"
                    currentPage = "sym2"
                    UpdateKeyboard()
                elseif key == "ABC" then
                    shiftMode = "off"
                    currentPage = "lower"
                    UpdateKeyboard()
                elseif key == "Enter" then
                    local onEnter = eb:GetScript("OnEnterPressed")
                    if onEnter then
                        onEnter(eb)
                    end
                    eb:ClearFocus()
                    VKB:Hide()
                else
                    eb:Insert(key)
                    eb:SetFocus()
                    if shiftMode == "once" then
                        shiftMode = "off"
                        currentPage = "lower"
                        UpdateKeyboard()
                    end
                end
            end)

            buttons[r][c] = btn
            currentX = currentX + btnWidth + spacing
        end
    end
end

BuildKeyboard()
UpdateKeyboard()

local function RestoreVKBPosition()
    if not VKB then return end
    VKB._capriAutoTop = false
    local db = CaprimedinaUIDB
    local p = (db and db.point) or "BOTTOM"
    local x = (db and db.xOfs) or 0
    local y = (db and db.yOfs) or 0
    VKB:ClearAllPoints()
    VKB:SetPoint(p, UIParent, p, x, y)
end

local function PositionVKBFor(eb)
    if not VKB or not eb then return end
    local uiEff = (UIParent and UIParent.GetEffectiveScale and UIParent:GetEffectiveScale()) or 1
    if uiEff <= 0 then uiEff = 1 end
    local vkbScale = VKB:GetScale() or 0.95
    local vkbTopThreshold = (KB_H * vkbScale) + 24
    local ebEff = (eb.GetEffectiveScale and eb:GetEffectiveScale()) or uiEff
    local ebBottom = eb.GetBottom and eb:GetBottom()
    local ebY = ebBottom and ((ebBottom * ebEff) / uiEff) or nil

    -- Si el cuadro de texto esta en la parte inferior (p. ej. WhoFrameEditBox en "Quien"),
    -- el teclado se coloca arriba para no tapar el campo ni robar el toque.
    if ebY and eb ~= _G.ChatFrame1EditBox and ebY < vkbTopThreshold then
        VKB:ClearAllPoints()
        VKB:SetPoint("TOP", UIParent, "TOP", 0, -8)
        VKB._capriAutoTop = true
    elseif VKB._capriAutoTop then
        RestoreVKBPosition()
    end
end

VKB:HookScript("OnHide", function()
    StopRepeat()
    keyPreview:Hide()
    if VKB._capriAutoTop then
        RestoreVKBPosition()
    end
end)

local bagHooksDone = false
local function HookBagDragStates()
    if bagHooksDone then return end
    local function hookWindow(win, owner)
        if not win or win.capriVkbDragHooked then
            return
        end
        win.capriVkbDragHooked = true
        win:HookScript("OnMouseDown", function()
            if CapriOtherWindowDragging() then return end
            if C and type(C.AlFrente) == "function" then
                C.AlFrente(win)
            else
                VKB:SetFrameStrata("HIGH")
            end
        end)
        win:HookScript("OnDragStart", function()
            _G.CapriUIState.dragging = true
            _G.CapriUIState.dragOwner = owner
            if C and type(C.AlFrente) == "function" then
                C.AlFrente(win)
            else
                VKB:SetFrameStrata("HIGH")
            end
        end)
        win:HookScript("OnDragStop", function()
            if _G.CapriUIState.dragOwner == owner then
                _G.CapriUIState.dragging = false
                _G.CapriUIState.dragOwner = nil
            end
        end)
    end
    hookWindow(G("UnifiedBagFrame"), "bag")
    hookWindow(G("UnifiedBankFrame"), "bank")
    local b1, b2 = G("UnifiedBagFrame"), G("UnifiedBankFrame")
    if (not b1 or b1.capriVkbDragHooked) and (not b2 or b2.capriVkbDragHooked) then
        if b1 and b2 then bagHooksDone = true end
    end
end

local EventFrame = CreateFrame("Frame")
EventFrame:RegisterEvent("PLAYER_LOGIN")
EventFrame:RegisterEvent("PLAYER_ENTERING_WORLD")

local function EsFocoDeTeclado()
    if type(GetMouseFocus) ~= "function" then return true end
    local mf = GetMouseFocus()
    if not mf then return false end
    local cur = mf
    local guard = 0
    while cur and guard < 16 do
        guard = guard + 1
        if cur == VKB then return true end
        cur = cur.GetParent and cur:GetParent() or nil
    end
    return false
end

local function ShowVKBFor(self)
    activeEditBox = self
    VKB.activeEditBox = self
    if CapriOtherWindowDragging() then
        return
    end
    if isKeyboardEnabled and loginDone and GetTime() > suppressShowUntil then
        shiftMode = "off"
        currentPage = "lower"
        UpdateKeyboard()
        SettingsPanel:Hide()
        DragOverlay:Hide()
        PositionVKBFor(self)
        VKB:Show()
        RaiseKeyboardTop()
    end
end

local function HookSingleEditBox(f)
    if not f or f.vkbHooked then return end
    if not (f.IsObjectType and f:IsObjectType("EditBox")) then return end
    f.vkbHooked = true
    f:HookScript("OnEditFocusGained", function(self)
        ShowVKBFor(self)
    end)
    f:HookScript("OnMouseDown", function(self)
        -- No abrir el teclado en OnMouseDown para no tapar el EditBox antes de recibir foco.
        if self.EnableMouse then self:EnableMouse(true) end
        if self.HasFocus and not self:HasFocus() and self.SetFocus then
            pcall(self.SetFocus, self)
        end
    end)
    f:HookScript("OnEnterPressed", function()
        VKB:Hide()
    end)
    f:HookScript("OnEscapePressed", function()
        VKB:Hide()
    end)
end

local HookEditBoxesInTree
local function HookEditBoxesLista(...)
    local n = select("#", ...)
    for i = 1, n do
        local c = select(i, ...)
        if c then HookEditBoxesInTree(c) end
    end
end

HookEditBoxesInTree = function(f)
    if not f then return end
    HookSingleEditBox(f)
    local n = f.GetNumChildren and f:GetNumChildren() or 0
    if f._vkbChildCount == n and f._vkbTreeDone then return end
    f._vkbTreeDone = true
    f._vkbChildCount = n
    if n > 0 and f.GetChildren then
        HookEditBoxesLista(f:GetChildren())
    end
end

local function HookAllEditBoxes()
    local f = EnumerateFrames()
    while f do
        HookSingleEditBox(f)
        f = EnumerateFrames(f)
    end
end

if type(ShowUIPanel) == "function" then
    hooksecurefunc("ShowUIPanel", function(f)
        if f then HookEditBoxesInTree(f) end
    end)
end
if type(ChatEdit_ActivateChat) == "function" then
    hooksecurefunc("ChatEdit_ActivateChat", function(eb)
        if eb then HookSingleEditBox(eb) end
    end)
end

local initialScanDone = false
EventFrame:SetScript("OnEvent", function()
    if type(CaprimedinaUIDB) ~= "table" then
        CaprimedinaUIDB = {}
    end
    if CaprimedinaUIDB.scale == nil then CaprimedinaUIDB.scale = 0.95 end
    if CaprimedinaUIDB.enabled == nil then CaprimedinaUIDB.enabled = true end
    if CaprimedinaUIDB.point == nil then CaprimedinaUIDB.point = "BOTTOM" end
    if CaprimedinaUIDB.xOfs == nil then CaprimedinaUIDB.xOfs = 0 end
    if CaprimedinaUIDB.yOfs == nil then CaprimedinaUIDB.yOfs = 0 end

    isKeyboardEnabled = CaprimedinaUIDB.enabled
    VKB:SetScale(CaprimedinaUIDB.scale)
    scaleDisplay:SetText(math.floor(CaprimedinaUIDB.scale * 100 + 0.5) .. "%")
    VKB:ClearAllPoints()
    VKB:SetPoint(
        CaprimedinaUIDB.point,
        UIParent,
        CaprimedinaUIDB.point,
        CaprimedinaUIDB.xOfs,
        CaprimedinaUIDB.yOfs
    )
    loginDone = true
    suppressShowUntil = GetTime() + 1.5
    VKB:Hide()
    if not initialScanDone then
        initialScanDone = true
        HookAllEditBoxes()
    end
    HookBagDragStates()
end)

local hookTimer = 0
local vkbCheckTimer = 0
EventFrame:SetScript("OnUpdate", function(self, elapsed)
    local st = _G.CapriUIState
    local isDragging = st and st.dragging
    local vkbShown = VKB:IsShown()
    if not vkbShown and bagHooksDone and not isDragging then
        return
    end
    if not bagHooksDone then
        hookTimer = hookTimer + elapsed
        if hookTimer > 2.0 then
            hookTimer = 0
            HookBagDragStates()
        end
    end
    if isDragging and not IsMouseButtonDown("LeftButton") then
        st.dragging = false
        st.dragOwner = nil
    end
    if not vkbShown then return end
    vkbCheckTimer = vkbCheckTimer + elapsed
    if vkbCheckTimer < 0.1 then return end
    vkbCheckTimer = 0
    if IsMouseButtonDown("LeftButton")
        and MouseIsOver(VKB)
        and EsFocoDeTeclado()
        and not CapriOtherWindowDragging() then
        RaiseKeyboardTop()
    end
    if activeEditBox and not CapriOtherWindowDragging() then
        if not activeEditBox:HasFocus()
            and not IsMouseButtonDown("LeftButton")
            and not VKB:IsMouseOver() then
            VKB:Hide()
        end
    end
end)
