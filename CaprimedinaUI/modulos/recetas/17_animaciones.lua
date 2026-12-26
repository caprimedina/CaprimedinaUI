-- ============================================================
--  Recetas: animaciones de fabricación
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

ANIM.dir    = "Interface\\AddOns\\CaprimedinaUI\\texturas\\anim\\"
ANIM.frames = 8

-- Las tablas de animación se generan con lo declarado en profesiones/*.lua
ANIM.prof = {}
ANIM.datos = {
    artesania = { fps = 10, titulo = "Fabricando" },
}

for _, def in ipairs(R.PROFESIONES) do
    local clave = def.anim
    if clave then
        if def.animDatos then
            ANIM.datos[clave] = def.animDatos
        end
        for _, nombre in ipairs(def.nombres or {}) do
            ANIM.prof[nombre] = clave
        end
        for _, nombre in ipairs(def.animAlias or {}) do
            ANIM.prof[nombre] = clave
        end
    end
end

ANIM.profNorm = {}
for k, v in pairs(ANIM.prof) do
    ANIM.profNorm[FN.NormalizarTexto(k)] = v
end

ANIM.palabras = {
    { "runa",       "forja_runas" },
    { "rune",       "forja_runas" },
    { "venen",      "venenos" },
    { "poison",     "venenos" },
    { "cocin",      "cocina" },
    { "cook",       "cocina" },
    { "herrer",     "herreria" },
    { "blacksmith", "herreria" },
    { "fundi",      "fundicion" },
    { "smelt",      "fundicion" },
    { "miner",      "fundicion" },
    { "alquim",     "alquimia" },
    { "alchem",     "alquimia" },
    { "sastr",      "sastreria" },
    { "costur",     "sastreria" },
    { "tailor",     "sastreria" },
    { "peleter",    "peleteria" },
    { "leather",    "peleteria" },
    { "encant",     "encantamiento" },
    { "enchant",    "encantamiento" },
    { "joyer",      "joyeria" },
    { "jewel",      "joyeria" },
    { "inscrip",    "inscripcion" },
    { "inscript",   "inscripcion" },
    { "ingenier",   "ingenieria" },
    { "engineer",   "ingenieria" },
    { "auxil",      "auxilios" },
    { "first aid",  "auxilios" },
}

function ANIM.ResolverClave(profesion)
    if not profesion or profesion == "" or profesion == "UNKNOWN" then
        return "artesania"
    end
    if ANIM.prof[profesion] then
        return ANIM.prof[profesion]
    end
    local norm = FN.NormalizarTexto(profesion)
    if ANIM.profNorm[norm] then
        return ANIM.profNorm[norm]
    end
    for _, par in ipairs(ANIM.palabras) do
        if string.find(norm, par[1], 1, true) then
            return par[2]
        end
    end
    return "artesania"
end

function ANIM.Construir()
    local escena = CreateFrame("Frame", nil, S.frame)
    escena:SetSize(176, 198)
    escena:SetPoint("BOTTOM", S.frame, "BOTTOM", 0, 66)
    escena:SetFrameLevel(S.frame:GetFrameLevel() + 25)
    escena:SetBackdrop({ bgFile = "Interface\\Buttons\\WHITE8X8" })
    escena:SetBackdropColor(0.06, 0.058, 0.056, 1)
    FN.BordeFino(escena, 0.74, 0.58, 0.22, 1)
    escena:EnableMouse(false)
    escena:Hide()
    ANIM.escena = escena

    escena.halo = escena:CreateTexture(nil, "BACKGROUND")
    escena.halo:SetTexture(T .. "glow")
    escena.halo:SetSize(196, 196)
    escena.halo:SetPoint("CENTER", escena, "CENTER", 0, 4)
    escena.halo:SetVertexColor(1, 0.72, 0.30, 0.28)

    escena.titulo = FN.Texto(escena, 13, S.ORO_CLARO)
    escena.titulo:SetPoint("TOP", escena, "TOP", 0, -10)
    escena.titulo:SetJustifyH("CENTER")
    escena.titulo:SetWidth(164)
    escena.titulo:SetText("")

    escena.tex = escena:CreateTexture(nil, "ARTWORK")
    escena.tex:SetSize(128, 128)
    escena.tex:SetPoint("TOP", escena, "TOP", 0, -30)

    escena.sub = FN.Texto(escena, 10, S.TEXTO_SUAVE)
    escena.sub:SetPoint("BOTTOM", escena, "BOTTOM", 0, 24)
    escena.sub:SetJustifyH("CENTER")
    escena.sub:SetWidth(160)
    escena.sub:SetText("")

    escena.barraFondo = escena:CreateTexture(nil, "ARTWORK")
    escena.barraFondo:SetTexture("Interface\\Buttons\\WHITE8X8")
    escena.barraFondo:SetVertexColor(0.11, 0.085, 0.05, 1)
    escena.barraFondo:SetPoint("BOTTOMLEFT", 16, 12)
    escena.barraFondo:SetPoint("BOTTOMRIGHT", -16, 12)
    escena.barraFondo:SetHeight(6)

    escena.barra = escena:CreateTexture(nil, "OVERLAY")
    escena.barra:SetTexture("Interface\\TargetingFrame\\UI-StatusBar")
    escena.barra:SetVertexColor(0.95, 0.68, 0.18, 0.95)
    escena.barra:SetPoint("BOTTOMLEFT", 17, 13)
    escena.barra:SetHeight(4)
    escena.barra:SetWidth(1)

    local escenaFps = 10
    local escenaFrame = 0
    local escenaAcum = 0
    local escenaAlpha = 0
    local escenaDestino = 0
    local escenaEspera = 0

    local function aplicarFrame()
        local f = escenaFrame
        escena.tex:SetTexCoord(f / ANIM.frames, (f + 1) / ANIM.frames, 0, 1)
    end

    local function coincideReceta(nombreCast, receta)
        if not receta or receta == "" or not nombreCast or nombreCast == "" then
            return false
        end
        if nombreCast == receta then return true end
        local lc = string.lower(nombreCast)
        local lr = string.lower(receta)
        return string.find(lc, lr, 1, true) ~= nil or string.find(lr, lc, 1, true) ~= nil
    end

    local function esCraftDeReceta(nombreCast, isTradeSkill)
        if isTradeSkill == true or isTradeSkill == 1 then
            return true
        end
        if GetTradeskillRepeatCount and GetTradeskillRepeatCount() > 0 then
            return true
        end
        if ANIM.nombreCastActivo and nombreCast and nombreCast ~= "" then
            if nombreCast == ANIM.nombreCastActivo then
                return true
            end
        end
        local receta = (S.seleccion and S.seleccion ~= HOGUERA.INDEX and GetTradeSkillInfo and GetTradeSkillInfo(S.seleccion))
            or ANIM.craftReceta
        if coincideReceta(nombreCast, receta) or coincideReceta(nombreCast, ANIM.craftReceta) then
            return true
        end
        if ANIM.craftsRestantes and ANIM.craftsRestantes > 0 then
            if not ANIM.nombreCastActivo or not nombreCast or nombreCast == "" then
                return true
            end
        end
        return GetTime() < (ANIM.ultimoCraft or 0) + 6
    end

    ANIM.EsCraftDeReceta = esCraftDeReceta

    function ANIM.Iniciar(nombreCast, isTradeSkill)
        if not S.frame or not S.frame:IsShown() then return end

        local profesion
        if GetTradeSkillLine then
            local linea = select(1, GetTradeSkillLine())
            if linea and linea ~= "" and linea ~= "UNKNOWN" then
                profesion = linea
            end
        end
        if not profesion then profesion = S.actual end

        local clave = ANIM.ResolverClave(profesion)
        local datos = (clave and ANIM.datos[clave]) or ANIM.datos.artesania
        if not datos or not esCraftDeReceta(nombreCast, isTradeSkill) then
            ANIM.craftActivo = false
            ANIM.castEnCurso = false
            ANIM.loteTotal = 0
            ANIM.loteHechos = 0
            ANIM.craftsRestantes = 0
            ANIM.craftsTotal = 0
            ANIM.craftsHechos = 0
            ANIM.nombreCastActivo = nil
            escenaDestino = 0
            return
        end

        local rep = (GetTradeskillRepeatCount and GetTradeskillRepeatCount()) or 0
        if rep > 0 or (ANIM.loteTotal and ANIM.loteTotal > 1 and (ANIM.craftsRestantes or 0) > 0) then
            local totalLote = math.max(ANIM.loteTotal or 0, rep)
            ANIM.loteTotal = totalLote
            ANIM.craftsTotal = totalLote
            ANIM.craftsHechos = ANIM.loteHechos or 0
            ANIM.craftsRestantes = math.max(0, totalLote - ANIM.craftsHechos)
        end

        ANIM.craftActivo = true
        ANIM.castEnCurso = true
        ANIM.ultimoCraft = GetTime()
        if nombreCast and nombreCast ~= "" then
            ANIM.nombreCastActivo = nombreCast
        end

        local mismaEscena = escena:IsShown() and (ANIM.claveActual == clave)
        ANIM.claveActual = clave
        escenaFps = datos.fps or 10
        if not mismaEscena then
            escenaFrame = 0
            escenaAcum = 0
            escena.tex:SetTexture(ANIM.dir .. clave .. ".tga")
            aplicarFrame()
        end

        local tituloTexto = datos.titulo or profesion or "Fabricando"
        if ANIM.craftsTotal and ANIM.craftsTotal > 1 then
            local pasoActual = math.min(ANIM.craftsTotal, (ANIM.craftsHechos or 0) + 1)
            tituloTexto = string.format("%s (%d/%d)", tituloTexto, pasoActual, ANIM.craftsTotal)
        end
        escena.titulo:SetText(tituloTexto)

        local receta = (S.seleccion and S.seleccion ~= HOGUERA.INDEX and GetTradeSkillInfo and GetTradeSkillInfo(S.seleccion))
            or ANIM.craftReceta
            or nombreCast
        if receta and #receta > 26 then
            receta = string.sub(receta, 1, 25) .. "..."
        end
        escena.sub:SetText(receta or "")

        if not mismaEscena then
            escena.barra:SetWidth(1)
        end

        escenaDestino = 1
        escenaEspera = 0
        if not escena:IsShown() then
            escenaAlpha = 0
            escena:SetAlpha(0)
            escena:Show()
        end
    end

    function ANIM.Detener(inmediato, enLote)
        if inmediato then
            ANIM.craftActivo = false
            ANIM.castEnCurso = false
            ANIM.loteTotal = 0
            ANIM.loteHechos = 0
            ANIM.craftsRestantes = 0
            ANIM.craftsTotal = 0
            ANIM.craftsHechos = 0
            ANIM.nombreCastActivo = nil
            escenaDestino = 0
            escenaEspera = 0
            return
        end
        escenaDestino = 0
        escenaEspera = enLote and 1.80 or 0.45
    end

    function ANIM.Ocultar()
        escena:Hide()
        escenaAlpha = 0
        escenaDestino = 0
        escenaEspera = 0
        ANIM.craftActivo = false
        ANIM.castEnCurso = false
        ANIM.loteTotal = 0
        ANIM.loteHechos = 0
        ANIM.craftsRestantes = 0
        ANIM.craftsTotal = 0
        ANIM.craftsHechos = 0
        ANIM.nombreCastActivo = nil
        ANIM.claveActual = nil
    end

    escena:SetScript("OnUpdate", function(self, dt)
        dt = dt or 0

        if escenaDestino == 0 and escenaEspera > 0 then
            escenaEspera = escenaEspera - dt
        end

        local puedeFundir = (escenaDestino ~= 0) or (escenaEspera <= 0)
        if puedeFundir and escenaAlpha ~= escenaDestino then
            local velocidad = (escenaDestino > escenaAlpha) and 5.5 or 4.0
            if escenaAlpha < escenaDestino then
                escenaAlpha = math.min(escenaDestino, escenaAlpha + dt * velocidad)
            else
                escenaAlpha = math.max(escenaDestino, escenaAlpha - dt * velocidad)
            end
            self:SetAlpha(escenaAlpha)
            if escenaAlpha <= 0.001 and escenaDestino == 0 then
                self:Hide()
                ANIM.craftActivo = false
                ANIM.castEnCurso = false
                ANIM.claveActual = nil
                local rep = (GetTradeskillRepeatCount and GetTradeskillRepeatCount()) or 0
                if rep <= 0 and (ANIM.craftsRestantes or 0) <= 0 then
                    ANIM.loteTotal = 0
                    ANIM.loteHechos = 0
                    ANIM.craftsRestantes = 0
                    ANIM.craftsTotal = 0
                    ANIM.craftsHechos = 0
                    ANIM.nombreCastActivo = nil
                end
                return
            end
        end
        if escenaAlpha <= 0 then return end

        escenaAcum = escenaAcum + dt
        local paso = 1 / (escenaFps or 10)
        if escenaAcum >= paso then
            escenaAcum = escenaAcum % paso
            escenaFrame = (escenaFrame + 1) % ANIM.frames
            aplicarFrame()
        end

        local _, _, trans = FN.InfoCast()
        if trans then
            trans = math.max(0, math.min(1, trans))
            self.barra:SetWidth(math.max(1, 142 * trans))
        elseif UI_AUX.castCompletado then
            self.barra:SetWidth(142)
        end

        self.halo:SetVertexColor(1, 0.72, 0.30, 0.20 + 0.10 * math.abs(math.sin(GetTime() * 2.2)))
    end)
end

ANIM.Construir()
