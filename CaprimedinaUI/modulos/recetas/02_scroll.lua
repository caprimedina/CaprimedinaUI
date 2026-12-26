-- ============================================================
--  Recetas: desplazamiento táctil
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

function SCROLL.CursorY(ref)
    local _, y = GetCursorPosition()
    local esc = (ref and ref.GetEffectiveScale and ref:GetEffectiveScale()) or 1
    if esc <= 0 then esc = 1 end
    return y / esc
end

function SCROLL.CursorX(ref)
    local x = GetCursorPosition()
    local esc = (ref and ref.GetEffectiveScale and ref:GetEffectiveScale()) or 1
    if esc <= 0 then esc = 1 end
    return x / esc
end

function SCROLL.Crear(scrollFrame, barSlider, opts)
    opts = opts or {}
    local ctrl = {
        scroll = scrollFrame,
        slider = barSlider,
        umbral = opts.umbral or 8,
        friccion = opts.friccion or 7.2,
        presionado = false,
        arrastrando = false,
        ultimoArrastre = 0,
        yInicio = 0,
        yAnterior = 0,
        scrollInicio = 0,
        velocidad = 0,
    }

    function ctrl:GetMax()
        if self.slider then
            local _, mx = self.slider:GetMinMaxValues()
            return math.max(0, mx or 0)
        end
        local hijo = self.scroll:GetScrollChild()
        if not hijo then return 0 end
        return math.max(0, (hijo:GetHeight() or 0) - (self.scroll:GetHeight() or 0))
    end

    function ctrl:GetValor()
        if self.slider then
            return self.slider:GetValue() or 0
        end
        return self.scroll:GetVerticalScroll() or 0
    end

    function ctrl:SetValor(v)
        local mx = self:GetMax()
        v = math.max(0, math.min(mx, v))
        if self.slider then
            self.slider:SetValue(v)
        else
            self.scroll:SetVerticalScroll(v)
        end
        return v
    end

    function ctrl:Detener()
        self.presionado = false
        self.arrastrando = false
        self.velocidad = 0
    end

    function ctrl:FueArrastre()
        if self.arrastrando then return true end
        return (GetTime() - (self.ultimoArrastre or 0)) < 0.12
    end

    function ctrl:IniciarToque()
        if self:GetMax() <= 0 then
            self.presionado = false
            self.arrastrando = false
            return
        end
        self.presionado = true
        self.arrastrando = false
        self.velocidad = 0
        self.yInicio = SCROLL.CursorY(self.scroll)
        self.yAnterior = self.yInicio
        self.scrollInicio = self:GetValor()
    end

    function ctrl:SoltarToque()
        if self.arrastrando then
            self.ultimoArrastre = GetTime()
        end
        self.presionado = false
        self.arrastrando = false
    end

    function ctrl:Conectar(widget)
        if not widget or widget._capriScrollHooked or not widget.HookScript then return end
        widget._capriScrollHooked = true
        pcall(widget.HookScript, widget, "OnMouseDown", function(_, boton)
            if boton == "LeftButton" then
                ctrl:IniciarToque()
            end
        end)
        pcall(widget.HookScript, widget, "OnMouseUp", function(_, boton)
            if boton == "LeftButton" then
                ctrl:SoltarToque()
            end
        end)
    end

    local updater = CreateFrame("Frame", nil, scrollFrame)
    updater:SetScript("OnUpdate", function(_, dt)
        dt = math.min(0.05, dt or 0)
        if dt <= 0 then return end

        if ctrl.presionado then
            if IsMouseButtonDown and not IsMouseButtonDown("LeftButton") then
                ctrl:SoltarToque()
                return
            end
            local yActual = SCROLL.CursorY(ctrl.scroll)
            local deltaTotal = yActual - ctrl.yInicio
            if not ctrl.arrastrando and math.abs(deltaTotal) >= ctrl.umbral then
                ctrl.arrastrando = true
                ctrl.ultimoArrastre = GetTime()
                if GameTooltip then GameTooltip:Hide() end
            end
            if ctrl.arrastrando then
                ctrl.ultimoArrastre = GetTime()
                local nuevo = ctrl.scrollInicio + deltaTotal
                local aplicado = ctrl:SetValor(nuevo)
                local velInst = (yActual - ctrl.yAnterior) / dt
                ctrl.velocidad = ctrl.velocidad * 0.35 + velInst * 0.65
                if aplicado <= 0 or aplicado >= ctrl:GetMax() then
                    ctrl.velocidad = 0
                end
            end
            ctrl.yAnterior = yActual
        elseif math.abs(ctrl.velocidad) > 8 then
            local mx = ctrl:GetMax()
            if mx <= 0 then
                ctrl.velocidad = 0
                return
            end
            local actualVal = ctrl:GetValor()
            local siguiente = actualVal + ctrl.velocidad * dt
            if siguiente <= 0 then
                ctrl:SetValor(0)
                ctrl.velocidad = 0
            elseif siguiente >= mx then
                ctrl:SetValor(mx)
                ctrl.velocidad = 0
            else
                ctrl:SetValor(siguiente)
                ctrl.velocidad = ctrl.velocidad * math.exp(-ctrl.friccion * dt)
            end
        else
            ctrl.velocidad = 0
        end
    end)

    ctrl:Conectar(scrollFrame)
    local hijo = scrollFrame:GetScrollChild()
    if hijo then ctrl:Conectar(hijo) end
    return ctrl
end

function SCROLL.ConectarBarraTactil(barSlider, ctrl)
    local arrastrandoBarra = false

    local function MoverPorCursor()
        local _, mx = barSlider:GetMinMaxValues()
        mx = math.max(0, mx or 0)
        if mx <= 0 then return end
        local top = barSlider:GetTop()
        local bottom = barSlider:GetBottom()
        if not top or not bottom or top <= bottom then return end
        local cy = SCROLL.CursorY(barSlider)
        local t = (top - cy) / (top - bottom)
        t = math.max(0, math.min(1, t))
        if ctrl then ctrl:Detener() end
        barSlider:SetValue(t * mx)
    end

    barSlider:HookScript("OnMouseDown", function(_, boton)
        if boton == "LeftButton" then
            FN.TraerAlFrente()
            arrastrandoBarra = true
            MoverPorCursor()
        end
    end)
    barSlider:HookScript("OnMouseUp", function(_, boton)
        if boton == "LeftButton" then
            arrastrandoBarra = false
        end
    end)

    local f = CreateFrame("Frame", nil, barSlider)
    f:SetScript("OnUpdate", function()
        if not arrastrandoBarra then return end
        if IsMouseButtonDown and not IsMouseButtonDown("LeftButton") then
            arrastrandoBarra = false
            return
        end
        MoverPorCursor()
    end)
end
