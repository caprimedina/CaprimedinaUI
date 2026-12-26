-- ============================================================
--  Profesión: Herboristería
--  Nombres, icono, ventana, hechizo y animación de esta
--  profesión. Las recetas se leen en vivo del juego.
-- ============================================================

local _G = _G or getfenv(0)
local C = _G.CapriUI
local R = C.RecetasMod

R.RegistrarProfesion({
    clave = "herboristeria",
    nombres = {
        "Herboristería",
        "Herbología",
        "Herbalism",
    },
    conVentana = false,
    icono = "Interface\\Icons\\Trade_Herbalism",
})
