-- ============================================================
--  Recetas: barra de profesiones
-- ============================================================
local _G = _G or getfenv(0)
local unpack = _G.unpack or _G.table.unpack
local C = _G.CapriUI
local R = C.RecetasMod

local S, FN = R.S, R.FN
local ANIM, SCROLL, UI_AUX = R.ANIM, R.SCROLL, R.UI_AUX
local ENCANTAR, PROBADOR, HOGUERA = R.ENCANTAR, R.PROBADOR, R.HOGUERA
local M, T = C.BAG_MEDIA, C.media
local CrearBorde9, ColocarBorde9 = C.CrearBorde9, C.ColocarBorde9
local StyleLeatherButton, SetOutlineFont = C.StyleLeatherButton, C.SetOutlineFont

do
    local railFondo = CreateFrame("Frame", nil, S.frame)
    S.railFondo = railFondo
    railFondo:SetPoint("TOPLEFT", S.W + 10, -70)
    railFondo:SetSize(70, 340)
    railFondo:SetFrameLevel(S.frame:GetFrameLevel() + 2)
    if C.StyleWotLKWindow then
        C.StyleWotLKWindow(railFondo, true)
    end
    railFondo:EnableMouse(true)
    FN.ConectarFrente(railFondo)

    local railLabel = FN.Texto(railFondo, 10, S.ORO)
    S.railLabel = railLabel
    railLabel:SetPoint("TOP", railFondo, "TOP", 0, -10)
    railLabel:SetWidth(70)
    railLabel:SetJustifyH("CENTER")
    railLabel:SetText("CAMBIAR")
end

function FN.CrearRailBoton(i)
    local b = CreateFrame("Button", nil, S.railFondo)
    b:SetSize(54, 54)
    b:SetPoint("TOP", S.railFondo, "TOP", 0, -(28 + (i - 1) * 62))
    b:SetFrameLevel(S.railFondo:GetFrameLevel() + 5)
    b:RegisterForClicks("AnyUp")
    FN.ConectarFrente(b)

    b.bg = b:CreateTexture(nil, "BACKGROUND")
    b.bg:SetAllPoints()
    b.bg:SetTexture("Interface\\Buttons\\WHITE8X8")
    b.bg:SetVertexColor(0.06, 0.05, 0.04, 1)

    b.icono = FN.Icono(b, 50)
    b.icono:SetPoint("CENTER", b, "CENTER", 0, 0)
    b.icon = b.icono.icon

    b.borde = FN.BordeFino(b, 0.48, 0.38, 0.18, 0.8)
    b.glow = b:CreateTexture(nil, "BACKGROUND")
    b.glow:SetTexture(T .. "glow")
    b.glow:SetPoint("CENTER", b, "CENTER", 0, 0)
    b.glow:SetSize(64, 64)
    b.glow:SetVertexColor(1, 0.78, 0.35, 0.45)
    b.glow:Hide()

    b.hl = b:CreateTexture(nil, "HIGHLIGHT")
    b.hl:SetAllPoints()
    b.hl:SetTexture("Interface\\Buttons\\WHITE8X8")
    b.hl:SetVertexColor(1, 0.85, 0.45, 0.14)

    b:SetScript("OnClick", function(self)
        FN.TraerAlFrente()
        if not self.profName then return end
        if FN.NombreVentana(self.profName) ~= S.actual and self.profName ~= S.actual then
            FN.IrAProfesion(self.profName)
        end
    end)
    b:SetScript("OnEnter", function(self)
        if not self.profName then return end
        GameTooltip:SetOwner(self, "ANCHOR_LEFT")
        GameTooltip:SetText(self.profName, 1, 0.82, 0.3, 1, true)
        if self.profRank then
            GameTooltip:AddLine("Habilidad " .. self.profRank .. " / " .. (self.profMax or 0), 0.9, 0.85, 0.7)
        end
        GameTooltip:AddLine("Toca para cambiar de profesión", 0.65, 0.6, 0.5)
        GameTooltip:Show()
    end)
    b:SetScript("OnLeave", function()
        GameTooltip:Hide()
    end)

    S.railBtns[i] = b
    return b
end

-- ------------------------------------------------------------
--  Tablas de profesiones construidas a partir de profesiones/*.lua
-- ------------------------------------------------------------
local function ConstruirTablasProfesiones()
    S.CON_VENTANA = {}
    S.ICONOS_PROF = {}
    S.VENTANA_PROF = {}
    S.HECHIZO_PROF = {}
    S.ALIAS_ICONO = {}

    for _, def in ipairs(R.PROFESIONES) do
        for _, nombre in ipairs(def.nombres or {}) do
            if def.conVentana ~= false then
                S.CON_VENTANA[nombre] = true
            end
            if def.icono then
                S.ICONOS_PROF[nombre] = def.icono
            end
        end
        if def.ventana then
            for k, v in pairs(def.ventana) do S.VENTANA_PROF[k] = v end
        end
        if def.hechizo then
            for k, v in pairs(def.hechizo) do S.HECHIZO_PROF[k] = v end
        end
        if def.aliasIcono then
            for k, v in pairs(def.aliasIcono) do S.ALIAS_ICONO[k] = v end
        end
    end
end

ConstruirTablasProfesiones()

function FN.NombreVentana(nombre)
    return S.VENTANA_PROF[nombre] or nombre
end

function FN.NombreHechizo(nombre)
    return S.HECHIZO_PROF[nombre] or nombre
end

function FN.ListaProfesiones()
    local res, vistos = {}, {}
    local num = GetNumSkillLines and GetNumSkillLines() or 0
    for i = 1, num do
        local nombre, cabecera, _, rango, _, _, maximo = GetSkillLineInfo(i)
        if nombre and not cabecera and rango and rango > 0 and not vistos[nombre]
            and S.CON_VENTANA[nombre] then
            vistos[nombre] = true
            res[#res + 1] = { nombre = nombre, rank = rango, max = maximo or 0 }
        end
    end
    return res
end

function FN.IconoProfesion(nombre)
    local candidatos = { nombre, S.VENTANA_PROF[nombre], S.ALIAS_ICONO[nombre] }
    for _, n in ipairs(candidatos) do
        if n then
            local icono = select(3, GetSpellInfo(n))
            if icono then return icono end
        end
    end
    return S.ICONOS_PROF[nombre] or "Interface\\Icons\\INV_Misc_QuestionMark"
end

function FN.ConstruirRail(nombreActual)
    local profesiones = FN.ListaProfesiones()
    local encontrada = false
    for _, p in ipairs(profesiones) do
        if FN.NombreVentana(p.nombre) == nombreActual or p.nombre == nombreActual
            or FN.NombreVentana(nombreActual) == p.nombre then
            encontrada = true
        end
    end
    if not encontrada and nombreActual then
        local rango, maximo = select(2, GetTradeSkillLine())
        profesiones[#profesiones + 1] = { nombre = nombreActual, rank = rango or 0, max = maximo or 0 }
    end

    for i, p in ipairs(profesiones) do
        local b = S.railBtns[i] or FN.CrearRailBoton(i)
        b.profName = p.nombre
        b.profRank = p.rank
        b.profMax = p.max
        b.icon:SetTexture(FN.IconoProfesion(p.nombre))
        local esActual = (FN.NombreVentana(p.nombre) == nombreActual or p.nombre == nombreActual
            or FN.NombreVentana(nombreActual) == p.nombre)
        if esActual then
            FN.ColorearBorde(b.borde, 0.95, 0.78, 0.42, 1)
            b.glow:Show()
        else
            FN.ColorearBorde(b.borde, 0.48, 0.38, 0.18, 0.8)
            b.glow:Hide()
        end
        b:Show()
    end

    for i = #profesiones + 1, #S.railBtns do
        S.railBtns[i]:Hide()
    end

    if #profesiones <= 1 then
        S.railFondo:Hide()
        for _, b in ipairs(S.railBtns) do b:Hide() end
        FN.AjustarEscalaPantalla()
        return
    end

    S.railFondo:Show()
    local alto = 46 + #profesiones * 62
    S.railFondo:SetHeight(alto)
    ColocarBorde9(S.railFondoBorde, 70, alto, 16)
    S.railLabel:Show()
    FN.AjustarEscalaPantalla()
end
