-- ============================================================
--  Recetas: probador de equipo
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

function PROBADOR.RefrescarModelo()
    local modelo = PROBADOR.modelo
    if not modelo or not PROBADOR.panel or not PROBADOR.panel:IsShown() then return end
    local angulo = modelo:GetFacing() or 0
    modelo:SetUnit("player")
    modelo:SetFacing(angulo)
    if PROBADOR.desvestido and modelo.Undress then
        modelo:Undress()
    end
    if PROBADOR.ultimoLink and modelo.TryOn then
        modelo:TryOn(PROBADOR.ultimoLink)
    end
end

function PROBADOR.Construir()
    local p = CreateFrame("Frame", nil, S.frame)
    p:SetSize(S.SIDE_W, S.H)
    p:SetPoint("TOPRIGHT", S.frame, "TOPLEFT", -8, 0)
    p:SetFrameLevel(S.frame:GetFrameLevel() + 2)
    if C.StyleWotLKWindow then
        C.StyleWotLKWindow(p)
    end
    p:EnableMouse(true)
    FN.ConectarFrente(p)
    p:Hide()
    PROBADOR.panel = p

    local cab = CreateFrame("Frame", nil, p)
    cab:SetPoint("TOPLEFT", 6, -6)
    cab:SetSize(S.SIDE_W - 12, 54)
    if C.StyleWotLKHeader then
        C.StyleWotLKHeader(cab)
    end

    local tit = FN.Texto(cab, 17, S.ORO_CLARO)
    tit:SetPoint("TOPLEFT", 14, -10)
    tit:SetText("Probador")

    PROBADOR.subItem = FN.Texto(cab, 10, S.VERDE)
    PROBADOR.subItem:SetPoint("TOPLEFT", 14, -32)
    PROBADOR.subItem:SetWidth(S.SIDE_W - 56)
    PROBADOR.subItem:SetJustifyH("LEFT")
    PROBADOR.subItem:SetText("Vista previa en personaje")

    local btnX = FN.Boton(cab, "X", 28, 28, true)
    btnX:SetPoint("TOPRIGHT", -10, -15)
    btnX:SetScript("OnClick", function()
        PROBADOR.Ocultar()
    end)

    local marco = CreateFrame("Frame", nil, p)
    marco:SetPoint("TOPLEFT", 12, -64)
    marco:SetSize(S.SIDE_W - 24, 396)
    marco:SetBackdrop({ bgFile = "Interface\\Buttons\\WHITE8X8" })
    marco:SetBackdropColor(0.045, 0.044, 0.044, 1)
    FN.BordeFino(marco, 0.44, 0.43, 0.42, 1)
    marco:EnableMouse(true)
    FN.ConectarFrente(marco)

    local halo = marco:CreateTexture(nil, "BACKGROUND")
    halo:SetTexture(T .. "glow")
    halo:SetSize(260, 330)
    halo:SetPoint("CENTER", marco, "CENTER", 0, 10)
    halo:SetVertexColor(1, 0.78, 0.35, 0.16)

    local modelo = CreateFrame("DressUpModel", "CapriRecetasProbadorModel", marco)
    modelo:SetPoint("TOPLEFT", 4, -4)
    modelo:SetPoint("BOTTOMRIGHT", -4, 24)
    modelo:EnableMouse(true)
    modelo:SetScript("OnSizeChanged", function()
        PROBADOR.RefrescarModelo()
    end)
    PROBADOR.modelo = modelo

    local pista = FN.Texto(marco, 10, S.TEXTO_SUAVE)
    pista:SetPoint("BOTTOM", marco, "BOTTOM", 0, 6)
    pista:SetText("Desliza para girar el personaje")

    local girando = false
    local xAnterior = 0
    modelo:SetScript("OnMouseDown", function(_, boton)
        if boton == "LeftButton" then
            FN.TraerAlFrente()
            girando = true
            xAnterior = SCROLL.CursorX(modelo)
        end
    end)
    modelo:SetScript("OnMouseUp", function(_, boton)
        if boton == "LeftButton" then
            girando = false
        end
    end)
    modelo:SetScript("OnUpdate", function()
        if not girando then return end
        if IsMouseButtonDown and not IsMouseButtonDown("LeftButton") then
            girando = false
            return
        end
        local xActual = SCROLL.CursorX(modelo)
        local dx = xActual - xAnterior
        if math.abs(dx) > 0.2 then
            local angulo = (modelo:GetFacing() or 0) + dx * 0.022
            modelo:SetFacing(angulo)
        end
        xAnterior = xActual
    end)

    local mitadW = math.floor((S.SIDE_W - 32) / 2)
    local btnReiniciar = FN.Boton(p, "Reiniciar", mitadW, 36, false)
    btnReiniciar:SetPoint("BOTTOMLEFT", 12, 54)
    SetOutlineFont(btnReiniciar.text, 12)
    btnReiniciar:SetScript("OnClick", function()
        FN.TraerAlFrente()
        PROBADOR.desvestido = false
        PROBADOR.ultimoLink = nil
        modelo:SetUnit("player")
        modelo:SetFacing(0)
        PROBADOR.subItem:SetText("Equipo actual del personaje")
        PROBADOR.subItem:SetTextColor(unpack(S.TEXTO_SUAVE))
    end)

    local btnDesvestir = FN.Boton(p, "Desvestir", mitadW, 36, false)
    btnDesvestir:SetPoint("BOTTOMRIGHT", -12, 54)
    SetOutlineFont(btnDesvestir.text, 12)
    btnDesvestir:SetScript("OnClick", function()
        FN.TraerAlFrente()
        PROBADOR.desvestido = true
        modelo:SetUnit("player")
        if modelo.Undress then
            modelo:Undress()
        end
        if PROBADOR.ultimoLink and modelo.TryOn then
            modelo:TryOn(PROBADOR.ultimoLink)
        end
    end)

    local btnAplicar = FN.Boton(p, "Probar pieza seleccionada", S.SIDE_W - 24, 36, true)
    btnAplicar:SetPoint("BOTTOMLEFT", 12, 12)
    SetOutlineFont(btnAplicar.text, 12)
    btnAplicar:SetScript("OnClick", function()
        FN.TraerAlFrente()
        if S.seleccion then
            PROBADOR.ProbarReceta(S.seleccion)
        end
    end)
end

function PROBADOR.ProbarReceta(index)
    if not index or index == HOGUERA.INDEX then return end
    local nombre, _, _, equip, link, rarity = FN.InfoItem(index)
    if not link or not equip or not S.EQUIP_PROBABLE[equip] then return end

    if ENCANTAR.Ocultar then ENCANTAR.Ocultar(true) end
    local yaAbierto = PROBADOR.panel:IsShown()
    PROBADOR.panel:Show()
    PROBADOR.ultimoLink = link
    FN.AjustarEscalaPantalla()

    local modelo = PROBADOR.modelo
    if not yaAbierto then
        PROBADOR.desvestido = false
        modelo:SetUnit("player")
        modelo:SetFacing(0)
    end
    if modelo.TryOn then
        modelo:TryOn(link)
    end
    PROBADOR.subItem:SetText(nombre or "Objeto equipado")
    if rarity and rarity >= 2 and GetItemQualityColor then
        PROBADOR.subItem:SetTextColor(GetItemQualityColor(rarity))
    else
        PROBADOR.subItem:SetTextColor(unpack(S.VERDE))
    end
end

function PROBADOR.Ocultar(sinAjustar)
    if PROBADOR.panel then PROBADOR.panel:Hide() end
    if not sinAjustar then FN.AjustarEscalaPantalla() end
end

PROBADOR.Construir()
