-- ============================================================
--  Profesión: Joyería
--  Nombres, icono, ventana, hechizo y animación de esta
--  profesión. Las recetas se leen en vivo del juego.
-- ============================================================

local _G = _G or getfenv(0)
local C = _G.CapriUI
local R = C.RecetasMod

R.RegistrarProfesion({
    clave = "joyeria",
    nombres = {
        "Joyería",
        "Jewelcrafting",
    },
    icono = "Interface\\Icons\\Trade_JewelCrafting",
    anim = "joyeria",
    animDatos = { fps = 10, titulo = "Engarzando" },
})
