-- ============================================================
--  Recetas: controles y utilidades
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

function FN.BordeFino(f, r, g, b, a)
    local texturas = {}
    for i = 1, 4 do
        local t = f:CreateTexture(nil, "OVERLAY")
        t:SetTexture("Interface\\Buttons\\WHITE8X8")
        t:SetVertexColor(r or 0.55, g or 0.42, b or 0.20, a or 0.85)
        texturas[i] = t
    end

    local function colocar()
        texturas[1]:ClearAllPoints()
        texturas[1]:SetPoint("TOPLEFT", 0, 0)
        texturas[1]:SetPoint("TOPRIGHT", 0, 0)
        texturas[1]:SetHeight(1)
        texturas[2]:ClearAllPoints()
        texturas[2]:SetPoint("BOTTOMLEFT", 0, 0)
        texturas[2]:SetPoint("BOTTOMRIGHT", 0, 0)
        texturas[2]:SetHeight(1)
        texturas[3]:ClearAllPoints()
        texturas[3]:SetPoint("TOPLEFT", 0, -1)
        texturas[3]:SetPoint("BOTTOMLEFT", 0, 1)
        texturas[3]:SetWidth(1)
        texturas[4]:ClearAllPoints()
        texturas[4]:SetPoint("TOPRIGHT", 0, -1)
        texturas[4]:SetPoint("BOTTOMRIGHT", 0, 1)
        texturas[4]:SetWidth(1)
    end

    colocar()
    f:HookScript("OnSizeChanged", colocar)
    return texturas
end

function FN.ColorearBorde(texturas, r, g, b, a)
    if not texturas then return end
    for _, t in ipairs(texturas) do
        t:SetVertexColor(r, g, b, a or 0.95)
    end
end

function FN.MostrarBorde(texturas, mostrar)
    if not texturas then return end
    for _, t in ipairs(texturas) do
        if mostrar then t:Show() else t:Hide() end
    end
end

function FN.Texto(parent, tam, color)
    local fs = parent:CreateFontString(nil, "OVERLAY")
    SetOutlineFont(fs, tam)
    fs:SetTextColor(unpack(color or S.TEXTO))
    return fs
end

function FN.Icono(parent, tam)
    local f = CreateFrame("Frame", nil, parent)
    f:SetSize(tam, tam)

    local fondo = f:CreateTexture(nil, "BACKGROUND")
    fondo:SetAllPoints()
    fondo:SetTexture("Interface\\Buttons\\WHITE8X8")
    fondo:SetVertexColor(0.05, 0.05, 0.05, 1)

    f.icon = f:CreateTexture(nil, "ARTWORK")
    f.icon:SetPoint("TOPLEFT", 1, -1)
    f.icon:SetPoint("BOTTOMRIGHT", -1, 1)
    f.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)

    f.marco = f:CreateTexture(nil, "BORDER")
    f.marco:SetTexture("Interface\\Buttons\\UI-Quickslot2")
    f.marco:SetPoint("CENTER", f, "CENTER", 0, 0)
    f.marco:SetSize(tam * 1.62, tam * 1.62)
    f.marco:SetVertexColor(0.85, 0.78, 0.62, 0.45)

    f.borde = FN.BordeFino(f, 0.50, 0.49, 0.48, 1)

    f.SetCalidad = function(self, rarity)
        if rarity and rarity >= 2 and GetItemQualityColor then
            local r, g, b = GetItemQualityColor(rarity)
            FN.ColorearBorde(self.borde, r, g, b, 1)
        else
            FN.ColorearBorde(self.borde, 0.50, 0.49, 0.48, 1)
        end
    end

    return f
end

function FN.Boton(parent, texto, w, h, primario)
    local b = C.CreateStyledButton(parent, texto, w, h, primario)
    if C.StyleWotLKButton then
        C.StyleWotLKButton(b, primario)
    else
        StyleLeatherButton(b)
    end
    SetOutlineFont(b.text, 14)
    FN.ConectarFrente(b)
    return b
end

function FN.Panel(parent, x, y, w, h)
    local f = CreateFrame("Frame", nil, parent)
    f:SetPoint("TOPLEFT", x, -y)
    f:SetSize(w, h)
    f:SetBackdrop({ bgFile = "Interface\\Buttons\\WHITE8X8" })
    f:SetBackdropColor(0.055, 0.054, 0.054, 1)
    FN.BordeFino(f, 0.40, 0.39, 0.38, 1)
    f:EnableMouse(true)
    FN.ConectarFrente(f)
    return f
end

function FN.Remache(x, y)
end

function FN.Habilitar(b, activo)
    if activo then
        b:EnableMouse(true)
        b:SetAlpha(1)
    else
        b:EnableMouse(false)
        b:SetAlpha(0.42)
    end
end

function FN.Disponibles(index)
    if not index then return 0 end
    if index == HOGUERA.INDEX then
        return HOGUERA.EstaAprendida() and 1 or 0
    end

    local num = GetTradeSkillNumReagents(index) or 0

    -- Las recetas que no gastan materiales (Forja de runas del caballero
    -- de la muerte, por ejemplo) no deben bloquearse por falta de
    -- componentes. Solo se comprueba el enfriamiento de la receta.
    if num == 0 then
        if GetTradeSkillCooldown then
            local inicio, duracion = GetTradeSkillCooldown(index)
            if inicio and inicio > 0 and (inicio + (duracion or 0)) > GetTime() then
                return 0
            end
        end
        return 1
    end

    local n = select(3, GetTradeSkillInfo(index))
    if type(n) == "number" and n > 0 then
        return n
    end

    local maximo = 999
    for r = 1, num do
        local _, _, req, have = GetTradeSkillReagentInfo(index, r)
        if req and req > 0 then
            maximo = math.min(maximo, math.floor((have or 0) / req))
        end
    end
    if maximo == 999 then
        maximo = 0
    end
    return maximo
end

function FN.SlotLabel(equip)
    if not equip or equip == "" then
        return "Sin casilla"
    end
    return S.SLOT_LABEL[equip] or _G[equip] or equip
end

function FN.InfoItem(index)
    if index == HOGUERA.INDEX then
        local nombre, _, icono = HOGUERA.ObtenerInfo()
        return nombre, "Utilidad", "Invocación", nil, nil, 1, icono
    end
    local link = GetTradeSkillItemLink and GetTradeSkillItemLink(index)
    if link then
        local nombre, _, rarity, _, _, clase, sub, _, equip, tex = GetItemInfo(link)
        return nombre, clase, sub, equip, link, rarity, tex
    end
    return nil
end

function FN.InfoReagent(index, r)
    if index == HOGUERA.INDEX then return nil, nil end
    local link = GetTradeSkillReagentItemLink and GetTradeSkillReagentItemLink(index, r)
    if link then
        local _, _, rarity = GetItemInfo(link)
        return link, rarity
    end
    return nil, nil
end

function FN.TextoTipo(tipo)
    local d = S.DIF[tipo]
    if d then return d[1], d[2] end
    return nil
end

function FN.ColorTipo(tipo)
    local _, c = FN.TextoTipo(tipo)
    return c or S.TEXTO
end

function UI_AUX.FormatearTiempo(seg)
    seg = math.max(0, math.ceil(seg or 0))
    if seg >= 3600 then
        local h = math.floor(seg / 3600)
        local m = math.floor((seg % 3600) / 60)
        return string.format("%dh %dm", h, m)
    elseif seg >= 60 then
        local m = math.floor(seg / 60)
        local s = seg % 60
        return string.format("%dm %ds", m, s)
    end
    return seg .. " s"
end

function FN.NormalizarTexto(s)
    if not s or s == "" then return "" end
    s = string.lower(s)
    local mapa = {
        ["á"] = "a", ["Á"] = "a",
        ["é"] = "e", ["É"] = "e",
        ["í"] = "i", ["Í"] = "i",
        ["ó"] = "o", ["Ó"] = "o",
        ["ú"] = "u", ["Ú"] = "u",
        ["ü"] = "u", ["Ü"] = "u",
        ["ñ"] = "n", ["Ñ"] = "n",
    }
    for k, v in pairs(mapa) do
        s = string.gsub(s, k, v)
    end
    return s
end
