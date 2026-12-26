-- ============================================================
--  Recetas: fabricación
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

function FN.HacerCraft(n)
    if not S.seleccion then return end
    if S.seleccion == HOGUERA.INDEX then
        HOGUERA.NotificarEstado()
        return
    end
    local disp = FN.Disponibles(S.seleccion)
    if disp <= 0 then return end
    n = math.max(1, math.min(n or 1, disp))
    ANIM.ultimoCraft = GetTime()
    ANIM.loteTotal = n
    ANIM.loteHechos = 0
    ANIM.craftsTotal = n
    ANIM.craftsHechos = 0
    ANIM.craftsRestantes = n
    ANIM.castEnCurso = false
    UI_AUX.castCompletado = false
    ANIM.craftReceta = GetTradeSkillInfo and GetTradeSkillInfo(S.seleccion) or nil
    ANIM.nombreCastActivo = nil
    DoTradeSkill(S.seleccion, n)
end
