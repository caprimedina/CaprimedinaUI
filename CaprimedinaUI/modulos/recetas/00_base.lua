local _G = _G or getfenv(0)
local C = _G.CapriUI

-- Espacio compartido del módulo de recetas. El resto de archivos de esta
-- carpeta toman de aquí las mismas tablas, de modo que el estado sigue
-- siendo único aunque el código esté repartido en varios .lua.
local R = C.RecetasMod or {}
C.RecetasMod = R

R.PROFESIONES = {}

function R.RegistrarProfesion(def)
    if type(def) ~= "table" then return end
    R.PROFESIONES[#R.PROFESIONES + 1] = def
end

R.S = {
    W = 900,
    H = 560,
    SIDE_W = 344,
    TOP_H = 66,
    PAD = 22,
    LEFT_W = 438,
    RIGHT_W = 402,
    BODY_Y = 78,
    BODY_H = 388,
    ROW_H = 54,
    LIST_W = 394,
    LIST_TOP = 82,
    LIST_H = 298,

    ORO = { 0.86, 0.70, 0.36 },
    ORO_CLARO = { 1.00, 0.90, 0.65 },
    TEXTO = { 0.94, 0.90, 0.82 },
    TEXTO_SUAVE = { 0.70, 0.64, 0.54 },
    ROJO = { 0.95, 0.38, 0.30 },
    VERDE = { 0.45, 0.90, 0.45 },
    ARCANO = { 0.68, 0.52, 1.00 },
    BLANCO = { 1.00, 1.00, 1.00 },

    DIF = {
        optimal = { "Óptima",  { 1.00, 0.55, 0.20 } },
        medium  = { "Media",   { 1.00, 0.85, 0.30 } },
        easy    = { "Fácil",   { 0.45, 0.90, 0.40 } },
        trivial = { "Trivial", { 0.62, 0.62, 0.62 } },
    },

    EQUIP_PROBABLE = {
        INVTYPE_HEAD = true,
        INVTYPE_SHOULDER = true,
        INVTYPE_BODY = true,
        INVTYPE_CHEST = true,
        INVTYPE_ROBE = true,
        INVTYPE_WAIST = true,
        INVTYPE_LEGS = true,
        INVTYPE_FEET = true,
        INVTYPE_WRIST = true,
        INVTYPE_HAND = true,
        INVTYPE_CLOAK = true,
        INVTYPE_WEAPON = true,
        INVTYPE_SHIELD = true,
        INVTYPE_2HWEAPON = true,
        INVTYPE_WEAPONMAINHAND = true,
        INVTYPE_WEAPONOFFHAND = true,
        INVTYPE_HOLDABLE = true,
        INVTYPE_RANGED = true,
        INVTYPE_THROWN = true,
        INVTYPE_RANGEDRIGHT = true,
        INVTYPE_TABARD = true,
    },

    SLOT_LABEL = {
        INVTYPE_BODY = "Camisa",
        INVTYPE_LEGS = "Piernas",
        INVTYPE_CLOAK = "Espalda",
        INVTYPE_ROBE = "Toga",
    },

    railBtns = {},
    filas = {},
    cabeceras = {},
    compFilas = {},
    toolFilas = {},
    menuFilas = {},

    seleccion = nil,
    cantidad = 1,
    actual = nil,
    resetScroll = false,
    pendiente = false,
    temporizador = 0,
    cerrando = false,
    habilitado = true,
    expandiendo = false,

    textoBusqueda = "",
    soloConMateriales = false,
    indicePorNombre = {},

    menuTipo = nil,
    opcionesSub = {},
    opcionesSlot = {},
    filtroSub = 1,
    filtroSlot = 1,
    colapsadas = {},
    categoriasActuales = {},
    todoExpandido = nil,
}

R.FN = {}
R.ANIM = { ultimoCraft = 0, loteTotal = 0, loteHechos = 0, castEnCurso = false }
R.SCROLL = {}
R.UI_AUX = {}
R.ENCANTAR = {}
R.PROBADOR = {}
R.HOGUERA = {
    INDEX = -101,
    SPELL_ID = 818,
    ICONO_DEFAULT = "Interface\\Icons\\Spell_Fire_Fire",
    NOMBRES = {
        "Hoguera básica",
        "Fuego de campamento básico",
        "Hoguera",
        "Basic Campfire",
    },
}
