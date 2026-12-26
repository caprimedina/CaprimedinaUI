local addonName, C = ...
local _G = _G or getfenv(0)

local function AccionesDB()
    local db = CaprimedinaUIDB
    if db.botonesVisible == nil then db.botonesVisible = true end
    if not db.botonesScale or db.botonesScale <= 0 then db.botonesScale = 1.5 end
    if not db.botonesSeparacion or db.botonesSeparacion < 0 then db.botonesSeparacion = 10 end
    if not db.movimientoScale or db.movimientoScale <= 0 then db.movimientoScale = 1.2 end
    if db.movimientoLayout ~= "L" and db.movimientoLayout ~= "horizontal" then
        db.movimientoLayout = "L"
    end
    if db.botonAtacarVisible == nil then db.botonAtacarVisible = true end
    if db.botonMiraVisible == nil then db.botonMiraVisible = true end
    if db.botonSaltarVisible == nil then db.botonSaltarVisible = true end
    if db.botonCorrerVisible == nil then db.botonCorrerVisible = true end
    if db.botonCaminarVisible == nil then db.botonCaminarVisible = true end
    if db.botonSentarVisible == nil then db.botonSentarVisible = true end
    if db.botonesLayout ~= "recto" and db.botonesLayout ~= "triangulo" then
        db.botonesLayout = "triangulo"
    end
    return db
end

local anchor = CreateFrame("Frame", "CapriAccionesAnchor", UIParent)
anchor:SetSize(230, 80)
anchor:SetPoint("BOTTOMRIGHT", UIParent, "BOTTOMRIGHT", -5, 5)
anchor:SetFrameStrata("BACKGROUND")
anchor:SetBackdrop({
    bgFile = "Interface\\Tooltips\\UI-Tooltip-Background",
    tile = true, tileSize = 8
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
anchor.text:SetText("BOTONES\n(Click Der)")
anchor.text:Hide()
anchor:SetScript("OnDragStart", function(self) self:StartMoving() end)

local frame = CreateFrame("Frame", "CapriBotonesAccion", UIParent)
frame:SetSize(230, 80)
frame:SetPoint("CENTER", anchor, "CENTER")
frame:SetFrameStrata("LOW")

local function AplicarBrillo(btn, texturePath)
    btn:SetPushedTexture(texturePath)
    if btn:GetPushedTexture() then btn:GetPushedTexture():SetAllPoints(btn) end
    if btn:GetNormalTexture() then btn:GetNormalTexture():SetAllPoints(btn) end

    local glow = btn:CreateTexture(nil, "OVERLAY")
    glow:SetTexture(texturePath)
    glow:SetBlendMode("ADD")
    glow:SetAllPoints(btn)
    glow:SetVertexColor(1, 1, 1, 0.6)
    glow:Hide()
    btn.glow = glow
end

local CapriIsAttacking = false

local function UpdateAttackVisuals()
    if not CapriBtnMira then return end
    if CapriIsAttacking then
        if CapriBtnMira:GetNormalTexture() then CapriBtnMira:GetNormalTexture():SetVertexColor(1, 0.1, 0.1) end
    else
        if CapriBtnMira:GetNormalTexture() then CapriBtnMira:GetNormalTexture():SetVertexColor(1, 1, 1) end
    end
end

local attackTracker = CreateFrame("Frame")
attackTracker:RegisterEvent("PLAYER_LOGIN")
attackTracker:RegisterEvent("PLAYER_ENTERING_WORLD")
attackTracker:RegisterEvent("PLAYER_ENTER_COMBAT")
attackTracker:RegisterEvent("PLAYER_LEAVE_COMBAT")
attackTracker:RegisterEvent("START_AUTOREPEAT_SPELL")
attackTracker:RegisterEvent("STOP_AUTOREPEAT_SPELL")
attackTracker:RegisterEvent("PLAYER_TARGET_CHANGED")
attackTracker:RegisterEvent("COMBAT_LOG_EVENT_UNFILTERED")

local playerGUID = nil
local btnPushedTimer = 0
local glowCheckTimer = 0
local function SyncButtonGlow(btn)
    if not btn then return end
    local pushed = (btn.GetButtonState and btn:GetButtonState() == "PUSHED")
    if btn.glow and btn._capriGlowShown ~= pushed then
        btn._capriGlowShown = pushed
        if pushed then btn.glow:Show() else btn.glow:Hide() end
    end
    if btn.capriHoverGlow then
        local targetAlpha = btn._capriHoverAlpha or 0
        if pushed then
            targetAlpha = btn.capriHoverGlowAlpha or 0.55
        elseif not (btn.IsMouseOver and btn:IsMouseOver()) then
            targetAlpha = 0
        else
            targetAlpha = btn.capriHoverGlowAlpha or 0.55
        end
        if btn._capriHoverAlpha ~= targetAlpha then
            btn._capriHoverAlpha = targetAlpha
            btn.capriHoverGlow:SetAlpha(targetAlpha)
        end
    end
end
attackTracker:SetScript("OnUpdate", function(self, elapsed)
    if btnPushedTimer > 0 then
        btnPushedTimer = btnPushedTimer - elapsed
        if btnPushedTimer <= 0 and CapriBtnAtacar then
            CapriBtnAtacar:SetButtonState("NORMAL")
            if CapriBtnAtacar.glow then
                CapriBtnAtacar._capriGlowShown = false
                CapriBtnAtacar.glow:Hide()
            end
        end
    else
        glowCheckTimer = glowCheckTimer + elapsed
        if glowCheckTimer < 0.033 then return end
        glowCheckTimer = 0
    end
    SyncButtonGlow(CapriBtnAtacar)
    SyncButtonGlow(CapriBtnMira)
end)

attackTracker:SetScript("OnEvent", function(self, event, ...)
    if event == "PLAYER_LOGIN" or event == "PLAYER_ENTERING_WORLD" then
        playerGUID = UnitGUID("player")
    elseif event == "PLAYER_ENTER_COMBAT" or event == "START_AUTOREPEAT_SPELL" then
        CapriIsAttacking = true; UpdateAttackVisuals()
    elseif event == "PLAYER_LEAVE_COMBAT" or event == "STOP_AUTOREPEAT_SPELL" then
        CapriIsAttacking = false; UpdateAttackVisuals()
    elseif event == "PLAYER_TARGET_CHANGED" then
        if not UnitExists("target") or UnitIsDead("target") then CapriIsAttacking = false; UpdateAttackVisuals() end
    elseif event == "COMBAT_LOG_EVENT_UNFILTERED" then
        if not playerGUID then playerGUID = UnitGUID("player") end
        local _, subEvent, sourceGUID = ...
        if sourceGUID == playerGUID then
            if subEvent == "SWING_DAMAGE" or subEvent == "SWING_MISSED" or subEvent == "RANGE_DAMAGE" or subEvent == "RANGE_MISSED" then
                if CapriBtnAtacar then
                    CapriBtnAtacar:SetButtonState("PUSHED", true)
                    CapriBtnAtacar._capriGlowShown = true
                    CapriBtnAtacar.glow:Show()
                    btnPushedTimer = 0.15
                end
            end
        end
    end
end)

local btnAtacar = CreateFrame("Button", "CapriBtnAtacar", frame, "SecureActionButtonTemplate")
btnAtacar:SetSize(64, 64)
btnAtacar:SetPoint("LEFT", frame, "LEFT", 10, 0)
local texAtacar = "Interface\\Icons\\INV_Sword_04"
btnAtacar:SetNormalTexture(texAtacar)
btnAtacar:SetAttribute("type", "macro")
btnAtacar:SetAttribute("macrotext", "/startattack")
AplicarBrillo(btnAtacar, texAtacar)

local function CapriTexturaRanura(ranura)
    local textura = GetInventoryItemTexture("player", ranura)
    if textura then return textura end

    local enlace = GetInventoryItemLink("player", ranura)
    local id = enlace and tonumber(enlace:match("item:(%d+)"))
    if id then
        local _, _, _, _, _, _, _, _, _, icono = GetItemInfo(id)
        if icono then return icono end
    end
    return nil
end

local function FitAtacarIcon(size)
    local iconSize = size * 0.83
    local normal = btnAtacar:GetNormalTexture()
    local pushed = btnAtacar:GetPushedTexture()
    if normal then
        normal:ClearAllPoints()
        normal:SetPoint("CENTER", btnAtacar, "CENTER", 0, 0)
        normal:SetSize(iconSize, iconSize)
        normal:SetTexCoord(0.07, 0.93, 0.07, 0.93)
    end
    if pushed then
        pushed:ClearAllPoints()
        pushed:SetPoint("CENTER", btnAtacar, "CENTER", 0, 0)
        pushed:SetSize(iconSize, iconSize)
        pushed:SetTexCoord(0.07, 0.93, 0.07, 0.93)
    end
    if btnAtacar.glow then
        btnAtacar.glow:ClearAllPoints()
        btnAtacar.glow:SetPoint("CENTER", btnAtacar, "CENTER", 0, 0)
        btnAtacar.glow:SetSize(iconSize, iconSize)
        btnAtacar.glow:SetTexCoord(0.07, 0.93, 0.07, 0.93)
    end
end

local function CapriIconoArma()
    local _, clase = UnitClass("player")
    local ranura = 16
    if clase == "HUNTER" then ranura = 18 end

    local textura = CapriTexturaRanura(ranura)
    if not textura and ranura == 18 then textura = CapriTexturaRanura(16) end
    if not textura then
        if type(GetSpellTexture) == "function" then
            textura = GetSpellTexture("Attack") or GetSpellTexture(6603)
        end
        if not textura then textura = "Interface\\Icons\\INV_Sword_04" end
    end

    btnAtacar:SetNormalTexture(textura)
    btnAtacar:SetPushedTexture(textura)
    if btnAtacar.glow then
        btnAtacar.glow:SetTexture(textura)
    end
    FitAtacarIcon(btnAtacar:GetWidth() or 64)
end

local armaEventos = CreateFrame("Frame")
armaEventos:RegisterEvent("PLAYER_LOGIN")
armaEventos:RegisterEvent("PLAYER_ENTERING_WORLD")
armaEventos:RegisterEvent("PLAYER_EQUIPMENT_CHANGED")
armaEventos:SetScript("OnEvent", function() pcall(CapriIconoArma) end)

local armaReintento = CreateFrame("Frame")
armaReintento.t = 1.0
armaReintento:SetScript("OnUpdate", function(self, elapsed)
    self.t = self.t - elapsed
    if self.t <= 0 then
        pcall(CapriIconoArma)
        self:SetScript("OnUpdate", nil)
    end
end)

local RING = (C.tex and C.tex.ring) or "Interface\\AddOns\\CaprimedinaUI\\texturas\\ring"

local atacarGlow = btnAtacar:CreateTexture(nil, "BACKGROUND")
atacarGlow:SetTexture(RING)
atacarGlow:SetBlendMode("BLEND")
atacarGlow:SetVertexColor(0.95, 0.05, 0.05, 0.40)
btnAtacar.circGlow = atacarGlow

local function CapriDressRound(btn, ringScale)
    if not btn then return end

    local size = (btn.GetWidth and btn:GetWidth()) or 64

    if not btn.capriRing then
        btn.capriRing = btn:CreateTexture(nil, "OVERLAY")
        btn.capriRing:SetTexture(RING)
        btn.capriRing:SetBlendMode("BLEND")
        if C.AddHoverGlow then
            C.AddHoverGlow(btn, size * 2.0, 0.45)
        end
    end

    btn.capriRing:ClearAllPoints()
    btn.capriRing:SetPoint("CENTER", btn, "CENTER", 0, 0)
    btn.capriRing:SetSize(size * ringScale, size * ringScale)
end

btnAtacar:HookScript("OnMouseDown", function(self) self.glow:Show() end)
btnAtacar:HookScript("OnMouseUp",   function(self) self.glow:Hide() end)
btnAtacar:HookScript("OnLeave",     function(self) self.glow:Hide() end)

local btnMira = CreateFrame("Button", "CapriBtnMira", frame, "SecureActionButtonTemplate")
btnMira:SetSize(64, 64)
btnMira:SetPoint("LEFT", btnAtacar, "RIGHT", 10, 0)
local texMira = "Interface\\AddOns\\CaprimedinaUI\\texturas\\mira"
btnMira:SetNormalTexture(texMira)
btnMira:SetAttribute("type", "macro")
btnMira:SetAttribute("macrotext", "/targetenemy")
AplicarBrillo(btnMira, texMira)

btnMira:HookScript("OnMouseDown", function(self) self.glow:Show() end)
btnMira:HookScript("OnMouseUp",   function(self) self.glow:Hide() end)
btnMira:HookScript("OnLeave",     function(self) self.glow:Hide() end)

local btnSaltar = CreateFrame("Button", "CapriBtnSaltar", frame)
btnSaltar:SetSize(64, 64)
btnSaltar:SetPoint("LEFT", btnMira, "RIGHT", 10, 0)
local texSaltar = "Interface\\AddOns\\CaprimedinaUI\\texturas\\saltar"
btnSaltar:SetNormalTexture(texSaltar)
AplicarBrillo(btnSaltar, texSaltar)

btnSaltar:EnableMouse(false)

hooksecurefunc("JumpOrAscendStart", function()
    if btnSaltar.glow then btnSaltar.glow:Show() end
    if btnSaltar.capriHoverGlow then btnSaltar.capriHoverGlow:SetAlpha(btnSaltar.capriHoverGlowAlpha or 0.55) end
end)
hooksecurefunc("AscendStop", function()
    if btnSaltar.glow then btnSaltar.glow:Hide() end
    if btnSaltar.capriHoverGlow and not (btnSaltar.IsMouseOver and btnSaltar:IsMouseOver()) then
        btnSaltar.capriHoverGlow:SetAlpha(0)
    end
end)

local function CrearHotKey(btn)
    local name = btn:GetName()
    if not name or _G[name .. "HotKey"] then return end
    local hk = btn:CreateFontString(name .. "HotKey", "OVERLAY")
    C.SetOutlineFont(hk, 12)
    hk:SetPoint("TOPRIGHT", btn, "TOPRIGHT", -4, -4)
    hk:SetTextColor(1, 1, 1)
    hk:SetText("")
    hk:Hide()
end
CrearHotKey(btnAtacar)
CrearHotKey(btnMira)

local function CapriDressAtacar(size)
    FitAtacarIcon(size)
    CapriDressRound(btnAtacar, 1.22)
    if btnAtacar.circGlow then
        btnAtacar.circGlow:ClearAllPoints()
        btnAtacar.circGlow:SetPoint("CENTER", btnAtacar, "CENTER", 0, 0)
        btnAtacar.circGlow:SetSize(size * 1.34, size * 1.34)
    end
end

local function PrepararBoton(btn, size, ringScale)
    btn:SetSize(size, size)
    btn:ClearAllPoints()
    CapriDressRound(btn, ringScale)
end

local function LayoutRecto(db)
    local sep = db.botonesSeparacion
    local big, med = 68, 56
    local visA = db.botonAtacarVisible ~= false
    local visM = db.botonMiraVisible ~= false
    local visS = db.botonSaltarVisible ~= false
    local x = 0
    local maxH = 0
    local function Colocar(btn, size, ringScale)
        PrepararBoton(btn, size, ringScale)
        btn:SetPoint("LEFT", frame, "LEFT", x, 0)
        x = x + size + sep
        if size > maxH then maxH = size end
    end

    if visA then Colocar(btnAtacar, big, 1.22); CapriDressAtacar(big) end
    if visM then Colocar(btnMira, med, 1.18) end
    if visS then Colocar(btnSaltar, med, 1.18) end

    if visA or visM or visS then
        frame:SetSize(math.max(1, x - sep), math.max(1, maxH))
    else
        frame:SetSize(64, 64)
    end
end

local function LayoutTriangulo(db)
    local sep = db.botonesSeparacion
    local big, med = 72, 56
    local visA = db.botonAtacarVisible ~= false
    local visM = db.botonMiraVisible ~= false
    local visS = db.botonSaltarVisible ~= false
    local colX = big + sep

    if visA and (visM or visS) then
        local both = visM and visS
        frame:SetSize(big + sep + med, both and (med * 2 + sep) or big)

        PrepararBoton(btnAtacar, big, 1.22)
        btnAtacar:SetPoint("LEFT", frame, "LEFT", 0, 0)
        CapriDressAtacar(big)

        if both then
            PrepararBoton(btnMira, med, 1.18)
            btnMira:SetPoint("LEFT", frame, "LEFT", colX, (med + sep) * 0.5)
            PrepararBoton(btnSaltar, med, 1.18)
            btnSaltar:SetPoint("LEFT", frame, "LEFT", colX, -(med + sep) * 0.5)
        else
            local boton = visM and btnMira or btnSaltar
            PrepararBoton(boton, med, 1.18)
            boton:SetPoint("LEFT", frame, "LEFT", colX, 0)
        end
    elseif visA then
        frame:SetSize(big, big)
        PrepararBoton(btnAtacar, big, 1.22)
        btnAtacar:SetPoint("LEFT", frame, "LEFT", 0, 0)
        CapriDressAtacar(big)
    elseif visM or visS then
        local both = visM and visS
        frame:SetSize(med, both and (med * 2 + sep) or med)
        if both then
            PrepararBoton(btnMira, med, 1.18)
            btnMira:SetPoint("LEFT", frame, "LEFT", 0, (med + sep) * 0.5)
            PrepararBoton(btnSaltar, med, 1.18)
            btnSaltar:SetPoint("LEFT", frame, "LEFT", 0, -(med + sep) * 0.5)
        else
            local boton = visM and btnMira or btnSaltar
            PrepararBoton(boton, med, 1.18)
            boton:SetPoint("LEFT", frame, "LEFT", 0, 0)
        end
    else
        frame:SetSize(64, 64)
    end
end

local ApplyMovimientoLayout

local function ApplyBotonesLayout()
    local db = AccionesDB()
    local visA = db.botonAtacarVisible ~= false
    local visM = db.botonMiraVisible ~= false
    local visS = db.botonSaltarVisible ~= false

    local function MostrarBoton(btn, visible)
        if visible then
            btn:SetAlpha(1)
            btn:Show()
        else
            btn:SetAlpha(0)
            btn:Hide()
        end
    end

    MostrarBoton(btnAtacar, visA)
    btnAtacar:EnableMouse(visA)
    MostrarBoton(btnMira, visM)
    btnMira:EnableMouse(visM)
    MostrarBoton(btnSaltar, visS)
    btnSaltar:EnableMouse(false)

    if db.botonesLayout == "triangulo" then LayoutTriangulo(db) else LayoutRecto(db) end
    anchor:SetSize(frame:GetWidth(), frame:GetHeight())

    if db.botonesVisible then frame:Show() else frame:Hide() end
    frame:SetScale(db.botonesScale)
    anchor:SetScale(db.botonesScale)

    if ApplyMovimientoLayout then ApplyMovimientoLayout() end
end

C.BotonesAplicar = ApplyBotonesLayout

-- Sector de botones de movimiento (SOLO VISUAL): correr auto, caminar y sentarse.
-- Blizzard bloquea acciones de movimiento desde Lua en combate, por eso son
-- indicadores visuales sincronizables con Winlator (no capturan clics).
local movAnchor = CreateFrame("Frame", "CapriMovimientoAnchor", UIParent)
movAnchor:SetSize(146, 56)
movAnchor:SetPoint("BOTTOMLEFT", UIParent, "BOTTOMLEFT", 14, 14)
movAnchor:SetFrameStrata("BACKGROUND")
movAnchor:SetBackdrop({
    bgFile = "Interface\\Tooltips\\UI-Tooltip-Background",
    tile = true, tileSize = 8
})
movAnchor:SetBackdropColor(0, 1, 0, 0)
movAnchor:SetBackdropBorderColor(0, 1, 0, 0)
movAnchor.marcoEdicion = C.CrearMarcoEdicion and C.CrearMarcoEdicion(movAnchor, 0.25, 0.90, 0.35, 2)
movAnchor:SetMovable(true)
movAnchor:SetClampedToScreen(true)
movAnchor:EnableMouse(false)
movAnchor:RegisterForDrag("LeftButton")
movAnchor.text = movAnchor:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
movAnchor.text:SetPoint("CENTER", movAnchor, "CENTER", 0, 0)
movAnchor.text:SetText("MOVIMIENTO\n(Click Der)")
movAnchor.text:Hide()
movAnchor:SetScript("OnDragStart", function(self) self:StartMoving() end)
movAnchor:SetScript("OnDragStop", function(self)
    self:StopMovingOrSizing()
    local db = AccionesDB()
    db.movimientoPoint, _, db.movimientoRelPoint, db.movimientoX, db.movimientoY = self:GetPoint()
end)

local movFrame = CreateFrame("Frame", "CapriBotonesMovimiento", UIParent)
movFrame:SetSize(146, 56)
movFrame:SetPoint("CENTER", movAnchor, "CENTER")
movFrame:SetFrameStrata("LOW")
movFrame:EnableMouse(false)

local function CrearBotonMovimientoVisual(nombre, textura, etiqueta)
    local btn = CreateFrame("Button", nombre, movFrame)
    btn:SetSize(40, 40)
    btn:SetNormalTexture(textura)
    btn:EnableMouse(false)
    AplicarBrillo(btn, textura)

    local lbl = btn:CreateFontString(nil, "OVERLAY")
    if C.SetOutlineFont then
        C.SetOutlineFont(lbl, 9)
    else
        lbl:SetFont("Fonts\\FRIZQT__.TTF", 9, "OUTLINE")
    end
    lbl:SetPoint("TOP", btn, "BOTTOM", 0, -2)
    lbl:SetTextColor(0.95, 0.88, 0.68, 0.92)
    lbl:SetText(etiqueta)
    btn.movLabel = lbl
    return btn
end

local texMovCorrer  = "Interface\\AddOns\\CaprimedinaUI\\texturas\\mov_correr"
local texMovCaminar = "Interface\\AddOns\\CaprimedinaUI\\texturas\\mov_caminar"
local texMovSentar  = "Interface\\AddOns\\CaprimedinaUI\\texturas\\mov_sentar"

local btnCorrer  = CrearBotonMovimientoVisual("CapriBtnCorrer",  texMovCorrer,  "AUTO")
local btnCaminar = CrearBotonMovimientoVisual("CapriBtnCaminar", texMovCaminar, "ANDAR")
local btnSentar  = CrearBotonMovimientoVisual("CapriBtnSentar",  texMovSentar,  "SENTAR")

-- Feedback visual al activarse desde Winlator o teclado
local autoRunActivo = false
local caminarActivo = false
local sentarPulse = 0

local function ActualizarEstadoMov()
    if btnCorrer.glow then
        if autoRunActivo then btnCorrer.glow:Show() else btnCorrer.glow:Hide() end
    end
    if btnCorrer.movLabel then
        btnCorrer.movLabel:SetTextColor(autoRunActivo and 1 or 0.95, autoRunActivo and 0.92 or 0.88, autoRunActivo and 0.42 or 0.68, 1)
    end
    if btnCaminar.glow then
        if caminarActivo then btnCaminar.glow:Show() else btnCaminar.glow:Hide() end
    end
    if btnCaminar.movLabel then
        btnCaminar.movLabel:SetTextColor(caminarActivo and 0.65 or 0.95, caminarActivo and 0.88 or 0.88, caminarActivo and 1 or 0.68, 1)
    end
end

hooksecurefunc("ToggleAutoRun", function()
    autoRunActivo = not autoRunActivo
    ActualizarEstadoMov()
end)
hooksecurefunc("MoveBackwardStart", function()
    if autoRunActivo then
        autoRunActivo = false
        ActualizarEstadoMov()
    end
end)
hooksecurefunc("ToggleRun", function()
    caminarActivo = not caminarActivo
    ActualizarEstadoMov()
end)
hooksecurefunc("SitStandOrDescendStart", function()
    sentarPulse = 0.28
    if btnSentar.glow then btnSentar.glow:Show() end
end)

movFrame:SetScript("OnUpdate", function(_, elapsed)
    if sentarPulse > 0 then
        sentarPulse = sentarPulse - (elapsed or 0.016)
        if sentarPulse <= 0 then
            sentarPulse = 0
            if btnSentar.glow then btnSentar.glow:Hide() end
        end
    end
end)

-- Disposición en "L" compacta en la esquina inferior izquierda (no tapa el joystick).
local function MovimientoLayoutL(db)
    local size = 48
    local sep = 12
    local lblH = 14
    local ringScale = 1.18
    local visC = db.botonCorrerVisible ~= false
    local visCa = db.botonCaminarVisible ~= false
    local visS = db.botonSentarVisible ~= false
    local stepX = size + sep
    local stepY = size + lblH + 8

    local pos = {}
    if visC then pos[#pos + 1] = { btnCorrer, 0, lblH } end
    if visCa then
        if #pos == 0 then pos[#pos + 1] = { btnCaminar, 0, lblH }
        else pos[#pos + 1] = { btnCaminar, 0, lblH + stepY } end
    end
    if visS then
        if #pos == 0 then pos[#pos + 1] = { btnSentar, 0, lblH }
        elseif #pos == 1 then pos[#pos + 1] = { btnSentar, 0, lblH + stepY }
        else pos[#pos + 1] = { btnSentar, stepX, lblH } end
    end

    local maxX, maxY = size, size + lblH
    for _, item in ipairs(pos) do
        local btn, bx, by = item[1], item[2], item[3]
        PrepararBoton(btn, size, ringScale)
        btn:SetPoint("BOTTOMLEFT", movFrame, "BOTTOMLEFT", bx, by)
        if bx + size > maxX then maxX = bx + size end
        if by + size > maxY then maxY = by + size end
    end

    movFrame:SetSize(maxX, maxY)
end

local function MovimientoLayoutHorizontal(db)
    local size = 48
    local sep = 12
    local lblH = 14
    local ringScale = 1.18
    local visC = db.botonCorrerVisible ~= false
    local visCa = db.botonCaminarVisible ~= false
    local visS = db.botonSentarVisible ~= false
    local x = 0

    local function Colocar(btn)
        PrepararBoton(btn, size, ringScale)
        btn:SetPoint("BOTTOMLEFT", movFrame, "BOTTOMLEFT", x, lblH)
        x = x + size + sep
    end

    if visC then Colocar(btnCorrer) end
    if visCa then Colocar(btnCaminar) end
    if visS then Colocar(btnSentar) end

    movFrame:SetSize(x > 0 and (x - sep) or size, size + lblH)
end

ApplyMovimientoLayout = function()
    local db = AccionesDB()
    local visC = db.botonCorrerVisible ~= false
    local visCa = db.botonCaminarVisible ~= false
    local visS = db.botonSentarVisible ~= false

    local function MostrarBoton(btn, visible)
        if visible then
            btn:SetAlpha(1)
            btn:Show()
        else
            btn:SetAlpha(0)
            btn:Hide()
        end
    end

    MostrarBoton(btnCorrer, visC)
    btnCorrer:EnableMouse(false)
    MostrarBoton(btnCaminar, visCa)
    btnCaminar:EnableMouse(false)
    MostrarBoton(btnSentar, visS)
    btnSentar:EnableMouse(false)

    if db.movimientoLayout == "horizontal" then
        MovimientoLayoutHorizontal(db)
    else
        MovimientoLayoutL(db)
    end
    movAnchor:SetSize(movFrame:GetWidth(), movFrame:GetHeight())

    if db.botonesVisible then movFrame:Show() else movFrame:Hide() end
    local ms = db.movimientoScale or 1.2
    movFrame:SetScale(ms)
    movAnchor:SetScale(ms)
end

anchor:SetScript("OnDragStop", function(self)
    self:StopMovingOrSizing()
    local db = AccionesDB()
    db.accionesPoint, _, db.accionesRelPoint, db.accionesX, db.accionesY = self:GetPoint()
end)

local botonesMenu = CreateFrame("Frame", "CapriBotonesMenu", UIParent)
botonesMenu:SetFrameStrata("TOOLTIP")
botonesMenu:SetClampedToScreen(true)
botonesMenu:SetSize(480, 418)
botonesMenu:SetPoint("CENTER", UIParent, "CENTER", 0, 0)
C.StyleWindow(botonesMenu)
botonesMenu:SetMovable(true)
botonesMenu:EnableMouse(true)
botonesMenu:RegisterForDrag("LeftButton")
botonesMenu:SetScript("OnDragStart", function(self) self:StartMoving() end)
botonesMenu:SetScript("OnDragStop",  function(self) self:StopMovingOrSizing() end)
botonesMenu:Hide()

local bmTitle = botonesMenu:CreateFontString(nil, "OVERLAY")
C.SetOutlineFont(bmTitle, 22)
bmTitle:SetPoint("TOP", botonesMenu, "TOP", 0, -18)
bmTitle:SetText("AJUSTES DE BOTONES")
bmTitle:SetTextColor(1, 1, 1)

local bmClose = C.CreateStyledClose(botonesMenu)
bmClose:SetSize(54, 46)
if bmClose.text then C.SetOutlineFont(bmClose.text, 20) end

local bmLabel1 = botonesMenu:CreateFontString(nil, "OVERLAY")
C.SetOutlineFont(bmLabel1, 18); bmLabel1:SetPoint("TOPLEFT", 24, -96); bmLabel1:SetText("Escala:")
local bmScaleVal = botonesMenu:CreateFontString(nil, "OVERLAY")
C.SetOutlineFont(bmScaleVal, 19); bmScaleVal:SetJustifyH("RIGHT"); bmScaleVal:SetPoint("TOPRIGHT", -178, -96)

local bmScaleMinus = C.CreateStyledButton(botonesMenu, "-", 64, 46); bmScaleMinus:SetPoint("TOPRIGHT", -98, -82)
if bmScaleMinus.text then C.SetOutlineFont(bmScaleMinus.text, 24) end
local bmScalePlus = C.CreateStyledButton(botonesMenu, "+", 64, 46); bmScalePlus:SetPoint("TOPRIGHT", -22, -82)
if bmScalePlus.text then C.SetOutlineFont(bmScalePlus.text, 24) end

local bmLabel2 = botonesMenu:CreateFontString(nil, "OVERLAY")
C.SetOutlineFont(bmLabel2, 18); bmLabel2:SetPoint("TOPLEFT", 24, -156); bmLabel2:SetText("Separación:")
local bmSepVal = botonesMenu:CreateFontString(nil, "OVERLAY")
C.SetOutlineFont(bmSepVal, 19); bmSepVal:SetJustifyH("RIGHT"); bmSepVal:SetPoint("TOPRIGHT", -178, -156)

local bmSepMinus = C.CreateStyledButton(botonesMenu, "-", 64, 46); bmSepMinus:SetPoint("TOPRIGHT", -98, -142)
if bmSepMinus.text then C.SetOutlineFont(bmSepMinus.text, 24) end
local bmSepPlus = C.CreateStyledButton(botonesMenu, "+", 64, 46); bmSepPlus:SetPoint("TOPRIGHT", -22, -142)
if bmSepPlus.text then C.SetOutlineFont(bmSepPlus.text, 24) end

local bmToggle = C.CreateStyledButton(botonesMenu, "Visible", 212, 50, true)
bmToggle:SetPoint("TOPLEFT", botonesMenu, "TOPLEFT", 22, -206)
if bmToggle.text then C.SetOutlineFont(bmToggle.text, 17) end

local bmLayout = C.CreateStyledButton(botonesMenu, "Triángulo", 212, 50, true)
bmLayout:SetPoint("TOPRIGHT", botonesMenu, "TOPRIGHT", -22, -206)
if bmLayout.text then C.SetOutlineFont(bmLayout.text, 17) end

local bmBtnAtacar = C.CreateStyledButton(botonesMenu, "Atacar", 132, 46, true)
bmBtnAtacar:SetPoint("TOPLEFT", botonesMenu, "TOPLEFT", 22, -270)
if bmBtnAtacar.text then C.SetOutlineFont(bmBtnAtacar.text, 15) end

local bmBtnMira = C.CreateStyledButton(botonesMenu, "Objetivo", 132, 46, true)
bmBtnMira:SetPoint("TOPLEFT", botonesMenu, "TOPLEFT", 174, -270)
if bmBtnMira.text then C.SetOutlineFont(bmBtnMira.text, 15) end

local bmBtnSaltar = C.CreateStyledButton(botonesMenu, "Saltar", 132, 46, true)
bmBtnSaltar:SetPoint("TOPLEFT", botonesMenu, "TOPLEFT", 326, -270)
if bmBtnSaltar.text then C.SetOutlineFont(bmBtnSaltar.text, 15) end

local bmMovLabel = botonesMenu:CreateFontString(nil, "OVERLAY")
C.SetOutlineFont(bmMovLabel, 16)
bmMovLabel:SetPoint("TOPLEFT", botonesMenu, "TOPLEFT", 24, -330)
bmMovLabel:SetText("Movimiento:")
bmMovLabel:SetTextColor(0.85, 0.78, 0.65)

local bmMovCorrer = C.CreateStyledButton(botonesMenu, "Correr auto", 132, 46, true)
bmMovCorrer:SetPoint("TOPLEFT", botonesMenu, "TOPLEFT", 22, -350)
if bmMovCorrer.text then C.SetOutlineFont(bmMovCorrer.text, 15) end

local bmMovCaminar = C.CreateStyledButton(botonesMenu, "Caminar", 132, 46, true)
bmMovCaminar:SetPoint("TOPLEFT", botonesMenu, "TOPLEFT", 174, -350)
if bmMovCaminar.text then C.SetOutlineFont(bmMovCaminar.text, 15) end

local bmMovSentar = C.CreateStyledButton(botonesMenu, "Sentar", 132, 46, true)
bmMovSentar:SetPoint("TOPLEFT", botonesMenu, "TOPLEFT", 326, -350)
if bmMovSentar.text then C.SetOutlineFont(bmMovSentar.text, 15) end

local bmMovScaleLabel = botonesMenu:CreateFontString(nil, "OVERLAY")
C.SetOutlineFont(bmMovScaleLabel, 17); bmMovScaleLabel:SetPoint("TOPLEFT", 24, -420); bmMovScaleLabel:SetText("Escala mov.:")
local bmMovScaleVal = botonesMenu:CreateFontString(nil, "OVERLAY")
C.SetOutlineFont(bmMovScaleVal, 19); bmMovScaleVal:SetJustifyH("RIGHT"); bmMovScaleVal:SetPoint("TOPRIGHT", -178, -420)
local bmMovScaleMinus = C.CreateStyledButton(botonesMenu, "-", 64, 44); bmMovScaleMinus:SetPoint("TOPRIGHT", -98, -408)
if bmMovScaleMinus.text then C.SetOutlineFont(bmMovScaleMinus.text, 24) end
local bmMovScalePlus = C.CreateStyledButton(botonesMenu, "+", 64, 44); bmMovScalePlus:SetPoint("TOPRIGHT", -22, -408)
if bmMovScalePlus.text then C.SetOutlineFont(bmMovScalePlus.text, 24) end

local bmMovLayout = C.CreateStyledButton(botonesMenu, "Forma: L", 436, 44, true)
bmMovLayout:SetPoint("TOPLEFT", botonesMenu, "TOPLEFT", 22, -462)
if bmMovLayout.text then C.SetOutlineFont(bmMovLayout.text, 16) end

local function EstilizarBotonesMenu()
    if not C.BAG_MEDIA or not C.CrearBorde9 then
        return
    end

    local M = C.BAG_MEDIA
    local CrearBorde9 = C.CrearBorde9
    local ColocarBorde9 = C.ColocarBorde9
    local StyleLeatherButton = C.StyleLeatherButton

    anchor:SetBackdrop({
        bgFile = M .. "bolsa_cuerpo",
        tile = true,
        tileSize = 64,
    })
    anchor:SetBackdropColor(0.16, 0.11, 0.07, 0)
    anchor:SetBackdropBorderColor(0.25, 0.90, 0.35, 0)
    anchor.marcoEdicion = C.CrearMarcoEdicion and C.CrearMarcoEdicion(anchor, 0.25, 0.90, 0.35, 2)
    if anchor.text then
        C.SetOutlineFont(anchor.text, 12)
        anchor.text:SetTextColor(1, 0.86, 0.48)
    end

    movAnchor:SetBackdrop({
        bgFile = M .. "bolsa_cuerpo",
        tile = true,
        tileSize = 64,
    })
    movAnchor:SetBackdropColor(0.16, 0.11, 0.07, 0)
    movAnchor:SetBackdropBorderColor(0.25, 0.90, 0.35, 0)
    movAnchor.marcoEdicion = C.CrearMarcoEdicion and C.CrearMarcoEdicion(movAnchor, 0.25, 0.90, 0.35, 2)
    if movAnchor.text then
        C.SetOutlineFont(movAnchor.text, 12)
        movAnchor.text:SetTextColor(1, 0.86, 0.48)
    end

    botonesMenu:SetSize(480, 524)
    botonesMenu:SetBackdrop({ bgFile = M .. "bolsa_cuerpo", tile = true, tileSize = 128 })
    botonesMenu:SetBackdropColor(1, 1, 1, 1)
    local borde = CrearBorde9(botonesMenu, M .. "bolsa_borde", 128, 32)
    ColocarBorde9(borde, 480, 524, 32)

    local banda = CreateFrame("Frame", nil, botonesMenu)
    banda:SetPoint("TOPLEFT", 2, -2)
    banda:SetPoint("TOPRIGHT", -2, -2)
    banda:SetHeight(62)
    banda:SetFrameLevel(botonesMenu:GetFrameLevel())
    banda:SetBackdrop({ bgFile = M .. "bolsa_solapa_cuerpo", tile = true, tileSize = 128 })
    local bordeBanda = CrearBorde9(banda, M .. "bolsa_solapa_borde", 64, 16)
    ColocarBorde9(bordeBanda, 476, 62, 16)

    bmTitle:SetParent(banda)
    bmTitle:ClearAllPoints()
    bmTitle:SetPoint("LEFT", banda, "LEFT", 22, 0)
    bmTitle:SetPoint("RIGHT", banda, "RIGHT", -84, 0)
    bmTitle:SetJustifyH("LEFT")
    C.SetOutlineFont(bmTitle, 22)
    bmTitle:SetTextColor(1, 0.90, 0.65)

    bmClose:ClearAllPoints()
    bmClose:SetPoint("TOPRIGHT", -10, -10)
    bmClose:SetSize(54, 46)
    bmClose:SetFrameLevel(banda:GetFrameLevel() + 2)
    StyleLeatherButton(bmClose)
    if bmClose.text then C.SetOutlineFont(bmClose.text, 20) end

    bmLabel1:ClearAllPoints(); bmLabel1:SetPoint("TOPLEFT", 24, -96)
    bmScaleVal:ClearAllPoints(); bmScaleVal:SetPoint("TOPRIGHT", -178, -96)
    bmScaleMinus:ClearAllPoints(); bmScaleMinus:SetPoint("TOPRIGHT", -98, -82)
    bmScalePlus:ClearAllPoints(); bmScalePlus:SetPoint("TOPRIGHT", -22, -82)

    bmLabel2:ClearAllPoints(); bmLabel2:SetPoint("TOPLEFT", 24, -156)
    bmSepVal:ClearAllPoints(); bmSepVal:SetPoint("TOPRIGHT", -178, -156)
    bmSepMinus:ClearAllPoints(); bmSepMinus:SetPoint("TOPRIGHT", -98, -142)
    bmSepPlus:ClearAllPoints(); bmSepPlus:SetPoint("TOPRIGHT", -22, -142)

    bmToggle:ClearAllPoints(); bmToggle:SetPoint("TOPLEFT", botonesMenu, "TOPLEFT", 22, -206)
    bmLayout:ClearAllPoints(); bmLayout:SetPoint("TOPRIGHT", botonesMenu, "TOPRIGHT", -22, -206)

    bmBtnAtacar:ClearAllPoints(); bmBtnAtacar:SetPoint("TOPLEFT", botonesMenu, "TOPLEFT", 22, -270)
    bmBtnMira:ClearAllPoints(); bmBtnMira:SetPoint("TOPLEFT", botonesMenu, "TOPLEFT", 174, -270)
    bmBtnSaltar:ClearAllPoints(); bmBtnSaltar:SetPoint("TOPLEFT", botonesMenu, "TOPLEFT", 326, -270)

    bmMovLabel:ClearAllPoints(); bmMovLabel:SetPoint("TOPLEFT", botonesMenu, "TOPLEFT", 24, -330)
    bmMovCorrer:ClearAllPoints(); bmMovCorrer:SetPoint("TOPLEFT", botonesMenu, "TOPLEFT", 22, -350)
    bmMovCaminar:ClearAllPoints(); bmMovCaminar:SetPoint("TOPLEFT", botonesMenu, "TOPLEFT", 174, -350)
    bmMovSentar:ClearAllPoints(); bmMovSentar:SetPoint("TOPLEFT", botonesMenu, "TOPLEFT", 326, -350)

    bmMovScaleLabel:ClearAllPoints(); bmMovScaleLabel:SetPoint("TOPLEFT", 24, -420)
    bmMovScaleVal:ClearAllPoints(); bmMovScaleVal:SetPoint("TOPRIGHT", -178, -420)
    bmMovScaleMinus:ClearAllPoints(); bmMovScaleMinus:SetPoint("TOPRIGHT", -98, -408)
    bmMovScalePlus:ClearAllPoints(); bmMovScalePlus:SetPoint("TOPRIGHT", -22, -408)
    bmMovLayout:ClearAllPoints(); bmMovLayout:SetPoint("TOPLEFT", botonesMenu, "TOPLEFT", 22, -462)

    C.SetOutlineFont(bmLabel1, 18); bmLabel1:SetTextColor(0.85, 0.78, 0.65)
    C.SetOutlineFont(bmLabel2, 18); bmLabel2:SetTextColor(0.85, 0.78, 0.65)
    C.SetOutlineFont(bmScaleVal, 19); bmScaleVal:SetTextColor(0.96, 0.92, 0.84)
    C.SetOutlineFont(bmSepVal, 19); bmSepVal:SetTextColor(0.96, 0.92, 0.84)
    C.SetOutlineFont(bmMovLabel, 16); bmMovLabel:SetTextColor(0.85, 0.78, 0.65)
    C.SetOutlineFont(bmMovScaleLabel, 17); bmMovScaleLabel:SetTextColor(0.85, 0.78, 0.65)
    C.SetOutlineFont(bmMovScaleVal, 19); bmMovScaleVal:SetTextColor(0.96, 0.92, 0.84)

    StyleLeatherButton(bmScaleMinus)
    StyleLeatherButton(bmScalePlus)
    StyleLeatherButton(bmSepMinus)
    StyleLeatherButton(bmSepPlus)
    StyleLeatherButton(bmToggle)
    StyleLeatherButton(bmLayout)
    StyleLeatherButton(bmBtnAtacar)
    StyleLeatherButton(bmBtnMira)
    StyleLeatherButton(bmBtnSaltar)
    StyleLeatherButton(bmMovCorrer)
    StyleLeatherButton(bmMovCaminar)
    StyleLeatherButton(bmMovSentar)
    StyleLeatherButton(bmMovScaleMinus)
    StyleLeatherButton(bmMovScalePlus)
    StyleLeatherButton(bmMovLayout)
    if bmMovScaleMinus.text then C.SetOutlineFont(bmMovScaleMinus.text, 24) end
    if bmMovScalePlus.text then C.SetOutlineFont(bmMovScalePlus.text, 24) end
    if bmMovLayout.text then C.SetOutlineFont(bmMovLayout.text, 16) end
    if bmScaleMinus.text then C.SetOutlineFont(bmScaleMinus.text, 24) end
    if bmScalePlus.text then C.SetOutlineFont(bmScalePlus.text, 24) end
    if bmSepMinus.text then C.SetOutlineFont(bmSepMinus.text, 24) end
    if bmSepPlus.text then C.SetOutlineFont(bmSepPlus.text, 24) end
    if bmToggle.text then C.SetOutlineFont(bmToggle.text, 17) end
    if bmLayout.text then C.SetOutlineFont(bmLayout.text, 17) end
    if bmBtnAtacar.text then C.SetOutlineFont(bmBtnAtacar.text, 15) end
    if bmBtnMira.text then C.SetOutlineFont(bmBtnMira.text, 15) end
    if bmBtnSaltar.text then C.SetOutlineFont(bmBtnSaltar.text, 15) end
    if bmMovCorrer.text then C.SetOutlineFont(bmMovCorrer.text, 15) end
    if bmMovCaminar.text then C.SetOutlineFont(bmMovCaminar.text, 15) end
    if bmMovSentar.text then C.SetOutlineFont(bmMovSentar.text, 15) end
end

EstilizarBotonesMenu()

local function BotonesMenuUpdate()
    local db = AccionesDB()
    local visA = db.botonAtacarVisible ~= false
    local visM = db.botonMiraVisible ~= false
    local visS = db.botonSaltarVisible ~= false
    local visC = db.botonCorrerVisible ~= false
    local visCa = db.botonCaminarVisible ~= false
    local visSe = db.botonSentarVisible ~= false
    bmScaleVal:SetText(string.format("%.2f", db.botonesScale))
    bmMovScaleVal:SetText(string.format("%.2f", db.movimientoScale or 1.2))
    bmSepVal:SetText(string.format("%d", db.botonesSeparacion))
    bmToggle:SetText(db.botonesVisible and "|cff00ff00Visible|r" or "|cffff0000Oculto|r")
    bmLayout:SetText(db.botonesLayout == "triangulo" and "|cff00ccffTriángulo|r" or "|cff00ccffRecto|r")
    bmMovLayout:SetText(db.movimientoLayout == "horizontal" and "|cff00ccffForma mov.: Horizontal|r" or "|cff00ccffForma mov.: L|r")
    bmBtnAtacar:SetText(visA and "|cff00ff00Atacar: ON|r" or "|cffff4444Atacar: OFF|r")
    bmBtnMira:SetText(visM and "|cff00ff00Objetivo: ON|r" or "|cffff4444Objetivo: OFF|r")
    bmBtnSaltar:SetText(visS and "|cff00ff00Saltar: ON|r" or "|cffff4444Saltar: OFF|r")
    bmMovCorrer:SetText(visC and "|cff00ff00Correr auto: ON|r" or "|cffff4444Correr auto: OFF|r")
    bmMovCaminar:SetText(visCa and "|cff00ff00Caminar: ON|r" or "|cffff4444Caminar: OFF|r")
    bmMovSentar:SetText(visSe and "|cff00ff00Sentar: ON|r" or "|cffff4444Sentar: OFF|r")
end

local function BotonesAdjustScale(delta)
    local db = AccionesDB()
    local v = db.botonesScale + delta
    if v < 0.5 then v = 0.5 end
    if v > 2.5 then v = 2.5 end
    db.botonesScale = v
    ApplyBotonesLayout(); BotonesMenuUpdate()
end

local function BotonesAdjustSep(delta)
    local db = AccionesDB()
    local v = db.botonesSeparacion + delta
    if v < 0 then v = 0 end
    if v > 40 then v = 40 end
    db.botonesSeparacion = v
    ApplyBotonesLayout(); BotonesMenuUpdate()
end

local function MovAdjustScale(delta)
    local db = AccionesDB()
    local v = (db.movimientoScale or 1.2) + delta
    if v < 0.5 then v = 0.5 end
    if v > 2.0 then v = 2.0 end
    db.movimientoScale = v
    ApplyMovimientoLayout(); BotonesMenuUpdate()
end

local function BotonesMenuShow()
    BotonesMenuUpdate()
    if C.CerrarMenusEdicion then C.CerrarMenusEdicion(botonesMenu) end
    botonesMenu:Show()
end

bmScaleMinus:SetScript("OnClick", function() BotonesAdjustScale(-0.05) end)
bmScalePlus:SetScript("OnClick",  function() BotonesAdjustScale( 0.05) end)
bmMovScaleMinus:SetScript("OnClick", function() MovAdjustScale(-0.05) end)
bmMovScalePlus:SetScript("OnClick",  function() MovAdjustScale( 0.05) end)
bmSepMinus:SetScript("OnClick", function() BotonesAdjustSep(-2) end)
bmSepPlus:SetScript("OnClick",  function() BotonesAdjustSep( 2) end)

bmToggle:SetScript("OnClick", function()
    local db = AccionesDB(); db.botonesVisible = not db.botonesVisible
    ApplyBotonesLayout(); BotonesMenuUpdate()
end)

bmLayout:SetScript("OnClick", function()
    local db = AccionesDB()
    db.botonesLayout = (db.botonesLayout == "recto") and "triangulo" or "recto"
    ApplyBotonesLayout(); BotonesMenuUpdate()
end)

bmMovLayout:SetScript("OnClick", function()
    local db = AccionesDB()
    db.movimientoLayout = (db.movimientoLayout == "L") and "horizontal" or "L"
    ApplyMovimientoLayout(); BotonesMenuUpdate()
end)

local function BotonesToggleIndividual(campo)
    local db = AccionesDB()
    db[campo] = (db[campo] == false)
    ApplyBotonesLayout(); BotonesMenuUpdate()
end

bmBtnAtacar:SetScript("OnClick", function() BotonesToggleIndividual("botonAtacarVisible") end)
bmBtnMira:SetScript("OnClick",   function() BotonesToggleIndividual("botonMiraVisible") end)
bmBtnSaltar:SetScript("OnClick", function() BotonesToggleIndividual("botonSaltarVisible") end)
bmMovCorrer:SetScript("OnClick", function() BotonesToggleIndividual("botonCorrerVisible") end)
bmMovCaminar:SetScript("OnClick", function() BotonesToggleIndividual("botonCaminarVisible") end)
bmMovSentar:SetScript("OnClick", function() BotonesToggleIndividual("botonSentarVisible") end)

anchor:SetScript("OnMouseUp", function(self, button)
    if button == "RightButton" and CapriMasterEditControl and CapriMasterEditControl:IsVisible() then BotonesMenuShow() end
end)
movAnchor:SetScript("OnMouseUp", function(self, button)
    if button == "RightButton" and CapriMasterEditControl and CapriMasterEditControl:IsVisible() then BotonesMenuShow() end
end)

C.RegisterEditMode(function(editing)
    anchor:EnableMouse(editing)
    local alpha = editing and 0.72 or 0
    anchor:SetBackdropColor(0.16, 0.11, 0.07, alpha)
    anchor:SetBackdropBorderColor(0.25, 0.90, 0.35, editing and 0.95 or 0)
    if anchor.marcoEdicion then
        if editing then anchor.marcoEdicion:Mostrar(0.25, 0.90, 0.35, 1) else anchor.marcoEdicion:Ocultar() end
    end
    if editing then anchor:SetFrameStrata("DIALOG"); anchor.text:Show() else anchor:SetFrameStrata("BACKGROUND"); anchor.text:Hide() end

    movAnchor:EnableMouse(editing)
    movAnchor:SetBackdropColor(0.16, 0.11, 0.07, alpha)
    movAnchor:SetBackdropBorderColor(0.25, 0.90, 0.35, editing and 0.95 or 0)
    if movAnchor.marcoEdicion then
        if editing then movAnchor.marcoEdicion:Mostrar(0.25, 0.90, 0.35, 1) else movAnchor.marcoEdicion:Ocultar() end
    end
    if editing then movAnchor:SetFrameStrata("DIALOG"); movAnchor.text:Show() else movAnchor:SetFrameStrata("BACKGROUND"); movAnchor.text:Hide() end

    if not editing then botonesMenu:Hide() end
end)

SLASH_CAPRIBOTONES1 = "/botones"
SlashCmdList["CAPRIBOTONES"] = function(msg)
    msg = (msg or ""):lower()
    if msg == "menu" or msg == "ajustes" or msg == "config" then BotonesMenuShow(); return end
    if msg == "reset" or msg == "reiniciar" then
        local db = AccionesDB()
        db.botonesScale, db.botonesSeparacion, db.botonesLayout, db.botonesVisible = 1.5, 10, "triangulo", true
        db.movimientoScale = 1.2
        db.movimientoLayout = "L"
        db.botonAtacarVisible, db.botonMiraVisible, db.botonSaltarVisible = true, true, true
        db.botonCorrerVisible, db.botonCaminarVisible, db.botonSentarVisible = true, true, true
        db.accionesPoint, db.accionesRelPoint, db.accionesX, db.accionesY = nil, nil, nil, nil
        db.movimientoPoint, db.movimientoRelPoint, db.movimientoX, db.movimientoY = "BOTTOMLEFT", "BOTTOMLEFT", 14, 14
        anchor:SetScale(1.5); anchor:ClearAllPoints(); anchor:SetPoint("BOTTOMRIGHT", UIParent, "BOTTOMRIGHT", -5, 5); pcall(anchor.SetUserPlaced, anchor, false)
        movAnchor:SetScale(1.2); movAnchor:ClearAllPoints(); movAnchor:SetPoint("BOTTOMLEFT", UIParent, "BOTTOMLEFT", 14, 14); pcall(movAnchor.SetUserPlaced, movAnchor, false)
        ApplyBotonesLayout()
        C.Print("Botones restablecidos: ambos sectores visibles.")
        return
    end
    local db = AccionesDB(); db.botonesVisible = not db.botonesVisible; ApplyBotonesLayout()
    C.Print("Botones: " .. (db.botonesVisible and "|cff00ff00Visible|r" or "|cffff0000Oculto|r"))
end

local function RegistrarEnBind()
    if type(CapriRegisterBindButton) ~= "function" then return false end
    CapriRegisterBindButton(btnAtacar, "CLICK CapriBtnAtacar:LeftButton")
    CapriRegisterBindButton(btnMira,   "CLICK CapriBtnMira:LeftButton")
    if type(CapriRefreshCustomHotkeys) == "function" then CapriRefreshCustomHotkeys() end
    return true
end

local function AsegurarBindAutoRunWinlator()
    if InCombatLockdown and InCombatLockdown() then return end
    if type(SetBinding) ~= "function" or type(GetBindingAction) ~= "function" then return end
    if GetBindingAction("INSERT") ~= "TOGGLEAUTORUN" then
        SetBinding("INSERT", "TOGGLEAUTORUN")
        if type(SaveBindings) == "function" and type(GetCurrentBindingSet) == "function" then
            SaveBindings(GetCurrentBindingSet() or 1)
        end
    end
end

RegistrarEnBind()
local bindRegFrame = CreateFrame("Frame")
bindRegFrame:RegisterEvent("VARIABLES_LOADED")
bindRegFrame:RegisterEvent("PLAYER_LOGIN")
bindRegFrame:SetScript("OnEvent", function(self, event)
    if event == "PLAYER_LOGIN" then
        AsegurarBindAutoRunWinlator()
    end
    if RegistrarEnBind() and event == "PLAYER_LOGIN" then self:UnregisterAllEvents() end
end)

local initFrame = CreateFrame("Frame")
initFrame:RegisterEvent("VARIABLES_LOADED")
initFrame:SetScript("OnEvent", function()
    local db = AccionesDB()

    if db.accionesPoint == "BOTTOMRIGHT" and db.accionesX == 0 and db.accionesY == 0 then
        db.accionesX = -5
        db.accionesY = 5
    end

    if db.accionesPoint == "BOTTOMRIGHT" and (db.accionesX == -30 or db.accionesX == -10) and (db.accionesY == 29 or db.accionesY == 10) then
        db.accionesX = -5
        db.accionesY = 5
    end

    if not anchor:IsUserPlaced() and not db.accionesPoint then
        anchor:ClearAllPoints(); anchor:SetPoint("BOTTOMRIGHT", UIParent, "BOTTOMRIGHT", -5, 5)
    elseif db.accionesPoint then
        anchor:ClearAllPoints(); anchor:SetPoint(db.accionesPoint, UIParent, db.accionesRelPoint, db.accionesX, db.accionesY)
    else
        anchor:ClearAllPoints(); anchor:SetPoint("BOTTOMRIGHT", UIParent, "BOTTOMRIGHT", -5, 5)
    end

    if db.movimientoPoint then
        movAnchor:ClearAllPoints()
        movAnchor:SetPoint(db.movimientoPoint, UIParent, db.movimientoRelPoint or db.movimientoPoint, db.movimientoX or 10, db.movimientoY or 10)
    else
        movAnchor:ClearAllPoints()
        movAnchor:SetPoint("BOTTOMLEFT", UIParent, "BOTTOMLEFT", 10, 10)
    end
    ApplyBotonesLayout()
end)
