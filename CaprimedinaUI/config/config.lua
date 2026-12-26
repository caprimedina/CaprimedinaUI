local _G = _G or getfenv(0)
local C = _G.CapriUI

StaticPopupDialogs = StaticPopupDialogs or {}
StaticPopupDialogs["CAPRI_RELOAD_UI"] = {
    text = "Has cambiado la configuracion de los modulos.\n\nSe requiere recargar la interfaz para aplicar los cambios.",
    button1 = "Recargar Ahora",
    button2 = "Mas Tarde",
    OnAccept = function()
        ReloadUI()
    end,
    timeout = 0,
    whileDead = true,
    hideOnEscape = true,
}

StaticPopupDialogs["CAPRI_DISABLE_ALL"] = {
    text = "¿Desactivar todos los módulos de CaprimedinaUI y dejar la interfaz por defecto de Blizzard?\n\nLuego podrás activar solo los módulos que quieras desde /capri.\n\nSe recargará la interfaz para aplicar los cambios.",
    button1 = "Sí, dejar Blizzard",
    button2 = "Cancelar",
    OnAccept = function()
        if C and type(C.DesactivarTodo) == "function" then
            C.DesactivarTodo(true)
        end
    end,
    timeout = 0,
    whileDead = true,
    hideOnEscape = true,
}

SLASH_CAPRIPERF1 = "/perf"
SlashCmdList["CAPRIPERF"] = function()
    if type(SetCVar) == "function" then
        local cvars = {
            rotateMinimap   = "0",
            farclip         = "500",
            horizonfarclip  = "700",
            unitDrawDist    = "60",
            terrainMip      = "1",
            baseMip         = "1",
            specular        = "0",
            pixelShaders    = "0",
            vertexAnimation = "0",
            particleDensity = "0.5",
            maxFPS          = "60",
        }
        for k, v in pairs(cvars) do
            pcall(SetCVar, k, v)
        end
    end
    C.Print("Modo rendimiento APLICADO. (Se guarda solo, no lo repitas)")
end