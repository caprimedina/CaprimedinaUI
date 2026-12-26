-- ============================================================
--  Profesión: Forja de runas
--  Nombres, icono, ventana, hechizo y animación de esta
--  profesión. Las recetas se leen en vivo del juego.
-- ============================================================

local _G = _G or getfenv(0)
local C = _G.CapriUI
local R = C.RecetasMod

R.RegistrarProfesion({
    clave = "forja_runas",
    nombres = {
        "Forja de runas",
        "Runeforging",
    },
    icono = "Interface\\Icons\\Spell_DeathKnight_FrozenRuneWeapon",
    anim = "forja_runas",
    animDatos = { fps = 10, titulo = "Forjando runa" },
})
