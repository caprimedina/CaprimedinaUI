local addonName, C = ...
local _G = _G or getfenv(0)
C = C or _G.CapriUI or {}
_G.CapriUI = C

local NUM_BARS = 6
local TOGGLE_SIZE = 60
local PAGE_BTN_SIZE = 54
local PAGE_BTN_GAP = 6
local PANEL_PAD = 8

local DIR_ORDER = { "UP", "DOWN", "LEFT", "RIGHT" }
local DIR_LABELS = {
    UP    = "Arriba",
    DOWN  = "Abajo",
    LEFT  = "Izquierda",
    RIGHT = "Derecha",
}

local function PagerDB()
    if type(CaprimedinaUIDB) ~= "table" then CaprimedinaUIDB = {} end
    local db = CaprimedinaUIDB
    if db.barPagerVisible == nil then db.barPagerVisible = true end
    if not db.barPagerScale or db.barPagerScale <= 0 then db.barPagerScale = 1.2 end
    if not DIR_LABELS[db.barPagerDir] then db.barPagerDir = "UP" end
    return db
end

local function ModuleEnabled()
    local db = PagerDB()
    return db.enableBars ~= false and db.barPagerVisible ~= false
end

local function SafeActivePage()
    local p = (type(GetActionBarPage) == "function" and GetActionBarPage()) or 1
    p = tonumber(p) or 1
    if p < 1 then p = 1 elseif p > NUM_BARS then p = NUM_BARS end
    return p
end

-- Ancla movible del modo edicion
local anchor = CreateFrame("Frame", "CapriBarPagerAnchor", UIParent)
anchor:SetSize(TOGGLE_SIZE, TOGGLE_SIZE)
anchor:SetPoint("BOTTOMLEFT", UIParent, "BOTTOMLEFT", 280, 24)
anchor:SetFrameStrata("BACKGROUND")
anchor:SetBackdrop({
    bgFile = "Interface\\Tooltips\\UI-Tooltip-Background",
    tile = true, tileSize = 8,
})
anchor:SetBackdropColor(0, 1, 0, 0)
anchor:SetBackdropBorderColor(0, 1, 0, 0)
anchor.marcoEdicion = C.CrearMarcoEdicion and C.CrearMarcoEdicion(anchor, 0.25, 0.90, 0.35, 2)
anchor:SetMovable(true)
anchor:SetClampedToScreen(true)
anchor:EnableMouse(false)
anchor:RegisterForDrag("LeftButton")

anchor.text = anchor:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
anchor.text:SetPoint("CENTER", anchor, "CENTER", 0, 0)
anchor.text:SetText("BARRAS\n(Click Der)")
if C.SetOutlineFont then
    C.SetOutlineFont(anchor.text, 11)
end
anchor.text:SetTextColor(1, 0.86, 0.48)
anchor.text:Hide()

anchor:SetScript("OnDragStart", function(self) self:StartMoving() end)
anchor:SetScript("OnDragStop", function(self)
    self:StopMovingOrSizing()
    local db = PagerDB()
    db.barPagerPoint, _, db.barPagerRelPoint, db.barPagerX, db.barPagerY = self:GetPoint(1)
end)

-- Panel desplegable con los 6 botones de barra
local panel = CreateFrame("Frame", "CapriBarPagerPanel", UIParent)
panel:SetFrameStrata("HIGH")
panel:SetFrameLevel(20)
panel:SetClampedToScreen(true)
panel:EnableMouse(true)
panel:SetBackdrop({ bgFile = "Interface\\ChatFrame\\ChatFrameBackground" })
panel:SetBackdropColor(0.03, 0.022, 0.015, 0.95)
panel.borde = C.BordeFino and C.BordeFino(panel, 0.86, 0.70, 0.32, 0.98)
panel:Hide()

-- Boton principal seguro: abre/cierra el panel incluso en combate
local toggleBtn = CreateFrame("Button", "CapriBtnBarPager", UIParent, "SecureHandlerClickTemplate")
toggleBtn:SetSize(TOGGLE_SIZE, TOGGLE_SIZE)
toggleBtn:SetPoint("CENTER", anchor, "CENTER", 0, 0)
toggleBtn:SetFrameStrata("HIGH")
toggleBtn:SetFrameLevel(22)
toggleBtn:RegisterForClicks("LeftButtonUp")

local discTex = (C.tex and C.tex.disc) or "Interface\\AddOns\\CaprimedinaUI\\texturas\\disc"
local ringTex = (C.tex and C.tex.ring) or "Interface\\AddOns\\CaprimedinaUI\\texturas\\ring"

local tBg = toggleBtn:CreateTexture(nil, "BACKGROUND")
tBg:SetTexture(discTex)
tBg:SetPoint("CENTER", toggleBtn, "CENTER", 0, 0)
tBg:SetSize(TOGGLE_SIZE * 0.92, TOGGLE_SIZE * 0.92)
tBg:SetVertexColor(0.14, 0.09, 0.05, 0.98)

local tRing = toggleBtn:CreateTexture(nil, "OVERLAY")
tRing:SetTexture(ringTex)
tRing:SetPoint("CENTER", toggleBtn, "CENTER", 0, 0)
tRing:SetSize(TOGGLE_SIZE * 1.18, TOGGLE_SIZE * 1.18)
tRing:SetVertexColor(1, 0.84, 0.38, 1)

if C.AddHoverGlow then
    C.AddHoverGlow(toggleBtn, TOGGLE_SIZE * 1.85, 0.45)
end

toggleBtn.borde = C.BordeFino and C.BordeFino(toggleBtn, 0.92, 0.74, 0.34, 0.95)
if toggleBtn.borde then
    for _, tex in ipairs(toggleBtn.borde) do tex:Hide() end
end

local tNum = toggleBtn:CreateFontString(nil, "OVERLAY")
if C.SetOutlineFont then
    C.SetOutlineFont(tNum, 24)
else
    tNum:SetFont("Fonts\\FRIZQT__.TTF", 24, "OUTLINE")
end
tNum:SetPoint("CENTER", toggleBtn, "CENTER", 0, 4)
tNum:SetTextColor(1, 0.90, 0.55)
tNum:SetText("1")
toggleBtn.numText = tNum

local tTag = toggleBtn:CreateFontString(nil, "OVERLAY")
if C.SetOutlineFont then
    C.SetOutlineFont(tTag, 9)
else
    tTag:SetFont("Fonts\\FRIZQT__.TTF", 9, "OUTLINE")
end
tTag:SetPoint("CENTER", toggleBtn, "CENTER", 0, -14)
tTag:SetTextColor(0.85, 0.74, 0.52)
tTag:SetText("BARRA")

-- Muestra/oculta el panel de forma segura (funciona en combate y fuera de combate)
toggleBtn:SetFrameRef("panel", panel)
toggleBtn:SetAttribute("_onclick", [[
    local p = self:GetFrameRef("panel")
    if p then
        if p:IsShown() then
            p:Hide()
        else
            p:Show()
        end
    end
]])

-- Los 6 botones de pagina (1..6), seguros para cambiar barra incluso en combate
local pageButtons = {}

local function RefreshActivePage()
    local cur = SafeActivePage()
    toggleBtn.numText:SetText(tostring(cur))
    for i = 1, NUM_BARS do
        local b = pageButtons[i]
        if b then
            if i == cur then
                b:SetBackdropColor(0.46, 0.30, 0.10, 1.00)
                if b.borde and C.ColorearBorde then
                    C.ColorearBorde(b.borde, 1.00, 0.86, 0.36, 1.00)
                end
                if b.text then
                    b.text:SetTextColor(1.00, 0.94, 0.62)
                end
            else
                b:SetBackdropColor(0.11, 0.08, 0.05, 0.96)
                if b.borde and C.ColorearBorde then
                    C.ColorearBorde(b.borde, 0.58, 0.44, 0.22, 0.95)
                end
                if b.text then
                    b.text:SetTextColor(0.92, 0.86, 0.76)
                end
            end
        end
    end
end

for i = 1, NUM_BARS do
    local b = CreateFrame("Button", "CapriBtnBarPage" .. i, panel, "SecureActionButtonTemplate")
    b:SetSize(PAGE_BTN_SIZE, PAGE_BTN_SIZE)
    b:SetFrameStrata("HIGH")
    b:SetFrameLevel(24)
    b:RegisterForClicks("LeftButtonUp")
    b:SetAttribute("type", "actionbar")
    b:SetAttribute("action", i)

    b:SetBackdrop({ bgFile = "Interface\\ChatFrame\\ChatFrameBackground" })
    b:SetBackdropColor(0.11, 0.08, 0.05, 0.96)
    b.borde = C.BordeFino and C.BordeFino(b, 0.58, 0.44, 0.22, 0.95)

    local hl = b:CreateTexture(nil, "HIGHLIGHT")
    hl:SetTexture("Interface\\Buttons\\WHITE8X8")
    hl:SetVertexColor(1, 0.88, 0.48, 0.16)
    hl:SetPoint("TOPLEFT", 2, -2)
    hl:SetPoint("BOTTOMRIGHT", -2, 2)

    local txt = b:CreateFontString(nil, "OVERLAY")
    if C.SetOutlineFont then
        C.SetOutlineFont(txt, 22)
    else
        txt:SetFont("Fonts\\FRIZQT__.TTF", 22, "OUTLINE")
    end
    txt:SetPoint("CENTER", b, "CENTER", 0, 0)
    txt:SetText(tostring(i))
    b.text = txt

    b:SetScript("PostClick", function()
        RefreshActivePage()
        if not (InCombatLockdown and InCombatLockdown()) then
            panel:Hide()
        end
    end)

    pageButtons[i] = b
end

toggleBtn:HookScript("OnEnter", function(self)
    if GameTooltip then
        GameTooltip:SetOwner(self, "ANCHOR_LEFT")
        GameTooltip:SetText("Selector de Barra (" .. SafeActivePage() .. "/6)", 1, 0.86, 0.40)
        GameTooltip:AddLine("Toca para desplegar las barras 1 a 6.", 1, 1, 1)
        GameTooltip:Show()
    end
end)
toggleBtn:HookScript("OnLeave", function()
    if GameTooltip then GameTooltip:Hide() end
end)

local function LayoutPanel()
    if InCombatLockdown and InCombatLockdown() then return end
    local db = PagerDB()
    local dir = db.barPagerDir or "UP"
    local step = PAGE_BTN_SIZE + PAGE_BTN_GAP
    local longSide = (PANEL_PAD * 2) + (NUM_BARS * PAGE_BTN_SIZE) + ((NUM_BARS - 1) * PAGE_BTN_GAP)
    local shortSide = (PANEL_PAD * 2) + PAGE_BTN_SIZE

    panel:ClearAllPoints()
    if dir == "UP" or dir == "DOWN" then
        panel:SetSize(shortSide, longSide)
        if dir == "UP" then
            panel:SetPoint("BOTTOM", toggleBtn, "TOP", 0, 8)
        else
            panel:SetPoint("TOP", toggleBtn, "BOTTOM", 0, -8)
        end
        for i = 1, NUM_BARS do
            local b = pageButtons[i]
            b:ClearAllPoints()
            if dir == "UP" then
                b:SetPoint("BOTTOM", panel, "BOTTOM", 0, PANEL_PAD + (i - 1) * step)
            else
                b:SetPoint("TOP", panel, "TOP", 0, -(PANEL_PAD + (i - 1) * step))
            end
        end
    else
        panel:SetSize(longSide, shortSide)
        if dir == "LEFT" then
            panel:SetPoint("RIGHT", toggleBtn, "LEFT", -8, 0)
        else
            panel:SetPoint("LEFT", toggleBtn, "RIGHT", 8, 0)
        end
        for i = 1, NUM_BARS do
            local b = pageButtons[i]
            b:ClearAllPoints()
            if dir == "LEFT" then
                b:SetPoint("RIGHT", panel, "RIGHT", -(PANEL_PAD + (i - 1) * step), 0)
            else
                b:SetPoint("LEFT", panel, "LEFT", PANEL_PAD + (i - 1) * step, 0)
            end
        end
    end
end

local pendingApply = false

local function ApplyBarPagerLayout()
    if InCombatLockdown and InCombatLockdown() then
        pendingApply = true
        return
    end
    pendingApply = false

    local db = PagerDB()
    local s = tonumber(db.barPagerScale) or 1.2
    if s < 0.6 then s = 0.6 elseif s > 2.5 then s = 2.5 end

    toggleBtn:SetScale(s)
    panel:SetScale(s)
    anchor:SetScale(s)

    LayoutPanel()

    if ModuleEnabled() then
        toggleBtn:Show()
    else
        toggleBtn:Hide()
        panel:Hide()
    end

    RefreshActivePage()
end

C.BarPagerAplicar = ApplyBarPagerLayout

-- Menu de configuracion tactil del modo edicion
local pagerMenu = CreateFrame("Frame", "CapriBarPagerMenu", UIParent)
pagerMenu:SetFrameStrata("TOOLTIP")
pagerMenu:SetClampedToScreen(true)
pagerMenu:SetSize(480, 336)
pagerMenu:SetPoint("CENTER", UIParent, "CENTER", 0, 0)
if C.StyleWindow then C.StyleWindow(pagerMenu) end
pagerMenu:SetMovable(true)
pagerMenu:EnableMouse(true)
pagerMenu:RegisterForDrag("LeftButton")
pagerMenu:SetScript("OnDragStart", function(self) self:StartMoving() end)
pagerMenu:SetScript("OnDragStop", function(self) self:StopMovingOrSizing() end)
pagerMenu:Hide()

local pmTitle = pagerMenu:CreateFontString(nil, "OVERLAY")
if C.SetOutlineFont then C.SetOutlineFont(pmTitle, 22) end
pmTitle:SetPoint("TOP", pagerMenu, "TOP", 0, -18)
pmTitle:SetText("SELECTOR DE BARRAS")
pmTitle:SetTextColor(1, 0.90, 0.65)

local pmClose = C.CreateStyledClose and C.CreateStyledClose(pagerMenu)
if pmClose then
    pmClose:SetSize(54, 46)
    if pmClose.text and C.SetOutlineFont then C.SetOutlineFont(pmClose.text, 20) end
end

local pmLabelScale = pagerMenu:CreateFontString(nil, "OVERLAY")
if C.SetOutlineFont then C.SetOutlineFont(pmLabelScale, 18) end
pmLabelScale:SetPoint("TOPLEFT", 24, -96)
pmLabelScale:SetText("Escala:")
pmLabelScale:SetTextColor(0.85, 0.78, 0.65)

local pmScaleVal = pagerMenu:CreateFontString(nil, "OVERLAY")
if C.SetOutlineFont then C.SetOutlineFont(pmScaleVal, 19) end
pmScaleVal:SetJustifyH("RIGHT")
pmScaleVal:SetPoint("TOPRIGHT", -178, -96)
pmScaleVal:SetTextColor(0.96, 0.92, 0.84)

local pmScaleMinus = C.CreateStyledButton(pagerMenu, "-", 64, 46)
pmScaleMinus:SetPoint("TOPRIGHT", -98, -82)
if pmScaleMinus.text and C.SetOutlineFont then C.SetOutlineFont(pmScaleMinus.text, 24) end

local pmScalePlus = C.CreateStyledButton(pagerMenu, "+", 64, 46)
pmScalePlus:SetPoint("TOPRIGHT", -22, -82)
if pmScalePlus.text and C.SetOutlineFont then C.SetOutlineFont(pmScalePlus.text, 24) end

local pmLabelDir = pagerMenu:CreateFontString(nil, "OVERLAY")
if C.SetOutlineFont then C.SetOutlineFont(pmLabelDir, 18) end
pmLabelDir:SetPoint("TOPLEFT", 24, -156)
pmLabelDir:SetText("Dirección:")
pmLabelDir:SetTextColor(0.85, 0.78, 0.65)

local pmDirBtn = C.CreateStyledButton(pagerMenu, "Arriba", 212, 46)
pmDirBtn:SetPoint("TOPRIGHT", -22, -142)
if pmDirBtn.text and C.SetOutlineFont then C.SetOutlineFont(pmDirBtn.text, 17) end

local pmToggle = C.CreateStyledButton(pagerMenu, "Visible", 212, 50, true)
pmToggle:SetPoint("BOTTOMLEFT", 22, 24)
if pmToggle.text and C.SetOutlineFont then C.SetOutlineFont(pmToggle.text, 17) end

local pmAccept = C.CreateStyledButton(pagerMenu, "Aceptar", 212, 50, true)
pmAccept:SetPoint("BOTTOMRIGHT", -22, 24)
if pmAccept.text and C.SetOutlineFont then C.SetOutlineFont(pmAccept.text, 17) end
pmAccept:SetScript("OnClick", function() pagerMenu:Hide() end)

local function EstilizarPagerMenu()
    if not C.BAG_MEDIA or not C.CrearBorde9 or not C.ColocarBorde9 then return end
    local M = C.BAG_MEDIA
    local StyleLeatherButton = C.StyleLeatherButton

    pagerMenu:SetSize(480, 336)
    pagerMenu:SetBackdrop({ bgFile = M .. "bolsa_cuerpo", tile = true, tileSize = 128 })
    pagerMenu:SetBackdropColor(1, 1, 1, 1)
    local borde = C.CrearBorde9(pagerMenu, M .. "bolsa_borde", 128, 32)
    C.ColocarBorde9(borde, 480, 336, 32)

    local banda = CreateFrame("Frame", nil, pagerMenu)
    banda:SetPoint("TOPLEFT", 2, -2)
    banda:SetPoint("TOPRIGHT", -2, -2)
    banda:SetHeight(62)
    banda:SetFrameLevel(pagerMenu:GetFrameLevel())
    banda:SetBackdrop({ bgFile = M .. "bolsa_solapa_cuerpo", tile = true, tileSize = 128 })
    local bordeBanda = C.CrearBorde9(banda, M .. "bolsa_solapa_borde", 64, 16)
    C.ColocarBorde9(bordeBanda, 476, 62, 16)

    pmTitle:SetParent(banda)
    pmTitle:ClearAllPoints()
    pmTitle:SetPoint("LEFT", banda, "LEFT", 22, 0)
    pmTitle:SetPoint("RIGHT", banda, "RIGHT", -84, 0)
    pmTitle:SetJustifyH("LEFT")

    if pmClose then
        pmClose:ClearAllPoints()
        pmClose:SetPoint("TOPRIGHT", -10, -10)
        pmClose:SetSize(54, 46)
        pmClose:SetFrameLevel(banda:GetFrameLevel() + 2)
        if StyleLeatherButton then StyleLeatherButton(pmClose) end
    end

    if StyleLeatherButton then
        StyleLeatherButton(pmScaleMinus)
        StyleLeatherButton(pmScalePlus)
        StyleLeatherButton(pmDirBtn)
        StyleLeatherButton(pmToggle)
        StyleLeatherButton(pmAccept)
    end
end
EstilizarPagerMenu()

local function PagerMenuUpdate()
    local db = PagerDB()
    pmScaleVal:SetText(string.format("%.2f", db.barPagerScale or 1.2))
    pmDirBtn:SetText(DIR_LABELS[db.barPagerDir] or "Arriba")
    pmToggle:SetText(db.barPagerVisible and "|cff00ff00Visible|r" or "|cffff0000Oculto|r")
end

local function PagerMenuShow()
    PagerMenuUpdate()
    if C.CerrarMenusEdicion then C.CerrarMenusEdicion(pagerMenu) end
    pagerMenu:Show()
end

pmScaleMinus:SetScript("OnClick", function()
    local db = PagerDB()
    local v = (db.barPagerScale or 1.2) - 0.05
    if v < 0.6 then v = 0.6 end
    db.barPagerScale = v
    ApplyBarPagerLayout()
    PagerMenuUpdate()
end)

pmScalePlus:SetScript("OnClick", function()
    local db = PagerDB()
    local v = (db.barPagerScale or 1.2) + 0.05
    if v > 2.5 then v = 2.5 end
    db.barPagerScale = v
    ApplyBarPagerLayout()
    PagerMenuUpdate()
end)

pmDirBtn:SetScript("OnClick", function()
    local db = PagerDB()
    local nextIdx = 1
    for i, d in ipairs(DIR_ORDER) do
        if d == db.barPagerDir then
            nextIdx = (i % #DIR_ORDER) + 1
            break
        end
    end
    db.barPagerDir = DIR_ORDER[nextIdx]
    ApplyBarPagerLayout()
    PagerMenuUpdate()
end)

pmToggle:SetScript("OnClick", function()
    local db = PagerDB()
    db.barPagerVisible = not db.barPagerVisible
    ApplyBarPagerLayout()
    PagerMenuUpdate()
end)

anchor:SetScript("OnMouseUp", function(self, button)
    if button == "RightButton" and CapriMasterEditControl and CapriMasterEditControl:IsVisible() then
        PagerMenuShow()
    end
end)

if C.RegisterEditMode then
    C.RegisterEditMode(function(editing)
        anchor:EnableMouse(editing)
        anchor:SetBackdropColor(0.16, 0.11, 0.07, editing and 0.72 or 0)
        anchor:SetBackdropBorderColor(0.25, 0.90, 0.35, editing and 0.95 or 0)
        if anchor.marcoEdicion then
            if editing then anchor.marcoEdicion:Mostrar(0.25, 0.90, 0.35, 1) else anchor.marcoEdicion:Ocultar() end
        end
        if editing then
            anchor:SetFrameStrata("DIALOG")
            anchor.text:Show()
            if not (InCombatLockdown and InCombatLockdown()) then
                panel:Hide()
            end
        else
            anchor:SetFrameStrata("BACKGROUND")
            anchor.text:Hide()
            pagerMenu:Hide()
        end
    end)
end

SLASH_CAPRIBARPAGER1 = "/selectorbarra"
SLASH_CAPRIBARPAGER2 = "/barras"
SlashCmdList["CAPRIBARPAGER"] = function(msg)
    msg = (msg or ""):lower()
    if msg == "menu" or msg == "ajustes" or msg == "config" then
        PagerMenuShow()
        return
    end
    if msg == "reset" or msg == "reiniciar" then
        local db = PagerDB()
        db.barPagerVisible = true
        db.barPagerScale = 1.2
        db.barPagerDir = "UP"
        db.barPagerPoint, db.barPagerRelPoint, db.barPagerX, db.barPagerY = nil, nil, nil, nil
        anchor:ClearAllPoints()
        anchor:SetPoint("BOTTOMLEFT", UIParent, "BOTTOMLEFT", 280, 24)
        ApplyBarPagerLayout()
        C.Print("Selector de barras restablecido.")
        return
    end
    local db = PagerDB()
    db.barPagerVisible = not db.barPagerVisible
    ApplyBarPagerLayout()
    C.Print("Selector de barras: " .. (db.barPagerVisible and "|cff00ff00Visible|r" or "|cffff0000Oculto|r"))
end

local ev = CreateFrame("Frame")
ev:RegisterEvent("VARIABLES_LOADED")
ev:RegisterEvent("PLAYER_ENTERING_WORLD")
ev:RegisterEvent("ACTIONBAR_PAGE_CHANGED")
ev:RegisterEvent("PLAYER_REGEN_ENABLED")
ev:SetScript("OnEvent", function(_, event)
    if event == "VARIABLES_LOADED" then
        local db = PagerDB()
        if db.barPagerPoint then
            anchor:ClearAllPoints()
            anchor:SetPoint(
                db.barPagerPoint,
                UIParent,
                db.barPagerRelPoint or db.barPagerPoint,
                db.barPagerX or 280,
                db.barPagerY or 24
            )
        end
        ApplyBarPagerLayout()
    elseif event == "PLAYER_ENTERING_WORLD" then
        ApplyBarPagerLayout()
    elseif event == "ACTIONBAR_PAGE_CHANGED" then
        RefreshActivePage()
    elseif event == "PLAYER_REGEN_ENABLED" then
        if pendingApply then
            ApplyBarPagerLayout()
        else
            RefreshActivePage()
        end
    end
end)
