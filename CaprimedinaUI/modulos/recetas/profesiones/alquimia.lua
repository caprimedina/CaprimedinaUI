-- ============================================================
--  Profesión: Alquimia
--  Nombres, icono, ventana, hechizo y animación de esta
--  profesión. Las recetas se leen en vivo del juego.
-- ============================================================

local _G = _G or getfenv(0)
local C = _G.CapriUI
local R = C.RecetasMod

R.RegistrarProfesion({
    clave = "alquimia",
    nombres = {
        "Alquimia",
        "Alchemy",
    },
    icono = "Interface\\Icons\\Trade_Alchemy",
    anim = "alquimia",
    animDatos = { fps = 8, titulo = "Destilando" },
})
