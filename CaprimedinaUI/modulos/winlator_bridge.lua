local addonName, C = ...
local _G = _G or getfenv(0)
C = C or _G.CapriUI or {}
_G.CapriUI = C

-- Puente por pixeles CaprimedinaUI <-> Winlator 11.3 (protocolo v2, compatible v1)
-- Codifica en una tira de 14 celdas en la esquina superior izquierda:
--   - Firma magica (celdas 1, 2, 8 y 14 + marcador v2 en celda 4.B)
--   - Estado del addon, Modo Edicion, escritura en teclado
--   - Posicion, tamano y visibilidad (no tapado) de:
--       * Joystick visual (CapriDPad)     -> Winlator STICK WQSE
--       * Boton Saltar (CapriBtnSaltar)   -> Winlator BUTTON SPACE
--       * Correr auto (CapriBtnCorrer)    -> Winlator BUTTON NUM_LOCK
--       * Caminar (CapriBtnCaminar)       -> Winlator BUTTON KP_DIVIDE
--       * Sentar (CapriBtnSentar)         -> Winlator BUTTON X

local NUM_CELLS = 14
local CELL_FRAC_X = 1.0 / 200.0
local CELL_FRAC_Y = 1.0 / 160.0
local UPDATE_INTERVAL = 0.10

local MAGIC0  = { 202 / 255,  80 / 255, 165 / 255 } -- 0xCA, 0x50, 0xA5
local MAGIC1  = {  82 / 255, 225 / 255,  45 / 255 } -- 0x52, 0xE1, 0x2D
local MAGIC7  = {  31 / 255, 212 / 255, 123 / 255 } -- 0x1F, 0xD4, 0x7B
local MAGIC13 = { 158 / 255,  55 / 255, 196 / 255 } -- 0x9E, 0x37, 0xC4
local VER_B   = 192 / 255 -- protocolo v2

local function BridgeEnabled()
    if type(CaprimedinaUIDB) ~= "table" then return true end
    return CaprimedinaUIDB.enableWinlatorBridge ~= false
end

local COVER_FRAMES = {
    -- Ventanas de CaprimedinaUI
    "CapriMasterConfigMenu",
    "CapriConfigMenu",
    "UnifiedBagFrame",
    "UnifiedBankFrame",
    "CapriRecetasFrame",
    "CapriDialogoFrame",
    "CapriVendedorFrame",
    "CapriCorreoFrame",
    "CapriSubastaFrame",
    "CapriTutorialFrame",
    "UIEscaladorFrame",
    "CapriSmartClickMenu",
    "CapriMapConfig",
    "CapriMapPicker",
    "CapriMapShell",
    "AndroidTouchKeyboard",
    "CapriDPadMenu",
    "CapriBotonesMenu",
    "CapriBarPagerMenu",
    "CapriBarContextMenu",
    "CapriQuestMenu",
    "CapriBindFrame",
    "CapriContextMenu",
    "CapriMasterEditControl",
    -- Paneles de Blizzard
    "GameMenuFrame",
    "WorldMapFrame",
    "SpellBookFrame",
    "CharacterFrame",
    "QuestLogFrame",
    "MerchantFrame",
    "BankFrame",
    "TradeFrame",
    "AuctionFrame",
    "MailFrame",
    "FriendsFrame",
    "HonorFrame",
    "ClassTrainerFrame",
    "TradeSkillFrame",
    "CraftFrame",
    "SkillFrame",
    "MacroFrame",
    "ItemTextFrame",
    "GossipFrame",
    "QuestFrame",
    "TaxiFrame",
    "PetStableFrame",
    "InspectFrame",
    "HelpFrame",
    "ChatConfigFrame",
    "KeyBindingFrame",
    "InterfaceOptionsFrame",
    "VideoOptionsFrame",
    "LootFrame",
    "TalentFrame",
    "StaticPopup1",
    "StaticPopup2",
    "StaticPopup3",
    "StaticPopup4",
    "DropDownList1",
    "DropDownList2",
}

local strip = CreateFrame("Frame", "CapriWinlatorBridgeStrip", UIParent)
strip:SetPoint("TOPLEFT", UIParent, "TOPLEFT", 0, 0)
strip:SetFrameStrata("TOOLTIP")
strip:SetFrameLevel(200)
strip:EnableMouse(false)

local cells = {}
for i = 1, NUM_CELLS do
    local t = strip:CreateTexture(nil, "OVERLAY")
    t:SetTexture("Interface\\Buttons\\WHITE8X8")
    cells[i] = t
end

-- Vista previa opcional de depuracion (/capribridge debug)
local debugMode = false
local debugDpadBox = CreateFrame("Frame", nil, UIParent)
debugDpadBox:SetFrameStrata("TOOLTIP")
debugDpadBox:SetFrameLevel(195)
debugDpadBox:EnableMouse(false)
debugDpadBox:SetBackdrop({
    bgFile = "Interface\\Tooltips\\UI-Tooltip-Background",
    edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border",
    tile = true, tileSize = 8, edgeSize = 10,
    insets = { left = 2, right = 2, top = 2, bottom = 2 },
})
local debugDpadTxt = debugDpadBox:CreateFontString(nil, "OVERLAY")
if C.SetOutlineFont then C.SetOutlineFont(debugDpadTxt, 12) else debugDpadTxt:SetFont("Fonts\\FRIZQT__.TTF", 12, "OUTLINE") end
debugDpadTxt:SetPoint("CENTER", 0, 0)
debugDpadBox:Hide()

local debugJumpBox = CreateFrame("Frame", nil, UIParent)
debugJumpBox:SetFrameStrata("TOOLTIP")
debugJumpBox:SetFrameLevel(195)
debugJumpBox:EnableMouse(false)
debugJumpBox:SetBackdrop({
    bgFile = "Interface\\Tooltips\\UI-Tooltip-Background",
    edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border",
    tile = true, tileSize = 8, edgeSize = 10,
    insets = { left = 2, right = 2, top = 2, bottom = 2 },
})
local debugJumpTxt = debugJumpBox:CreateFontString(nil, "OVERLAY")
if C.SetOutlineFont then C.SetOutlineFont(debugJumpTxt, 10) else debugJumpTxt:SetFont("Fonts\\FRIZQT__.TTF", 10, "OUTLINE") end
debugJumpTxt:SetPoint("CENTER", 0, 0)
debugJumpBox:Hide()

local function LayoutStrip()
    local uiW = (UIParent and UIParent.GetWidth and UIParent:GetWidth()) or 1280
    local uiH = (UIParent and UIParent.GetHeight and UIParent:GetHeight()) or 720
    local cw = uiW * CELL_FRAC_X
    local ch = uiH * CELL_FRAC_Y
    if cw < 2 then cw = 2 end
    if ch < 2 then ch = 2 end

    strip:SetSize(cw * NUM_CELLS, ch)
    strip:ClearAllPoints()
    strip:SetPoint("TOPLEFT", UIParent, "TOPLEFT", 0, 0)

    for i = 1, NUM_CELLS do
        local t = cells[i]
        t:ClearAllPoints()
        t:SetPoint("TOPLEFT", strip, "TOPLEFT", (i - 1) * cw, 0)
        t:SetSize(cw, ch)
    end
end

local function SetCell(idx, r, g, b)
    local t = cells[idx]
    if not t then return end
    if r < 0 then r = 0 elseif r > 1 then r = 1 end
    if g < 0 then g = 0 elseif g > 1 then g = 1 end
    if b < 0 then b = 0 elseif b > 1 then b = 1 end
    t:SetVertexColor(r, g, b, 1)
end

-- Obtiene rectangulo en unidades de UIParent: left, right, bottom, top, cx, cy, w, h
local function GetUIParentRect(frame)
    if not frame or not frame.IsShown or not frame:IsShown() then return nil end
    local eff = frame.GetEffectiveScale and frame:GetEffectiveScale()
    local uiEff = UIParent and UIParent.GetEffectiveScale and UIParent:GetEffectiveScale()
    if not eff or not uiEff or uiEff <= 0 then return nil end
    -- Ojo: en Lua 5.1 "cond and frame:GetCenter()" recorta el segundo valor
    -- de retorno; hay que llamar a GetCenter directamente para recibir cx y cy.
    local cx, cy
    if frame.GetCenter then cx, cy = frame:GetCenter() end
    local fw, fh = 0, 0
    if frame.GetWidth then fw = frame:GetWidth() or 0 end
    if frame.GetHeight then fh = frame:GetHeight() or 0 end
    if not cx or not cy or fw <= 0 or fh <= 0 then return nil end

    local ratio = eff / uiEff
    local ux = cx * ratio
    local uy = cy * ratio
    local uw = fw * ratio
    local uh = fh * ratio
    local hw = uw * 0.5
    local hh = uh * 0.5
    return ux - hw, ux + hw, uy - hh, uy + hh, ux, uy, uw, uh
end

local function RectsOverlap(l1, r1, b1, t1, l2, r2, b2, t2)
    return l1 < r2 and r1 > l2 and b1 < t2 and t1 > b2
end

local STRATA_RANK = {
    BACKGROUND = 1,
    LOW = 2,
    MEDIUM = 3,
    HIGH = 4,
    DIALOG = 5,
    FULLSCREEN = 6,
    FULLSCREEN_DIALOG = 7,
    TOOLTIP = 8,
}

-- Frames permanentes del HUD que nunca deben considerarse ventanas que tapan controles
local IGNORED_FRAMES = {
    CapriDPad = true,
    CapriBtnSaltar = true,
    CapriBtnCorrer = true,
    CapriBtnCaminar = true,
    CapriBtnSentar = true,
    CapriWinlatorBridgeStrip = true,
    CapriPlayerAnchor = true,
    CapriTargetAnchor = true,
    CapriMinimapAnchor = true,
    CapriTooltipAnchor = true,
    CapriDragLeft = true,
    CapriDragBL = true,
    CapriDragMain = true,
    CapriDragBR = true,
    CapriDragRight = true,
    CapriPetBarContainer = true,
    CapriBarPager = true,
    CapriBotones = true,
    PlayerFrame = true,
    TargetFrame = true,
    FocusFrame = true,
    MinimapCluster = true,
    Minimap = true,
    MainMenuBar = true,
    MainMenuBarArtFrame = true,
    ChatFrame1 = true,
    ChatFrame1EditBox = true,
    BuffFrame = true,
    ConsolidatedBuffs = true,
    TemporaryEnchantFrame = true,
    WatchFrame = true,
    QuestWatchFrame = true,
    GameTooltip = true,
    WorldStateAlwaysUpFrame = true,
    CastingBarFrame = true,
    MirrorTimer1 = true,
}

local COVER_FRAMES_SET = {}
for i = 1, #COVER_FRAMES do
    COVER_FRAMES_SET[COVER_FRAMES[i]] = true
end

-- Cache de ventanas abiertas de CUALQUIER addon (reutiliza tablas y escanea cada 1.5s para ahorrar CPU/RAM en MediaTek/Winlator)
local dynamicCoverFrames = {}
local dynamicCoverCount = 0
local dynamicScanAccum = 1.50

local function IsIgnoredDynamicFrame(f, name)
    if name then
        if IGNORED_FRAMES[name] or COVER_FRAMES_SET[name] then return true end
        if string.find(name, "^CapriBar") or string.find(name, "^CapriBtn")
            or string.find(name, "^CapriAction") or string.find(name, "^CapriDrag")
            or string.find(name, "^ActionButton") or string.find(name, "^MultiBar")
            or string.find(name, "^PetActionButton") or string.find(name, "^ShapeshiftButton")
            or string.find(name, "^ChatFrame") or string.find(name, "^PartyMemberFrame")
            or string.find(name, "^RaidPullout") or string.find(name, "^NamePlate") then
            return true
        end
    end
    return false
end

local function RefreshDynamicCoverFrames()
    dynamicCoverCount = 0
    if type(EnumerateFrames) ~= "function" or not UIParent then
        return
    end
    local uiW = (UIParent.GetWidth and UIParent:GetWidth()) or 1280
    local uiH = (UIParent.GetHeight and UIParent:GetHeight()) or 720
    local f = EnumerateFrames()
    while f do
        if f ~= UIParent and f.GetParent and f:GetParent() == UIParent
            and f.IsVisible and f:IsVisible()
            and f.IsMouseEnabled and f:IsMouseEnabled() then
            local name = f.GetName and f:GetName()
            if not IsIgnoredDynamicFrame(f, name) then
                local strata = (f.GetFrameStrata and f:GetFrameStrata()) or "MEDIUM"
                local rank = STRATA_RANK[strata] or 0
                if rank >= 3 then -- MEDIUM o superior (evita fondos y barras)
                    local alpha = (f.GetAlpha and f:GetAlpha()) or 1
                    if alpha > 0.15 then
                        local fl, fr, fb, ft, _, _, fw, fh = GetUIParentRect(f)
                        if fl and fw >= 90 and fh >= 90
                            and not (fw >= uiW * 0.98 and fh >= uiH * 0.98) then
                            dynamicCoverCount = dynamicCoverCount + 1
                            local entry = dynamicCoverFrames[dynamicCoverCount]
                            if not entry then
                                entry = {}
                                dynamicCoverFrames[dynamicCoverCount] = entry
                            end
                            entry.frame = f
                            entry.name = name or "(addon)"
                            entry.rank = rank
                            entry.lvl = (f.GetFrameLevel and f:GetFrameLevel()) or 0
                        end
                    end
                end
            end
        end
        f = EnumerateFrames(f)
    end
    for i = dynamicCoverCount + 1, #dynamicCoverFrames do
        dynamicCoverFrames[i].frame = nil
    end
end

local function IsCoveredByAnyWindow(l, r, b, t, blockers, btnFrame)
    local covered = false
    for i = 1, #COVER_FRAMES do
        local name = COVER_FRAMES[i]
        local f = _G[name]
        if f and ((f.IsVisible and f:IsVisible()) or (f.IsShown and f:IsShown())) then
            local alpha = (f.GetAlpha and f:GetAlpha()) or 1
            if alpha > 0.05 then
                local fl, fr, fb, ft = GetUIParentRect(f)
                if fl and RectsOverlap(l, r, b, t, fl, fr, fb, ft) then
                    covered = true
                    if blockers then blockers[#blockers + 1] = name end
                end
            end
        end
    end

    -- Si el chat esta expandido y se solapa con el control, desactivar el control
    local cf = _G.ChatFrame1
    if cf and ((cf.IsVisible and cf:IsVisible()) or (cf.IsShown and cf:IsShown())) then
        local cfScale = (cf.GetScale and cf:GetScale()) or 1
        if cfScale > 1.05 then
            local fl, fr, fb, ft = GetUIParentRect(cf)
            if fl and RectsOverlap(l, r, b, t, fl, fr, fb, ft) then
                covered = true
                if blockers then blockers[#blockers + 1] = "ChatFrame1" end
            end
        end
    end

    -- Ventanas detectadas dinamicamente de CUALQUIER otro addon
    if dynamicCoverCount > 0 then
        local btnRank = 2
        local btnLvl = 0
        if btnFrame then
            local bs = btnFrame.GetFrameStrata and btnFrame:GetFrameStrata()
            btnRank = (bs and STRATA_RANK[bs]) or 2
            btnLvl = (btnFrame.GetFrameLevel and btnFrame:GetFrameLevel()) or 0
        end
        for i = 1, dynamicCoverCount do
            local entry = dynamicCoverFrames[i]
            local f = entry and entry.frame
            if f and f.IsVisible and f:IsVisible() then
                if entry.rank > btnRank or (entry.rank == btnRank and entry.lvl >= btnLvl) then
                    local fl, fr, fb, ft = GetUIParentRect(f)
                    if fl and RectsOverlap(l, r, b, t, fl, fr, fb, ft) then
                        covered = true
                        if blockers then blockers[#blockers + 1] = entry.name end
                    end
                end
            end
        end
    end

    return covered
end

local function IsEditingLayout()
    local ed = _G.CapriMasterEditControl
    return ed and ed.IsVisible and ed:IsVisible() and true or false
end

local function IsTyping()
    local vkb = _G.AndroidTouchKeyboard
    if vkb and vkb.IsShown and vkb:IsShown() then return true end
    if type(GetCurrentKeyBoardFocus) == "function" and GetCurrentKeyBoardFocus() ~= nil then
        return true
    end
    return false
end

local function Clamp01(v)
    if v < 0 then return 0 end
    if v > 1 then return 1 end
    return v
end

local lastState = {
    dpadActive = false,
    jumpActive = false,
    editMode = false,
    typing = false,
    dpadCX = 0, dpadCY = 0, dpadW = 0, dpadH = 0,
    jumpCX = 0, jumpCY = 0, jumpW = 0, jumpH = 0,
}

local function UpdateDebugOverlay(box, txt, shown, active, cx, cy, w, h, label)
    if not debugMode or not shown then
        box:Hide()
        return
    end
    local uiW = UIParent:GetWidth() or 1280
    local uiH = UIParent:GetHeight() or 720
    local px = cx * uiW
    local py = (1 - cy) * uiH
    local pw = math.max(16, w * uiW)
    local ph = math.max(16, h * uiH)
    box:ClearAllPoints()
    box:SetPoint("CENTER", UIParent, "BOTTOMLEFT", px, py)
    box:SetSize(pw, ph)
    if active then
        box:SetBackdropColor(0.10, 0.85, 0.25, 0.22)
        box:SetBackdropBorderColor(0.20, 1.00, 0.35, 0.95)
        txt:SetText("|cff4cff66" .. label .. " ON|r")
    else
        box:SetBackdropColor(0.95, 0.15, 0.15, 0.22)
        box:SetBackdropBorderColor(1.00, 0.25, 0.25, 0.95)
        txt:SetText("|cffff4c4c" .. label .. " OFF|r")
    end
    box:Show()
end

local function UpdateBridge()
    if not BridgeEnabled() then
        strip:Hide()
        debugDpadBox:Hide()
        debugJumpBox:Hide()
        return
    end

    if not strip:IsShown() then strip:Show() end

    local uiW = (UIParent and UIParent.GetWidth and UIParent:GetWidth()) or 1280
    local uiH = (UIParent and UIParent.GetHeight and UIParent:GetHeight()) or 720
    if uiW <= 0 or uiH <= 0 then return end

    local editMode = IsEditingLayout()
    local typing = IsTyping()
    local dpadShown, dpadActive = false, false
    local dpadCX, dpadCY, dpadW, dpadH = 0, 0, 0, 0

    local dpadBlockers, jumpBlockers = {}, {}

    local dpadFrame = _G.CapriDPad
    local dl, dr, db, dt, dcx, dcy, dw, dh = GetUIParentRect(dpadFrame)
    if dl then
        dpadShown = true
        dpadCX = Clamp01(dcx / uiW)
        dpadCY = Clamp01(1.0 - (dcy / uiH))
        dpadW  = Clamp01(dw / uiW)
        dpadH  = Clamp01(dh / uiH)
        dpadActive = (not editMode) and (not typing) and (not IsCoveredByAnyWindow(dl, dr, db, dt, dpadBlockers, dpadFrame))
    end

    local jumpShown, jumpActive = false, false
    local jumpCX, jumpCY, jumpW, jumpH = 0, 0, 0, 0

    local jumpFrame = _G.CapriBtnSaltar
    local jl, jr, jb, jt, jcx, jcy, jw, jh = GetUIParentRect(jumpFrame)
    if jl then
        jumpShown = true
        jumpCX = Clamp01(jcx / uiW)
        jumpCY = Clamp01(1.0 - (jcy / uiH))
        jumpW  = Clamp01(jw / uiW)
        jumpH  = Clamp01(jh / uiH)
        jumpActive = (not editMode) and (not typing) and (not IsCoveredByAnyWindow(jl, jr, jb, jt, jumpBlockers, jumpFrame))
    end

    local function SampleBtn(frame)
        local shown, active, cx, cy, w, h = false, false, 0, 0, 0, 0
        local l, r, b, t, fcx, fcy, fw, fh = GetUIParentRect(frame)
        if l then
            shown = true
            cx = Clamp01(fcx / uiW)
            cy = Clamp01(1.0 - (fcy / uiH))
            w  = Clamp01(fw / uiW)
            h  = Clamp01(fh / uiH)
            active = (not editMode) and (not typing) and (not IsCoveredByAnyWindow(l, r, b, t, nil, frame))
        end
        return shown, active, cx, cy, w, h
    end

    local _, runActive,  runCX,  runCY,  runW,  runH  = SampleBtn(_G.CapriBtnCorrer)
    local _, walkActive, walkCX, walkCY, walkW, walkH = SampleBtn(_G.CapriBtnCaminar)
    local _, sitActive,  sitCX,  sitCY,  sitW,  sitH  = SampleBtn(_G.CapriBtnSentar)

    -- Escribir las 14 celdas del protocolo v2 (celdas 1..8 compatibles con v1)
    SetCell(1,  MAGIC0[1], MAGIC0[2], MAGIC0[3])
    SetCell(2,  MAGIC1[1], MAGIC1[2], MAGIC1[3])
    SetCell(3,  1.0, editMode and 1.0 or 0.0, dpadActive and 1.0 or 0.0)
    SetCell(4,  jumpActive and 1.0 or 0.0, typing and 1.0 or 0.0, VER_B)
    SetCell(5,  dpadCX, dpadCY, runActive and 1.0 or 0.0)
    SetCell(6,  dpadW, dpadH, jumpCX)
    SetCell(7,  jumpCY, jumpW, jumpH)
    SetCell(8,  MAGIC7[1], MAGIC7[2], MAGIC7[3])
    SetCell(9,  walkActive and 1.0 or 0.0, sitActive and 1.0 or 0.0, 0.0)
    SetCell(10, runCX, runCY, runW)
    SetCell(11, runH, walkCX, walkCY)
    SetCell(12, walkW, walkH, sitCX)
    SetCell(13, sitCY, sitW, sitH)
    SetCell(14, MAGIC13[1], MAGIC13[2], MAGIC13[3])

    lastState.dpadActive = dpadActive
    lastState.jumpActive = jumpActive
    lastState.editMode = editMode
    lastState.typing = typing
    lastState.dpadBlockers = dpadBlockers
    lastState.jumpBlockers = jumpBlockers
    lastState.dpadCX, lastState.dpadCY, lastState.dpadW, lastState.dpadH = dpadCX, dpadCY, dpadW, dpadH
    lastState.jumpCX, lastState.jumpCY, lastState.jumpW, lastState.jumpH = jumpCX, jumpCY, jumpW, jumpH

    UpdateDebugOverlay(debugDpadBox, debugDpadTxt, dpadShown, dpadActive, dpadCX, dpadCY, dpadW, dpadH, "WQSE")
    UpdateDebugOverlay(debugJumpBox, debugJumpTxt, jumpShown, jumpActive, jumpCX, jumpCY, jumpW, jumpH, "JUMP")
end

function C.WinlatorBridgeAplicar()
    LayoutStrip()
    UpdateBridge()
end

local driver = CreateFrame("Frame")
local elapsedAccum = 0
driver:RegisterEvent("PLAYER_LOGIN")
driver:RegisterEvent("PLAYER_ENTERING_WORLD")
driver:RegisterEvent("DISPLAY_SIZE_CHANGED")
driver:RegisterEvent("UI_SCALE_CHANGED")
driver:SetScript("OnEvent", function()
    LayoutStrip()
    UpdateBridge()
end)
driver:SetScript("OnUpdate", function(_, elapsed)
    local dt = elapsed or 0
    dynamicScanAccum = dynamicScanAccum + dt
    if dynamicScanAccum >= 1.50 then
        dynamicScanAccum = 0
        if BridgeEnabled() and not IsEditingLayout() and not IsTyping() then
            RefreshDynamicCoverFrames()
        end
    end
    elapsedAccum = elapsedAccum + dt
    if elapsedAccum < UPDATE_INTERVAL then return end
    elapsedAccum = 0
    UpdateBridge()
end)

SLASH_CAPRIBRIDGE1 = "/capribridge"
SLASH_CAPRIBRIDGE2 = "/bridge"
SlashCmdList["CAPRIBRIDGE"] = function(msg)
    msg = string.lower(string.gsub(msg or "", "^%s*(.-)%s*$", "%1"))
    if type(CaprimedinaUIDB) ~= "table" then CaprimedinaUIDB = {} end
    if msg == "on" then
        CaprimedinaUIDB.enableWinlatorBridge = true
        C.WinlatorBridgeAplicar()
        if C.Print then C.Print("Puente Winlator: |cff00ff00ON|r") end
    elseif msg == "off" then
        CaprimedinaUIDB.enableWinlatorBridge = false
        C.WinlatorBridgeAplicar()
        if C.Print then C.Print("Puente Winlator: |cffff4444OFF|r") end
    elseif msg == "debug" then
        debugMode = not debugMode
        UpdateBridge()
        if C.Print then
            C.Print("Vista previa Puente Winlator: " .. (debugMode and "|cff00ff00ON|r (verde=activo, rojo=tapado)" or "|cffff4444OFF|r"))
        end
    else
        local editMode = IsEditingLayout()
        local function Fresh(frame)
            local names, shown, covered = {}, false, false
            local l, r, b, t = GetUIParentRect(frame)
            if l then
                shown = true
                covered = IsCoveredByAnyWindow(l, r, b, t, names, frame)
            end
            return shown, (shown and not editMode and not covered), names
        end
        local dShown, dActive, dB = Fresh(_G.CapriDPad)
        local jShown, jActive, jB = Fresh(_G.CapriBtnSaltar)
        local s = lastState
        if C.Print then
            C.Print(string.format("Puente Winlator (%s) - WQSE: %s (%.2f,%.2f) - Saltar: %s (%.2f,%.2f)",
                BridgeEnabled() and "ON" or "OFF",
                dActive and "ACTIVO" or "OCULTO", s.dpadCX, s.dpadCY,
                jActive and "ACTIVO" or "OCULTO", s.jumpCX, s.jumpCY))
            if #dB > 0 then C.Print("WQSE tapado por: " .. table.concat(dB, ", ")) end
            if #jB > 0 then C.Print("Saltar tapado por: " .. table.concat(jB, ", ")) end
            if not dShown then C.Print("WQSE no visible (joystick oculto)") end
            if not jShown then C.Print("Saltar no visible (boton oculto)") end
            C.Print("Uso: /capribridge [on|off|debug]")
        end
    end
end
