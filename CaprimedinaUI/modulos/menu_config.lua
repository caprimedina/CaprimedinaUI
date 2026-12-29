local _G = _G or getfenv(0)
local unpack = _G.unpack or (_G.table and _G.table.unpack)
local C = _G.CapriUI or {}

local M = C.BAG_MEDIA
local CrearBorde9 = C.CrearBorde9
local ColocarBorde9 = C.ColocarBorde9
local SetOutlineFont = C.SetOutlineFont

local W, H = 1280, 784
local HEADER_H = 64
local CARD_X = 16
local CARD_GAP = 12
local CARD_W = math.floor((W - (CARD_X * 2) - CARD_GAP) / 2)
local LEFT_CARD_X = CARD_X
local RIGHT_CARD_X = CARD_X + CARD_W + CARD_GAP
local INNER_PAD = 10
local COL_GAP = 8
local COL_W = math.floor((CARD_W - (INNER_PAD * 2) - COL_GAP) / 2)
local COL1_X = INNER_PAD
local COL2_X = INNER_PAD + COL_W + COL_GAP
local BTN_H = 74
local ROW_H = 84
local CARD_START_Y = -46
local CARD_TOP_H = 302
local CARD_BOT_H = 302
local FOOTER_H = 64
local EDGE_PX = 2

local ORO = { 0.94, 0.78, 0.40 }
local ORO_CLARO = { 1.00, 0.93, 0.70 }
local TEXTO = { 0.98, 0.96, 0.90 }
local TEXTO_OFF = { 0.80, 0.78, 0.74 }
local DESC = { 0.84, 0.80, 0.72 }
local SUAVE = { 0.86, 0.82, 0.74 }
local VERDE = { 0.45, 0.96, 0.48 }
local ROJO = { 1.00, 0.46, 0.46 }
local AMBAR = { 1.00, 0.82, 0.35 }

local function AplicarMarco(f, br, bg, bb, ba, fr, fg, fb, fa)
    if not f or not f.SetBackdrop then return end
    f:SetBackdrop({
        bgFile = "Interface\\ChatFrame\\ChatFrameBackground",
        edgeFile = "Interface\\Buttons\\WHITE8X8",
        tile = false,
        edgeSize = EDGE_PX,
        insets = { left = EDGE_PX, right = EDGE_PX, top = EDGE_PX, bottom = EDGE_PX },
    })
    f:SetBackdropColor(fr or 0.025, fg or 0.018, fb or 0.012, fa or 0.95)
    f._marcoColor = { br or 0.56, bg or 0.42, bb or 0.20, ba or 0.98 }
    f:SetBackdropBorderColor(unpack(f._marcoColor))
end

local function ColorearMarco(f, r, g, b, a)
    if not f then return end
    f._marcoColor = { r, g, b, a or 0.98 }
    if f.SetBackdropBorderColor then
        f:SetBackdropBorderColor(r, g, b, a or 0.98)
    end
end

local function CrearTexto(parent, tam, color, conContorno)
    local fs = parent:CreateFontString(nil, "OVERLAY")
    if conContorno then
        if SetOutlineFont then
            SetOutlineFont(fs, tam)
        else
            fs:SetFont("Fonts\\FRIZQT__.TTF", tam, "OUTLINE")
        end
    else
        fs:SetFont("Fonts\\FRIZQT__.TTF", tam)
    end
    fs:SetShadowOffset(1, -1)
    fs:SetShadowColor(0, 0, 0, 0.95)
    fs:SetTextColor(unpack(color or TEXTO))
    return fs
end

local function AplicarEstiloBoton(b, primario)
    local br = primario and 0.90 or 0.58
    local bg = primario and 0.74 or 0.45
    local bb = primario and 0.36 or 0.22
    b.defaultColor = primario and { 0.24, 0.16, 0.08, 0.96 } or { 0.09, 0.07, 0.05, 0.96 }
    AplicarMarco(
        b,
        br,
        bg,
        bb,
        0.98,
        b.defaultColor[1],
        b.defaultColor[2],
        b.defaultColor[3],
        b.defaultColor[4]
    )

    b:SetScript("OnEnter", function(self)
        local c = self.hoverColor or { 0.16, 0.12, 0.08, 0.98 }
        self:SetBackdropColor(unpack(c))
        local mc = self._marcoColor
        if mc and self.SetBackdropBorderColor then
            self:SetBackdropBorderColor(math.min(1, mc[1] + 0.14), math.min(1, mc[2] + 0.14), math.min(1, mc[3] + 0.10), 1)
        end
    end)
    b:SetScript("OnLeave", function(self)
        self:SetBackdropColor(unpack(self.defaultColor or { 0.09, 0.07, 0.05, 0.96 }))
        local mc = self._marcoColor
        if mc and self.SetBackdropBorderColor then
            self:SetBackdropBorderColor(unpack(mc))
        end
    end)
    b:SetScript("OnMouseDown", function(self)
        self:SetBackdropColor(0.24, 0.18, 0.10, 0.98)
    end)
    b:SetScript("OnMouseUp", function(self)
        if self:IsMouseOver() then
            local c = self.hoverColor or { 0.16, 0.12, 0.08, 0.98 }
            self:SetBackdropColor(unpack(c))
            local mc = self._marcoColor
            if mc and self.SetBackdropBorderColor then
                self:SetBackdropBorderColor(math.min(1, mc[1] + 0.14), math.min(1, mc[2] + 0.14), math.min(1, mc[3] + 0.10), 1)
            end
        else
            self:SetBackdropColor(unpack(self.defaultColor or { 0.09, 0.07, 0.05, 0.96 }))
            local mc = self._marcoColor
            if mc and self.SetBackdropBorderColor then
                self:SetBackdropBorderColor(unpack(mc))
            end
        end
    end)

    local hl = b:CreateTexture(nil, "HIGHLIGHT")
    hl:SetPoint("TOPLEFT", EDGE_PX, -EDGE_PX)
    hl:SetPoint("BOTTOMRIGHT", -EDGE_PX, EDGE_PX)
    hl:SetTexture("Interface\\Buttons\\WHITE8X8")
    hl:SetVertexColor(1, 0.88, 0.50, 0.08)
end

local function CrearIconoCaja(parent, tam, ruta, xOffset)
    local icoBox = CreateFrame("Frame", nil, parent)
    icoBox:SetSize(tam, tam)
    icoBox:SetPoint("LEFT", xOffset or 7, 0)
    AplicarMarco(icoBox, 0.72, 0.56, 0.26, 0.98, 0.04, 0.03, 0.02, 1)

    local ico = icoBox:CreateTexture(nil, "ARTWORK")
    ico:SetPoint("TOPLEFT", EDGE_PX, -EDGE_PX)
    ico:SetPoint("BOTTOMRIGHT", -EDGE_PX, EDGE_PX)
    ico:SetTexture(ruta or "Interface\\Icons\\INV_Misc_Gear_02")
    ico:SetTexCoord(0.08, 0.92, 0.08, 0.92)
    icoBox.ico = ico
    return icoBox
end

local ConfigMenu = CreateFrame("Frame", "CapriMasterConfigMenu", UIParent)
ConfigMenu:SetSize(W, H)
ConfigMenu:SetPoint("CENTER", UIParent, "CENTER", 0, 0)
ConfigMenu:SetFrameStrata("DIALOG")
ConfigMenu:SetFrameLevel(105)
ConfigMenu:SetToplevel(true)
ConfigMenu:SetClampedToScreen(true)
ConfigMenu:SetMovable(true)
ConfigMenu:EnableMouse(true)
ConfigMenu:Hide()

if type(UISpecialFrames) == "table" then
    local existe = false
    for _, nombre in ipairs(UISpecialFrames) do
        if nombre == "CapriMasterConfigMenu" then
            existe = true
            break
        end
    end
    if not existe then
        table.insert(UISpecialFrames, "CapriMasterConfigMenu")
    end
end

local function TraerAlFrente()
    if type(C.AlFrente) == "function" then
        C.AlFrente(ConfigMenu)
    elseif ConfigMenu.Raise then
        pcall(ConfigMenu.Raise, ConfigMenu)
    end
end

if M and CrearBorde9 and ColocarBorde9 then
    ConfigMenu:SetBackdrop({ bgFile = M .. "bolsa_cuerpo", tile = true, tileSize = 128 })
    ConfigMenu:SetBackdropColor(1, 1, 1, 1)
    local borde = CrearBorde9(ConfigMenu, M .. "bolsa_borde", 128, 32)
    ColocarBorde9(borde, W, H, 32)

    if C.media then
        local posiciones = {
            { 10, -10 },
            { W - 20, -10 },
            { 10, -(H - 20) },
            { W - 20, -(H - 20) },
        }
        for _, pos in ipairs(posiciones) do
            local r = ConfigMenu:CreateTexture(nil, "OVERLAY")
            r:SetTexture(C.media .. "remache")
            r:SetSize(11, 11)
            r:SetPoint("TOPLEFT", pos[1], pos[2])
        end
    end
elseif C.StyleWindow then
    C.StyleWindow(ConfigMenu)
end

local banda = CreateFrame("Frame", nil, ConfigMenu)
banda:SetPoint("TOPLEFT", 2, 0)
banda:SetSize(W - 4, HEADER_H)
banda:SetFrameLevel(ConfigMenu:GetFrameLevel() + 1)
banda:EnableMouse(true)
banda:RegisterForDrag("LeftButton")

if M and CrearBorde9 and ColocarBorde9 then
    banda:SetBackdrop({ bgFile = M .. "bolsa_solapa_cuerpo", tile = true, tileSize = 128 })
    banda:SetBackdropColor(1, 1, 1, 1)
    local bordeBanda = CrearBorde9(banda, M .. "bolsa_solapa_borde", 64, 16)
    ColocarBorde9(bordeBanda, W - 4, HEADER_H, 16)
end

banda:SetScript("OnMouseDown", TraerAlFrente)
banda:SetScript("OnDragStart", function()
    TraerAlFrente()
    ConfigMenu:StartMoving()
end)
banda:SetScript("OnDragStop", function()
    ConfigMenu:StopMovingOrSizing()
    if type(CaprimedinaUIDB) ~= "table" then
        CaprimedinaUIDB = {}
    end
    local p, _, rp, x, y = ConfigMenu:GetPoint()
    CaprimedinaUIDB.configPos = { p = p, rp = rp, x = x, y = y }
end)

local iconoFrame = CreateFrame("Frame", nil, banda)
iconoFrame:SetSize(44, 44)
iconoFrame:SetPoint("LEFT", 16, 0)
AplicarMarco(iconoFrame, 0.84, 0.68, 0.30, 0.98, 0.05, 0.04, 0.03, 1)
local icono = iconoFrame:CreateTexture(nil, "ARTWORK")
icono:SetPoint("TOPLEFT", EDGE_PX, -EDGE_PX)
icono:SetPoint("BOTTOMRIGHT", -EDGE_PX, EDGE_PX)
icono:SetTexture("Interface\\Icons\\Trade_Engineering")
icono:SetTexCoord(0.08, 0.92, 0.08, 0.92)

local menuTitle = CrearTexto(banda, 24, ORO_CLARO, true)
menuTitle:SetPoint("TOPLEFT", 72, -10)
menuTitle:SetText("Caprimedina UI")

local menuSub = CrearTexto(banda, 13, SUAVE, false)
menuSub:SetPoint("TOPLEFT", 72, -38)
menuSub:SetText("Panel de configuración y módulos táctiles")

local closeX = CreateFrame("Button", nil, banda)
closeX:SetSize(56, 48)
closeX:SetPoint("RIGHT", -12, 0)
closeX:SetFrameLevel(banda:GetFrameLevel() + 2)
AplicarEstiloBoton(closeX, true)
closeX.text = CrearTexto(closeX, 20, ORO_CLARO, true)
closeX.text:SetPoint("CENTER", 0, 0)
closeX.text:SetText("X")
closeX:SetScript("OnClick", function()
    ConfigMenu:Hide()
end)

local function CrearTarjetaSeccion(x, y, w, h, titulo, etiquetaTxt, etiquetaColor)
    local card = CreateFrame("Frame", nil, ConfigMenu)
    card:SetPoint("TOPLEFT", x, y)
    card:SetSize(w, h)
    AplicarMarco(card, 0.60, 0.46, 0.22, 0.96, 0.025, 0.018, 0.012, 0.94)

    local t = CrearTexto(card, 17, ORO_CLARO, true)
    t:SetPoint("TOPLEFT", INNER_PAD + 2, -9)
    t:SetText(titulo)

    if etiquetaTxt then
        local c = etiquetaColor or SUAVE
        local badge = CreateFrame("Frame", nil, card)
        badge:SetSize(166, 24)
        badge:SetPoint("TOPRIGHT", -INNER_PAD, -6)
        AplicarMarco(
            badge,
            c[1] * 0.85,
            c[2] * 0.85,
            c[3] * 0.85,
            0.96,
            c[1] * 0.16,
            c[2] * 0.16,
            c[3] * 0.16,
            0.96
        )

        local bTxt = CrearTexto(badge, 11, c, true)
        bTxt:SetPoint("CENTER", 0, 0)
        bTxt:SetText(etiquetaTxt)
    end

    local line = card:CreateTexture(nil, "ARTWORK")
    line:SetTexture("Interface\\Buttons\\WHITE8X8")
    line:SetPoint("TOPLEFT", INNER_PAD, -36)
    line:SetPoint("TOPRIGHT", -INNER_PAD, -36)
    line:SetHeight(2)
    line:SetVertexColor(0.62, 0.46, 0.22, 0.65)

    return card
end

local toggles = {}
local cambiosPendientes = false
local pie
local pieDot
local btnReload
local btnBlizzard

local function EnsureDB()
    if type(CaprimedinaUIDB) ~= "table" then
        CaprimedinaUIDB = {}
    end
    return CaprimedinaUIDB
end

local function AutoAceptarBotinLigado(slot)
    if not (CaprimedinaUIDB and CaprimedinaUIDB.autoAcceptBind) then return end
    if slot and type(ConfirmLootSlot) == "function" then
        pcall(ConfirmLootSlot, slot)
    end
    if type(StaticPopup_Hide) == "function" then
        pcall(StaticPopup_Hide, "LOOT_BIND")
    end
end

local lootBindEv = CreateFrame("Frame")
lootBindEv:RegisterEvent("LOOT_BIND_CONFIRM")
lootBindEv:SetScript("OnEvent", function(_, evento, slot)
    if evento == "LOOT_BIND_CONFIRM" then
        AutoAceptarBotinLigado(slot)
    end
end)

if type(hooksecurefunc) == "function" and type(StaticPopup_Show) == "function" then
    hooksecurefunc("StaticPopup_Show", function(which)
        if which == "LOOT_BIND" and CaprimedinaUIDB and CaprimedinaUIDB.autoAcceptBind then
            if type(StaticPopup_Hide) == "function" then
                pcall(StaticPopup_Hide, "LOOT_BIND")
            end
        end
    end)
end

local function MostrarPopupRecarga()
    StaticPopup_Show("CAPRI_RELOAD_UI")
    for i = 1, 4 do
        local p = _G["StaticPopup" .. i]
        if p and p:IsShown() then
            pcall(p.SetFrameStrata, p, "FULLSCREEN_DIALOG")
            pcall(p.Raise, p)
        end
    end
end

local function ActualizarBarraRecarga()
    if not pie or not btnReload then return end
    if cambiosPendientes then
        pie:SetText("Hay cambios pendientes: recarga la interfaz para aplicar")
        pie:SetTextColor(unpack(AMBAR))
        if pieDot then
            pieDot:SetVertexColor(1.00, 0.78, 0.25, 1)
        end
        btnReload.defaultColor = { 0.30, 0.20, 0.07, 0.98 }
        btnReload.hoverColor = { 0.40, 0.27, 0.10, 0.98 }
        btnReload:SetBackdropColor(unpack(btnReload.defaultColor))
        ColorearMarco(btnReload, 1.00, 0.82, 0.30, 1)
        if btnReload.glow then btnReload.glow:SetAlpha(1) end
    else
        pie:SetText("Los ajustes de ventanas y apariencia se aplican al instante")
        pie:SetTextColor(unpack(SUAVE))
        if pieDot then
            pieDot:SetVertexColor(0.45, 0.92, 0.45, 0.95)
        end
        btnReload.defaultColor = { 0.18, 0.12, 0.07, 0.96 }
        btnReload.hoverColor = { 0.26, 0.18, 0.10, 0.98 }
        btnReload:SetBackdropColor(unpack(btnReload.defaultColor))
        ColorearMarco(btnReload, 0.72, 0.56, 0.26, 0.95)
        if btnReload.glow then btnReload.glow:SetAlpha(0.25) end
    end
end

local function MarcarRecargaPendiente()
    cambiosPendientes = true
    ActualizarBarraRecarga()
end

local function CrearInterruptor(parent, label, desc, iconoRuta, x, y, getFn, onClickFn)
    local b = CreateFrame("Button", nil, parent)
    b:SetSize(COL_W, BTN_H)
    b:SetPoint("TOPLEFT", x, y)
    AplicarEstiloBoton(b, false)

    local icoBox = CrearIconoCaja(b, 42, iconoRuta, 8)
    b.icoBox = icoBox

    local pill = CreateFrame("Frame", nil, b)
    pill:SetSize(56, 26)
    pill:SetPoint("TOPRIGHT", b, "TOPRIGHT", -8, -8)
    AplicarMarco(pill, 0.55, 0.42, 0.20, 0.95, 0.06, 0.22, 0.08, 0.98)
    b.pill = pill

    local estado = CrearTexto(pill, 12, TEXTO, true)
    estado:SetPoint("CENTER", 0, 0)
    b.estado = estado

    b.text = CrearTexto(b, 15, TEXTO, true)
    b.text:SetPoint("TOPLEFT", b, "TOPLEFT", 60, -12)
    b.text:SetPoint("RIGHT", pill, "LEFT", -6, 0)
    b.text:SetJustifyH("LEFT")
    b.text:SetText(label)

    b.desc = CrearTexto(b, 11, DESC, false)
    b.desc:SetPoint("TOPLEFT", b, "TOPLEFT", 60, -38)
    b.desc:SetPoint("BOTTOMRIGHT", b, "BOTTOMRIGHT", -10, 6)
    b.desc:SetJustifyH("LEFT")
    b.desc:SetJustifyV("TOP")
    if b.desc.SetWordWrap then b.desc:SetWordWrap(true) end
    b.desc:SetText(desc or "")

    b.UpdateState = function(self)
        local on = getFn() and true or false
        if on then
            self.defaultColor = { 0.11, 0.09, 0.06, 0.96 }
            self.hoverColor = { 0.18, 0.14, 0.09, 0.98 }
            self:SetBackdropColor(unpack(self.defaultColor))
            self.text:SetTextColor(unpack(TEXTO))
            self.desc:SetTextColor(unpack(DESC))
            self.icoBox.ico:SetDesaturated(false)
            self.icoBox.ico:SetAlpha(1)
            ColorearMarco(self.icoBox, 0.84, 0.68, 0.30, 0.98)
            self.pill:SetBackdropColor(0.06, 0.22, 0.08, 0.98)
            ColorearMarco(self.pill, 0.45, 0.88, 0.45, 0.98)
            self.estado:SetText("ON")
            self.estado:SetTextColor(unpack(VERDE))
            ColorearMarco(self, 0.82, 0.66, 0.28, 0.98)
        else
            self.defaultColor = { 0.06, 0.05, 0.04, 0.92 }
            self.hoverColor = { 0.12, 0.09, 0.07, 0.96 }
            self:SetBackdropColor(unpack(self.defaultColor))
            self.text:SetTextColor(unpack(TEXTO_OFF))
            self.desc:SetTextColor(0.64, 0.60, 0.55)
            self.icoBox.ico:SetDesaturated(true)
            self.icoBox.ico:SetAlpha(0.65)
            ColorearMarco(self.icoBox, 0.44, 0.34, 0.18, 0.85)
            self.pill:SetBackdropColor(0.20, 0.05, 0.05, 0.98)
            ColorearMarco(self.pill, 0.85, 0.35, 0.35, 0.95)
            self.estado:SetText("OFF")
            self.estado:SetTextColor(unpack(ROJO))
            ColorearMarco(self, 0.42, 0.32, 0.16, 0.85)
        end
    end

    b:SetScript("OnClick", function(self)
        TraerAlFrente()
        onClickFn(self)
        self:UpdateState()
    end)

    toggles[#toggles + 1] = b
    return b
end

local function ToggleDB(parent, label, desc, iconoRuta, dbKey, x, y, instantFn)
    return CrearInterruptor(
        parent,
        label,
        desc,
        iconoRuta,
        x,
        y,
        function()
            return CaprimedinaUIDB and CaprimedinaUIDB[dbKey]
        end,
        function()
            local db = EnsureDB()
            db[dbKey] = not db[dbKey]
            if dbKey == "enableBars" then
                db.enableUI = db.enableBars
                if db.enableBars and db.blizzardReset then
                    db.botonesVisible = true
                    db.dpadVisible = true
                    db.barPagerVisible = true
                    db.blizzardReset = nil
                    if C.BotonesAplicar then C.BotonesAplicar() end
                    if C.DPadAplicar then C.DPadAplicar() end
                    if C.BarPagerAplicar then C.BarPagerAplicar() end
                end
            end
            if instantFn then
                instantFn(db[dbKey])
            else
                MarcarRecargaPendiente()
            end
        end
    )
end

local function CrearBotonHerramienta(parent, label, desc, iconoRuta, x, y, onClickFn)
    local b = CreateFrame("Button", nil, parent)
    b:SetSize(COL_W, BTN_H)
    b:SetPoint("TOPLEFT", x, y)
    AplicarEstiloBoton(b, false)
    b.defaultColor = { 0.11, 0.08, 0.05, 0.96 }
    b.hoverColor = { 0.19, 0.14, 0.08, 0.98 }
    b:SetBackdropColor(unpack(b.defaultColor))

    local icoBox = CrearIconoCaja(b, 42, iconoRuta, 8)

    local flecha = CrearTexto(b, 22, ORO, true)
    flecha:SetPoint("RIGHT", -12, 0)
    flecha:SetText(">")

    b.text = CrearTexto(b, 15, ORO_CLARO, true)
    b.text:SetPoint("TOPLEFT", b, "TOPLEFT", 60, -14)
    b.text:SetPoint("RIGHT", flecha, "LEFT", -6, 0)
    b.text:SetJustifyH("LEFT")
    b.text:SetText(label)

    b.desc = CrearTexto(b, 11, DESC, false)
    b.desc:SetPoint("TOPLEFT", b, "TOPLEFT", 60, -38)
    b.desc:SetPoint("BOTTOMRIGHT", b, "BOTTOMRIGHT", -32, 6)
    b.desc:SetJustifyH("LEFT")
    b.desc:SetJustifyV("TOP")
    if b.desc.SetWordWrap then b.desc:SetWordWrap(true) end
    b.desc:SetText(desc or "")

    b:SetScript("OnClick", function(self)
        TraerAlFrente()
        onClickFn(self)
    end)

    return b
end

local Y_TOP = -76
local Y_BOT = -390

local cardModulos = CrearTarjetaSeccion(LEFT_CARD_X, Y_TOP, CARD_W, CARD_TOP_H, "Módulos principales", "REQUIERE RECARGA", AMBAR)

ToggleDB(cardModulos, "Mochila y Banco", "Bolsas y banco unificados táctiles", "Interface\\Icons\\Inv_box_02", "enableBags", COL1_X, CARD_START_Y)
ToggleDB(cardModulos, "Interfaz UI", "Barras de acción, bolas y minimapa", "Interface\\Icons\\INV_Misc_Gear_02", "enableBars", COL2_X, CARD_START_Y)
ToggleDB(cardModulos, "Chat", "Ventana de chat ampliable táctil", "Interface\\Icons\\INV_Letter_01", "enableChat", COL1_X, CARD_START_Y - ROW_H)

CrearInterruptor(
    cardModulos,
    "Teclado Virtual",
    "Teclado en pantalla para Android",
    "Interface\\Icons\\INV_Scroll_03",
    COL2_X,
    CARD_START_Y - ROW_H,
    function()
        return CaprimedinaUIDB and CaprimedinaUIDB.enabled
    end,
    function()
        EnsureDB()
        if SlashCmdList and type(SlashCmdList["VKB_TOGGLE"]) == "function" then
            SlashCmdList["VKB_TOGGLE"]()
        else
            CaprimedinaUIDB.enabled = not CaprimedinaUIDB.enabled
            MarcarRecargaPendiente()
        end
    end
)

ToggleDB(cardModulos, "Click Inteligente", "Toque directo y cámara automática", "Interface\\Icons\\INV_Sword_04", "enableSmartClick", COL1_X, CARD_START_Y - (ROW_H * 2))
ToggleDB(cardModulos, "Mapa Recolección", "Marca menas, plantas y peces en mapa", "Interface\\Icons\\Trade_Mining", "enableGather", COL2_X, CARD_START_Y - (ROW_H * 2), function()
    if C.RecolectarAplicar then
        C.RecolectarAplicar()
    end
end)

local cardGrandes = CrearTarjetaSeccion(LEFT_CARD_X, Y_BOT, CARD_W, CARD_BOT_H, "Ventanas grandes y apariencia", "INSTANTÁNEO", VERDE)

ToggleDB(cardGrandes, "Ventanas Grandes", "Agranda menús y avisos de Blizzard", "Interface\\Icons\\INV_Misc_Spyglass_03", "enableVentanas", COL1_X, CARD_START_Y, function()
    if C.VentanasAplicar then
        C.VentanasAplicar()
    end
end)

local btnEscala = ToggleDB(cardGrandes, "Escala UI", "Ajuste global del tamaño de pantalla", "Interface\\Icons\\INV_Misc_Gear_01", "enableEscala", COL2_X, CARD_START_Y, function(activo)
    if CaprimedinaApplyEscala then
        CaprimedinaApplyEscala(activo, CaprimedinaUIDB and CaprimedinaUIDB.escalaValor)
    end
    if not activo and UIEscaladorFrame then
        UIEscaladorFrame:Hide()
    end
end)

ToggleDB(cardGrandes, "Feedback Táctil", "Procs, vida baja, % vida (tú, objetivo y grupo) e ítem de misión", "Interface\\Icons\\Spell_Holy_MagicalSentry", "enableFeedback", COL1_X, CARD_START_Y - ROW_H, function()
    if C.FeedbackAplicar then
        C.FeedbackAplicar()
    end
end)

ToggleDB(cardGrandes, "Puente Winlator", "Sincroniza joystick WQSE y Saltar con Winlator 11.3", "Interface\\Icons\\INV_Misc_PocketWatch_01", "enableWinlatorBridge", COL2_X, CARD_START_Y - ROW_H, function()
    if C.WinlatorBridgeAplicar then
        C.WinlatorBridgeAplicar()
    end
end)

ToggleDB(cardGrandes, "Mapa Táctil", "Mapster integrado con bordes Caprimedina", "Interface\\Icons\\INV_Misc_Map_01", "enableMapa", COL1_X, CARD_START_Y - (ROW_H * 2), function()
    if C.MapaAplicar then
        C.MapaAplicar()
    end
end)

local cardPersonalizadas = CrearTarjetaSeccion(RIGHT_CARD_X, Y_TOP, CARD_W, CARD_TOP_H, "Ventanas personalizadas", "INSTANTÁNEO", VERDE)

ToggleDB(cardPersonalizadas, "Recetas y Oficios", "Panel táctil de cocina y profesiones", "Interface\\Icons\\Trade_BlackSmithing", "enableRecetas", COL1_X, CARD_START_Y, function()
    if C.RecetasAplicar then C.RecetasAplicar() end
end)

ToggleDB(cardPersonalizadas, "Correo", "Buzón rápido para enviar y recoger", "Interface\\Icons\\INV_Letter_15", "enableCorreo", COL2_X, CARD_START_Y, function()
    if C.CorreoAplicar then C.CorreoAplicar() end
end)

ToggleDB(cardPersonalizadas, "Casa de Subastas", "Buscador y venta táctil en subasta", "Interface\\Icons\\INV_Misc_Coin_02", "enableSubasta", COL1_X, CARD_START_Y - ROW_H, function()
    if C.SubastaAplicar then C.SubastaAplicar() end
end)

ToggleDB(cardPersonalizadas, "Diálogos y Misiones", "Lectura grande y entrega rápida", "Interface\\Icons\\INV_Misc_Book_09", "enableDialogo", COL2_X, CARD_START_Y - ROW_H, function()
    if C.DialogoAplicar then C.DialogoAplicar() end
end)

ToggleDB(cardPersonalizadas, "Comerciante", "Compra, venta y reparación rápida", "Interface\\Icons\\INV_Misc_Coin_01", "enableVendedor", COL1_X, CARD_START_Y - (ROW_H * 2), function()
    if C.VendedorAplicar then C.VendedorAplicar() end
end)

ToggleDB(cardPersonalizadas, "Auto-aceptar Botín", "Acepta al instante ítems que se ligan", "Interface\\Icons\\INV_Box_01", "autoAcceptBind", COL2_X, CARD_START_Y - (ROW_H * 2), function(activo)
    if activo and type(StaticPopup_Hide) == "function" then
        pcall(StaticPopup_Hide, "LOOT_BIND")
    end
end)

local cardHerramientas = CrearTarjetaSeccion(RIGHT_CARD_X, Y_BOT, CARD_W, CARD_BOT_H, "Herramientas y accesos directos", "ACCESOS DIRECTOS", ORO)

CrearBotonHerramienta(
    cardHerramientas,
    "Editar Barras",
    "Mover barras, bolas, D-Pad y botones",
    "Interface\\Icons\\INV_Misc_Gear_02",
    COL1_X,
    CARD_START_Y,
    function()
        if SlashCmdList and type(SlashCmdList["CAPRIEDIT"]) == "function" then
            SlashCmdList["CAPRIEDIT"]()
            ConfigMenu:Hide()
        elseif C.Print then
            C.Print("|cffff0000El módulo de Barras de acción aún no está cargado.|r")
        end
    end
)

CrearBotonHerramienta(
    cardHerramientas,
    "Asignar Teclas",
    "Configurar atajos en los botones",
    "Interface\\Icons\\INV_Misc_Key_14",
    COL2_X,
    CARD_START_Y,
    function()
        if SlashCmdList and type(SlashCmdList["CAPRIBIND"]) == "function" then
            SlashCmdList["CAPRIBIND"]()
            ConfigMenu:Hide()
        elseif C.Print then
            C.Print("|cffff0000El módulo de asignar teclas aún no está cargado.|r")
        end
    end
)

CrearBotonHerramienta(
    cardHerramientas,
    "Ajustar Escala",
    "Abrir menú de escala de interfaz",
    "Interface\\Icons\\INV_Misc_Spyglass_03",
    COL1_X,
    CARD_START_Y - ROW_H,
    function()
        local db = EnsureDB()
        if not db.enableEscala then
            db.enableEscala = true
            if CaprimedinaApplyEscala then
                CaprimedinaApplyEscala(true, db.escalaValor)
            end
            if btnEscala and btnEscala.UpdateState then
                btnEscala:UpdateState()
            end
        end

        if UIEscaladorFrame then
            if UIEscaladorFrame.Refresh then
                UIEscaladorFrame:Refresh()
            end
            UIEscaladorFrame:Show()
            ConfigMenu:Hide()
        elseif SlashCmdList and type(SlashCmdList["UIESCALADOR"]) == "function" then
            SlashCmdList["UIESCALADOR"]()
            ConfigMenu:Hide()
        elseif C.Print then
            C.Print("|cffff0000El módulo Escala no está cargado.|r")
        end
    end
)

CrearBotonHerramienta(
    cardHerramientas,
    "Configurar SmartClick",
    "Opciones de toque y auto-cámara",
    "Interface\\Icons\\INV_Sword_04",
    COL2_X,
    CARD_START_Y - ROW_H,
    function()
        if CaprimedinaUIDB and CaprimedinaUIDB.enableSmartClick == false then
            if C.Print then
                C.Print("|cffff0000El módulo SmartClick está apagado. Enciéndelo primero.|r")
            end
        elseif CapriSmartClickMenu then
            CapriSmartClickMenu:Show()
            ConfigMenu:Hide()
        elseif C.Print then
            C.Print("|cffff0000SmartClick no está instalado o cargado.|r")
        end
    end
)

CrearBotonHerramienta(
    cardHerramientas,
    "Ajustes Mapa",
    "Escala, niebla, módulos y zonas de instancias",
    "Interface\\Icons\\INV_Misc_Map_01",
    COL1_X,
    CARD_START_Y - (ROW_H * 2),
    function()
        if C.AbrirAjustesMapa then
            C.AbrirAjustesMapa()
            if CaprimedinaUIDB and CaprimedinaUIDB.enableMapa ~= false then
                ConfigMenu:Hide()
            end
        elseif C.Print then
            C.Print("|cffff0000El módulo Mapa Táctil aún no está cargado.|r")
        end
    end
)

local cardPie = CreateFrame("Frame", nil, ConfigMenu)
cardPie:SetPoint("BOTTOMLEFT", CARD_X, 16)
cardPie:SetSize(W - (CARD_X * 2), FOOTER_H)
AplicarMarco(cardPie, 0.60, 0.46, 0.22, 0.96, 0.022, 0.016, 0.010, 0.96)

pieDot = cardPie:CreateTexture(nil, "OVERLAY")
pieDot:SetTexture("Interface\\Buttons\\WHITE8X8")
pieDot:SetSize(12, 12)
pieDot:SetPoint("LEFT", 16, 0)
pieDot:SetVertexColor(0.45, 0.92, 0.45, 0.95)

pie = CrearTexto(cardPie, 14, SUAVE, false)
pie:SetPoint("LEFT", pieDot, "RIGHT", 12, 0)
pie:SetJustifyH("LEFT")

function C.DesactivarTodo(recargar)
    local db = EnsureDB()
    if db.enabled ~= false and SlashCmdList and type(SlashCmdList["VKB_TOGGLE"]) == "function" then
        SlashCmdList["VKB_TOGGLE"]()
    end
    if _G.AndroidTouchKeyboard and _G.AndroidTouchKeyboard:IsShown() then
        _G.AndroidTouchKeyboard:Hide()
    end

    db.enableBags       = false
    db.enableBars       = false
    db.enableUI         = false
    db.enableChat       = false
    db.enabled          = false
    db.enableSmartClick = false
    db.enableVentanas   = false
    db.enableEscala     = false
    db.enableFeedback   = false
    db.enableRecetas    = false
    db.enableCorreo     = false
    db.enableSubasta    = false
    db.enableDialogo    = false
    db.enableVendedor   = false
    db.enableGather     = false
    db.enableMapa       = false
    db.autoAcceptBind   = false
    db.botonesVisible   = false
    db.dpadVisible      = false
    db.barPagerVisible  = false
    db.blizzardReset    = true

    if type(SmartClickDB) == "table" then
        SmartClickDB.smartClickOn = false
        SmartClickDB.autoCamOn = false
    end

    if C.BotonesAplicar then C.BotonesAplicar() end
    if C.DPadAplicar then C.DPadAplicar() end
    if C.BarPagerAplicar then C.BarPagerAplicar() end
    if C.VentanasAplicar then C.VentanasAplicar() end
    if CaprimedinaApplyEscala then CaprimedinaApplyEscala(false, 1.0) end
    if C.FeedbackAplicar then C.FeedbackAplicar() end
    if UIEscaladorFrame and UIEscaladorFrame:IsShown() then UIEscaladorFrame:Hide() end
    if C.RecetasAplicar then C.RecetasAplicar() end
    if C.CorreoAplicar then C.CorreoAplicar() end
    if C.SubastaAplicar then C.SubastaAplicar() end
    if C.DialogoAplicar then C.DialogoAplicar() end
    if C.VendedorAplicar then C.VendedorAplicar() end
    if C.RecolectarAplicar then C.RecolectarAplicar() end
    if C.MapaAplicar then C.MapaAplicar() end
    if CapriSmartClickMenu and CapriSmartClickMenu:IsShown() then CapriSmartClickMenu:Hide() end

    for _, b in ipairs(toggles) do
        if b.UpdateState then b:UpdateState() end
    end

    if recargar then
        cambiosPendientes = false
        ActualizarBarraRecarga()
        if type(ReloadUI) == "function" then
            ReloadUI()
        end
    else
        MarcarRecargaPendiente()
    end
end

local function MostrarPopupDesactivarTodo()
    if StaticPopupDialogs and StaticPopupDialogs["CAPRI_DISABLE_ALL"] then
        StaticPopup_Show("CAPRI_DISABLE_ALL")
        for i = 1, 4 do
            local p = _G["StaticPopup" .. i]
            if p and p:IsShown() then
                pcall(p.SetFrameStrata, p, "FULLSCREEN_DIALOG")
                pcall(p.Raise, p)
            end
        end
    else
        C.DesactivarTodo(true)
    end
end

btnReload = CreateFrame("Button", nil, cardPie)
btnReload:SetSize(188, 48)
btnReload:SetPoint("RIGHT", cardPie, "RIGHT", -10, 0)
AplicarEstiloBoton(btnReload, true)
btnReload.text = CrearTexto(btnReload, 16, ORO_CLARO, true)
btnReload.text:SetPoint("CENTER", 0, 0)
btnReload.text:SetText("Recargar UI")
if C.media then
    local glow = btnReload:CreateTexture(nil, "BACKGROUND")
    glow:SetTexture(C.media .. "glow")
    glow:SetPoint("CENTER", btnReload, "CENTER", 0, 0)
    glow:SetSize(242, 72)
    glow:SetVertexColor(1, 0.78, 0.35, 0.22)
    btnReload.glow = glow
end
btnReload:SetScript("OnClick", function()
    cambiosPendientes = false
    ReloadUI()
end)

btnBlizzard = CreateFrame("Button", nil, cardPie)
btnBlizzard:SetSize(228, 48)
btnBlizzard:SetPoint("RIGHT", btnReload, "LEFT", -12, 0)
AplicarEstiloBoton(btnBlizzard, false)
btnBlizzard.defaultColor = { 0.22, 0.07, 0.06, 0.96 }
btnBlizzard.hoverColor = { 0.34, 0.11, 0.09, 0.98 }
btnBlizzard:SetBackdropColor(unpack(btnBlizzard.defaultColor))
ColorearMarco(btnBlizzard, 0.85, 0.35, 0.32, 0.98)
btnBlizzard.text = CrearTexto(btnBlizzard, 15, ROJO, true)
btnBlizzard.text:SetPoint("CENTER", 0, 0)
btnBlizzard.text:SetText("Todo OFF (Blizzard)")
btnBlizzard:SetScript("OnClick", function()
    TraerAlFrente()
    MostrarPopupDesactivarTodo()
end)

local btnTutorial = CreateFrame("Button", nil, cardPie)
btnTutorial:SetSize(152, 48)
btnTutorial:SetPoint("RIGHT", btnBlizzard, "LEFT", -12, 0)
AplicarEstiloBoton(btnTutorial, false)
btnTutorial.text = CrearTexto(btnTutorial, 15, ORO_CLARO, true)
btnTutorial.text:SetPoint("CENTER", 0, 0)
btnTutorial.text:SetText("Ver tutorial")
btnTutorial:SetScript("OnClick", function()
    if C.AbrirTutorial then
        ConfigMenu:Hide()
        C.AbrirTutorial(1)
    end
end)

pie:SetPoint("RIGHT", btnTutorial, "LEFT", -14, 0)

ActualizarBarraRecarga()

ConfigMenu:SetScript("OnShow", function()
    local sw = (UIParent and UIParent.GetWidth and UIParent:GetWidth()) or (GetScreenWidth and GetScreenWidth()) or 1280
    local sh = (UIParent and UIParent.GetHeight and UIParent:GetHeight()) or (GetScreenHeight and GetScreenHeight()) or 768
    local esc = math.min(1, (sw * 0.96) / W, (sh * 0.94) / H)
    ConfigMenu:SetScale(math.max(0.55, esc))

    if CaprimedinaUIDB and CaprimedinaUIDB.configPos then
        ConfigMenu:ClearAllPoints()
        ConfigMenu:SetPoint(
            CaprimedinaUIDB.configPos.p or "CENTER",
            UIParent,
            CaprimedinaUIDB.configPos.rp or "CENTER",
            CaprimedinaUIDB.configPos.x or 0,
            CaprimedinaUIDB.configPos.y or 0
        )
    end
    TraerAlFrente()
    for _, b in ipairs(toggles) do
        if b.UpdateState then
            b:UpdateState()
        end
    end
    ActualizarBarraRecarga()
end)

ConfigMenu:SetScript("OnHide", function()
    if cambiosPendientes then
        cambiosPendientes = false
        ActualizarBarraRecarga()
        MostrarPopupRecarga()
    end
end)

local function ToggleConfigMenu(msg)
    local cmd = type(msg) == "string" and string.lower((string.match(msg, "^%s*(.-)%s*$") or "")) or ""
    if cmd == "blizzard" or cmd == "off" or cmd == "todooff" then
        MostrarPopupDesactivarTodo()
        return
    end
    if ConfigMenu:IsVisible() then
        ConfigMenu:Hide()
    else
        if not (CaprimedinaUIDB and CaprimedinaUIDB.configPos) then
            ConfigMenu:ClearAllPoints()
            ConfigMenu:SetPoint("CENTER", UIParent, "CENTER", 0, 0)
        end
        ConfigMenu:Show()
    end
end

SLASH_CAPRICONFIG1 = "/capri"
SLASH_CAPRICONFIG2 = "/capriconfig"
SlashCmdList["CAPRICONFIG"] = ToggleConfigMenu

local CapriMinimapBtn = CreateFrame("Button", "CapriMinimapBtn", Minimap)
CapriMinimapBtn:SetSize(38, 38)
CapriMinimapBtn:SetFrameStrata("MEDIUM")
CapriMinimapBtn:SetFrameLevel(Minimap:GetFrameLevel() + 5)
CapriMinimapBtn:SetHighlightTexture("Interface\\Minimap\\UI-Minimap-ZoomButton-Highlight")
CapriMinimapBtn:RegisterForDrag("LeftButton")

local function UpdateMinimapButtonPosition()
    local angle = (CaprimedinaUIDB and CaprimedinaUIDB.minimapPos) or 45
    if type(angle) ~= "number" or angle ~= angle then
        angle = 45
    end
    CapriMinimapBtn:ClearAllPoints()
    CapriMinimapBtn:SetPoint(
        "CENTER",
        Minimap,
        "CENTER",
        math.cos(math.rad(angle)) * 80,
        math.sin(math.rad(angle)) * 80
    )
end

CapriMinimapBtn:SetScript("OnDragStart", function(self)
    self:LockHighlight()
    self:SetScript("OnUpdate", function(btn)
        local xpos, ypos = GetCursorPosition()
        local scale = Minimap:GetEffectiveScale()
        if not scale or scale == 0 then scale = 1 end

        local cx = (Minimap:GetLeft() or 0) + (Minimap:GetWidth() / 2)
        local cy = (Minimap:GetBottom() or 0) + (Minimap:GetHeight() / 2)
        local angle = math.deg(math.atan2((ypos / scale) - cy, (xpos / scale) - cx))
        if type(angle) ~= "number" or angle ~= angle then angle = 45 end

        EnsureDB().minimapPos = angle

        btn:ClearAllPoints()
        btn:SetPoint("CENTER", Minimap, "CENTER", math.cos(math.rad(angle)) * 80, math.sin(math.rad(angle)) * 80)
    end)
end)

CapriMinimapBtn:SetScript("OnDragStop", function(self)
    self:UnlockHighlight()
    self:SetScript("OnUpdate", nil)
end)

CapriMinimapBtn:SetScript("OnClick", ToggleConfigMenu)

CapriMinimapBtn:SetScript("OnEnter", function(self)
    GameTooltip:SetOwner(self, "ANCHOR_LEFT")
    GameTooltip:ClearLines()
    GameTooltip:AddLine("Caprimedina UI", 1, 0.8, 0)
    GameTooltip:AddLine("Click para abrir menú (/capri)", 1, 1, 1)
    GameTooltip:AddLine("Arrastra para mover el botón", 0.7, 0.7, 0.7)
    GameTooltip:Show()
end)

CapriMinimapBtn:SetScript("OnLeave", function()
    GameTooltip:Hide()
end)

local mIcon = CapriMinimapBtn:CreateTexture(nil, "BACKGROUND")
mIcon:SetTexture("Interface\\Icons\\Trade_Engineering")
mIcon:SetSize(24, 24)
mIcon:SetPoint("CENTER", CapriMinimapBtn, "CENTER", 0, 0)

local mBorder = CapriMinimapBtn:CreateTexture(nil, "OVERLAY")
mBorder:SetTexture("Interface\\Minimap\\MiniMap-TrackingBorder")
mBorder:SetSize(60, 60)
mBorder:SetPoint("TOPLEFT", CapriMinimapBtn, "TOPLEFT", 0, 0)

CapriMinimapBtn:RegisterEvent("VARIABLES_LOADED")
CapriMinimapBtn:SetScript("OnEvent", UpdateMinimapButtonPosition)
UpdateMinimapButtonPosition()