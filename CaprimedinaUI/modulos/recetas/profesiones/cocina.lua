-- ============================================================
--  Profesión: Cocina
--  Nombres, icono, ventana, hechizo y animación de esta
--  profesión. Las recetas se leen en vivo del juego.
-- ============================================================

local _G = _G or getfenv(0)
local C = _G.CapriUI
local R = C.RecetasMod

R.RegistrarProfesion({
    clave = "cocina",
    nombres = {
        "Cocina",
        "Cooking",
    },
    icono = "Interface\\Icons\\Trade_Cooking_2",
    anim = "cocina",
    animDatos = { fps = 9, titulo = "Cocinando" },
})
