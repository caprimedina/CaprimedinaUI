-- =========================================================================
--  CaprimedinaUI - Módulo Mapa Táctil (Mapster 1.3.9 integrado y rediseñado)
--  Sin dependencias externas (Ace3 / LibStub / LibWindow / LibBabble).
--  Diseñado con los bordes, texturas y paleta de CaprimedinaUI para
--  Android (Winlator 11.3) y PC.
-- =========================================================================

local _G = _G or getfenv(0)
local unpack = _G.unpack or (_G.table and _G.table.unpack)
local math_floor, math_ceil, math_fmod = math.floor, math.ceil, math.fmod
local math_min, math_max, math_abs, math_sqrt = math.min, math.max, math.abs, math.sqrt
local str_format, str_sub, str_len, str_lower, str_find = string.format, string.sub, string.len, string.lower, string.find

local addonName, C = ...
C = C or _G.CapriUI or {}
_G.CapriUI = C

local Datos = C.MapaDatos or {}
local ICON_PATH = (C.media or "Interface\\AddOns\\CaprimedinaUI\\texturas\\") .. "mapa\\"

local ORO         = { 0.90, 0.74, 0.36 }
local ORO_CLARO   = { 1.00, 0.91, 0.66 }
local TEXTO       = { 0.95, 0.92, 0.84 }
local TEXTO_SUAVE = { 0.76, 0.70, 0.58 }
local VERDE       = { 0.45, 0.94, 0.48 }
local ROJO        = { 0.98, 0.42, 0.42 }
local AMBAR       = { 1.00, 0.80, 0.34 }

-- Presets de tinte para zonas no exploradas (FogClear)
local FOG_PRESETS = {
    { nombre = "Normal",   r = 1.00, g = 1.00, b = 1.00, a = 1.00 },
    { nombre = "Sutil",    r = 0.78, g = 0.74, b = 0.66, a = 0.92 },
    { nombre = "Sepia",    r = 0.86, g = 0.70, b = 0.48, a = 0.88 },
    { nombre = "Azulada",  r = 0.56, g = 0.68, b = 0.90, a = 0.86 },
    { nombre = "Oscura",   r = 0.42, g = 0.38, b = 0.36, a = 0.82 },
}

local QUEST_OBJ_LABELS = {
    [0] = "Ocultos",
    [1] = "Solo Zonas",
    [2] = "Zonas y Panel",
}

local M = {
    activo = false,
    hooksListos = false,
    eventsListos = false,
    miniMap = false,
    elementsHidden = false,
    bordersVisible = true,
    realZone = nil,
    mapCont = nil,
    mapContId = nil,
    mapZone = nil,
    zoomOverride = false,
    blobWasVisible = nil,
    blobNewScale = nil,
    oldBFMOnUpdate = nil,
    -- Guardas de frames
    shell = nil,
    header = nil,
    footer = nil,
    resizeGrip = nil,
    titleFS = nil,
    coordsPlayerFS = nil,
    coordsCursorFS = nil,
    btnToggleSize = nil,
    btnLock = nil,
    btnQuestObj = nil,
    btnPicker = nil,
    btnConfig = nil,
    btnMyZone = nil,
    btnZoomOut = nil,
    btnScaleMinus = nil,
    btnScalePlus = nil,
    pickerFrame = nil,
    configFrame = nil,
    battleBorder = nil,
    -- Backups de APIs originales (sin depender de AceHook)
    origGetNumMapOverlays = GetNumMapOverlays,
    origWorldMapFrame_Update = nil,
    origBattlefieldMinimap_Update = nil,
    origWorldMapZoneDropDown_Initialize = nil,
    origWorldMapUnit_Update = nil,
    origBorderState = {},
    bfmHooked = false,
    uiSetupDone = false,
    elementsToHide = {},
    discoveredTmp = {},
    coordsTimer = 0,
    pickerCat = "continentes",
    pickerTabBtns = {},
    pickerItemBtns = {},
    configWidgets = {},
    -- Estado del redimensionado tactil
    sos = { dist = 1, x = 0, y = 0, left = 0, top = 0, scale = 1, efScale = 1 },
}

-- =========================================================================
--  CONFIGURACIÓN Y PERSISTENCIA (CaprimedinaUIDB.mapa)
-- =========================================================================

local MAP_DEFAULTS = {
    strata = "HIGH",
    arrowScale = 1.15,
    poiScale = 0.95,
    questObjectives = 2,
    scale = 0.72,
    alpha = 1.0,
    x = 0,
    y = 0,
    point = "CENTER",
    disableMouse = false,
    locked = false,
    miniMap = false,
    -- Sub-módulos Mapster
    coordsEnabled = true,
    coordsAccuracy = 1,
    fogEnabled = true,
    fogPreset = 1,
    groupIconsEnabled = true,
    instanceMapsEnabled = true,
    battleMapEnabled = true,
    battleMapHideTextures = false,
    minimapClickOpen = true,
    -- Modo Compacto (Mini)
    mini = {
        x = 0,
        y = 0,
        point = "CENTER",
        scale = 0.95,
        alpha = 0.95,
        hideBorder = false,
        disableMouse = false,
    },
}

local function CopyMissingDefaults(dst, src)
    for k, v in pairs(src) do
        if type(v) == "table" then
            if type(dst[k]) ~= "table" then dst[k] = {} end
            CopyMissingDefaults(dst[k], v)
        elseif dst[k] == nil then
            dst[k] = v
        end
    end
end

local function EnsureDB()
    if type(CaprimedinaUIDB) ~= "table" then CaprimedinaUIDB = {} end
    if CaprimedinaUIDB.enableMapa == nil then CaprimedinaUIDB.enableMapa = true end
    if type(CaprimedinaUIDB.mapa) ~= "table" then CaprimedinaUIDB.mapa = {} end
    CopyMissingDefaults(CaprimedinaUIDB.mapa, MAP_DEFAULTS)

    if type(CaprimedinaUIDB.mapaFogData) ~= "table" then
        CaprimedinaUIDB.mapaFogData = {}
    end
    local fog = CaprimedinaUIDB.mapaFogData
    if type(Datos.ERRATA) == "table" then
        for zone, subzones in pairs(Datos.ERRATA) do
            if type(fog[zone]) ~= "table" then
                fog[zone] = {}
            end
            for sub, val in pairs(subzones) do
                if fog[zone][sub] == nil then
                    fog[zone][sub] = val
                end
            end
        end
    end

    return CaprimedinaUIDB.mapa
end

local function GetDB()
    return EnsureDB()
end

local function GetModeDB()
    local db = EnsureDB()
    if M.miniMap then
        return db.mini
    end
    return db
end

local function IsEnabled()
    return not (type(CaprimedinaUIDB) == "table" and CaprimedinaUIDB.enableMapa == false)
end

local function Print(msg)
    if C and C.Print then
        C.Print(msg)
    elseif DEFAULT_CHAT_FRAME then
        DEFAULT_CHAT_FRAME:AddMessage("|cff00ccff[CaprimedinaUI]|r " .. tostring(msg))
    end
end

local function Clamp(v, lo, hi)
    if v < lo then return lo end
    if v > hi then return hi end
    return v
end

-- =========================================================================
--  HELPERS VISUALES (Estilo firma de CaprimedinaUI)
-- =========================================================================

local function SetFont(fs, size, outline)
    if not fs then return end
    if outline ~= false and C and C.SetOutlineFont then
        C.SetOutlineFont(fs, size)
    elseif outline ~= false then
        fs:SetFont("Fonts\\FRIZQT__.TTF", size, "OUTLINE")
    else
        fs:SetFont("Fonts\\FRIZQT__.TTF", size)
    end
    fs:SetShadowOffset(1, -1)
    fs:SetShadowColor(0, 0, 0, 0.95)
end

local function CrearTexto(parent, size, color, outline)
    local fs = parent:CreateFontString(nil, "OVERLAY")
    SetFont(fs, size, outline)
    fs:SetTextColor(unpack(color or TEXTO))
    return fs
end

local function CrearMarcoPanel(parent, w, h, conBanda, bandaH)
    local tieneCapri = C and C.BAG_MEDIA and C.CrearBorde9 and C.ColocarBorde9
    if tieneCapri then
        local BM = C.BAG_MEDIA
        parent:SetBackdrop({ bgFile = BM .. "bolsa_cuerpo", tile = true, tileSize = 128 })
        parent:SetBackdropColor(1, 1, 1, 1)
        local borde = C.CrearBorde9(parent, BM .. "bolsa_borde", 128, 32, "BORDER")
        parent._capriBorde9 = borde
        parent._capriBordeCorner = 32
        C.ColocarBorde9(borde, w, h, 32)

        if C.media then
            local riv = {}
            local pos = {
                { "TOPLEFT",     10, -10 },
                { "TOPRIGHT",   -10, -10 },
                { "BOTTOMLEFT",  10,  10 },
                { "BOTTOMRIGHT",-10,  10 },
            }
            for i, p in ipairs(pos) do
                local r = parent:CreateTexture(nil, "OVERLAY")
                r:SetTexture(C.media .. "remache")
                r:SetSize(11, 11)
                r:SetPoint(p[1], p[2], p[3])
                riv[i] = r
            end
            parent._capriRivets = riv
        end

        if conBanda then
            local bh = bandaH or 52
            local banda = CreateFrame("Frame", nil, parent)
            banda:SetPoint("TOPLEFT", 2, -2)
            banda:SetPoint("TOPRIGHT", -2, -2)
            banda:SetHeight(bh)
            banda:SetFrameLevel(parent:GetFrameLevel() + 1)
            banda:SetBackdrop({ bgFile = BM .. "bolsa_solapa_cuerpo", tile = true, tileSize = 128 })
            banda:SetBackdropColor(1, 1, 1, 1)
            local bb = C.CrearBorde9(banda, BM .. "bolsa_solapa_borde", 64, 16, "BORDER")
            C.ColocarBorde9(bb, math_max(64, w - 4), bh, 16)
            banda._capriBorde9 = bb
            banda._capriBordeCorner = 16
            return banda
        end
    else
        parent:SetBackdrop({
            bgFile = "Interface\\Buttons\\WHITE8X8",
            edgeFile = "Interface\\Buttons\\WHITE8X8",
            edgeSize = 2,
        })
        parent:SetBackdropColor(0.06, 0.05, 0.04, 0.96)
        parent:SetBackdropBorderColor(0.84, 0.68, 0.30, 0.98)
        if conBanda then
            local banda = CreateFrame("Frame", nil, parent)
            banda:SetPoint("TOPLEFT", 2, -2)
            banda:SetPoint("TOPRIGHT", -2, -2)
            banda:SetHeight(bandaH or 52)
            banda:SetBackdrop({ bgFile = "Interface\\Buttons\\WHITE8X8" })
            banda:SetBackdropColor(0.14, 0.11, 0.07, 0.98)
            return banda
        end
    end
    return nil
end

local function AjustarBorde9(frame, w, h, e)
    if frame and frame._capriBorde9 and C and C.ColocarBorde9 then
        C.ColocarBorde9(frame._capriBorde9, w, h, e or frame._capriBordeCorner or 32)
    end
end

local function CrearBotonCapri(parent, texto, w, h, primario, fontSize)
    local b = CreateFrame("Button", nil, parent)
    b:SetSize(w, h)
    b:SetBackdrop({ bgFile = "Interface\\Buttons\\WHITE8X8" })
    b:RegisterForClicks("AnyUp")

    b.text = b:CreateFontString(nil, "OVERLAY")
    SetFont(b.text, fontSize or 14, true)
    b.text:SetPoint("CENTER", 0, 0)
    b.text:SetText(texto or "")
    b.SetText = function(self, t)
        if self.text then self.text:SetText(t or "") end
    end

    if primario then
        b.defaultColor = { 0.38, 0.24, 0.09, 0.98 }
        b.hoverColor   = { 0.54, 0.36, 0.14, 1.00 }
        b.pressColor   = { 0.68, 0.48, 0.20, 1.00 }
        b.text:SetTextColor(unpack(ORO_CLARO))
    else
        b.defaultColor = { 0.16, 0.12, 0.07, 0.97 }
        b.hoverColor   = { 0.28, 0.20, 0.11, 1.00 }
        b.pressColor   = { 0.42, 0.30, 0.15, 1.00 }
        b.text:SetTextColor(unpack(TEXTO))
    end

    b:SetBackdropColor(unpack(b.defaultColor))
    b:SetScript("OnEnter", function(self)
        self:SetBackdropColor(unpack(self.hoverColor))
    end)
    b:SetScript("OnLeave", function(self)
        self:SetBackdropColor(unpack(self.defaultColor))
    end)
    b:SetScript("OnMouseDown", function(self)
        self:SetBackdropColor(unpack(self.pressColor))
    end)
    b:SetScript("OnMouseUp", function(self)
        if self:IsMouseOver() then
            self:SetBackdropColor(unpack(self.hoverColor))
        else
            self:SetBackdropColor(unpack(self.defaultColor))
        end
    end)

    if C and C.BordeFino then
        b._capriBordeBoton = C.BordeFino(
            b,
            primario and 0.95 or 0.72,
            primario and 0.78 or 0.56,
            primario and 0.36 or 0.26,
            0.96
        )
    end

    if primario and C and C.media then
        local g = b:CreateTexture(nil, "BACKGROUND")
        g:SetTexture(C.media .. "glow")
        g:SetPoint("CENTER", 0, 0)
        g:SetSize(w * 1.35, h * 1.7)
        g:SetVertexColor(1, 0.78, 0.35, 0.16)
        b._capriGlow = g
    end

    local hl = b:CreateTexture(nil, "HIGHLIGHT")
    hl:SetPoint("TOPLEFT", 2, -2)
    hl:SetPoint("BOTTOMRIGHT", -2, 2)
    hl:SetTexture("Interface\\Buttons\\WHITE8X8")
    hl:SetVertexColor(1, 0.88, 0.52, 0.09)

    return b
end

local function SetBotonActivo(b, activo, texto)
    if not b then return end
    if texto ~= nil then b:SetText(texto) end
    if activo then
        b.defaultColor = { 0.14, 0.29, 0.12, 0.98 }
        b.hoverColor   = { 0.20, 0.38, 0.17, 1.00 }
        b.pressColor   = { 0.28, 0.50, 0.22, 1.00 }
        if b.text then b.text:SetTextColor(unpack(VERDE)) end
        if b._capriBordeBoton and C.ColorearBorde then
            C.ColorearBorde(b._capriBordeBoton, 0.45, 0.90, 0.45, 0.98)
        end
    else
        b.defaultColor = { 0.22, 0.10, 0.09, 0.96 }
        b.hoverColor   = { 0.34, 0.15, 0.13, 1.00 }
        b.pressColor   = { 0.46, 0.20, 0.17, 1.00 }
        if b.text then b.text:SetTextColor(unpack(ROJO)) end
        if b._capriBordeBoton and C.ColorearBorde then
            C.ColorearBorde(b._capriBordeBoton, 0.82, 0.38, 0.34, 0.92)
        end
    end
    b:SetBackdropColor(unpack(b.defaultColor))
end

local function CrearPanelInset(parent, r, g, b, a)
    local f = CreateFrame("Frame", nil, parent)
    f:SetBackdrop({ bgFile = "Interface\\ChatFrame\\ChatFrameBackground" })
    f:SetBackdropColor(r or 0.025, g or 0.018, b or 0.012, a or 0.92)
    if C and C.BordeFino then
        f._capriBorde = C.BordeFino(f, 0.62, 0.48, 0.24, 0.92)
    end
    return f
end

-- =========================================================================
--  POSICIONAMIENTO Y ESCALA (reemplaza LibWindow-1.1 sin dependencias)
-- =========================================================================

local function GetShellSize(mini)
    if mini then
        local s = WORLDMAP_WINDOWED_SIZE or 0.573
        local mapW = math_floor(1002 * s + 0.5)
        local mapH = math_floor(668 * s + 0.5)
        return mapW + 20 + 20, mapH + 20 + 46 + 44 + 8
    end
    return 1024 + 24, 768 + 54 + 52 + 8
end

local function GetShellMargins(mini)
    if mini then
        return 10, 48, 46
    end
    return 12, 58, 56
end

local function GetMaxScale(mini)
    local sw = (UIParent and UIParent:GetWidth()) or (GetScreenWidth and GetScreenWidth()) or 1280
    local sh = (UIParent and UIParent:GetHeight()) or (GetScreenHeight and GetScreenHeight()) or 768
    if sw <= 0 then sw = 1280 end
    if sh <= 0 then sh = 768 end
    local fw, fh = GetShellSize(mini)
    -- Permite llegar prácticamente al borde real de la pantalla (99%) sin salirse
    local maxW = (sw * 0.992) / fw
    local maxH = (sh * 0.992) / fh
    local maxS = math_min(maxW, maxH)
    if maxS < 0.45 then maxS = 0.45 end
    return math_floor(maxS * 1000) / 1000
end

local function GetCenterOffsetUI(frame)
    if not (frame and UIParent) then return 0, 0 end
    local cx, cy = frame:GetCenter()
    local pcx, pcy = UIParent:GetCenter()
    if not (cx and cy and pcx and pcy) then return 0, 0 end
    local fs = frame:GetEffectiveScale() or 1
    local ps = UIParent:GetEffectiveScale() or 1
    if ps <= 0 then ps = 1 end
    return ((cx * fs) / ps) - pcx, ((cy * fs) / ps) - pcy
end

local function ClampCenterOffset(dx, dy, scale, frame)
    local pw = (UIParent and UIParent:GetWidth()) or 1280
    local ph = (UIParent and UIParent:GetHeight()) or 768
    local padX, topPad, botPad = GetShellMargins(M.miniMap)
    local w = (frame and frame:GetWidth()) or (M.miniMap and 594 or 1024)
    local h = (frame and frame:GetHeight()) or (M.miniMap and 403 or 768)
    local s = (scale and scale > 0) and scale or 1

    -- Mitades del shell completo respecto al centro de WorldMapFrame (en coords de UIParent)
    local halfW = (w * 0.5 + padX) * s
    local upH   = (h * 0.5 + topPad) * s
    local downH = (h * 0.5 + botPad) * s

    local minX = -(pw * 0.5) + halfW
    local maxX =  (pw * 0.5) - halfW
    if minX > maxX then
        dx = 0
    else
        dx = Clamp(dx, minX, maxX)
    end

    local minY = -(ph * 0.5) + downH
    local maxY =  (ph * 0.5) - upH
    if minY > maxY then
        dy = 0
    else
        dy = Clamp(dy, minY, maxY)
    end

    return dx, dy
end

local function ApplyCenterOffset(frame, dx, dy, scale)
    if not (frame and UIParent) then return end
    local s = (scale and scale > 0) and scale or (frame:GetScale() or 1)
    dx, dy = ClampCenterOffset(dx, dy, s, frame)
    frame:ClearAllPoints()
    frame:SetPoint("CENTER", UIParent, "CENTER", dx / s, dy / s)
    return dx, dy
end

local function GuardarPosicion(frame)
    if not frame then return end
    local s = frame:GetScale() or 1
    if s <= 0 then s = 1 end
    local dx, dy = GetCenterOffsetUI(frame)
    dx, dy = ApplyCenterOffset(frame, dx, dy, s)

    local mdb = GetModeDB()
    mdb.dx = dx
    mdb.dy = dy
    mdb.scale = s
    mdb.x = dx
    mdb.y = dy
    mdb.point = "CENTER"
end

local function ClampMapToScreen(frame)
    if not frame then return end
    local s = frame:GetScale() or 1
    local dx, dy = GetCenterOffsetUI(frame)
    ApplyCenterOffset(frame, dx, dy, s)
end

local function RestaurarPosicion(frame)
    if not frame then return end
    local mdb = GetModeDB()
    local maxS = GetMaxScale(M.miniMap)
    local s = tonumber(mdb.scale) or (M.miniMap and 0.90 or 0.72)
    s = Clamp(s, 0.35, maxS)
    mdb.scale = s
    frame:SetScale(s)

    local dx = tonumber(mdb.dx)
    local dy = tonumber(mdb.dy)
    if dx == nil or dy == nil then
        dx, dy = 0, 0
    end
    dx, dy = ApplyCenterOffset(frame, dx, dy, s)
    mdb.dx = dx
    mdb.dy = dy
end

local function CentrarMapa()
    local mdb = GetModeDB()
    local maxS = GetMaxScale(M.miniMap)
    mdb.dx = 0
    mdb.dy = 0
    mdb.x = 0
    mdb.y = 0
    mdb.point = "CENTER"
    mdb.scale = Clamp(M.miniMap and 0.90 or 0.72, 0.35, maxS)
    RestaurarPosicion(WorldMapFrame)
    if M.RefreshConfigUI then pcall(M.RefreshConfigUI) end
end

-- =========================================================================
--  PROTECCIÓN DE BLOBS EN COMBATE (WorldMapBlobFrame)
-- =========================================================================

local blobHideFunc = function() M.blobWasVisible = nil end
local blobShowFunc = function() M.blobWasVisible = true end
local blobScaleFunc = function(self, scale) M.blobNewScale = scale end
local blobRestoreFrame = CreateFrame("Frame")

local function RestoreBlobsOnUpdate()
    if WorldMapBlobFrame_CalculateHitTranslations then
        pcall(WorldMapBlobFrame_CalculateHitTranslations)
    end
    local sel = WorldMapQuestScrollChildFrame and WorldMapQuestScrollChildFrame.selected
    if sel and not sel.completed and WorldMapBlobFrame and WorldMapBlobFrame.DrawQuestBlob then
        pcall(WorldMapBlobFrame.DrawQuestBlob, WorldMapBlobFrame, sel.questId, true)
    end
    blobRestoreFrame:SetScript("OnUpdate", nil)
end

local function HideBlobs()
    if WORLDMAP_SETTINGS and WORLDMAP_SETTINGS.selectedQuest and WorldMapBlobFrame and WorldMapBlobFrame.DrawQuestBlob then
        pcall(WorldMapBlobFrame.DrawQuestBlob, WorldMapBlobFrame, WORLDMAP_SETTINGS.selectedQuest.questId, false)
    end
end

local function ShowBlobs()
    if InCombatLockdown and InCombatLockdown() then return end
    if WorldMapBlobFrame_CalculateHitTranslations then
        pcall(WorldMapBlobFrame_CalculateHitTranslations)
    end
    if WORLDMAP_SETTINGS and WORLDMAP_SETTINGS.selectedQuest and not WORLDMAP_SETTINGS.selectedQuest.completed then
        if WorldMapBlobFrame and WorldMapBlobFrame.DrawQuestBlob then
            pcall(WorldMapBlobFrame.DrawQuestBlob, WorldMapBlobFrame, WORLDMAP_SETTINGS.selectedQuest.questId, true)
        end
    end
end

local function OnCombatStart()
    if not M.activo or not WorldMapBlobFrame then return end
    M.blobWasVisible = WorldMapBlobFrame:IsShown()
    M.blobNewScale = nil
    WorldMapBlobFrame:SetParent(nil)
    WorldMapBlobFrame:ClearAllPoints()
    WorldMapBlobFrame:SetPoint("TOP", UIParent, "BOTTOM")
    WorldMapBlobFrame:Hide()
    WorldMapBlobFrame.Hide = blobHideFunc
    WorldMapBlobFrame.Show = blobShowFunc
    WorldMapBlobFrame.SetScale = blobScaleFunc
end

local function OnCombatEnd()
    if not WorldMapBlobFrame then return end
    if M.blobWasVisible ~= nil or WorldMapBlobFrame.Hide == blobHideFunc then
        WorldMapBlobFrame:SetParent(WorldMapFrame)
        WorldMapBlobFrame:ClearAllPoints()
        if WorldMapDetailFrame then
            WorldMapBlobFrame:SetPoint("TOPLEFT", WorldMapDetailFrame)
        end
        WorldMapBlobFrame.Hide = nil
        WorldMapBlobFrame.Show = nil
        WorldMapBlobFrame.SetScale = nil
        if M.blobWasVisible then
            WorldMapBlobFrame:Show()
            blobRestoreFrame:SetScript("OnUpdate", RestoreBlobsOnUpdate)
        end
        if M.blobNewScale then
            WorldMapBlobFrame:SetScale(M.blobNewScale)
            WorldMapBlobFrame.xRatio = nil
            M.blobNewScale = nil
        end
        local sel = WorldMapQuestScrollChildFrame and WorldMapQuestScrollChildFrame.selected
        if sel and WorldMapBlobFrame.DrawQuestBlob then
            pcall(WorldMapBlobFrame.DrawQuestBlob, WorldMapBlobFrame, sel.questId, false)
        end
    end
end

-- =========================================================================
--  FOGCLEAR (QUITAR NIEBLA DE GUERRA)
-- =========================================================================

local function GetFogColor()
    local db = EnsureDB()
    local idx = Clamp(tonumber(db.fogPreset) or 1, 1, #FOG_PRESETS)
    local p = FOG_PRESETS[idx]
    return p.r, p.g, p.b, p.a, p.nombre
end

local function FogRealHasOverlays()
    local mapFileName = GetMapInfo and GetMapInfo()
    local fog = CaprimedinaUIDB and CaprimedinaUIDB.mapaFogData
    if not mapFileName or not fog then return false end
    local overlayMap = fog[mapFileName]
    return overlayMap and next(overlayMap) ~= nil
end

local function FogActive()
    return M.activo and EnsureDB().fogEnabled ~= false
end

local function UpdateOverlayTextures(frame, frameName, scale, alphaMod)
    if not frame then return end
    if C and C._CapriMapInternalRead then return end
    local isBFM = (BattlefieldMinimap and frame == BattlefieldMinimap)
    local curZone = GetCurrentMapZone and GetCurrentMapZone() or 0
    -- En vista de continente / Azeroth / mundo no hay subzonas que revelar: limpiar residuos
    if not isBFM and curZone == 0 then
        local numOv = NUM_WORLDMAP_OVERLAYS or 0
        for i = 1, numOv do
            local tex = _G[str_format(frameName, i)]
            if tex then tex:Hide() end
        end
        return
    end
    local mapFileName = GetMapInfo and GetMapInfo()
    if not mapFileName then return end

    local fog = CaprimedinaUIDB and CaprimedinaUIDB.mapaFogData
    if not fog then return end
    if type(fog[mapFileName]) ~= "table" then
        fog[mapFileName] = {}
    end
    local overlayMap = fog[mapFileName]
    local pathPrefix = "Interface\\WorldMap\\" .. mapFileName .. "\\"
    local pathLen = str_len(pathPrefix) + 1

    local discovered = M.discoveredTmp
    for k in pairs(discovered) do discovered[k] = nil end

    local numOverlays = (M.origGetNumMapOverlays and M.origGetNumMapOverlays()) or 0
    for i = 1, numOverlays do
        local texName, texWidth, texHeight, offsetX, offsetY = GetMapOverlayInfo(i)
        if texName then
            texName = str_sub(texName, pathLen)
            local texID = texWidth + texHeight * 1024 + offsetX * 1048576 + offsetY * 1073741824
            if texID ~= 0 and texID ~= 131200 and texName ~= "" and str_lower(texName) ~= "pixelfix" then
                discovered[texName] = texID
                overlayMap[texName] = texID
            end
        end
    end

    local cr, cg, cb, ca = GetFogColor()
    local textureCount = 0
    local isBFM = (BattlefieldMinimap and frame == BattlefieldMinimap)
    local numOv = isBFM and (NUM_BATTLEFIELDMAP_OVERLAYS or 0) or (NUM_WORLDMAP_OVERLAYS or 0)

    for texName, texID in pairs(overlayMap) do
        local textureName = pathPrefix .. texName
        local textureWidth  = math_fmod(texID, 1024)
        local textureHeight = math_fmod(math_floor(texID / 1024), 1024)
        local offsetX       = math_fmod(math_floor(texID / 1048576), 1024)
        local offsetY       = math_floor(texID / 1073741824)

        local numWide = math_ceil(textureWidth / 256)
        local numTall = math_ceil(textureHeight / 256)
        local needed = textureCount + (numWide * numTall)
        if needed > numOv then
            for j = numOv + 1, needed do
                frame:CreateTexture(str_format(frameName, j), "ARTWORK")
            end
            numOv = needed
            if isBFM then
                NUM_BATTLEFIELDMAP_OVERLAYS = needed
            else
                NUM_WORLDMAP_OVERLAYS = needed
            end
        end

        for j = 1, numTall do
            local pxH, fileH
            if j < numTall then
                pxH, fileH = 256, 256
            else
                pxH = math_fmod(textureHeight, 256)
                if pxH == 0 then pxH = 256 end
                fileH = 16
                while fileH < pxH do fileH = fileH * 2 end
            end
            for k = 1, numWide do
                textureCount = textureCount + 1
                local tex = _G[str_format(frameName, textureCount)]
                local pxW, fileW
                if k < numWide then
                    pxW, fileW = 256, 256
                else
                    pxW = math_fmod(textureWidth, 256)
                    if pxW == 0 then pxW = 256 end
                    fileW = 16
                    while fileW < pxW do fileW = fileW * 2 end
                end
                if tex then
                    tex:SetWidth(pxW * scale)
                    tex:SetHeight(pxH * scale)
                    tex:SetTexCoord(0, pxW / fileW, 0, pxH / fileH)
                    tex:ClearAllPoints()
                    tex:SetPoint("TOPLEFT", frame, "TOPLEFT", (offsetX + (256 * (k - 1))) * scale, -(offsetY + (256 * (j - 1))) * scale)
                    tex:SetTexture(str_format(textureName .. "%d", ((j - 1) * numWide) + k))

                    if discovered[texName] then
                        tex:SetVertexColor(1, 1, 1)
                        tex:SetAlpha(1 - (alphaMod or 0))
                        tex:SetDrawLayer("ARTWORK")
                    else
                        tex:SetVertexColor(cr, cg, cb)
                        tex:SetAlpha(ca * (1 - (alphaMod or 0)))
                        tex:SetDrawLayer("BORDER")
                    end
                    tex:Show()
                end
            end
        end
    end

    for i = textureCount + 1, numOv do
        local tex = _G[str_format(frameName, i)]
        if tex then tex:Hide() end
    end
    for k in pairs(discovered) do discovered[k] = nil end
end

local function UpdateWorldMapOverlays()
    if not WorldMapFrame or not WorldMapFrame:IsShown() or not WorldMapDetailFrame then return end
    UpdateOverlayTextures(WorldMapDetailFrame, "WorldMapOverlay%d", 1, 0)
end

local function UpdateBattlefieldMinimapOverlays()
    if not BattlefieldMinimap or not BattlefieldMinimap:IsShown() or not BattlefieldMinimap1 then return end
    local w = BattlefieldMinimap1:GetWidth() or 256
    local opacity = (BattlefieldMinimapOptions and BattlefieldMinimapOptions.opacity) or 0
    UpdateOverlayTextures(BattlefieldMinimap, "BattlefieldMinimapOverlay%d", w / 256, opacity)
end

local function ResetFogOverlays()
    for i = 1, (NUM_WORLDMAP_OVERLAYS or 0) do
        local tex = _G["WorldMapOverlay" .. i]
        if tex then
            tex:SetVertexColor(1, 1, 1)
            tex:SetAlpha(1)
            tex:SetDrawLayer("ARTWORK")
        end
    end
    if BattlefieldMinimap then
        local op = (BattlefieldMinimapOptions and BattlefieldMinimapOptions.opacity) or 0
        for i = 1, (NUM_BATTLEFIELDMAP_OVERLAYS or 0) do
            local tex = _G["BattlefieldMinimapOverlay" .. i]
            if tex then
                tex:SetVertexColor(1, 1, 1)
                tex:SetAlpha(1 - op)
            end
        end
    end
end

local function UpdateDetailTiles()
    if not M.activo then return end
    local mdb = GetModeDB()
    local hideBorder = M.miniMap and mdb.hideBorder
    local hasOv = FogActive() and FogRealHasOverlays() or ((M.origGetNumMapOverlays and M.origGetNumMapOverlays() or 0) > 0)
    local hide = hideBorder and (GetCurrentMapZone() > 0) and hasOv
    for i = 1, (NUM_WORLDMAP_DETAIL_TILES or 12) do
        local tile = _G["WorldMapDetailTile" .. i]
        if tile then
            if hide then tile:Hide() else tile:Show() end
        end
    end
end

-- =========================================================================
--  GROUPICONS (ICONOS DE GRUPO Y BANDA)
-- =========================================================================

local function GroupIconsActive()
    return M.activo and EnsureDB().groupIconsEnabled ~= false
end

local function UpdateUnitIcon(tex, unit)
    if not (tex and unit) then return end
    local _, fileName = UnitClass(unit)
    if not fileName then return end

    if str_find(unit, "raid", 1, true) then
        local idx = tonumber(str_sub(unit, 5))
        if idx then
            local _, _, subgroup = GetRaidRosterInfo(idx)
            if not subgroup then return end
            tex:SetTexture(ICON_PATH .. "group" .. subgroup)
        end
    else
        tex:SetTexture(ICON_PATH .. "normal")
    end

    local colors = _G.CUSTOM_CLASS_COLORS or RAID_CLASS_COLORS
    local t = colors and colors[fileName]
    if (GetTime() % 1 < 0.5) then
        if UnitAffectingCombat(unit) then
            tex:SetVertexColor(0.95, 0.12, 0.12)
        elseif UnitIsDeadOrGhost(unit) then
            tex:SetVertexColor(0.28, 0.28, 0.28)
        elseif PlayerIsPVPInactive and PlayerIsPVPInactive(unit) then
            tex:SetVertexColor(0.62, 0.28, 0.92)
        elseif t then
            tex:SetVertexColor(t.r, t.g, t.b)
        end
    elseif t then
        tex:SetVertexColor(t.r, t.g, t.b)
    else
        tex:SetVertexColor(0.85, 0.85, 0.85)
    end
end

local function UnitIconOnUpdate(self, elapsed)
    self._capriElapsed = (self._capriElapsed or 0) - (elapsed or 0)
    if self._capriElapsed <= 0 then
        self._capriElapsed = 0.75
        UpdateUnitIcon(self.icon, self.unit)
    end
end

local function SetUnitFrameIconState(name, active, isParty)
    local frame = _G[name]
    if not (frame and frame.icon) then return end
    if active then
        frame._capriElapsed = 0.45
        frame:SetScript("OnUpdate", UnitIconOnUpdate)
        frame:SetScript("OnEvent", nil)
        if isParty then
            frame.icon:SetTexture(ICON_PATH .. "normal")
        end
        if frame.GetWidth and (frame:GetWidth() or 0) < 18 then
            if not frame._capriOrigSz then frame._capriOrigSz = frame:GetWidth() end
            frame:SetSize(20, 20)
        end
    else
        frame._capriElapsed = nil
        frame:SetScript("OnUpdate", nil)
        if WorldMapUnit_OnEvent then
            frame:SetScript("OnEvent", WorldMapUnit_OnEvent)
        end
        frame.icon:SetVertexColor(1, 1, 1)
        frame.icon:SetTexture("Interface\\WorldMap\\WorldMapPartyIcon")
        if frame._capriOrigSz then
            frame:SetSize(frame._capriOrigSz, frame._capriOrigSz)
        end
    end
end

local function ApplyGroupIcons()
    local active = GroupIconsActive()
    for i = 1, 4 do
        SetUnitFrameIconState("WorldMapParty" .. i, active, true)
    end
    for i = 1, 40 do
        SetUnitFrameIconState("WorldMapRaid" .. i, active, false)
    end
    if BattlefieldMinimap then
        for i = 1, 4 do
            SetUnitFrameIconState("BattlefieldMinimapParty" .. i, active, true)
        end
        for i = 1, 40 do
            SetUnitFrameIconState("BattlefieldMinimapRaid" .. i, active, false)
        end
    end
end

-- =========================================================================
--  BATTLEMAP (MAPA DE CAMPO DE BATALLA CON BORDE CAPRIMEDINA)
-- =========================================================================

local function UpdateBattleMapTextures()
    if not BattlefieldMinimap then return end
    local db = EnsureDB()
    local bfmActive = M.activo and db.battleMapEnabled ~= false
    local hasOv = FogActive() and FogRealHasOverlays() or ((M.origGetNumMapOverlays and M.origGetNumMapOverlays() or 0) > 0)
    local hideTiles = bfmActive and db.battleMapHideTextures and hasOv

    for i = 1, 12 do
        local tile = _G["BattlefieldMinimap" .. i]
        if tile then
            if hideTiles then tile:Hide() else tile:Show() end
        end
    end
end

local function SetupBattleMap()
    if not BattlefieldMinimap then return end
    local db = EnsureDB()
    if M.activo and db.battleMapEnabled ~= false then
        if BattlefieldMinimapCorner then BattlefieldMinimapCorner:Hide() end
        if BattlefieldMinimapBackground then BattlefieldMinimapBackground:Hide() end
        if BattlefieldMinimapCloseButton then BattlefieldMinimapCloseButton:Hide() end
        if BattlefieldMinimapTab then BattlefieldMinimapTab:Hide() end

        if not M.battleBorder then
            local b = CreateFrame("Frame", "CapriBattleMapBorder", BattlefieldMinimap)
            b:SetPoint("TOPLEFT", BattlefieldMinimap, "TOPLEFT", -4, 4)
            b:SetPoint("BOTTOMRIGHT", BattlefieldMinimap, "BOTTOMRIGHT", 4, -4)
            b:SetFrameLevel(math_max(0, BattlefieldMinimap:GetFrameLevel() - 1))
            b:SetBackdrop({ bgFile = "Interface\\ChatFrame\\ChatFrameBackground" })
            b:SetBackdropColor(0.03, 0.02, 0.015, 0.72)
            if C and C.BordeFino then
                C.BordeFino(b, 0.86, 0.70, 0.32, 0.96)
            end
            M.battleBorder = b
        end
        M.battleBorder:Show()
    else
        if BattlefieldMinimapCorner then BattlefieldMinimapCorner:Show() end
        if BattlefieldMinimapBackground then BattlefieldMinimapBackground:Show() end
        if BattlefieldMinimapCloseButton then BattlefieldMinimapCloseButton:Show() end
        if BattlefieldMinimapTab then BattlefieldMinimapTab:Show() end
        if M.battleBorder then M.battleBorder:Hide() end
    end

    UpdateBattleMapTextures()
    ApplyGroupIcons()
    if FogActive() and BattlefieldMinimap:IsShown() then
        UpdateBattlefieldMinimapOverlays()
    end
end

-- =========================================================================
--  INSTANCEMAPS (DROPDOWNS + CATALOGO)
-- =========================================================================

local function GetCurrentInstanceList()
    if not M.mapCont or not Datos.INSTANCIAS then return nil end
    return Datos.INSTANCIAS[M.mapCont]
end

local function InstanceContClick(btn)
    if not btn then return end
    UIDropDownMenu_SetSelectedID(WorldMapContinentDropDown, btn:GetID())
    M.mapCont = btn.arg1
    M.mapContId = btn:GetID()
    M.mapZone = nil
    M.zoomOverride = true
    SetMapZoom(-1)
    M.zoomOverride = false
end

local function InstanceZoneClick(btn)
    if not btn then return end
    UIDropDownMenu_SetSelectedID(WorldMapZoneDropDown, btn:GetID())
    M.mapZone = btn:GetID()
    local list = GetCurrentInstanceList()
    local entry = list and list[M.mapZone]
    if entry and entry.id and SetMapByID then
        SetMapByID(entry.id)
    end
end

local function InjectInstanceContinents()
    if not (M.activo and EnsureDB().instanceMapsEnabled ~= false and Datos.CATEGORIAS) then return end
    for _, cat in ipairs(Datos.CATEGORIAS) do
        if cat.key ~= "continentes" then
            local info = UIDropDownMenu_CreateInfo()
            info.text = cat.label
            info.func = InstanceContClick
            info.checked = (M.mapCont == cat.key)
            info.arg1 = cat.key
            UIDropDownMenu_AddButton(info)
        end
    end
end

-- =========================================================================
--  OCULTAR BORDES ORIGINALES DE BLIZZARD (reversibles)
-- =========================================================================

local function HideBlizzElement(obj)
    if not obj then return end
    if not M.origBorderState[obj] then
        M.origBorderState[obj] = {
            alpha = (obj.GetAlpha and obj:GetAlpha()) or 1,
            shown = (obj.IsShown and obj:IsShown()) or false,
        }
    end
    if obj.SetAlpha then obj:SetAlpha(0) end
    if obj.Hide then obj:Hide() end
end

local function RestoreBlizzElements()
    for obj, st in pairs(M.origBorderState) do
        if obj then
            if obj.SetAlpha then obj:SetAlpha(st.alpha or 1) end
            if st.shown and obj.Show then obj:Show() end
        end
    end
end

local function HideBlizzardMapBorders()
    local names = {
        "BlackoutWorld",
        "WorldMapTitleButton",
        "WorldMapFrameTitle",
        "WorldMapFrameHeader",
        "WorldMapFrameMiniBorderLeft",
        "WorldMapFrameMiniBorderRight",
        "WorldMapFrameCloseButton",
        "WorldMapFrameSizeDownButton",
        "WorldMapFrameSizeUpButton",
        "WorldMapQuestShowObjectives",
    }
    for _, n in ipairs(names) do
        HideBlizzElement(_G[n])
    end

    for i = 1, 20 do
        local tex = _G["WorldMapFrameTexture" .. i]
        if tex then HideBlizzElement(tex) end
    end

    -- Captura también regiones anónimas del borde en WorldMapFrame y WorldMapPositioningGuide
    local containers = { WorldMapFrame, WorldMapPositioningGuide }
    for _, parent in ipairs(containers) do
        if parent and parent.GetRegions then
            local num = select("#", parent:GetRegions())
            for i = 1, num do
                local reg = select(i, parent:GetRegions())
                if reg and reg.GetObjectType and reg:GetObjectType() == "Texture" then
                    local t = reg.GetTexture and reg:GetTexture()
                    if type(t) == "string" then
                        local tl = str_lower(t)
                        if str_find(tl, "ui-worldmap-", 1, true)
                            or str_find(tl, "worldmaptitle", 1, true)
                            or str_find(tl, "ui-dialogbox", 1, true) then
                            HideBlizzElement(reg)
                        end
                    end
                end
            end
        end
    end
end

-- =========================================================================
--  ACTUALIZAR TÍTULO, COORDENADAS Y CONTROLES
-- =========================================================================

local function GetMapDisplayTitle()
    local zone = GetRealZoneText and GetRealZoneText() or ""
    if M.mapCont and M.mapZone then
        local list = GetCurrentInstanceList()
        if list and list[M.mapZone] then
            return list[M.mapZone].nombre
        end
    end
    local mapZone = GetCurrentMapZone and GetCurrentMapZone() or 0
    local mapCont = GetCurrentMapContinent and GetCurrentMapContinent() or 0
    if mapCont == -1 then
        return "Mapa del Mundo"
    elseif mapCont == 0 then
        return "Azeroth"
    elseif mapCont > 0 and mapZone == 0 then
        local contNames = { "Kalimdor", "Reinos del Este", "Terrallende", "Rasganorte" }
        return contNames[mapCont] or "Mapa del Mundo"
    end
    local info = GetMapInfo and GetMapInfo()
    if WorldMapFrameAreaLabel and WorldMapFrameAreaLabel:GetText() and WorldMapFrameAreaLabel:GetText() ~= "" then
        return WorldMapFrameAreaLabel:GetText()
    end
    if mapZone > 0 then
        local names = { GetMapZones(mapCont) }
        if names[mapZone] and names[mapZone] ~= "" then
            return names[mapZone]
        end
    end
    if zone ~= "" then return zone end
    if info and info ~= "" then return info end
    return "Mapa del Mundo"
end

local function RefreshHeaderTitle()
    if not M.titleFS then return end
    M.titleFS:SetText(GetMapDisplayTitle())
end

local function MouseXY()
    if not WorldMapDetailFrame then return nil end
    local left, top = WorldMapDetailFrame:GetLeft(), WorldMapDetailFrame:GetTop()
    local width, height = WorldMapDetailFrame:GetWidth(), WorldMapDetailFrame:GetHeight()
    local scale = WorldMapDetailFrame:GetEffectiveScale() or 1
    if not (left and top and width and height and width > 0 and height > 0 and scale > 0) then
        return nil
    end
    local x, y = GetCursorPosition()
    local cx = (x / scale - left) / width
    local cy = (top - y / scale) / height
    if cx < 0 or cx > 1 or cy < 0 or cy > 1 then return nil end
    return cx, cy
end

local function UpdateCoords(elapsed)
    if not M.activo or not WorldMapFrame or not WorldMapFrame:IsShown() then return end
    local db = EnsureDB()
    if not (M.coordsPlayerFS and M.coordsCursorFS) then return end

    if db.coordsEnabled == false then
        M.coordsPlayerFS:SetText("")
        M.coordsCursorFS:SetText("")
        return
    end

    M.coordsTimer = (M.coordsTimer or 0) + (elapsed or 0)
    if M.coordsTimer < 0.12 then return end
    M.coordsTimer = 0
    M.titleTimer = (M.titleTimer or 0) + 0.12
    if M.titleTimer >= 0.40 then
        M.titleTimer = 0
        RefreshHeaderTitle()
    end

    local acc = Clamp(tonumber(db.coordsAccuracy) or 1, 0, 2)
    local fmt = "%s: %." .. acc .. "f, %." .. acc .. "f"

    local px, py = GetPlayerMapPosition("player")
    if px and py and (px > 0 or py > 0) then
        M.coordsPlayerFS:SetText(str_format(fmt, "Jugador", px * 100, py * 100))
    else
        M.coordsPlayerFS:SetText("Jugador: --, --")
    end

    local cx, cy = MouseXY()
    if cx and cy then
        M.coordsCursorFS:SetText(str_format(fmt, "Cursor", cx * 100, cy * 100))
    else
        M.coordsCursorFS:SetText("Cursor: --, --")
    end

    -- Mantiene sincronizado el título al cambiar de mapa
    -- (actualizado arriba con throttle de 0.25s para ahorrar CPU en Android)
end

-- =========================================================================
--  MODO GRANDE / MINI Y MARCO CAPRIMEDINAUI
-- =========================================================================

local function UpdateQuestPOIMaxBounds()
    if not WorldMapDetailFrame or not WORLDMAP_SETTINGS then return end
    local s = WORLDMAP_SETTINGS.size or 1
    WORLDMAP_POI_MAX_Y = WorldMapDetailFrame:GetHeight() * -s + 12
    WORLDMAP_POI_MAX_X = WorldMapDetailFrame:GetWidth() * s + 12
end

local function RefreshQuestObjectivesButton()
    if not M.btnQuestObj then return end
    local q = EnsureDB().questObjectives
    if q == nil then q = 2 end
    local lbl = QUEST_OBJ_LABELS[q] or "Zonas y Panel"
    M.btnQuestObj:SetText("Misiones: " .. lbl)
    if q == 0 then
        SetBotonActivo(M.btnQuestObj, false, "Misiones: Ocultas")
    else
        SetBotonActivo(M.btnQuestObj, true, "Misiones: " .. lbl)
    end
end

local function RefreshLockButton()
    if not M.btnLock then return end
    local locked = EnsureDB().locked == true
    if locked then
        M.btnLock:SetText("Fijado")
        if M.btnLock.text then M.btnLock.text:SetTextColor(unpack(AMBAR)) end
        if M.btnLock._capriBordeBoton and C.ColorearBorde then
            C.ColorearBorde(M.btnLock._capriBordeBoton, 0.95, 0.72, 0.28, 0.96)
        end
    else
        M.btnLock:SetText("Mover")
        if M.btnLock.text then M.btnLock.text:SetTextColor(unpack(TEXTO)) end
        if M.btnLock._capriBordeBoton and C.ColorearBorde then
            C.ColorearBorde(M.btnLock._capriBordeBoton, 0.70, 0.54, 0.26, 0.92)
        end
    end
end

local function ApplyShellLayout()
    if not (M.shell and M.header and M.footer and WorldMapFrame) then return end

    local padX, topH, botH
    if M.miniMap then
        padX, topH, botH = 10, 46, 44
        M.header:SetHeight(topH)
        M.footer:SetHeight(botH)
        M.shell:ClearAllPoints()
        M.shell:SetPoint("TOPLEFT", WorldMapFrame, "TOPLEFT", -padX, topH + 2)
        M.shell:SetPoint("BOTTOMRIGHT", WorldMapFrame, "BOTTOMRIGHT", padX, -(botH + 2))
        WorldMapFrame:SetClampRectInsets(0, 0, 0, 0)
        WorldMapFrame:SetClampedToScreen(false)

        if M.btnToggleSize then M.btnToggleSize:SetText("Grande") end
        if M.btnMyZone then M.btnMyZone:Hide() end
        if M.btnZoomOut then M.btnZoomOut:Hide() end
        if M.btnQuestObj then M.btnQuestObj:Hide() end
        if M.btnPicker then M.btnPicker:SetSize(72, 34) end
        if M.btnConfig then M.btnConfig:SetSize(74, 34) end
        if M.btnToggleSize then M.btnToggleSize:SetSize(78, 34) end
        if M.btnClose then M.btnClose:SetSize(42, 34) end
        if M.btnScaleMinus then M.btnScaleMinus:SetSize(38, 30) end
        if M.btnScalePlus then M.btnScalePlus:SetSize(38, 30) end
        if M.btnLock then M.btnLock:SetSize(72, 30) end
        if M.coordsPlayerFS then SetFont(M.coordsPlayerFS, 12, true) end
        if M.coordsCursorFS then SetFont(M.coordsCursorFS, 12, true) end
        if M.titleFS then
            SetFont(M.titleFS, 15, true)
            M.titleFS:ClearAllPoints()
            if M.icoBox then M.titleFS:SetPoint("LEFT", M.icoBox, "RIGHT", 8, 0) end
            if M.btnPicker then M.titleFS:SetPoint("RIGHT", M.btnPicker, "LEFT", -8, 0) end
        end
        if M.coordsBox then
            M.coordsBox:ClearAllPoints()
            M.coordsBox:SetPoint("LEFT", M.footer, "LEFT", 10, 0)
            M.coordsBox:SetSize(288, 30)
        end
        if M.btnScaleMinus then
            M.btnScaleMinus:ClearAllPoints()
            M.btnScaleMinus:SetPoint("RIGHT", M.btnScalePlus, "LEFT", -6, 0)
        end
        if M.btnScalePlus then
            M.btnScalePlus:ClearAllPoints()
            M.btnScalePlus:SetPoint("RIGHT", M.footer, "RIGHT", -46, 0)
        end
        if M.btnLock then
            M.btnLock:ClearAllPoints()
            M.btnLock:SetPoint("RIGHT", M.btnScaleMinus, "LEFT", -6, 0)
        end
    else
        padX, topH, botH = 12, 54, 52
        M.header:SetHeight(topH)
        M.footer:SetHeight(botH)
        M.shell:ClearAllPoints()
        M.shell:SetPoint("TOPLEFT", WorldMapFrame, "TOPLEFT", -padX, topH + 4)
        M.shell:SetPoint("BOTTOMRIGHT", WorldMapFrame, "BOTTOMRIGHT", padX, -(botH + 4))
        WorldMapFrame:SetClampRectInsets(0, 0, 0, 0)
        WorldMapFrame:SetClampedToScreen(false)

        if M.btnToggleSize then M.btnToggleSize:SetText("Mini") end
        if M.btnMyZone then M.btnMyZone:Show() end
        if M.btnZoomOut then M.btnZoomOut:Show() end
        if M.btnQuestObj then M.btnQuestObj:Show() end
        if M.btnPicker then M.btnPicker:SetSize(96, 38) end
        if M.btnConfig then M.btnConfig:SetSize(96, 38) end
        if M.btnToggleSize then M.btnToggleSize:SetSize(82, 38) end
        if M.btnClose then M.btnClose:SetSize(48, 38) end
        if M.btnScaleMinus then M.btnScaleMinus:SetSize(44, 34) end
        if M.btnScalePlus then M.btnScalePlus:SetSize(44, 34) end
        if M.btnLock then M.btnLock:SetSize(90, 34) end
        if M.coordsPlayerFS then SetFont(M.coordsPlayerFS, 14, true) end
        if M.coordsCursorFS then SetFont(M.coordsCursorFS, 14, true) end
        if M.titleFS then
            SetFont(M.titleFS, 20, true)
            M.titleFS:ClearAllPoints()
            if M.icoBox then M.titleFS:SetPoint("LEFT", M.icoBox, "RIGHT", 10, 0) end
            if M.btnZoomOut then M.titleFS:SetPoint("RIGHT", M.btnZoomOut, "LEFT", -10, 0) end
        end
        if M.coordsBox then
            M.coordsBox:ClearAllPoints()
            M.coordsBox:SetPoint("LEFT", M.footer, "LEFT", 14, 0)
            M.coordsBox:SetSize(376, 34)
        end
        if M.btnScalePlus then
            M.btnScalePlus:ClearAllPoints()
            M.btnScalePlus:SetPoint("RIGHT", M.footer, "RIGHT", -52, 0)
        end
        if M.btnScaleMinus then
            M.btnScaleMinus:ClearAllPoints()
            M.btnScaleMinus:SetPoint("RIGHT", M.btnScalePlus, "LEFT", -8, 0)
        end
        if M.btnLock then
            M.btnLock:ClearAllPoints()
            M.btnLock:SetPoint("RIGHT", M.btnScaleMinus, "LEFT", -10, 0)
        end
        if M.btnQuestObj then
            M.btnQuestObj:ClearAllPoints()
            M.btnQuestObj:SetPoint("RIGHT", M.btnLock, "LEFT", -10, 0)
        end
    end

    local fw = (WorldMapFrame:GetWidth() or 1024) + (padX * 2)
    local fh = (WorldMapFrame:GetHeight() or 768) + topH + botH + 8
    AjustarBorde9(M.shell, fw, fh, 32)
    AjustarBorde9(M.header, fw - 4, topH, 16)

    -- Alinea la cabecera y el pie encima del borde
    M.header:ClearAllPoints()
    M.header:SetPoint("TOPLEFT", M.shell, "TOPLEFT", 2, -2)
    M.header:SetPoint("TOPRIGHT", M.shell, "TOPRIGHT", -2, -2)

    M.footer:ClearAllPoints()
    M.footer:SetPoint("BOTTOMLEFT", M.shell, "BOTTOMLEFT", 6, 4)
    M.footer:SetPoint("BOTTOMRIGHT", M.shell, "BOTTOMRIGHT", -6, 4)

    -- Coloca el agarre tactil de tamaño en la esquina inferior derecha
    if M.resizeGrip then
        M.resizeGrip:ClearAllPoints()
        M.resizeGrip:SetPoint("BOTTOMRIGHT", M.shell, "BOTTOMRIGHT", -2, 2)
    end

    RefreshQuestObjectivesButton()
    RefreshLockButton()
    RefreshHeaderTitle()
    HideBlizzardMapBorders()
end

local function ApplySizeUp()
    if not WorldMapFrame then return end
    M.miniMap = false
    WORLDMAP_SETTINGS.size = WORLDMAP_QUESTLIST_SIZE

    WorldMapFrame:SetWidth(1024)
    WorldMapFrame:SetHeight(768)

    WorldMapPositioningGuide:ClearAllPoints()
    WorldMapPositioningGuide:SetPoint("CENTER")
    WorldMapDetailFrame:SetScale(WORLDMAP_QUESTLIST_SIZE)
    WorldMapDetailFrame:ClearAllPoints()
    WorldMapDetailFrame:SetPoint("TOPLEFT", WorldMapPositioningGuide, "TOP", -726, -99)
    WorldMapButton:SetScale(WORLDMAP_QUESTLIST_SIZE)
    WorldMapFrameAreaFrame:SetScale(WORLDMAP_QUESTLIST_SIZE)
    if not (InCombatLockdown and InCombatLockdown()) and WorldMapBlobFrame then
        WorldMapBlobFrame:SetScale(WORLDMAP_QUESTLIST_SIZE)
        WorldMapBlobFrame.xRatio = nil
    end

    if WorldMapZoneMinimapDropDown then WorldMapZoneMinimapDropDown:Show() end
    if WorldMapZoomOutButton then WorldMapZoomOutButton:Show() end
    if WorldMapZoneDropDown then WorldMapZoneDropDown:Show() end
    if WorldMapContinentDropDown then WorldMapContinentDropDown:Show() end
    if WorldMapQuestScrollFrame then WorldMapQuestScrollFrame:Show() end
    if WorldMapQuestDetailScrollFrame then WorldMapQuestDetailScrollFrame:Show() end
    if WorldMapQuestRewardScrollFrame then WorldMapQuestRewardScrollFrame:Show() end
    if WorldMapLevelDropDown then
        WorldMapLevelDropDown:SetPoint("TOPRIGHT", WorldMapPositioningGuide, "TOPRIGHT", -50, -35)
        if WorldMapLevelDropDown.header then WorldMapLevelDropDown.header:Show() end
    end
    if WorldMapTrackQuest then
        WorldMapTrackQuest:SetPoint("BOTTOMLEFT", WorldMapPositioningGuide, "BOTTOMLEFT", 16, 4)
    end

    UpdateQuestPOIMaxBounds()
    if M.DisplayQuestsHook then M.DisplayQuestsHook() end
    ApplyShellLayout()
end

local function ApplySizeDown()
    if not WorldMapFrame then return end
    M.miniMap = true
    local s = WORLDMAP_WINDOWED_SIZE or 0.573
    WORLDMAP_SETTINGS.size = s

    local mapW = math_floor(1002 * s + 0.5)
    local mapH = math_floor(668 * s + 0.5)
    WorldMapFrame:SetWidth(mapW + 20)
    WorldMapFrame:SetHeight(mapH + 20)

    WorldMapPositioningGuide:ClearAllPoints()
    WorldMapPositioningGuide:SetAllPoints()
    WorldMapDetailFrame:SetScale(s)
    WorldMapDetailFrame:ClearAllPoints()
    WorldMapDetailFrame:SetPoint("TOPLEFT", WorldMapFrame, "TOPLEFT", 10 / s, -10 / s)
    WorldMapButton:SetScale(s)
    WorldMapFrameAreaFrame:SetScale(s)
    if not (InCombatLockdown and InCombatLockdown()) and WorldMapBlobFrame then
        WorldMapBlobFrame:SetScale(s)
        WorldMapBlobFrame.xRatio = nil
    end

    if WorldMapZoneMinimapDropDown then WorldMapZoneMinimapDropDown:Hide() end
    if WorldMapZoomOutButton then WorldMapZoomOutButton:Hide() end
    if WorldMapZoneDropDown then WorldMapZoneDropDown:Hide() end
    if WorldMapContinentDropDown then WorldMapContinentDropDown:Hide() end
    if WorldMapLevelDropDown then
        WorldMapLevelDropDown:Hide()
        if WorldMapLevelDropDown.header then WorldMapLevelDropDown.header:Hide() end
    end
    if WorldMapLevelUpButton then WorldMapLevelUpButton:Hide() end
    if WorldMapLevelDownButton then WorldMapLevelDownButton:Hide() end
    if WorldMapQuestScrollFrame then WorldMapQuestScrollFrame:Hide() end
    if WorldMapQuestDetailScrollFrame then WorldMapQuestDetailScrollFrame:Hide() end
    if WorldMapQuestRewardScrollFrame then WorldMapQuestRewardScrollFrame:Hide() end
    if WorldMapTrackQuest then
        WorldMapTrackQuest:SetPoint("BOTTOMLEFT", WorldMapDetailFrame, "BOTTOMLEFT", 4, 4)
    end

    UpdateQuestPOIMaxBounds()
    ApplyShellLayout()
end

local function ApplyAlpha()
    if not WorldMapFrame then return end
    local mdb = GetModeDB()
    local a = Clamp(tonumber(mdb.alpha) or 1.0, 0.20, 1.0)
    mdb.alpha = a
    WorldMapFrame:SetAlpha(a)
end

local function ApplyArrow()
    local db = EnsureDB()
    local s = Clamp(tonumber(db.arrowScale) or 1.15, 0.50, 2.0)
    db.arrowScale = s
    if PlayerArrowFrame and PlayerArrowFrame.SetModelScale then
        pcall(PlayerArrowFrame.SetModelScale, PlayerArrowFrame, s)
    end
    if PlayerArrowEffectFrame and PlayerArrowEffectFrame.SetModelScale then
        pcall(PlayerArrowEffectFrame.SetModelScale, PlayerArrowEffectFrame, s)
    end
end

local function ApplyStrata()
    if not WorldMapFrame then return end
    WorldMapFrame:SetFrameStrata(EnsureDB().strata or "HIGH")
end

local function ApplyMouseInteractivity()
    if not WorldMapFrame then return end
    local mdb = GetModeDB()
    local dis = mdb.disableMouse == true
    if WorldMapButton then WorldMapButton:EnableMouse(not dis) end
    WorldMapFrame:EnableMouse(not dis)
end

local function UpdateBorderVisibility()
    if not M.shell then return end
    local mdb = GetModeDB()
    local hide = M.miniMap and mdb.hideBorder == true
    if hide then
        M.bordersVisible = false
        M.elementsHidden = true
        if M.shell then M.shell:Hide() end
        if M.header then M.header:Hide() end
        if M.footer then M.footer:Hide() end
        if M.resizeGrip then M.resizeGrip:Hide() end
        UpdateDetailTiles()
    else
        M.bordersVisible = true
        M.elementsHidden = false
        if M.shell then M.shell:Show() end
        if M.header then M.header:Show() end
        if M.footer then M.footer:Show() end
        if M.resizeGrip then M.resizeGrip:Show() end
        UpdateDetailTiles()
    end
end

local function UpdateHoverElements()
    if not M.activo or not WorldMapFrame or not WorldMapFrame:IsShown() then return end
    local mdb = GetModeDB()
    if not (M.miniMap and mdb.hideBorder) then return end

    local over = WorldMapFrame:IsMouseOver() or (M.shell and M.shell:IsMouseOver())
    if over and M.elementsHidden then
        M.elementsHidden = false
        if M.header then M.header:Show() end
        if M.footer then M.footer:Show() end
        if M.resizeGrip then M.resizeGrip:Show() end
    elseif not over and not M.elementsHidden then
        M.elementsHidden = true
        if M.header then M.header:Hide() end
        if M.footer then M.footer:Hide() end
        if M.resizeGrip then M.resizeGrip:Hide() end
    end
end

local function AdjustScale(delta)
    local mdb = GetModeDB()
    local maxS = GetMaxScale(M.miniMap)
    local cur = Clamp(tonumber(mdb.scale) or (M.miniMap and 0.90 or 0.72), 0.35, maxS)
    local nxt = Clamp(cur + delta, 0.35, maxS)
    mdb.scale = math_floor(nxt * 100 + 0.5) / 100
    HideBlobs()
    RestaurarPosicion(WorldMapFrame)
    ShowBlobs()
    if M.RefreshConfigUI then pcall(M.RefreshConfigUI) end
end

local function RefreshQuestObjectivesDisplay()
    local db = EnsureDB()
    if WorldMapQuestShowObjectives then
        WorldMapQuestShowObjectives:SetChecked((db.questObjectives or 2) ~= 0)
        local script = WorldMapQuestShowObjectives:GetScript("OnClick")
        if script then pcall(script, WorldMapQuestShowObjectives) end
    end
    RefreshQuestObjectivesButton()
end

local function ToggleMapSize()
    local db = EnsureDB()
    local wasShown = WorldMapFrame and WorldMapFrame:IsShown()
    if wasShown then HideUIPanel(WorldMapFrame) end

    db.miniMap = not db.miniMap
    M.miniMap = db.miniMap

    if M.miniMap then
        ApplySizeDown()
    else
        ApplySizeUp()
    end
    ApplyAlpha()
    RestaurarPosicion(WorldMapFrame)
    UpdateBorderVisibility()
    ApplyMouseInteractivity()

    if wasShown then ShowUIPanel(WorldMapFrame) end
    if WorldMapFrame_UpdateQuests then pcall(WorldMapFrame_UpdateQuests) end
    if M.RefreshConfigUI then M.RefreshConfigUI() end
end

local function DisplayQuestPOI(questFrame)
    if not M.activo or not questFrame or not questFrame.poiIcon or not WorldMapDetailFrame then return end
    local _, posX, posY = QuestPOIGetIconInfo(questFrame.questId)
    if posX and posY then
        local db = EnsureDB()
        local poiScale = Clamp(tonumber(db.poiScale) or 0.95, 0.35, 2.0)
        local s = (WORLDMAP_SETTINGS and WORLDMAP_SETTINGS.size) or 1
        posX = posX * WorldMapDetailFrame:GetWidth() * s
        posY = -posY * WorldMapDetailFrame:GetHeight() * s

        local minX, minY = 12, -12
        local maxY = WorldMapDetailFrame:GetHeight() * -s + 12
        local maxX = WorldMapDetailFrame:GetWidth() * s + 12

        if posY > minY then posY = minY elseif posY < maxY then posY = maxY end
        if posX < minX then posX = minX elseif posX > maxX then posX = maxX end

        questFrame.poiIcon:ClearAllPoints()
        questFrame.poiIcon:SetPoint("CENTER", "WorldMapPOIFrame", "TOPLEFT", posX / poiScale, posY / poiScale)
        questFrame.poiIcon:SetScale(poiScale)
    end
end

M.DisplayQuestsHook = function()
    if not M.activo or M.inDisplayQuests then return end
    if WORLDMAP_SETTINGS and WORLDMAP_SETTINGS.size == WORLDMAP_WINDOWED_SIZE then return end
    local db = EnsureDB()
    if WatchFrame and WatchFrame.showObjectives and WorldMapFrame and (WorldMapFrame.numQuests or 0) > 0 then
        M.inDisplayQuests = true
        if db.questObjectives == 1 then
            WorldMapFrame_SetFullMapView()
            if not (InCombatLockdown and InCombatLockdown()) and WorldMapBlobFrame then
                WorldMapBlobFrame:SetScale(WORLDMAP_FULLMAP_SIZE)
                WorldMapBlobFrame.xRatio = nil
            end
            UpdateQuestPOIMaxBounds()
            if WorldMapFrame_UpdateQuests then pcall(WorldMapFrame_UpdateQuests) end
        elseif db.questObjectives == 2 then
            WorldMapFrame_SetQuestMapView()
            if not (InCombatLockdown and InCombatLockdown()) and WorldMapBlobFrame then
                WorldMapBlobFrame:SetScale(WORLDMAP_QUESTLIST_SIZE)
                WorldMapBlobFrame.xRatio = nil
            end
            UpdateQuestPOIMaxBounds()
            if WorldMapFrame_UpdateQuests then pcall(WorldMapFrame_UpdateQuests) end
        end
        M.inDisplayQuests = false
    end
    HideBlizzardMapBorders()
end

-- =========================================================================
--  DRAG & REDIMENSIONADO TÁCTIL
-- =========================================================================

local function StartMapDrag()
    if not M.activo or EnsureDB().locked then return end
    HideBlobs()
    WorldMapFrame:StartMoving()
end

local function StopMapDrag()
    if not M.activo then return end
    WorldMapFrame:StopMovingOrSizing()
    ClampMapToScreen(WorldMapFrame)
    GuardarPosicion(WorldMapFrame)
    ShowBlobs()
end

local function GetScaleDistance()
    local x, y = GetCursorPosition()
    local ef = M.sos.efScale > 0 and M.sos.efScale or 1
    local dx = (x / ef) - M.sos.left
    local dy = M.sos.top - (y / ef)
    local d = math_sqrt(dx * dx + dy * dy)
    return d > 1 and d or 1
end

local function ResizeOnUpdate()
    local maxS = GetMaxScale(M.miniMap)
    local s = (GetScaleDistance() / M.sos.dist) * M.sos.scale
    s = Clamp(s, 0.35, maxS)
    WorldMapFrame:SetScale(s)
    local dx, dy = ClampCenterOffset(M.sos.dx, M.sos.dy, s, WorldMapFrame)
    WorldMapFrame:ClearAllPoints()
    WorldMapFrame:SetPoint("CENTER", UIParent, "CENTER", dx / s, dy / s)
end

-- =========================================================================
--  SELECTOR TÁCTIL DE ZONAS, INSTANCIAS, BANDAS Y CAMPOS DE BATALLA
-- =========================================================================

local AbrirInstanciaMapa

local function CrearPanelMapaUnificado(tabInicial)
    if M.configFrame then
        if tabInicial and M.SwitchPanelTab then M.SwitchPanelTab(tabInicial) end
        return M.configFrame
    end

    local W, H = 1140, 752
    local f = CreateFrame("Frame", "CapriMapConfig", UIParent)
    f:SetSize(W, H)
    f:SetPoint("CENTER", UIParent, "CENTER", 0, 0)
    f:SetFrameStrata("DIALOG")
    f:SetFrameLevel(150)
    f:SetToplevel(true)
    f:SetClampedToScreen(true)
    f:SetMovable(true)
    f:EnableMouse(true)
    f:SetAlpha(1)
    f:Hide()

    if type(UISpecialFrames) == "table" then
        local exists = false
        for _, n in ipairs(UISpecialFrames) do
            if n == "CapriMapConfig" then exists = true break end
        end
        if not exists then table.insert(UISpecialFrames, "CapriMapConfig") end
    end

    local banda = CrearMarcoPanel(f, W, H, true, 58)
    if banda then
        banda:SetFrameLevel(f:GetFrameLevel() + 2)
        banda:EnableMouse(true)
        banda:RegisterForDrag("LeftButton")
        banda:SetScript("OnDragStart", function() f:StartMoving() end)
        banda:SetScript("OnDragStop", function() f:StopMovingOrSizing() end)
    end
    local hdr = banda or f

    -- Icono cabecera
    local icoBox = CreateFrame("Frame", nil, hdr)
    icoBox:SetSize(40, 40)
    icoBox:SetPoint("LEFT", 16, 0)
    icoBox:SetFrameLevel(hdr:GetFrameLevel() + 2)
    icoBox:SetBackdrop({
        bgFile = "Interface\\ChatFrame\\ChatFrameBackground",
        edgeFile = "Interface\\Buttons\\WHITE8X8",
        edgeSize = 2,
        insets = { left = 2, right = 2, top = 2, bottom = 2 },
    })
    icoBox:SetBackdropColor(0.04, 0.03, 0.02, 1)
    icoBox:SetBackdropBorderColor(0.86, 0.70, 0.32, 0.98)
    local ico = icoBox:CreateTexture(nil, "ARTWORK")
    ico:SetPoint("TOPLEFT", 2, -2)
    ico:SetPoint("BOTTOMRIGHT", -2, 2)
    ico:SetTexture("Interface\\Icons\\INV_Misc_Map_01")
    ico:SetTexCoord(0.08, 0.92, 0.08, 0.92)

    local title = CrearTexto(hdr, 22, ORO_CLARO, true)
    title:SetPoint("LEFT", icoBox, "RIGHT", 12, 0)
    title:SetText("Mapa Táctil (Mapster)")

    local function CrearCard(parent, w, h)
        local c = CreateFrame("Frame", nil, parent)
        c:SetSize(w, h)
        c:SetFrameLevel(parent:GetFrameLevel() + 1)
        c:SetBackdrop({
            bgFile = "Interface\\ChatFrame\\ChatFrameBackground",
            edgeFile = "Interface\\Buttons\\WHITE8X8",
            edgeSize = 2,
            insets = { left = 2, right = 2, top = 2, bottom = 2 },
        })
        c:SetBackdropColor(0.022, 0.016, 0.011, 0.96)
        c:SetBackdropBorderColor(0.66, 0.50, 0.24, 0.96)
        return c
    end

    local function CrearBtnPanel(parent, texto, bw, bh, primario, fsize)
        local b = CreateFrame("Button", nil, parent)
        b:SetSize(bw, bh)
        b:SetFrameLevel(parent:GetFrameLevel() + 3)
        b:SetBackdrop({
            bgFile = "Interface\\ChatFrame\\ChatFrameBackground",
            edgeFile = "Interface\\Buttons\\WHITE8X8",
            edgeSize = 2,
            insets = { left = 2, right = 2, top = 2, bottom = 2 },
        })
        b:RegisterForClicks("AnyUp")
        b.defaultColor = primario and { 0.36, 0.23, 0.09, 0.98 } or { 0.14, 0.10, 0.06, 0.98 }
        b.hoverColor   = primario and { 0.52, 0.34, 0.14, 1.00 } or { 0.24, 0.18, 0.10, 1.00 }
        b.pressColor   = { 0.64, 0.44, 0.18, 1.00 }
        b:SetBackdropColor(unpack(b.defaultColor))
        if primario then
            b:SetBackdropBorderColor(0.95, 0.78, 0.36, 1)
        else
            b:SetBackdropBorderColor(0.68, 0.52, 0.24, 0.95)
        end
        b.text = b:CreateFontString(nil, "OVERLAY")
        SetFont(b.text, fsize or 13, true)
        b.text:SetPoint("CENTER", 0, 0)
        b.text:SetTextColor(unpack(primario and ORO_CLARO or TEXTO))
        b.text:SetText(texto or "")
        b.SetText = function(self, t)
            if self.text then self.text:SetText(t or "") end
        end
        b:SetScript("OnEnter", function(self) self:SetBackdropColor(unpack(self.hoverColor)) end)
        b:SetScript("OnLeave", function(self) self:SetBackdropColor(unpack(self.defaultColor)) end)
        b:SetScript("OnMouseDown", function(self) self:SetBackdropColor(unpack(self.pressColor)) end)
        b:SetScript("OnMouseUp", function(self)
            if self:IsMouseOver() then self:SetBackdropColor(unpack(self.hoverColor))
            else self:SetBackdropColor(unpack(self.defaultColor)) end
        end)
        return b
    end

    local function SetBtnOnOff(b, on)
        if on then
            b.defaultColor = { 0.10, 0.26, 0.11, 0.98 }
            b.hoverColor   = { 0.16, 0.36, 0.17, 1.00 }
            b:SetBackdropColor(unpack(b.defaultColor))
            b:SetBackdropBorderColor(0.45, 0.90, 0.45, 0.98)
            b.text:SetTextColor(unpack(VERDE))
            b:SetText("ON")
        else
            b.defaultColor = { 0.22, 0.08, 0.08, 0.96 }
            b.hoverColor   = { 0.32, 0.13, 0.12, 1.00 }
            b:SetBackdropColor(unpack(b.defaultColor))
            b:SetBackdropBorderColor(0.84, 0.36, 0.34, 0.95)
            b.text:SetTextColor(unpack(ROJO))
            b:SetText("OFF")
        end
    end

    local close = CrearBtnPanel(hdr, "X", 50, 42, true, 18)
    close:SetPoint("RIGHT", -12, 0)
    close:SetFrameLevel(hdr:GetFrameLevel() + 5)
    close:SetScript("OnClick", function() f:Hide() end)

    -- Las 2 pestañas principales dentro de la ventana independiente del mapa
    local tabBar = CrearCard(f, W - 28, 56)
    tabBar:SetPoint("TOPLEFT", 14, -68)

    local tabBtnW = math_floor((W - 52) * 0.5)
    local tabAjustes = CrearBtnPanel(tabBar, "Ajustes de Mapa", tabBtnW, 40, false, 15)
    tabAjustes:SetPoint("LEFT", 8, 0)
    local tabInst = CrearBtnPanel(tabBar, "Zonas e Instancias", tabBtnW, 40, false, 15)
    tabInst:SetPoint("RIGHT", -8, 0)

    local pageAjustes = CreateFrame("Frame", nil, f)
    pageAjustes:SetPoint("TOPLEFT", 0, -132)
    pageAjustes:SetPoint("BOTTOMRIGHT", 0, 0)
    pageAjustes:SetFrameLevel(f:GetFrameLevel() + 2)

    local pageInst = CreateFrame("Frame", nil, f)
    pageInst:SetPoint("TOPLEFT", 0, -132)
    pageInst:SetPoint("BOTTOMRIGHT", 0, 0)
    pageInst:SetFrameLevel(f:GetFrameLevel() + 2)
    pageInst:Hide()

    -- ================= PESTAÑA 1: AJUSTES DE MAPA =================
    local cardW = math_floor((W - 40) * 0.5)
    local leftCard = CrearCard(pageAjustes, cardW, 532)
    leftCard:SetPoint("TOPLEFT", 14, 0)
    local rightCard = CrearCard(pageAjustes, cardW, 532)
    rightCard:SetPoint("TOPRIGHT", -14, 0)

    local lHead = CrearTexto(leftCard, 16, ORO_CLARO, true)
    lHead:SetPoint("TOPLEFT", 16, -12)
    lHead:SetText("Tamaño, Opacidad y Visibilidad")

    local lLine = leftCard:CreateTexture(nil, "ARTWORK")
    lLine:SetTexture("Interface\\Buttons\\WHITE8X8")
    lLine:SetPoint("TOPLEFT", 14, -36)
    lLine:SetPoint("TOPRIGHT", -14, -36)
    lLine:SetHeight(2)
    lLine:SetVertexColor(0.62, 0.46, 0.22, 0.65)

    local rHead = CrearTexto(rightCard, 16, ORO_CLARO, true)
    rHead:SetPoint("TOPLEFT", 16, -12)
    rHead:SetText("Módulos Mapster Integrados")

    local rLine = rightCard:CreateTexture(nil, "ARTWORK")
    rLine:SetTexture("Interface\\Buttons\\WHITE8X8")
    rLine:SetPoint("TOPLEFT", 14, -36)
    rLine:SetPoint("TOPRIGHT", -14, -36)
    rLine:SetHeight(2)
    rLine:SetVertexColor(0.62, 0.46, 0.22, 0.65)

    local updaters = {}

    local function AddStepper(parent, y, label, getFn, setFn, step, minV, maxFn, fmtFn)
        local lbl = CrearTexto(parent, 14, TEXTO, true)
        lbl:SetPoint("TOPLEFT", 16, y - 12)
        lbl:SetText(label)

        local val = CrearTexto(parent, 15, ORO_CLARO, true)
        val:SetPoint("TOPRIGHT", -136, y - 11)
        val:SetJustifyH("RIGHT")

        local minus = CrearBtnPanel(parent, "-", 50, 40, false, 20)
        minus:SetPoint("TOPRIGHT", -70, y)
        local plus = CrearBtnPanel(parent, "+", 50, 40, false, 20)
        plus:SetPoint("TOPRIGHT", -14, y)

        local function sync()
            local v = getFn()
            val:SetText(fmtFn and fmtFn(v) or str_format("%.2f", v or 0))
        end

        minus:SetScript("OnClick", function()
            local maxV = type(maxFn) == "function" and maxFn() or maxFn
            local v = Clamp((getFn() or 0) - step, minV, maxV)
            v = math_floor(v * 100 + 0.5) / 100
            setFn(v)
            sync()
        end)
        plus:SetScript("OnClick", function()
            local maxV = type(maxFn) == "function" and maxFn() or maxFn
            local v = Clamp((getFn() or 0) + step, minV, maxV)
            v = math_floor(v * 100 + 0.5) / 100
            setFn(v)
            sync()
        end)

        updaters[#updaters + 1] = sync
    end

    local function AddToggle(parent, y, label, getFn, toggleFn)
        local lbl = CrearTexto(parent, 14, TEXTO, true)
        lbl:SetPoint("TOPLEFT", 16, y - 12)
        lbl:SetText(label)

        local btn = CrearBtnPanel(parent, "", 132, 40, false, 13)
        btn:SetPoint("TOPRIGHT", -14, y)

        local function sync()
            SetBtnOnOff(btn, getFn() and true or false)
        end

        btn:SetScript("OnClick", function()
            toggleFn()
            sync()
        end)

        updaters[#updaters + 1] = sync
    end

    local function AddCycle(parent, y, label, getTextFn, onClickFn)
        local lbl = CrearTexto(parent, 14, TEXTO, true)
        lbl:SetPoint("TOPLEFT", 16, y - 12)
        lbl:SetText(label)

        local btn = CrearBtnPanel(parent, "", 176, 40, true, 12)
        btn:SetPoint("TOPRIGHT", -14, y)

        local function sync()
            btn:SetText(getTextFn())
        end

        btn:SetScript("OnClick", function()
            onClickFn()
            sync()
        end)

        updaters[#updaters + 1] = sync
    end

    local y = -48
    AddStepper(leftCard, y, "Escala Mapa Grande",
        function() return EnsureDB().scale end,
        function(v)
            EnsureDB().scale = v
            if not M.miniMap then RestaurarPosicion(WorldMapFrame) end
        end, 0.05, 0.35, function() return GetMaxScale(false) end,
        function(v) return str_format("%d%%", math_floor((v or 0) * 100 + 0.5)) end)

    y = y - 52
    AddStepper(leftCard, y, "Escala Mapa Mini",
        function() return EnsureDB().mini.scale end,
        function(v)
            EnsureDB().mini.scale = v
            if M.miniMap then RestaurarPosicion(WorldMapFrame) end
        end, 0.05, 0.35, function() return GetMaxScale(true) end,
        function(v) return str_format("%d%%", math_floor((v or 0) * 100 + 0.5)) end)

    y = y - 52
    AddStepper(leftCard, y, "Opacidad Grande",
        function() return EnsureDB().alpha end,
        function(v)
            EnsureDB().alpha = v
            if not M.miniMap then ApplyAlpha() end
        end, 0.05, 0.20, 1.00,
        function(v) return str_format("%d%%", math_floor((v or 0) * 100 + 0.5)) end)

    y = y - 52
    AddStepper(leftCard, y, "Opacidad Mini",
        function() return EnsureDB().mini.alpha end,
        function(v)
            EnsureDB().mini.alpha = v
            if M.miniMap then ApplyAlpha() end
        end, 0.05, 0.20, 1.00,
        function(v) return str_format("%d%%", math_floor((v or 0) * 100 + 0.5)) end)

    y = y - 52
    AddStepper(leftCard, y, "Flecha del Jugador",
        function() return EnsureDB().arrowScale end,
        function(v)
            EnsureDB().arrowScale = v
            ApplyArrow()
        end, 0.10, 0.50, 2.00,
        function(v) return str_format("%d%%", math_floor((v or 0) * 100 + 0.5)) end)

    y = y - 52
    AddStepper(leftCard, y, "Iconos de Misión",
        function() return EnsureDB().poiScale end,
        function(v)
            EnsureDB().poiScale = v
            if WorldMapFrame_UpdateQuests then pcall(WorldMapFrame_UpdateQuests) end
        end, 0.05, 0.40, 1.80,
        function(v) return str_format("%d%%", math_floor((v or 0) * 100 + 0.5)) end)

    y = y - 54
    AddCycle(leftCard, y, "Objetivos Misión",
        function() return QUEST_OBJ_LABELS[EnsureDB().questObjectives or 2] or "Zonas y Panel" end,
        function()
            local db = EnsureDB()
            db.questObjectives = ((db.questObjectives or 2) + 1) % 3
            RefreshQuestObjectivesDisplay()
        end)

    y = y - 54
    AddToggle(leftCard, y, "Bloquear posición",
        function() return EnsureDB().locked end,
        function()
            local db = EnsureDB()
            db.locked = not db.locked
            RefreshLockButton()
        end)

    local ry = -48
    AddToggle(rightCard, ry, "Quitar Niebla (Fog)",
        function() return EnsureDB().fogEnabled ~= false end,
        function()
            local db = EnsureDB()
            db.fogEnabled = not (db.fogEnabled ~= false)
            if db.fogEnabled then
                UpdateWorldMapOverlays()
                UpdateBattlefieldMinimapOverlays()
            else
                ResetFogOverlays()
                if WorldMapFrame_Update then pcall(WorldMapFrame_Update) end
            end
        end)

    ry = ry - 52
    AddCycle(rightCard, ry, "Color de Niebla",
        function()
            local _, _, _, _, nombre = GetFogColor()
            return nombre or "Normal"
        end,
        function()
            local db = EnsureDB()
            db.fogPreset = ((tonumber(db.fogPreset) or 1) % #FOG_PRESETS) + 1
            if db.fogEnabled ~= false then
                UpdateWorldMapOverlays()
                UpdateBattlefieldMinimapOverlays()
            end
        end)

    ry = ry - 52
    AddToggle(rightCard, ry, "Coordenadas",
        function() return EnsureDB().coordsEnabled ~= false end,
        function()
            local db = EnsureDB()
            db.coordsEnabled = not (db.coordsEnabled ~= false)
            UpdateCoords(1)
        end)

    ry = ry - 52
    AddCycle(rightCard, ry, "Decimales Coords",
        function() return tostring(EnsureDB().coordsAccuracy or 1) .. " dec." end,
        function()
            local db = EnsureDB()
            db.coordsAccuracy = ((tonumber(db.coordsAccuracy) or 1) + 1) % 3
            UpdateCoords(1)
        end)

    ry = ry - 52
    AddToggle(rightCard, ry, "Iconos Grupo/Banda",
        function() return EnsureDB().groupIconsEnabled ~= false end,
        function()
            local db = EnsureDB()
            db.groupIconsEnabled = not (db.groupIconsEnabled ~= false)
            ApplyGroupIcons()
        end)

    ry = ry - 52
    AddToggle(rightCard, ry, "Mapas de Instancias",
        function() return EnsureDB().instanceMapsEnabled ~= false end,
        function()
            local db = EnsureDB()
            db.instanceMapsEnabled = not (db.instanceMapsEnabled ~= false)
        end)

    ry = ry - 52
    AddToggle(rightCard, ry, "Limpiar Mapa Batalla",
        function() return EnsureDB().battleMapEnabled ~= false end,
        function()
            local db = EnsureDB()
            db.battleMapEnabled = not (db.battleMapEnabled ~= false)
            SetupBattleMap()
        end)

    ry = ry - 52
    AddToggle(rightCard, ry, "Ocultar bordes Mini",
        function() return EnsureDB().mini.hideBorder == true end,
        function()
            local db = EnsureDB()
            db.mini.hideBorder = not db.mini.hideBorder
            UpdateBorderVisibility()
        end)

    ry = ry - 52
    AddToggle(rightCard, ry, "Abrir al tocar Minimapa",
        function() return EnsureDB().minimapClickOpen ~= false end,
        function()
            local db = EnsureDB()
            db.minimapClickOpen = not (db.minimapClickOpen ~= false)
        end)

    -- Barra inferior de acciones rápidas
    local foot = CrearCard(pageAjustes, W - 28, 62)
    foot:SetPoint("BOTTOMLEFT", 14, 14)

    local btnOpenMap = CrearBtnPanel(foot, "Abrir Mapa", 180, 42, true, 14)
    btnOpenMap:SetPoint("LEFT", 12, 0)
    btnOpenMap:SetScript("OnClick", function()
        f:Hide()
        if WorldMapFrame and not WorldMapFrame:IsShown() then
            ShowUIPanel(WorldMapFrame)
        end
    end)

    local btnCenter = CrearBtnPanel(foot, "Centrar y Ajustar", 200, 42, false, 14)
    btnCenter:SetPoint("LEFT", btnOpenMap, "RIGHT", 10, 0)
    btnCenter:SetScript("OnClick", function()
        CentrarMapa()
        Print("Mapa centrado y ajustado a la pantalla.")
    end)

    local btnToggleMini = CrearBtnPanel(foot, "Cambiar Mini / Grande", 220, 42, false, 14)
    btnToggleMini:SetPoint("LEFT", btnCenter, "RIGHT", 10, 0)
    btnToggleMini:SetScript("OnClick", function()
        ToggleMapSize()
    end)

    local btnResetFog = CrearBtnPanel(foot, "Resetear Niebla", 180, 42, false, 14)
    btnResetFog:SetPoint("LEFT", btnToggleMini, "RIGHT", 10, 0)
    btnResetFog:SetScript("OnClick", function()
        if CaprimedinaUIDB then
            CaprimedinaUIDB.mapaFogData = {}
            EnsureDB()
            UpdateWorldMapOverlays()
            UpdateBattlefieldMinimapOverlays()
            Print("Datos de niebla restaurados a la base original.")
        end
    end)

    local btnDone = CrearBtnPanel(foot, "Listo", 136, 42, true, 15)
    btnDone:SetPoint("RIGHT", -12, 0)
    btnDone:SetScript("OnClick", function() f:Hide() end)

    -- ================= PESTAÑA 2: ZONAS E INSTANCIAS =================
    local barCats = CrearCard(pageInst, W - 28, 58)
    barCats:SetPoint("TOPLEFT", 14, 0)

    local gridCard = CrearCard(pageInst, W - 28, 464)
    gridCard:SetPoint("TOPLEFT", 14, -68)

    local gHead = CrearTexto(gridCard, 15, ORO_CLARO, true)
    gHead:SetPoint("TOPLEFT", 16, -12)
    gHead:SetText("Zonas, Mazmorras, Bandas y Campos de Batalla")

    local gLine = gridCard:CreateTexture(nil, "ARTWORK")
    gLine:SetTexture("Interface\\Buttons\\WHITE8X8")
    gLine:SetPoint("TOPLEFT", 14, -36)
    gLine:SetPoint("TOPRIGHT", -14, -36)
    gLine:SetHeight(2)
    gLine:SetVertexColor(0.62, 0.46, 0.22, 0.65)

    local nota = CrearTexto(pageInst, 13, TEXTO_SUAVE, false)
    nota:SetPoint("BOTTOMLEFT", 18, 14)
    nota:SetPoint("BOTTOMRIGHT", -18, 14)
    nota:SetJustifyH("LEFT")
    nota:SetText("En WoW 3.3.5a las mazmorras/bandas de Rasganorte y Campos BG muestran su mapa interior. En Clásica y BC, si no existe mapa interior, se abre la zona donde está la entrada.")

    local cats = Datos.CATEGORIAS or {}
    local numCats = math_max(1, #cats)
    local catW = math_floor(((W - 28) - 24 - (numCats - 1) * 6) / numCats)
    M.pickerCat = M.pickerCat or "iwrath"

    local function PintarCategoria(catKey)
        M.pickerCat = catKey
        for _, tb in ipairs(M.pickerTabBtns) do
            if tb._catKey == catKey then
                tb.defaultColor = { 0.12, 0.28, 0.12, 0.98 }
                tb.hoverColor   = { 0.18, 0.38, 0.18, 1.00 }
                tb:SetBackdropColor(unpack(tb.defaultColor))
                tb:SetBackdropBorderColor(0.45, 0.92, 0.45, 1)
                tb.text:SetTextColor(unpack(VERDE))
            else
                tb.defaultColor = { 0.13, 0.09, 0.05, 0.96 }
                tb.hoverColor   = { 0.22, 0.16, 0.10, 1.00 }
                tb:SetBackdropColor(unpack(tb.defaultColor))
                tb:SetBackdropBorderColor(0.60, 0.46, 0.22, 0.92)
                tb.text:SetTextColor(unpack(TEXTO))
            end
        end

        for _, ib in ipairs(M.pickerItemBtns) do ib:Hide() end

        local items = (catKey == "continentes") and (Datos.CONTINENTES or {}) or ((Datos.INSTANCIAS and Datos.INSTANCIAS[catKey]) or {})
        local cols = 4
        local innerW = (W - 28) - 28
        local btnW = math_floor((innerW - (cols - 1) * 10) / cols)
        local btnH = 74
        local startX, startY = 14, -48

        for i, item in ipairs(items) do
            local btn = M.pickerItemBtns[i]
            if not btn then
                btn = CreateFrame("Button", nil, gridCard)
                btn:SetFrameLevel(gridCard:GetFrameLevel() + 3)
                btn:SetBackdrop({
                    bgFile = "Interface\\ChatFrame\\ChatFrameBackground",
                    edgeFile = "Interface\\Buttons\\WHITE8X8",
                    edgeSize = 2,
                    insets = { left = 2, right = 2, top = 2, bottom = 2 },
                })
                btn.defaultColor = { 0.13, 0.09, 0.05, 0.98 }
                btn.hoverColor   = { 0.24, 0.17, 0.10, 1.00 }
                btn.pressColor   = { 0.36, 0.25, 0.13, 1.00 }
                btn:SetBackdropColor(unpack(btn.defaultColor))
                btn:SetBackdropBorderColor(0.68, 0.52, 0.24, 0.96)
                btn:SetScript("OnEnter", function(self) self:SetBackdropColor(unpack(self.hoverColor)) end)
                btn:SetScript("OnLeave", function(self) self:SetBackdropColor(unpack(self.defaultColor)) end)
                btn:SetScript("OnMouseDown", function(self) self:SetBackdropColor(unpack(self.pressColor)) end)
                btn:SetScript("OnMouseUp", function(self)
                    if self:IsMouseOver() then self:SetBackdropColor(unpack(self.hoverColor))
                    else self:SetBackdropColor(unpack(self.defaultColor)) end
                end)

                btn.title = CrearTexto(btn, 14, ORO_CLARO, true)
                btn.title:SetPoint("TOPLEFT", 10, -14)
                btn.title:SetPoint("TOPRIGHT", -10, -14)
                btn.title:SetJustifyH("CENTER")

                btn.sub = CrearTexto(btn, 12, TEXTO_SUAVE, false)
                btn.sub:SetPoint("BOTTOMLEFT", 10, 12)
                btn.sub:SetPoint("BOTTOMRIGHT", -10, 12)
                btn.sub:SetJustifyH("CENTER")

                M.pickerItemBtns[i] = btn
            end

            local col = (i - 1) % cols
            local row = math_floor((i - 1) / cols)
            btn:SetSize(btnW, btnH)
            btn:ClearAllPoints()
            btn:SetPoint("TOPLEFT", startX + col * (btnW + 10), startY - row * (btnH + 10))
            btn.title:SetText(item.nombre or "")
            btn.sub:SetText(item.zona and ("Zona: " .. item.zona) or "")
            btn._item = item
            btn:SetScript("OnClick", function(self)
                local it = self._item
                if not it then return end
                f:Hide()
                if AbrirInstanciaMapa then
                    AbrirInstanciaMapa(it, catKey)
                end
            end)
            btn:Show()
        end
    end

    for i, cat in ipairs(cats) do
        local tb = CrearBtnPanel(barCats, cat.corto, catW, 40, false, 12)
        tb:SetPoint("LEFT", 12 + (i - 1) * (catW + 6), 0)
        tb._catKey = cat.key
        tb:SetScript("OnClick", function(self)
            PintarCategoria(self._catKey)
        end)
        M.pickerTabBtns[i] = tb
    end

    M.RefreshConfigUI = function()
        for _, fn in ipairs(updaters) do pcall(fn) end
    end

    M.SwitchPanelTab = function(key)
        if key == "instancias" then
            pageAjustes:Hide()
            pageInst:Show()
            tabInst.defaultColor = { 0.36, 0.24, 0.09, 0.98 }
            tabInst:SetBackdropColor(unpack(tabInst.defaultColor))
            tabInst:SetBackdropBorderColor(0.96, 0.80, 0.38, 1)
            tabInst.text:SetTextColor(unpack(ORO_CLARO))

            tabAjustes.defaultColor = { 0.12, 0.09, 0.05, 0.96 }
            tabAjustes:SetBackdropColor(unpack(tabAjustes.defaultColor))
            tabAjustes:SetBackdropBorderColor(0.58, 0.44, 0.20, 0.92)
            tabAjustes.text:SetTextColor(unpack(TEXTO))
            pcall(PintarCategoria, M.pickerCat or "iwrath")
        else
            pageInst:Hide()
            pageAjustes:Show()
            tabAjustes.defaultColor = { 0.36, 0.24, 0.09, 0.98 }
            tabAjustes:SetBackdropColor(unpack(tabAjustes.defaultColor))
            tabAjustes:SetBackdropBorderColor(0.96, 0.80, 0.38, 1)
            tabAjustes.text:SetTextColor(unpack(ORO_CLARO))

            tabInst.defaultColor = { 0.12, 0.09, 0.05, 0.96 }
            tabInst:SetBackdropColor(unpack(tabInst.defaultColor))
            tabInst:SetBackdropBorderColor(0.58, 0.44, 0.20, 0.92)
            tabInst.text:SetTextColor(unpack(TEXTO))
            M.RefreshConfigUI()
        end
    end

    tabAjustes:SetScript("OnClick", function() M.SwitchPanelTab("ajustes") end)
    tabInst:SetScript("OnClick", function() M.SwitchPanelTab("instancias") end)

    -- Poblado inicial inmediato
    M.SwitchPanelTab(tabInicial or "ajustes")

    f:SetScript("OnShow", function()
        local sw = (UIParent and UIParent:GetWidth()) or 1280
        local sh = (UIParent and UIParent:GetHeight()) or 768
        f:SetScale(Clamp(math_min((sw * 0.95) / W, (sh * 0.93) / H), 0.58, 1.05))
        f:SetAlpha(1)
        if pageInst:IsShown() then
            pcall(PintarCategoria, M.pickerCat or "iwrath")
        else
            M.RefreshConfigUI()
        end
        f:Raise()
    end)

    M.configFrame = f
    M.pickerFrame = f
    return f
end

-- =========================================================================
--  CONSTRUCCIÓN DEL MARCO CAPRIMEDINAUI SOBRE WORLDMAPFRAME
-- =========================================================================

local function BuildMapChrome()
    if M.uiSetupDone or not WorldMapFrame then return end
    M.uiSetupDone = true

    local shell = CreateFrame("Frame", "CapriMapShell", WorldMapFrame)
    shell:SetFrameLevel(math_max(0, (WorldMapPositioningGuide and WorldMapPositioningGuide:GetFrameLevel() or 2) - 1))
    shell:EnableMouse(true)
    shell:RegisterForDrag("LeftButton")
    shell:SetScript("OnDragStart", StartMapDrag)
    shell:SetScript("OnDragStop", StopMapDrag)
    shell:EnableMouseWheel(true)
    shell:SetScript("OnMouseWheel", function(_, dir)
        AdjustScale(dir > 0 and 0.05 or -0.05)
    end)

    local header = CrearMarcoPanel(shell, 1048, 884, true, 54)
    if not header then
        header = CreateFrame("Frame", nil, shell)
    end
    header:SetFrameLevel(shell:GetFrameLevel() + 3)
    header:EnableMouse(true)
    header:RegisterForDrag("LeftButton")
    header:SetScript("OnDragStart", StartMapDrag)
    header:SetScript("OnDragStop", StopMapDrag)
    header:EnableMouseWheel(true)
    header:SetScript("OnMouseWheel", function(_, dir)
        AdjustScale(dir > 0 and 0.05 or -0.05)
    end)

    -- Icono decorativo del mapa
    local icoBox = CrearPanelInset(header, 0.04, 0.03, 0.02, 1)
    icoBox:SetSize(36, 36)
    icoBox:SetPoint("LEFT", 12, 0)
    local ico = icoBox:CreateTexture(nil, "ARTWORK")
    ico:SetPoint("TOPLEFT", 2, -2)
    ico:SetPoint("BOTTOMRIGHT", -2, 2)
    ico:SetTexture("Interface\\Icons\\INV_Misc_Map_01")
    ico:SetTexCoord(0.08, 0.92, 0.08, 0.92)

    local title = CrearTexto(header, 20, ORO_CLARO, true)
    title:SetPoint("LEFT", icoBox, "RIGHT", 10, 0)
    title:SetJustifyH("LEFT")
    title:SetText("Mapa del Mundo")

    -- Botones táctiles de la cabecera (de derecha a izquierda)
    local btnClose = CrearBotonCapri(header, "X", 48, 38, true, 18)
    btnClose:SetPoint("RIGHT", -10, 0)
    btnClose:SetScript("OnClick", function()
        if M.pickerFrame and M.pickerFrame:IsShown() then M.pickerFrame:Hide() end
        if M.configFrame and M.configFrame:IsShown() then M.configFrame:Hide() end
        HideUIPanel(WorldMapFrame)
    end)

    local btnToggleSize = CrearBotonCapri(header, "Mini", 82, 38, false, 13)
    btnToggleSize:SetPoint("RIGHT", btnClose, "LEFT", -6, 0)
    btnToggleSize:SetScript("OnClick", ToggleMapSize)

    local btnConfig = CrearBotonCapri(header, "Ajustes", 96, 38, false, 13)
    btnConfig:SetPoint("RIGHT", btnToggleSize, "LEFT", -6, 0)
    btnConfig:SetScript("OnClick", function()
        C.AbrirAjustesMapa()
    end)

    local btnPicker = CrearBotonCapri(header, "Zonas", 96, 38, true, 13)
    btnPicker:SetPoint("RIGHT", btnConfig, "LEFT", -6, 0)
    btnPicker:SetScript("OnClick", function()
        C.AbrirSelectorZonas()
    end)

    local btnMyZone = CrearBotonCapri(header, "Mi Zona", 94, 38, false, 13)
    btnMyZone:SetPoint("RIGHT", btnPicker, "LEFT", -6, 0)
    btnMyZone:SetScript("OnClick", function()
        M.mapCont, M.mapContId, M.mapZone = nil, nil, nil
        SetMapToCurrentZone()
        RefreshHeaderTitle()
    end)

    local btnZoomOut = CrearBotonCapri(header, "Atrás", 80, 38, false, 13)
    btnZoomOut:SetPoint("RIGHT", btnMyZone, "LEFT", -6, 0)
    btnZoomOut:SetScript("OnClick", function()
        local cont = GetCurrentMapContinent and GetCurrentMapContinent() or 0
        local zone = GetCurrentMapZone and GetCurrentMapZone() or 0
        if M.mapCont then
            M.mapCont, M.mapContId, M.mapZone = nil, nil, nil
            SetMapToCurrentZone()
        elseif zone > 0 and SetMapZoom then
            SetMapZoom(cont)
        elseif cont > 0 and SetMapZoom then
            SetMapZoom(0)
        elseif cont == 0 and SetMapZoom then
            SetMapZoom(-1)
        elseif WorldMapZoomOutButton_OnClick then
            pcall(WorldMapZoomOutButton_OnClick)
        end
        RefreshHeaderTitle()
    end)

    title:SetPoint("RIGHT", btnZoomOut, "LEFT", -10, 0)

    -- Barra inferior (coordenadas + controles rápidos para el dedo)
    local footer = CrearPanelInset(shell, 0.028, 0.020, 0.013, 0.96)
    footer:SetHeight(52)
    footer:SetFrameLevel(shell:GetFrameLevel() + 3)

    local coordsBox = CrearPanelInset(footer, 0.016, 0.012, 0.008, 0.94)
    coordsBox:SetPoint("LEFT", 14, 0)
    coordsBox:SetSize(376, 34)

    local playerFS = CrearTexto(coordsBox, 14, VERDE, true)
    playerFS:SetPoint("LEFT", 12, 0)
    playerFS:SetText("Jugador: --, --")

    local sep = coordsBox:CreateTexture(nil, "ARTWORK")
    sep:SetTexture("Interface\\Buttons\\WHITE8X8")
    sep:SetWidth(2)
    sep:SetPoint("TOP", 0, -6)
    sep:SetPoint("BOTTOM", 0, 6)
    sep:SetVertexColor(0.66, 0.52, 0.24, 0.70)

    local cursorFS = CrearTexto(coordsBox, 14, ORO_CLARO, true)
    cursorFS:SetPoint("LEFT", sep, "RIGHT", 12, 0)
    cursorFS:SetText("Cursor: --, --")

    local btnScalePlus = CrearBotonCapri(footer, "+", 44, 34, false, 20)
    btnScalePlus:SetPoint("RIGHT", footer, "RIGHT", -52, 0)
    btnScalePlus:SetScript("OnClick", function() AdjustScale(0.05) end)

    local btnScaleMinus = CrearBotonCapri(footer, "-", 44, 34, false, 20)
    btnScaleMinus:SetPoint("RIGHT", btnScalePlus, "LEFT", -8, 0)
    btnScaleMinus:SetScript("OnClick", function() AdjustScale(-0.05) end)

    local btnLock = CrearBotonCapri(footer, "Mover", 90, 34, false, 13)
    btnLock:SetPoint("RIGHT", btnScaleMinus, "LEFT", -10, 0)
    btnLock:SetScript("OnClick", function()
        local db = EnsureDB()
        db.locked = not db.locked
        RefreshLockButton()
        if M.RefreshConfigUI then M.RefreshConfigUI() end
    end)

    local btnQuestObj = CrearBotonCapri(footer, "Misiones", 178, 34, false, 12)
    btnQuestObj:SetPoint("RIGHT", btnLock, "LEFT", -10, 0)
    btnQuestObj:SetScript("OnClick", function()
        local db = EnsureDB()
        db.questObjectives = ((db.questObjectives or 2) + 1) % 3
        RefreshQuestObjectivesDisplay()
        if M.RefreshConfigUI then M.RefreshConfigUI() end
    end)

    -- Agarre táctil de redimensionado (esquina inferior derecha, área amplia 42x42)
    local grip = CreateFrame("Frame", "CapriMapResizeGrip", shell)
    grip:SetSize(42, 42)
    grip:SetPoint("BOTTOMRIGHT", shell, "BOTTOMRIGHT", -2, 2)
    grip:SetFrameLevel(footer:GetFrameLevel() + 5)
    grip:EnableMouse(true)

    local gripLines = {}
    for i = 1, 3 do
        local l = grip:CreateTexture(nil, "OVERLAY")
        l:SetTexture("Interface\\Buttons\\WHITE8X8")
        l:SetSize(4 + i * 5, 2)
        l:SetPoint("BOTTOMRIGHT", grip, "BOTTOMRIGHT", -6, 6 + (i - 1) * 5)
        l:SetVertexColor(0.86, 0.70, 0.34, 0.85)
        gripLines[i] = l
    end

    grip:SetScript("OnEnter", function()
        for _, l in ipairs(gripLines) do l:SetVertexColor(1, 0.90, 0.56, 1) end
    end)
    grip:SetScript("OnLeave", function()
        for _, l in ipairs(gripLines) do l:SetVertexColor(0.86, 0.70, 0.34, 0.85) end
    end)
    grip:SetScript("OnMouseDown", function(self)
        HideBlobs()
        local fs = WorldMapFrame:GetEffectiveScale() or 1
        M.sos.left, M.sos.top = WorldMapFrame:GetLeft() or 0, WorldMapFrame:GetTop() or 0
        M.sos.scale = WorldMapFrame:GetScale() or 1
        M.sos.efScale = fs
        M.sos.dx, M.sos.dy = GetCenterOffsetUI(WorldMapFrame)
        M.sos.dist = GetScaleDistance()
        self:SetScript("OnUpdate", ResizeOnUpdate)
    end)
    grip:SetScript("OnMouseUp", function(self)
        self:SetScript("OnUpdate", nil)
        GuardarPosicion(WorldMapFrame)
        ShowBlobs()
        if M.RefreshConfigUI then M.RefreshConfigUI() end
    end)

    -- Driver de actualización (coordenadas + auto-ocultar borde mini)
    local driver = CreateFrame("Frame", "CapriMapDriver", WorldMapFrame)
    driver:SetScript("OnUpdate", function(_, elapsed)
        UpdateCoords(elapsed)
        UpdateHoverElements()
    end)

    M.shell = shell
    M.header = header
    M.footer = footer
    M.icoBox = icoBox
    M.coordsBox = coordsBox
    M.resizeGrip = grip
    M.titleFS = title
    M.coordsPlayerFS = playerFS
    M.coordsCursorFS = cursorFS
    M.btnClose = btnClose
    M.btnToggleSize = btnToggleSize
    M.btnConfig = btnConfig
    M.btnPicker = btnPicker
    M.btnMyZone = btnMyZone
    M.btnZoomOut = btnZoomOut
    M.btnScaleMinus = btnScaleMinus
    M.btnScalePlus = btnScalePlus
    M.btnLock = btnLock
    M.btnQuestObj = btnQuestObj
end

-- =========================================================================
--  HOOKS GLOBALES (una sola vez, con guardas M.activo)
-- =========================================================================

local function InstallHooks()
    if M.hooksListos then return end
    M.hooksListos = true

    -- FogClear: GetNumMapOverlays
    if type(_G.GetNumMapOverlays) == "function" then
        M.origGetNumMapOverlays = _G.GetNumMapOverlays
        _G.GetNumMapOverlays = function(...)
            if FogActive() then
                if (NUM_WORLDMAP_OVERLAYS or 0) == 0 then
                    return M.origGetNumMapOverlays(...)
                end
                return 0
            end
            return M.origGetNumMapOverlays(...)
        end
    end

    -- FogClear: WorldMapFrame_Update
    if type(_G.WorldMapFrame_Update) == "function" then
        M.origWorldMapFrame_Update = _G.WorldMapFrame_Update
        _G.WorldMapFrame_Update = function(...)
            local r = M.origWorldMapFrame_Update(...)
            if C and C._CapriMapInternalRead then return r end
            if FogActive() then
                UpdateWorldMapOverlays()
            end
            if M.activo then
                RefreshHeaderTitle()
                HideBlizzardMapBorders()
            end
            return r
        end
    end

    -- GroupIcons: WorldMapUnit_Update
    if type(_G.WorldMapUnit_Update) == "function" then
        M.origWorldMapUnit_Update = _G.WorldMapUnit_Update
        _G.WorldMapUnit_Update = function(unitFrame, ...)
            if GroupIconsActive() and unitFrame and unitFrame.icon and unitFrame.unit then
                UpdateUnitIcon(unitFrame.icon, unitFrame.unit)
                return
            end
            return M.origWorldMapUnit_Update(unitFrame, ...)
        end
    end

    -- InstanceMaps: hooks seguros en dropdowns de Blizzard
    if type(_G.WorldMapFrame_LoadContinents) == "function" then
        hooksecurefunc("WorldMapFrame_LoadContinents", InjectInstanceContinents)
    end
    if type(_G.WorldMapContinentsDropDown_Update) == "function" then
        hooksecurefunc("WorldMapContinentsDropDown_Update", function()
            if M.activo and EnsureDB().instanceMapsEnabled ~= false and M.mapCont and M.mapContId then
                UIDropDownMenu_SetSelectedID(WorldMapContinentDropDown, M.mapContId)
            end
        end)
    end
    if type(_G.WorldMapZoneDropDown_Update) == "function" then
        hooksecurefunc("WorldMapZoneDropDown_Update", function()
            if M.activo and EnsureDB().instanceMapsEnabled ~= false and M.mapZone then
                UIDropDownMenu_SetSelectedID(WorldMapZoneDropDown, M.mapZone)
            end
        end)
    end
    if type(_G.WorldMapZoneDropDown_Initialize) == "function" then
        M.origWorldMapZoneDropDown_Initialize = _G.WorldMapZoneDropDown_Initialize
        _G.WorldMapZoneDropDown_Initialize = function(...)
            if M.activo and EnsureDB().instanceMapsEnabled ~= false and M.mapCont then
                local list = GetCurrentInstanceList()
                if list then
                    for _, entry in ipairs(list) do
                        local info = UIDropDownMenu_CreateInfo()
                        info.text = entry.nombre
                        info.func = InstanceZoneClick
                        info.checked = nil
                        UIDropDownMenu_AddButton(info)
                    end
                    return
                end
            end
            return M.origWorldMapZoneDropDown_Initialize(...)
        end
    end
    if type(_G.SetMapZoom) == "function" then
        hooksecurefunc("SetMapZoom", function()
            if C and C._CapriMapInternalRead then return end
            if not M.zoomOverride then
                M.mapCont, M.mapContId, M.mapZone = nil, nil, nil
            end
        end)
    end
    if type(_G.SetMapToCurrentZone) == "function" then
        hooksecurefunc("SetMapToCurrentZone", function()
            if C and C._CapriMapInternalRead then return end
            if not M.zoomOverride then
                M.mapCont, M.mapContId, M.mapZone = nil, nil, nil
            end
        end)
    end

    -- POI Scale & View hooks
    if type(_G.WorldMapFrame_DisplayQuestPOI) == "function" then
        hooksecurefunc("WorldMapFrame_DisplayQuestPOI", DisplayQuestPOI)
    end
    if type(_G.WorldMapFrame_DisplayQuests) == "function" then
        hooksecurefunc("WorldMapFrame_DisplayQuests", M.DisplayQuestsHook)
    end
    if type(_G.WorldMapFrame_SetPOIMaxBounds) == "function" then
        hooksecurefunc("WorldMapFrame_SetPOIMaxBounds", function()
            if M.activo then UpdateQuestPOIMaxBounds() end
        end)
    end
    if type(_G.WorldMapFrame_SetFullMapView) == "function" then
        hooksecurefunc("WorldMapFrame_SetFullMapView", function()
            if M.activo then HideBlizzardMapBorders() end
        end)
    end
    if type(_G.WorldMapFrame_SetQuestMapView) == "function" then
        hooksecurefunc("WorldMapFrame_SetQuestMapView", function()
            if M.activo then HideBlizzardMapBorders() end
        end)
    end

    -- Tooltip por encima del mapa
    if WorldMapTooltip and WorldMapTooltip.HookScript then
        hooksecurefunc(WorldMapTooltip, "Show", function(self)
            if M.activo then self:SetFrameStrata("TOOLTIP") end
        end)
    end

    -- Corrección de escala para menús desplegables del mapa
    local function DropDownScaleFix(self)
        ToggleDropDownMenu(nil, nil, self:GetParent())
        if M.activo and DropDownList1 then
            DropDownList1:SetScale(GetModeDB().scale or 0.72)
        end
    end
    if WorldMapContinentDropDownButton then
        WorldMapContinentDropDownButton:HookScript("OnClick", function(self)
            if M.activo and DropDownList1 then
                DropDownList1:SetScale(GetModeDB().scale or 0.72)
            end
        end)
    end
    if WorldMapZoneDropDownButton then
        WorldMapZoneDropDownButton:HookScript("OnClick", function(self)
            if M.activo and DropDownList1 then
                DropDownList1:SetScale(GetModeDB().scale or 0.72)
            end
        end)
    end
    if WorldMapZoneMinimapDropDownButton then
        WorldMapZoneMinimapDropDownButton:HookScript("OnClick", function(self)
            if M.activo and DropDownList1 then
                DropDownList1:SetScale(GetModeDB().scale or 0.72)
            end
        end)
    end
    -- Silencia aviso de variable local sin usar en analizadores
    local _ = DropDownScaleFix

    -- Hooks de OnShow / OnHide del mapa
    WorldMapFrame:HookScript("OnShow", function()
        if not M.activo then return end
        ApplyStrata()
        RestaurarPosicion(WorldMapFrame)
        ApplyAlpha()
        ApplyArrow()
        HideBlizzardMapBorders()
        ApplyShellLayout()
        UpdateBorderVisibility()
        ApplyMouseInteractivity()
        M.realZone = (GetCurrentMapZone() + GetCurrentMapContinent() * 100)
        if BattlefieldMinimap then
            M.oldBFMOnUpdate = BattlefieldMinimap:GetScript("OnUpdate")
            BattlefieldMinimap:SetScript("OnUpdate", nil)
        end
        if WORLDMAP_SETTINGS and WORLDMAP_SETTINGS.selectedQuest and WorldMapFrame_SelectQuestFrame then
            pcall(WorldMapFrame_SelectQuestFrame, WORLDMAP_SETTINGS.selectedQuest)
        end
        if FogActive() then UpdateWorldMapOverlays() end
        UpdateCoords(1)
        RefreshHeaderTitle()
    end)

    WorldMapFrame:HookScript("OnHide", function()
        if not M.activo then return end
        if M.pickerFrame and M.pickerFrame:IsShown() then M.pickerFrame:Hide() end
        if M.configFrame and M.configFrame:IsShown() then M.configFrame:Hide() end
        SetMapToCurrentZone()
        if BattlefieldMinimap then
            BattlefieldMinimap:SetScript("OnUpdate", M.oldBFMOnUpdate or BattlefieldMinimap_OnUpdate)
        end
    end)

    -- Tocar o hacer click en cualquier parte del Minimapa abre/cierra el Mapa del Mundo
    -- ( ideal para Android/Winlator 11.3; Shift/Ctrl/Alt + click o click derecho sigue haciendo ping )
    if Minimap and not M.minimapClickHooked then
        M.minimapClickHooked = true
        M.origMinimapOnMouseUp = Minimap:GetScript("OnMouseUp")
        Minimap:EnableMouse(true)
        Minimap:SetScript("OnMouseUp", function(self, button, ...)
            if M.activo and EnsureDB().minimapClickOpen ~= false then
                local mod = (IsShiftKeyDown and IsShiftKeyDown())
                    or (IsControlKeyDown and IsControlKeyDown())
                    or (IsAltKeyDown and IsAltKeyDown())
                if (button == "LeftButton" or button == nil) and not mod then
                    if WorldMapFrame and WorldMapFrame:IsShown() then
                        HideUIPanel(WorldMapFrame)
                    elseif WorldMapFrame then
                        ShowUIPanel(WorldMapFrame)
                    end
                    return
                end
            end
            if M.origMinimapOnMouseUp then
                return M.origMinimapOnMouseUp(self, button, ...)
            end
        end)
    end
end

local function HookBattlefieldMinimapIfLoaded()
    if M.bfmHooked or not BattlefieldMinimap then return end
    M.bfmHooked = true
    if type(_G.BattlefieldMinimap_Update) == "function" then
        M.origBattlefieldMinimap_Update = _G.BattlefieldMinimap_Update
        _G.BattlefieldMinimap_Update = function(...)
            local r = M.origBattlefieldMinimap_Update(...)
            if FogActive() then
                UpdateBattlefieldMinimapOverlays()
            end
            return r
        end
    end
    SetupBattleMap()
end

-- =========================================================================
--  ACTIVACIÓN / DESACTIVACIÓN EN CALIENTE
-- =========================================================================

local function EnableModule()
    if not WorldMapFrame then return end
    local db = EnsureDB()
    M.activo = true

    InstallHooks()
    BuildMapChrome()

    local wasShown = WorldMapFrame:IsShown()
    if wasShown then HideUIPanel(WorldMapFrame) end

    -- Desactiva modos nativos conflictivos de Blizzard
    pcall(SetCVar, "miniWorldMap", nil)
    pcall(SetCVar, "advancedWorldMap", nil)
    if InterfaceOptionsObjectivesPanelAdvancedWorldMap then
        InterfaceOptionsObjectivesPanelAdvancedWorldMap:Disable()
    end
    if InterfaceOptionsObjectivesPanelAdvancedWorldMapText then
        InterfaceOptionsObjectivesPanelAdvancedWorldMapText:SetTextColor(0.5, 0.5, 0.5)
    end

    -- Libera el WorldMapFrame de la pantalla completa rígida de Blizzard
    if UIPanelWindows then UIPanelWindows["WorldMapFrame"] = nil end
    WorldMapFrame:SetAttribute("UIPanelLayout-enabled", false)
    WorldMapFrame:SetScript("OnKeyDown", nil)
    WorldMapFrame:SetParent(UIParent)
    WorldMapFrame:SetToplevel(true)
    WorldMapFrame:SetClampedToScreen(false)
    WorldMapFrame:SetClampRectInsets(0, 0, 0, 0)
    WorldMapFrame:SetMovable(true)
    WorldMapFrame:RegisterForDrag("LeftButton")
    WorldMapFrame:SetScript("OnDragStart", StartMapDrag)
    WorldMapFrame:SetScript("OnDragStop", StopMapDrag)

    -- Rueda del ratón con Ctrl o Alt para PC (tanto en marco como sobre el mapa)
    WorldMapFrame:EnableMouseWheel(true)
    WorldMapFrame:SetScript("OnMouseWheel", function(_, dir)
        if IsControlKeyDown() or IsAltKeyDown() then
            AdjustScale(dir > 0 and 0.05 or -0.05)
        end
    end)
    if WorldMapButton and not WorldMapButton._capriWheelHooked then
        WorldMapButton._capriWheelHooked = true
        WorldMapButton:EnableMouseWheel(true)
        WorldMapButton:HookScript("OnMouseWheel", function(_, dir)
            if M.activo and (IsControlKeyDown() or IsAltKeyDown()) then
                AdjustScale(dir > 0 and 0.05 or -0.05)
            end
        end)
    end

    local inSpecial = false
    for _, name in ipairs(UISpecialFrames) do
        if name == "WorldMapFrame" then inSpecial = true break end
    end
    if not inSpecial then table.insert(UISpecialFrames, "WorldMapFrame") end

    HideBlizzardMapBorders()

    if db.miniMap then
        ApplySizeDown()
    else
        ApplySizeUp()
    end

    ApplyStrata()
    RestaurarPosicion(WorldMapFrame)
    ApplyAlpha()
    ApplyArrow()
    UpdateBorderVisibility()
    ApplyMouseInteractivity()
    ApplyGroupIcons()
    UpdateQuestPOIMaxBounds()
    RefreshQuestObjectivesDisplay()

    if IsAddOnLoaded("Blizzard_BattlefieldMinimap") then
        HookBattlefieldMinimapIfLoaded()
    end

    if wasShown then
        ShowUIPanel(WorldMapFrame)
    end
end

local function DisableModule()
    M.activo = false
    if M.pickerFrame then M.pickerFrame:Hide() end
    if M.configFrame then M.configFrame:Hide() end
    if M.shell then M.shell:Hide() end
    if M.battleBorder then M.battleBorder:Hide() end
    RestoreBlizzElements()
    ResetFogOverlays()
    ApplyGroupIcons()
    SetupBattleMap()
    if WorldMapFrame then
        WorldMapFrame:SetScript("OnDragStart", nil)
        WorldMapFrame:SetScript("OnDragStop", nil)
        WorldMapFrame:SetAlpha(1)
        WorldMapFrame:SetClampRectInsets(0, 0, 0, 0)
    end
end

function C.MapaAplicar()
    if IsEnabled() then
        EnableModule()
    else
        DisableModule()
    end
end

function C.MapaRefrescarUI()
    if M.RefreshConfigUI then M.RefreshConfigUI() end
    if M.activo and WorldMapFrame and WorldMapFrame:IsShown() then
        if EnsureDB().fogEnabled ~= false then
            UpdateWorldMapOverlays()
            UpdateBattlefieldMinimapOverlays()
        else
            ResetFogOverlays()
            if WorldMapFrame_Update then pcall(WorldMapFrame_Update) end
        end
    end
end

AbrirInstanciaMapa = function(item, catKey)
    if not item then return end
    if not WorldMapFrame then return end

    -- IMPORTANTE en WoW 3.3.5a: abrir el mapa PRIMERO para que el OnShow de
    -- Blizzard no sobrescriba el SetMapByID con SetMapToCurrentZone().
    if not WorldMapFrame:IsShown() then
        ShowUIPanel(WorldMapFrame)
    end

    M.zoomOverride = true
    if item.current then
        M.mapCont, M.mapContId, M.mapZone = nil, nil, nil
        SetMapToCurrentZone()
    elseif item.cont ~= nil then
        M.mapCont, M.mapContId, M.mapZone = nil, nil, nil
        SetMapZoom(item.cont)
    elseif item.id and SetMapByID then
        local prevInfo = GetMapInfo and GetMapInfo()
        local prevCont = GetCurrentMapContinent and GetCurrentMapContinent() or 0
        local prevZone = GetCurrentMapZone and GetCurrentMapZone() or 0
        M.mapCont = catKey
        M.mapZone = nil
        SetMapByID(item.id)
        -- Verifica si el cliente 3.3.5a tiene realmente el mapa interior de esta instancia
        local newInfo = GetMapInfo and GetMapInfo()
        local numTiles = 0
        if newInfo and newInfo ~= "" then
            -- Comprueba si cambió o si estamos en el mismo mapa inválido
            if (newInfo == prevInfo and prevZone ~= 0) or (not newInfo) then
                numTiles = 0
            else
                numTiles = 1
            end
        end
        if numTiles == 0 and item.zonaId then
            M.mapCont = nil
            SetMapByID(item.zonaId)
            Print(str_format("|cffffcc44%s|r no tiene mapa interior en este cliente 3.3.5a. Mostrando su zona de entrada: |cff55ff55%s|r.",
                tostring(item.nombre), tostring(item.zona or "?")))
        elseif numTiles == 0 and item.zonaCont ~= nil then
            M.mapCont = nil
            SetMapZoom(item.zonaCont)
            Print(str_format("|cffffcc44%s|r no tiene mapa interior en este cliente 3.3.5a. Entrada en: |cff55ff55%s|r.",
                tostring(item.nombre), tostring(item.zona or "?")))
        end
    elseif item.zonaId and SetMapByID then
        M.mapCont = nil
        SetMapByID(item.zonaId)
    elseif item.zonaCont ~= nil then
        M.mapCont = nil
        SetMapZoom(item.zonaCont)
    end
    M.zoomOverride = false

    if WorldMapFrame_Update then pcall(WorldMapFrame_Update) end
    RefreshHeaderTitle()
    if WorldMapFrame.Raise then pcall(WorldMapFrame.Raise, WorldMapFrame) end
end

C.MapaAPI = {
    EnsureDB = EnsureDB,
    GetMaxScale = GetMaxScale,
    GetFogColor = GetFogColor,
    GetFogPresetsCount = function() return #FOG_PRESETS end,
    GetQuestObjLabel = function(v) return QUEST_OBJ_LABELS[v or 2] or "Zonas y Panel" end,
    IsMini = function() return M.miniMap end,
    ApplyPosition = function() if WorldMapFrame then RestaurarPosicion(WorldMapFrame) end end,
    ApplyAlpha = ApplyAlpha,
    ApplyArrow = ApplyArrow,
    ApplyGroupIcons = ApplyGroupIcons,
    SetupBattleMap = SetupBattleMap,
    UpdateBorderVisibility = UpdateBorderVisibility,
    RefreshQuestObjectives = RefreshQuestObjectivesDisplay,
    RefreshLock = RefreshLockButton,
    UpdateCoords = function() UpdateCoords(1) end,
    UpdateFog = function()
        local db = EnsureDB()
        if db.fogEnabled ~= false then
            UpdateWorldMapOverlays()
            UpdateBattlefieldMinimapOverlays()
        else
            ResetFogOverlays()
            if WorldMapFrame_Update then pcall(WorldMapFrame_Update) end
        end
    end,
    ResetFog = function()
        if CaprimedinaUIDB then
            CaprimedinaUIDB.mapaFogData = {}
            EnsureDB()
            UpdateWorldMapOverlays()
            UpdateBattlefieldMinimapOverlays()
            Print("Datos de niebla restaurados a la base original.")
        end
    end,
    Centrar = CentrarMapa,
    ToggleMini = ToggleMapSize,
    AbrirInstancia = AbrirInstanciaMapa,
    AbrirMapa = function()
        if WorldMapFrame and not WorldMapFrame:IsShown() then
            ShowUIPanel(WorldMapFrame)
        end
    end,
}

function C.AbrirAjustesMapa()
    if not IsEnabled() then
        Print("|cffff5555El módulo Mapa Táctil está apagado. Enciéndelo primero en /capri.|r")
        return
    end
    local f = CrearPanelMapaUnificado("ajustes")
    if M.SwitchPanelTab then M.SwitchPanelTab("ajustes") end
    f:Show()
end

function C.AbrirSelectorZonas()
    if not IsEnabled() then
        Print("|cffff5555El módulo Mapa Táctil está apagado. Enciéndelo primero en /capri.|r")
        return
    end
    local f = CrearPanelMapaUnificado("instancias")
    if M.SwitchPanelTab then M.SwitchPanelTab("instancias") end
    f:Show()
end

-- =========================================================================
--  EVENTOS Y COMANDOS SLASH
-- =========================================================================

local ev = CreateFrame("Frame")
ev:RegisterEvent("PLAYER_LOGIN")
ev:RegisterEvent("ADDON_LOADED")
ev:RegisterEvent("ZONE_CHANGED_NEW_AREA")
ev:RegisterEvent("PLAYER_REGEN_DISABLED")
ev:RegisterEvent("PLAYER_REGEN_ENABLED")
ev:RegisterEvent("WORLD_MAP_UPDATE")
ev:SetScript("OnEvent", function(_, event, arg1)
    if event == "PLAYER_LOGIN" then
        EnsureDB()
        if IsEnabled() then
            EnableModule()
        end
    elseif event == "ADDON_LOADED" and arg1 == "Blizzard_BattlefieldMinimap" then
        HookBattlefieldMinimapIfLoaded()
    elseif event == "ZONE_CHANGED_NEW_AREA" and M.activo then
        local curZone = (GetCurrentMapZone() + GetCurrentMapContinent() * 100)
        if M.realZone == curZone or ((curZone % 100) > 0 and (GetPlayerMapPosition("player")) ~= 0) then
            SetMapToCurrentZone()
            M.realZone = (GetCurrentMapZone() + GetCurrentMapContinent() * 100)
        end
        RefreshHeaderTitle()
    elseif event == "PLAYER_REGEN_DISABLED" then
        OnCombatStart()
    elseif event == "PLAYER_REGEN_ENABLED" then
        OnCombatEnd()
    elseif event == "WORLD_MAP_UPDATE" and M.activo then
        if C and C._CapriMapInternalRead then return end
        UpdateDetailTiles()
        UpdateBattleMapTextures()
        RefreshHeaderTitle()
    end
end)

SLASH_CAPRIMAPA1 = "/mapa"
SLASH_CAPRIMAPA2 = "/mapster"
SLASH_CAPRIMAPA3 = "/caprimapa"
SlashCmdList["CAPRIMAPA"] = function(msg)
    local cmd = str_lower((string.match(msg or "", "^%s*(.-)%s*$") or ""))
    if cmd == "zonas" or cmd == "instancias" then
        C.AbrirSelectorZonas()
    elseif cmd == "centrar" or cmd == "center" or cmd == "reset" then
        CentrarMapa()
        Print("Mapa centrado.")
    elseif cmd == "mini" then
        ToggleMapSize()
    elseif cmd == "fog" or cmd == "niebla" then
        local db = EnsureDB()
        db.fogEnabled = not db.fogEnabled
        if db.fogEnabled then
            UpdateWorldMapOverlays()
            UpdateBattlefieldMinimapOverlays()
        else
            ResetFogOverlays()
            if WorldMapFrame_Update then pcall(WorldMapFrame_Update) end
        end
        Print("Niebla descubierta (FogClear): " .. (db.fogEnabled and "|cff44ff44ON|r" or "|cffff4444OFF|r"))
    else
        C.AbrirAjustesMapa()
    end
end
