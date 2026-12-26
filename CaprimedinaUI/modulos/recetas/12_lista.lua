-- ============================================================
--  Recetas: construcción de la lista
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

function FN.Seleccionar(index)
    S.seleccion = index
    if SCROLL.detCtrl then
        SCROLL.detCtrl:Detener()
        SCROLL.detCtrl:SetValor(0)
    end
    for _, fila in ipairs(S.filas) do
        fila:Marcar(fila.recIndex == index)
    end
    FN.ActualizarDetalle()
    FN.ActualizarBotones()
    if ENCANTAR.panel and ENCANTAR.panel:IsShown() then
        ENCANTAR.Actualizar(false)
    end
end

function FN.CoincideBusqueda(index, nombre)
    if S.textoBusqueda == "" then return true end
    if string.find(string.lower(nombre), S.textoBusqueda, 1, true) then
        return true
    end
    if index == HOGUERA.INDEX then
        return string.find("hoguera basica fuego campamento campfire cocinar", S.textoBusqueda, 1, true) ~= nil
    end
    local num = GetTradeSkillNumReagents(index) or 0
    for r = 1, num do
        local rNombre = GetTradeSkillReagentInfo(index, r)
        if rNombre and string.find(string.lower(rNombre), S.textoBusqueda, 1, true) then
            return true
        end
    end
    return false
end

function FN.ConstruirLista()
    local total = GetNumTradeSkills() or 0
    local cats = {}
    local catActual = nil
    S.indicePorNombre = {}

    if HOGUERA.EsCocina(S.actual) then
        local nombreHoguera = HOGUERA.ObtenerInfo()
        cats[#cats + 1] = {
            nombre = "Utilidad",
            recetas = {
                {
                    index = HOGUERA.INDEX,
                    nombre = nombreHoguera,
                    tipo = "trivial",
                    disponibles = HOGUERA.EstaAprendida() and 1 or 0,
                    subidas = 0,
                    clase = "Utilidad",
                    sub = "Invocación",
                    slot = "Sin casilla",
                    rarity = 1,
                    esHoguera = true,
                },
            },
        }
    end

    for i = 1, total do
        local nombre, tipo, _, _, _, subidas = GetTradeSkillInfo(i)
        if nombre and nombre ~= "" then
            if tipo == "header" or tipo == "subheader" then
                catActual = { nombre = nombre, recetas = {} }
                cats[#cats + 1] = catActual
            else
                if not catActual then
                    catActual = { nombre = "Recetas", recetas = {} }
                    cats[#cats + 1] = catActual
                end
                if not S.indicePorNombre[nombre] then
                    S.indicePorNombre[nombre] = i
                end
                local _, clase, sub, equip, _, rarity = FN.InfoItem(i)
                catActual.recetas[#catActual.recetas + 1] = {
                    index = i,
                    nombre = nombre,
                    tipo = tipo,
                    disponibles = FN.Disponibles(i),
                    subidas = subidas or 1,
                    clase = clase,
                    sub = sub,
                    slot = FN.SlotLabel(equip),
                    rarity = rarity,
                }
            end
        end
    end

    S.categoriasActuales = cats

    S.opcionesSub = { "Todas las subclases" }
    local vistosSub = {}
    S.opcionesSlot = { "Todas las casillas" }
    local vistosSlot = {}

    for _, cat in ipairs(cats) do
        if cat.nombre and not vistosSub[cat.nombre] then
            vistosSub[cat.nombre] = true
            S.opcionesSub[#S.opcionesSub + 1] = cat.nombre
        end
        for _, rec in ipairs(cat.recetas) do
            if rec.slot and not vistosSlot[rec.slot] then
                vistosSlot[rec.slot] = true
                S.opcionesSlot[#S.opcionesSlot + 1] = rec.slot
            end
        end
    end

    if GetTradeSkillSubClasses then
        for _, sc in ipairs({ GetTradeSkillSubClasses() }) do
            if sc and sc ~= "" and not vistosSub[sc] then
                vistosSub[sc] = true
                S.opcionesSub[#S.opcionesSub + 1] = sc
            end
        end
    end

    if S.filtroSub < 1 or S.filtroSub > #S.opcionesSub then S.filtroSub = 1 end
    if S.filtroSlot < 1 or S.filtroSlot > #S.opcionesSlot then S.filtroSlot = 1 end
    local subNombre = (S.filtroSub > 1) and S.opcionesSub[S.filtroSub] or nil
    local slotNombre = (S.filtroSlot > 1) and S.opcionesSlot[S.filtroSlot] or nil

    local elementos = {}
    local visibles = {}
    local hayColapsadas = false

    for _, cat in ipairs(cats) do
        local coincideCat = (not subNombre) or (cat.nombre == subNombre)
        local recetasVis = {}
        for _, rec in ipairs(cat.recetas) do
            local pasaSub = coincideCat or (rec.sub == subNombre) or (rec.clase == subNombre)
            local pasaSlot = (not slotNombre) or (rec.slot == slotNombre)
            local pasaMat = (not S.soloConMateriales) or (rec.disponibles > 0)
            local pasaBusq = FN.CoincideBusqueda(rec.index, rec.nombre)
            if pasaSub and pasaSlot and pasaMat and pasaBusq then
                recetasVis[#recetasVis + 1] = rec
                visibles[#visibles + 1] = rec
            end
        end
        if #recetasVis > 0 then
            local abierta = (S.textoBusqueda ~= "") or (subNombre ~= nil) or (not S.colapsadas[cat.nombre])
            if not abierta then hayColapsadas = true end
            elementos[#elementos + 1] = {
                tipo = "cabecera",
                nombre = cat.nombre,
                abierta = abierta,
                total = #recetasVis,
            }
            if abierta then
                for _, rec in ipairs(recetasVis) do
                    elementos[#elementos + 1] = { tipo = "receta", rec = rec }
                end
            end
        end
    end

    S.iconoTodo:SetTexture(hayColapsadas
        and "Interface\\Buttons\\UI-PlusButton-Up"
        or "Interface\\Buttons\\UI-MinusButton-Up")

    local sigueSeleccion = false
    for _, rec in ipairs(visibles) do
        if rec.index == S.seleccion then sigueSeleccion = true; break end
    end
    if not sigueSeleccion then
        local primeraReal = nil
        for _, rec in ipairs(visibles) do
            if rec.index ~= HOGUERA.INDEX then
                primeraReal = rec.index
                break
            end
        end
        S.seleccion = primeraReal or (visibles[1] and visibles[1].index) or nil
    end

    local nCab, nRec = 0, 0
    local y = 0
    for _, el in ipairs(elementos) do
        if el.tipo == "cabecera" then
            nCab = nCab + 1
            local h = S.cabeceras[nCab] or FN.CrearCabecera()
            S.cabeceras[nCab] = h
            h.catNombre = el.nombre
            h:ClearAllPoints()
            h:SetPoint("TOPLEFT", 0, -y)
            h.texto:SetText(el.nombre)
            h.conteo:SetText("(" .. el.total .. ")")
            h.simbolo:SetTexture(el.abierta
                and "Interface\\Buttons\\UI-MinusButton-Up"
                or "Interface\\Buttons\\UI-PlusButton-Up")
            h:Show()
            y = y + 36
        else
            local rec = el.rec
            nRec = nRec + 1
            local fila = S.filas[nRec] or FN.CrearFila()
            S.filas[nRec] = fila
            fila.recIndex = rec.index
            fila:ClearAllPoints()
            fila:SetPoint("TOPLEFT", 0, -y)
            fila.nombre:SetText(rec.nombre)

            if rec.index == HOGUERA.INDEX then
                local _, _, iconoHoguera = HOGUERA.ObtenerInfo()
                fila.nombre:SetTextColor(unpack(S.ORO_CLARO))
                fila.sub:SetText("Invocar hoguera para cocinar")
                fila.cantidad:SetText("")
                fila.skillUp:SetText("")
                fila.icono.icon:SetTexture(iconoHoguera)
                fila.icono:SetCalidad(1)
            else
                fila.nombre:SetTextColor(unpack(FN.ColorTipo(rec.tipo)))

                local nombreTipo = FN.TextoTipo(rec.tipo)
                local mostrarSlot = rec.slot and rec.slot ~= "Sin casilla"
                if nombreTipo and mostrarSlot then
                    fila.sub:SetText(nombreTipo .. " · " .. rec.slot)
                elseif nombreTipo then
                    fila.sub:SetText(nombreTipo)
                else
                    fila.sub:SetText(rec.slot or "")
                end

                if rec.disponibles > 0 then
                    fila.cantidad:SetText("x" .. rec.disponibles)
                    fila.cantidad:SetTextColor(unpack(S.ORO_CLARO))
                else
                    fila.cantidad:SetText("")
                end

                if rec.tipo == "optimal" and rec.subidas and rec.subidas > 1 then
                    fila.skillUp:SetText("+" .. rec.subidas)
                else
                    fila.skillUp:SetText("")
                end

                fila.icono.icon:SetTexture((GetTradeSkillIcon and GetTradeSkillIcon(rec.index)) or "Interface\\Icons\\INV_Misc_QuestionMark")
                fila.icono:SetCalidad(rec.rarity)
            end

            fila:Marcar(rec.index == S.seleccion)
            fila:Show()
            y = y + S.ROW_H
        end
    end

    for i = nCab + 1, #S.cabeceras do
        S.cabeceras[i]:Hide()
    end
    for i = nRec + 1, #S.filas do
        S.filas[i]:Hide()
    end

    S.listaHija:SetHeight(math.max(1, y))
    local maxScroll = math.max(0, y - S.LIST_H)
    S.slider:SetMinMaxValues(0, maxScroll)
    if maxScroll > 0 then
        S.slider:Show()
        S.btnSubirLista:Show()
        S.btnBajarLista:Show()
    else
        SCROLL.listaCtrl:Detener()
        S.slider:Hide()
        S.btnSubirLista:Hide()
        S.btnBajarLista:Hide()
    end
    if S.resetScroll then
        SCROLL.listaCtrl:Detener()
        S.slider:SetValue(0)
        S.lista:SetVerticalScroll(0)
        S.resetScroll = false
    elseif (S.slider:GetValue() or 0) > maxScroll then
        S.slider:SetValue(maxScroll)
    end

    FN.ActualizarFiltros()
end
