local _G = _G or getfenv(0)
local unpack = _G.unpack or (_G.table and _G.table.unpack)
local wipe = _G.wipe or function(t)
    for k in pairs(t) do t[k] = nil end
end
local addonName, C = ...
_G.CapriUI = C

_G.CapriUIState = _G.CapriUIState or { dragging = false, dragOwner = nil }
_G.CapriHighlightRegistry = _G.CapriHighlightRegistry or {}

C.colorBg      = {0.10, 0.11, 0.12, 0.95}
C.colorKey     = {0.18, 0.19, 0.21, 1.00}
C.colorSpecial = {0.25, 0.27, 0.30, 1.00}
C.colorHover   = {0.35, 0.37, 0.40, 1.00}
C.colorPress   = {0.70, 0.75, 0.80, 1.00}
C.colorMenu    = {0.14, 0.15, 0.17, 0.98}

function C.CerrarMenusEdicion(excepto)
    local nombres = {
        "CapriContextMenu",
        "CapriBarContextMenu",
        "CapriBotonesMenu",
        "CapriDPadMenu",
        "CapriBarPagerMenu",
        "CapriQuestMenu",
    }
    for _, n in ipairs(nombres) do
        local f = _G[n]
        if f and f ~= excepto and f.Hide then
            f:Hide()
        end
    end
end

function C.Print(msg)
    if DEFAULT_CHAT_FRAME then
        DEFAULT_CHAT_FRAME:AddMessage("|cff00ccff[CaprimedinaUI]|r " .. tostring(msg))
    end
end

function C.SetOutlineFont(fs, size)
    fs:SetFont("Fonts\\FRIZQT__.TTF", size, "OUTLINE")
end

function C.StyleWindow(frame)
    frame:SetBackdrop({ bgFile = "Interface\\Buttons\\WHITE8X8" })
    frame:SetBackdropColor(unpack(C.colorBg))
end

function C.ApplyButtonAnimations(btn)
    btn:SetScript("OnEnter", function(self) self:SetBackdropColor(unpack(C.colorHover)) end)
    btn:SetScript("OnLeave", function(self) self:SetBackdropColor(unpack(self.defaultColor or C.colorKey)) end)
    btn:SetScript("OnMouseDown", function(self) self:SetBackdropColor(unpack(C.colorPress)) end)
    btn:SetScript("OnMouseUp", function(self)
        if self:IsMouseOver() then
            self:SetBackdropColor(unpack(C.colorHover))
        else
            self:SetBackdropColor(unpack(self.defaultColor or C.colorKey))
        end
    end)
end

function C.CreateStyledButton(parent, text, w, h, special)
    local btn = CreateFrame("Button", nil, parent)
    btn:SetSize(w, h)
    btn:SetBackdrop({ bgFile = "Interface\\Buttons\\WHITE8X8" })

    local col = special and C.colorSpecial or C.colorKey
    btn:SetBackdropColor(unpack(col))
    btn.defaultColor = col

    btn.text = btn:CreateFontString(nil, "OVERLAY")
    C.SetOutlineFont(btn.text, 13)
    btn.text:SetPoint("CENTER", btn, "CENTER", 0, 0)
    btn.text:SetText(text or "")

    btn.SetTextOriginal = btn.SetText
    btn.SetText = function(self, t) self.text:SetText(t) end

    C.ApplyButtonAnimations(btn)
    return btn
end

function C.CreateStyledClose(parent)
    local btn = C.CreateStyledButton(parent, "X", 40, 26, true)
    btn:SetPoint("TOPRIGHT", parent, "TOPRIGHT", -8, -8)
    btn:SetScript("OnClick", function() parent:Hide() end)
    return btn
end

local DEFAULTS = {
    enableBags       = true,
    enableBank       = true,
    enableBars       = true,
    enableChat       = true,
    enableVentanas   = true,
    ventanasScale    = 2.2,
    enabled          = true,
    minimapPos       = 45,
    enableEscala     = true,
    escalaValor      = 1.0,
    enableFeedback   = true,
    enableSmartClick = true,
    enableRecetas    = true,
    enableCorreo     = true,
    enableSubasta    = true,
    enableDialogo    = true,
    enableVendedor   = true,
    enableGather         = true,
    enableMapa           = true,
    enableWinlatorBridge = true,
}

function C.InitDB()
    local esPrimerInicio = (type(CaprimedinaUIDB) ~= "table")
        or (CaprimedinaUIDB.layoutVersion == nil
            and CaprimedinaUIDB.MainScale == nil
            and CaprimedinaUIDB.botonesScale == nil)

    if type(CaprimedinaUIDB) ~= "table" then CaprimedinaUIDB = {} end
    local db = CaprimedinaUIDB

    if esPrimerInicio and C.AplicarLayout then
        C.AplicarLayout(db)
    end

    if db.layoutVersion == nil then
        db.layoutVersion = 2
    end

    if db.enableBars == nil and db.enableUI ~= nil then
        db.enableBars = db.enableUI
    end

    for k, v in pairs(DEFAULTS) do
        if db[k] == nil then
            db[k] = v
        end
    end

    db.enableBars = (db.enableBars ~= false)
    db.enableUI = db.enableBars

    if db.ventanasScale == 1.35 then
        db.ventanasScale = 2.2
    end

    return db
end

local timerFrame = CreateFrame("Frame")
local timers = {}

local function TimerOnUpdate(_, elapsed)
    elapsed = elapsed or 0
    local i = 1
    while i <= #timers do
        local t = timers[i]
        t.rem = t.rem - elapsed
        if t.rem <= 0 then
            table.remove(timers, i)
            t.fn()
        else
            i = i + 1
        end
    end
    if #timers == 0 then
        timerFrame:SetScript("OnUpdate", nil)
    end
end

function C.After(delay, fn)
    if type(fn) ~= "function" then return end
    timers[#timers + 1] = { rem = tonumber(delay) or 0, fn = fn }
    timerFrame:SetScript("OnUpdate", TimerOnUpdate)
end

local editModeListeners = {}

function C.RegisterEditMode(fn)
    if type(fn) == "function" then
        editModeListeners[#editModeListeners + 1] = fn
    end
end

function C.NotifyEditMode(editing)
    for i = 1, #editModeListeners do
        editModeListeners[i](editing)
    end
end

local MAPA_ACENTOS = {
    ["á"] = "a", ["à"] = "a", ["ä"] = "a", ["â"] = "a",
    ["Á"] = "a", ["À"] = "a", ["Ä"] = "a", ["Â"] = "a",
    ["é"] = "e", ["è"] = "e", ["ë"] = "e", ["ê"] = "e",
    ["É"] = "e", ["È"] = "e", ["Ë"] = "e", ["Ê"] = "e",
    ["í"] = "i", ["ì"] = "i", ["ï"] = "i", ["î"] = "i",
    ["Í"] = "i", ["Ì"] = "i", ["Ï"] = "i", ["Î"] = "i",
    ["ó"] = "o", ["ò"] = "o", ["ö"] = "o", ["ô"] = "o",
    ["Ó"] = "o", ["Ò"] = "o", ["Ö"] = "o", ["Ô"] = "o",
    ["ú"] = "u", ["ù"] = "u", ["ü"] = "u", ["û"] = "u",
    ["Ú"] = "u", ["Ù"] = "u", ["Ü"] = "u", ["Û"] = "u",
    ["ñ"] = "n", ["Ñ"] = "n",
}

function C.NormalizarTexto(str)
    if not str or str == "" then return "" end
    local s = string.match(str, "^%s*(.-)%s*$") or ""
    if s == "" then return "" end
    s = string.gsub(s, "[\194-\244][\128-\191]*", MAPA_ACENTOS)
    return string.lower(s)
end

C.media = "Interface\\AddOns\\CaprimedinaUI\\texturas\\"
C.BAG_MEDIA = C.media
C.tex = {
    ring         = C.media .. "ring",
    disc         = C.media .. "disc",
    glow         = C.media .. "glow",
    ringThin     = C.media .. "ring_thin",
}

C.gold     = { 1.00, 0.84, 0.34 }
C.goldSoft = { 0.55, 0.45, 0.22 }

function C.CrearTextura(parent, capa, archivo)
    local t = parent:CreateTexture(nil, capa)
    t:SetTexture(C.BAG_MEDIA .. archivo)
    return t
end

function C.CrearDegradado(parent, capa, vertical, r1, g1, b1, a1, r2, g2, b2, a2)
    local t = parent:CreateTexture(nil, capa)
    t:SetTexture(C.BAG_MEDIA .. (vertical and "degradado_v" or "degradado_h"))
    t:SetVertexColor((r1 + r2) * 0.5, (g1 + g2) * 0.5, (b1 + b2) * 0.5, math.max(a1, a2))
    if a1 < a2 then
        if vertical then
            t:SetTexCoord(0, 1, 1, 0)
        else
            t:SetTexCoord(1, 0, 0, 1)
        end
    end
    return t
end

function C.CrearBorde9(parent, textura, tamTex, esquina, capa)
    local c = esquina / tamTex
    local px = 1 / tamTex
    local b = {}
    local function nueva(l, r, t, abajo)
        local x = parent:CreateTexture(nil, capa or "BORDER")
        x:SetTexture(textura)
        x:SetTexCoord(l, r, t, abajo)
        b[#b + 1] = x
        return x
    end
    b.tl = nueva(0, c, 0, c)
    b.tr = nueva(1 - c, 1, 0, c)
    b.bl = nueva(0, c, 1 - c, 1)
    b.br = nueva(1 - c, 1, 1 - c, 1)
    b.izq = nueva(0, c, 0.5, 0.5 + px)
    b.der = nueva(1 - c, 1, 0.5, 0.5 + px)
    b.sup = nueva(0.5, 0.5 + px, 0, c)
    b.inf = nueva(0.5, 0.5 + px, 1 - c, 1)
    return b
end

function C.ColocarBorde9(b, w, h, e)
    if not b then return end
    b.tl:ClearAllPoints(); b.tl:SetPoint("TOPLEFT", 0, 0); b.tl:SetSize(e, e)
    b.tr:ClearAllPoints(); b.tr:SetPoint("TOPRIGHT", 0, 0); b.tr:SetSize(e, e)
    b.bl:ClearAllPoints(); b.bl:SetPoint("BOTTOMLEFT", 0, 0); b.bl:SetSize(e, e)
    b.br:ClearAllPoints(); b.br:SetPoint("BOTTOMRIGHT", 0, 0); b.br:SetSize(e, e)
    b.sup:ClearAllPoints(); b.sup:SetPoint("TOPLEFT", e, 0); b.sup:SetPoint("TOPRIGHT", -e, 0); b.sup:SetHeight(e)
    b.inf:ClearAllPoints(); b.inf:SetPoint("BOTTOMLEFT", e, 0); b.inf:SetPoint("BOTTOMRIGHT", -e, 0); b.inf:SetHeight(e)
    b.izq:ClearAllPoints(); b.izq:SetPoint("TOPLEFT", 0, -e); b.izq:SetPoint("BOTTOMLEFT", 0, e); b.izq:SetWidth(e)
    b.der:ClearAllPoints(); b.der:SetPoint("TOPRIGHT", 0, -e); b.der:SetPoint("BOTTOMRIGHT", 0, e); b.der:SetWidth(e)
end

function C.BordeFino(f, r, g, b, a)
    local texturas = {}
    -- Con 1 px el cliente pierde el lado derecho y el inferior cuando la
    -- ventana esta escalada (la linea cae entre dos pixeles fisicos). Con 2 px
    -- los cuatro lados se dibujan siempre.
    local grosor = 2
    for i = 1, 4 do
        local t = f:CreateTexture(nil, "OVERLAY")
        t:SetTexture("Interface\\Buttons\\WHITE8X8")
        t:SetVertexColor(r or 0.55, g or 0.42, b or 0.20, a or 0.85)
        texturas[i] = t
    end
    local function colocar()
        texturas[1]:ClearAllPoints()
        texturas[1]:SetPoint("TOPLEFT", f, "TOPLEFT", 0, 0)
        texturas[1]:SetPoint("TOPRIGHT", f, "TOPRIGHT", 0, 0)
        texturas[1]:SetHeight(grosor)
        texturas[2]:ClearAllPoints()
        texturas[2]:SetPoint("BOTTOMLEFT", f, "BOTTOMLEFT", 0, 0)
        texturas[2]:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", 0, 0)
        texturas[2]:SetHeight(grosor)
        texturas[3]:ClearAllPoints()
        texturas[3]:SetPoint("TOPLEFT", f, "TOPLEFT", 0, 0)
        texturas[3]:SetPoint("BOTTOMLEFT", f, "BOTTOMLEFT", 0, 0)
        texturas[3]:SetWidth(grosor)
        texturas[4]:ClearAllPoints()
        texturas[4]:SetPoint("TOPRIGHT", f, "TOPRIGHT", 0, 0)
        texturas[4]:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", 0, 0)
        texturas[4]:SetWidth(grosor)
    end
    colocar()
    if f.HookScript then
        f:HookScript("OnSizeChanged", colocar)
    else
        f:SetScript("OnSizeChanged", colocar)
    end
    return texturas
end

function C.ColorearBorde(texturas, r, g, b, a)
    if not texturas then return end
    for _, t in ipairs(texturas) do
        t:SetVertexColor(r, g, b, a or 0.95)
    end
end

-- Marco de 4 lados para los recuadros del modo edicion. El borde de
-- SetBackdrop con UI-Tooltip-Border de este cliente solo dibuja bien dos
-- lados (arriba e izquierda), asi que el marco se pinta con texturas.
function C.CrearMarcoEdicion(f, r, g, b, grosor)
    if not f then return nil end
    if f._capriMarcoEdicion then return f._capriMarcoEdicion end

    local cr, cg, cb = r or 0.25, g or 0.90, b or 0.35
    local ancho = grosor or 2
    local t = {}

    for i = 1, 4 do
        local tex = f:CreateTexture(nil, "OVERLAY")
        tex:SetTexture("Interface\\Buttons\\WHITE8X8")
        tex:SetVertexColor(cr, cg, cb, 0)
        t[i] = tex
    end

    local function colocar()
        t[1]:ClearAllPoints()
        t[1]:SetPoint("TOPLEFT", 0, 0)
        t[1]:SetPoint("TOPRIGHT", 0, 0)
        t[1]:SetHeight(ancho)

        t[2]:ClearAllPoints()
        t[2]:SetPoint("BOTTOMLEFT", 0, 0)
        t[2]:SetPoint("BOTTOMRIGHT", 0, 0)
        t[2]:SetHeight(ancho)

        t[3]:ClearAllPoints()
        t[3]:SetPoint("TOPLEFT", 0, 0)
        t[3]:SetPoint("BOTTOMLEFT", 0, 0)
        t[3]:SetWidth(ancho)

        t[4]:ClearAllPoints()
        t[4]:SetPoint("TOPRIGHT", 0, 0)
        t[4]:SetPoint("BOTTOMRIGHT", 0, 0)
        t[4]:SetWidth(ancho)
    end

    colocar()
    if f.HookScript then
        f:HookScript("OnSizeChanged", colocar)
    end

    local marco = { texturas = t }
    marco.Mostrar = function(_, mr, mg, mb, ma)
        colocar()
        local vr, vg, vb = mr or cr, mg or cg, mb or cb
        for i = 1, 4 do
            t[i]:SetVertexColor(vr, vg, vb, ma or 1)
        end
    end
    marco.Ocultar = function()
        for i = 1, 4 do
            t[i]:SetVertexColor(cr, cg, cb, 0)
        end
    end
    marco.Reajustar = colocar

    f._capriMarcoEdicion = marco
    return marco
end

function C.BordeBoton(btn)
    if not btn or btn._capriBordeBoton then return end
    btn._capriBordeBoton = C.BordeFino(btn, 0.95, 0.75, 0.32, 0.95)
end

function C.StyleLeatherButton(btn)
    if not btn then return end
    btn.defaultColor = { 0.32, 0.22, 0.11, 0.98 }
    btn:SetBackdropColor(0.32, 0.22, 0.11, 0.98)
    if btn.text then btn.text:SetTextColor(1, 0.94, 0.70) end
    btn:SetScript("OnEnter", function(self) self:SetBackdropColor(0.50, 0.35, 0.16, 1) end)
    btn:SetScript("OnLeave", function(self) self:SetBackdropColor(unpack(self.defaultColor)) end)
    btn:SetScript("OnMouseDown", function(self) self:SetBackdropColor(0.68, 0.50, 0.22, 1) end)
    btn:SetScript("OnMouseUp", function(self)
        if self:IsMouseOver() then
            self:SetBackdropColor(0.50, 0.35, 0.16, 1)
        else
            self:SetBackdropColor(unpack(self.defaultColor))
        end
    end)
    C.BordeBoton(btn)
end

local function WotLKBtnEnter(self)
    if self.hoverColor then self:SetBackdropColor(unpack(self.hoverColor)) end
end
local function WotLKBtnLeave(self)
    if self.defaultColor then self:SetBackdropColor(unpack(self.defaultColor)) end
end
local function WotLKBtnDown(self)
    if self.pressColor then self:SetBackdropColor(unpack(self.pressColor)) end
end
local function WotLKBtnUp(self)
    if self:IsMouseOver() and self.hoverColor then
        self:SetBackdropColor(unpack(self.hoverColor))
    elseif self.defaultColor then
        self:SetBackdropColor(unpack(self.defaultColor))
    end
end

function C.StyleWotLKButton(btn, primario)
    if not btn then return end
    if primario then
        btn.defaultColor = { 0.46, 0.07, 0.07, 1.00 }
        btn.hoverColor   = { 0.64, 0.11, 0.11, 1.00 }
        btn.pressColor   = { 0.30, 0.04, 0.04, 1.00 }
        if btn.text then btn.text:SetTextColor(1.00, 0.88, 0.36) end
    else
        btn.defaultColor = { 0.15, 0.15, 0.16, 1.00 }
        btn.hoverColor   = { 0.23, 0.23, 0.25, 1.00 }
        btn.pressColor   = { 0.09, 0.09, 0.10, 1.00 }
        if btn.text then btn.text:SetTextColor(0.95, 0.91, 0.78) end
    end
    btn:SetBackdrop({ bgFile = "Interface\\Buttons\\WHITE8X8" })
    btn:SetBackdropColor(unpack(btn.defaultColor))
    btn:SetScript("OnEnter", WotLKBtnEnter)
    btn:SetScript("OnLeave", WotLKBtnLeave)
    btn:SetScript("OnMouseDown", WotLKBtnDown)
    btn:SetScript("OnMouseUp", WotLKBtnUp)

    if not btn._capriWotLKBevel then
        local bevel = btn:CreateTexture(nil, "ARTWORK")
        bevel:SetTexture("Interface\\Buttons\\WHITE8X8")
        bevel:SetPoint("TOPLEFT", 2, -2)
        bevel:SetPoint("TOPRIGHT", -2, -2)
        bevel:SetHeight(1)
        btn._capriWotLKBevel = bevel
    end
    if primario then
        btn._capriWotLKBevel:SetVertexColor(1.00, 0.75, 0.55, 0.24)
    else
        btn._capriWotLKBevel:SetVertexColor(0.85, 0.80, 0.70, 0.18)
    end

    C.BordeBoton(btn)
    if btn._capriBordeBoton then
        if primario then
            C.ColorearBorde(btn._capriBordeBoton, 0.86, 0.70, 0.32, 1.00)
        else
            C.ColorearBorde(btn._capriBordeBoton, 0.48, 0.47, 0.46, 1.00)
        end
    end
end

local function CrearCapaMarco(parent, inset, thick, r, g, b, a, layer)
    local t1 = parent:CreateTexture(nil, layer or "OVERLAY")
    t1:SetTexture("Interface\\Buttons\\WHITE8X8")
    t1:SetVertexColor(r, g, b, a)
    t1:SetPoint("TOPLEFT", inset, -inset)
    t1:SetPoint("TOPRIGHT", -inset, -inset)
    t1:SetHeight(thick)

    local t2 = parent:CreateTexture(nil, layer or "OVERLAY")
    t2:SetTexture("Interface\\Buttons\\WHITE8X8")
    t2:SetVertexColor(r, g, b, a)
    t2:SetPoint("BOTTOMLEFT", inset, inset)
    t2:SetPoint("BOTTOMRIGHT", -inset, inset)
    t2:SetHeight(thick)

    local t3 = parent:CreateTexture(nil, layer or "OVERLAY")
    t3:SetTexture("Interface\\Buttons\\WHITE8X8")
    t3:SetVertexColor(r, g, b, a)
    t3:SetPoint("TOPLEFT", inset, -(inset + thick))
    t3:SetPoint("BOTTOMLEFT", inset, inset + thick)
    t3:SetWidth(thick)

    local t4 = parent:CreateTexture(nil, layer or "OVERLAY")
    t4:SetTexture("Interface\\Buttons\\WHITE8X8")
    t4:SetVertexColor(r, g, b, a)
    t4:SetPoint("TOPRIGHT", -inset, -(inset + thick))
    t4:SetPoint("BOTTOMRIGHT", -inset, inset + thick)
    t4:SetWidth(thick)
end

function C.StyleWotLKWindow(frame, small)
    if not frame then return end
    frame:SetBackdrop({ bgFile = "Interface\\Buttons\\WHITE8X8" })
    frame:SetBackdropColor(0.085, 0.082, 0.078, 1.00)

    if frame._capriWotLKSkin then return end
    frame._capriWotLKSkin = true

    local sheen = frame:CreateTexture(nil, "BACKGROUND")
    sheen:SetTexture(C.BAG_MEDIA .. "degradado_v")
    sheen:SetPoint("TOPLEFT", 4, -4)
    sheen:SetPoint("TOPRIGHT", -4, -4)
    sheen:SetHeight(small and 64 or 120)
    sheen:SetVertexColor(0.24, 0.22, 0.19, 0.16)

    -- Marco metalico estilo WoW 3.3.5a (hierro oscuro + oro Blizzard + acero forjado)
    CrearCapaMarco(frame, 0, 1, 0.02, 0.02, 0.02, 1.00, "OVERLAY")
    CrearCapaMarco(frame, 1, 2, 0.84, 0.68, 0.30, 1.00, "OVERLAY")
    CrearCapaMarco(frame, 3, small and 2 or 3, 0.17, 0.17, 0.18, 1.00, "OVERLAY")
    CrearCapaMarco(frame, small and 5 or 6, 1, 0.52, 0.50, 0.46, 0.65, "OVERLAY")

    local cSize = small and 7 or 10
    local iSize = small and 3 or 4
    local corners = {
        { "TOPLEFT", 1, -1, 1, -1 },
        { "TOPRIGHT", -1, -1, -1, -1 },
        { "BOTTOMLEFT", 1, 1, 1, 1 },
        { "BOTTOMRIGHT", -1, 1, -1, 1 },
    }
    for _, c in ipairs(corners) do
        local outer = frame:CreateTexture(nil, "OVERLAY")
        outer:SetTexture("Interface\\Buttons\\WHITE8X8")
        outer:SetSize(cSize, cSize)
        outer:SetPoint(c[1], c[2], c[3])
        outer:SetVertexColor(0.90, 0.74, 0.36, 1.00)

        local inner = frame:CreateTexture(nil, "OVERLAY")
        inner:SetTexture("Interface\\Buttons\\WHITE8X8")
        inner:SetSize(iSize, iSize)
        inner:SetPoint(c[1], c[2] + c[4] * 2, c[3] + c[5] * 2)
        inner:SetVertexColor(0.19, 0.19, 0.20, 1.00)
    end
end

function C.StyleWotLKHeader(banda)
    if not banda then return end
    banda:SetBackdrop({ bgFile = "Interface\\Buttons\\WHITE8X8" })
    banda:SetBackdropColor(0.115, 0.112, 0.108, 1.00)

    if banda._capriWotLKHeader then return end
    banda._capriWotLKHeader = true

    local grad = banda:CreateTexture(nil, "BACKGROUND")
    grad:SetTexture(C.BAG_MEDIA .. "degradado_v")
    grad:SetAllPoints()
    grad:SetVertexColor(0.26, 0.24, 0.20, 0.20)

    local topGlow = banda:CreateTexture(nil, "ARTWORK")
    topGlow:SetTexture("Interface\\Buttons\\WHITE8X8")
    topGlow:SetPoint("TOPLEFT", 0, 0)
    topGlow:SetPoint("TOPRIGHT", 0, 0)
    topGlow:SetHeight(1)
    topGlow:SetVertexColor(0.88, 0.82, 0.68, 0.24)

    local goldLine = banda:CreateTexture(nil, "OVERLAY")
    goldLine:SetTexture("Interface\\Buttons\\WHITE8X8")
    goldLine:SetPoint("BOTTOMLEFT", 0, 1)
    goldLine:SetPoint("BOTTOMRIGHT", 0, 1)
    goldLine:SetHeight(2)
    goldLine:SetVertexColor(0.84, 0.68, 0.30, 1.00)

    local shadow = banda:CreateTexture(nil, "OVERLAY")
    shadow:SetTexture("Interface\\Buttons\\WHITE8X8")
    shadow:SetPoint("BOTTOMLEFT", 0, 0)
    shadow:SetPoint("BOTTOMRIGHT", 0, 0)
    shadow:SetHeight(1)
    shadow:SetVertexColor(0, 0, 0, 0.90)
end

function C.CreateRing(parent, size, texture, layer)
    local t = parent:CreateTexture(nil, layer or "OVERLAY")
    t:SetTexture(texture or C.tex.ring)
    t:SetSize(size, size)
    t:SetPoint("CENTER", parent, "CENTER", 0, 0)
    return t
end

function C.CreateDisc(parent, size, layer)
    local t = parent:CreateTexture(nil, layer or "BACKGROUND")
    t:SetTexture(C.tex.disc)
    t:SetSize(size, size)
    t:SetPoint("CENTER", parent, "CENTER", 0, 0)
    return t
end

function C.AddHoverGlow(btn, size, alpha)
    if not btn then return end
    if btn.capriHoverGlow then return btn.capriHoverGlow end

    local g = btn:CreateTexture(nil, "OVERLAY")
    g:SetTexture(C.tex.glow)
    g:SetSize(size, size)
    g:SetPoint("CENTER", btn, "CENTER", 0, 0)
    g:SetBlendMode("ADD")
    g:SetAlpha(0)
    btn.capriHoverGlow = g
    btn.capriHoverGlowAlpha = alpha or 0.55

    btn:HookScript("OnEnter", function(self)
        if self.capriHoverGlow then
            self.capriHoverGlow:SetAlpha(self.capriHoverGlowAlpha or 0.55)
        end
    end)

    btn:HookScript("OnLeave", function(self)
        if self.capriHoverGlow then
            self.capriHoverGlow:SetAlpha(0)
        end
    end)

    return g
end

function C.SkinPanel(frame, small)
    local edge  = small and 8 or 12
    local inset = small and 2 or 3

    frame:SetBackdrop({
        bgFile   = "Interface\\Buttons\\WHITE8X8",
        edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border",
        tile     = false,
        edgeSize = edge,
        insets   = { left = inset, right = inset, top = inset, bottom = inset },
    })

    frame:SetBackdropColor(0.03, 0.025, 0.02, 0.92)
    frame:SetBackdropBorderColor(C.goldSoft[1], C.goldSoft[2], C.goldSoft[3], 0.95)
end

-- =========================================================================
-- BASE COMPARTIDA E INDEPENDIENTE PARA MOCHILA Y BANCO
-- =========================================================================

local KEYRING_ID = -2
local BANK_MAIN_ID = -1
local mainBagsList = { 0, 1, 2, 3, 4 }
local bankBagsList = { 5, 6, 7, 8, 9, 10, 11 }
local bankAllBagsList = { -1, 5, 6, 7, 8, 9, 10, 11 }

local ORO         = { 0.86, 0.70, 0.36 }
local ORO_CLARO   = { 1.00, 0.90, 0.65 }
local TEXTO       = { 0.94, 0.90, 0.82 }
local TEXTO_SUAVE = { 0.70, 0.64, 0.54 }
local VERDE       = { 0.45, 0.90, 0.45 }

local function BagsEnabled()
    return not (CaprimedinaUIDB and CaprimedinaUIDB.enableBags == false)
end

local function BankEnabled()
    if not CaprimedinaUIDB then return true end
    if CaprimedinaUIDB.enableBank == false then return false end
    if CaprimedinaUIDB.enableBags == false then return false end
    return true
end

local function FixPopupStrata(frameName)
    local f = _G[frameName]
    if f and not f._capriPopupStrataFixed then
        f._capriPopupStrataFixed = true
        f:HookScript("OnShow", function(self)
            self:SetFrameStrata("FULLSCREEN_DIALOG")
            self:SetFrameLevel(150)
        end)
    end
end

FixPopupStrata("CoinPickupFrame")
FixPopupStrata("StackSplitFrame")
FixPopupStrata("LootFrame")

local function CrearPanelOscuro(parent, globalName)
    local f = CreateFrame("Frame", globalName, parent)
    f:SetBackdrop({ bgFile = "Interface\\ChatFrame\\ChatFrameBackground" })
    f:SetBackdropColor(0.025, 0.018, 0.012, 0.92)
    f.borde = C.BordeFino(f, 0.55, 0.42, 0.20, 0.9)
    return f
end

local function CrearBotonCapri(parent, texto, w, h, primario)
    local b = C.CreateStyledButton(parent, texto, w, h, primario)
    C.StyleLeatherButton(b)
    if b.text then C.SetOutlineFont(b.text, 12) end
    b:RegisterForClicks("AnyUp")
    C.ColorearBorde(
        b._capriBordeBoton,
        primario and 0.88 or 0.48,
        primario and 0.72 or 0.38,
        primario and 0.36 or 0.20,
        0.92
    )
    if primario then
        local g = b:CreateTexture(nil, "BACKGROUND")
        g:SetTexture(C.BAG_MEDIA .. "glow")
        g:SetPoint("CENTER", b, "CENTER", 0, 0)
        g:SetSize(w * 1.35, h * 1.7)
        g:SetVertexColor(1, 0.78, 0.35, 0.18)
    end
    return b
end

local function CrearIconoCabecera(parent, tam, textura)
    local f = CreateFrame("Frame", nil, parent)
    f:SetSize(tam, tam)
    local fondo = f:CreateTexture(nil, "BACKGROUND")
    fondo:SetAllPoints()
    fondo:SetTexture("Interface\\Buttons\\WHITE8X8")
    fondo:SetVertexColor(0.05, 0.04, 0.03, 1)

    f.icon = f:CreateTexture(nil, "ARTWORK")
    f.icon:SetPoint("TOPLEFT", 1, -1)
    f.icon:SetPoint("BOTTOMRIGHT", -1, 1)
    f.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
    if textura then f.icon:SetTexture(textura) end

    f.marco = f:CreateTexture(nil, "BORDER")
    f.marco:SetTexture("Interface\\Buttons\\UI-Quickslot2")
    f.marco:SetPoint("CENTER", f, "CENTER", 0, 0)
    f.marco:SetSize(tam * 1.62, tam * 1.62)
    f.marco:SetVertexColor(0.85, 0.75, 0.55, 0.55)

    C.BordeFino(f, 0.68, 0.52, 0.26, 0.95)
    return f
end

local function CrearBuscador(parent, placeholder, onTextChanged, onRaise)
    local box = CreateFrame("Frame", nil, parent)
    box:SetHeight(26)
    box:SetBackdrop({ bgFile = "Interface\\ChatFrame\\ChatFrameBackground" })
    box:SetBackdropColor(0.018, 0.014, 0.010, 0.96)
    box.borde = C.BordeFino(box, 0.48, 0.38, 0.20, 0.85)
    box:EnableMouse(true)

    local ph = box:CreateFontString(nil, "OVERLAY")
    C.SetOutlineFont(ph, 12)
    ph:SetTextColor(unpack(TEXTO_SUAVE))
    ph:SetPoint("LEFT", 8, 0)
    ph:SetText(placeholder or "Buscar objeto...")

    local eb = CreateFrame("EditBox", nil, box)
    eb:SetPoint("TOPLEFT", 8, -2)
    eb:SetPoint("BOTTOMRIGHT", -24, 2)
    eb:SetAutoFocus(false)
    eb:SetMaxLetters(48)
    C.SetOutlineFont(eb, 12)
    eb:SetTextColor(unpack(TEXTO))

    local clearBtn = CreateFrame("Button", nil, box)
    clearBtn:SetSize(18, 18)
    clearBtn:SetPoint("RIGHT", -4, 0)
    local clearTxt = clearBtn:CreateFontString(nil, "OVERLAY")
    C.SetOutlineFont(clearTxt, 11)
    clearTxt:SetPoint("CENTER", 0, 0)
    clearTxt:SetTextColor(unpack(TEXTO_SUAVE))
    clearTxt:SetText("x")
    clearBtn:Hide()

    local function syncVisual()
        local txt = eb:GetText() or ""
        if txt ~= "" then
            ph:Hide()
            clearBtn:Show()
        else
            ph:Show()
            clearBtn:Hide()
        end
        return txt
    end

    box:SetScript("OnMouseDown", function()
        if onRaise then pcall(onRaise) end
        eb:SetFocus()
    end)

    box:SetScript("OnShow", function()
        syncVisual()
    end)

    eb:SetScript("OnEscapePressed", function(self)
        self:ClearFocus()
    end)
    eb:SetScript("OnEnterPressed", function(self)
        self:ClearFocus()
    end)
    eb:SetScript("OnEditFocusGained", function()
        if onRaise then pcall(onRaise) end
        C.ColorearBorde(box.borde, 0.95, 0.78, 0.42, 1)
    end)
    eb:SetScript("OnEditFocusLost", function()
        syncVisual()
        C.ColorearBorde(box.borde, 0.48, 0.38, 0.20, 0.85)
    end)

    clearBtn:SetScript("OnClick", function()
        if onRaise then pcall(onRaise) end
        eb:SetText("")
        eb:ClearFocus()
        syncVisual()
        if onTextChanged then onTextChanged("") end
    end)

    eb:SetScript("OnTextChanged", function(self)
        local txt = syncVisual()
        if onTextChanged then onTextChanged(txt) end
    end)

    box.SyncVisual = syncVisual
    box.ObtenerQuery = function()
        local txt = syncVisual()
        return C.NormalizarTexto(txt)
    end
    box.Limpiar = function(silent)
        eb:SetText("")
        eb:ClearFocus()
        syncVisual()
        if not silent and onTextChanged then
            onTextChanged("")
        end
    end

    box.eb = eb
    return box, eb
end

local function CreateCfgRow(parent, yOffset, labelText, btn1Text, btn2Text, func1, func2)
    local label = parent:CreateFontString(nil, "OVERLAY")
    C.SetOutlineFont(label, 14)
    label:SetPoint("TOPLEFT", 24, yOffset - 5)
    label:SetText(labelText)
    label:SetTextColor(unpack(TEXTO))

    local btn1 = CrearBotonCapri(parent, btn1Text, 38, 26, false)
    btn1:SetPoint("TOPLEFT", 160, yOffset)
    btn1:SetScript("OnClick", func1)
    if btn1.text then C.SetOutlineFont(btn1.text, 14) end

    local btn2 = nil
    if btn2Text then
        btn2 = CrearBotonCapri(parent, btn2Text, 38, 26, false)
        btn2:SetPoint("TOPLEFT", 206, yOffset)
        btn2:SetScript("OnClick", func2)
        if btn2.text then C.SetOutlineFont(btn2.text, 14) end
    end
    return btn1, btn2
end

local function CreateToggleRow(parent, yOffset, labelText, toggleFunc)
    local label = parent:CreateFontString(nil, "OVERLAY")
    C.SetOutlineFont(label, 14)
    label:SetPoint("TOPLEFT", 24, yOffset - 5)
    label:SetText(labelText)
    label:SetTextColor(unpack(TEXTO))

    local btn = CrearBotonCapri(parent, "", 136, 26, false)
    btn:SetPoint("TOPLEFT", 160, yOffset)
    btn:SetScript("OnClick", toggleFunc)
    if btn.text then C.SetOutlineFont(btn.text, 13) end
    return btn
end

local function EstilizarConfigFrame(f, titulo, cerrar)
    local w = f:GetWidth() or 360
    local h = f:GetHeight() or 232
    f:SetBackdrop({ bgFile = C.BAG_MEDIA .. "bolsa_cuerpo", tile = true, tileSize = 128 })
    f:SetBackdropColor(1, 1, 1, 1)
    local borde = C.CrearBorde9(f, C.BAG_MEDIA .. "bolsa_borde", 128, 32)
    C.ColocarBorde9(borde, w, h, 32)

    local banda = CreateFrame("Frame", nil, f)
    banda:SetPoint("TOPLEFT", 2, -2)
    banda:SetPoint("TOPRIGHT", -2, -2)
    banda:SetHeight(50)
    banda:SetFrameLevel(f:GetFrameLevel() + 1)
    banda:SetBackdrop({ bgFile = C.BAG_MEDIA .. "bolsa_solapa_cuerpo", tile = true, tileSize = 128 })
    local bordeBanda = C.CrearBorde9(banda, C.BAG_MEDIA .. "bolsa_solapa_borde", 64, 16)
    C.ColocarBorde9(bordeBanda, w - 4, 50, 16)

    titulo:SetParent(banda)
    titulo:ClearAllPoints()
    titulo:SetPoint("LEFT", banda, "LEFT", 18, 0)
    titulo:SetTextColor(unpack(ORO_CLARO))

    cerrar:SetParent(banda)
    cerrar:ClearAllPoints()
    cerrar:SetPoint("RIGHT", banda, "RIGHT", -12, 0)
end

local capriTopLevel = 100

local function RaiseFamily(members)
    capriTopLevel = capriTopLevel + 10
    if capriTopLevel > 90000 then capriTopLevel = 100 end

    local base = capriTopLevel
    for _, entry in ipairs(members) do
        local f = entry[1]
        local off = entry[2] or 0
        if f and f.SetFrameLevel then
            local target = base + off
            if f._capriLastLevel ~= target or f:GetFrameLevel() ~= target then
                f._capriLastLevel = target
                f:SetFrameLevel(target)
            end
        end
    end
end

local STRIP_TEXTURE_SUFFIXES = {
    "Portrait", "BackgroundTop", "BackgroundMiddle1", "BackgroundMiddle2",
    "BackgroundBottom", "Background1Slot", "Name", "CloseButton",
    "MoneyFrame"
}

local function StripFrameTextures(frameName)
    local f = _G[frameName]
    if not f then return end
    local prefix = f:GetName()
    if not prefix then return end
    for i = 1, #STRIP_TEXTURE_SUFFIXES do
        local suffix = STRIP_TEXTURE_SUFFIXES[i]
        local obj = _G[prefix .. suffix]
        if obj then
            obj:Hide()
            if obj.SetAlpha and string.find(suffix, "^Background") then
                obj:SetAlpha(0)
            end
            if suffix == "MoneyFrame" and not obj._capriHideHooked and obj.HookScript then
                obj._capriHideHooked = true
                obj:HookScript("OnShow", function(self)
                    if BagsEnabled() then
                        self:Hide()
                    end
                end)
            end
        end
    end
end

local function GetBagIcon(bagID)
    if bagID == 0 then return "Interface\\Buttons\\Button-Backpack-Up" end
    if bagID == KEYRING_ID then return "Interface\\Icons\\INV_Misc_Key_03" end

    local invID = nil
    if bagID >= 1 and bagID <= 4 then
        if ContainerIDToInventoryID then invID = ContainerIDToInventoryID(bagID) end
    elseif bagID >= 5 and bagID <= 11 then
        if BankButtonIDToInvSlotID then invID = BankButtonIDToInvSlotID(bagID - 4, 1) end
    end

    if invID then
        local texture = GetInventoryItemTexture("player", invID)
        if texture then return texture end
    end
    return "Interface\\PaperDoll\\UI-PaperDoll-Slot-Bag"
end

local function GetSlotButton(containerFrame, slot, slots)
    if not containerFrame then return nil end
    local name = containerFrame:GetName()
    if not name then return nil end

    local total = containerFrame.size or slots
    if total and total >= slot then
        local cand = _G[name .. "Item" .. (total - slot + 1)]
        if cand and cand.GetID and cand:GetID() == slot then
            return cand
        end
    end

    local direct = _G[name .. "Item" .. slot]
    if direct and direct.GetID and direct:GetID() == slot then
        return direct
    end

    local limit = math.max(total or 0, slots or 0, 36)
    for i = 1, limit do
        local b = _G[name .. "Item" .. i]
        if b and b.GetID and b:GetID() == slot then
            return b
        end
    end

    return direct
end

local normItemCache = {}
local normItemCacheCount = 0

local function ObtenerTextoBusquedaItem(link)
    if not link then return nil end
    local cached = normItemCache[link]
    if cached ~= nil then
        return cached ~= false and cached or nil
    end

    local linkName = string.match(link, "%[(.-)%]")
    local infoName, itemType, itemSubType
    if GetItemInfo then
        local n, _, _, _, _, t, st = GetItemInfo(link)
        infoName = n
        itemType = t
        itemSubType = st
    end

    local parts = {}
    if infoName and infoName ~= "" then
        parts[#parts + 1] = C.NormalizarTexto(infoName)
    end
    if linkName and linkName ~= "" and linkName ~= infoName then
        parts[#parts + 1] = C.NormalizarTexto(linkName)
    end
    if itemType and itemType ~= "" then
        parts[#parts + 1] = C.NormalizarTexto(itemType)
    end
    if itemSubType and itemSubType ~= "" then
        parts[#parts + 1] = C.NormalizarTexto(itemSubType)
    end

    if #parts == 0 then
        return nil
    end

    local joined = table.concat(parts, "\0")
    if infoName then
        if normItemCacheCount >= 1000 then
            wipe(normItemCache)
            normItemCacheCount = 0
        end
        normItemCache[link] = joined
        normItemCacheCount = normItemCacheCount + 1
    end
    return joined
end

local function SetSlotSearchVisual(button, mode)
    if button._capriSearchState == mode then
        if mode == "dim" then
            if button:GetAlpha() ~= 0.22 then button:SetAlpha(0.22) end
        else
            if button:GetAlpha() ~= 1 then button:SetAlpha(1) end
        end
        return
    end
    button._capriSearchState = mode
    if mode == "match" then
        button:SetAlpha(1)
        if button.capriSearchGlow then
            for _, t in ipairs(button.capriSearchGlow) do t:Show() end
        end
    elseif mode == "dim" then
        button:SetAlpha(0.22)
        if button.capriSearchGlow then
            for _, t in ipairs(button.capriSearchGlow) do t:Hide() end
        end
    else
        button:SetAlpha(1)
        if button.capriSearchGlow then
            for _, t in ipairs(button.capriSearchGlow) do t:Hide() end
        end
    end
end

local function AplicarFiltroBusquedaSlot(button, bagID, slotID, query, alreadyNorm)
    if not button then return end
    if not query or query == "" or bagID == nil or slotID == nil then
        SetSlotSearchVisual(button, "none")
        return
    end
    local q = alreadyNorm and query or C.NormalizarTexto(query)
    if q == "" then
        SetSlotSearchVisual(button, "none")
        return
    end

    local realSlot = (button.GetID and button:GetID() and button:GetID() > 0) and button:GetID() or slotID
    local link = GetContainerItemLink and GetContainerItemLink(bagID, realSlot)
    if link then
        local searchable = ObtenerTextoBusquedaItem(link)
        if searchable and string.find(searchable, q, 1, true) ~= nil then
            SetSlotSearchVisual(button, "match")
            return
        end
    end

    SetSlotSearchVisual(button, "dim")
end

local function AplicarFiltroBusquedaLista(bagsList, query, alreadyNorm, includeBankMain)
    local q = (query and query ~= "") and (alreadyNorm and query or C.NormalizarTexto(query)) or ""
    if includeBankMain then
        for slot = 1, 28 do
            local btn = _G["BankFrameItem" .. slot]
            if btn and btn:IsShown() then
                AplicarFiltroBusquedaSlot(btn, BANK_MAIN_ID, slot, q, true)
            end
        end
    end
    if not bagsList then return end
    for _, bag in ipairs(bagsList) do
        local list = _G.CapriHighlightRegistry and _G.CapriHighlightRegistry[bag]
        if list then
            for idx, btn in ipairs(list) do
                if btn and btn:IsShown() then
                    local slotID = (btn.GetID and btn:GetID() and btn:GetID() > 0) and btn:GetID() or idx
                    AplicarFiltroBusquedaSlot(btn, bag, slotID, q, true)
                end
            end
        end
    end
end

local BAG_SLOT_PX = 44

local function EnhanceSlot(button, bagID)
    if not button then return end

    if button.isEnhanced then
        button.capriBagID = bagID
        if button.GetWidth and math.abs((button:GetWidth() or 0) - BAG_SLOT_PX) > 0.5 then
            button:SetWidth(BAG_SLOT_PX)
            button:SetHeight(BAG_SLOT_PX)
            local nt = button:GetNormalTexture()
            if nt then
                nt:ClearAllPoints()
                nt:SetPoint("CENTER", button, "CENTER", 0, 0)
                local ntSz = math.floor(BAG_SLOT_PX * 1.73 + 0.5)
                nt:SetWidth(ntSz)
                nt:SetHeight(ntSz)
            end
        end
        if button.capriEmptyKey then
            if bagID == KEYRING_ID then
                button.capriEmptyKey:Show()
            else
                button.capriEmptyKey:Hide()
            end
        end
        return
    end

    button:SetWidth(BAG_SLOT_PX)
    button:SetHeight(BAG_SLOT_PX)

    local bg = button:CreateTexture(nil, "BACKGROUND")
    bg:SetTexture("Interface\\ChatFrame\\ChatFrameBackground")
    bg:SetVertexColor(0.015, 0.012, 0.008, 0.92)
    bg:SetPoint("TOPLEFT", button, "TOPLEFT", 1, -1)
    bg:SetPoint("BOTTOMRIGHT", button, "BOTTOMRIGHT", -1, 1)

    local nt = button:GetNormalTexture()
    if nt then
        nt:ClearAllPoints()
        nt:SetPoint("CENTER", button, "CENTER", 0, 0)
        local ntSz = math.floor(BAG_SLOT_PX * 1.73 + 0.5)
        nt:SetWidth(ntSz)
        nt:SetHeight(ntSz)
        nt:SetVertexColor(0.85, 0.72, 0.45, 0.85)
    end

    button.capriSearchGlow = C.BordeFino(button, 1.0, 0.84, 0.35, 1)
    for _, t in ipairs(button.capriSearchGlow) do t:Hide() end
    button._capriSearchState = "none"

    button.capriEmptyKey = button:CreateTexture(nil, "BORDER")
    button.capriEmptyKey:SetTexture("Interface\\Icons\\INV_Misc_Key_03")
    button.capriEmptyKey:SetPoint("TOPLEFT", button, "TOPLEFT", 2, -2)
    button.capriEmptyKey:SetPoint("BOTTOMRIGHT", button, "BOTTOMRIGHT", -2, 2)
    button.capriEmptyKey:SetTexCoord(0.08, 0.92, 0.08, 0.92)
    button.capriEmptyKey:SetAlpha(0.25)

    if bagID == KEYRING_ID then
        button.capriEmptyKey:Show()
    else
        button.capriEmptyKey:Hide()
    end

    button.capriBagID = bagID
    if not button.capriRaiseHooked and button.HookScript then
        button.capriRaiseHooked = true
        button:HookScript("OnMouseDown", function(self)
            local bid = self.capriBagID
            if bid and (bid == BANK_MAIN_ID or (bid >= 5 and bid <= 11)) then
                if _G.CapriRaiseBankWindow then pcall(_G.CapriRaiseBankWindow) end
            else
                if _G.CapriRaiseBagWindow then pcall(_G.CapriRaiseBagWindow) end
            end
        end)
    end

    button.isEnhanced = true
end

local function ForceOpenBags(bagArray)
    if not bagArray then return end
    for _, bag in ipairs(bagArray) do
        local slots = GetContainerNumSlots(bag)

        if bag == KEYRING_ID then
            local krSize = GetKeyRingSize and GetKeyRingSize() or 32
            if krSize > 0 then slots = krSize end
        end

        if slots and slots > 0 then
            local isOpen = false
            for i = 1, 15 do
                local f = _G["ContainerFrame" .. i]
                if f and f:IsVisible() and f:GetID() == bag then
                    isOpen = true
                    break
                end
            end

            if not isOpen then
                if bag == KEYRING_ID then
                    local toggleKR = C.OrigToggleKeyRing or ToggleKeyRing
                    if toggleKR then pcall(toggleKR) end
                else
                    if OpenBag then pcall(OpenBag, bag) end
                end
            end
        end
    end
end

-- =========================================================================
-- FÁBRICA DE ORDENADORES INDEPENDIENTES (UNO PARA MOCHILA, OTRO PARA BANCO)
-- =========================================================================

local hasBitBand = _G.bit and _G.bit.band

local function ObtenerItemID(link)
    if not link then return nil end
    local id = string.match(link, "item:(%d+)")
    return id and tonumber(id) or nil
end

local function PrioridadCategoria(itemType, itemSubType, quality, itemID)
    if itemID == 6948 then return 0 end
    if quality == 0 then return 90 end
    local t = C.NormalizarTexto(itemType)
    if string.find(t, "consum", 1, true) then return 10 end
    if string.find(t, "arma", 1, true) or string.find(t, "weapon", 1, true) then return 20 end
    if string.find(t, "armadura", 1, true) or string.find(t, "armor", 1, true) then return 25 end
    if string.find(t, "gema", 1, true) or string.find(t, "gem", 1, true) then return 30 end
    if string.find(t, "comerci", 1, true) or string.find(t, "trade", 1, true) then return 35 end
    if string.find(t, "receta", 1, true) or string.find(t, "recipe", 1, true) then return 40 end
    if string.find(t, "misi", 1, true) or string.find(t, "quest", 1, true) then return 45 end
    if string.find(t, "glifo", 1, true) or string.find(t, "glyph", 1, true) then return 50 end
    if string.find(t, "proyectil", 1, true) or string.find(t, "projectile", 1, true) then return 55 end
    return 60
end

local sorterCounter = 0

local function CrearOrdenador()
    sorterCounter = sorterCounter + 1
    local scanTooltip = CreateFrame("GameTooltip", "CapriBagScanTooltip" .. sorterCounter, UIParent, "GameTooltipTemplate")
    scanTooltip:SetOwner(UIParent, "ANCHOR_NONE")

    local state = {
        activo = false,
        modo = nil,
        bags = nil,
        timer = 0,
        pasos = 0,
        cacheWait = 0,
        statusHold = 0,
        waitConfirm = false,
        waitTimer = 0,
        lastBoardSig = nil,
        lastMoveKey = nil,
        sameMoveCount = 0,
        skippedSlots = {},
        knownFamily = {},
        onDone = nil,
        onStatus = nil,
    }

    local driver = CreateFrame("Frame")

    local function PuedeIrEnBolsa(itemFamily, bagFamily, itemID)
        if not bagFamily or bagFamily == 0 then return true end
        if itemID and state.knownFamily[itemID] == bagFamily then return true end
        if not itemFamily or itemFamily == 0 or not hasBitBand then return false end
        return hasBitBand(itemFamily, bagFamily) ~= 0
    end

    local function Detener(msg)
        state.activo = false
        state.waitConfirm = false
        state.waitTimer = 0
        state.lastBoardSig = nil
        state.lastMoveKey = nil
        state.sameMoveCount = 0
        state.skippedSlots = {}
        if CursorHasItem and CursorHasItem() then
            ClearCursor()
        end
        if msg and state.onStatus then
            state.statusHold = 2.2
            pcall(state.onStatus, msg)
        end
        if state.onDone then
            pcall(state.onDone)
        end
    end

    local function EjecutarPaso()
        if not state.activo then return end
        if (InCombatLockdown and InCombatLockdown()) or UnitIsDeadOrGhost("player") then
            Detener("No se puede organizar en combate")
            return
        end

        if CursorHasItem and CursorHasItem() then
            ClearCursor()
            return
        end

        local bags = state.bags
        if not bags then
            Detener(nil)
            return
        end

        local slotsInfo = {}
        local bagFamilies = {}
        local uncachedCount = 0
        local sigParts = {}

        for _, bag in ipairs(bags) do
            local numSlots = GetContainerNumSlots(bag) or 0
            if bag == KEYRING_ID and GetKeyRingSize then
                local kr = GetKeyRingSize()
                if kr and kr > 0 then numSlots = kr end
            end

            local _, bagFam = 0, 0
            if GetContainerNumFreeSlots then
                _, bagFam = GetContainerNumFreeSlots(bag)
            end
            bagFamilies[bag] = bagFam or 0

            for slot = 1, numSlots do
                local tex, count, locked, quality, _, _, link = GetContainerItemInfo(bag, slot)
                if locked then
                    return
                end
                link = link or (GetContainerItemLink and GetContainerItemLink(bag, slot))
                local hasItem = (tex ~= nil and link ~= nil)
                local itemID = hasItem and ObtenerItemID(link) or nil
                local name, _, infoQuality, iLevel, _, itemType, itemSubType, maxStack, equipLoc
                local itemFamily = 0

                if hasItem and link then
                    if GetItemInfo then
                        name, _, infoQuality, iLevel, _, itemType, itemSubType, maxStack, equipLoc = GetItemInfo(link)
                    end
                    if not name then
                        uncachedCount = uncachedCount + 1
                        scanTooltip:ClearLines()
                        if bag == BANK_MAIN_ID and BankButtonIDToInvSlotID then
                            scanTooltip:SetInventoryItem("player", BankButtonIDToInvSlotID(slot))
                        elseif bag == KEYRING_ID and KeyRingButtonIDToInvSlotID then
                            scanTooltip:SetInventoryItem("player", KeyRingButtonIDToInvSlotID(slot))
                        else
                            scanTooltip:SetBagItem(bag, slot)
                        end
                        name = string.match(link, "%[(.-)%]") or ""
                    end
                    if GetItemFamily then
                        itemFamily = GetItemFamily(link) or 0
                    end
                    if itemID and bagFamilies[bag] > 0 then
                        state.knownFamily[itemID] = bagFamilies[bag]
                    end
                end

                local slotKey = bag .. ":" .. slot
                sigParts[#sigParts + 1] = (itemID or 0) .. "x" .. (count or 0)
                slotsInfo[#slotsInfo + 1] = {
                    origIdx = #slotsInfo + 1,
                    key = slotKey,
                    skipped = state.skippedSlots[slotKey] == true,
                    bag = bag,
                    slot = slot,
                    bagFamily = bagFamilies[bag],
                    hasItem = hasItem,
                    link = link,
                    itemID = itemID,
                    count = count or 0,
                    maxStack = (maxStack and maxStack > 0) and maxStack or 1,
                    quality = infoQuality or quality or 1,
                    iLevel = iLevel or 0,
                    itemType = itemType or "",
                    itemSubType = itemSubType or "",
                    equipLoc = equipLoc or "",
                    name = name or "",
                    itemFamily = itemFamily,
                }
            end
        end

        if uncachedCount > 0 and state.cacheWait < 10 then
            state.cacheWait = state.cacheWait + 1
            return
        end

        local boardSig = table.concat(sigParts, ";")

        local function IntentarMover(src, dst)
            if src.key == dst.key then return false end
            local moveKey = src.key .. "->" .. dst.key
            if state.lastMoveKey == moveKey and state.lastBoardSig == boardSig then
                state.sameMoveCount = state.sameMoveCount + 1
                if state.sameMoveCount >= 3 then
                    state.skippedSlots[src.key] = true
                    state.skippedSlots[dst.key] = true
                    state.lastMoveKey = nil
                    state.sameMoveCount = 0
                    return false
                end
            else
                state.lastMoveKey = moveKey
                state.lastBoardSig = boardSig
                state.sameMoveCount = 1
            end
            state.waitConfirm = true
            state.waitTimer = 0
            PickupContainerItem(src.bag, src.slot)
            PickupContainerItem(dst.bag, dst.slot)
            return true
        end

        for i = 1, #slotsInfo do
            local dst = slotsInfo[i]
            if not dst.skipped and dst.hasItem and dst.itemID and dst.maxStack > 1 and dst.count < dst.maxStack then
                local bestSrc = nil
                for j = i + 1, #slotsInfo do
                    local cand = slotsInfo[j]
                    if not cand.skipped and cand.hasItem and cand.itemID == dst.itemID and cand.count < cand.maxStack then
                        if PuedeIrEnBolsa(cand.itemFamily, dst.bagFamily, cand.itemID) then
                            if not bestSrc or cand.count < bestSrc.count then
                                bestSrc = cand
                            end
                        end
                    end
                end
                if bestSrc then
                    if bestSrc.count > dst.count and PuedeIrEnBolsa(dst.itemFamily, bestSrc.bagFamily, dst.itemID) then
                        if IntentarMover(dst, bestSrc) then return end
                    else
                        if IntentarMover(bestSrc, dst) then return end
                    end
                end
            end
        end

        local items = {}
        for _, s in ipairs(slotsInfo) do
            if s.hasItem and not s.skipped then
                items[#items + 1] = {
                    origIdx = s.origIdx,
                    itemID = s.itemID,
                    count = s.count,
                    quality = s.quality,
                    iLevel = s.iLevel,
                    itemType = s.itemType,
                    itemSubType = s.itemSubType,
                    equipLoc = s.equipLoc,
                    name = s.name,
                    normName = C.NormalizarTexto(s.name),
                    itemFamily = s.itemFamily,
                    catPrio = PrioridadCategoria(s.itemType, s.itemSubType, s.quality, s.itemID),
                }
            end
        end

        table.sort(items, function(a, b)
            if a.catPrio ~= b.catPrio then return a.catPrio < b.catPrio end
            if a.itemType ~= b.itemType then return a.itemType < b.itemType end
            if a.itemSubType ~= b.itemSubType then return a.itemSubType < b.itemSubType end
            if a.quality ~= b.quality then return a.quality > b.quality end
            if a.equipLoc ~= b.equipLoc then return a.equipLoc < b.equipLoc end
            if a.iLevel ~= b.iLevel then return a.iLevel > b.iLevel end
            if a.normName ~= b.normName then return a.normName < b.normName end
            if a.itemID ~= b.itemID then return (a.itemID or 0) < (b.itemID or 0) end
            if a.count ~= b.count then return a.count > b.count end
            return a.origIdx < b.origIdx
        end)

        local targetItems = {}
        local usedItem = {}

        for idx, s in ipairs(slotsInfo) do
            if not s.skipped and s.bagFamily > 0 then
                for k, it in ipairs(items) do
                    if not usedItem[k] and PuedeIrEnBolsa(it.itemFamily, s.bagFamily, it.itemID) then
                        targetItems[idx] = it
                        usedItem[k] = true
                        break
                    end
                end
            end
        end

        for idx, s in ipairs(slotsInfo) do
            if not s.skipped and not targetItems[idx] and s.bagFamily == 0 then
                for k, it in ipairs(items) do
                    if not usedItem[k] then
                        targetItems[idx] = it
                        usedItem[k] = true
                        break
                    end
                end
            end
        end

        local slotSatisfied = {}
        for idx, s in ipairs(slotsInfo) do
            if s.skipped then
                slotSatisfied[idx] = true
            else
                local want = targetItems[idx]
                if want then
                    if s.hasItem and s.itemID == want.itemID and s.count == want.count then
                        slotSatisfied[idx] = true
                    end
                else
                    if not s.hasItem then
                        slotSatisfied[idx] = true
                    end
                end
            end
        end

        for idx, s in ipairs(slotsInfo) do
            local want = targetItems[idx]
            if want and not slotSatisfied[idx] then
                for srcIdx = 1, #slotsInfo do
                    if srcIdx ~= idx and not slotSatisfied[srcIdx] then
                        local cand = slotsInfo[srcIdx]
                        if cand.hasItem and cand.itemID == want.itemID and cand.count == want.count then
                            if PuedeIrEnBolsa(cand.itemFamily, s.bagFamily, cand.itemID) then
                                if not s.hasItem or PuedeIrEnBolsa(s.itemFamily, cand.bagFamily, s.itemID) then
                                    if IntentarMover(cand, s) then return end
                                else
                                    for emptyIdx = #slotsInfo, 1, -1 do
                                        local emp = slotsInfo[emptyIdx]
                                        if not emp.skipped and not emp.hasItem and emp.bagFamily == 0 then
                                            if IntentarMover(s, emp) then return end
                                        end
                                    end
                                end
                            end
                        end
                    end
                end
            end
        end

        Detener(state.modo == "bank" and "¡Banco organizado!" or "¡Mochila organizada!")
    end

    driver:SetScript("OnUpdate", function(_, elapsed)
        local dt = elapsed or 0
        if state.statusHold > 0 then
            state.statusHold = state.statusHold - dt
            if state.statusHold <= 0 then
                state.statusHold = 0
                if state.onDone then pcall(state.onDone) end
            end
        end

        if not state.activo then return end

        if state.waitConfirm then
            state.waitTimer = state.waitTimer + dt
            if state.waitTimer < 0.35 then
                return
            end
            state.waitConfirm = false
            state.waitTimer = 0
        end

        state.timer = state.timer + dt
        if state.timer < 0.04 then return end
        state.timer = 0
        state.pasos = state.pasos + 1
        if state.pasos > 600 then
            Detener("Ordenamiento finalizado")
            return
        end
        EjecutarPaso()
    end)

    return {
        Iniciar = function(modo, bags, onStatus, onDone)
            if (InCombatLockdown and InCombatLockdown()) or UnitIsDeadOrGhost("player") then
                if onStatus then
                    state.statusHold = 2.0
                    pcall(onStatus, "No puedes organizar en combate")
                end
                return
            end
            if CursorHasItem and CursorHasItem() then
                ClearCursor()
            end
            state.activo = true
            state.modo = modo
            state.bags = bags
            state.timer = 0
            state.pasos = 0
            state.cacheWait = 0
            state.statusHold = 0
            state.waitConfirm = false
            state.waitTimer = 0
            state.lastBoardSig = nil
            state.lastMoveKey = nil
            state.sameMoveCount = 0
            state.skippedSlots = {}
            state.onStatus = onStatus
            state.onDone = onDone
            if onStatus then
                pcall(onStatus, modo == "bank" and "Organizando banco..." or "Organizando mochila...")
            end
            EjecutarPaso()
        end,
        Detener = Detener,
        EstaActivo = function()
            return state.activo == true
        end,
        TieneMensajeActivo = function()
            return state.activo == true or (state.statusHold or 0) > 0
        end,
        NotificarUpdate = function()
            if state.activo then
                state.waitConfirm = false
                state.waitTimer = 0
            end
        end,
    }
end

C.BagShared = {
    KEYRING_ID = KEYRING_ID,
    BANK_MAIN_ID = BANK_MAIN_ID,
    mainBagsList = mainBagsList,
    bankBagsList = bankBagsList,
    bankAllBagsList = bankAllBagsList,
    media = C.BAG_MEDIA,
    colors = { ORO = ORO, ORO_CLARO = ORO_CLARO, TEXTO = TEXTO, TEXTO_SUAVE = TEXTO_SUAVE, VERDE = VERDE },
    BagsEnabled = BagsEnabled,
    BankEnabled = BankEnabled,
    CrearTextura = C.CrearTextura,
    CrearDegradado = C.CrearDegradado,
    CrearBorde9 = C.CrearBorde9,
    ColocarBorde9 = C.ColocarBorde9,
    BordeFino = C.BordeFino,
    ColorearBorde = C.ColorearBorde,
    StyleLeatherButton = C.StyleLeatherButton,
    CrearPanelOscuro = CrearPanelOscuro,
    CrearBotonCapri = CrearBotonCapri,
    CrearIconoCabecera = CrearIconoCabecera,
    CrearBuscador = CrearBuscador,
    CrearOrdenador = CrearOrdenador,
    GetBagIcon = GetBagIcon,
    GetSlotButton = GetSlotButton,
    AplicarFiltroBusquedaSlot = AplicarFiltroBusquedaSlot,
    AplicarFiltroBusquedaLista = AplicarFiltroBusquedaLista,
    EnhanceSlot = EnhanceSlot,
    StripFrameTextures = StripFrameTextures,
    ForceOpenBags = ForceOpenBags,
    RaiseFamily = RaiseFamily,
    CreateCfgRow = CreateCfgRow,
    CreateToggleRow = CreateToggleRow,
    EstilizarConfigFrame = EstilizarConfigFrame,
}

local loader = CreateFrame("Frame")
loader:RegisterEvent("VARIABLES_LOADED")
loader:SetScript("OnEvent", function()
    C.InitDB()
end)
