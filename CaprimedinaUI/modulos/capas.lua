local addonName, C = ...
local _G = _G or getfenv(0)

local CAPA_FRENTE  = "HIGH"
local CAPA_TECLADO = "DIALOG"
local CAPA_ATRAS   = "MEDIUM"

local NOMBRES = {
    "UnifiedBagFrame",
    "UnifiedBankFrame",
    "CapriRecetasFrame",
    "CapriDialogoFrame",
    "CapriVendedorFrame",
    "CapriCorreoFrame",
    "CapriSubastaFrame",
    "AndroidTouchKeyboard",
    "ChatFrame1",
}

if C and type(C.VentanasFrames) == "table" then
    for _, n in ipairs(C.VentanasFrames) do
        NOMBRES[#NOMBRES + 1] = n
    end
end

local NOMBRES_SET = {}
local tops = {}
for _, n in ipairs(NOMBRES) do
    if not NOMBRES_SET[n] then
        NOMBRES_SET[n] = true
        tops[#tops + 1] = n
    end
end

local function EsChatGrande()
    local cf = _G.ChatFrame1
    if not cf then return false end
    local escala = (cf.GetScale and cf:GetScale()) or 1
    return escala > 1.05
end

local function EsBolsa(f)
    local bag = _G.UnifiedBagFrame
    local bank = _G.UnifiedBankFrame
    return (bag and f == bag) or (bank and f == bank)
end

local function AsegurarFlyoutArriba()
    local flyout = _G.PaperDollFrameItemFlyout
    if not flyout then return end

    local baseLvl = 20
    local cf = _G.CharacterFrame
    if cf and cf.GetFrameLevel then
        baseLvl = (cf:GetFrameLevel() or 1) + 20
    end

    if flyout.SetFrameStrata then
        pcall(flyout.SetFrameStrata, flyout, "DIALOG")
    end
    if flyout.SetFrameLevel then
        pcall(flyout.SetFrameLevel, flyout, baseLvl)
    end
    if flyout.Raise then
        pcall(flyout.Raise, flyout)
    end

    local btns = _G.PaperDollFrameItemFlyoutButtons or flyout.buttons
    if btns then
        if btns.SetFrameStrata then
            pcall(btns.SetFrameStrata, btns, "DIALOG")
        end
        if btns.SetFrameLevel then
            pcall(btns.SetFrameLevel, btns, baseLvl + 2)
        end
        local n = btns.GetNumChildren and btns:GetNumChildren() or 0
        if n > 0 and btns.GetChildren then
            for i = 1, n do
                local b = select(i, btns:GetChildren())
                if b then
                    if b.SetFrameStrata then pcall(b.SetFrameStrata, b, "DIALOG") end
                    if b.SetFrameLevel then pcall(b.SetFrameLevel, b, baseLvl + 4) end
                end
            end
        end
    end

    local hl = _G.PaperDollFrameItemFlyoutHighlight
    if hl then
        if hl.SetFrameStrata then pcall(hl.SetFrameStrata, hl, "DIALOG") end
        if hl.SetFrameLevel then pcall(hl.SetFrameLevel, hl, baseLvl + 6) end
    end
end

local function EsTop(f)
    if not f or not f.GetParent then return false end
    local p = f:GetParent()
    local guard = 0
    while p and guard < 32 do
        guard = guard + 1
        local pn = p.GetName and p:GetName()
        if pn and NOMBRES_SET[pn] then return false end
        p = p.GetParent and p:GetParent() or nil
    end
    return true
end

local function RecordarBase(f)
    if not f._capriZBase and f.GetFrameStrata then
        f._capriZBase = f:GetFrameStrata()
    end
end

local function PonerCapa(top, capa)
    if not top then return end
    if InCombatLockdown and InCombatLockdown() and top.IsProtected and top:IsProtected() then return end
    RecordarBase(top)
    if top.SetFrameStrata then
        pcall(top.SetFrameStrata, top, capa)
    end
    if top == _G.CharacterFrame then
        AsegurarFlyoutArriba()
    end
end

local function RestaurarCapa(top)
    if not top then return end
    if InCombatLockdown and InCombatLockdown() and top.IsProtected and top:IsProtected() then return end
    if top._capriZBase and top.SetFrameStrata then
        pcall(top.SetFrameStrata, top, top._capriZBase)
    end
    if top == _G.CharacterFrame then
        AsegurarFlyoutArriba()
    end
end

local ultimoFrente = nil

local function EsDescendiente(f, ancestro)
    if not f or not ancestro then return false end
    if f == ancestro then return true end
    local cur = f
    local guard = 0
    while cur and guard < 32 do
        guard = guard + 1
        if cur == ancestro then return true end
        cur = cur.GetParent and cur:GetParent() or nil
    end
    return false
end

local function TopPropietarioDe(f)
    local cur = f
    local guard = 0
    while cur and guard < 32 do
        guard = guard + 1
        local n = cur.GetName and cur:GetName()
        if n and NOMBRES_SET[n] and EsTop(cur) then
            return cur
        end
        cur = cur.GetParent and cur:GetParent() or nil
    end
    return nil
end

local function EsTecladoDeChat()
    local vkb = _G.AndroidTouchKeyboard
    if not vkb then return false end
    local eb = vkb.activeEditBox
    if eb and eb ~= _G.ChatFrame1EditBox and not EsDescendiente(eb, _G.ChatFrame1) then
        return false
    end
    return EsChatGrande() or (eb ~= nil and (eb == _G.ChatFrame1EditBox or EsDescendiente(eb, _G.ChatFrame1)))
end

local function PonerTecladoArriba()
    local vkb = _G.AndroidTouchKeyboard
    if not vkb or not (vkb.IsShown and vkb:IsShown()) then return end
    if vkb.SetFrameStrata then
        pcall(vkb.SetFrameStrata, vkb, CAPA_TECLADO)
    end
    if vkb.Raise then
        pcall(vkb.Raise, vkb)
    end
    vkb._capriZRaised = true
end

local function PonerTecladoAtras()
    local vkb = _G.AndroidTouchKeyboard
    if not vkb or not (vkb.IsShown and vkb:IsShown()) then return end
    if vkb.SetFrameStrata then
        pcall(vkb.SetFrameStrata, vkb, "MEDIUM")
    end
    vkb._capriZRaised = false
end

local function BajarVentana(win)
    if not win then return end
    if EsBolsa(win) then
        if _G.CapriSetBagStrata then
            pcall(_G.CapriSetBagStrata, CAPA_ATRAS)
        end
    elseif win == _G.ChatFrame1 then
        local eb = _G.ChatFrame1EditBox
        if EsChatGrande() then
            PonerCapa(win, CAPA_ATRAS)
            if eb and eb.SetFrameStrata then pcall(eb.SetFrameStrata, eb, CAPA_ATRAS) end
        else
            PonerCapa(win, "LOW")
            if eb and eb.SetFrameStrata then pcall(eb.SetFrameStrata, eb, "DIALOG") end
        end
    else
        PonerCapa(win, CAPA_ATRAS)
    end
    win._capriZRaised = false
end

local function RestaurarChat()
    local cf = _G.ChatFrame1
    if not cf then return end
    local eb = _G.ChatFrame1EditBox
    if EsChatGrande() then
        PonerCapa(cf, CAPA_ATRAS)
        if eb and eb.SetFrameStrata then pcall(eb.SetFrameStrata, eb, CAPA_ATRAS) end
    else
        PonerCapa(cf, "LOW")
        if eb and eb.SetFrameStrata then pcall(eb.SetFrameStrata, eb, "DIALOG") end
    end
    cf._capriZRaised = false
    if ultimoFrente == cf then ultimoFrente = nil end
end

local function AlFrente(top)
    if not top or not top.IsShown or not top:IsShown() then return end

    local vkb = _G.AndroidTouchKeyboard
    if vkb and top == vkb then
        local cf = _G.ChatFrame1
        if EsTecladoDeChat() and cf and cf.IsShown and cf:IsShown() then
            AlFrente(cf)
            return
        end

        local owner = vkb.activeEditBox and TopPropietarioDe(vkb.activeEditBox)
        if owner and owner ~= vkb and owner.IsShown and owner:IsShown() then
            if ultimoFrente and ultimoFrente ~= owner then
                BajarVentana(ultimoFrente)
            end
            if EsBolsa(owner) then
                if _G.CapriSetBagStrata then pcall(_G.CapriSetBagStrata, CAPA_FRENTE) end
            else
                PonerCapa(owner, CAPA_FRENTE)
            end
            if owner.Raise then pcall(owner.Raise, owner) end
            owner._capriZRaised = true
            ultimoFrente = owner
        end
        PonerTecladoArriba()
        return
    end

    if top == _G.ChatFrame1 then
        if not EsChatGrande() then return end
        if ultimoFrente and ultimoFrente ~= top then
            BajarVentana(ultimoFrente)
        end
        PonerCapa(top, CAPA_FRENTE)
        if top.Raise then pcall(top.Raise, top) end
        local eb = _G.ChatFrame1EditBox
        if eb and eb.IsShown and eb:IsShown() then
            if eb.SetFrameStrata then pcall(eb.SetFrameStrata, eb, CAPA_FRENTE) end
            if eb.Raise then pcall(eb.Raise, eb) end
        end
        top._capriZRaised = true
        ultimoFrente = top
        if vkb and vkb.IsShown and vkb:IsShown() and EsTecladoDeChat() then
            PonerTecladoArriba()
        end
        return
    end

    if ultimoFrente and ultimoFrente ~= top then
        BajarVentana(ultimoFrente)
    end

    local yaAlFrente = (ultimoFrente == top)
        and top._capriZRaised
        and (not top.GetFrameStrata or top:GetFrameStrata() == CAPA_FRENTE)
    if not yaAlFrente then
        if EsBolsa(top) then
            if _G.CapriSetBagStrata then
                pcall(_G.CapriSetBagStrata, CAPA_FRENTE)
            end
        else
            PonerCapa(top, CAPA_FRENTE)
        end

        if top.Raise then
            pcall(top.Raise, top)
        end
        if top == _G.CharacterFrame then
            AsegurarFlyoutArriba()
        end
        top._capriZRaised = true
    end
    ultimoFrente = top

    if vkb and vkb.IsShown and vkb:IsShown() then
        if vkb.activeEditBox and EsDescendiente(vkb.activeEditBox, top) then
            PonerTecladoArriba()
        else
            PonerTecladoAtras()
        end
    end
end

if C then
    C.AlFrente = AlFrente
    C.RestaurarChat = RestaurarChat
end

local function Restaurar(top)
    if not top then return end
    if ultimoFrente == top then ultimoFrente = nil end

    if top == _G.AndroidTouchKeyboard then
        if top.SetFrameStrata then
            pcall(top.SetFrameStrata, top, CAPA_TECLADO)
        end
        top._capriZRaised = false
        return
    end

    if EsBolsa(top) then
        top._capriZRaised = false
        return
    elseif top == _G.ChatFrame1 then
        RestaurarChat()
    else
        RestaurarCapa(top)
    end
    top._capriZRaised = false
end

local vistosPool = {}
local function LimpiarVistos()
    for k in pairs(vistosPool) do
        vistosPool[k] = nil
    end
end

local Enganchar

local function EngancharLista(top, vistos, ...)
    local n = select("#", ...)
    for i = 1, n do
        local c = select(i, ...)
        if c then
            Enganchar(c, top, vistos)
        end
    end
end

Enganchar = function(f, top, vistos)
    if not f or vistos[f] then return end
    vistos[f] = true

    local nChildren = f.GetNumChildren and f:GetNumChildren() or 0

    if not f._capriZHook then
        f._capriZHook = true
        if f.HookScript then
            pcall(f.HookScript, f, "OnMouseDown", function()
                AlFrente(top)
            end)
        end
        if top == f and f.HookScript then
            pcall(f.HookScript, f, "OnShow", function()
                if not (EsBolsa(top) and top._capriZChildCount == (top.GetNumChildren and top:GetNumChildren() or 0)) then
                    LimpiarVistos()
                    Enganchar(top, top, vistosPool)
                    LimpiarVistos()
                end
                AlFrente(top)
            end)
            pcall(f.HookScript, f, "OnHide", function()
                Restaurar(top)
            end)
        end
    elseif f._capriZChildCount == nChildren then
        return
    end

    f._capriZChildCount = nChildren
    if nChildren > 0 and f.GetChildren then
        EngancharLista(top, vistos, f:GetChildren())
    end
end

local function TopDe(nombre)
    return _G[nombre]
end

local function EngancharExtrasChat()
    local cf = _G.ChatFrame1
    if not cf then return end
    local eb = _G.ChatFrame1EditBox
    if eb and not eb._capriZChatHook and eb.HookScript then
        eb._capriZChatHook = true
        pcall(eb.HookScript, eb, "OnMouseDown", function() AlFrente(cf) end)
        pcall(eb.HookScript, eb, "OnEditFocusGained", function() AlFrente(cf) end)
        pcall(eb.HookScript, eb, "OnShow", function() AlFrente(cf) end)
    end
    local tab = _G.ChatFrame1Tab
    if tab and not tab._capriZChatHook and tab.HookScript then
        tab._capriZChatHook = true
        pcall(tab.HookScript, tab, "OnMouseDown", function() AlFrente(cf) end)
    end
end

local function AsegurarTooltipArriba(tt)
    if not tt then return end
    if tt.SetFrameStrata then
        pcall(tt.SetFrameStrata, tt, "TOOLTIP")
    end
    if tt.Raise then
        pcall(tt.Raise, tt)
    end
end

local TOOLTIPS = {
    "GameTooltip",
    "ShoppingTooltip1",
    "ShoppingTooltip2",
    "ItemRefTooltip",
}

local function EngancharTooltips()
    for _, ttName in ipairs(TOOLTIPS) do
        local tt = _G[ttName]
        if tt and not tt._capriTooltipHook then
            tt._capriTooltipHook = true
            if tt.HookScript then
                pcall(tt.HookScript, tt, "OnShow", AsegurarTooltipArriba)
            end
            if type(tt.SetOwner) == "function" then
                hooksecurefunc(tt, "SetOwner", function(self)
                    AsegurarTooltipArriba(self)
                end)
            end
        end
    end
end

local flyoutFnHooked = false
local function EngancharFlyoutEquipo()
    local flyout = _G.PaperDollFrameItemFlyout
    if flyout and not flyout._capriFlyoutHook then
        flyout._capriFlyoutHook = true
        if flyout.HookScript then
            pcall(flyout.HookScript, flyout, "OnShow", AsegurarFlyoutArriba)
        end
        AsegurarFlyoutArriba()
    end
    if not flyoutFnHooked and type(_G.PaperDollFrameItemFlyout_Show) == "function" then
        flyoutFnHooked = true
        hooksecurefunc("PaperDollFrameItemFlyout_Show", AsegurarFlyoutArriba)
    end
end

for _, n in ipairs(tops) do
    local f = TopDe(n)
    if f and EsTop(f) then
        LimpiarVistos()
        Enganchar(f, f, vistosPool)
        LimpiarVistos()
    end
end
EngancharExtrasChat()
EngancharTooltips()
EngancharFlyoutEquipo()

if type(ShowUIPanel) == "function" then
    hooksecurefunc("ShowUIPanel", function(f)
        if not f or not f.GetName then return end
        local n = f:GetName()
        if n and NOMBRES_SET[n] and EsTop(f) then
            if not f._capriZHook then
                LimpiarVistos()
                Enganchar(f, f, vistosPool)
                LimpiarVistos()
            end
            if f.IsShown and f:IsShown() then
                AlFrente(f)
            end
        end
    end)
end

local scan = CreateFrame("Frame")
local scanTicksLeft = 4
local t = 0

local function EscanearPendientes()
    local missing = false
    for _, n in ipairs(tops) do
        local f = TopDe(n)
        if not f then
            missing = true
        elseif not f._capriZHook and EsTop(f) then
            LimpiarVistos()
            Enganchar(f, f, vistosPool)
            LimpiarVistos()
            if f.IsShown and f:IsShown() then
                AlFrente(f)
            end
        end
    end
    EngancharExtrasChat()
    EngancharTooltips()
    EngancharFlyoutEquipo()

    local cf = _G.ChatFrame1
    if cf and cf._capriZRaised and not EsChatGrande() then
        RestaurarChat()
    end
    return missing
end

local function AsegurarEditBoxQuien()
    local eb = _G.WhoFrameEditBox
    if not eb then return end
    if eb.EnableMouse then pcall(eb.EnableMouse, eb, true) end
    if eb.EnableKeyboard then pcall(eb.EnableKeyboard, eb, true) end
    local wf = _G.WhoFrame
    if wf and wf.GetFrameLevel and eb.GetFrameLevel and eb.SetFrameLevel then
        local targetLvl = (wf:GetFrameLevel() or 1) + 5
        if eb:GetFrameLevel() < targetLvl then
            pcall(eb.SetFrameLevel, eb, targetLvl)
        end
    end
end

local function InstalarHookQuien()
    if _G.WhoFrame and not _G.WhoFrame._capriQuienHook and _G.WhoFrame.HookScript then
        _G.WhoFrame._capriQuienHook = true
        pcall(_G.WhoFrame.HookScript, _G.WhoFrame, "OnShow", AsegurarEditBoxQuien)
    end
    if _G.FriendsFrame and not _G.FriendsFrame._capriQuienHook and _G.FriendsFrame.HookScript then
        _G.FriendsFrame._capriQuienHook = true
        pcall(_G.FriendsFrame.HookScript, _G.FriendsFrame, "OnShow", AsegurarEditBoxQuien)
    end
end
InstalarHookQuien()

SLASH_CAPRIQUIEN1 = "/capriquien"
SlashCmdList["CAPRIQUIEN"] = function()
    local eb = _G.WhoFrameEditBox
    if not eb then
        DEFAULT_CHAT_FRAME:AddMessage("|cffff4444CapriQuien:|r WhoFrameEditBox no existe.")
        return
    end
    local eff = (eb.GetEffectiveScale and eb:GetEffectiveScale()) or 1
    local l, r, b, t = eb:GetLeft(), eb:GetRight(), eb:GetBottom(), eb:GetTop()
    local strata = eb.GetFrameStrata and eb:GetFrameStrata() or "?"
    local lvl = eb.GetFrameLevel and eb:GetFrameLevel() or -1
    local ff = _G.FriendsFrame
    DEFAULT_CHAT_FRAME:AddMessage(string.format(
        "|cff00ccffCapriQuien:|r EB shown=%s mouse=%s strata=%s lvl=%s scale=%.2f focus=%s",
        tostring(eb:IsShown()), tostring(eb.IsMouseEnabled and eb:IsMouseEnabled()),
        tostring(strata), tostring(lvl), (eb.GetScale and eb:GetScale()) or 1,
        tostring(eb.HasFocus and eb:HasFocus())
    ))
    if ff then
        DEFAULT_CHAT_FRAME:AddMessage(string.format(
            "  FriendsFrame shown=%s strata=%s lvl=%s scale=%.2f",
            tostring(ff:IsShown()), tostring(ff.GetFrameStrata and ff:GetFrameStrata()),
            tostring(ff.GetFrameLevel and ff:GetFrameLevel()), (ff.GetScale and ff:GetScale()) or 1
        ))
    end
    if l and r and b and t then
        local cx = ((l + r) * 0.5) * eff
        local cy = ((b + t) * 0.5) * eff
        DEFAULT_CHAT_FRAME:AddMessage(string.format("  Centro EB px=(%.0f, %.0f) rect L=%.0f R=%.0f B=%.0f T=%.0f",
            cx, cy, l * eff, r * eff, b * eff, t * eff))
        local strataRank = { BACKGROUND = 1, LOW = 2, MEDIUM = 3, HIGH = 4, DIALOG = 5, FULLSCREEN = 6, FULLSCREEN_DIALOG = 7, TOOLTIP = 8 }
        local ebRank = strataRank[strata] or 0
        local f = EnumerateFrames()
        local hits = 0
        while f and hits < 10 do
            if f ~= eb and f.IsVisible and f:IsVisible() and f.IsMouseEnabled and f:IsMouseEnabled() then
                local fl, fr, fb, ft = f.GetLeft and f:GetLeft(), f.GetRight and f:GetRight(), f.GetBottom and f:GetBottom(), f.GetTop and f:GetTop()
                local fe = (f.GetEffectiveScale and f:GetEffectiveScale()) or 1
                if fl and fr and fb and ft then
                    if cx >= fl * fe and cx <= fr * fe and cy >= fb * fe and cy <= ft * fe then
                        local fs = f.GetFrameStrata and f:GetFrameStrata() or "?"
                        local flvl = f.GetFrameLevel and f:GetFrameLevel() or -1
                        local fRank = strataRank[fs] or 0
                        if fRank > ebRank or (fRank == ebRank and flvl >= lvl) then
                            hits = hits + 1
                            DEFAULT_CHAT_FRAME:AddMessage(string.format(
                                "  ENCIMA: %s (%s lvl=%d eff=%.2f)",
                                (f.GetName and f:GetName()) or "(sin nombre)", fs, flvl, fe
                            ))
                        end
                    end
                end
            end
            f = EnumerateFrames(f)
        end
        if hits == 0 then
            DEFAULT_CHAT_FRAME:AddMessage("  Ningun frame con raton encima del centro de WhoFrameEditBox.")
        end
    end
end

local function ScanOnUpdate(self, dt)
    t = t + dt
    if t < 3.0 then return end
    t = 0
    local missing = EscanearPendientes()
    scanTicksLeft = scanTicksLeft - 1
    if not missing or scanTicksLeft <= 0 then
        self:SetScript("OnUpdate", nil)
    end
end

scan:RegisterEvent("ADDON_LOADED")
scan:RegisterEvent("PLAYER_ENTERING_WORLD")
scan:SetScript("OnEvent", function()
    local missing = EscanearPendientes()
    if missing then
        scanTicksLeft = 3
        t = 0
        scan:SetScript("OnUpdate", ScanOnUpdate)
    else
        scan:SetScript("OnUpdate", nil)
    end
end)

scan:SetScript("OnUpdate", ScanOnUpdate)

-- === DIAGNOSTICO TEMPORAL ===
local _G = _G or getfenv(0)

local marco = CreateFrame("Frame")
local previo = nil
local dentro = false
local pendientes = {}

_G.__capriEvt = _G.__capriEvt or { ult = "inicio", hist = {} }

local function lista()
    if type(CaprimedinaUIDB) ~= "table" then CaprimedinaUIDB = {} end
    CaprimedinaUIDB.__diag = CaprimedinaUIDB.__diag or {}
    return CaprimedinaUIDB.__diag
end

local function traza()
    if type(debugstack) ~= "function" then return "" end
    local ok, s = pcall(debugstack, 2, 12, 12)
    if ok and type(s) == "string" then return s end
    return ""
end

local function hora()
    if type(date) == "function" then
        local ok, s = pcall(date, "%H:%M:%S")
        if ok and s then return s end
    end
    return "?"
end

local function guardar(tipo, texto)
    local ult = "?"
    if _G.__capriEvt and _G.__capriEvt.ult then ult = tostring(_G.__capriEvt.ult) end
    local destino = (type(CaprimedinaUIDB) == "table") and lista() or pendientes
    destino[#destino + 1] = string.format("[%s] EVENTO=%s TIPO=%s\n%s\nTRAZA:\n%s",
        hora(), ult, tipo, tostring(texto), traza())
    while #destino > 200 do table.remove(destino, 1) end
end

local function volcar()
    if type(CaprimedinaUIDB) == "table" and #pendientes > 0 then
        local d = lista()
        for _, m in ipairs(pendientes) do
            d[#d + 1] = m
        end
        pendientes = {}
    end
end

local function handler(msg)
    local texto = tostring(msg)
    pcall(guardar, "error", texto)

    -- Los fallos al compilar /run, /script o macros (trozo "[string ...]")
    -- solo se registran: no abren la ventana de error del juego.
    if string.find(texto, '^%[string "', 1) then
        return
    end

    if previo and not dentro then
        dentro = true
        pcall(previo, msg)
        dentro = false
    end
end

local function instalar()
    if type(geterrorhandler) == "function" and type(seterrorhandler) == "function" then
        local actual = geterrorhandler()
        if actual ~= handler then
            previo = actual
            seterrorhandler(handler)
        end
    end
    volcar()
end

-- Detecta loadstring que no compilen y guarda codigo y traza.
if type(loadstring) == "function" and not _G.__capriDiagHook then
    _G.__capriDiagHook = true
    local loadstringOriginal = loadstring
    loadstring = function(codigo, nombre)
        local fn, err = loadstringOriginal(codigo, nombre)
        if not fn then
            pcall(guardar, "loadstring", string.format("nombre=%s\nerror=%s\ncodigo=%s",
                tostring(nombre), tostring(err), tostring(codigo):sub(1, 300)))
        end
        return fn, err
    end
end

-- Vigila RunScript (usado por /run, /script y algunos addons).
if type(_G.RunScript) == "function" and not _G.__capriRunHook then
    _G.__capriRunHook = true
    local runOriginal = _G.RunScript
    _G.RunScript = function(codigo)
        local ok, err = pcall(runOriginal, codigo)
        if not ok then
            pcall(guardar, "runscript", string.format("error=%s\ncodigo=%s", tostring(err), tostring(codigo):sub(1, 300)))
        end
    end
end

marco:RegisterEvent("ADDON_LOADED")
marco:RegisterEvent("VARIABLES_LOADED")
marco:RegisterEvent("PLAYER_LOGIN")
marco:RegisterEvent("PLAYER_ENTERING_WORLD")
marco:SetScript("OnEvent", function(self, event, arg1)
    if _G.__capriEvt then
        local et = tostring(event)
        if arg1 ~= nil then et = et .. ":" .. tostring(arg1) end
        _G.__capriEvt.ult = et
        local h = _G.__capriEvt.hist
        h[#h + 1] = et
        while #h > 25 do table.remove(h, 1) end
        if type(CaprimedinaUIDB) == "table" then
            CaprimedinaUIDB.__diagEvt = h
        end
    end
    instalar()
end)

if type(CaprimedinaUIDB) == "table" then CaprimedinaUIDB.__diagVer = "v2" end

instalar()

SLASH_CAPRIDIAG1 = "/caprierrores"
SlashCmdList["CAPRIDIAG"] = function()
    local d = (type(CaprimedinaUIDB) == "table") and CaprimedinaUIDB.__diag
    if not d or #d == 0 then
        DEFAULT_CHAT_FRAME:AddMessage("|cff00ff00CapriDiag:|r sin errores registrados.")
        return
    end
    DEFAULT_CHAT_FRAME:AddMessage(string.format("|cff00ff00CapriDiag:|r %d entradas (ultimas 3):", #d))
    for i = math.max(1, #d - 2), #d do
        DEFAULT_CHAT_FRAME:AddMessage(d[i])
    end
end

SLASH_CAPRIEVT1 = "/caprieventos"
SlashCmdList["CAPRIEVT"] = function()
    if type(_G.__capriEvt) ~= "table" then
        DEFAULT_CHAT_FRAME:AddMessage("sin eventos")
        return
    end
    local h = _G.__capriEvt.hist or {}
    DEFAULT_CHAT_FRAME:AddMessage("ultimo: " .. tostring(_G.__capriEvt.ult))
    for _, e in ipairs(h) do
        DEFAULT_CHAT_FRAME:AddMessage("evt: " .. tostring(e))
    end
end
