-- ============================================================
--  Profesión: Fundición y minería
--  Nombres, icono, ventana, hechizo y animación de esta
--  profesión. Las recetas se leen en vivo del juego.
-- ============================================================

local _G = _G or getfenv(0)
local C = _G.CapriUI
local R = C.RecetasMod

R.RegistrarProfesion({
    clave = "fundicion",
    nombres = {
        "Minería",
        "Mining",
        "Fundición",
        "Smelting",
    },
    animAlias = {
        "Fundir",
        "Smelt",
    },
    icono = "Interface\\Icons\\Trade_Mining",
    ventana = {
        ["Minería"] = "Fundición",
        ["Mining"] = "Smelting",
    },
    hechizo = {
        ["Minería"] = "Fundición",
        ["Mining"] = "Smelting",
    },
    anim = "fundicion",
    animDatos = { fps = 10, titulo = "Fundiendo" },
})
