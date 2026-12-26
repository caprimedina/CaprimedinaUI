-- ============================================================
--  Profesión: Encantamiento
--  Nombres, icono, ventana, hechizo y animación de esta
--  profesión. Las recetas se leen en vivo del juego.
-- ============================================================

local _G = _G or getfenv(0)
local C = _G.CapriUI
local R = C.RecetasMod

R.RegistrarProfesion({
    clave = "encantamiento",
    nombres = {
        "Encantamiento",
        "Enchantamiento",
        "Enchanting",
    },
    icono = "Interface\\Icons\\Trade_Enchanting",
    hechizo = {
        ["Enchantamiento"] = "Encantamiento",
    },
    aliasIcono = {
        ["Encantamiento"] = "Enchantamiento",
    },
    anim = "encantamiento",
    animDatos = { fps = 12, titulo = "Encantando" },
})
