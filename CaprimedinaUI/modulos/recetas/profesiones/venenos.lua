-- ============================================================
--  Profesión: Venenos
--  Nombres, icono, ventana, hechizo y animación de esta
--  profesión. Las recetas se leen en vivo del juego.
-- ============================================================

local _G = _G or getfenv(0)
local C = _G.CapriUI
local R = C.RecetasMod

R.RegistrarProfesion({
    clave = "venenos",
    nombres = {
        "Venenos",
        "Poisons",
    },
    icono = "Interface\\Icons\\Trade_BrewPoison",
    anim = "venenos",
    animDatos = { fps = 9, titulo = "Preparando veneno" },
})
