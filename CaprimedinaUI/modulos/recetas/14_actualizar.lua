-- ============================================================
--  Recetas: actualización de botones
-- ============================================================
local _G = _G or getfenv(0)
local unpack = _G.unpack or _G.table.unpack
local C = _G.CapriUI
local R = C.RecetasMod

local S, FN = R.S, R.FN
local ANIM, SCROLL, UI_AUX = R.ANIM, R.SCROLL, R.UI_AUX
local ENCANTAR, PROBADOR, HOGUERA = R.ENCANTAR, R.PROBADOR, R.HOGUERA
local M, T = C.BAG_MEDIA, C.media
local CrearBorde9, ColocarBorde9 = C.CrearBorde9, C.ColocarBorde9
local StyleLeatherButton, SetOutlineFont = C.StyleLeatherButton, C.SetOutlineFont

function FN.ActualizarBotones()
    if S.seleccion == HOGUERA.INDEX then
        local aprendida = HOGUERA.EstaAprendida()
        local restaCd = HOGUERA.ObtenerCooldown()
        local puede = aprendida and (restaCd <= 0)
        S.cantidad = 1
        S.qtyTexto:SetText("1")
        S.btnCrear:SetText("Invocar")
        FN.Habilitar(S.btnCrear, puede)
        FN.Habilitar(S.btnTodos, false)
        FN.Habilitar(S.btnMenos, false)
        FN.Habilitar(S.btnMas, false)
        FN.Habilitar(S.btnMax, false)
        HOGUERA.SincronizarSeguros()
        return
    end

    local disp = S.seleccion and FN.Disponibles(S.seleccion) or 0
    local cdInicio, cdDur, verboAlt = nil, nil, nil
    if S.seleccion then
        verboAlt = select(5, GetTradeSkillInfo(S.seleccion))
        if GetTradeSkillCooldown then
            cdInicio, cdDur = GetTradeSkillCooldown(S.seleccion)
        end
    end
    local enCooldown = cdInicio and cdInicio > 0 and (cdInicio + (cdDur or 0)) > GetTime()
    local puede = S.seleccion and disp > 0 and not enCooldown

    if puede and S.cantidad > disp then
        S.cantidad = math.max(1, disp)
    end
    if S.cantidad < 1 then S.cantidad = 1 end
    S.qtyTexto:SetText(S.cantidad)

    S.btnCrear:SetText((verboAlt and verboAlt ~= "") and verboAlt or "Crear")

    FN.Habilitar(S.btnCrear, puede)
    FN.Habilitar(S.btnTodos, puede and not (verboAlt and verboAlt ~= ""))
    FN.Habilitar(S.btnMenos, puede and S.cantidad > 1)
    FN.Habilitar(S.btnMas, puede and S.cantidad < disp)
    FN.Habilitar(S.btnMax, puede and disp > 1 and S.cantidad < disp)
    HOGUERA.SincronizarSeguros()
end

function FN.ActualizarFiltros()
    S.btnSubclase.text:SetText(S.opcionesSub[S.filtroSub] or "Todas las subclases")
    S.btnCasilla.text:SetText(S.opcionesSlot[S.filtroSlot] or "Todas las casillas")

    if S.soloConMateriales then
        FN.ColorearBorde(S.btnSoloMat.borde, 0.90, 0.72, 0.34, 1)
        S.btnSoloMat.text:SetTextColor(unpack(S.ORO_CLARO))
    else
        FN.ColorearBorde(S.btnSoloMat.borde, 0.48, 0.38, 0.18, 0.8)
        S.btnSoloMat.text:SetTextColor(unpack(S.TEXTO))
    end
end

function FN.Actualizar()
    if not S.frame:IsShown() then return end

    local nombre, rango, maximo = GetTradeSkillLine()
    if not nombre or nombre == "UNKNOWN" then return end

    local cambioProf = (S.actual ~= nombre)
    if cambioProf then
        S.actual = nombre
        S.seleccion = nil
        S.filtroSub = 1
        S.filtroSlot = 1
        S.colapsadas = {}
        S.todoExpandido = nil
        S.resetScroll = true
        ENCANTAR.usuarioCerro = false
        if S.searchBox and S.searchBox:GetText() ~= "" then
            S.searchBox:SetText("")
            S.textoBusqueda = ""
        end
        if ExpandTradeSkillSubClass and not S.expandiendo then
            S.expandiendo = true
            pcall(ExpandTradeSkillSubClass, 0)
            S.expandiendo = false
        end
    end

    S.titulo:SetText(nombre)
    if GetTradeSkillListLink and GetTradeSkillListLink() then
        S.btnLink:Show()
    else
        S.btnLink:Hide()
    end

    if ENCANTAR.EsEncantamiento(nombre) then
        ENCANTAR.btnAbrir:Show()
        if cambioProf and not ENCANTAR.usuarioCerro then
            ENCANTAR.Mostrar()
        elseif ENCANTAR.panel:IsShown() then
            ENCANTAR.Actualizar(false)
        end
    else
        ENCANTAR.btnAbrir:Hide()
        if ENCANTAR.panel:IsShown() then
            ENCANTAR.Ocultar()
        end
    end

    HOGUERA.ActualizarBoton()

    S.iconoTop.icon:SetTexture(FN.IconoProfesion(nombre))
    S.skillTexto:SetText((rango or 0) .. " / " .. (maximo or 0))
    if maximo and maximo > 0 then
        S.skillFill:SetWidth(math.max(1, 150 * math.min(1, (rango or 0) / maximo)))
    else
        S.skillFill:SetWidth(1)
    end

    FN.ConstruirRail(nombre)
    FN.ConstruirLista()
    FN.ActualizarDetalle()
    FN.ActualizarBotones()
    FN.ActualizarFiltros()
    if ENCANTAR.panel:IsShown() then
        ENCANTAR.Actualizar(false)
    end
end
