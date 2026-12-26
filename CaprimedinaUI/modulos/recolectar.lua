local _G = _G or getfenv(0)
local unpack = _G.unpack or (_G.table and _G.table.unpack)
local C = _G.CapriUI or {}

local TIPOS = {
    MINING = {
        label = "Minería",
        color = { 1.00, 0.72, 0.22 },
        icon  = "Interface\\Icons\\INV_Ore_Iron_01",
        dbKey = "showMining",
    },
    HERB = {
        label = "Herboristería",
        color = { 0.30, 0.92, 0.42 },
        icon  = "Interface\\Icons\\INV_Misc_Herb_07",
        dbKey = "showHerbs",
    },
    FISH = {
        label = "Pesca",
        color = { 0.28, 0.82, 1.00 },
        icon  = "Interface\\Icons\\INV_Misc_Fish_02",
        dbKey = "showFish",
    },
}

-- Radii aproximados del minimapa en yardas por nivel de zoom (0..5) en WoW 3.3.5a
local MINIMAP_RADIUS_OUTDOOR = { [0] = 233.33, [1] = 200.00, [2] = 166.67, [3] = 133.33, [4] = 100.00, [5] = 66.67 }
local MINIMAP_RADIUS_INDOOR  = { [0] = 150.00, [1] = 120.00, [2] = 90.00,  [3] = 60.00,  [4] = 40.00,  [5] = 25.00 }

local DEFAULT_ZONE_W = 3200
local DEFAULT_ZONE_H = 2133.33
local ASPECT_Y = 2 / 3

local SPELL_MINING = (GetSpellInfo and GetSpellInfo(2575)) or "Minería"
local SPELL_HERB   = (GetSpellInfo and GetSpellInfo(2366)) or "Recolectar hierbas"
local SPELL_FISH   = (GetSpellInfo and GetSpellInfo(7620)) or "Pesca"

local TEX_DISC = (C.tex and C.tex.disc) or "Interface\\AddOns\\CaprimedinaUI\\texturas\\disc"
local TEX_RING = (C.tex and C.tex.ringThin) or "Interface\\AddOns\\CaprimedinaUI\\texturas\\ring_thin"
local TEX_MINIMAP_RING = "Interface\\AddOns\\CaprimedinaUI\\texturas\\ring_minimap"
local TEX_GLOW = (C.tex and C.tex.glow) or "Interface\\AddOns\\CaprimedinaUI\\texturas\\glow"

local worldPins = {}
local minimapPins = {}
local minimapOverlay = nil
local worldBar = nil
local filterButtons = {}

local pendingGather = nil
local lastFishPoolHint = nil
local lastLootFallbackTS = 0
local confirmClearAllAt = 0
local inInternalMapRead = false

local lastMinimapX, lastMinimapY, lastMinimapZone, lastMinimapZoom, lastMinimapFacing, lastMinimapIndoor = nil, nil, nil, nil, nil, nil
local lastResetMapAttempt = 0
local calPrevX, calPrevY, calPrevT, calPrevZone = nil, nil, nil, nil

local function Print(msg)
    if C.Print then
        C.Print(msg)
    elseif DEFAULT_CHAT_FRAME then
        DEFAULT_CHAT_FRAME:AddMessage("|cff00ccff[CaprimedinaUI]|r " .. tostring(msg))
    end
end

local function EnsureDB()
    if type(CaprimedinaUIDB) ~= "table" then CaprimedinaUIDB = {} end
    if CaprimedinaUIDB.enableGather == nil then
        CaprimedinaUIDB.enableGather = true
    end
    local g = CaprimedinaUIDB.gatherDB
    if type(g) ~= "table" then
        g = {}
        CaprimedinaUIDB.gatherDB = g
    end
    if g.showWorldMap == nil then g.showWorldMap = true end
    if g.showMinimap == nil then g.showMinimap = true end
    if g.showMining == nil then g.showMining = true end
    if g.showHerbs == nil then g.showHerbs = true end
    if g.showFish == nil then g.showFish = true end
    if g.worldPinSize == nil then g.worldPinSize = 17 end
    if g.minimapPinSize == nil then g.minimapPinSize = 13 end
    if type(g.nodes) ~= "table" then g.nodes = {} end
    if type(g.zoneScale) ~= "table" then g.zoneScale = {} end
    if type(g.iconCache) ~= "table" then g.iconCache = {} end
    if type(g.dataVersion) ~= "number" then g.dataVersion = 0 end
    return g
end

local function IsSharedDBActive()
    return type(_G.CaprimedinaGatherDB) == "table"
end

local function GetCurrentRealmInfo()
    local raw = (type(GetRealmName) == "function" and GetRealmName()) or ""
    raw = string.gsub(tostring(raw), "^%s*(.-)%s*$", "%1")
    raw = string.gsub(raw, "%s+", " ")
    if raw == "" then
        return "global", "Global"
    end
    return string.lower(raw), raw
end

local function EnsureRealmBucket(root, realmKey, realmLabel)
    if type(root.realms) ~= "table" then
        root.realms = {}
    end
    local b = root.realms[realmKey]
    if type(b) ~= "table" then
        b = {}
        root.realms[realmKey] = b
    end
    if not b.label or b.label == "" then
        b.label = realmLabel or realmKey
    end
    if type(b.nodes) ~= "table" then b.nodes = {} end
    if type(b.zoneScale) ~= "table" then b.zoneScale = {} end
    if type(b.iconCache) ~= "table" then b.iconCache = {} end
    if type(b.dataVersion) ~= "number" then b.dataVersion = 0 end
    return b
end

local function GetDataRoot()
    if type(_G.CaprimedinaGatherDB) == "table" then
        if type(_G.CaprimedinaGatherDB.realms) ~= "table" then
            _G.CaprimedinaGatherDB.realms = {}
        end
        return _G.CaprimedinaGatherDB
    end
    local prefs = EnsureDB()
    if type(prefs.realms) ~= "table" then
        prefs.realms = {}
    end
    return prefs
end

local function GetDataStore()
    local rk, rlabel = GetCurrentRealmInfo()
    return EnsureRealmBucket(GetDataRoot(), rk, rlabel)
end

local function CountStoreNodes(ds)
    local zonas, nodos = 0, 0
    if ds and type(ds.nodes) == "table" then
        for _, lista in pairs(ds.nodes) do
            if type(lista) == "table" and #lista > 0 then
                zonas = zonas + 1
                nodos = nodos + #lista
            end
        end
    end
    return zonas, nodos
end

local function IsModuleEnabled()
    return not CaprimedinaUIDB or CaprimedinaUIDB.enableGather ~= false
end

local function RoundCoord(v)
    return math.floor((v or 0) * 10000 + 0.5) / 10000
end

local function GetMapZoneKeyFromCurrentMap()
    if GetCurrentMapAreaID then
        local areaID = GetCurrentMapAreaID()
        if areaID and areaID > 0 then
            return areaID
        end
    end
    local cont = GetCurrentMapContinent and GetCurrentMapContinent() or 0
    local zone = GetCurrentMapZone and GetCurrentMapZone() or 0
    if cont > 0 and zone > 0 then
        return "cz:" .. cont .. ":" .. zone
    end
    local zName = (GetRealZoneText and GetRealZoneText()) or (GetZoneText and GetZoneText()) or ""
    if zName ~= "" then
        return "n:" .. zName
    end
    return nil
end

local function CapturePlayerCoords()
    if not GetPlayerMapPosition then return nil, nil, nil end

    local mapVisible = WorldMapFrame and WorldMapFrame:IsVisible()
    local prevArea = (mapVisible and GetCurrentMapAreaID) and GetCurrentMapAreaID() or nil
    local prevCont = (mapVisible and GetCurrentMapContinent) and GetCurrentMapContinent() or nil
    local prevZone = (mapVisible and GetCurrentMapZone) and GetCurrentMapZone() or nil

    inInternalMapRead = true
    if SetMapToCurrentZone then
        SetMapToCurrentZone()
    end

    local x, y = GetPlayerMapPosition("player")
    local zoneKey = GetMapZoneKeyFromCurrentMap()

    if mapVisible then
        if prevArea and prevArea > 0 and SetMapByID then
            SetMapByID(prevArea)
        elseif prevCont and SetMapZoom then
            SetMapZoom(prevCont, prevZone or 0)
        end
    end
    inInternalMapRead = false

    if not x or not y or (x == 0 and y == 0) or not zoneKey then
        return nil, nil, nil
    end
    return zoneKey, x, y
end

local function GetZoneScale(zoneKey)
    local ds = GetDataStore()
    local sc = zoneKey and ds.zoneScale[zoneKey]
    if sc and sc.w and sc.w > 200 and sc.w < 40000 then
        return sc.w, sc.w * ASPECT_Y
    end
    return DEFAULT_ZONE_W, DEFAULT_ZONE_H
end

local function GetMergeThresholdSq(zoneKey)
    local w = GetZoneScale(zoneKey)
    local thresh = math.max(0.004, math.min(0.025, 16 / w))
    return thresh * thresh
end

local function IsPoolName(txt)
    if not txt or txt == "" then return false end
    local low = string.lower(txt)
    return string.find(low, "banco ", 1, true)
        or string.find(low, "cardumen", 1, true)
        or string.find(low, "restos", 1, true)
        or string.find(low, "manantial", 1, true)
        or string.find(low, "school", 1, true)
        or string.find(low, "pool", 1, true)
        or string.find(low, "wreckage", 1, true)
        or string.find(low, "swarm", 1, true)
end

local function GetTooltipTitle()
    if not GameTooltip or not GameTooltip:IsShown() then return nil end
    local left = _G.GameTooltipTextLeft1
    local txt = left and left:GetText()
    if txt and txt ~= "" then
        return txt
    end
    return nil
end

local function MatchSpellCategory(spellName)
    if not spellName or spellName == "" then return nil end
    if spellName == SPELL_MINING then return "MINING" end
    if spellName == SPELL_HERB then return "HERB" end
    if spellName == SPELL_FISH then return "FISH" end

    local low = string.lower(spellName)
    if string.find(low, "miner", 1, true) or string.find(low, "mining", 1, true) then
        return "MINING"
    elseif string.find(low, "hierb", 1, true) or string.find(low, "herb", 1, true) then
        return "HERB"
    elseif string.find(low, "pesca", 1, true) or string.find(low, "fish", 1, true) then
        return "FISH"
    end
    return nil
end

local function NormalizeNodeKey(tipo, nombre)
    if not nombre or nombre == "" then return nil end
    local s = string.lower(nombre)
    if tipo == "MINING" then
        s = string.gsub(s, "fil[oó]n%s+de%s+", "")
        s = string.gsub(s, "dep[oó]sito%s+de%s+", "")
        s = string.gsub(s, "vet[ae]%s+de%s+", "")
        s = string.gsub(s, "mena%s+de%s+", "")
        s = string.gsub(s, "%s+enriquecid[oa]", "")
        s = string.gsub(s, "%s+pequeñ[oa]", "")
        s = string.gsub(s, "%s+ric[oa]", "")
        s = string.gsub(s, "%s+puro", "")
        s = string.gsub(s, "^rich%s+", "")
        s = string.gsub(s, "^small%s+", "")
        s = string.gsub(s, "%s+vein$", "")
        s = string.gsub(s, "%s+deposit$", "")
        s = string.gsub(s, "%s+ore$", "")
    end
    s = string.gsub(s, "^%s*(.-)%s*$", "%1")
    if s == "" then return nil end
    return (tipo or "") .. ":" .. s
end

local function IsSecondaryGatherItem(tipo, itemName, nodeName)
    if not itemName or itemName == "" then return false end
    local low = string.lower(itemName)
    if tipo == "MINING" then
        if string.find(low, "piedra", 1, true)
            or string.find(low, " stone", 1, true)
            or string.find(low, "^stone", 1) then
            return true
        end
        if string.find(low, "cristalizad", 1, true)
            or string.find(low, "crystallized", 1, true)
            or string.find(low, "mota de", 1, true)
            or string.find(low, "mote of", 1, true) then
            return true
        end
    elseif tipo == "HERB" then
        if string.find(low, "cristalizad", 1, true)
            or string.find(low, "crystallized", 1, true)
            or string.find(low, "mota de", 1, true)
            or string.find(low, "mote of", 1, true)
            or string.find(low, "semilla", 1, true)
            or string.find(low, "seed", 1, true) then
            return true
        end
        local lowNode = nodeName and string.lower(nodeName) or ""
        if (string.find(low, "loto ", 1, true) or string.find(low, "lotus", 1, true))
            and not (string.find(lowNode, "loto", 1, true) or string.find(lowNode, "lotus", 1, true)) then
            return true
        end
    end
    return false
end

local function IsUnwantedSavedIcon(tipo, iconPath)
    if not iconPath or iconPath == "" then return false end
    local low = string.lower(iconPath)
    if tipo == "MINING" and string.find(low, "inv_stone", 1, true) then
        return true
    end
    return false
end

local function ScoreLootSlot(tipo, itemName, itemLink, nodeName)
    local score = 0
    local lowItem = string.lower(itemName or "")
    local lowNode = string.lower(nodeName or "")

    local isSec = IsSecondaryGatherItem(tipo, itemName, nodeName)
    if isSec then
        score = score - 100
    end

    if tipo == "MINING" then
        if string.find(lowItem, "mena", 1, true) or string.find(lowItem, " ore", 1, true) then
            score = score + 100
        end
        local canonNode = NormalizeNodeKey("MINING", nodeName)
        if canonNode then
            local stem = string.gsub(canonNode, "^MINING:", "")
            if stem ~= "" and string.find(lowItem, stem, 1, true) then
                score = score + 120
            end
        end
    elseif tipo == "HERB" then
        if lowNode ~= "" and string.find(lowItem, lowNode, 1, true) then
            score = score + 140
        end
        if itemLink and GetItemInfo then
            local _, _, _, _, _, itemType, itemSubType = GetItemInfo(itemLink)
            local sub = string.lower(itemSubType or "")
            local typ = string.lower(itemType or "")
            if string.find(sub, "hierb", 1, true) or string.find(sub, "herb", 1, true) or string.find(typ, "objeto comerciable", 1, true) then
                score = score + (isSec and 0 or 50)
            end
        end
    elseif tipo == "FISH" then
        if itemLink and GetItemInfo then
            local _, _, rarity = GetItemInfo(itemLink)
            if rarity and rarity == 0 then
                score = score - 60
            elseif rarity and rarity >= 1 then
                score = score + 40
            end
        end
        if string.find(lowItem, "cristalizad", 1, true) or string.find(lowItem, "crystallized", 1, true) then
            score = score - 40
        end
    end

    return score, isSec
end

local function CleanLegacyIcons()
    local ds = GetDataStore()
    for _, lista in pairs(ds.nodes) do
        if type(lista) == "table" then
            for _, node in ipairs(lista) do
                if node.t and IsUnwantedSavedIcon(node.t, node.i) then
                    local key = NormalizeNodeKey(node.t, node.n)
                    local cached = key and ds.iconCache[key]
                    node.i = cached or TIPOS[node.t].icon
                end
            end
        end
    end
end

local ActualizarWorldMapPins
local ActualizarMinimapPins

local function MergeNodeEntry(ds, zoneKey, tipo, x, y, nombre, icono, count, useMaxCount)
    if not ds or not zoneKey or not TIPOS[tipo] then return false end
    if type(x) ~= "number" or type(y) ~= "number" or x <= 0 or y <= 0 or x > 1 or y > 1 then
        return false
    end

    local lista = ds.nodes[zoneKey]
    if type(lista) ~= "table" then
        lista = {}
        ds.nodes[zoneKey] = lista
    end

    local rx = RoundCoord(x)
    local ry = RoundCoord(y)
    local cleanName = (nombre and nombre ~= "") and nombre or TIPOS[tipo].label
    local normKey = NormalizeNodeKey(tipo, cleanName)
    if icono and icono ~= "" and not IsUnwantedSavedIcon(tipo, icono) and icono ~= TIPOS[tipo].icon then
        if normKey then
            ds.iconCache[normKey] = icono
        end
    elseif (not icono or icono == "" or IsUnwantedSavedIcon(tipo, icono)) and normKey and ds.iconCache[normKey] then
        icono = ds.iconCache[normKey]
    end
    local cleanIcon = (icono and icono ~= "" and not IsUnwantedSavedIcon(tipo, icono)) and icono or TIPOS[tipo].icon
    local cVal = (type(count) == "number" and count >= 1) and math.floor(count) or 1
    local threshSq = GetMergeThresholdSq(zoneKey)

    for _, node in ipairs(lista) do
        if node.t == tipo then
            local dx = (node.x or 0) - rx
            local dy = ((node.y or 0) - ry) * ASPECT_Y
            if (dx * dx + dy * dy) <= threshSq then
                if tipo ~= "FISH" or node.n == cleanName or IsPoolName(cleanName) or (dx * dx + dy * dy) <= (threshSq * 0.65) then
                    if useMaxCount then
                        if cVal > (node.c or 1) then node.c = cVal end
                    else
                        node.c = (node.c or 1) + 1
                    end
                    if IsPoolName(cleanName) and not IsPoolName(node.n) then
                        node.n = cleanName
                    elseif (not node.n or node.n == TIPOS[tipo].label) and cleanName ~= "" then
                        node.n = cleanName
                    end
                    if cleanIcon and cleanIcon ~= TIPOS[tipo].icon and (not node.i or node.i == TIPOS[tipo].icon or IsUnwantedSavedIcon(tipo, node.i)) then
                        node.i = cleanIcon
                    elseif IsUnwantedSavedIcon(tipo, node.i) then
                        node.i = cleanIcon
                    end
                    return false
                end
            end
        end
    end

    lista[#lista + 1] = {
        x = rx,
        y = ry,
        t = tipo,
        n = cleanName,
        i = cleanIcon,
        c = cVal,
    }
    return true
end

local function MergeStoreMeta(dst, src)
    if not dst or not src then return end
    if type(src.zoneScale) == "table" then
        for zk, sc in pairs(src.zoneScale) do
            if type(sc) == "table" and sc.w and sc.w > 200 and sc.w < 40000 then
                local cur = dst.zoneScale[zk]
                if not cur or (sc.n or 1) > (cur.n or 0) then
                    dst.zoneScale[zk] = { w = sc.w, n = sc.n or 1 }
                end
            end
        end
    end
    if type(src.iconCache) == "table" then
        for k, v in pairs(src.iconCache) do
            if type(k) == "string" and type(v) == "string" and v ~= "" then
                local tipo = string.match(k, "^([^:]+):")
                if not (tipo and IsUnwantedSavedIcon(tipo, v)) and not dst.iconCache[k] then
                    dst.iconCache[k] = v
                end
            end
        end
    end
end

local function MigrateFlatTableIntoBucket(dst, src)
    if type(src) ~= "table" then return 0 end
    local moved = 0
    MergeStoreMeta(dst, src)
    if type(src.nodes) == "table" then
        for zk, lista in pairs(src.nodes) do
            if type(lista) == "table" then
                for _, node in ipairs(lista) do
                    if type(node) == "table" and MergeNodeEntry(dst, zk, node.t, node.x, node.y, node.n, node.i, node.c or 1, true) then
                        moved = moved + 1
                    end
                end
            end
        end
    end
    if (tonumber(src.dataVersion) or 0) > (tonumber(dst.dataVersion) or 0) then
        dst.dataVersion = tonumber(src.dataVersion) or 0
    end
    return moved
end

local function MigrateLegacyNodesIfNeeded()
    local prefs = EnsureDB()
    local ds = GetDataStore()
    local _, rlabel = GetCurrentRealmInfo()
    local moved = 0

    -- Migracion de CaprimedinaGatherDB plano antiguo (sin tabla realms)
    if IsSharedDBActive() and type(_G.CaprimedinaGatherDB.nodes) == "table" and next(_G.CaprimedinaGatherDB.nodes) ~= nil then
        moved = moved + MigrateFlatTableIntoBucket(ds, _G.CaprimedinaGatherDB)
        _G.CaprimedinaGatherDB.nodes = nil
        _G.CaprimedinaGatherDB.zoneScale = nil
        _G.CaprimedinaGatherDB.iconCache = nil
        _G.CaprimedinaGatherDB.dataVersion = nil
    end

    -- Migracion unica de CaprimedinaUIDB.gatherDB plano antiguo
    if not prefs._migratedToRealm then
        if type(prefs.nodes) == "table" and next(prefs.nodes) ~= nil then
            moved = moved + MigrateFlatTableIntoBucket(ds, prefs)
        end
        if IsSharedDBActive() and type(prefs.realms) == "table" then
            for rk, rstore in pairs(prefs.realms) do
                if type(rstore) == "table" then
                    local dstRealm = EnsureRealmBucket(_G.CaprimedinaGatherDB, rk, rstore.label or rk)
                    moved = moved + MigrateFlatTableIntoBucket(dstRealm, rstore)
                end
            end
            prefs.realms = nil
        end
        prefs.nodes = {}
        prefs.zoneScale = {}
        prefs.iconCache = {}
        prefs._migratedToShared = true
        prefs._migratedToRealm = true
    elseif IsSharedDBActive() and type(prefs.realms) == "table" and next(prefs.realms) ~= nil then
        for rk, rstore in pairs(prefs.realms) do
            if type(rstore) == "table" then
                local dstRealm = EnsureRealmBucket(_G.CaprimedinaGatherDB, rk, rstore.label or rk)
                moved = moved + MigrateFlatTableIntoBucket(dstRealm, rstore)
            end
        end
        prefs.realms = nil
    end

    if moved > 0 then
        Print(string.format("Migrados %d marcadores locales al servidor [%s].", moved, rlabel))
    end
    return moved
end

local function ImportSharedSeedData(force)
    local seed = _G.CaprimedinaUI_Data
    if type(seed) ~= "table" or type(seed.realms) ~= "table" then
        if force then
            Print("No se detectó CaprimedinaUI_Data instalado.")
        end
        return 0
    end

    local rk, rlabel = GetCurrentRealmInfo()
    local ds = GetDataStore()
    local seedVer = tonumber(seed.version) or 0
    local appliedVer = tonumber(ds.dataVersion) or 0
    if not force and seedVer <= appliedVer then
        return 0
    end

    local realmSeed = seed.realms[rk]
    local added = 0
    if type(realmSeed) == "table" then
        MergeStoreMeta(ds, realmSeed)
        if type(realmSeed.nodes) == "table" then
            for zk, lista in pairs(realmSeed.nodes) do
                if type(lista) == "table" then
                    for _, node in ipairs(lista) do
                        if type(node) == "table" and MergeNodeEntry(ds, zk, node.t, node.x, node.y, node.n, node.i, node.c or 1, true) then
                            added = added + 1
                        end
                    end
                end
            end
        end
    end

    if seedVer > appliedVer then
        ds.dataVersion = seedVer
    end

    local _, total = CountStoreNodes(ds)
    if added > 0 then
        Print(string.format("Base [%s] v%d aplicada: +%d recursos nuevos (%d en total).", rlabel, seedVer, added, total))
    elseif force then
        if type(realmSeed) == "table" then
            Print(string.format("Base [%s] v%d al día (%d recursos en total).", rlabel, seedVer, total))
        else
            Print(string.format("Base v%d revisada: aún no hay recursos guardados para [%s].", seedVer, rlabel))
        end
    end
    lastMinimapZone = nil
    if ActualizarWorldMapPins then ActualizarWorldMapPins() end
    if ActualizarMinimapPins then ActualizarMinimapPins(true) end
    return added
end

local function RecordNode(tipo, nombre, icono)
    if not IsModuleEnabled() then return end
    if not TIPOS[tipo] then return end

    local zoneKey, x, y = CapturePlayerCoords()
    if not zoneKey or not x or not y then return end

    local ds = GetDataStore()
    MergeNodeEntry(ds, zoneKey, tipo, x, y, nombre, icono, 1, false)

    lastMinimapZone = nil
    if ActualizarWorldMapPins then ActualizarWorldMapPins() end
    if ActualizarMinimapPins then ActualizarMinimapPins(true) end
end

local function ExtractLootInfo(tipo, nodeName)
    local num = GetNumLootItems and GetNumLootItems() or 0
    local bestName, bestIcon, bestScore, bestIsSec = nil, nil, -9999, true

    for slot = 1, num do
        local tex, itemName, qty = GetLootSlotInfo(slot)
        if tex and itemName and itemName ~= "" and (qty or 0) > 0 then
            local link = GetLootSlotLink and GetLootSlotLink(slot) or nil
            local score, isSec = ScoreLootSlot(tipo, itemName, link, nodeName)
            if score > bestScore then
                bestScore = score
                bestName = itemName
                bestIcon = tex
                bestIsSec = isSec
            end
        end
    end

    if bestIsSec and (tipo == "MINING" or tipo == "HERB") then
        local ds = GetDataStore()
        local normKey = NormalizeNodeKey(tipo, nodeName)
        local cached = normKey and ds.iconCache[normKey]
        return nil, cached or nil
    end

    return bestName, bestIcon
end

-- Pool de pines para WorldMap
local function WorldPinOnEnter(self)
    if not self.nodeData then return end
    local d = self.nodeData
    local info = TIPOS[d.t] or TIPOS.MINING
    local owner = WorldMapTooltip or GameTooltip
    owner:SetOwner(self, "ANCHOR_RIGHT")
    owner:ClearLines()
    owner:AddLine(d.n or info.label, info.color[1], info.color[2], info.color[3])
    owner:AddLine(info.label, 0.90, 0.88, 0.82)
    owner:AddLine(string.format("Coordenadas: %.1f, %.1f", (d.x or 0) * 100, (d.y or 0) * 100), 0.78, 0.78, 0.78)
    if (d.c or 1) > 1 then
        owner:AddLine("Veces recogido: " .. d.c, 0.65, 0.92, 0.65)
    end
    owner:AddLine("Alt+Clic para eliminar marcador", 0.95, 0.48, 0.42)
    owner:Show()
end

local function WorldPinOnLeave()
    if WorldMapTooltip and WorldMapTooltip:IsShown() then
        WorldMapTooltip:Hide()
    end
    if GameTooltip and GameTooltip:IsShown() then
        GameTooltip:Hide()
    end
end

local function WorldPinOnClick(self, btn)
    if not self.nodeList or not self.nodeIndex then return end
    if (btn == "RightButton") or (IsAltKeyDown and IsAltKeyDown()) then
        table.remove(self.nodeList, self.nodeIndex)
        WorldPinOnLeave()
        lastMinimapZone = nil
        ActualizarWorldMapPins()
        ActualizarMinimapPins(true)
    end
end

local function ApplyCircularIcon(texObj, texPath)
    if not texObj or not texPath then return end
    if SetPortraitToTexture then
        SetPortraitToTexture(texObj, texPath)
        texObj:SetTexCoord(0, 1, 0, 1)
    else
        texObj:SetTexture(texPath)
        texObj:SetTexCoord(0.08, 0.92, 0.08, 0.92)
    end
end

local function ConfigureRoundPin(pin, sz, tipo, texPath)
    local info = TIPOS[tipo] or TIPOS.MINING
    if pin._sz ~= sz then
        pin._sz = sz
        pin:SetSize(sz, sz)
        if pin.glow then pin.glow:SetSize(sz * 1.65, sz * 1.65) end
        if pin.icon then pin.icon:SetSize(math.max(4, sz - 4), math.max(4, sz - 4)) end
        if pin.ring then pin.ring:SetSize(sz + 2, sz + 2) end
    end
    if pin._tipo ~= tipo then
        pin._tipo = tipo
        local c = info.color
        if pin.glow then pin.glow:SetVertexColor(c[1], c[2], c[3], 0.34) end
        if pin.border then pin.border:SetVertexColor(c[1], c[2], c[3], 0.95) end
        if pin.ring then pin.ring:SetVertexColor(c[1], c[2], c[3], 1) end
    end
    if pin._tex ~= texPath then
        pin._tex = texPath
        ApplyCircularIcon(pin.icon, texPath)
    end
end

local function GetWorldPin(idx)
    local p = worldPins[idx]
    if p then return p end

    local parent = WorldMapDetailFrame or WorldMapButton or WorldMapFrame
    p = CreateFrame("Button", "CapriGatherWorldPin" .. idx, parent)
    p:SetFrameStrata("FULLSCREEN")
    p:SetFrameLevel((parent and parent:GetFrameLevel() or 5) + 25)
    p:RegisterForClicks("LeftButtonUp", "RightButtonUp")

    p.glow = p:CreateTexture(nil, "BACKGROUND")
    p.glow:SetPoint("CENTER", 0, 0)
    p.glow:SetTexture(TEX_GLOW)

    p.border = p:CreateTexture(nil, "BORDER")
    p.border:SetAllPoints()
    p.border:SetTexture(TEX_DISC)

    p.icon = p:CreateTexture(nil, "ARTWORK")
    p.icon:SetPoint("CENTER", 0, 0)

    p.ring = p:CreateTexture(nil, "OVERLAY")
    p.ring:SetPoint("CENTER", 0, 0)
    p.ring:SetTexture(TEX_RING)

    p:SetScript("OnEnter", WorldPinOnEnter)
    p:SetScript("OnLeave", WorldPinOnLeave)
    p:SetScript("OnClick", WorldPinOnClick)

    worldPins[idx] = p
    return p
end

local function EnsureMinimapOverlay()
    if minimapOverlay or not Minimap then return minimapOverlay end
    minimapOverlay = CreateFrame("Frame", "CapriGatherMinimapOverlay", Minimap)
    minimapOverlay:SetAllPoints(Minimap)
    minimapOverlay:SetFrameStrata("HIGH")
    minimapOverlay:SetFrameLevel((Minimap:GetFrameLevel() or 2) + 8)
    minimapOverlay:EnableMouse(false)
    return minimapOverlay
end

local function ConfigureMinimapRingPin(pin, sz, tipo)
    local ringSz = sz + 5
    if pin._sz ~= sz then
        pin._sz = sz
        pin:SetSize(sz, sz)
        if pin.ring then pin.ring:SetSize(ringSz, ringSz) end
    end
    if pin._tipo ~= tipo then
        pin._tipo = tipo
        if pin.ring then pin.ring:SetVertexColor(1.00, 0.06, 0.06, 1) end
    end
end

local function GetMinimapPin(idx)
    local p = minimapPins[idx]
    if p then return p end

    local parent = EnsureMinimapOverlay() or Minimap
    p = CreateFrame("Frame", "CapriGatherMinimapPin" .. idx, parent)
    p:EnableMouse(false)

    p.ring = p:CreateTexture(nil, "OVERLAY")
    p.ring:SetPoint("CENTER", 0, 0)
    p.ring:SetTexture(TEX_MINIMAP_RING)
    p.ring:SetVertexColor(1.00, 0.06, 0.06, 1)

    minimapPins[idx] = p
    return p
end

local function UpdateWorldFilterBar()
    if not worldBar then return end
    if not IsModuleEnabled() then
        worldBar:Hide()
        return
    end
    worldBar:Show()
    local g = EnsureDB()

    for _, item in ipairs(filterButtons) do
        local activo = g[item.key]
        if activo then
            item.btn:SetBackdropColor(0.22, 0.17, 0.09, 1)
            item.btn:SetBackdropBorderColor(item.col[1], item.col[2], item.col[3], 1)
            item.btn.txt:SetTextColor(1, 0.94, 0.78)
        else
            item.btn:SetBackdropColor(0.11, 0.11, 0.12, 1)
            item.btn:SetBackdropBorderColor(0.36, 0.35, 0.34, 1)
            item.btn.txt:SetTextColor(0.55, 0.55, 0.55)
        end
    end
end

local function CreateWorldFilterBar()
    if worldBar or not WorldMapDetailFrame then return end

    worldBar = CreateFrame("Frame", "CapriGatherWorldBar", WorldMapDetailFrame)
    worldBar:SetSize(332, 28)
    worldBar:SetPoint("BOTTOMLEFT", WorldMapDetailFrame, "BOTTOMLEFT", 10, 10)
    worldBar:SetFrameStrata("FULLSCREEN")
    worldBar:SetFrameLevel(WorldMapDetailFrame:GetFrameLevel() + 30)
    worldBar:SetBackdrop({
        bgFile   = "Interface\\Buttons\\WHITE8X8",
        edgeFile = "Interface\\Buttons\\WHITE8X8",
        edgeSize = 1,
        insets   = { left = 1, right = 1, top = 1, bottom = 1 },
    })
    worldBar:SetBackdropColor(0.07, 0.07, 0.07, 1)
    worldBar:SetBackdropBorderColor(0.76, 0.62, 0.28, 1)

    local defs = {
        { label = "Menas",    key = "showMining",  col = TIPOS.MINING.color, w = 74 },
        { label = "Plantas",  key = "showHerbs",   col = TIPOS.HERB.color,   w = 78 },
        { label = "Peces",    key = "showFish",    col = TIPOS.FISH.color,   w = 70 },
        { label = "Minimapa", key = "showMinimap", col = { 0.90, 0.76, 0.36 }, w = 88 },
    }

    local xOff = 6
    for _, def in ipairs(defs) do
        local b = CreateFrame("Button", nil, worldBar)
        b:SetSize(def.w, 20)
        b:SetPoint("LEFT", xOff, 0)
        b:SetBackdrop({
            bgFile   = "Interface\\Buttons\\WHITE8X8",
            edgeFile = "Interface\\Buttons\\WHITE8X8",
            edgeSize = 1,
            insets   = { left = 1, right = 1, top = 1, bottom = 1 },
        })

        local dot = b:CreateTexture(nil, "ARTWORK")
        dot:SetSize(9, 9)
        dot:SetPoint("LEFT", 5, 0)
        dot:SetTexture(TEX_DISC)
        dot:SetVertexColor(def.col[1], def.col[2], def.col[3], 1)

        local txt = b:CreateFontString(nil, "OVERLAY")
        txt:SetFont("Fonts\\FRIZQT__.TTF", 10, "OUTLINE")
        txt:SetPoint("LEFT", dot, "RIGHT", 4, 0)
        txt:SetText(def.label)
        b.txt = txt

        b:SetScript("OnClick", function()
            local g = EnsureDB()
            g[def.key] = not g[def.key]
            UpdateWorldFilterBar()
            ActualizarWorldMapPins()
            ActualizarMinimapPins(true)
        end)

        filterButtons[#filterButtons + 1] = { btn = b, key = def.key, col = def.col }
        xOff = xOff + def.w + 4
    end

    UpdateWorldFilterBar()
end

ActualizarWorldMapPins = function()
    local used = 0
    if IsModuleEnabled() and WorldMapFrame and WorldMapFrame:IsVisible() and WorldMapDetailFrame then
        CreateWorldFilterBar()
        UpdateWorldFilterBar()

        local g = EnsureDB()
        local ds = GetDataStore()
        local mapZone = GetCurrentMapZone and GetCurrentMapZone() or 0
        if g.showWorldMap and mapZone > 0 then
            local zoneKey = GetMapZoneKeyFromCurrentMap()
            local lista = zoneKey and ds.nodes[zoneKey]
            if type(lista) == "table" and #lista > 0 then
                local mapW = WorldMapDetailFrame:GetWidth() or 1002
                local mapH = WorldMapDetailFrame:GetHeight() or 668
                local sz = g.worldPinSize or 18

                for idx, node in ipairs(lista) do
                    local info = TIPOS[node.t]
                    if info and g[info.dbKey] then
                        used = used + 1
                        local pin = GetWorldPin(used)
                        local iconTex = node.i or info.icon
                        if iconTex == info.icon then
                            local nk = NormalizeNodeKey(node.t, node.n)
                            if nk and ds.iconCache[nk] then
                                iconTex = ds.iconCache[nk]
                                node.i = iconTex
                            end
                        end
                        ConfigureRoundPin(pin, sz, node.t, iconTex)
                        local wx = math.floor((node.x or 0) * mapW + 0.5)
                        local wy = -math.floor((node.y or 0) * mapH + 0.5)
                        if pin._wx ~= wx or pin._wy ~= wy then
                            pin._wx = wx
                            pin._wy = wy
                            pin:SetPoint("CENTER", WorldMapDetailFrame, "TOPLEFT", wx, wy)
                        end
                        pin.nodeData = node
                        pin.nodeList = lista
                        pin.nodeIndex = idx
                        if not pin:IsShown() then pin:Show() end
                    end
                end
            end
        end
    end

    for i = used + 1, #worldPins do
        if worldPins[i]:IsShown() then
            worldPins[i]:Hide()
        end
    end
end

ActualizarMinimapPins = function(forzar)
    local used = 0
    if IsModuleEnabled() and Minimap and Minimap:IsVisible() then
        local overlay = EnsureMinimapOverlay()
        local g = EnsureDB()
        if g.showMinimap and overlay then
            local px, py = GetPlayerMapPosition and GetPlayerMapPosition("player")
            local zoneKey = GetMapZoneKeyFromCurrentMap()
            -- Si el WorldMap está abierto, capturar coordenadas sin mover la vista del usuario
            if WorldMapFrame and WorldMapFrame:IsVisible() then
                zoneKey, px, py = CapturePlayerCoords()
            elseif (not px or not py or (px == 0 and py == 0)) and SetMapToCurrentZone then
                local ahora = GetTime()
                if (ahora - lastResetMapAttempt) >= 1.5 then
                    lastResetMapAttempt = ahora
                    inInternalMapRead = true
                    SetMapToCurrentZone()
                    inInternalMapRead = false
                    px, py = GetPlayerMapPosition("player")
                    zoneKey = GetMapZoneKeyFromCurrentMap()
                    if px and py and (px ~= 0 or py ~= 0) then
                        lastResetMapAttempt = 0
                    end
                end
            else
                lastResetMapAttempt = 0
            end

            if px and py and (px ~= 0 or py ~= 0) and zoneKey then
                local zoom = Minimap:GetZoom() or 0
                local indoor = (IsIndoors and IsIndoors()) and true or false
                local rot = (GetCVar and GetCVar("rotateMinimap") == "1")
                local facing = (rot and GetPlayerFacing and GetPlayerFacing()) or 0

                if not forzar
                    and lastMinimapX == px and lastMinimapY == py
                    and lastMinimapZone == zoneKey and lastMinimapZoom == zoom
                    and lastMinimapIndoor == indoor and lastMinimapFacing == facing then
                    return
                end

                lastMinimapX = px
                lastMinimapY = py
                lastMinimapZone = zoneKey
                lastMinimapZoom = zoom
                lastMinimapIndoor = indoor
                lastMinimapFacing = facing

                local ds = GetDataStore()
                local lista = ds.nodes[zoneKey]
                if type(lista) == "table" and #lista > 0 then
                    local radiusYards = (indoor and MINIMAP_RADIUS_INDOOR[zoom] or MINIMAP_RADIUS_OUTDOOR[zoom]) or 166.67
                    local mapPxRadius = (Minimap:GetWidth() or 140) * 0.5
                    local maxShowRadius = mapPxRadius - 4
                    local pxPerYard = mapPxRadius / radiusYards
                    local zoneW, zoneH = GetZoneScale(zoneKey)
                    local sz = g.minimapPinSize or 14

                    local cosF, sinF = 1, 0
                    if rot and facing ~= 0 then
                        cosF = math.cos(facing)
                        sinF = math.sin(facing)
                    end

                    for _, node in ipairs(lista) do
                        local info = TIPOS[node.t]
                        if info and g[info.dbKey] then
                            local dxYards = ((node.x or 0) - px) * zoneW
                            local dyYards = (py - (node.y or 0)) * zoneH

                            local rx, ry
                            if rot and facing ~= 0 then
                                rx = dxYards * cosF + dyYards * sinF
                                ry = -dxYards * sinF + dyYards * cosF
                            else
                                rx = dxYards
                                ry = dyYards
                            end

                            local rawOx = rx * pxPerYard
                            local rawOy = ry * pxPerYard
                            if (rawOx * rawOx + rawOy * rawOy) <= (maxShowRadius * maxShowRadius) then
                                used = used + 1
                                local pin = GetMinimapPin(used)
                                ConfigureMinimapRingPin(pin, sz, node.t)
                                local ox = math.floor(rawOx + 0.5)
                                local oy = math.floor(rawOy + 0.5)
                                if pin._ox ~= ox or pin._oy ~= oy then
                                    pin._ox = ox
                                    pin._oy = oy
                                    pin:SetPoint("CENTER", overlay, "CENTER", ox, oy)
                                end
                                if not pin:IsShown() then pin:Show() end
                            end
                        end
                    end
                end
            end
        end
    end

    for i = used + 1, #minimapPins do
        if minimapPins[i]:IsShown() then
            minimapPins[i]:Hide()
        end
    end
end

-- Auto-calibración silenciosa de tamaño de zona usando velocidad real del jugador
local function CalibrarEscalaZona(ahora)
    if not IsModuleEnabled() or not GetPlayerMapPosition or not GetUnitSpeed then return end
    if WorldMapFrame and WorldMapFrame:IsVisible() then return end
    if UnitOnTaxi and UnitOnTaxi("player") then calPrevX = nil return end
    if IsFalling and IsFalling() then calPrevX = nil return end

    local speed = GetUnitSpeed("player") or 0
    if speed <= 0.1 then
        calPrevX = nil
        return
    end

    local zoneKey = GetMapZoneKeyFromCurrentMap()
    local x, y = GetPlayerMapPosition("player")
    if not zoneKey or not x or not y or (x == 0 and y == 0) then
        calPrevX = nil
        return
    end

    if not calPrevX or calPrevZone ~= zoneKey then
        calPrevX, calPrevY, calPrevT, calPrevZone = x, y, ahora, zoneKey
        return
    end

    local dt = ahora - calPrevT
    if dt < 0.75 then return end

    local dx = x - calPrevX
    local dy = (y - calPrevY) * ASPECT_Y
    local normDist = math.sqrt(dx * dx + dy * dy)
    if normDist < 0.0022 then
        if dt > 2.5 then
            calPrevX, calPrevY, calPrevT = x, y, ahora
        end
        return
    end

    local estW = (speed * dt) / normDist
    calPrevX, calPrevY, calPrevT = x, y, ahora

    if estW > 250 and estW < 25000 then
        local ds = GetDataStore()
        local sc = ds.zoneScale[zoneKey]
        if not sc then
            ds.zoneScale[zoneKey] = { w = math.floor(estW + 0.5), n = 1 }
            lastMinimapZone = nil
        else
            local diffRatio = math.abs(estW - sc.w) / sc.w
            if diffRatio < 0.45 then
                local weight = math.min(sc.n or 1, 10)
                sc.w = math.floor(((sc.w * weight + estW) / (weight + 1)) + 0.5)
                sc.n = weight + 1
            end
        end
    end
end

local evFrame = CreateFrame("Frame", "CapriGatherFrame")
evFrame:RegisterEvent("PLAYER_LOGIN")
evFrame:RegisterEvent("PLAYER_ENTERING_WORLD")
evFrame:RegisterEvent("ZONE_CHANGED_NEW_AREA")
evFrame:RegisterEvent("MINIMAP_UPDATE_ZOOM")
evFrame:RegisterEvent("WORLD_MAP_UPDATE")
evFrame:RegisterEvent("UNIT_SPELLCAST_SENT")
evFrame:RegisterEvent("UNIT_SPELLCAST_SUCCEEDED")
evFrame:RegisterEvent("LOOT_OPENED")
evFrame:RegisterEvent("CHAT_MSG_LOOT")

local elapsedAccum = 0
local calAccum = 0

evFrame:SetScript("OnUpdate", function(_, dt)
    if not IsModuleEnabled() then return end

    -- Si un hechizo de minería/herboristería terminó con éxito pero no abrió loot en 0.45s, registrar igual
    if pendingGather and pendingGather.confirmed and not pendingGather.recorded then
        if (GetTime() - pendingGather.confirmedAt) >= 0.45 then
            pendingGather.recorded = true
            RecordNode(pendingGather.tipo, pendingGather.nombre, pendingGather.icono)
            pendingGather = nil
        end
    end

    elapsedAccum = elapsedAccum + (dt or 0)
    if elapsedAccum >= 0.08 then
        elapsedAccum = 0
        ActualizarMinimapPins(false)
    end

    calAccum = calAccum + (dt or 0)
    if calAccum >= 0.25 then
        calAccum = 0
        CalibrarEscalaZona(GetTime())
    end
end)

evFrame:SetScript("OnEvent", function(_, event, arg1, arg2, arg3, arg4)
    if event == "PLAYER_LOGIN" then
        EnsureDB()
        MigrateLegacyNodesIfNeeded()
        ImportSharedSeedData(false)
        CleanLegacyIcons()
        if SetMapToCurrentZone then SetMapToCurrentZone() end
        if WorldMapFrame and WorldMapFrame.HookScript and not WorldMapFrame._capriGatherHooked then
            WorldMapFrame._capriGatherHooked = true
            WorldMapFrame:HookScript("OnShow", function()
                ActualizarWorldMapPins()
            end)
            WorldMapFrame:HookScript("OnHide", function()
                if SetMapToCurrentZone then SetMapToCurrentZone() end
                lastMinimapZone = nil
                ActualizarMinimapPins(true)
            end)
        end
        ActualizarMinimapPins(true)
        return
    end

    if not IsModuleEnabled() then return end

    if event == "PLAYER_ENTERING_WORLD" or event == "ZONE_CHANGED_NEW_AREA" or event == "MINIMAP_UPDATE_ZOOM" then
        if not (WorldMapFrame and WorldMapFrame:IsVisible()) and SetMapToCurrentZone then
            SetMapToCurrentZone()
        end
        lastMinimapZone = nil
        calPrevX = nil
        ActualizarMinimapPins(true)
        if WorldMapFrame and WorldMapFrame:IsVisible() then
            ActualizarWorldMapPins()
        end
        return
    end

    if event == "WORLD_MAP_UPDATE" then
        if inInternalMapRead then return end
        if WorldMapFrame and WorldMapFrame:IsVisible() then
            ActualizarWorldMapPins()
        end
        return
    end

    if event == "UNIT_SPELLCAST_SENT" then
        if arg1 ~= "player" then return end
        local tipo = MatchSpellCategory(arg2)
        if not tipo then return end

        local targetName = (arg4 and arg4 ~= "") and arg4 or nil
        if tipo == "FISH" then
            local tip = GetTooltipTitle()
            if IsPoolName(tip) then
                lastFishPoolHint = { nombre = tip, ts = GetTime() }
            elseif lastFishPoolHint and (GetTime() - lastFishPoolHint.ts) > 25 then
                lastFishPoolHint = nil
            end
            pendingGather = {
                tipo = "FISH",
                nombre = (lastFishPoolHint and lastFishPoolHint.nombre) or targetName,
                ts = GetTime(),
                confirmed = false,
            }
        else
            if not targetName then
                local tip = GetTooltipTitle()
                if tip and tip ~= "" then targetName = tip end
            end
            pendingGather = {
                tipo = tipo,
                nombre = targetName,
                ts = GetTime(),
                confirmed = false,
            }
        end
        return
    end

    if event == "UNIT_SPELLCAST_SUCCEEDED" then
        if arg1 ~= "player" then return end
        local tipo = MatchSpellCategory(arg2)
        if not tipo then return end

        if tipo == "FISH" then
            -- En pesca, el cast exitoso abre ventana de botín si picó
            lastLootFallbackTS = GetTime()
            return
        end

        if pendingGather and pendingGather.tipo == tipo and (GetTime() - pendingGather.ts) <= 12 then
            pendingGather.confirmed = true
            pendingGather.confirmedAt = GetTime()
        else
            local tip = GetTooltipTitle()
            pendingGather = {
                tipo = tipo,
                nombre = tip,
                ts = GetTime(),
                confirmed = true,
                confirmedAt = GetTime(),
            }
        end
        return
    end

    if event == "LOOT_OPENED" then
        if IsFishingLoot and IsFishingLoot() then
            local hintName = (lastFishPoolHint and (GetTime() - lastFishPoolHint.ts) <= 25 and lastFishPoolHint.nombre)
                or (pendingGather and pendingGather.tipo == "FISH" and pendingGather.nombre)
            local itemName, itemIcon = ExtractLootInfo("FISH", hintName)
            local nombreNodo = hintName or itemName
            if nombreNodo or itemIcon then
                RecordNode("FISH", nombreNodo, itemIcon)
                lastLootFallbackTS = 0
                lastFishPoolHint = nil
            end
            pendingGather = nil
            return
        end

        if pendingGather and (pendingGather.tipo == "MINING" or pendingGather.tipo == "HERB") and (GetTime() - pendingGather.ts) <= 12 then
            local itemName, itemIcon = ExtractLootInfo(pendingGather.tipo, pendingGather.nombre)
            local nombreNodo = pendingGather.nombre or itemName
            pendingGather.recorded = true
            RecordNode(pendingGather.tipo, nombreNodo, itemIcon)
            pendingGather = nil
        end
        return
    end

    if event == "CHAT_MSG_LOOT" and arg1 then
        if lastLootFallbackTS > 0 and (GetTime() - lastLootFallbackTS) <= 1.8 then
            local itemLink = string.match(arg1, "(|c%x+|Hitem:.-|h%[.-%]|h|r)")
            if itemLink then
                local itemName, _, _, _, _, _, _, _, _, itemIcon = GetItemInfo(itemLink)
                local nombreNodo = (lastFishPoolHint and (GetTime() - lastFishPoolHint.ts) <= 25 and lastFishPoolHint.nombre) or itemName
                RecordNode("FISH", nombreNodo, itemIcon)
                lastLootFallbackTS = 0
                lastFishPoolHint = nil
                pendingGather = nil
            end
        end
    end
end)

function C.RecolectarRefrescar()
    lastMinimapZone = nil
    ActualizarWorldMapPins()
    ActualizarMinimapPins(true)
end

function C.RecolectarAplicar()
    if IsModuleEnabled() then
        if SetMapToCurrentZone and not (WorldMapFrame and WorldMapFrame:IsVisible()) then
            SetMapToCurrentZone()
        end
    end
    UpdateWorldFilterBar()
    C.RecolectarRefrescar()
end

-- Comandos de barra: /recolectar, /gather, /gathermate
SLASH_CAPRIGATHER1 = "/recolectar"
SLASH_CAPRIGATHER2 = "/gather"
SLASH_CAPRIGATHER3 = "/gathermate"
SlashCmdList["CAPRIGATHER"] = function(msg)
    local cmd = string.lower(string.gsub(msg or "", "^%s*(.-)%s*$", "%1"))
    local g = EnsureDB()
    local ds = GetDataStore()

    if cmd == "on" then
        CaprimedinaUIDB.enableGather = true
        C.RecolectarAplicar()
        Print("Marcadores de recolección activados.")
    elseif cmd == "off" then
        CaprimedinaUIDB.enableGather = false
        C.RecolectarAplicar()
        Print("Marcadores de recolección desactivados.")
    elseif cmd == "menas" or cmd == "mineria" then
        g.showMining = not g.showMining
        C.RecolectarAplicar()
        Print("Menas: " .. (g.showMining and "visibles" or "ocultas"))
    elseif cmd == "plantas" or cmd == "hierbas" then
        g.showHerbs = not g.showHerbs
        C.RecolectarAplicar()
        Print("Plantas: " .. (g.showHerbs and "visibles" or "ocultas"))
    elseif cmd == "peces" or cmd == "pesca" then
        g.showFish = not g.showFish
        C.RecolectarAplicar()
        Print("Peces: " .. (g.showFish and "visibles" or "ocultos"))
    elseif cmd == "minimapa" then
        g.showMinimap = not g.showMinimap
        C.RecolectarAplicar()
        Print("Minimapa: " .. (g.showMinimap and "visible" or "oculto"))
    elseif cmd == "mapa" then
        g.showWorldMap = not g.showWorldMap
        C.RecolectarAplicar()
        Print("Mapa del mundo: " .. (g.showWorldMap and "visible" or "oculto"))
    elseif cmd == "importar" or cmd == "actualizar" then
        ImportSharedSeedData(true)
    elseif cmd == "db" or cmd == "estado" then
        local _, rlabel = GetCurrentRealmInfo()
        local totalZonas, totalNodos = CountStoreNodes(ds)
        local seed = _G.CaprimedinaUI_Data
        local seedVer = (type(seed) == "table" and tonumber(seed.version)) or 0
        local seedRealms = 0
        if type(seed) == "table" and type(seed.realms) == "table" then
            for _ in pairs(seed.realms) do seedRealms = seedRealms + 1 end
        end
        Print(string.format("Servidor: %s · Almacén: %s · v%d (archivo v%d, %d serv.) · %d nodos en %d zonas.",
            rlabel,
            IsSharedDBActive() and "CaprimedinaUI_Data" or "Local (CaprimedinaUI)",
            tonumber(ds.dataVersion) or 0, seedVer, seedRealms, totalNodos, totalZonas))
    elseif cmd == "limpiar zona" then
        local zoneKey = CapturePlayerCoords()
        if zoneKey and ds.nodes[zoneKey] then
            ds.nodes[zoneKey] = nil
            C.RecolectarRefrescar()
            Print("Marcadores de la zona actual eliminados.")
        else
            Print("No hay marcadores guardados en esta zona.")
        end
    elseif cmd == "limpiar todo" then
        local ahora = GetTime()
        if (ahora - confirmClearAllAt) <= 10 then
            ds.nodes = {}
            confirmClearAllAt = 0
            C.RecolectarRefrescar()
            Print("Todos los marcadores de recolección fueron eliminados.")
        else
            confirmClearAllAt = ahora
            Print("Escribe |cffffcc44/recolectar limpiar todo|r otra vez en 10s para confirmar.")
        end
    else
        local totalZonas, totalNodos = CountStoreNodes(ds)
        Print(string.format("Recolección (%s) · %d marcadores en %d zonas.",
            IsModuleEnabled() and "activo" or "apagado", totalNodos, totalZonas))
        Print("Uso: /recolectar [on|off|menas|plantas|peces|minimapa|mapa|importar|db|limpiar zona|limpiar todo]")
    end
end
