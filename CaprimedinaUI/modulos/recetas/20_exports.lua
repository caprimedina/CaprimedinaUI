-- ============================================================
--  Recetas: API pública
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

C.Recetas = {
    frame = S.frame,
    Actualizar = FN.Actualizar,
    Abrir = function()
        S.frame:Show()
        FN.TraerAlFrente()
        FN.Actualizar()
    end,
    titulo = S.titulo,
    btnLink = S.btnLink,
    skillTexto = S.skillTexto,
    detNombre = S.detNombre,
    detSub = S.detSub,
    detEstado = S.detEstado,
    filas = S.filas,
    compFilas = S.compFilas,
    railBtns = S.railBtns,
    btnTodo = S.btnTodo,
    btnSubclase = S.btnSubclase,
    btnCasilla = S.btnCasilla,
    cabeceras = S.cabeceras,
    menu = S.menu,
    menuCatcher = S.menuCatcher,
    menuFilas = S.menuFilas,
    nombreVentana = FN.NombreVentana,
    nombreHechizo = FN.NombreHechizo,
    btnCrear = S.btnCrear,
    btnTodos = S.btnTodos,
    animacion = ANIM.escena,
    vestuario = ENCANTAR.panel,
    probador = PROBADOR.panel,
    hoguera = HOGUERA.btnAbrir,
}
