local _G = _G or getfenv(0)
local C = _G.CapriUI or {}

local W, H = 920, 580
local TOTAL_STEPS = 10

local ORO       = { 0.96, 0.78, 0.30, 1 }
local ORO_CLARO = { 1.00, 0.88, 0.50, 1 }
local BLANCO    = { 0.95, 0.94, 0.90, 1 }
local GRIS      = { 0.72, 0.72, 0.74, 1 }
local VERDE     = { 0.30, 0.90, 0.45, 1 }
local AZUL      = { 0.42, 0.78, 1.00, 1 }
local AMBAR     = { 1.00, 0.72, 0.28, 1 }
local ROJO      = { 0.96, 0.38, 0.34, 1 }

local function EnsureDB()
    if type(CaprimedinaUIDB) ~= "table" then
        CaprimedinaUIDB = {}
    end
    return CaprimedinaUIDB
end

local function SetFont(fs, size, color, bold)
    if C.SetOutlineFont then
        C.SetOutlineFont(fs, size)
    elseif fs.SetFont then
        fs:SetFont("Fonts\\FRIZQT__.TTF", size, bold and "OUTLINE" or "")
    end
    if color then
        fs:SetTextColor(color[1], color[2], color[3], color[4] or 1)
    end
end

local function MakeText(parent, size, color, bold)
    local fs = parent:CreateFontString(nil, "OVERLAY")
    SetFont(fs, size, color, bold)
    return fs
end

local function StyleCard(frame, r, g, b, a, br, bg, bb, ba)
    frame:SetBackdrop({
        bgFile = "Interface\\Tooltips\\UI-Tooltip-Background",
        edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border",
        tile = true, tileSize = 16, edgeSize = 16,
        insets = { left = 4, right = 4, top = 4, bottom = 4 },
    })
    frame:SetBackdropColor(r or 0.08, g or 0.07, b or 0.06, a or 0.96)
    frame:SetBackdropBorderColor(br or 0.78, bg or 0.62, bb or 0.28, ba or 0.95)
end

local function StyleButton(btn, isPrimary)
    btn:SetBackdrop({
        bgFile = "Interface\\Tooltips\\UI-Tooltip-Background",
        edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border",
        tile = true, tileSize = 12, edgeSize = 14,
        insets = { left = 3, right = 3, top = 3, bottom = 3 },
    })
    if isPrimary then
        btn._bg = { 0.48, 0.34, 0.10, 0.98 }
        btn._bgH = { 0.64, 0.46, 0.14, 1.00 }
        btn._br = { 1.00, 0.82, 0.34, 1.00 }
    else
        btn._bg = { 0.14, 0.13, 0.12, 0.96 }
        btn._bgH = { 0.24, 0.22, 0.20, 0.98 }
        btn._br = { 0.56, 0.50, 0.38, 0.95 }
    end
    btn:SetBackdropColor(btn._bg[1], btn._bg[2], btn._bg[3], btn._bg[4])
    btn:SetBackdropBorderColor(btn._br[1], btn._br[2], btn._br[3], btn._br[4])
    btn:SetScript("OnEnter", function(self)
        local c = self._bgH
        self:SetBackdropColor(c[1], c[2], c[3], c[4])
    end)
    btn:SetScript("OnLeave", function(self)
        local c = self._bg
        self:SetBackdropColor(c[1], c[2], c[3], c[4])
    end)
end

local function ActivarTodosLosModulos()
    local db = EnsureDB()
    local necesitaReload = (
        db.enableBars == false
        or db.enableBags == false
        or db.enableBank == false
        or db.enableChat == false
        or db.enableSmartClick == false
    )

    db.enableBags       = true
    db.enableBank       = true
    db.enableBars       = true
    db.enableUI         = true
    db.enableChat       = true
    db.enabled          = true
    db.enableSmartClick = true
    db.enableVentanas   = true
    db.enableEscala     = true
    db.enableFeedback   = true
    db.enableRecetas    = true
    db.enableCorreo     = true
    db.enableSubasta    = true
    db.enableDialogo    = true
    db.enableVendedor   = true
    db.enableGather     = true
    db.botonesVisible   = true
    db.dpadVisible      = true
    db.barPagerVisible  = true
    db.blizzardReset    = false
    db.tutorialDone     = true

    if type(SmartClickDB) == "table" then
        SmartClickDB.smartClickOn = false
        SmartClickDB.autoCamOn = false
    end

    if C.BotonesAplicar then C.BotonesAplicar() end
    if C.DPadAplicar then C.DPadAplicar() end
    if C.BarPagerAplicar then C.BarPagerAplicar() end
    if C.VentanasAplicar then C.VentanasAplicar() end
    if CaprimedinaApplyEscala then CaprimedinaApplyEscala(true, db.escalaValor or 1.0) end
    if C.FeedbackAplicar then C.FeedbackAplicar() end
    if C.RecetasAplicar then C.RecetasAplicar() end
    if C.CorreoAplicar then C.CorreoAplicar() end
    if C.SubastaAplicar then C.SubastaAplicar() end
    if C.DialogoAplicar then C.DialogoAplicar() end
    if C.VendedorAplicar then C.VendedorAplicar() end
    if C.RecolectarAplicar then C.RecolectarAplicar() end

    return necesitaReload
end

local function ElegirModoBlizzard()
    local db = EnsureDB()
    -- Importante: guardar ANTES de ReloadUI para que no vuelva a salir
    db.tutorialDone = true
    db.enableGather = false

    if type(C.DesactivarTodo) == "function" then
        C.DesactivarTodo(true)
    else
        db.enableBags = false
        db.enableBars = false
        db.enableUI = false
        db.enableChat = false
        db.enabled = false
        db.enableSmartClick = false
        db.enableVentanas = false
        db.enableEscala = false
        db.enableFeedback = false
        db.enableRecetas = false
        db.enableCorreo = false
        db.enableSubasta = false
        db.enableDialogo = false
        db.enableVendedor = false
        db.botonesVisible = false
        db.dpadVisible = false
        db.barPagerVisible = false
        db.blizzardReset = true
        if type(ReloadUI) == "function" then ReloadUI() end
    end
end

-- ---------------- Construccion de la ventana ----------------

local frame = CreateFrame("Frame", "CapriTutorialFrame", UIParent)
frame:SetSize(W, H)
frame:SetPoint("CENTER", UIParent, "CENTER", 0, 0)
frame:SetFrameStrata("FULLSCREEN_DIALOG")
frame:SetFrameLevel(120)
frame:SetClampedToScreen(true)
frame:EnableMouse(true)
frame:Hide()
StyleCard(frame, 0.06, 0.05, 0.04, 0.97, 0.86, 0.68, 0.28, 1.0)

-- Cabecera
local header = CreateFrame("Frame", nil, frame)
header:SetPoint("TOPLEFT", 16, -14)
header:SetPoint("TOPRIGHT", -16, -14)
header:SetHeight(56)
StyleCard(header, 0.12, 0.09, 0.05, 0.95, 0.72, 0.56, 0.24, 0.85)

local hdrIcon = header:CreateTexture(nil, "ARTWORK")
hdrIcon:SetSize(36, 36)
hdrIcon:SetPoint("LEFT", 12, 0)
hdrIcon:SetTexture("Interface\\Icons\\INV_Misc_Book_09")

local hdrTitle = MakeText(header, 22, ORO_CLARO, true)
hdrTitle:SetPoint("LEFT", hdrIcon, "RIGHT", 12, 7)
hdrTitle:SetText("Bienvenido a CaprimedinaUI")

local hdrSub = MakeText(header, 13, GRIS, false)
hdrSub:SetPoint("LEFT", hdrIcon, "RIGHT", 12, -12)
hdrSub:SetText("Guía rápida para jugar cómodamente en pantalla táctil")

local stepBadge = MakeText(header, 14, ORO, true)
stepBadge:SetPoint("RIGHT", header, "RIGHT", -68, 0)
stepBadge:SetText("Paso 1 / 10")

local btnClose = CreateFrame("Button", nil, header)
btnClose:SetSize(46, 42)
btnClose:SetPoint("RIGHT", -8, 0)
StyleButton(btnClose, false)
local closeTxt = MakeText(btnClose, 18, ROJO, true)
closeTxt:SetPoint("CENTER", 0, 1)
closeTxt:SetText("X")
btnClose:SetScript("OnClick", function()
    EnsureDB().tutorialDone = true
    frame:Hide()
end)

-- Contenedor central de pasos
local body = CreateFrame("Frame", nil, frame)
body:SetPoint("TOPLEFT", 18, -80)
body:SetPoint("BOTTOMRIGHT", -18, 78)

local pages = {}

local function NewPage()
    local p = CreateFrame("Frame", nil, body)
    p:SetAllPoints(body)
    p:Hide()
    pages[#pages + 1] = p
    return p
end

local function MakeInfoCard(parent, x, y, w, h, iconPath, title, desc, accent)
    local c = CreateFrame("Frame", nil, parent)
    c:SetSize(w, h)
    c:SetPoint("TOPLEFT", x, y)
    StyleCard(c, 0.10, 0.09, 0.07, 0.95, accent[1], accent[2], accent[3], 0.90)

    local ic = c:CreateTexture(nil, "ARTWORK")
    ic:SetSize(46, 46)
    ic:SetPoint("TOPLEFT", 14, -14)
    ic:SetTexture(iconPath)

    local t = MakeText(c, 16, accent, true)
    t:SetPoint("LEFT", ic, "RIGHT", 12, 4)
    t:SetWidth(w - 88)
    t:SetJustifyH("LEFT")
    t:SetText(title)

    local d = MakeText(c, 13, BLANCO, false)
    d:SetPoint("TOPLEFT", 14, -72)
    d:SetPoint("BOTTOMRIGHT", -14, 12)
    d:SetJustifyH("LEFT")
    d:SetJustifyV("TOP")
    d:SetSpacing(3)
    if d.SetWordWrap then d:SetWordWrap(true) end
    d:SetText(desc)
    return c
end

local function MakeTipBar(parent, text)
    local tip = CreateFrame("Frame", nil, parent)
    tip:SetPoint("BOTTOMLEFT", 6, 4)
    tip:SetPoint("BOTTOMRIGHT", -6, 4)
    tip:SetHeight(46)
    StyleCard(tip, 0.12, 0.10, 0.06, 0.92, 0.72, 0.56, 0.24, 0.85)
    local tipTxt = MakeText(tip, 13, ORO_CLARO, false)
    tipTxt:SetPoint("LEFT", 14, 0)
    tipTxt:SetPoint("RIGHT", -14, 0)
    tipTxt:SetJustifyH("CENTER")
    tipTxt:SetText(text)
    return tip
end

local STEP_HEADERS = {
    { "Bienvenido a CaprimedinaUI", "Elige cómo quieres empezar (esta ventana sale solo la primera vez)" },
    { "Instantáneo vs Requiere recarga", "Cómo se aplican los cambios antes de ver cada módulo" },
    { "Módulos principales (1 de 2)", "Mochila y Banco, Interfaz UI y Chat" },
    { "Módulos principales (2 de 2)", "Teclado Virtual, Click Inteligente y Mapa Recolección" },
    { "Apariencia y Feedback Táctil", "Ventanas Grandes, Escala UI y Feedback Táctil" },
    { "Ventanas personalizadas (1 de 2)", "Recetas y Oficios, Correo y Casa de Subastas" },
    { "Ventanas personalizadas (2 de 2)", "Diálogos y Misiones, Comerciante y Auto-aceptar Botín" },
    { "Modo Edición y herramientas", "Acomoda barras, D-Pad, atajos y escala con el dedo" },
    { "Puente con Winlator", "Cómo se sincronizan el joystick y el botón Saltar automáticamente" },
    { "Resumen y comandos útiles", "Todo lo que necesitas recordar para empezar a jugar" },
}

local curStep = 1
local dots = {}
local btnPrev, btnNext, btnSkip

local function UpdateStepUI()
    for i, p in ipairs(pages) do
        if i == curStep then p:Show() else p:Hide() end
    end
    stepBadge:SetText(string.format("Paso %d / %d", curStep, TOTAL_STEPS))
    for i, d in ipairs(dots) do
        if i == curStep then
            d:SetVertexColor(1.00, 0.82, 0.30, 1)
            d:SetSize(14, 14)
        elseif i < curStep then
            d:SetVertexColor(0.35, 0.85, 0.45, 0.9)
            d:SetSize(10, 10)
        else
            d:SetVertexColor(0.45, 0.44, 0.42, 0.7)
            d:SetSize(10, 10)
        end
    end

    if curStep <= 1 then btnPrev:Hide() else btnPrev:Show() end
    if curStep >= TOTAL_STEPS then
        btnNext.txt:SetText("¡Empezar a jugar!")
    else
        btnNext.txt:SetText("Siguiente  >")
    end

    local h = STEP_HEADERS[curStep]
    if h then
        hdrTitle:SetText(h[1])
        hdrSub:SetText(h[2])
    end
end

-- ---- PASO 1: Eleccion de modo (CaprimedinaUI vs Blizzard) ----
do
    local p = NewPage()

    local intro = MakeText(p, 15, BLANCO, false)
    intro:SetPoint("TOPLEFT", 10, -8)
    intro:SetPoint("TOPRIGHT", -10, -8)
    intro:SetJustifyH("CENTER")
    intro:SetText("Antes de jugar, elige qué interfaz quieres usar en esta cuenta.\nPodrás cambiarla más adelante en cualquier momento escribiendo |cffffd24d/capri|r.")

    local cardCapri = CreateFrame("Frame", nil, p)
    cardCapri:SetSize(430, 304)
    cardCapri:SetPoint("TOPLEFT", 6, -68)
    StyleCard(cardCapri, 0.13, 0.10, 0.05, 0.97, 0.98, 0.78, 0.28, 1.0)

    local ic1 = cardCapri:CreateTexture(nil, "ARTWORK")
    ic1:SetSize(56, 56)
    ic1:SetPoint("TOP", 0, -20)
    ic1:SetTexture("Interface\\Icons\\Spell_Holy_MagicalSentry")

    local t1 = MakeText(cardCapri, 20, ORO_CLARO, true)
    t1:SetPoint("TOP", ic1, "BOTTOM", 0, -10)
    t1:SetText("Usar CaprimedinaUI")

    local tag1 = MakeText(cardCapri, 12, VERDE, true)
    tag1:SetPoint("TOP", t1, "BOTTOM", 0, -4)
    tag1:SetText("RECOMENDADO PARA TÁCTIL / WINLATOR")

    local d1 = MakeText(cardCapri, 14, BLANCO, false)
    d1:SetPoint("TOPLEFT", 22, -138)
    d1:SetPoint("TOPRIGHT", -22, -138)
    d1:SetJustifyH("LEFT")
    d1:SetSpacing(3)
    d1:SetText("• Todos los módulos táctiles activados.\n• Barras, mochila, banco y chat optimizados.\n• Ventanas grandes, teclado táctil y D-Pad.\n• Porcentajes de vida y mapa de recolección.")

    local bCapri = CreateFrame("Button", nil, cardCapri)
    bCapri:SetSize(360, 54)
    bCapri:SetPoint("BOTTOM", 0, 18)
    StyleButton(bCapri, true)
    local bCapriTxt = MakeText(bCapri, 16, ORO_CLARO, true)
    bCapriTxt:SetPoint("CENTER", 0, 0)
    bCapriTxt:SetText("Activar todo y ver módulos")
    bCapri:SetScript("OnClick", function()
        local reloadNeeded = ActivarTodosLosModulos()
        if reloadNeeded then
            if C.Print then C.Print("Módulos activados. Recargando interfaz...") end
            if type(ReloadUI) == "function" then ReloadUI() end
            return
        end
        curStep = 2
        UpdateStepUI()
    end)

    local cardBlizz = CreateFrame("Frame", nil, p)
    cardBlizz:SetSize(430, 304)
    cardBlizz:SetPoint("TOPRIGHT", -6, -68)
    StyleCard(cardBlizz, 0.08, 0.09, 0.12, 0.97, 0.45, 0.62, 0.88, 0.95)

    local ic2 = cardBlizz:CreateTexture(nil, "ARTWORK")
    ic2:SetSize(56, 56)
    ic2:SetPoint("TOP", 0, -20)
    ic2:SetTexture("Interface\\Icons\\INV_Misc_Gear_01")

    local t2 = MakeText(cardBlizz, 20, AZUL, true)
    t2:SetPoint("TOP", ic2, "BOTTOM", 0, -10)
    t2:SetText("Interfaz de Blizzard")

    local tag2 = MakeText(cardBlizz, 12, GRIS, true)
    tag2:SetPoint("TOP", t2, "BOTTOM", 0, -4)
    tag2:SetText("EMPEZAR CON TODO APAGADO")

    local d2 = MakeText(cardBlizz, 14, BLANCO, false)
    d2:SetPoint("TOPLEFT", 22, -138)
    d2:SetPoint("TOPRIGHT", -22, -138)
    d2:SetJustifyH("LEFT")
    d2:SetSpacing(3)
    d2:SetText("• Apaga todos los módulos y recarga la UI.\n• Conserva la interfaz original de WoW 3.3.5.\n• No volverá a salir esta ventana.\n• Podrás encender módulos con /capri.")

    local bBlizz = CreateFrame("Button", nil, cardBlizz)
    bBlizz:SetSize(360, 54)
    bBlizz:SetPoint("BOTTOM", 0, 18)
    StyleButton(bBlizz, false)
    bBlizz._bg = { 0.12, 0.18, 0.28, 0.96 }
    bBlizz._bgH = { 0.18, 0.28, 0.42, 1.00 }
    bBlizz._br = { 0.46, 0.72, 1.00, 0.95 }
    bBlizz:SetBackdropColor(unpack(bBlizz._bg))
    bBlizz:SetBackdropBorderColor(unpack(bBlizz._br))
    local bBlizzTxt = MakeText(bBlizz, 16, BLANCO, true)
    bBlizzTxt:SetPoint("CENTER", 0, 0)
    bBlizzTxt:SetText("Usar Blizzard (recargar UI)")
    bBlizz:SetScript("OnClick", function()
        ElegirModoBlizzard()
    end)

    MakeTipBar(p, "¿Ya conoces el addon? Pulsa \"Saltar\" abajo para cerrar y jugar directo.")
end

-- ---- PASO 2: Instantaneo vs Requiere recarga ----
do
    local p = NewPage()

    MakeInfoCard(p, 6, -12, 430, 342, "Interface\\Icons\\Spell_Nature_Swiftness",
        "INSTANTÁNEO\n|cff4ce673SE APLICA AL MOMENTO|r",
        "Cuando enciendes o apagas uno de estos módulos en |cffffd24d/capri|r, el cambio ocurre |cff4ce673de inmediato|r sin recargar la pantalla:\n\n• Mapa Recolección\n• Ventanas Grandes\n• Escala UI\n• Feedback Táctil\n• Recetas y Oficios, Correo y Casa de Subastas\n• Diálogos y Misiones, Comerciante\n• Auto-aceptar Botín",
        VERDE)

    MakeInfoCard(p, 448, -12, 430, 342, "Interface\\Icons\\INV_Misc_PocketWatch_01",
        "REQUIERE RECARGA\n|cffffb847NECESITA RECARGAR UI|r",
        "Estos módulos cambian partes base de WoW 3.3.5. Al cambiarlos aparecerá el aviso para pulsar |cffffd24dRecargar UI|r (no se aplican por completo hasta recargar):\n\n• Mochila y Banco\n• Interfaz UI (Barras de acción)\n• Chat\n• Teclado Virtual\n• Click Inteligente",
        AMBAR)

    MakeTipBar(p, "Consejo: puedes cambiar varios módulos seguidos y pulsar \"Recargar UI\" una sola vez al final.")
end

-- ---- PASO 3: Modulos principales 1/2 (3 tarjetas) ----
do
    local p = NewPage()
    local cw, ch = 282, 342
    local gap = 14

    MakeInfoCard(p, 6, -12, cw, ch, "Interface\\Icons\\Inv_box_02",
        "Mochila y Banco\n|cffffb847REQUIERE RECARGA|r",
        "Une todas tus bolsas y el banco en una sola ventana táctil.\n\nDivide los botones arriba y abajo para moverla fácil:\n• Ajustes y cerrar arriba.\n• Profesiones, Bolsas, Vestuario, Llavero y Desencantar abajo.",
        AMBAR)

    MakeInfoCard(p, 6 + cw + gap, -12, cw, ch, "Interface\\Icons\\INV_Misc_Gear_02",
        "Interfaz UI (Barras)\n|cffffb847REQUIERE RECARGA|r",
        "Reemplaza las barras de acción por botones grandes (circulares o cuadrados), D-Pad y selector desplegable de 6 barras.\n\nCuando un objetivo está muy lejos, todo el ícono del poder se tiñe en rojo para avisarte al instante.",
        AMBAR)

    MakeInfoCard(p, 6 + (cw + gap) * 2, -12, cw, ch, "Interface\\Icons\\INV_Letter_01",
        "Chat\n|cffffb847REQUIERE RECARGA|r",
        "Adapta la ventana de chat para pantalla táctil.\n\n• Más fácil de leer y ampliar.\n• Permite tocar campos de texto y pestañas sin bloquear otros menús.\n• Ideal para jugar cómodo en Winlator.",
        AMBAR)

    MakeTipBar(p, "Estos 3 módulos requieren pulsar \"Recargar UI\" en /capri para aplicarse.")
end

-- ---- PASO 4: Modulos principales 2/2 (3 tarjetas) ----
do
    local p = NewPage()
    local cw, ch = 282, 342
    local gap = 14

    MakeInfoCard(p, 6, -12, cw, ch, "Interface\\Icons\\INV_Scroll_03",
        "Teclado Virtual\n|cffffb847REQUIERE RECARGA|r",
        "Muestra un teclado en pantalla pensado para Android/Winlator cuando tocas un campo de texto (chat, buscar, correo, quién, etc.).\n\nSe coloca automáticamente para no tapar lo que estás escribiendo.",
        AMBAR)

    MakeInfoCard(p, 6 + cw + gap, -12, cw, ch, "Interface\\Icons\\INV_Sword_04",
        "Click Inteligente\n|cffffb847REQUIERE RECARGA|r",
        "Facilita interactuar, atacar y seleccionar objetivos mediante toque directo en pantalla.\n\nTambién ajusta la cámara automáticamente al moverte o entrar en combate. Configurable desde /capri.",
        AMBAR)

    MakeInfoCard(p, 6 + (cw + gap) * 2, -12, cw, ch, "Interface\\Icons\\Trade_Mining",
        "Mapa Recolección\n|cff4ce673INSTANTÁNEO|r",
        "Guarda menas, plantas y peces en el mapa del mundo con el ícono del material.\n\nEn el minimapa muestra un círculo rojo vacío para ver el punto real dentro. Con CaprimedinaUI_Data se separa por servidor.",
        VERDE)

    MakeTipBar(p, "Teclado y Click Inteligente requieren recargar UI; Mapa Recolección es instantáneo.")
end

-- ---- PASO 5: Apariencia y Feedback (3 tarjetas) ----
do
    local p = NewPage()
    local cw, ch = 282, 342
    local gap = 14

    MakeInfoCard(p, 6, -12, cw, ch, "Interface\\Icons\\INV_Misc_Spyglass_03",
        "Ventanas Grandes\n|cff4ce673INSTANTÁNEO|r",
        "Agranda los menús, listas y avisos nativos de Blizzard (talentos, amigos, hechizos, personaje, etc.) para que sean fáciles de pulsar con el dedo.\n\nIdeal si ves los textos o botones de WoW demasiado pequeños en Android/Winlator.",
        VERDE)

    MakeInfoCard(p, 6 + cw + gap, -12, cw, ch, "Interface\\Icons\\INV_Misc_Gear_01",
        "Escala UI\n|cff4ce673INSTANTÁNEO|r",
        "Permite ajustar el tamaño global de toda la interfaz según la resolución de tu teléfono o tablet.\n\nPuedes abrir su barra deslizadora desde el botón \"Ajustar Escala\" dentro de /capri.",
        ORO_CLARO)

    MakeInfoCard(p, 6 + (cw + gap) * 2, -12, cw, ch, "Interface\\Icons\\Spell_Holy_MagicalSentry",
        "Feedback Táctil\n|cff4ce673INSTANTÁNEO|r",
        "Avisa en pantalla cuando:\n• Se activa un proc importante.\n• Tu vida está baja.\n• Una habilidad sale de cooldown.\n• Tienes un ítem de misión usable.\n\nAdemás muestra % de vida en combate en ti, tu objetivo y el grupo (blanco, amarillo y rojo).",
        AZUL)

    MakeTipBar(p, "Estos 3 módulos se activan o apagan al instante desde /capri sin necesidad de recargar.")
end

-- ---- PASO 6: Ventanas personalizadas 1/2 (3 tarjetas) ----
do
    local p = NewPage()
    local cw, ch = 282, 342
    local gap = 14

    MakeInfoCard(p, 6, -12, cw, ch, "Interface\\Icons\\Trade_BlackSmithing",
        "Recetas y Oficios\n|cff4ce673INSTANTÁNEO|r",
        "Reemplaza la ventana de profesiones por un panel táctil grande para cocina, alquimia, herrería, sastrería y el resto de oficios.\n\nIncluye buscador y botones cómodos para fabricar con el dedo.",
        VERDE)

    MakeInfoCard(p, 6 + cw + gap, -12, cw, ch, "Interface\\Icons\\INV_Letter_15",
        "Correo\n|cff4ce673INSTANTÁNEO|r",
        "Buzón rápido con texto grande para leer mensajes, recoger objetos u oro y enviar correo.\n\nEvita tener que acertar a los botones diminutos del correo original.",
        VERDE)

    MakeInfoCard(p, 6 + (cw + gap) * 2, -12, cw, ch, "Interface\\Icons\\INV_Misc_Coin_02",
        "Casa de Subastas\n|cff4ce673INSTANTÁNEO|r",
        "Interfaz táctil para buscar objetos, filtrar precios, comprar y publicar subastas de forma mucho más rápida y clara en pantalla pequeña.",
        VERDE)

    MakeTipBar(p, "Estas 3 ventanas se aplican al instante. Puedes apagar cualquiera si prefieres la de Blizzard.")
end

-- ---- PASO 7: Ventanas personalizadas 2/2 (3 tarjetas) ----
do
    local p = NewPage()
    local cw, ch = 282, 342
    local gap = 14

    MakeInfoCard(p, 6, -12, cw, ch, "Interface\\Icons\\INV_Misc_Book_09",
        "Diálogos y Misiones\n|cff4ce673INSTANTÁNEO|r",
        "Muestra los textos de los NPC en tamaño grande y botones enormes para hablar, aceptar y entregar misiones con un solo toque.",
        VERDE)

    MakeInfoCard(p, 6 + cw + gap, -12, cw, ch, "Interface\\Icons\\INV_Misc_Coin_01",
        "Comerciante\n|cff4ce673INSTANTÁNEO|r",
        "Ventana táctil grande para comprar, vender basura y reparar todo tu equipo rápidamente al hablar con cualquier vendedor.",
        VERDE)

    MakeInfoCard(p, 6 + (cw + gap) * 2, -12, cw, ch, "Interface\\Icons\\INV_Box_01",
        "Auto-aceptar Botín\n|cff4ce673INSTANTÁNEO|r",
        "Acepta automáticamente las ventanas de confirmación al recoger objetos que se ligan al cogerlos.\n\nAhorra toques repetidos en mazmorras y bandas.",
        VERDE)

    MakeTipBar(p, "Todas las ventanas personalizadas son instantáneas: cámbialas cuando quieras desde /capri.")
end

-- ---- PASO 8: Modo Edicion y accesos directos ----
do
    local p = NewPage()

    MakeInfoCard(p, 6, -12, 430, 342, "Interface\\Icons\\INV_Misc_Gear_02",
        "Editar Barras y Controles",
        "Desde |cffffd24d/capri → Editar Barras|r activas el Modo Edición para arrastrar con el dedo:\n\n• Las 6 barras de acción.\n• El D-Pad y botones táctiles.\n• El botón desplegable |cffffd24dBarras (1 a 6)|r para cambiar la barra principal.\n• Alertas de Feedback y botón de misión.\n\nHaz clic/toque derecho sobre una barra para abrir su menú grande: tamaño, forma |cffffd24dcircular o cuadrada|r, curva e invertir.",
        ORO_CLARO)

    MakeInfoCard(p, 448, -12, 430, 342, "Interface\\Icons\\INV_Misc_Key_14",
        "Otras herramientas en /capri",
        "• |cffffd24dAsignar Teclas:|r configura atajos tocando directamente el botón de la barra.\n\n• |cffffd24dAjustar Escala:|r abre el control deslizante para agrandar o encoger toda la UI.\n\n• |cffffd24dConfigurar SmartClick:|r ajusta el toque directo y la cámara automática.\n\n• |cffff6655Todo OFF (Blizzard):|r apaga todo si quieres volver a la interfaz original de WoW 3.3.5.",
        VERDE)

    MakeTipBar(p, "El selector de 6 barras te permite cambiar de barra principal al instante sin usar atajos de teclado.")
end

-- ---- PASO 9: Puente con Winlator ----
do
    local p = NewPage()

    MakeInfoCard(p, 6, -12, 430, 342, "Interface\\Icons\\Spell_Arcane_PortalDalaran",
        "¿Qué es el Puente con Winlator?",
        "La pequeña tira de píxeles de colores en la esquina superior izquierda es el |cffffd24dpuente automático|r entre CaprimedinaUI y |cffffd24dWinlator 11.3|r.\n\nWinlator la lee en tiempo real para detectar:\n• Si CaprimedinaUI está activo.\n• Si estás en |cffffd24dModo Edición|r.\n• Si tienes abierto el teclado virtual.\n• Si alguna ventana o menú está tapando el joystick o el botón de saltar.",
        AZUL)

    MakeInfoCard(p, 448, -12, 430, 342, "Interface\\Icons\\INV_Misc_Gear_02",
        "Qué controla automáticamente",
        "• Sincroniza la posición y el tamaño del |cffffd24dJoystick visual|r (movimiento WQSE) y del botón |cffffd24dSaltar|r (Espacio) sin crear perfiles a mano.\n\n• Se pausa al abrir menús, mochila, chat o Modo Edición para evitar toques accidentales.\n\n• Comandos: |cffffd24d/capribridge|r (on/off), |cffffd24d/capribridge debug|r (ver cajas) y |cffffd24d/capribridge info|r.",
        VERDE)

    MakeTipBar(p, "Consejo: no tapes la esquina superior izquierda para que Winlator lea siempre el puente.")
end

-- ---- PASO 10: Resumen y comandos utiles ----
do
    local p = NewPage()
    local cw, ch = 282, 342
    local gap = 14

    MakeInfoCard(p, 6, -12, cw, ch, "Interface\\Icons\\INV_Misc_Gear_01",
        "Comandos principales",
        "• |cffffd24d/capri|r — Abre el menú principal de todos los módulos.\n\n• |cffffd24d/capritutorial|r — Vuelve a abrir esta guía cuando quieras.\n\n• |cffffd24d/feedback|r — Muestra alertas de prueba para ubicarlas.\n\n• |cffffd24d/recolectar|r — Controla filtros (menas, plantas, peces, mapa, minimapa).",
        ORO_CLARO)

    MakeInfoCard(p, 6 + cw + gap, -12, cw, ch, "Interface\\Icons\\Trade_Mining",
        "Base compartida por servidor",
        "Con el addon |cffffd24dCaprimedinaUI_Data|r:\n\n• Cada servidor (Thalassa/NaerZone, Aura, etc.) tiene su propia lista de recursos.\n• Usa |cffffd24d/recolectar db|r para ver el estado y versión.\n• Usa |cffffd24dactualizar_base.bat|r dentro de CaprimedinaUI_Data para fusionar y compartir con amigos.",
        AZUL)

    MakeInfoCard(p, 6 + (cw + gap) * 2, -12, cw, ch, "Interface\\Icons\\INV_Misc_PocketWatch_01",
        "Todo listo para jugar",
        "• Tu elección de interfaz y este tutorial ya quedaron guardados para tu cuenta.\n\n• No volverá a abrirse solo al iniciar sesión.\n\n• Desde el botón |cffffd24dVer tutorial|r en la parte inferior de /capri puedes repasarlo siempre que necesites.",
        VERDE)

    MakeTipBar(p, "Pulsa \"¡Empezar a jugar!\" para cerrar esta guía. ¡Buen juego!")
end

-- Pie con botones grandes para dedo
local footer = CreateFrame("Frame", nil, frame)
footer:SetPoint("BOTTOMLEFT", 16, 14)
footer:SetPoint("BOTTOMRIGHT", -16, 14)
footer:SetHeight(56)
StyleCard(footer, 0.10, 0.08, 0.05, 0.95, 0.65, 0.52, 0.24, 0.85)

btnSkip = CreateFrame("Button", nil, footer)
btnSkip:SetSize(150, 42)
btnSkip:SetPoint("LEFT", 10, 0)
StyleButton(btnSkip, false)
local skipTxt = MakeText(btnSkip, 15, GRIS, true)
skipTxt:SetPoint("CENTER", 0, 0)
skipTxt:SetText("Saltar")
btnSkip:SetScript("OnClick", function()
    EnsureDB().tutorialDone = true
    frame:Hide()
    if C.Print then
        C.Print("Tutorial omitido. Usa /capri para configurar o /capritutorial para verlo después.")
    end
end)

-- Puntos de progreso
local dotsWrap = CreateFrame("Frame", nil, footer)
dotsWrap:SetSize(TOTAL_STEPS * 24, 20)
dotsWrap:SetPoint("CENTER", 0, 0)
for i = 1, TOTAL_STEPS do
    local d = dotsWrap:CreateTexture(nil, "OVERLAY")
    d:SetTexture((C.tex and C.tex.disc) or "Interface\\AddOns\\CaprimedinaUI\\texturas\\disc")
    d:SetSize(10, 10)
    d:SetPoint("CENTER", dotsWrap, "LEFT", ((i - 1) * 24) + 12, 0)
    dots[i] = d
end

btnNext = CreateFrame("Button", nil, footer)
btnNext:SetSize(210, 42)
btnNext:SetPoint("RIGHT", -10, 0)
StyleButton(btnNext, true)
btnNext.txt = MakeText(btnNext, 15, ORO_CLARO, true)
btnNext.txt:SetPoint("CENTER", 0, 0)
btnNext.txt:SetText("Siguiente  >")
btnNext:SetScript("OnClick", function()
    if curStep >= TOTAL_STEPS then
        EnsureDB().tutorialDone = true
        frame:Hide()
        if C.Print then
            C.Print("¡Listo! Usa /capri cuando quieras ajustar módulos o /capritutorial para repetir la guía.")
        end
    else
        if curStep == 1 then
            EnsureDB().tutorialDone = true
        end
        curStep = curStep + 1
        UpdateStepUI()
    end
end)

btnPrev = CreateFrame("Button", nil, footer)
btnPrev:SetSize(150, 42)
btnPrev:SetPoint("RIGHT", btnNext, "LEFT", -10, 0)
StyleButton(btnPrev, false)
local prevTxt = MakeText(btnPrev, 15, BLANCO, true)
prevTxt:SetPoint("CENTER", 0, 0)
prevTxt:SetText("<  Anterior")
btnPrev:SetScript("OnClick", function()
    if curStep > 1 then
        curStep = curStep - 1
        UpdateStepUI()
    end
end)

frame:SetScript("OnShow", function(self)
    local sw = (UIParent and UIParent.GetWidth and UIParent:GetWidth()) or (GetScreenWidth and GetScreenWidth()) or 1280
    local sh = (UIParent and UIParent.GetHeight and UIParent:GetHeight()) or (GetScreenHeight and GetScreenHeight()) or 768
    local esc = math.min(1, (sw * 0.94) / W, (sh * 0.92) / H)
    self:SetScale(math.max(0.55, esc))
    self:Raise()
    UpdateStepUI()
end)

function C.AbrirTutorial(step)
    if InCombatLockdown and InCombatLockdown() then
        if C.Print then C.Print("Sal de combate para abrir el tutorial.") end
        return
    end
    curStep = (type(step) == "number" and step >= 1 and step <= TOTAL_STEPS) and step or 1
    frame:Show()
end

-- Auto-apertura solo la primera vez en la cuenta
local pendingAutoOpen = false
local ev = CreateFrame("Frame")
ev:RegisterEvent("PLAYER_ENTERING_WORLD")
ev:RegisterEvent("PLAYER_REGEN_ENABLED")

local function TryAutoOpenTutorial()
    local db = EnsureDB()
    if db.tutorialDone then
        pendingAutoOpen = false
        return
    end
    if InCombatLockdown and InCombatLockdown() then
        pendingAutoOpen = true
        return
    end
    pendingAutoOpen = false
    C.AbrirTutorial(1)
end

ev:SetScript("OnEvent", function(_, event)
    if event == "PLAYER_ENTERING_WORLD" then
        if not EnsureDB().tutorialDone then
            if C.After then
                C.After(0.8, TryAutoOpenTutorial)
            else
                TryAutoOpenTutorial()
            end
        end
    elseif event == "PLAYER_REGEN_ENABLED" and pendingAutoOpen then
        TryAutoOpenTutorial()
    end
end)

SLASH_CAPRITUTORIAL1 = "/capritutorial"
SLASH_CAPRITUTORIAL2 = "/tutorial"
SlashCmdList["CAPRITUTORIAL"] = function()
    C.AbrirTutorial(1)
end
