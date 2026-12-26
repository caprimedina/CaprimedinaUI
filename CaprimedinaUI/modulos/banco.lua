local _G = _G or getfenv(0)
local unpack = _G.unpack or (_G.table and _G.table.unpack)
local wipe = _G.wipe or function(t)
    for k in pairs(t) do t[k] = nil end
end
local C = _G.CapriUI
local S = C and C.BagShared
if not S then return end

_G.CapriUIState = _G.CapriUIState or {}
_G.CapriHighlightRegistry = _G.CapriHighlightRegistry or {}
local CapriHighlightRegistry = _G.CapriHighlightRegistry

local BANK_MAIN_ID = S.BANK_MAIN_ID
local mainBagsList = S.mainBagsList
local bankBagsList = S.bankBagsList
local bankAllBagsList = S.bankAllBagsList

local BAG_MEDIA = S.media
local ORO = S.colors.ORO
local ORO_CLARO = S.colors.ORO_CLARO
local TEXTO_SUAVE = S.colors.TEXTO_SUAVE
local VERDE = S.colors.VERDE

local CrearBorde9 = S.CrearBorde9
local ColocarBorde9 = S.ColocarBorde9
local CrearPanelOscuro = S.CrearPanelOscuro
local CrearBotonCapri = S.CrearBotonCapri
local CrearIconoCabecera = S.CrearIconoCabecera
local CrearBuscador = S.CrearBuscador
local StyleLeatherButton = S.StyleLeatherButton
local ColorearBorde = S.ColorearBorde
local CreateCfgRow = S.CreateCfgRow
local CreateToggleRow = S.CreateToggleRow
local EstilizarConfigFrame = S.EstilizarConfigFrame
local GetBagIcon = S.GetBagIcon
local GetSlotButton = S.GetSlotButton
local AplicarFiltroBusquedaSlot = S.AplicarFiltroBusquedaSlot
local AplicarFiltroBusquedaLista = S.AplicarFiltroBusquedaLista
local EnhanceSlot = S.EnhanceSlot
local StripFrameTextures = S.StripFrameTextures
local ForceOpenBags = S.ForceOpenBags
local RaiseFamily = S.RaiseFamily
local BankEnabled = S.BankEnabled or S.BagsEnabled

local NormalizarTexto = C.NormalizarTexto

-- Ordenador propio y exclusivo del banco
local bankSorter = S.CrearOrdenador()

local RaiseBankWindow
local OrganizeBankItems
local bankFrame

local bankScale = 1.0
local bankCols = 10
local showBankTitles = true
local isBankLocked = false
local showBankSideBags = true

local bankSearchText = ""
local bankSearchBox, bankSearchEB
local currentBagStrata = "HIGH"
local updatePending = false
local updateTimer = 0
local hasBitBand = _G.bit and _G.bit.band
local SyncBankOnUpdate

local function ObtenerItemID(link)
    if not link then return nil end
    local id = string.match(link, "item:(%d+)")
    return id and tonumber(id) or nil
end

local function PuedeIrEnBolsaBanco(itemFamily, bagFamily)
    if not bagFamily or bagFamily == 0 then return true end
    if not itemFamily or itemFamily == 0 or not hasBitBand then return false end
    return hasBitBand(itemFamily, bagFamily) ~= 0
end

local depositState = {
    activo = false,
    timer = 0,
    pasos = 0,
    movidos = 0,
    statusHold = 0,
    waitConfirm = false,
    waitTimer = 0,
    intentos = {},
    onStatus = nil,
    onDone = nil,
}

local function DetenerDepositoRapido(msg)
    depositState.activo = false
    depositState.waitConfirm = false
    depositState.waitTimer = 0
    depositState.intentos = {}
    if CursorHasItem and CursorHasItem() then
        ClearCursor()
    end
    if msg and depositState.onStatus then
        depositState.statusHold = 2.4
        pcall(depositState.onStatus, msg)
    end
    if depositState.onDone then
        pcall(depositState.onDone)
    end
    if SyncBankOnUpdate then SyncBankOnUpdate() end
end

local function EjecutarPasoDeposito()
    if not depositState.activo then return end
    if not bankFrame or not bankFrame:IsVisible() then
        DetenerDepositoRapido(nil)
        return
    end
    if (InCombatLockdown and InCombatLockdown()) or UnitIsDeadOrGhost("player") then
        DetenerDepositoRapido("No se puede depositar en combate")
        return
    end
    if CursorHasItem and CursorHasItem() then
        ClearCursor()
        return
    end

    local bankSlots = {}
    local bankItemIDs = {}
    for _, bag in ipairs(bankAllBagsList) do
        local numSlots = GetContainerNumSlots(bag) or 0
        local _, bagFam = 0, 0
        if GetContainerNumFreeSlots then
            _, bagFam = GetContainerNumFreeSlots(bag)
        end
        bagFam = bagFam or 0

        for slot = 1, numSlots do
            local tex, count, locked, _, _, _, link = GetContainerItemInfo(bag, slot)
            if locked then return end
            link = link or (GetContainerItemLink and GetContainerItemLink(bag, slot))
            local hasItem = (tex ~= nil and link ~= nil)
            local itemID = hasItem and ObtenerItemID(link) or nil
            local maxStack = 1
            if hasItem and GetItemInfo then
                local _, _, _, _, _, _, _, ms = GetItemInfo(link)
                if ms and ms > 0 then maxStack = ms end
            end
            if itemID and itemID ~= 6948 then
                bankItemIDs[itemID] = true
            end
            bankSlots[#bankSlots + 1] = {
                bag = bag,
                slot = slot,
                bagFamily = bagFam,
                hasItem = hasItem,
                itemID = itemID,
                count = count or 0,
                maxStack = maxStack,
            }
        end
    end

    if not next(bankItemIDs) then
        DetenerDepositoRapido("El banco no tiene objetos para apilar")
        return
    end

    local bagCandidates = {}
    for _, bag in ipairs(mainBagsList) do
        local numSlots = GetContainerNumSlots(bag) or 0
        for slot = 1, numSlots do
            local tex, count, locked, _, _, _, link = GetContainerItemInfo(bag, slot)
            if locked then return end
            link = link or (GetContainerItemLink and GetContainerItemLink(bag, slot))
            if tex and link then
                local itemID = ObtenerItemID(link)
                local key = bag .. ":" .. slot
                if itemID and bankItemIDs[itemID] and (depositState.intentos[key] or 0) < 3 then
                    local itemFamily = (GetItemFamily and GetItemFamily(link)) or 0
                    bagCandidates[#bagCandidates + 1] = {
                        key = key,
                        bag = bag,
                        slot = slot,
                        itemID = itemID,
                        count = count or 1,
                        itemFamily = itemFamily,
                    }
                end
            end
        end
    end

    for _, src in ipairs(bagCandidates) do
        for _, dst in ipairs(bankSlots) do
            if dst.hasItem and dst.itemID == src.itemID and dst.count < dst.maxStack then
                if PuedeIrEnBolsaBanco(src.itemFamily, dst.bagFamily) then
                    depositState.intentos[src.key] = (depositState.intentos[src.key] or 0) + 1
                    depositState.waitConfirm = true
                    depositState.waitTimer = 0
                    depositState.movidos = depositState.movidos + 1
                    PickupContainerItem(src.bag, src.slot)
                    PickupContainerItem(dst.bag, dst.slot)
                    return
                end
            end
        end
    end

    for _, src in ipairs(bagCandidates) do
        for _, dst in ipairs(bankSlots) do
            if not dst.hasItem and PuedeIrEnBolsaBanco(src.itemFamily, dst.bagFamily) then
                depositState.intentos[src.key] = (depositState.intentos[src.key] or 0) + 1
                depositState.waitConfirm = true
                depositState.waitTimer = 0
                depositState.movidos = depositState.movidos + 1
                PickupContainerItem(src.bag, src.slot)
                PickupContainerItem(dst.bag, dst.slot)
                return
            end
        end
    end

    if depositState.movidos > 0 then
        DetenerDepositoRapido(string.format("¡%d objeto%s apilado%s al banco!",
            depositState.movidos,
            depositState.movidos == 1 and "" or "s",
            depositState.movidos == 1 and "" or "s"))
    else
        DetenerDepositoRapido("Nada nuevo que apilar al banco")
    end
end

local function IniciarDepositoRapido(onStatus, onDone)
    if bankSorter.EstaActivo() then
        bankSorter.Detener(nil)
    end
    if (InCombatLockdown and InCombatLockdown()) or UnitIsDeadOrGhost("player") then
        if onStatus then
            depositState.statusHold = 2.0
            pcall(onStatus, "No puedes depositar en combate")
            if SyncBankOnUpdate then SyncBankOnUpdate() end
        end
        return
    end
    if CursorHasItem and CursorHasItem() then
        ClearCursor()
    end
    depositState.activo = true
    depositState.timer = 0
    depositState.pasos = 0
    depositState.movidos = 0
    depositState.statusHold = 0
    depositState.waitConfirm = false
    depositState.waitTimer = 0
    depositState.intentos = {}
    depositState.onStatus = onStatus
    depositState.onDone = onDone
    if onStatus then
        pcall(onStatus, "Apilando objetos al banco...")
    end
    if SyncBankOnUpdate then SyncBankOnUpdate() end
    EjecutarPasoDeposito()
end

bankFrame = CreateFrame("Frame", "UnifiedBankFrame", UIParent)
tinsert(UISpecialFrames, "UnifiedBankFrame")
bankFrame:SetPoint("CENTER", -200, 0)
bankFrame:SetFrameStrata("HIGH")
bankFrame:SetFrameLevel(30)
bankFrame:EnableMouse(true)
bankFrame:SetMovable(true)
bankFrame:SetClampedToScreen(true)
bankFrame:SetUserPlaced(true)
bankFrame:RegisterForDrag("LeftButton")

local function GuardarPosicionBanco()
    if not CaprimedinaUIDB then return end
    local point, _, relativePoint, xOfs, yOfs = bankFrame:GetPoint()
    if point and relativePoint and xOfs and yOfs then
        CaprimedinaUIDB.bankPos = { p = point, rp = relativePoint, x = xOfs, y = yOfs }
    end
end

local function IniciarArrastreBanco()
    _G.CapriUIState = _G.CapriUIState or {}
    if RaiseBankWindow then RaiseBankWindow() end
    if isBankLocked then return end
    _G.CapriUIState.dragging = true
    _G.CapriUIState.dragOwner = "bank"
    bankFrame:StartMoving()
    if SyncBankOnUpdate then SyncBankOnUpdate() end
end

local function DetenerArrastreBanco()
    bankFrame:StopMovingOrSizing()
    if _G.CapriUIState and _G.CapriUIState.dragOwner == "bank" then
        _G.CapriUIState.dragging = false
        _G.CapriUIState.dragOwner = nil
    end
    GuardarPosicionBanco()
    if updatePending and bankFrame:IsVisible() and OrganizeBankItems then
        updatePending = false
        updateTimer = 0
        OrganizeBankItems()
    end
    if SyncBankOnUpdate then SyncBankOnUpdate() end
    if RaiseBankWindow then RaiseBankWindow() end
end

bankFrame:SetScript("OnDragStart", IniciarArrastreBanco)
bankFrame:SetScript("OnDragStop", DetenerArrastreBanco)

bankFrame:SetScript("OnHide", function()
    if _G.CapriUIState and _G.CapriUIState.dragOwner == "bank" then
        bankFrame:StopMovingOrSizing()
        _G.CapriUIState.dragging = false
        _G.CapriUIState.dragOwner = nil
    end
    if bankSorter.EstaActivo() then
        bankSorter.Detener(nil)
    end
    if depositState.activo then
        DetenerDepositoRapido(nil)
    end
    bankSearchText = ""
    if bankSearchBox and bankSearchBox.Limpiar then
        bankSearchBox.Limpiar(true)
    end
    AplicarFiltroBusquedaLista(bankBagsList, "", true, true)
    updatePending = false
    updateTimer = 0
    if SyncBankOnUpdate then SyncBankOnUpdate() end
    if CloseBankFrame then pcall(CloseBankFrame) end
end)
bankFrame:Hide()

local BANK_TOP_H = 56
local BANK_PAD = 16

bankFrame:SetBackdrop({
    bgFile   = BAG_MEDIA .. "bolsa_cuerpo",
    tile     = true,
    tileSize = 128,
})
bankFrame:SetBackdropColor(1, 1, 1, 1)
local bankBorde = CrearBorde9(bankFrame, BAG_MEDIA .. "bolsa_borde", 128, 32)

local bankRivets = {}
for i = 1, 4 do
    local t = bankFrame:CreateTexture(nil, "OVERLAY")
    t:SetTexture(BAG_MEDIA .. "remache")
    t:SetSize(11, 11)
    bankRivets[i] = t
end

local bankFlap = CreateFrame("Frame", "UnifiedBankFlap", bankFrame)
bankFlap:SetPoint("TOPLEFT", 2, -2)
bankFlap:SetPoint("TOPRIGHT", -2, -2)
bankFlap:SetHeight(BANK_TOP_H)
bankFlap:SetFrameStrata(bankFrame:GetFrameStrata())
bankFlap:SetFrameLevel(bankFrame:GetFrameLevel() + 2)
bankFlap:SetBackdrop({
    bgFile   = BAG_MEDIA .. "bolsa_solapa_cuerpo",
    tile     = true,
    tileSize = 128,
})
bankFlap:SetBackdropColor(1, 1, 1, 1)
local bankFlapBorde = CrearBorde9(bankFlap, BAG_MEDIA .. "bolsa_solapa_borde", 64, 16)
bankFlap:EnableMouse(true)
bankFlap:RegisterForDrag("LeftButton")
bankFlap:SetScript("OnMouseDown", function() if RaiseBankWindow then RaiseBankWindow() end end)
bankFlap:SetScript("OnDragStart", IniciarArrastreBanco)
bankFlap:SetScript("OnDragStop", DetenerArrastreBanco)

local bankHeaderIcon = CrearIconoCabecera(bankFlap, 38, "Interface\\Icons\\INV_Misc_Coin_02")
bankHeaderIcon:SetPoint("LEFT", bankFlap, "LEFT", 14, 0)

local bankTitle = bankFlap:CreateFontString("UnifiedBankTitle", "OVERLAY")
C.SetOutlineFont(bankTitle, 18)
bankTitle:SetPoint("TOPLEFT", bankHeaderIcon, "TOPRIGHT", 10, -2)
bankTitle:SetTextColor(unpack(ORO_CLARO))
bankTitle:SetText("Banco")

local bankSubtitle = bankFlap:CreateFontString(nil, "OVERLAY")
C.SetOutlineFont(bankSubtitle, 11)
bankSubtitle:SetPoint("TOPLEFT", bankTitle, "BOTTOMLEFT", 0, -2)
bankSubtitle:SetJustifyH("LEFT")
bankSubtitle:SetTextColor(unpack(TEXTO_SUAVE))
bankSubtitle:SetText("Bóveda personal y bolsas")

local closeBank = CrearBotonCapri(bankFlap, "X", 28, 28, true)
closeBank:SetPoint("TOPRIGHT", bankFlap, "TOPRIGHT", -12, -14)
closeBank:SetScript("OnClick", function() bankFrame:Hide() end)

local gearBank = CrearBotonCapri(bankFlap, "Ajustes", 58, 28, false)
gearBank:SetPoint("RIGHT", closeBank, "LEFT", -6, 0)
gearBank:SetScript("OnClick", function()
    if RaiseBankWindow then RaiseBankWindow() end
    local cfg = _G.CapriBankConfigFrame
    if cfg then
        if cfg:IsVisible() then cfg:Hide() else cfg:Show() end
    end
end)

local btnToggleBankSideBags = CrearBotonCapri(bankFlap, "Bolsas", 58, 28, false)
btnToggleBankSideBags:SetPoint("RIGHT", gearBank, "LEFT", -6, 0)

bankSubtitle:SetPoint("RIGHT", btnToggleBankSideBags, "LEFT", -8, 0)

local function ActualizarBotonBolsasBanco()
    if not btnToggleBankSideBags or not btnToggleBankSideBags._capriBordeBoton then return end
    if showBankSideBags then
        ColorearBorde(btnToggleBankSideBags._capriBordeBoton, 0.95, 0.78, 0.42, 1)
        if btnToggleBankSideBags.text then btnToggleBankSideBags.text:SetTextColor(1, 0.92, 0.55) end
    else
        ColorearBorde(btnToggleBankSideBags._capriBordeBoton, 0.48, 0.38, 0.20, 0.9)
        if btnToggleBankSideBags.text then btnToggleBankSideBags.text:SetTextColor(1, 0.94, 0.70) end
    end
end

local bankToolBar = CrearPanelOscuro(bankFrame)
bankToolBar:SetHeight(38)

bankSearchBox, bankSearchEB = CrearBuscador(bankToolBar, "Buscar en banco...", function(txt)
    bankSearchText = NormalizarTexto(txt)
    if not bankFrame:IsVisible() then return end
    AplicarFiltroBusquedaLista(bankBagsList, bankSearchText, true, true)
end, function()
    if RaiseBankWindow then RaiseBankWindow() end
end)
bankSearchBox:SetPoint("LEFT", bankToolBar, "LEFT", 8, 0)

local btnSortBank = CrearBotonCapri(bankToolBar, "Organizar", 88, 26, true)
btnSortBank:SetPoint("RIGHT", bankToolBar, "RIGHT", -8, 0)

local btnDepositBank = CrearBotonCapri(bankToolBar, "Apilar", 66, 26, false)
btnDepositBank:SetPoint("RIGHT", btnSortBank, "LEFT", -6, 0)
btnDepositBank:SetScript("OnEnter", function(self)
    GameTooltip:SetOwner(self, "ANCHOR_TOP")
    GameTooltip:SetText("Apilar objetos al banco", 1, 0.86, 0.42)
    GameTooltip:AddLine("Transfiere desde tus bolsas los objetos que ya existen en el banco.", 1, 1, 1, true)
    GameTooltip:Show()
end)
btnDepositBank:SetScript("OnLeave", function() GameTooltip:Hide() end)

bankSearchBox:SetPoint("RIGHT", btnDepositBank, "LEFT", -6, 0)

local bankSlotPanel = CrearPanelOscuro(bankFrame, "UnifiedBankSlotPanel")
bankSlotPanel:SetHeight(68)

local pocketLabel = bankSlotPanel:CreateFontString("UnifiedBankPocketLabel", "OVERLAY")
C.SetOutlineFont(pocketLabel, 11)
pocketLabel:SetPoint("TOPLEFT", bankSlotPanel, "TOPLEFT", 12, -8)
pocketLabel:SetText("Bolsas del banco:")
pocketLabel:SetTextColor(unpack(ORO))

local bankCostMoney = CreateFrame("Frame", "UnifiedBankCostMoney", bankSlotPanel, "SmallMoneyFrameTemplate")
bankCostMoney:Hide()

local bankGridPanel = CrearPanelOscuro(bankFrame)

local bankFooterPanel = CrearPanelOscuro(bankFrame)
bankFooterPanel:SetHeight(34)

local bankStatusText = bankFooterPanel:CreateFontString(nil, "OVERLAY")
C.SetOutlineFont(bankStatusText, 12)
bankStatusText:SetPoint("LEFT", bankFooterPanel, "LEFT", 12, 0)
bankStatusText:SetTextColor(unpack(TEXTO_SUAVE))
bankStatusText:SetText("Listo")

btnDepositBank:SetScript("OnClick", function()
    if RaiseBankWindow then RaiseBankWindow() end
    IniciarDepositoRapido(function(msg)
        bankStatusText:SetText(msg)
        bankStatusText:SetTextColor(unpack(ORO_CLARO))
    end, function()
        updatePending = true
        updateTimer = 0
        if SyncBankOnUpdate then SyncBankOnUpdate() end
    end)
end)

btnSortBank:SetScript("OnClick", function()
    if RaiseBankWindow then RaiseBankWindow() end
    if depositState.activo then
        DetenerDepositoRapido(nil)
    end
    bankSorter.Iniciar("bank", bankAllBagsList, function(msg)
        bankStatusText:SetText(msg)
        bankStatusText:SetTextColor(unpack(ORO_CLARO))
    end, function()
        updatePending = true
        updateTimer = 0
        if SyncBankOnUpdate then SyncBankOnUpdate() end
    end)
end)

local function LayoutBankSkin()
    local w = bankFrame:GetWidth()
    local h = bankFrame:GetHeight()
    if not w or not h or w < 60 or h < 60 then return end

    ColocarBorde9(bankBorde, w, h, 32)
    bankFlap:ClearAllPoints()
    bankFlap:SetPoint("TOPLEFT", bankFrame, "TOPLEFT", 2, -2)
    bankFlap:SetPoint("TOPRIGHT", bankFrame, "TOPRIGHT", -2, -2)
    bankFlap:SetHeight(BANK_TOP_H)
    ColocarBorde9(bankFlapBorde, w - 4, BANK_TOP_H, 16)

    local rPos = { { 10, 10 }, { w - 21, 10 }, { 10, h - 21 }, { w - 21, h - 21 } }
    for i, pos in ipairs(rPos) do
        bankRivets[i]:ClearAllPoints()
        bankRivets[i]:SetPoint("TOPLEFT", bankFrame, "TOPLEFT", pos[1], -pos[2])
    end

    bankToolBar:ClearAllPoints()
    bankToolBar:SetPoint("TOPLEFT", bankFrame, "TOPLEFT", BANK_PAD, -(BANK_TOP_H + 8))
    bankToolBar:SetPoint("TOPRIGHT", bankFrame, "TOPRIGHT", -BANK_PAD, -(BANK_TOP_H + 8))

    bankFooterPanel:ClearAllPoints()
    bankFooterPanel:SetPoint("BOTTOMLEFT", bankFrame, "BOTTOMLEFT", BANK_PAD, BANK_PAD)
    bankFooterPanel:SetPoint("BOTTOMRIGHT", bankFrame, "BOTTOMRIGHT", -BANK_PAD, BANK_PAD)
end

OrganizeBankItems = function()
    if not bankFrame:IsVisible() then return end
    if _G.CapriUIState and _G.CapriUIState.dragging and _G.CapriUIState.dragOwner == "bank" then
        updatePending = true
        return
    end

    if bankSearchBox and bankSearchBox.ObtenerQuery then
        bankSearchText = bankSearchBox.ObtenerQuery()
    end

    ActualizarBotonBolsasBanco()

    local purchaseInfo = _G["BankFramePurchaseInfo"]
    if purchaseInfo then
        if not purchaseInfo.capriHideHooked and purchaseInfo.HookScript then
            purchaseInfo.capriHideHooked = true
            purchaseInfo:HookScript("OnShow", function(self)
                if bankFrame and bankFrame:IsVisible() then
                    self:Hide()
                end
            end)
        end
        purchaseInfo:Hide()
    end

    if BankFrame then
        if not BankFrame:IsShown() then
            BankFrame:Show()
        end
        BankFrame:ClearAllPoints()
        BankFrame:SetPoint("TOPLEFT", UIParent, "TOPLEFT", -9999, 9999)
        BankFrame:SetScale(bankScale)
        StripFrameTextures("BankFrame")
    end

    local buttonSize = 41
    local gridPad = 10
    local minBankW = 460
    local gridInnerTargetW = math.max(minBankW - BANK_PAD * 2 - gridPad * 2, bankCols * buttonSize - 4)
    local bankGridW = gridInnerTargetW + gridPad * 2
    local totalBankW = BANK_PAD + bankGridW + BANK_PAD

    local nextY = -(BANK_TOP_H + 8 + 38 + 8)

    for _, bag in ipairs(bankBagsList) do
        local reg = CapriHighlightRegistry[bag]
        if reg then
            wipe(reg)
        else
            CapriHighlightRegistry[bag] = {}
        end
    end

    local numPurchasedSlots, full = GetNumBankSlots()
    local bagSlotLvl = bankSlotPanel:GetFrameLevel() + 2

    for i = 1, 7 do
        local bagID = 4 + i
        local bagSlotItem = _G["BankFrameBag" .. i] or _G["BankFrameItem" .. (28 + i)]

        if bagSlotItem then
            bagSlotItem.capriBagID = bagID
            if bagSlotItem:GetParent() ~= bankSlotPanel then
                bagSlotItem:SetParent(bankSlotPanel)
            end
            bagSlotItem:ClearAllPoints()

            if showBankSideBags then
                bagSlotItem:SetPoint("BOTTOMLEFT", bankSlotPanel, "BOTTOMLEFT", 12 + (i - 1) * 40, 8)
                bagSlotItem:SetSize(36, 36)
                bagSlotItem:SetScale(1)
                if bagSlotItem:GetFrameStrata() ~= currentBagStrata then
                    bagSlotItem:SetFrameStrata(currentBagStrata)
                end
                if bagSlotItem:GetFrameLevel() ~= bagSlotLvl then
                    bagSlotItem:SetFrameLevel(bagSlotLvl)
                end
                bagSlotItem:EnableMouse(true)
                bagSlotItem:Show()
                EnhanceSlot(bagSlotItem, bagID)

                if bagSlotItem.icon and numPurchasedSlots then
                    if i <= numPurchasedSlots then
                        bagSlotItem.icon:SetVertexColor(1, 1, 1)
                    else
                        bagSlotItem.icon:SetVertexColor(0.55, 0.25, 0.25)
                    end
                end

                if not bagSlotItem.capriHoverHooked then
                    local oldEnter = bagSlotItem:GetScript("OnEnter")
                    local oldLeave = bagSlotItem:GetScript("OnLeave")

                    bagSlotItem:SetScript("OnEnter", function(self)
                        if oldEnter then oldEnter(self) end
                        if self.capriBagID and CapriHighlightRegistry[self.capriBagID] then
                            for _, slotBtn in ipairs(CapriHighlightRegistry[self.capriBagID]) do
                                if slotBtn.LockHighlight and slotBtn:IsVisible() then slotBtn:LockHighlight() end
                            end
                        end
                    end)

                    bagSlotItem:SetScript("OnLeave", function(self)
                        if oldLeave then oldLeave(self) end
                        if self.capriBagID and CapriHighlightRegistry[self.capriBagID] then
                            for _, slotBtn in ipairs(CapriHighlightRegistry[self.capriBagID]) do
                                if slotBtn.UnlockHighlight then slotBtn:UnlockHighlight() end
                            end
                        end
                    end)
                    bagSlotItem.capriHoverHooked = true
                end
            else
                bagSlotItem:Hide()
            end
        end
    end

    local purchaseBtn = _G["BankFramePurchaseButton"]
    local costText = _G["UnifiedBankCostText"]
    if not costText then
        costText = bankSlotPanel:CreateFontString("UnifiedBankCostText", "OVERLAY")
        C.SetOutlineFont(costText, 11)
    elseif costText:GetParent() ~= bankSlotPanel then
        costText:SetParent(bankSlotPanel)
    end

    if purchaseBtn and purchaseBtn:GetParent() ~= bankSlotPanel then
        purchaseBtn:SetParent(bankSlotPanel)
    end

    if showBankSideBags then
        bankSlotPanel:Show()
        bankSlotPanel:ClearAllPoints()
        bankSlotPanel:SetPoint("TOPLEFT", bankFrame, "TOPLEFT", BANK_PAD, nextY)
        bankSlotPanel:SetWidth(bankGridW)

        if purchaseBtn then
            if not purchaseBtn._capriStyled then
                purchaseBtn._capriStyled = true
                purchaseBtn:SetSize(118, 26)
                purchaseBtn:SetFrameLevel(bankSlotPanel:GetFrameLevel() + 2)
                purchaseBtn:EnableMouse(true)
                StyleLeatherButton(purchaseBtn)
                if purchaseBtn.text then C.SetOutlineFont(purchaseBtn.text, 11) end
            end
            purchaseBtn:ClearAllPoints()
            purchaseBtn:SetPoint("TOPRIGHT", bankSlotPanel, "TOPRIGHT", -10, -6)
            if purchaseBtn:GetFrameStrata() ~= currentBagStrata then
                purchaseBtn:SetFrameStrata(currentBagStrata)
            end

            if not purchaseBtn.capriPopupHooked then
                purchaseBtn.capriPopupHooked = true
                purchaseBtn:HookScript("OnClick", function()
                    local popup = _G["StaticPopup1"]
                    if popup and popup:IsVisible() then
                        popup:SetFrameStrata("FULLSCREEN_DIALOG")
                        popup:SetFrameLevel(160)
                    end
                end)
            end

            if full then
                purchaseBtn:Hide()
                if bankCostMoney then bankCostMoney:Hide() end
                costText:SetText("Todas las ranuras compradas")
                costText:SetTextColor(unpack(VERDE))
                costText:ClearAllPoints()
                costText:SetPoint("TOPRIGHT", bankSlotPanel, "TOPRIGHT", -12, -8)
                costText:Show()
            else
                purchaseBtn:Show()
                costText:Hide()
                local cost = GetBankSlotCost(numPurchasedSlots)
                if bankCostMoney then
                    if bankCostMoney:GetParent() ~= bankSlotPanel then
                        bankCostMoney:SetParent(bankSlotPanel)
                    end
                    bankCostMoney:ClearAllPoints()
                    bankCostMoney:SetPoint("BOTTOMRIGHT", bankSlotPanel, "BOTTOMRIGHT", -6, 12)
                    MoneyFrame_Update("UnifiedBankCostMoney", cost)
                    bankCostMoney:Show()
                end
            end
        end

        nextY = nextY - 68 - 8
    else
        if purchaseBtn then purchaseBtn:Hide() end
        if costText then costText:Hide() end
        if bankCostMoney then bankCostMoney:Hide() end
        bankSlotPanel:Hide()
    end

    bankGridPanel:ClearAllPoints()
    bankGridPanel:SetPoint("TOPLEFT", bankFrame, "TOPLEFT", BANK_PAD, nextY)
    bankGridPanel:SetWidth(bankGridW)

    local innerOffsetX = math.floor((bankGridW - (bankCols * buttonSize - 4)) / 2)
    local curGridY = -gridPad
    local globalBankSlotIndex = 0
    local totalBankSlots = 0
    local usedBankSlots = 0
    local slotTargetLevel = bankGridPanel:GetFrameLevel() + 3

    local labelBank = _G["UnifiedBankLabelMain"]
    if not labelBank then
        labelBank = bankGridPanel:CreateFontString("UnifiedBankLabelMain", "OVERLAY")
        C.SetOutlineFont(labelBank, 11)
    end
    local iconBank = _G["UnifiedBankIconMain"] or bankGridPanel:CreateTexture("UnifiedBankIconMain", "OVERLAY")
    local sepBank = _G["UnifiedBankSepMain"] or bankGridPanel:CreateTexture("UnifiedBankSepMain", "ARTWORK")

    if showBankTitles then
        globalBankSlotIndex = 0
        iconBank:SetWidth(15)
        iconBank:SetHeight(15)
        iconBank:SetTexCoord(0.08, 0.92, 0.08, 0.92)
        iconBank:SetTexture("Interface\\Icons\\Inv_box_02")
        iconBank:ClearAllPoints()
        iconBank:SetPoint("TOPLEFT", bankGridPanel, "TOPLEFT", innerOffsetX, curGridY)
        iconBank:Show()

        labelBank:ClearAllPoints()
        labelBank:SetPoint("LEFT", iconBank, "RIGHT", 6, 0)
        labelBank:SetTextColor(unpack(ORO))
        labelBank:SetText("Banco principal")
        labelBank:Show()

        sepBank:SetTexture("Interface\\Buttons\\WHITE8X8")
        sepBank:SetVertexColor(0.55, 0.42, 0.20, 0.35)
        sepBank:SetHeight(1)
        sepBank:ClearAllPoints()
        sepBank:SetPoint("LEFT", labelBank, "RIGHT", 8, 0)
        sepBank:SetPoint("RIGHT", bankGridPanel, "RIGHT", -innerOffsetX, 0)
        sepBank:Show()

        curGridY = curGridY - 20
    else
        labelBank:Hide()
        iconBank:Hide()
        sepBank:Hide()
    end

    for slot = 1, 28 do
        local itemButton = _G["BankFrameItem" .. slot]
        if itemButton then
            itemButton:ClearAllPoints()
            local row = math.floor(globalBankSlotIndex / bankCols)
            local col = globalBankSlotIndex % bankCols
            itemButton:SetPoint("TOPLEFT", bankGridPanel, "TOPLEFT",
                innerOffsetX + (col * buttonSize), curGridY - (row * buttonSize))
            if itemButton:GetFrameStrata() ~= currentBagStrata then
                itemButton:SetFrameStrata(currentBagStrata)
            end
            if itemButton:GetFrameLevel() ~= slotTargetLevel then
                itemButton:SetFrameLevel(slotTargetLevel)
            end
            itemButton:EnableMouse(true)
            itemButton:Show()
            EnhanceSlot(itemButton, BANK_MAIN_ID)
            AplicarFiltroBusquedaSlot(itemButton, BANK_MAIN_ID, slot, bankSearchText, true)

            totalBankSlots = totalBankSlots + 1
            if GetContainerItemInfo(BANK_MAIN_ID, slot) then usedBankSlots = usedBankSlots + 1 end
            globalBankSlotIndex = globalBankSlotIndex + 1
        end
    end

    if showBankTitles then
        local numRowsMain = math.ceil(28 / bankCols)
        curGridY = curGridY - (numRowsMain * buttonSize) - 8
    end

    for _, bag in ipairs(bankBagsList) do
        local slots = GetContainerNumSlots(bag)
        local bagContainer = nil

        for i = 1, 15 do
            local f = _G["ContainerFrame" .. i]
            if f and f:IsVisible() and f:GetID() == bag then
                bagContainer = f
                break
            end
        end

        local label = _G["UnifiedBankBagLabel" .. bag]
        if not label then
            label = bankGridPanel:CreateFontString("UnifiedBankBagLabel" .. bag, "OVERLAY")
            C.SetOutlineFont(label, 11)
        end
        local icon = _G["UnifiedBankBagIcon" .. bag] or bankGridPanel:CreateTexture("UnifiedBankBagIcon" .. bag, "OVERLAY")
        local sep = _G["UnifiedBankBagSep" .. bag] or bankGridPanel:CreateTexture("UnifiedBankBagSep" .. bag, "ARTWORK")

        if slots and slots > 0 and bagContainer then
            bagContainer:ClearAllPoints()
            bagContainer:SetPoint("TOPLEFT", UIParent, "TOPLEFT", -9999, 9999)
            bagContainer:SetScale(bankScale)
            StripFrameTextures(bagContainer:GetName())

            if showBankTitles then
                globalBankSlotIndex = 0
                icon:SetWidth(15)
                icon:SetHeight(15)
                icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
                icon:SetTexture(GetBagIcon(bag))
                icon:ClearAllPoints()
                icon:SetPoint("TOPLEFT", bankGridPanel, "TOPLEFT", innerOffsetX, curGridY)
                icon:Show()

                label:ClearAllPoints()
                label:SetPoint("LEFT", icon, "RIGHT", 6, 0)
                label:SetTextColor(unpack(ORO))
                label:SetText("Bolsa de banco " .. (bag - 4))
                label:Show()

                sep:SetTexture("Interface\\Buttons\\WHITE8X8")
                sep:SetVertexColor(0.55, 0.42, 0.20, 0.35)
                sep:SetHeight(1)
                sep:ClearAllPoints()
                sep:SetPoint("LEFT", label, "RIGHT", 8, 0)
                sep:SetPoint("RIGHT", bankGridPanel, "RIGHT", -innerOffsetX, 0)
                sep:Show()

                curGridY = curGridY - 20
            else
                label:Hide()
                icon:Hide()
                sep:Hide()
            end

            for slot = 1, slots do
                local itemButton = GetSlotButton(bagContainer, slot, slots)
                if itemButton then
                    tinsert(CapriHighlightRegistry[bag], itemButton)
                    itemButton:ClearAllPoints()

                    local row = math.floor(globalBankSlotIndex / bankCols)
                    local col = globalBankSlotIndex % bankCols

                    itemButton:SetPoint("TOPLEFT", bankGridPanel, "TOPLEFT",
                        innerOffsetX + (col * buttonSize), curGridY - (row * buttonSize))
                    if itemButton:GetFrameStrata() ~= currentBagStrata then
                        itemButton:SetFrameStrata(currentBagStrata)
                    end
                    if itemButton:GetFrameLevel() ~= slotTargetLevel then
                        itemButton:SetFrameLevel(slotTargetLevel)
                    end
                    itemButton:EnableMouse(true)
                    itemButton:Show()
                    EnhanceSlot(itemButton, bag)
                    AplicarFiltroBusquedaSlot(itemButton, bag, slot, bankSearchText, true)

                    totalBankSlots = totalBankSlots + 1
                    if GetContainerItemInfo(bag, slot) then usedBankSlots = usedBankSlots + 1 end
                    globalBankSlotIndex = globalBankSlotIndex + 1
                end
            end

            if showBankTitles then
                local numRows = math.ceil(slots / bankCols)
                curGridY = curGridY - (numRows * buttonSize) - 8
            end
        else
            label:Hide()
            icon:Hide()
            sep:Hide()
        end
    end

    local bankGridPanelH
    if showBankTitles then
        bankGridPanelH = math.max(120, math.abs(curGridY) + 4)
    else
        local totalRows = math.max(1, math.ceil(globalBankSlotIndex / bankCols))
        bankGridPanelH = (totalRows * buttonSize - 4) + (gridPad * 2)
    end
    bankGridPanel:SetHeight(bankGridPanelH)

    local freeBankSlots = math.max(0, totalBankSlots - usedBankSlots)
    bankSubtitle:SetText(string.format("%d/%d ocupados · %d libres", usedBankSlots, totalBankSlots, freeBankSlots))
    if not bankSorter.TieneMensajeActivo() and not depositState.activo and (depositState.statusHold or 0) <= 0 then
        bankStatusText:SetTextColor(unpack(TEXTO_SUAVE))
        bankStatusText:SetText(string.format("Banco: %d libres de %d", freeBankSlots, totalBankSlots))
    end

    local totalBankH = math.abs(nextY) + bankGridPanelH + 8 + 34 + BANK_PAD
    bankFrame:SetWidth(totalBankW)
    bankFrame:SetHeight(totalBankH)
    bankFrame:SetScale(bankScale)
    LayoutBankSkin()
end

btnToggleBankSideBags:SetScript("OnClick", function()
    if RaiseBankWindow then RaiseBankWindow() end
    showBankSideBags = not showBankSideBags
    if CaprimedinaUIDB then CaprimedinaUIDB.showBankSideBags = showBankSideBags end
    OrganizeBankItems()
end)
btnToggleBankSideBags:SetScript("OnEnter", function(self)
    GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
    GameTooltip:SetText("Bolsas del banco", 1, 0.86, 0.42)
    GameTooltip:AddLine("Muestra u oculta las ranuras de bolsas del banco.", 1, 1, 1)
    GameTooltip:Show()
end)
btnToggleBankSideBags:SetScript("OnLeave", function() GameTooltip:Hide() end)

if BankFrame and BankFrame.SetPoint then
    local oldBankSetPoint = BankFrame.SetPoint
    BankFrame.SetPoint = function(self, point, relativeTo, relativePoint, xOffset, yOffset)
        if bankFrame and bankFrame:IsVisible() then
            oldBankSetPoint(self, "TOPLEFT", UIParent, "TOPLEFT", -9999, 9999)
        else
            oldBankSetPoint(self, point, relativeTo, relativePoint, xOffset, yOffset)
        end
    end
end

local btnTitlesBank, btnLockBank

local CapriBankConfigFrame = CreateFrame("Frame", "CapriBankConfigFrame", UIParent)
tinsert(UISpecialFrames, "CapriBankConfigFrame")
CapriBankConfigFrame:SetFrameStrata("FULLSCREEN_DIALOG")
CapriBankConfigFrame:SetWidth(360)
CapriBankConfigFrame:SetHeight(232)
CapriBankConfigFrame:SetScale(1.25)
CapriBankConfigFrame:SetPoint("CENTER", 0, -160)
CapriBankConfigFrame:SetMovable(true)
CapriBankConfigFrame:SetClampedToScreen(true)
CapriBankConfigFrame:EnableMouse(true)
CapriBankConfigFrame:RegisterForDrag("LeftButton")
CapriBankConfigFrame:SetScript("OnDragStart", function(self) self:StartMoving() end)
CapriBankConfigFrame:SetScript("OnDragStop", function(self) self:StopMovingOrSizing() end)
CapriBankConfigFrame:Hide()

local cfgBankTitle = CapriBankConfigFrame:CreateFontString(nil, "OVERLAY")
C.SetOutlineFont(cfgBankTitle, 17)
cfgBankTitle:SetText("Ajustes del Banco")

local cfgBankClose = CrearBotonCapri(CapriBankConfigFrame, "X", 28, 26, true)
cfgBankClose:SetScript("OnClick", function() CapriBankConfigFrame:Hide() end)

CreateCfgRow(CapriBankConfigFrame, -72, "Tamaño:", "-", "+",
    function()
        bankScale = math.max(bankScale - 0.1, 0.6)
        if CaprimedinaUIDB then CaprimedinaUIDB.bankScale = bankScale end
        OrganizeBankItems()
    end,
    function()
        bankScale = math.min(bankScale + 0.1, 1.8)
        if CaprimedinaUIDB then CaprimedinaUIDB.bankScale = bankScale end
        OrganizeBankItems()
    end
)

CreateCfgRow(CapriBankConfigFrame, -108, "Columnas:", "<", ">",
    function()
        bankCols = math.max(bankCols - 1, 6)
        if CaprimedinaUIDB then CaprimedinaUIDB.bankCols = bankCols end
        OrganizeBankItems()
    end,
    function()
        bankCols = math.min(bankCols + 1, 20)
        if CaprimedinaUIDB then CaprimedinaUIDB.bankCols = bankCols end
        OrganizeBankItems()
    end
)

btnTitlesBank = CreateToggleRow(CapriBankConfigFrame, -144, "Separar bolsas:", function(self)
    showBankTitles = not showBankTitles
    if CaprimedinaUIDB then CaprimedinaUIDB.showBankTitles = showBankTitles end
    if showBankTitles then self:SetText("|cff6ee06eSeparadas|r") else self:SetText("|cffb0a088Unificadas|r") end
    OrganizeBankItems()
end)

btnLockBank = CreateToggleRow(CapriBankConfigFrame, -180, "Posición:", function(self)
    isBankLocked = not isBankLocked
    if CaprimedinaUIDB then CaprimedinaUIDB.isBankLocked = isBankLocked end
    if isBankLocked then self:SetText("|cffff6a5aBloqueada|r") else self:SetText("|cff6ee06eLibre|r") end
end)
EstilizarConfigFrame(CapriBankConfigFrame, cfgBankTitle, cfgBankClose)

local bankMembers = {}
local bankMemberPool = {}
local function AddBankMember(idx, f, off)
    if not f then return idx end
    idx = idx + 1
    local entry = bankMemberPool[idx]
    if not entry then
        entry = { f, off }
        bankMemberPool[idx] = entry
    else
        entry[1] = f
        entry[2] = off
    end
    bankMembers[idx] = entry
    return idx
end

RaiseBankWindow = function()
    local idx = 0
    idx = AddBankMember(idx, bankFrame, 0)
    idx = AddBankMember(idx, bankFlap, 2)
    idx = AddBankMember(idx, bankToolBar, 2)
    idx = AddBankMember(idx, bankSlotPanel, 2)
    idx = AddBankMember(idx, bankGridPanel, 1)
    idx = AddBankMember(idx, bankFooterPanel, 2)
    idx = AddBankMember(idx, btnToggleBankSideBags, 4)
    idx = AddBankMember(idx, closeBank, 4)
    idx = AddBankMember(idx, gearBank, 4)
    idx = AddBankMember(idx, btnDepositBank, 4)
    idx = AddBankMember(idx, btnSortBank, 4)
    idx = AddBankMember(idx, bankCostMoney, 4)
    idx = AddBankMember(idx, _G["BankFramePurchaseButton"], 5)

    for i = 1, 7 do
        idx = AddBankMember(idx, _G["BankFrameBag" .. i], 4)
    end

    for i = 1, 28 do
        idx = AddBankMember(idx, _G["BankFrameItem" .. i], 4)
    end

    for _, bag in ipairs(bankBagsList) do
        local list = CapriHighlightRegistry[bag]
        if list then
            for _, b in ipairs(list) do
                idx = AddBankMember(idx, b, 4)
            end
        end
    end

    for k = idx + 1, #bankMembers do
        bankMembers[k] = nil
    end

    RaiseFamily(bankMembers)
    if C and type(C.AlFrente) == "function" then
        pcall(C.AlFrente, bankFrame)
    elseif _G.CapriSetBagStrata then
        pcall(_G.CapriSetBagStrata, "DIALOG")
    end
end
bankFrame:SetScript("OnMouseDown", function() RaiseBankWindow() end)

function C.BankSetStrata(strata)
    if currentBagStrata == strata and bankFrame and bankFrame:GetFrameStrata() == strata then
        return
    end
    currentBagStrata = strata
    if bankFrame then bankFrame:SetFrameStrata(strata) end
    if bankCostMoney then bankCostMoney:SetFrameStrata(strata) end
    if bankSlotPanel then bankSlotPanel:SetFrameStrata(strata) end
    if bankFlap then bankFlap:SetFrameStrata(strata) end
    if bankToolBar then bankToolBar:SetFrameStrata(strata) end
    if bankGridPanel then bankGridPanel:SetFrameStrata(strata) end
    if bankFooterPanel then bankFooterPanel:SetFrameStrata(strata) end

    for i = 1, 7 do
        local b = _G["BankFrameBag" .. i]
        if b then b:SetFrameStrata(strata) end
    end

    for i = 1, 28 do
        local b = _G["BankFrameItem" .. i]
        if b then b:SetFrameStrata(strata) end
    end

    for _, bag in ipairs(bankBagsList) do
        local list = CapriHighlightRegistry[bag]
        if list then
            for _, b in ipairs(list) do
                if b then b:SetFrameStrata(strata) end
            end
        end
    end
end

_G.CapriRaiseBankWindow = RaiseBankWindow

local eventHandler = CreateFrame("Frame")
eventHandler:RegisterEvent("VARIABLES_LOADED")
eventHandler:RegisterEvent("BANKFRAME_OPENED")
eventHandler:RegisterEvent("BANKFRAME_CLOSED")
eventHandler:RegisterEvent("BAG_UPDATE")
eventHandler:RegisterEvent("PLAYER_MONEY")
eventHandler:RegisterEvent("PLAYERBANKSLOTS_CHANGED")
eventHandler:RegisterEvent("PLAYERBANKBAGSLOTS_CHANGED")

eventHandler:SetScript("OnEvent", function(self, event)
    if event == "VARIABLES_LOADED" then
        if type(CaprimedinaUIDB) ~= "table" then CaprimedinaUIDB = {} end
        if not BankEnabled() then return end

        if CaprimedinaUIDB.bankScale then bankScale = CaprimedinaUIDB.bankScale end
        if CaprimedinaUIDB.bankCols then bankCols = CaprimedinaUIDB.bankCols end
        if CaprimedinaUIDB.showBankTitles ~= nil then showBankTitles = CaprimedinaUIDB.showBankTitles end
        if CaprimedinaUIDB.isBankLocked ~= nil then isBankLocked = CaprimedinaUIDB.isBankLocked end
        if CaprimedinaUIDB.showBankSideBags ~= nil then showBankSideBags = CaprimedinaUIDB.showBankSideBags end
        ActualizarBotonBolsasBanco()

        local pos = CaprimedinaUIDB.bankPos
        if pos and pos.p and pos.rp and pos.x and pos.y then
            bankFrame:ClearAllPoints()
            bankFrame:SetPoint(pos.p, UIParent, pos.rp, pos.x, pos.y)
        end

        if showBankTitles then btnTitlesBank:SetText("|cff6ee06eSeparadas|r") else btnTitlesBank:SetText("|cffb0a088Unificadas|r") end
        if isBankLocked then btnLockBank:SetText("|cffff6a5aBloqueada|r") else btnLockBank:SetText("|cff6ee06eLibre|r") end
        return
    end

    if not BankEnabled() then return end

    if event == "BANKFRAME_OPENED" then
        if type(OpenAllBags) == "function" then
            pcall(OpenAllBags)
        end
        bankFrame:Show()
        ForceOpenBags(bankBagsList)
        OrganizeBankItems()
        if RaiseBankWindow then RaiseBankWindow() end
        updatePending = true
        updateTimer = 0
        SyncBankOnUpdate()

    elseif event == "BANKFRAME_CLOSED" then
        bankFrame:Hide()
        if type(CloseAllBags) == "function" then
            pcall(CloseAllBags)
        end
        for i = 5, 11 do
            if CloseBag then pcall(CloseBag, i) end
        end

    elseif event == "BAG_UPDATE" or event == "PLAYERBANKSLOTS_CHANGED" or event == "PLAYERBANKBAGSLOTS_CHANGED" then
        if bankSorter.EstaActivo() then
            bankSorter.NotificarUpdate()
            return
        end
        if depositState.activo then
            depositState.waitConfirm = false
            depositState.waitTimer = 0
            return
        end
        if bankFrame:IsVisible() then
            updatePending = true
            updateTimer = 0
            SyncBankOnUpdate()
        end

    elseif event == "PLAYER_MONEY" then
        if bankFrame:IsVisible() then OrganizeBankItems() end
    end
end)

local function BankOnUpdate(self, elapsed)
    local dt = elapsed or 0

    local st = _G.CapriUIState
    if st and st.dragging and not IsMouseButtonDown("LeftButton") then
        if st.dragOwner == "bank" then
            DetenerArrastreBanco()
        end
    end

    if not BankEnabled() then
        updatePending = false
        depositState.statusHold = 0
        SyncBankOnUpdate()
        return
    end

    if depositState.statusHold > 0 then
        depositState.statusHold = depositState.statusHold - dt
        if depositState.statusHold <= 0 then
            depositState.statusHold = 0
            if bankFrame:IsVisible() then
                OrganizeBankItems()
            end
        end
    end

    if depositState.activo then
        if depositState.waitConfirm then
            depositState.waitTimer = depositState.waitTimer + dt
            if depositState.waitTimer < 0.35 then
                return
            end
            depositState.waitConfirm = false
            depositState.waitTimer = 0
        end
        depositState.timer = depositState.timer + dt
        if depositState.timer >= 0.04 then
            depositState.timer = 0
            depositState.pasos = depositState.pasos + 1
            if depositState.pasos > 400 then
                DetenerDepositoRapido("Depósito finalizado")
            else
                EjecutarPasoDeposito()
            end
        end
        return
    end

    if updatePending then
        updateTimer = updateTimer + dt
        if updateTimer >= 0.05 then
            if bankFrame:IsVisible() then
                ForceOpenBags(bankBagsList)
                OrganizeBankItems()
            end
            updatePending = false
            updateTimer = 0
        end
    end

    SyncBankOnUpdate()
end

SyncBankOnUpdate = function()
    local st = _G.CapriUIState
    local isDraggingBank = st and st.dragging and st.dragOwner == "bank"
    if depositState.activo or (depositState.statusHold or 0) > 0 or updatePending or isDraggingBank then
        if eventHandler:GetScript("OnUpdate") ~= BankOnUpdate then
            eventHandler:SetScript("OnUpdate", BankOnUpdate)
        end
    else
        if eventHandler:GetScript("OnUpdate") ~= nil then
            eventHandler:SetScript("OnUpdate", nil)
        end
    end
end
