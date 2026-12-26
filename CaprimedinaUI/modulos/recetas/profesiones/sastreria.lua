-- ============================================================
--  Profesión: Sastrería y costura
--  Nombres, icono, ventana, hechizo y animación de esta
--  profesión. Las recetas se leen en vivo del juego.
-- ============================================================

local _G = _G or getfenv(0)
local C = _G.CapriUI
local R = C.RecetasMod

R.RegistrarProfesion({
    clave = "sastreria",
    nombres = {
        "Sastrería",
        "Costura",
        "Tailoring",
    },
    icono = "Interface\\Icons\\Trade_Tailoring",
    ventana = {
        ["Costura"] = "Sastrería",
    },
    hechizo = {
        ["Sastrería"] = "Sastrería",
        ["Costura"] = "Sastrería",
    },
    anim = "sastreria",
    animDatos = { fps = 10, titulo = "Cosiendo" },
})
