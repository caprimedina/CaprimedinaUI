-- ============================================================
--  Recetas: menús y buscador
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

function FN.CrearBotonFiltro(texto, x, y, ancho, conFlecha)
    local b = C.CreateStyledButton(S.panelIzq, texto, ancho, 30)
    if C.StyleWotLKButton then
        C.StyleWotLKButton(b, false)
    else
        StyleLeatherButton(b)
    end
    SetOutlineFont(b.text, 11)
    b:SetPoint("TOPLEFT", x, y)
    b:RegisterForClicks("AnyUp")
    b.borde = b._capriBordeBoton or FN.BordeFino(b, 0.48, 0.47, 0.46, 1)
    FN.ConectarFrente(b)

    if conFlecha then
        b.text:ClearAllPoints()
        b.text:SetPoint("LEFT", 10, 0)
        b.text:SetPoint("RIGHT", -22, 0)
        b.text:SetJustifyH("LEFT")

        local flecha = b:CreateTexture(nil, "ARTWORK")
        flecha:SetTexture("Interface\\ChatFrame\\UI-ChatIcon-ScrollDown-Up")
        flecha:SetSize(16, 16)
        flecha:SetPoint("RIGHT", -4, 0)
        b.flecha = flecha
    end
    return b
end

function FN.CerrarMenu()
    if SCROLL.menuCtrl then SCROLL.menuCtrl:Detener() end
    if S.menu then S.menu:Hide() end
    if S.menuCatcher then S.menuCatcher:Hide() end
end

function FN.CrearFilaMenu()
    local b = CreateFrame("Button", nil, S.menuChild)
    b:SetSize(220, 34)
    b:SetFrameStrata("FULLSCREEN_DIALOG")
    b:SetFrameLevel(135)
    b:RegisterForClicks("AnyUp")
    SCROLL.menuCtrl:Conectar(b)

    b.bg = b:CreateTexture(nil, "BACKGROUND")
    b.bg:SetAllPoints()
    b.bg:SetTexture("Interface\\Buttons\\WHITE8X8")
    b.bg:SetVertexColor(0.08, 0.08, 0.08, 1)

    b.sep = b:CreateTexture(nil, "ARTWORK")
    b.sep:SetTexture("Interface\\Buttons\\WHITE8X8")
    b.sep:SetVertexColor(0.32, 0.31, 0.30, 0.60)
    b.sep:SetPoint("BOTTOMLEFT", 0, 0)
    b.sep:SetPoint("BOTTOMRIGHT", 0, 0)
    b.sep:SetHeight(1)

    b.texto = FN.Texto(b, 12, S.TEXTO)
    b.texto:SetPoint("LEFT", 10, 0)
    b.texto:SetWidth(196)
    b.texto:SetJustifyH("LEFT")

    b.hl = b:CreateTexture(nil, "HIGHLIGHT")
    b.hl:SetAllPoints()
    b.hl:SetTexture("Interface\\Buttons\\WHITE8X8")
    b.hl:SetVertexColor(1, 0.85, 0.45, 0.16)

    b:SetScript("OnClick", function(self)
        if SCROLL.menuCtrl:FueArrastre() then return end
        if not self.opIndex then return end
        if S.menuTipo == "sub" then
            S.filtroSub = self.opIndex
        else
            S.filtroSlot = self.opIndex
        end
        FN.CerrarMenu()
        S.todoExpandido = nil
        S.resetScroll = true
        FN.Actualizar()
    end)
    return b
end

function FN.AbrirMenu(tipo, boton)
    FN.TraerAlFrente()
    if S.menu:IsShown() and S.menuTipo == tipo then
        FN.CerrarMenu()
        return
    end
    S.menuTipo = tipo
    local opciones = (tipo == "sub") and S.opcionesSub or S.opcionesSlot
    local seleccionado = (tipo == "sub") and S.filtroSub or S.filtroSlot

    local filaH = 34
    local maxVisibles = 9
    local conScroll = #opciones > maxVisibles
    local anchoFila = conScroll and 202 or 228
    S.menuChild:SetWidth(anchoFila)

    for i, opcion in ipairs(opciones) do
        local fila = S.menuFilas[i] or FN.CrearFilaMenu()
        S.menuFilas[i] = fila
        fila.opIndex = i
        fila:SetSize(anchoFila, filaH)
        fila:SetFrameStrata("FULLSCREEN_DIALOG")
        fila:SetFrameLevel(135)
        fila:ClearAllPoints()
        fila:SetPoint("TOPLEFT", 0, -((i - 1) * filaH))
        fila.texto:SetWidth(anchoFila - 16)
        fila.texto:SetText(opcion)
        if i == seleccionado then
            fila.texto:SetTextColor(unpack(S.ORO_CLARO))
            fila.bg:SetVertexColor(0.22, 0.15, 0.08, 0.98)
        else
            fila.texto:SetTextColor(unpack(S.TEXTO))
            fila.bg:SetVertexColor(0.08, 0.06, 0.045, 0.96)
        end
        fila:Show()
    end
    for i = #opciones + 1, #S.menuFilas do
        S.menuFilas[i]:Hide()
    end

    local totalH = math.max(filaH, #opciones * filaH)
    local visH = math.min(#opciones, maxVisibles) * filaH
    S.menuChild:SetHeight(totalH)

    if conScroll then
        S.menuScroll:ClearAllPoints()
        S.menuScroll:SetPoint("TOPLEFT", 5, -7)
        S.menuScroll:SetPoint("BOTTOMRIGHT", -28, 7)
        S.menuSlider:SetMinMaxValues(0, totalH - visH)
        S.menuSlider:SetValue(0)
        S.menuSlider:Show()
    else
        S.menuScroll:ClearAllPoints()
        S.menuScroll:SetPoint("TOPLEFT", 5, -7)
        S.menuScroll:SetPoint("BOTTOMRIGHT", -5, 7)
        S.menuSlider:SetMinMaxValues(0, 0)
        S.menuSlider:SetValue(0)
        S.menuSlider:Hide()
    end
    SCROLL.menuCtrl:Detener()
    S.menuScroll:SetVerticalScroll(0)

    local escala = (S.frame and S.frame.GetEffectiveScale and S.frame:GetEffectiveScale()) or 1
    S.menu:SetScale(escala)
    S.menu:SetSize(238, 14 + visH)
    S.menu:ClearAllPoints()
    S.menu:SetPoint("TOPLEFT", boton, "BOTTOMLEFT", 0, -4)
    S.menu:SetFrameStrata("FULLSCREEN_DIALOG")
    S.menu:SetFrameLevel(120)

    S.menuCatcher:SetFrameStrata("FULLSCREEN_DIALOG")
    S.menuCatcher:SetFrameLevel(100)
    S.menuCatcher:Show()
    S.menu:Show()
    if S.menu.Raise then pcall(S.menu.Raise, S.menu) end
end

do
    local menuCatcher = CreateFrame("Button", nil, UIParent)
    S.menuCatcher = menuCatcher
    menuCatcher:SetAllPoints(UIParent)
    menuCatcher:SetFrameStrata("FULLSCREEN_DIALOG")
    menuCatcher:SetFrameLevel(100)
    menuCatcher:RegisterForClicks("AnyUp")
    menuCatcher:SetScript("OnClick", FN.CerrarMenu)
    menuCatcher:Hide()

    local menu = CreateFrame("Frame", nil, UIParent)
    S.menu = menu
    menu:SetFrameStrata("FULLSCREEN_DIALOG")
    menu:SetFrameLevel(120)
    menu:EnableMouse(true)
    menu:EnableMouseWheel(true)
    menu:SetBackdrop({ bgFile = "Interface\\Buttons\\WHITE8X8" })
    menu:SetBackdropColor(0.075, 0.074, 0.072, 1)
    FN.BordeFino(menu, 0.72, 0.58, 0.28, 1)
    menu:Hide()

    local menuScroll = CreateFrame("ScrollFrame", nil, menu)
    S.menuScroll = menuScroll
    menuScroll:SetPoint("TOPLEFT", 5, -7)
    menuScroll:SetPoint("BOTTOMRIGHT", -5, 7)
    menuScroll:EnableMouse(true)
    menuScroll:EnableMouseWheel(true)

    local menuChild = CreateFrame("Frame", nil, menuScroll)
    S.menuChild = menuChild
    menuChild:SetWidth(220)
    menuChild:SetHeight(1)
    menuChild:EnableMouse(true)
    menuScroll:SetScrollChild(menuChild)

    local menuSlider = CreateFrame("Slider", nil, menu)
    S.menuSlider = menuSlider
    menuSlider:SetOrientation("VERTICAL")
    menuSlider:SetPoint("TOPRIGHT", -3, -8)
    menuSlider:SetPoint("BOTTOMRIGHT", -3, 8)
    menuSlider:SetWidth(22)
    menuSlider:SetMinMaxValues(0, 0)
    menuSlider:SetValueStep(1)
    menuSlider:SetThumbTexture("Interface\\Buttons\\UI-ScrollBar-Knob")
    local thumbMenu = menuSlider:GetThumbTexture()
    if thumbMenu then thumbMenu:SetSize(20, 30) end
    menuSlider:SetScript("OnValueChanged", function(_, valor)
        menuScroll:SetVerticalScroll(valor)
    end)
    menuSlider:Hide()

    SCROLL.menuCtrl = SCROLL.Crear(menuScroll, menuSlider, { umbral = 8 })
    SCROLL.ConectarBarraTactil(menuSlider, SCROLL.menuCtrl)

    menuScroll:SetScript("OnMouseWheel", function(_, delta)
        if not menuSlider:IsShown() then return end
        SCROLL.menuCtrl:Detener()
        menuSlider:SetValue(menuSlider:GetValue() - delta * 34 * 2)
    end)

    local btnTodo = FN.CrearBotonFiltro("Todo", 10, -8, 86, false)
    S.btnTodo = btnTodo
    btnTodo.text:ClearAllPoints()
    btnTodo.text:SetPoint("LEFT", 28, 0)
    S.iconoTodo = btnTodo:CreateTexture(nil, "ARTWORK")
    S.iconoTodo:SetTexture("Interface\\Buttons\\UI-MinusButton-Up")
    S.iconoTodo:SetSize(16, 16)
    S.iconoTodo:SetPoint("LEFT", 8, 0)

    btnTodo:SetScript("OnClick", function()
        FN.TraerAlFrente()
        S.filtroSub = 1
        S.filtroSlot = 1
        if not S.todoExpandido then
            for k in pairs(S.colapsadas) do S.colapsadas[k] = nil end
            S.todoExpandido = true
        else
            for _, cat in ipairs(S.categoriasActuales) do
                S.colapsadas[cat.nombre] = true
            end
            S.todoExpandido = false
        end
        S.resetScroll = true
        FN.Actualizar()
    end)

    S.btnSubclase = FN.CrearBotonFiltro("Todas las subclases", 102, -8, 160, true)
    S.btnSubclase:SetScript("OnClick", function()
        FN.AbrirMenu("sub", S.btnSubclase)
    end)

    S.btnCasilla = FN.CrearBotonFiltro("Todas las casillas", 268, -8, 160, true)
    S.btnCasilla:SetScript("OnClick", function()
        FN.AbrirMenu("slot", S.btnCasilla)
    end)

    local searchContainer = CreateFrame("Frame", nil, S.panelIzq)
    searchContainer:SetPoint("TOPLEFT", 10, -44)
    searchContainer:SetSize(316, 30)
    searchContainer:SetBackdrop({ bgFile = "Interface\\Buttons\\WHITE8X8" })
    searchContainer:SetBackdropColor(0.04, 0.04, 0.04, 1)
    FN.BordeFino(searchContainer, 0.44, 0.43, 0.42, 1)
    FN.ConectarFrente(searchContainer)

    local searchIcon = searchContainer:CreateTexture(nil, "ARTWORK")
    searchIcon:SetTexture("Interface\\Common\\UI-Searchbox-Icon")
    searchIcon:SetSize(14, 14)
    searchIcon:SetPoint("LEFT", 8, -1)
    searchIcon:SetVertexColor(0.85, 0.78, 0.62, 0.85)

    local searchPlaceholder = FN.Texto(searchContainer, 11, S.TEXTO_SUAVE)
    searchPlaceholder:SetPoint("LEFT", 26, 0)
    searchPlaceholder:SetText("Buscar receta o material...")

    local searchBox = CreateFrame("EditBox", "CapriRecetasSearchBox", searchContainer)
    S.searchBox = searchBox
    searchBox:SetPoint("LEFT", 26, 0)
    searchBox:SetPoint("RIGHT", -28, 0)
    searchBox:SetHeight(28)
    searchBox:SetAutoFocus(false)
    SetOutlineFont(searchBox, 11)
    searchBox:SetTextColor(unpack(S.TEXTO))
    searchBox:SetMaxLetters(50)

    local btnClearSearch = CreateFrame("Button", nil, searchContainer)
    S.btnClearSearch = btnClearSearch
    btnClearSearch:SetSize(24, 24)
    btnClearSearch:SetPoint("RIGHT", -3, 0)
    local clearTxt = FN.Texto(btnClearSearch, 12, S.TEXTO_SUAVE)
    clearTxt:SetPoint("CENTER", 0, 0)
    clearTxt:SetText("x")
    btnClearSearch:Hide()
    btnClearSearch:SetScript("OnClick", function()
        searchBox:SetText("")
        searchBox:ClearFocus()
    end)

    searchBox:SetScript("OnMouseDown", FN.TraerAlFrente)
    searchBox:SetScript("OnEscapePressed", function(self) self:ClearFocus() end)
    searchBox:SetScript("OnEnterPressed", function(self) self:ClearFocus() end)
    searchBox:SetScript("OnTextChanged", function(self)
        local txt = self:GetText() or ""
        S.textoBusqueda = string.lower(txt)
        if txt ~= "" then
            searchPlaceholder:Hide()
            btnClearSearch:Show()
        else
            searchPlaceholder:Show()
            btnClearSearch:Hide()
        end
        S.resetScroll = true
        FN.Actualizar()
    end)

    S.btnSoloMat = FN.CrearBotonFiltro("Con mat.", 332, -44, 96, false)
    S.btnSoloMat:SetScript("OnClick", function()
        FN.TraerAlFrente()
        S.soloConMateriales = not S.soloConMateriales
        S.resetScroll = true
        FN.Actualizar()
    end)
end

do
    local lista = CreateFrame("ScrollFrame", nil, S.panelIzq)
    S.lista = lista
    lista:SetPoint("TOPLEFT", 10, -S.LIST_TOP)
    lista:SetSize(S.LIST_W, S.LIST_H)
    lista:EnableMouse(true)
    lista:EnableMouseWheel(true)
    FN.ConectarFrente(lista)

    local listaHija = CreateFrame("Frame", nil, lista)
    S.listaHija = listaHija
    listaHija:SetWidth(S.LIST_W)
    listaHija:SetHeight(1)
    listaHija:EnableMouse(true)
    lista:SetScrollChild(listaHija)
    FN.ConectarFrente(listaHija)

    local slider = CreateFrame("Slider", nil, S.panelIzq)
    S.slider = slider
    slider:SetOrientation("VERTICAL")
    slider:SetPoint("TOPLEFT", lista, "TOPRIGHT", 4, -30)
    slider:SetPoint("BOTTOMLEFT", lista, "BOTTOMRIGHT", 4, 30)
    slider:SetWidth(26)
    slider:SetMinMaxValues(0, 0)
    slider:SetValueStep(1)
    slider:SetThumbTexture("Interface\\Buttons\\UI-ScrollBar-Knob")
    local thumbLista = slider:GetThumbTexture()
    if thumbLista then thumbLista:SetSize(24, 34) end
    slider:SetScript("OnValueChanged", function(_, valor)
        lista:SetVerticalScroll(valor)
    end)

    SCROLL.listaCtrl = SCROLL.Crear(lista, slider, { umbral = 8 })
    SCROLL.ConectarBarraTactil(slider, SCROLL.listaCtrl)

    local function CrearFlechaLista(arriba)
        local b = CreateFrame("Button", nil, S.panelIzq)
        b:SetSize(26, 28)
        if arriba then
            b:SetPoint("TOPLEFT", lista, "TOPRIGHT", 4, 0)
        else
            b:SetPoint("BOTTOMLEFT", lista, "BOTTOMRIGHT", 4, 0)
        end
        b.bg = b:CreateTexture(nil, "BACKGROUND")
        b.bg:SetAllPoints()
        b.bg:SetTexture("Interface\\Buttons\\WHITE8X8")
        b.bg:SetVertexColor(0.08, 0.06, 0.04, 0.92)
        FN.BordeFino(b, 0.55, 0.42, 0.20, 0.85)

        local t = b:CreateTexture(nil, "ARTWORK")
        t:SetSize(20, 20)
        t:SetPoint("CENTER")
        t:SetTexture(arriba and "Interface\\Buttons\\UI-ScrollBar-ScrollUpButton-Up"
            or "Interface\\Buttons\\UI-ScrollBar-ScrollDownButton-Down")

        local mant = false
        local espera = 0
        local rep = CreateFrame("Frame", nil, b)
        rep:SetScript("OnUpdate", function(_, dt)
            if not mant then return end
            if IsMouseButtonDown and not IsMouseButtonDown("LeftButton") then
                mant = false
                return
            end
            espera = espera - (dt or 0)
            if espera <= 0 then
                local paso = S.ROW_H * 1.4
                if arriba then
                    slider:SetValue(math.max(0, slider:GetValue() - paso))
                else
                    slider:SetValue(slider:GetValue() + paso)
                end
                espera = 0.08
            end
        end)

        b:HookScript("OnMouseDown", function(_, boton)
            if boton == "LeftButton" then
                FN.TraerAlFrente()
                SCROLL.listaCtrl:Detener()
                mant = true
                espera = 0.35
            end
        end)
        b:HookScript("OnMouseUp", function() mant = false end)
        b:HookScript("OnHide", function() mant = false end)

        b:SetScript("OnClick", function()
            FN.TraerAlFrente()
            SCROLL.listaCtrl:Detener()
            local delta = S.LIST_H * 0.75
            if arriba then
                slider:SetValue(math.max(0, slider:GetValue() - delta))
            else
                slider:SetValue(slider:GetValue() + delta)
            end
        end)
        b:Hide()
        return b
    end

    S.btnSubirLista = CrearFlechaLista(true)
    S.btnBajarLista = CrearFlechaLista(false)

    local sliderTrack = slider:CreateTexture(nil, "BACKGROUND")
    S.sliderTrack = sliderTrack
    sliderTrack:SetTexture("Interface\\Buttons\\WHITE8X8")
    sliderTrack:SetVertexColor(0.07, 0.055, 0.04, 0.94)
    sliderTrack:SetPoint("TOP", slider, "TOP", 0, -2)
    sliderTrack:SetPoint("BOTTOM", slider, "BOTTOM", 0, 2)
    sliderTrack:SetWidth(8)

    lista:SetScript("OnMouseWheel", function(_, delta)
        if not slider:IsShown() then return end
        SCROLL.listaCtrl:Detener()
        slider:SetValue(slider:GetValue() - delta * S.ROW_H * 1.5)
    end)
end
