-- ============================================================
--  Profesión: Primeros auxilios
--  Nombres, icono, ventana, hechizo y animación de esta
--  profesión. Las recetas se leen en vivo del juego.
-- ============================================================

local _G = _G or getfenv(0)
local C = _G.CapriUI
local R = C.RecetasMod

R.RegistrarProfesion({
    clave = "auxilios",
    nombres = {
        "Primeros auxilios",
        "Primeros Auxilios",
        "First Aid",
    },
    icono = "Interface\\Icons\\Spell_Holy_SealOfSacrifice",
    anim = "auxilios",
    animDatos = { fps = 8, titulo = "Vendando" },
})
