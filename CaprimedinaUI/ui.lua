local addonName, C = ...
C = C or _G.CapriUI or {}
_G.CapriUI = C

local _G = _G or getfenv(0)

CaprimedinaUIDB = CaprimedinaUIDB or {}

local function CapriUIEnabled()
    return type(CaprimedinaUIDB) == "table" and CaprimedinaUIDB.enableBars ~= false
end

local function CallCapriEdit()
    if SlashCmdList and type(SlashCmdList.CAPRIEDIT) == "function" then
        SlashCmdList.CAPRIEDIT()
    end
end

local function CreateStaticAnchor(name, width, height, point, relativePoint, x, y)
    local f = CreateFrame("Frame", name, UIParent)
    f:SetWidth(width)
    f:SetHeight(height)
    f:SetPoint(point, UIParent, relativePoint, x, y)
    f:SetFrameStrata("BACKGROUND")
    return f
end

local CapriDragLeft  = CreateStaticAnchor("CapriDragLeft", 90, 50, "CENTER", "CENTER", 0, 140)
local CapriDragBL    = CreateStaticAnchor("CapriDragBL", 90, 50, "CENTER", "CENTER", 0, 70)
local CapriDragMain  = CreateStaticAnchor("CapriDragMain", 90, 50, "CENTER", "CENTER", 0, 0)
local CapriDragBR    = CreateStaticAnchor("CapriDragBR", 90, 50, "CENTER", "CENTER", 0, -70)
local CapriDragRight = CreateStaticAnchor("CapriDragRight", 90, 50, "CENTER", "CENTER", 0, -140)

local CapriTooltipAnchor = CreateStaticAnchor("CapriTooltipAnchor", 150, 30, "BOTTOMRIGHT", "BOTTOMRIGHT", -20, 20)
local CapriPlayerAnchor  = CreateStaticAnchor("CapriPlayerAnchor", 232, 100, "TOPLEFT", "TOPLEFT", 20, -20)
local CapriTargetAnchor  = CreateStaticAnchor("CapriTargetAnchor", 232, 100, "TOPLEFT", "TOPLEFT", 270, -20)
local CapriMinimapAnchor = CreateStaticAnchor("CapriMinimapAnchor", 150, 150, "TOPRIGHT", "TOPRIGHT", -15, -15)

BINDING_HEADER_CAPRICONTROLLER = "Caprimedina Tutoriales UI"

if type(GameTooltip_SetDefaultAnchor) == "function" then
    local orig_GameTooltip_SetDefaultAnchor = GameTooltip_SetDefaultAnchor

    function GameTooltip_SetDefaultAnchor(tooltip, parent)
        orig_GameTooltip_SetDefaultAnchor(tooltip, parent)

        if tooltip and CapriUIEnabled() and CapriTooltipAnchor then
            tooltip:ClearAllPoints()
            tooltip:SetPoint("BOTTOMRIGHT", CapriTooltipAnchor, "BOTTOMRIGHT", 0, 0)
            tooltip:SetScale(CaprimedinaUIDB.ttScale or 1.0)
        end
    end
end

local expText

local function EnsureExpText()
    if expText or not MainMenuExpBar then
        return
    end

    expText = MainMenuExpBar:CreateFontString("CapriExpText", "OVERLAY", "GameFontHighlightSmall")
    expText:SetPoint("CENTER", MainMenuExpBar, "CENTER", 0, 1)
end

local function UpdateExpBarText()
    if not CapriUIEnabled() then
        if expText then
            expText:SetText("")
            expText:Hide()
        end
        return
    end

    EnsureExpText()

    if not expText then
        return
    end

    expText:Show()

    local curr = UnitXP("player") or 0
    local max = UnitXPMax("player") or 0

    if max == 0 then
        max = 1
    end

    local rest = GetXPExhaustion()
    local remaining = max - curr
    local pct = math.floor((curr / max) * 100)
    local text = string.format("%d / %d (%d faltante) - %d%%", curr, max, remaining, pct)

    if rest and rest > 0 then
        local restPct = math.floor((rest / max) * 100)
        text = text .. string.format(" |cff00ccffZzz: %d (%d%%)|r", rest, restPct)
    end

    expText:SetText(text)
end

local function InitUIDefaults()
    if type(CaprimedinaUIDB) ~= "table" then
        CaprimedinaUIDB = {}
    end

    local db = CaprimedinaUIDB

    if db.spinAnim == nil then db.spinAnim = true end

    if db.unitScaleVer ~= 2 then
        db.unitScaleVer = 2

        if db.playerScale == nil or db.playerScale == 1.0 then
            db.playerScale = 1.50
        end

        if db.targetScale == nil or db.targetScale == 1.0 then
            db.targetScale = 1.50
        end

        if db.targetX == nil or db.targetX == 270 then
            db.targetX = 390
        end
    end

    if db.ttScale == nil then db.ttScale = 1.0 end
    if db.minimapScale == nil then db.minimapScale = 1.0 end

    local anchorDefaults = {
        dragLeft = { p = "CENTER", x = 0, y = 140 },
        dragBL = { p = "CENTER", x = 0, y = 70 },
        dragMain = { p = "CENTER", x = 0, y = 0 },
        dragBR = { p = "CENTER", x = 0, y = -70 },
        dragRight = { p = "CENTER", x = 0, y = -140 },
        ttAnchor = { p = "BOTTOMRIGHT", x = -20, y = 20 },
        player = { p = "TOPLEFT", x = 20, y = -20 },
        target = { p = "TOPLEFT", x = 270, y = -20 },
        minimap = { p = "TOPRIGHT", x = -15, y = -15 },
    }

    for prefix, def in pairs(anchorDefaults) do
        if db[prefix .. "Point"] == nil then
            db[prefix .. "Point"] = def.p
            db[prefix .. "RelPoint"] = def.p
            db[prefix .. "X"] = def.x
            db[prefix .. "Y"] = def.y
        end
    end
end

local function ApplyPoint(frame, prefix)
    if not frame or not CaprimedinaUIDB then
        return
    end

    local point = CaprimedinaUIDB[prefix .. "Point"]
    local relPoint = CaprimedinaUIDB[prefix .. "RelPoint"]
    local x = CaprimedinaUIDB[prefix .. "X"] or 0
    local y = CaprimedinaUIDB[prefix .. "Y"] or 0

    if point and relPoint then
        frame:ClearAllPoints()
        frame:SetPoint(point, UIParent, relPoint, x, y)
    end
end

local function CapriPositionPetBar(petContainer)
    if not petContainer then return end
    if InCombatLockdown and InCombatLockdown() then return end

    if MainMenuExpBar then
        petContainer:ClearAllPoints()
        petContainer:SetPoint("BOTTOMRIGHT", MainMenuExpBar, "TOPRIGHT", 0, 5)
    end

    for i = 1, 10 do
        local btn = _G["PetActionButton" .. i]
        if btn then
            if btn:GetParent() ~= petContainer then
                btn:SetParent(petContainer)
            end
            btn:ClearAllPoints()

            if i == 1 then
                btn:SetPoint("LEFT", petContainer, "LEFT", 0, 0)
            else
                btn:SetPoint("LEFT", _G["PetActionButton" .. (i - 1)], "RIGHT", 4, 0)
            end
        end
    end
end

local function CapriSetupPetBar()
    if not CapriUIEnabled() then return end

    local petContainer = _G["CapriPetBarContainer"]
    if not petContainer then
        if type(CreateFrame) == "function" and RegisterStateDriver then
            petContainer = CreateFrame("Frame", "CapriPetBarContainer", UIParent, "SecureHandlerStateTemplate")
        else
            petContainer = CreateFrame("Frame", "CapriPetBarContainer", UIParent)
        end

        petContainer:SetWidth((30 * 10) + (4 * 9))
        petContainer:SetHeight(30)

        if RegisterStateDriver then
            RegisterStateDriver(petContainer, "visibility", "[pet] show; hide")
        else
            petContainer:RegisterEvent("UNIT_PET")
            petContainer:RegisterEvent("PLAYER_ENTERING_WORLD")
            petContainer:RegisterEvent("PET_BAR_UPDATE")
            petContainer:SetScript("OnEvent", function(self)
                if PetHasActionBar() then
                    self:Show()
                else
                    self:Hide()
                end
            end)
        end
    end

    CapriPositionPetBar(petContainer)
end

local function CapriSetupBarArt()
    if not CapriUIEnabled() then
        return
    end

    CapriSetupPetBar()

    local framesToHide = {
        "BonusActionBarTexture0",
        "BonusActionBarTexture1",
        "ShapeshiftBarLeft",
        "ShapeshiftBarMiddle",
        "ShapeshiftBarRight",
        "MainMenuMaxLevelBar2",
        "MainMenuMaxLevelBar3",
        "SlidingActionBarTexture0",
        "SlidingActionBarTexture1",
    }

    local texturesToEmpty = {
        "MainMenuBarTexture0",
        "MainMenuBarTexture1",
        "MainMenuXPBarTexture2",
        "MainMenuXPBarTexture3",
        "ReputationWatchBarTexture2",
        "ReputationWatchBarTexture3",
        "ReputationXPBarTexture2",
        "ReputationXPBarTexture3",
    }

    for _, name in pairs(framesToHide) do
        local f = _G[name]
        if f then
            f:Hide()
            if not f._capriHideHooked then
                f._capriHideHooked = true
                f.Show = function() end
            end
            f:ClearAllPoints()
        end
    end

    for _, name in pairs(texturesToEmpty) do
        local f = _G[name]
        if f and f.SetTexture then
            f:SetTexture("")
        end
    end

    for i = 1, 10 do
        local f = _G["ShapeshiftButton" .. i]
        if f and f.SetNormalTexture then
            f:SetNormalTexture("")
        end
    end

    if not (InCombatLockdown and InCombatLockdown()) then
        local barW = 504
        if MainMenuBar then
            MainMenuBar:SetWidth(barW)
            MainMenuBar:SetScale(1.0)
        end
        if MainMenuExpBar then MainMenuExpBar:SetWidth(barW) end
        if MainMenuBarMaxLevelBar then MainMenuBarMaxLevelBar:SetWidth(barW) end
        if ReputationWatchBar then ReputationWatchBar:SetWidth(barW) end
        if ReputationWatchStatusBar then ReputationWatchStatusBar:SetWidth(barW) end
        if MainMenuBarTexture2 then MainMenuBarTexture2:SetWidth(barW * 0.5) end
        if MainMenuBarTexture3 then MainMenuBarTexture3:SetWidth(barW * 0.5) end
        if MainMenuXPBarTexture0 then MainMenuXPBarTexture0:SetWidth(barW * 0.5) end
        if MainMenuXPBarTexture1 then MainMenuXPBarTexture1:SetWidth(barW * 0.5) end
        if ReputationWatchBarTexture0 then ReputationWatchBarTexture0:SetWidth(barW * 0.5) end
        if ReputationWatchBarTexture1 then ReputationWatchBarTexture1:SetWidth(barW * 0.5) end
        if MainMenuMaxLevelBar0 then MainMenuMaxLevelBar0:SetWidth(barW * 0.5) end
        if MainMenuMaxLevelBar1 then MainMenuMaxLevelBar1:SetWidth(barW * 0.5) end
    end

    local noClickFrames = {
        ShapeshiftBarFrame,
        BonusActionBarFrame,
        MainMenuBar,
        MainMenuBarArtFrame,
        PetActionBarFrame,
    }

    for _, f in pairs(noClickFrames) do
        if f then
            f:EnableMouse(false)
            if f.SetHitRectInsets then
                f:SetHitRectInsets(5000, 5000, 5000, 5000)
            end
        end
    end
end

local function CapriUpdateBlizzardBarLayout()
    if not CapriUIEnabled() then
        return
    end

    if ShapeshiftBarFrame and MainMenuExpBar then
        ShapeshiftBarFrame:ClearAllPoints()
        ShapeshiftBarFrame:SetPoint("BOTTOMLEFT", MainMenuExpBar, "TOPLEFT", 0, 5)
    end

    if MainMenuXPBarTexture0 then
        MainMenuXPBarTexture0:SetPoint("LEFT", MainMenuExpBar, "LEFT")
    end

    if MainMenuXPBarTexture1 then
        MainMenuXPBarTexture1:SetPoint("RIGHT", MainMenuExpBar, "RIGHT")
    end

    if ReputationWatchBar then
        ReputationWatchBar:SetPoint("BOTTOM", MainMenuExpBar, "TOP", 0, 0)

        if ReputationWatchBarTexture0 then
            ReputationWatchBarTexture0:SetPoint("LEFT", ReputationWatchBar, "LEFT")
        end

        if ReputationWatchBarTexture1 then
            ReputationWatchBarTexture1:SetPoint("RIGHT", ReputationWatchBar, "RIGHT")
        end
    end

    if MainMenuMaxLevelBar0 then
        MainMenuMaxLevelBar0:SetPoint("LEFT", MainMenuBarArtFrame, "LEFT")
    end

    if MainMenuBarTexture2 then
        MainMenuBarTexture2:SetPoint("LEFT", MainMenuBarArtFrame, "LEFT")
    end

    if MainMenuBarTexture3 then
        MainMenuBarTexture3:SetPoint("RIGHT", MainMenuBarArtFrame, "RIGHT")
    end

    if ActionBarDownButton then
        ActionBarDownButton:SetPoint("BOTTOMLEFT", MainMenuBarArtFrame, "BOTTOMLEFT", -5, -5)
    end

    if ActionBarUpButton then
        ActionBarUpButton:SetPoint("TOPLEFT", MainMenuBarArtFrame, "TOPLEFT", -5, -5)
    end

    if MainMenuBarPageNumber then
        MainMenuBarPageNumber:SetPoint("LEFT", MainMenuBarArtFrame, "LEFT", 25, -5)
    end

    if CharacterMicroButton then
        CharacterMicroButton:SetPoint("LEFT", MainMenuBarArtFrame, "LEFT", 38, 0)
    end

    if KeyRingButton and CharacterBag3Slot then
        KeyRingButton:ClearAllPoints()
        KeyRingButton:SetPoint("RIGHT", CharacterBag3Slot, "LEFT", -3, 0)
    end

    if MainMenuBarLeftEndCap then
        MainMenuBarLeftEndCap:SetPoint("RIGHT", MainMenuBarArtFrame, "LEFT", 30, 0)
    end

    if MainMenuBarRightEndCap then
        MainMenuBarRightEndCap:SetPoint("LEFT", MainMenuBarArtFrame, "RIGHT", -30, 0)
    end
end

local function CapriAnchorPlayerAuras()
    if not CapriUIEnabled() then return end
    if not (Minimap and ConsolidatedBuffs) then return end

    local s = tonumber(CaprimedinaUIDB and CaprimedinaUIDB.minimapScale) or 1.0
    if s <= 0 then s = 1.0 end

    ConsolidatedBuffs:ClearAllPoints()
    ConsolidatedBuffs:SetPoint("TOPRIGHT", Minimap, "TOPLEFT", -8, 24)

    ConsolidatedBuffs:SetScale(s)
    if BuffFrame then BuffFrame:SetScale(s) end
    if TemporaryEnchantFrame then TemporaryEnchantFrame:SetScale(s) end
end

local isUpdatingFrames = false

local function CapriRefreshAll()
    if not CapriUIEnabled() or isUpdatingFrames then
        return
    end

    if InCombatLockdown and InCombatLockdown() then
        return
    end

    isUpdatingFrames = true

    CapriSetupBarArt()

    if CapriPlayerAnchor and PlayerFrame then
        CapriPlayerAnchor:SetScale(CaprimedinaUIDB.playerScale or 1.0)
        PlayerFrame:SetScale(CaprimedinaUIDB.playerScale or 1.0)
        PlayerFrame:ClearAllPoints()
        PlayerFrame:SetPoint("TOPLEFT", CapriPlayerAnchor, "TOPLEFT", 0, 0)
    end

    if CapriTargetAnchor and TargetFrame then
        CapriTargetAnchor:SetScale(CaprimedinaUIDB.targetScale or 1.0)
        TargetFrame:SetScale(CaprimedinaUIDB.targetScale or 1.0)
        TargetFrame:ClearAllPoints()
        TargetFrame:SetPoint("TOPLEFT", CapriTargetAnchor, "TOPLEFT", 0, 0)
    end

    if CapriMinimapAnchor and MinimapCluster then
        CapriMinimapAnchor:SetScale(CaprimedinaUIDB.minimapScale or 1.0)
        MinimapCluster:SetScale(CaprimedinaUIDB.minimapScale or 1.0)
        MinimapCluster:ClearAllPoints()
        MinimapCluster:SetPoint("TOPRIGHT", CapriMinimapAnchor, "TOPRIGHT", 0, 0)
    end

    CapriAnchorPlayerAuras()
    CapriUpdateBlizzardBarLayout()
    UpdateExpBarText()

    isUpdatingFrames = false
end

local uiManageHooked = false

local function HookUIManage()
    if uiManageHooked then
        return
    end

    uiManageHooked = true

    local funcs = {
        "UIParent_ManageFramePositions",
        "MainMenuBar_UpdateArt",
        "ReputationWatchBar_Update",
        "ShapeshiftBar_Update",
        "PetActionBar_Update",
    }

    for _, fnName in ipairs(funcs) do
        if type(_G[fnName]) == "function" then
            hooksecurefunc(fnName, CapriRefreshAll)
        end
    end
end

local isEditMode = false

local function SavePos(f, dbKey)
    if not f then
        return
    end

    local point, _, relPoint, x, y = f:GetPoint(1)

    if point then
        CaprimedinaUIDB[dbKey .. "Point"] = point
        CaprimedinaUIDB[dbKey .. "RelPoint"] = relPoint
        CaprimedinaUIDB[dbKey .. "X"] = x
        CaprimedinaUIDB[dbKey .. "Y"] = y
    end
end

local ctxMenu = CreateFrame("Frame", "CapriContextMenu", UIParent)
ctxMenu:SetWidth(480)
ctxMenu:SetPoint("CENTER")
ctxMenu:SetFrameStrata("TOOLTIP")
ctxMenu:SetClampedToScreen(true)
C.StyleWindow(ctxMenu)
ctxMenu:SetMovable(true)
ctxMenu:EnableMouse(true)
ctxMenu:RegisterForDrag("LeftButton")
ctxMenu:SetScript("OnDragStart", function(self)
    self:StartMoving()
end)
ctxMenu:SetScript("OnDragStop", function(self)
    self:StopMovingOrSizing()
end)
ctxMenu:Hide()

local ctxTitle = ctxMenu:CreateFontString(nil, "OVERLAY")
C.SetOutlineFont(ctxTitle, 22)
ctxTitle:SetPoint("TOP", 0, -18)

local ctxClose = C.CreateStyledClose(ctxMenu)
ctxClose:SetSize(54, 46)
if ctxClose.text then C.SetOutlineFont(ctxClose.text, 20) end

local ctxAccept = C.CreateStyledButton(ctxMenu, "Aceptar", 260, 50, true)
ctxAccept:SetPoint("BOTTOM", 0, 18)
if ctxAccept.text then C.SetOutlineFont(ctxAccept.text, 18) end
ctxAccept:SetScript("OnClick", function()
    ctxMenu:Hide()
end)

local adjustRows = {}

local function GetAdjustRow(i)
    if not adjustRows[i] then
        local r = CreateFrame("Frame", nil, ctxMenu)
        r:SetWidth(436)
        r:SetHeight(50)

        r.label = r:CreateFontString(nil, "OVERLAY")
        C.SetOutlineFont(r.label, 18)
        r.label:SetPoint("LEFT", 8, 0)

        r.val = r:CreateFontString(nil, "OVERLAY")
        C.SetOutlineFont(r.val, 19)
        r.val:SetJustifyH("RIGHT")
        r.val:SetPoint("RIGHT", -156, 0)

        r.btnMinus = C.CreateStyledButton(r, "-", 64, 46)
        r.btnMinus:SetPoint("RIGHT", -76, 0)
        if r.btnMinus.text then C.SetOutlineFont(r.btnMinus.text, 24) end

        r.btnPlus = C.CreateStyledButton(r, "+", 64, 46)
        r.btnPlus:SetPoint("RIGHT", 0, 0)
        if r.btnPlus.text then C.SetOutlineFont(r.btnPlus.text, 24) end

        if C.StyleLeatherButton then
            C.StyleLeatherButton(r.btnMinus)
            C.StyleLeatherButton(r.btnPlus)
        end

        r.UpdateText = function(self)
            if not self.adj then
                return
            end

            local v = CaprimedinaUIDB[self.adj.db] or 0
            self.val:SetText(v == math.floor(v) and tostring(v) or string.format("%.2f", v))
        end

        local function applyChange(self, delta)
            local a = self.adj
            if not a then
                return
            end

            local v = (CaprimedinaUIDB[a.db] or 0) + delta

            if a.min and v < a.min then v = a.min end
            if a.max and v > a.max then v = a.max end

            CaprimedinaUIDB[a.db] = v
            self.row:UpdateText()

            if type(UIParent_ManageFramePositions) == "function" then
                UIParent_ManageFramePositions()
            end
        end

        r.btnMinus:SetScript("OnClick", function(self)
            applyChange(self, -self.adj.step)
        end)

        r.btnPlus:SetScript("OnClick", function(self)
            applyChange(self, self.adj.step)
        end)

        adjustRows[i] = r
    end

    return adjustRows[i]
end

local menuOptions = {
    player = {
        title = "JUGADOR",
        adjusts = {
            { label = "Escala", db = "playerScale", step = 0.05 }
        }
    },
    target = {
        title = "OBJETIVO",
        adjusts = {
            { label = "Escala", db = "targetScale", step = 0.05 }
        }
    },
    ttAnchor = {
        title = "TOOLTIP",
        adjusts = {
            { label = "Escala", db = "ttScale", step = 0.05 }
        }
    },
    minimap = {
        title = "MINIMAPA",
        adjusts = {
            { label = "Escala", db = "minimapScale", step = 0.05 }
        }
    }
}

local function ShowContextMenu(menuKey)
    local data = menuOptions[menuKey]
    if not data then
        return
    end

    ctxTitle:SetText(data.title)

    for _, r in pairs(adjustRows) do
        r:Hide()
    end

    local yOff = -78

    if data.adjusts then
        for i, adj in ipairs(data.adjusts) do
            local row = GetAdjustRow(i)
            row:ClearAllPoints()
            row:SetPoint("TOP", 0, yOff)
            row.label:SetText(adj.label)
            row.adj, row.btnMinus.adj, row.btnMinus.row, row.btnPlus.adj, row.btnPlus.row = adj, adj, row, adj, row
            row:UpdateText()
            row:Show()
            yOff = yOff - 58
        end
    end

    ctxMenu:SetHeight(math.abs(yOff) + 84)
    if C.CerrarMenusEdicion then C.CerrarMenusEdicion(ctxMenu) end
    ctxMenu:Show()
end

local function CreateDraggable(f, name, dbKey, menuKey)
    if not f then
        return
    end

    f:SetBackdrop({
        bgFile = "Interface\\Tooltips\\UI-Tooltip-Background",
        tile = true,
        tileSize = 8
    })

    f:SetBackdropColor(0, 1, 0, 0)
    f:SetBackdropBorderColor(0, 1, 0, 0)
    f.marcoEdicion = C.CrearMarcoEdicion and C.CrearMarcoEdicion(f, 0.25, 0.90, 0.35, 2)
    f:SetClampedToScreen(true)

    f.text = f:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    f.text:SetPoint("CENTER")
    f.text:SetText(name .. "\n(Click Der)")
    f.text:Hide()

    f:SetMovable(true)
    f:EnableMouse(false)
    f:RegisterForDrag("LeftButton")

    f:SetScript("OnDragStart", function(self)
        if self:IsMovable() then
            self:StartMoving()
        end
    end)

    f:SetScript("OnDragStop", function(self)
        self:StopMovingOrSizing()
        SavePos(self, dbKey)

        if UIParent_ManageFramePositions then
            UIParent_ManageFramePositions()
        end
    end)

    f:SetScript("OnMouseUp", function(self, button)
        if button == "RightButton" and isEditMode and menuKey then
            ShowContextMenu(menuKey)
        end
    end)
end

CreateDraggable(CapriDragMain, "PRINCIPAL", "dragMain")
CreateDraggable(CapriDragBL, "INF. IZQ.", "dragBL")
CreateDraggable(CapriDragBR, "INF. DER.", "dragBR")
CreateDraggable(CapriDragRight, "DERECHA", "dragRight")
CreateDraggable(CapriDragLeft, "IZQUIERDA", "dragLeft")

CreateDraggable(CapriPlayerAnchor, "JUGADOR", "player", "player")
CreateDraggable(CapriTargetAnchor, "TARGET", "target", "target")
CreateDraggable(CapriTooltipAnchor, "TOOLTIP", "ttAnchor", "ttAnchor")
CreateDraggable(CapriMinimapAnchor, "MINIMAPA", "minimap", "minimap")

local MasterEditControl = CreateFrame("Frame", "CapriMasterEditControl", UIParent)
MasterEditControl:SetFrameStrata("FULLSCREEN_DIALOG")
MasterEditControl:SetFrameLevel(200)
MasterEditControl:SetToplevel(true)
MasterEditControl:SetClampedToScreen(true)
MasterEditControl:SetMovable(true)
MasterEditControl:EnableMouse(true)
MasterEditControl:RegisterForDrag("LeftButton")
MasterEditControl:SetScript("OnDragStart", function(self) self:StartMoving() end)
MasterEditControl:SetScript("OnDragStop", function(self) self:StopMovingOrSizing() end)
MasterEditControl:SetWidth(580)
MasterEditControl:SetHeight(58)
MasterEditControl:SetPoint("TOP", 0, -10)
C.StyleWindow(MasterEditControl)
MasterEditControl:Hide()

local masterEditDot = MasterEditControl:CreateTexture(nil, "OVERLAY")
masterEditDot:SetTexture("Interface\\Buttons\\WHITE8X8")
masterEditDot:SetSize(10, 10)
masterEditDot:SetPoint("LEFT", MasterEditControl, "LEFT", 18, 0)
masterEditDot:SetVertexColor(0.32, 0.96, 0.42, 1)

local masterEditTitle = MasterEditControl:CreateFontString(nil, "OVERLAY")
C.SetOutlineFont(masterEditTitle, 16)
masterEditTitle:SetPoint("TOPLEFT", MasterEditControl, "TOPLEFT", 38, -11)
masterEditTitle:SetText("MODO EDICIÓN")
masterEditTitle:SetTextColor(1, 0.90, 0.65)

local masterEditSub = MasterEditControl:CreateFontString(nil, "OVERLAY")
C.SetOutlineFont(masterEditSub, 11)
masterEditSub:SetPoint("BOTTOMLEFT", MasterEditControl, "BOTTOMLEFT", 38, 11)
masterEditSub:SetText("Arrastra los recuadros verdes  •  Click derecho para ajustar")
masterEditSub:SetTextColor(0.82, 0.75, 0.62)

local btnMasterAccept = C.CreateStyledButton(MasterEditControl, "Aceptar", 132, 38, true)
btnMasterAccept:SetPoint("RIGHT", MasterEditControl, "RIGHT", -12, 0)
btnMasterAccept:SetFrameLevel(MasterEditControl:GetFrameLevel() + 2)
if btnMasterAccept.text then C.SetOutlineFont(btnMasterAccept.text, 15) end
btnMasterAccept:SetScript("OnClick", function()
    CallCapriEdit()
end)

local masterEditClose = CreateFrame("Button", nil, MasterEditControl)
masterEditClose:Hide()

local function EstilizarModoEdicion()
    if not C.BAG_MEDIA or not C.CrearBorde9 then
        return
    end

    local M = C.BAG_MEDIA
    local CrearBorde9 = C.CrearBorde9
    local ColocarBorde9 = C.ColocarBorde9
    local StyleLeatherButton = C.StyleLeatherButton

    MasterEditControl:SetSize(580, 58)
    MasterEditControl:ClearAllPoints()
    MasterEditControl:SetPoint("TOP", 0, -10)
    MasterEditControl:SetFrameStrata("FULLSCREEN_DIALOG")
    MasterEditControl:SetFrameLevel(200)
    MasterEditControl:SetBackdrop({ bgFile = M .. "bolsa_solapa_cuerpo", tile = true, tileSize = 128 })
    MasterEditControl:SetBackdropColor(1, 1, 1, 0.98)
    local bordeMaster = CrearBorde9(MasterEditControl, M .. "bolsa_solapa_borde", 64, 16)
    ColocarBorde9(bordeMaster, 580, 58, 16)

    masterEditDot:ClearAllPoints()
    masterEditDot:SetPoint("LEFT", MasterEditControl, "LEFT", 18, 0)

    masterEditTitle:SetParent(MasterEditControl)
    masterEditTitle:ClearAllPoints()
    masterEditTitle:SetPoint("TOPLEFT", MasterEditControl, "TOPLEFT", 38, -11)
    masterEditTitle:SetJustifyH("LEFT")
    C.SetOutlineFont(masterEditTitle, 16)
    masterEditTitle:SetTextColor(1, 0.90, 0.65)

    masterEditSub:SetParent(MasterEditControl)
    masterEditSub:ClearAllPoints()
    masterEditSub:SetPoint("BOTTOMLEFT", MasterEditControl, "BOTTOMLEFT", 38, 11)
    masterEditSub:SetJustifyH("LEFT")
    C.SetOutlineFont(masterEditSub, 11)
    masterEditSub:SetTextColor(0.82, 0.75, 0.62)

    masterEditClose:Hide()

    btnMasterAccept:SetParent(MasterEditControl)
    btnMasterAccept:ClearAllPoints()
    btnMasterAccept:SetPoint("RIGHT", MasterEditControl, "RIGHT", -12, 0)
    btnMasterAccept:SetSize(132, 38)
    btnMasterAccept:SetFrameLevel(MasterEditControl:GetFrameLevel() + 2)
    StyleLeatherButton(btnMasterAccept)
    if btnMasterAccept.text then
        C.SetOutlineFont(btnMasterAccept.text, 15)
    end

    ctxMenu:SetWidth(480)
    ctxMenu:SetBackdrop({ bgFile = M .. "bolsa_cuerpo", tile = true, tileSize = 128 })
    ctxMenu:SetBackdropColor(1, 1, 1, 1)
    local bordeCtx = CrearBorde9(ctxMenu, M .. "bolsa_borde", 128, 32)
    ColocarBorde9(bordeCtx, 480, ctxMenu:GetHeight() or 220, 32)
    ctxMenu:HookScript("OnSizeChanged", function()
        ColocarBorde9(bordeCtx, ctxMenu:GetWidth() or 480, ctxMenu:GetHeight() or 220, 32)
    end)

    local bandCtx = CreateFrame("Frame", nil, ctxMenu)
    bandCtx:SetPoint("TOPLEFT", 2, -2)
    bandCtx:SetPoint("TOPRIGHT", -2, -2)
    bandCtx:SetHeight(62)
    bandCtx:SetFrameLevel(ctxMenu:GetFrameLevel())
    bandCtx:SetBackdrop({ bgFile = M .. "bolsa_solapa_cuerpo", tile = true, tileSize = 128 })
    local bordeBandCtx = CrearBorde9(bandCtx, M .. "bolsa_solapa_borde", 64, 16)
    ColocarBorde9(bordeBandCtx, 476, 62, 16)

    ctxTitle:SetParent(bandCtx)
    ctxTitle:ClearAllPoints()
    ctxTitle:SetPoint("LEFT", bandCtx, "LEFT", 22, 0)
    ctxTitle:SetPoint("RIGHT", bandCtx, "RIGHT", -84, 0)
    ctxTitle:SetJustifyH("LEFT")
    C.SetOutlineFont(ctxTitle, 22)
    ctxTitle:SetTextColor(1, 0.90, 0.65)

    ctxClose:ClearAllPoints()
    ctxClose:SetPoint("TOPRIGHT", -10, -10)
    ctxClose:SetSize(54, 46)
    ctxClose:SetFrameLevel(bandCtx:GetFrameLevel() + 2)
    StyleLeatherButton(ctxClose)
    if ctxClose.text then
        C.SetOutlineFont(ctxClose.text, 20)
    end

    ctxAccept:ClearAllPoints()
    ctxAccept:SetPoint("BOTTOM", 0, 18)
    ctxAccept:SetSize(260, 50)
    StyleLeatherButton(ctxAccept)
    if ctxAccept.text then
        C.SetOutlineFont(ctxAccept.text, 18)
    end

    local recuadros = {
        CapriDragMain,
        CapriDragBL,
        CapriDragBR,
        CapriDragRight,
        CapriDragLeft,
        CapriPlayerAnchor,
        CapriTargetAnchor,
        CapriTooltipAnchor,
        CapriMinimapAnchor,
    }

    for _, f in ipairs(recuadros) do
        if f then
            f:SetBackdrop({
                bgFile = M .. "bolsa_cuerpo",
                edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border",
                tile = true,
                tileSize = 64,
                edgeSize = 8,
                insets = { left = 2, right = 2, top = 2, bottom = 2 },
            })
            f:SetBackdropColor(0, 1, 0, 0)
            f:SetBackdropBorderColor(0, 1, 0, 0)
            if f.text then
                C.SetOutlineFont(f.text, 12)
                f.text:SetTextColor(1, 0.86, 0.48)
            end
        end
    end
end

local ui = CreateFrame("Frame", "CapriUICoreFrame", UIParent)
ui:RegisterEvent("VARIABLES_LOADED")
ui:RegisterEvent("PLAYER_ENTERING_WORLD")
ui:RegisterEvent("PLAYER_XP_UPDATE")
ui:RegisterEvent("UPDATE_EXHAUSTION")
ui:RegisterEvent("PLAYER_REGEN_ENABLED")
ui:RegisterEvent("ACTIVE_TALENT_GROUP_CHANGED")
ui:RegisterEvent("PLAYER_TALENT_UPDATE")
ui:RegisterEvent("UPDATE_SHAPESHIFT_FORMS")
ui:RegisterEvent("UPDATE_BONUS_ACTIONBAR")
ui:RegisterEvent("ACTIONBAR_PAGE_CHANGED")
ui:RegisterEvent("UNIT_PET")
ui:RegisterEvent("PET_BAR_UPDATE")
ui:RegisterEvent("PLAYER_LEVEL_UP")

local refreshDelay = 0
local refreshPending = false

local function QueueRefreshOnUpdate(self, elapsed)
    if not refreshPending then
        self:SetScript("OnUpdate", nil)
        return
    end
    refreshDelay = refreshDelay - (elapsed or 0)
    if refreshDelay <= 0 then
        refreshPending = false
        self:SetScript("OnUpdate", nil)
        CapriRefreshAll()
    end
end

local function QueueRefresh(delay)
    if not CapriUIEnabled() then return end
    refreshDelay = delay or 0.15
    refreshPending = true
    ui:SetScript("OnUpdate", QueueRefreshOnUpdate)
end

ui:SetScript("OnEvent", function(self, event, arg1)
    CaprimedinaUIDB = CaprimedinaUIDB or {}

    if event == "VARIABLES_LOADED" then
        InitUIDefaults()

        if C.BAG_MEDIA then
            EstilizarModoEdicion()
        end

        ApplyPoint(CapriDragLeft, "dragLeft")
        ApplyPoint(CapriDragBL, "dragBL")
        ApplyPoint(CapriDragMain, "dragMain")
        ApplyPoint(CapriDragBR, "dragBR")
        ApplyPoint(CapriDragRight, "dragRight")
        ApplyPoint(CapriTooltipAnchor, "ttAnchor")
        ApplyPoint(CapriPlayerAnchor, "player")
        ApplyPoint(CapriTargetAnchor, "target")
        ApplyPoint(CapriMinimapAnchor, "minimap")

        if CapriUIEnabled() then
            HookUIManage()
            CapriAnchorPlayerAuras()
        end

    elseif event == "PLAYER_ENTERING_WORLD" then
        if CapriUIEnabled() then
            HookUIManage()
            CapriRefreshAll()

            if not (InCombatLockdown and InCombatLockdown()) and type(UIParent_ManageFramePositions) == "function" then
                UIParent_ManageFramePositions()
            end
            QueueRefresh(0.15)
        else
            UpdateExpBarText()
        end

    elseif event == "PLAYER_XP_UPDATE" or event == "UPDATE_EXHAUSTION" or event == "PLAYER_LEVEL_UP" then
        UpdateExpBarText()
        if event == "PLAYER_LEVEL_UP" and CapriUIEnabled() then
            QueueRefresh(0.15)
        end

    elseif event == "ACTIVE_TALENT_GROUP_CHANGED"
        or event == "PLAYER_TALENT_UPDATE"
        or event == "UPDATE_SHAPESHIFT_FORMS"
        or event == "UPDATE_BONUS_ACTIONBAR"
        or event == "ACTIONBAR_PAGE_CHANGED"
        or event == "PET_BAR_UPDATE"
        or (event == "UNIT_PET" and arg1 == "player") then
        if CapriUIEnabled() then
            CapriRefreshAll()
            QueueRefresh(0.15)
        end

    elseif event == "PLAYER_REGEN_ENABLED" then
        if CapriUIEnabled() then
            CapriRefreshAll()
            if type(UIParent_ManageFramePositions) == "function" then
                UIParent_ManageFramePositions()
            end
        end
    end
end)

SlashCmdList["CAPRIEDIT"] = function()
    if InCombatLockdown and InCombatLockdown() then
        C.Print("No puedes editar en combate.")
        return
    end

    isEditMode = not isEditMode

    if isEditMode and not CapriUIEnabled() then
        C.Print("Modo edicion activo. La interfaz personalizada esta OFF. Los cambios se aplicaran al encenderla.")
    end

    local frames = {
        CapriDragMain,
        CapriDragBL,
        CapriDragBR,
        CapriDragRight,
        CapriDragLeft,
        CapriPlayerAnchor,
        CapriTargetAnchor,
        CapriTooltipAnchor,
        CapriMinimapAnchor
    }

    for _, f in pairs(frames) do
        if f then
            f:EnableMouse(isEditMode)
            f:SetBackdropColor(0.16, 0.11, 0.07, isEditMode and 0.72 or 0)
            f:SetBackdropBorderColor(0.25, 0.90, 0.35, isEditMode and 0.95 or 0)
            if f.marcoEdicion then
                if isEditMode then
                    f.marcoEdicion:Mostrar(0.25, 0.90, 0.35, 1)
                else
                    f.marcoEdicion:Ocultar()
                end
            end
            f:SetFrameStrata(isEditMode and "DIALOG" or "BACKGROUND")

            if f.text then
                if isEditMode then
                    f.text:Show()
                else
                    f.text:Hide()
                end
            end
        end
    end

    if isEditMode then
        MasterEditControl:Show()
    else
        MasterEditControl:Hide()
        ctxMenu:Hide()
    end

    if C.NotifyEditMode then
        C.NotifyEditMode(isEditMode)
    end
end

C.ToggleEditMode = SlashCmdList["CAPRIEDIT"]

-- "/capri" ya lo usa el menu de configuracion (menu_config.lua); el modo
-- edicion tiene sus propios comandos para que no se pisen.
SLASH_CAPRIEDIT1 = "/editar"
SLASH_CAPRIEDIT2 = "/cui"
