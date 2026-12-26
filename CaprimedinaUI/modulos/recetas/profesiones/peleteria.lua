-- ============================================================
--  Profesión: Peletería
--  Nombres, icono, ventana, hechizo y animación de esta
--  profesión. Las recetas se leen en vivo del juego.
-- ============================================================

local _G = _G or getfenv(0)
local C = _G.CapriUI
local R = C.RecetasMod

R.RegistrarProfesion({
    clave = "peleteria",
    nombres = {
        "Peletería",
        "Leatherworking",
    },
    icono = "Interface\\Icons\\Trade_LeatherWorking",
    anim = "peleteria",
    animDatos = { fps = 10, titulo = "Curtiendo" },
})
