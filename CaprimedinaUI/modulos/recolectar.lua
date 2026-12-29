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

local DEFAULT_RESPAWN_SEC = {
    MINING = 900,
    HERB   = 900,
    FISH   = 1200,
}
local RESPAWN_MIN_SEC = 60
local RESPAWN_MAX_SEC = 7200
local RECENT_GATHER_SHOW_SEC = 21600

local function NowEpoch()
    return (type(time) == "function" and time()) or 0
end

local function FormatDuration(sec)
    sec = math.floor(tonumber(sec) or 0)
    if sec < 0 then sec = 0 end
    if sec < 60 then
        return sec .. " s"
    end
    local mins = math.floor(sec / 60)
    local remS = sec % 60
    if mins < 60 then
        if remS >= 10 and mins < 10 then
            return string.format("%d min %d s", mins, remS)
        end
        return mins .. " min"
    end
    local hrs = math.floor(mins / 60)
    local remM = mins % 60
    if remM > 0 then
        return string.format("%d h %d min", hrs, remM)
    end
    return hrs .. " h"
end

local SPELL_MINING = (GetSpellInfo and GetSpellInfo(2575)) or "Minería"
local SPELL_HERB   = (GetSpellInfo and GetSpellInfo(2366)) or "Recolectar hierbas"
local SPELL_FISH   = (GetSpellInfo and GetSpellInfo(7620)) or "Pesca"
local SPELL_TRACK_MINING = GetSpellInfo and GetSpellInfo(2580) or nil
local SPELL_TRACK_HERB   = GetSpellInfo and GetSpellInfo(2383) or nil
local SPELL_TRACK_FISH   = GetSpellInfo and GetSpellInfo(43308) or nil
local SPELL_SMELTING     = GetSpellInfo and GetSpellInfo(2656) or nil

local profFilterApplied = false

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
    if type(b.respawnStats) ~= "table" then b.respawnStats = {} end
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
    if C then C._CapriMapInternalRead = true end
    if SetMapToCurrentZone then
        SetMapToCurrentZone()
    end

    local x, y = GetPlayerMapPosition("player")
    local zoneKey = GetMapZoneKeyFromCurrentMap()

    if mapVisible then
        if prevZone and prevZone > 0 and prevArea and prevArea > 0 and SetMapByID then
            SetMapByID(prevArea)
        elseif prevCont ~= nil and SetMapZoom then
            if prevZone and prevZone > 0 then
                SetMapZoom(prevCont, prevZone)
            else
                SetMapZoom(prevCont)
            end
        end
    end
    if C then C._CapriMapInternalRead = false end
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
    local thresh = math.max(0.0012, math.min(0.010, 6 / w))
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

local function IsIgnoredGatherSpell(spellName, low)
    if (SPELL_TRACK_MINING and spellName == SPELL_TRACK_MINING)
        or (SPELL_TRACK_HERB and spellName == SPELL_TRACK_HERB)
        or (SPELL_TRACK_FISH and spellName == SPELL_TRACK_FISH)
        or (SPELL_SMELTING and spellName == SPELL_SMELTING) then
        return true
    end
    return string.find(low, "buscar", 1, true)
        or string.find(low, "find ", 1, true)
        or string.find(low, "rastrear", 1, true)
        or string.find(low, "track ", 1, true)
        or string.find(low, "fundir", 1, true)
        or string.find(low, "smelt", 1, true)
        or string.find(low, "prospect", 1, true)
        or string.find(low, "moler", 1, true)
        or string.find(low, "mill", 1, true)
        or string.find(low, "desencant", 1, true)
        or string.find(low, "disenchant", 1, true)
end

local function MatchSpellCategory(spellName)
    if not spellName or spellName == "" then return nil end
    local low = string.lower(spellName)
    if IsIgnoredGatherSpell(spellName, low) then
        return nil
    end
    if spellName == SPELL_MINING then return "MINING" end
    if spellName == SPELL_HERB then return "HERB" end
    if spellName == SPELL_FISH then return "FISH" end

    if string.find(low, "recolectar hierb", 1, true) or string.find(low, "herb gathering", 1, true) then
        return "HERB"
    elseif string.find(low, "miner", 1, true) or string.find(low, "mining", 1, true) then
        return "MINING"
    elseif string.find(low, "pesca", 1, true) or string.find(low, "fishing", 1, true) then
        return "FISH"
    end
    return nil
end

local function DetectPlayerProfessions()
    if not GetNumSkillLines or not GetSkillLineInfo then
        return false, false, false, false
    end
    local num = GetNumSkillLines() or 0
    if num <= 0 then
        return false, false, false, false
    end
    local hasMining, hasHerb, hasFish = false, false, false
    for i = 1, num do
        local skillName, isHeader = GetSkillLineInfo(i)
        if skillName and not isHeader then
            local low = string.lower(skillName)
            if skillName == SPELL_MINING or string.find(low, "miner", 1, true) or string.find(low, "mining", 1, true) then
                hasMining = true
            elseif skillName == SPELL_HERB or string.find(low, "herborister", 1, true) or string.find(low, "herbalism", 1, true) then
                hasHerb = true
            elseif skillName == SPELL_FISH or string.find(low, "pesca", 1, true) or string.find(low, "fishing", 1, true) then
                hasFish = true
            end
        end
    end
    return (hasMining or hasHerb or hasFish), hasMining, hasHerb, hasFish
end

local function ApplyProfessionAutoFilter(force)
    if profFilterApplied and not force then return end
    local foundAny, hasMining, hasHerb, hasFish = DetectPlayerProfessions()
    if not foundAny then return end
    local g = EnsureDB()
    g.showMining = hasMining
    g.showHerbs = hasHerb
    g.showFish = hasFish
    profFilterApplied = true
    if ActualizarWorldMapPins then
        ActualizarWorldMapPins()
    end
    if ActualizarMinimapPins then
        ActualizarMinimapPins(true)
    end
end

local function NormalizeNodeKey(tipo, nombre)
    if not nombre or nombre == "" then return nil end
    local s = string.lower(nombre)
    -- Lua 5.1 string.lower no convierte vocales acentuadas ni Ñ en UTF-8
    s = string.gsub(s, "Á", "á")
    s = string.gsub(s, "É", "é")
    s = string.gsub(s, "Í", "í")
    s = string.gsub(s, "Ó", "ó")
    s = string.gsub(s, "Ú", "ú")
    s = string.gsub(s, "Ñ", "ñ")
    if tipo == "MINING" then
        s = string.gsub(s, "filón%s+de%s+", "")
        s = string.gsub(s, "filon%s+de%s+", "")
        s = string.gsub(s, "depósito%s+de%s+", "")
        s = string.gsub(s, "deposito%s+de%s+", "")
        s = string.gsub(s, "vet[ae]%s+de%s+", "")
        s = string.gsub(s, "mena%s+de%s+", "")
        s = string.gsub(s, "%s+enriquecido", "")
        s = string.gsub(s, "%s+enriquecida", "")
        s = string.gsub(s, "%s+pequeño", "")
        s = string.gsub(s, "%s+pequeña", "")
        s = string.gsub(s, "%s+pequeno", "")
        s = string.gsub(s, "%s+pequena", "")
        s = string.gsub(s, "%s+rico", "")
        s = string.gsub(s, "%s+rica", "")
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

local function UpdateRespawnStat(ds, normKey, rtSec, rnCount)
    if not ds or not normKey or type(rtSec) ~= "number" then return end
    if rtSec < RESPAWN_MIN_SEC or rtSec > RESPAWN_MAX_SEC then return end
    if type(ds.respawnStats) ~= "table" then ds.respawnStats = {} end
    local cur = ds.respawnStats[normKey]
    local nVal = (type(rnCount) == "number" and rnCount >= 1) and math.floor(rnCount) or 1
    if type(cur) ~= "table" then
        ds.respawnStats[normKey] = { min = math.floor(rtSec + 0.5), n = nVal }
    else
        if not cur.min or rtSec < cur.min then
            cur.min = math.floor(rtSec + 0.5)
        end
        cur.n = (cur.n or 0) + nVal
    end
end

local function GetRespawnEstimate(ds, node)
    if not node then return 900, "base", 0 end
    if type(node.rt) == "number" and node.rt >= RESPAWN_MIN_SEC and node.rt <= RESPAWN_MAX_SEC then
        return node.rt, "punto", (tonumber(node.rn) or 1)
    end
    local normKey = NormalizeNodeKey(node.t, node.n)
    if ds and type(ds.respawnStats) == "table" and normKey then
        local st = ds.respawnStats[normKey]
        if type(st) == "table" and type(st.min) == "number" and st.min >= RESPAWN_MIN_SEC and st.min <= RESPAWN_MAX_SEC then
            return st.min, "tipo", (tonumber(st.n) or 1)
        end
    end
    return DEFAULT_RESPAWN_SEC[node.t] or 900, "base", 0
end

local function MergeNodeEntry(ds, zoneKey, tipo, x, y, nombre, icono, count, useMaxCount, meta)
    if not ds or not zoneKey or not TIPOS[tipo] then return false, nil end
    if type(x) ~= "number" or type(y) ~= "number" or x <= 0 or y <= 0 or x > 1 or y > 1 then
        return false, nil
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
    local isGather = meta and meta.isGather == true
    local now = (meta and type(meta.now) == "number" and meta.now > 0) and meta.now or NowEpoch()
    local impRt = meta and tonumber(meta.rt) or nil
    local impRn = meta and tonumber(meta.rn) or nil
    local impLast = meta and tonumber(meta.last) or nil

    for _, node in ipairs(lista) do
        if node.t == tipo then
            local dx = (node.x or 0) - rx
            local dy = ((node.y or 0) - ry) * ASPECT_Y
            local distSq = dx * dx + dy * dy
            if distSq <= threshSq then
                local existingKey = NormalizeNodeKey(tipo, node.n)
                local isGenericExisting = (not node.n or node.n == TIPOS[tipo].label)
                local isGenericNew = (not cleanName or cleanName == TIPOS[tipo].label)
                local sameResource
                if tipo == "FISH" then
                    sameResource = (node.n == cleanName or IsPoolName(cleanName) or distSq <= (threshSq * 0.65))
                else
                    sameResource = (isGenericExisting or isGenericNew or existingKey == normKey)
                end

                if sameResource then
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

                    local learnedRt = nil
                    if isGather and now > 0 then
                        if type(node.last) == "number" and node.last > 0 then
                            local elapsed = now - node.last
                            if elapsed >= RESPAWN_MIN_SEC and elapsed <= RESPAWN_MAX_SEC then
                                local prevRt = node.rt
                                node.rn = (tonumber(node.rn) or 0) + 1
                                if not prevRt or elapsed < prevRt then
                                    node.rt = math.floor(elapsed + 0.5)
                                    learnedRt = node.rt
                                end
                                UpdateRespawnStat(ds, NormalizeNodeKey(tipo, node.n) or normKey, elapsed, 1)
                            end
                        end
                        node.last = now
                        return false, learnedRt, node
                    else
                        if impRt and impRt >= RESPAWN_MIN_SEC and impRt <= RESPAWN_MAX_SEC then
                            if not node.rt or impRt < node.rt then
                                node.rt = math.floor(impRt + 0.5)
                            end
                            UpdateRespawnStat(ds, NormalizeNodeKey(tipo, node.n) or normKey, impRt, impRn or 1)
                        end
                        if impRn and impRn > (tonumber(node.rn) or 0) then
                            node.rn = math.floor(impRn)
                        end
                        if impLast and impLast > (tonumber(node.last) or 0) then
                            node.last = math.floor(impLast)
                        end
                    end

                    return false, learnedRt
                end
            end
        end
    end

    local entry = {
        x = rx,
        y = ry,
        t = tipo,
        n = cleanName,
        i = cleanIcon,
        c = cVal,
    }
    if isGather and now > 0 then
        entry.last = now
    else
        if impRt and impRt >= RESPAWN_MIN_SEC and impRt <= RESPAWN_MAX_SEC then
            entry.rt = math.floor(impRt + 0.5)
            UpdateRespawnStat(ds, normKey, impRt, impRn or 1)
        end
        if impRn and impRn >= 1 then
            entry.rn = math.floor(impRn)
        end
        if impLast and impLast > 0 then
            entry.last = math.floor(impLast)
        end
    end
    lista[#lista + 1] = entry
    return true, nil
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
    if type(src.respawnStats) == "table" then
        if type(dst.respawnStats) ~= "table" then dst.respawnStats = {} end
        for k, st in pairs(src.respawnStats) do
            if type(k) == "string" and type(st) == "table" and type(st.min) == "number" then
                if st.min >= RESPAWN_MIN_SEC and st.min <= RESPAWN_MAX_SEC then
                    local cur = dst.respawnStats[k]
                    local nVal = tonumber(st.n) or 1
                    if type(cur) ~= "table" then
                        dst.respawnStats[k] = { min = math.floor(st.min + 0.5), n = nVal }
                    else
                        if not cur.min or st.min < cur.min then
                            cur.min = math.floor(st.min + 0.5)
                        end
                        if nVal > (cur.n or 0) then
                            cur.n = nVal
                        end
                    end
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
                    if type(node) == "table" and MergeNodeEntry(dst, zk, node.t, node.x, node.y, node.n, node.i, node.c or 1, true, { rt = node.rt, rn = node.rn, last = node.last }) then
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
                        if type(node) == "table" and MergeNodeEntry(ds, zk, node.t, node.x, node.y, node.n, node.i, node.c or 1, true, { rt = node.rt, rn = node.rn, last = node.last }) then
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
    local _, learnedRt, matchedNode = MergeNodeEntry(ds, zoneKey, tipo, x, y, nombre, icono, 1, false, { isGather = true, now = NowEpoch() })
    if learnedRt then
        Print(string.format("Reaparición medida para %s: ~%s. Contador reiniciado.", nombre or TIPOS[tipo].label, FormatDuration(learnedRt)))
    elseif matchedNode then
        local estSec = GetRespawnEstimate(ds, matchedNode)
        Print(string.format("Recogido %s. Próxima aprox. en ~%s.", matchedNode.n or nombre or TIPOS[tipo].label, FormatDuration(estSec)))
    end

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
local gatherTooltip = nil
local hoveredWorldPin = nil
local lastTipSec = -1
local mapHoverScanner = nil

local function GetWorldMapGatherTooltip()
    if gatherTooltip then return gatherTooltip end
    local tipParent = WorldMapFrame or WorldMapDetailFrame
    if tipParent then
        local ok, tt = pcall(CreateFrame, "GameTooltip", "CapriGatherMapTip", tipParent, "GameTooltipTemplate")
        if ok and tt and tt.AddLine then
            gatherTooltip = tt
            gatherTooltip:SetFrameStrata("TOOLTIP")
            if gatherTooltip.SetClampedToScreen then
                gatherTooltip:SetClampedToScreen(true)
            end
            return gatherTooltip
        end
    end
    return WorldMapTooltip or GameTooltip
end

local function GetWorldPinParent()
    if WorldMapPlayer and WorldMapPlayer.GetParent then
        local p = WorldMapPlayer:GetParent()
        if p then return p end
    end
    return WorldMapButton or WorldMapDetailFrame or WorldMapFrame
end

local function GetPlayerPinLayer()
    local ref = WorldMapPlayer or WorldMapButton or WorldMapDetailFrame or WorldMapFrame
    local st = (ref and ref.GetFrameStrata and ref:GetFrameStrata()) or "FULLSCREEN"
    local lv = (ref and ref.GetFrameLevel and ref:GetFrameLevel()) or 10
    return st, lv
end

local function SyncWorldBarLayer(pStrata, pLevel)
    if not worldBar then return end
    local barStrata = pStrata or "FULLSCREEN"
    local barLevel = math.min(96, math.max(10, (pLevel or 20) + 5))
    if worldBar:GetFrameStrata() ~= barStrata then
        worldBar:SetFrameStrata(barStrata)
    end
    if worldBar:GetFrameLevel() ~= barLevel then
        worldBar:SetFrameLevel(barLevel)
    end
    local btnLevel = math.min(100, barLevel + 3)
    for _, item in ipairs(filterButtons) do
        local b = item.btn
        if b then
            if b:GetFrameStrata() ~= barStrata then
                b:SetFrameStrata(barStrata)
            end
            if b:GetFrameLevel() ~= btnLevel then
                b:SetFrameLevel(btnLevel)
            end
        end
    end
end

local function ShowPinTooltip(pin)
    if not pin or not pin.nodeData then return end
    local d = pin.nodeData
    local info = TIPOS[d.t] or TIPOS.MINING
    local ds = GetDataStore()
    local owner = GetWorldMapGatherTooltip()
    if not owner then return end

    local now = NowEpoch()
    local samePin = (hoveredWorldPin == pin and owner:IsShown())
    if samePin and lastTipSec == now then
        return
    end

    if not samePin then
        owner:SetOwner(pin, "ANCHOR_RIGHT")
    end
    if owner.SetFrameStrata then
        owner:SetFrameStrata("TOOLTIP")
    end
    if owner.SetFrameLevel then
        local baseLv = (pin.GetFrameLevel and pin:GetFrameLevel()) or 20
        owner:SetFrameLevel(math.min(125, math.max(80, baseLv + 40)))
    end
    if owner.SetClampedToScreen then
        owner:SetClampedToScreen(true)
    end

    owner:ClearLines()
    owner:AddLine(d.n or info.label, info.color[1], info.color[2], info.color[3])
    owner:AddLine(info.label, 0.90, 0.88, 0.82)
    owner:AddLine(string.format("Coordenadas: %.1f, %.1f", (d.x or 0) * 100, (d.y or 0) * 100), 0.78, 0.78, 0.78)
    if (d.c or 1) > 1 then
        owner:AddLine("Veces recogido: " .. d.c, 0.65, 0.92, 0.65)
    end

    local estSec, estSrc = GetRespawnEstimate(ds, d)
    if type(d.last) == "number" and d.last > 0 and now >= d.last and (now - d.last) <= RECENT_GATHER_SHOW_SEC then
        local ago = now - d.last
        owner:AddLine("Recogido hace: " .. FormatDuration(ago), 0.78, 0.82, 0.90)
        local rem = estSec - ago
        if rem > 0 then
            owner:AddLine("Vuelve en: ~" .. FormatDuration(rem), 1.00, 0.82, 0.30)
        else
            owner:AddLine("Estado: Posiblemente disponible", 0.45, 0.95, 0.55)
        end
    end
    if estSrc == "punto" then
        owner:AddLine("Reaparición: ~" .. FormatDuration(estSec) .. " (medido aquí)", 0.55, 0.88, 1.00)
    elseif estSrc == "tipo" then
        owner:AddLine("Reaparición: ~" .. FormatDuration(estSec) .. " (est. mismo recurso)", 0.65, 0.85, 0.95)
    else
        owner:AddLine("Reaparición: ~" .. FormatDuration(estSec) .. " (est. base)", 0.68, 0.68, 0.68)
    end
    owner:Show()
    hoveredWorldPin = pin
    lastTipSec = now
end

local function HidePinTooltip()
    if gatherTooltip and gatherTooltip:IsShown() then
        gatherTooltip:Hide()
    end
    if WorldMapTooltip and WorldMapTooltip:IsShown() then
        if hoveredWorldPin and WorldMapTooltip:GetOwner() == hoveredWorldPin then
            WorldMapTooltip:Hide()
        end
    end
    if GameTooltip and GameTooltip:IsShown() and hoveredWorldPin and GameTooltip:GetOwner() == hoveredWorldPin then
        GameTooltip:Hide()
    end
    hoveredWorldPin = nil
    lastTipSec = -1
end

local function UpdateWorldPinHoverFromCursor()
    if not WorldMapFrame or not WorldMapFrame:IsVisible() or not WorldMapDetailFrame then
        if hoveredWorldPin then HidePinTooltip() end
        return
    end
    if not GetCursorPosition then return end
    local cx, cy = GetCursorPosition()

    local bestPin, bestDistSq = nil, 999999
    local mapScale = WorldMapDetailFrame:GetEffectiveScale() or 1
    if mapScale <= 0 then mapScale = 1 end
    local mapLeft = WorldMapDetailFrame:GetLeft()
    local mapTop = WorldMapDetailFrame:GetTop()
    local mapW = WorldMapDetailFrame:GetWidth()
    local mapH = WorldMapDetailFrame:GetHeight()

    for _, pin in ipairs(worldPins) do
        if pin:IsShown() and pin.nodeData then
            local pScale = (pin.GetEffectiveScale and pin:GetEffectiveScale()) or mapScale
            if pScale <= 0 then pScale = 1 end
            local px, py
            if pin.GetCenter then
                px, py = pin:GetCenter()
            end
            local dx, dy
            if px and py then
                dx = (cx / pScale) - px
                dy = (cy / pScale) - py
            elseif mapLeft and mapTop and mapW and mapH and pin._wx and pin._wy then
                dx = (cx / mapScale) - (mapLeft + pin._wx)
                dy = (cy / mapScale) - (mapTop + pin._wy)
            end
            if dx and dy then
                local r = math.max(12, (pin._sz or 18) * 0.65)
                local distSq = dx * dx + dy * dy
                if distSq <= (r * r) and distSq < bestDistSq then
                    bestDistSq = distSq
                    bestPin = pin
                end
            end
        end
    end

    if bestPin then
        ShowPinTooltip(bestPin)
    elseif hoveredWorldPin then
        HidePinTooltip()
    end
end

local function EnsureMapHoverScanner()
    if mapHoverScanner or not WorldMapFrame then return end
    mapHoverScanner = CreateFrame("Frame", "CapriGatherMapScanner", WorldMapFrame)
    mapHoverScanner:EnableMouse(false)
    local accum = 0
    mapHoverScanner:SetScript("OnUpdate", function(_, dt)
        if not IsModuleEnabled() then
            if hoveredWorldPin then HidePinTooltip() end
            return
        end
        accum = accum + (dt or 0)
        if accum < 0.05 then return end
        accum = 0
        UpdateWorldPinHoverFromCursor()
    end)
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

    local parent = GetWorldPinParent()
    p = CreateFrame("Frame", "CapriGatherWorldPin" .. idx, parent)
    p:EnableMouse(false)
    local pStrata, pLevel = GetPlayerPinLayer()
    p:SetFrameStrata(pStrata)
    p:SetFrameLevel(pLevel)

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
    local pStrata, pLevel = GetPlayerPinLayer()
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

    SyncWorldBarLayer(pStrata, pLevel)
    UpdateWorldFilterBar()
end

ActualizarWorldMapPins = function()
    local used = 0
    if IsModuleEnabled() and WorldMapFrame and WorldMapFrame:IsVisible() and WorldMapDetailFrame then
        EnsureMapHoverScanner()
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

                local pStrata, pLevel = GetPlayerPinLayer()
                SyncWorldBarLayer(pStrata, pLevel)

                for idx, node in ipairs(lista) do
                    local info = TIPOS[node.t]
                    if info and g[info.dbKey] then
                        used = used + 1
                        local pin = GetWorldPin(used)
                        if pin:GetFrameStrata() ~= pStrata then
                            pin:SetFrameStrata(pStrata)
                        end
                        if pin:GetFrameLevel() ~= pLevel then
                            pin:SetFrameLevel(pLevel)
                        end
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
            -- Mientras el mapa del mundo está abierto, no tocar SetMapToCurrentZone
            -- en cada tick de OnUpdate (eso hacía saltar y parpadear el mapa al alejar).
            if WorldMapFrame and WorldMapFrame:IsVisible() then
                return
            end
            if (not px or not py or (px == 0 and py == 0)) and SetMapToCurrentZone then
                local ahora = GetTime()
                if (ahora - lastResetMapAttempt) >= 1.5 then
                    lastResetMapAttempt = ahora
                    inInternalMapRead = true
                    if C then C._CapriMapInternalRead = true end
                    SetMapToCurrentZone()
                    if C then C._CapriMapInternalRead = false end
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
evFrame:RegisterEvent("SKILL_LINES_CHANGED")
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
    if elapsedAccum >= 0.15 then
        elapsedAccum = 0
        ActualizarMinimapPins(false)
        if hoveredWorldPin and not (WorldMapFrame and WorldMapFrame:IsVisible()) then
            HidePinTooltip()
        end
    end

    calAccum = calAccum + (dt or 0)
    if calAccum >= 0.50 then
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
        ApplyProfessionAutoFilter(false)
        if SetMapToCurrentZone then SetMapToCurrentZone() end
        if WorldMapFrame and WorldMapFrame.HookScript and not WorldMapFrame._capriGatherHooked then
            WorldMapFrame._capriGatherHooked = true
            EnsureMapHoverScanner()
            WorldMapFrame:HookScript("OnShow", function()
                EnsureMapHoverScanner()
                ActualizarWorldMapPins()
            end)
            WorldMapFrame:HookScript("OnHide", function()
                HidePinTooltip()
                if SetMapToCurrentZone then SetMapToCurrentZone() end
                lastMinimapZone = nil
                ActualizarMinimapPins(true)
            end)
        end
        ActualizarMinimapPins(true)
        return
    end

    if not IsModuleEnabled() then return end

    if event == "SKILL_LINES_CHANGED" then
        if not profFilterApplied then
            ApplyProfessionAutoFilter(false)
            UpdateWorldFilterBar()
        end
        return
    end

    if event == "PLAYER_ENTERING_WORLD" or event == "ZONE_CHANGED_NEW_AREA" or event == "MINIMAP_UPDATE_ZOOM" then
        if event == "PLAYER_ENTERING_WORLD" then
            ApplyProfessionAutoFilter(false)
        end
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
