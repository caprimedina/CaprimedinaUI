-- ============================================================
--  Recetas: marco principal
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

do
    local frame = CreateFrame("Frame", "CapriRecetasFrame", UIParent)
    S.frame = frame
    frame:SetSize(S.W, S.H)
    frame:SetScale(1.25)
    frame:SetPoint("CENTER")
    frame:SetFrameStrata("DIALOG")
    frame:SetFrameLevel(100)
    frame:SetMovable(true)
    frame:SetClampedToScreen(true)
    frame:EnableMouse(true)
    if C.StyleWotLKWindow then
        C.StyleWotLKWindow(frame)
    end
    FN.ConectarFrente(frame)
    frame:Hide()

    tinsert(UISpecialFrames, "CapriRecetasFrame")

    local banda = CreateFrame("Frame", nil, frame)
    S.banda = banda
    banda:SetPoint("TOPLEFT", 6, -6)
    banda:SetSize(S.W - 12, S.TOP_H - 4)
    if C.StyleWotLKHeader then
        C.StyleWotLKHeader(banda)
    end
    banda:EnableMouse(true)
    banda:RegisterForDrag("LeftButton")
    FN.ConectarFrente(banda)
    banda:SetScript("OnDragStart", function()
        FN.TraerAlFrente()
        FN.ActualizarClampPantalla()
        frame:StartMoving()
    end)
    banda:SetScript("OnDragStop", function()
        frame:StopMovingOrSizing()
        FN.AsegurarEnPantalla()
        if CaprimedinaUIDB then
            local p, _, rp, x, y = frame:GetPoint()
            CaprimedinaUIDB.recetasPos = { p = p, rp = rp, x = x, y = y }
        end
    end)

    S.iconoTop = FN.Icono(banda, 48)
    S.iconoTop:SetPoint("TOPLEFT", 14, -7)
    local glowTop = banda:CreateTexture(nil, "BACKGROUND")
    glowTop:SetTexture(T .. "glow")
    glowTop:SetPoint("CENTER", S.iconoTop, "CENTER", 0, 0)
    glowTop:SetSize(78, 78)
    glowTop:SetVertexColor(0.88, 0.70, 0.30, 0.22)

    S.titulo = FN.Texto(banda, 24, S.ORO_CLARO)
    S.titulo:SetPoint("TOPLEFT", 74, -10)

    local btnLink = CreateFrame("Button", nil, banda)
    S.btnLink = btnLink
    btnLink:SetSize(38, 22)
    btnLink:SetPoint("LEFT", S.titulo, "RIGHT", 10, -1)
    btnLink:SetFrameLevel(banda:GetFrameLevel() + 5)
    btnLink:RegisterForClicks("AnyUp")
    FN.ConectarFrente(btnLink)

    local linkNorm = btnLink:CreateTexture(nil, "ARTWORK")
    linkNorm:SetTexture("Interface\\TradeSkillFrame\\UI-TradeSkill-LinkButton")
    linkNorm:SetTexCoord(0, 1, 0, 0.5)
    linkNorm:SetAllPoints()
    btnLink:SetNormalTexture(linkNorm)

    local linkPush = btnLink:CreateTexture(nil, "ARTWORK")
    linkPush:SetTexture("Interface\\TradeSkillFrame\\UI-TradeSkill-LinkButton")
    linkPush:SetTexCoord(0, 1, 0.5, 1)
    linkPush:SetAllPoints()
    btnLink:SetPushedTexture(linkPush)

    local linkHl = btnLink:CreateTexture(nil, "HIGHLIGHT")
    linkHl:SetTexture("Interface\\TradeSkillFrame\\UI-TradeSkill-LinkButton")
    linkHl:SetTexCoord(0, 1, 0, 0.5)
    linkHl:SetBlendMode("ADD")
    linkHl:SetAllPoints()
    btnLink:SetHighlightTexture(linkHl)

    btnLink:SetScript("OnClick", function()
        FN.TraerAlFrente()
        local link = GetTradeSkillListLink and GetTradeSkillListLink()
        if not link then return end
        local activo = ChatEdit_GetActiveWindow and ChatEdit_GetActiveWindow()
        if activo then
            ChatEdit_InsertLink(link)
        elseif ChatFrame_OpenChat then
            ChatFrame_OpenChat(link)
        elseif ChatEdit_InsertLink then
            ChatEdit_InsertLink(link)
        end
    end)
    btnLink:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_BOTTOMRIGHT")
        GameTooltip:SetText("Enlazar profesión", 1, 0.82, 0.3)
        GameTooltip:AddLine("Toca para compartir tus recetas en el chat.", 0.85, 0.80, 0.70, true)
        GameTooltip:Show()
    end)
    btnLink:SetScript("OnLeave", function()
        GameTooltip:Hide()
    end)

    S.subtitulo = FN.Texto(banda, 11, S.TEXTO_SUAVE)
    S.subtitulo:SetPoint("TOPLEFT", 86, -43)
    S.subtitulo:SetText("Recetas de profesión")

    ENCANTAR.btnAbrir = FN.Boton(banda, "Vestuario", 112, 32, false)
    ENCANTAR.btnAbrir:SetPoint("TOPRIGHT", -384, -17)
    SetOutlineFont(ENCANTAR.btnAbrir.text, 12)
    ENCANTAR.btnAbrir:Hide()
    ENCANTAR.btnAbrir:SetScript("OnClick", function()
        FN.TraerAlFrente()
        if ENCANTAR.panel:IsShown() then
            ENCANTAR.usuarioCerro = true
            ENCANTAR.Ocultar()
        else
            ENCANTAR.usuarioCerro = false
            ENCANTAR.Mostrar()
        end
    end)

    local btnHoguera = FN.Boton(banda, "Hoguera", 118, 32, false)
    HOGUERA.btnAbrir = btnHoguera
    btnHoguera:SetPoint("TOPRIGHT", -384, -17)
    SetOutlineFont(btnHoguera.text, 12)
    btnHoguera.text:ClearAllPoints()
    btnHoguera.text:SetPoint("LEFT", 30, 0)
    btnHoguera.text:SetPoint("RIGHT", -6, 0)

    local icoHoguera = btnHoguera:CreateTexture(nil, "ARTWORK")
    icoHoguera:SetSize(20, 20)
    icoHoguera:SetPoint("LEFT", 6, 0)
    icoHoguera:SetTexture(HOGUERA.ICONO_DEFAULT)
    icoHoguera:SetTexCoord(0.08, 0.92, 0.08, 0.92)
    btnHoguera.iconoTex = icoHoguera

    btnHoguera:Hide()
    btnHoguera:SetScript("OnClick", function()
        FN.TraerAlFrente()
        HOGUERA.NotificarEstado()
    end)
    btnHoguera:SetScript("OnEnter", function(self)
        local nombre, spellIdx = HOGUERA.ObtenerInfo()
        GameTooltip:SetOwner(self, "ANCHOR_BOTTOMRIGHT")
        if spellIdx and GameTooltip.SetSpell and BOOKTYPE_SPELL then
            GameTooltip:SetSpell(spellIdx, BOOKTYPE_SPELL)
            GameTooltip:AddLine(" ")
            GameTooltip:AddLine("Toca para invocar una hoguera y poder cocinar.", 0.45, 0.90, 0.45, true)
        else
            GameTooltip:SetText(nombre, 1, 0.82, 0.3)
            GameTooltip:AddLine("Aún no has aprendido esta habilidad en un instructor de Cocina.", 0.95, 0.38, 0.30, true)
        end
        GameTooltip:Show()
    end)
    btnHoguera:SetScript("OnLeave", function()
        GameTooltip:Hide()
    end)
    btnHoguera:SetScript("OnUpdate", function(_, dt)
        HOGUERA.tick = (HOGUERA.tick or 0) + (dt or 0)
        if HOGUERA.tick < 0.5 then return end
        HOGUERA.tick = 0
        HOGUERA.ActualizarBoton()
    end)

    HOGUERA.secBtnTop = HOGUERA.CrearBotonSeguro("CapriRecetasHogueraTopSecBtn", btnHoguera)

    local pill = CreateFrame("Frame", nil, banda)
    pill:SetPoint("TOPRIGHT", -60, -14)
    pill:SetSize(310, 32)
    pill:SetBackdrop({ bgFile = "Interface\\Buttons\\WHITE8X8" })
    pill:SetBackdropColor(0.06, 0.06, 0.06, 1)
    FN.BordeFino(pill, 0.54, 0.48, 0.34, 1)

    local skillLabel = FN.Texto(pill, 11, S.ORO)
    skillLabel:SetPoint("LEFT", 12, 0)
    skillLabel:SetText("Habilidad")

    S.skillTexto = FN.Texto(pill, 13, S.BLANCO)
    S.skillTexto:SetPoint("RIGHT", -12, 0)
    S.skillTexto:SetText("0 / 0")

    local skillBarFrame = CreateFrame("Frame", nil, pill)
    skillBarFrame:SetPoint("LEFT", 78, 0)
    skillBarFrame:SetSize(152, 13)
    FN.BordeFino(skillBarFrame, 0.45, 0.35, 0.18, 0.90)

    local skillBg = skillBarFrame:CreateTexture(nil, "BACKGROUND")
    skillBg:SetTexture("Interface\\Buttons\\WHITE8X8")
    skillBg:SetVertexColor(0.04, 0.04, 0.04, 1)
    skillBg:SetAllPoints()

    S.skillFill = skillBarFrame:CreateTexture(nil, "ARTWORK")
    S.skillFill:SetTexture("Interface\\TargetingFrame\\UI-StatusBar")
    S.skillFill:SetVertexColor(0.08, 0.45, 0.90, 1)
    S.skillFill:SetPoint("TOPLEFT", 1, -1)
    S.skillFill:SetPoint("BOTTOMLEFT", 1, 1)
    S.skillFill:SetWidth(1)

    local skillSheen = skillBarFrame:CreateTexture(nil, "OVERLAY")
    skillSheen:SetTexture("Interface\\Buttons\\WHITE8X8")
    skillSheen:SetVertexColor(0.55, 0.82, 1.0, 0.22)
    skillSheen:SetPoint("TOPLEFT", 1, -1)
    skillSheen:SetPoint("TOPRIGHT", -1, -1)
    skillSheen:SetHeight(4)

    local btnCerrar = FN.Boton(banda, "X", 34, 34, true)
    btnCerrar:SetPoint("TOPRIGHT", -12, -13)
    btnCerrar:SetScript("OnClick", function()
        S.cerrando = true
        frame:Hide()
        S.cerrando = false
        if _G.TradeSkillFrame and _G.TradeSkillFrame:IsShown() then
            CloseTradeSkill()
        end
    end)

    S.panelIzq = FN.Panel(frame, S.PAD, S.BODY_Y, S.LEFT_W, S.BODY_H)
    S.panelDer = FN.Panel(frame, S.PAD + S.LEFT_W + 18, S.BODY_Y, S.RIGHT_W, S.BODY_H)
end
