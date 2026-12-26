-- ============================================================
--  Recetas: gancho con Blizzard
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

S.blizzard = _G.TradeSkillFrame

function FN.OcultarBlizzard()
    local blizzard = S.blizzard
    if not S.habilitado or not blizzard then return end
    blizzard.capriOculto = true
    blizzard:SetAlpha(0)
    blizzard:EnableMouse(false)
    blizzard:ClearAllPoints()
    blizzard:SetPoint("TOPLEFT", UIParent, "TOPLEFT", -9999, 9999)
end

function FN.RestaurarBlizzard()
    if not S.blizzard then S.blizzard = _G.TradeSkillFrame end
    local blizzard = S.blizzard
    if not blizzard then return end
    blizzard.capriOculto = false
    blizzard:SetAlpha(1)
    blizzard:EnableMouse(true)
    blizzard:ClearAllPoints()
    blizzard:SetPoint("CENTER", UIParent, "CENTER", 0, 0)
end

function FN.AplicarHabilitado()
    S.habilitado = not (type(CaprimedinaUIDB) == "table" and CaprimedinaUIDB.enableRecetas == false)

    if S.habilitado then
        if not (GetTradeSkillLine and GetTradeSkillLine()) then
            FN.OcultarBlizzard()
        end
    else
        FN.RestaurarBlizzard()
        S.cerrando = true
        if S.frame then S.frame:Hide() end
        S.cerrando = false
        FN.OcultarCast(true)
    end
end

C.RecetasAplicar = FN.AplicarHabilitado

function FN.EngancharBlizzard()
    local blizzard = S.blizzard
    if not blizzard or blizzard.capriEnganchado then return end
    blizzard.capriEnganchado = true

    local antiguoShow = blizzard.Show
    blizzard.Show = function(self)
        antiguoShow(self)
        if self.capriOculto then
            self:SetAlpha(0)
            self:EnableMouse(false)
            self:ClearAllPoints()
            self:SetPoint("TOPLEFT", UIParent, "TOPLEFT", -9999, 9999)
        end
    end

    local antiguoSetPoint = blizzard.SetPoint
    blizzard.SetPoint = function(self, ...)
        if self.capriOculto then
            return antiguoSetPoint(self, "TOPLEFT", UIParent, "TOPLEFT", -9999, 9999)
        end
        return antiguoSetPoint(self, ...)
    end
end

FN.EngancharBlizzard()
