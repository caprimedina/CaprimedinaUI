-- ============================================================
--  Profesión: Ingeniería
--  Nombres, icono, ventana, hechizo y animación de esta
--  profesión. Las recetas se leen en vivo del juego.
-- ============================================================

local _G = _G or getfenv(0)
local C = _G.CapriUI
local R = C.RecetasMod

R.RegistrarProfesion({
    clave = "ingenieria",
    nombres = {
        "Ingeniería",
        "Engineering",
    },
    icono = "Interface\\Icons\\Trade_Engineering",
    anim = "ingenieria",
    animDatos = { fps = 12, titulo = "Montando" },
})
