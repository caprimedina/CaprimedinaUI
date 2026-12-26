-- ============================================================
--  Recetas: búsqueda de hechizos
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

function FN.BuscarHechizo(nombres, iconoObjetivo)
    if not GetSpellName or not BOOKTYPE_SPELL then return nil end

    for _, objetivo in ipairs(nombres) do
        local objLower = string.lower(objetivo)
        for i = 1, 300 do
            local n = GetSpellName(i, BOOKTYPE_SPELL)
            if not n then break end
            if string.lower(n) == objLower then
                return i
            end
        end
    end

    if iconoObjetivo and iconoObjetivo ~= "Interface\\Icons\\INV_Misc_QuestionMark" and GetSpellTexture then
        local icoLower = string.lower(iconoObjetivo)
        for i = 1, 300 do
            local n = GetSpellName(i, BOOKTYPE_SPELL)
            if not n then break end
            local tex = GetSpellTexture(i, BOOKTYPE_SPELL)
            if tex and string.lower(tex) == icoLower then
                return i
            end
        end
    end

    return nil
end

function FN.CandidatosHechizo(nombre)
    local listaCand = {}
    local function agregar(n)
        if n and n ~= "" then
            for _, x in ipairs(listaCand) do
                if x == n then return end
            end
            listaCand[#listaCand + 1] = n
        end
    end
    agregar(FN.NombreHechizo(nombre))
    if nombre == "Minería" or nombre == "Mining" then
        agregar("Fundición")
        agregar("Fundir")
        agregar("Fundición de minerales")
        agregar("Smelting")
        agregar("Smelt")
    end
    if nombre == "Sastrería" or nombre == "Costura" or nombre == "Tailoring" then
        agregar("Sastrería")
        agregar("Costura")
        agregar("Tailoring")
    end
    if nombre == "Encantamiento" or nombre == "Enchantamiento" or nombre == "Enchanting" then
        agregar("Encantamiento")
        agregar("Enchantamiento")
        agregar("Enchanting")
    end
    agregar(nombre)
    agregar(FN.NombreVentana(nombre))
    return listaCand
end

function FN.LanzarHechizo(nombre)
    local candidatos = FN.CandidatosHechizo(nombre)
    local iconoObj = FN.IconoProfesion(nombre)
    local idx = FN.BuscarHechizo(candidatos, iconoObj)
    if idx and CastSpell then
        CastSpell(idx, BOOKTYPE_SPELL)
        return true
    end
    return false
end

function FN.EsVentanaObjetivo(ventana, nombre)
    if S.actual == ventana or S.actual == nombre then return true end
    local linea = GetTradeSkillLine()
    return linea == ventana or linea == nombre or linea == FN.NombreVentana(nombre)
end

S.switchTimer = CreateFrame("Frame")
S.switchTimer:Hide()

function FN.IrAProfesion(nombre)
    local ventana = FN.NombreVentana(nombre)
    if not ventana then return end
    local anterior = S.actual

    FN.LanzarHechizo(nombre)

    local fase = 1
    local acumulado = 0
    S.switchTimer:Show()
    S.switchTimer:SetScript("OnUpdate", function(self, dt)
        acumulado = acumulado + (dt or 0)
        if fase == 1 and acumulado >= 0.35 then
            if FN.EsVentanaObjetivo(ventana, nombre) then
                self:SetScript("OnUpdate", nil)
                self:Hide()
                return
            end
            if _G.TradeSkillFrame and _G.TradeSkillFrame:IsShown() then
                CloseTradeSkill()
            end
            fase = 2
            acumulado = 0
        elseif fase == 2 and acumulado >= 0.35 then
            FN.LanzarHechizo(nombre)
            fase = 3
            acumulado = 0
        elseif fase == 3 and acumulado >= 1.2 then
            self:SetScript("OnUpdate", nil)
            self:Hide()
            if not FN.EsVentanaObjetivo(ventana, nombre) and anterior and anterior ~= ventana then
                FN.LanzarHechizo(anterior)
                if DEFAULT_CHAT_FRAME then
                    DEFAULT_CHAT_FRAME:AddMessage("|cffffd200CaprimedinaUI:|r No se pudo abrir "
                        .. ventana .. ". Se reabrió " .. anterior .. ".")
                end
            end
        end
    end)
end
