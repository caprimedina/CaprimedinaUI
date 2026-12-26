-- ============================================================
--  Recetas: núcleo del panel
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

function FN.TraerAlFrente()
    if not S.frame or not S.frame:IsShown() then return end
    if C and type(C.AlFrente) == "function" then
        C.AlFrente(S.frame)
    else
        S.frame:SetFrameStrata("FULLSCREEN")
        if S.frame.Raise then
            pcall(S.frame.Raise, S.frame)
        end
    end
end

function FN.ConectarFrente(f)
    if not f or f._capriRecFrente or not f.HookScript then return end
    f._capriRecFrente = true
    pcall(f.HookScript, f, "OnMouseDown", FN.TraerAlFrente)
end

function FN.ActualizarClampPantalla()
    if not S.frame then return end
    local ladoAbierto = (ENCANTAR.panel and ENCANTAR.panel:IsShown())
        or (PROBADOR.panel and PROBADOR.panel:IsShown())
    local railAbierto = S.railFondo and S.railFondo:IsShown()
    local izqInset = ladoAbierto and -(S.SIDE_W + 8) or 0
    local derInset = railAbierto and 80 or 0
    if S.frame.SetClampRectInsets then
        S.frame:SetClampRectInsets(izqInset, derInset, 0, 0)
    end
end

function FN.AsegurarEnPantalla()
    if not S.frame or not S.frame:IsShown() or not UIParent then return end
    FN.ActualizarClampPantalla()

    local uiW = UIParent:GetWidth() or 1280
    local uiH = UIParent:GetHeight() or 720
    local esc = (S.frame.GetEffectiveScale and S.frame:GetEffectiveScale()) or 1
    if esc <= 0 then esc = 1 end

    local leftFrame = S.frame:GetLeft()
    local rightFrame = S.frame:GetRight()
    local topFrame = S.frame:GetTop()
    local bottomFrame = S.frame:GetBottom()
    if not leftFrame or not rightFrame or not topFrame or not bottomFrame then return end

    local ladoPanel = (ENCANTAR.panel and ENCANTAR.panel:IsShown() and ENCANTAR.panel)
        or (PROBADOR.panel and PROBADOR.panel:IsShown() and PROBADOR.panel)

    local minLeft = leftFrame
    if ladoPanel and ladoPanel:GetLeft() then
        minLeft = math.min(minLeft, ladoPanel:GetLeft())
    end

    local maxRight = rightFrame
    if S.railFondo and S.railFondo:IsShown() and S.railFondo:GetRight() then
        maxRight = math.max(maxRight, S.railFondo:GetRight())
    end

    local margen = 6 / esc
    local dx = 0
    local dy = 0

    if minLeft < margen then
        dx = margen - minLeft
    elseif maxRight > (uiW / esc) - margen then
        dx = ((uiW / esc) - margen) - maxRight
    end

    if topFrame > (uiH / esc) - margen then
        dy = ((uiH / esc) - margen) - topFrame
    elseif bottomFrame < margen then
        dy = margen - bottomFrame
    end

    if math.abs(dx) > 0.5 or math.abs(dy) > 0.5 then
        S.frame:ClearAllPoints()
        S.frame:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", leftFrame + dx, topFrame + dy)
    end

    if ENCANTAR.panel and ENCANTAR.panel:IsShown() and ENCANTAR.RefrescarModelo then
        ENCANTAR.RefrescarModelo()
    end
    if PROBADOR.panel and PROBADOR.panel:IsShown() and PROBADOR.RefrescarModelo then
        PROBADOR.RefrescarModelo()
    end
end

function FN.AjustarEscalaPantalla()
    if not S.frame or not UIParent then return end
    local uiW = UIParent:GetWidth() or 1280
    local uiH = UIParent:GetHeight() or 720
    local ladoAbierto = (ENCANTAR.panel and ENCANTAR.panel:IsShown())
        or (PROBADOR.panel and PROBADOR.panel:IsShown())
    local railAbierto = S.railFondo and S.railFondo:IsShown()
    local anchoTotal = S.W + (railAbierto and 86 or 12) + (ladoAbierto and (S.SIDE_W + 10) or 0)
    local escalaBase = 1.25
    local maxEscalaW = (uiW * 0.96) / anchoTotal
    local maxEscalaH = (uiH * 0.94) / S.H
    local escalaFinal = math.min(escalaBase, maxEscalaW, maxEscalaH)
    S.frame:SetScale(math.max(0.50, escalaFinal))
    FN.AsegurarEnPantalla()
end
