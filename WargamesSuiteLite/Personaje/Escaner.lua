if WargamesSuiteLite.reposo then return end --[[
    Wargames Suite - GearScore Scanner: BonusScanner 2.0 (lector de estadísticas del equipo)
    Parte de BonusScanner Continued 5.3 (Crowley, Archarodim, jmsteele, Tristanian; edición UltimoWoW) y corrige:
      * los patrones en español estaban a medias (muchos seguían en inglés) y no coincidían en el cliente esES:
        ahora se construyen al cargar con los textos del propio cliente (ITEM_MOD_*, ITEM_SOCKET_BONUS, "Equipar:",
        resistencias...), así funciona igual en esES, esMX e inglés;
      * reconoce los textos de gemas y encantamientos con preposición ("+20 de fuerza", "+40 al aguante");
      * la marca de la línea de velocidad del arma se quedaba puesta y se saltaba la estadística siguiente;
      * contaba los engarces vacíos en un orden y GearScore los leía en otro;
      * variables globales sueltas (tmpText, nosetcheck...) y caché sin límite;
      * los bonus de ranura grises (no activos) no cuentan; los verdes sí.
    API: W.Escaner.Objeto(link) -> stats, info   ·   W.Escaner.Equipo(unidad) -> resumen
]]
local W = WGS
local T = W.GSTablas
local E = {}
W.Escaner = E
E.VERSION = "2.0"

local tip = CreateFrame("GameTooltip", "WGSEscanerTip", nil, "GameTooltipTemplate")
tip:SetOwner(WorldFrame, "ANCHOR_NONE")

-------------------------------------------------------------------------------
-- Patrones construidos con los textos del cliente
-------------------------------------------------------------------------------
local MOD = {   -- global ITEM_MOD_* -> clave
    STRENGTH = "STR", AGILITY = "AGI", STAMINA = "STA", INTELLECT = "INT", SPIRIT = "SPI",
    HIT_RATING = "TOHIT", HIT_MELEE_RATING = "TOHIT", HIT_SPELL_RATING = "TOHIT", HIT_RANGED_RATING = "RANGEDHIT",
    CRIT_RATING = "CRIT", CRIT_MELEE_RATING = "CRIT", CRIT_SPELL_RATING = "CRIT", CRIT_RANGED_RATING = "RANGEDCRIT",
    HASTE_RATING = "HASTE", HASTE_MELEE_RATING = "HASTE", HASTE_SPELL_RATING = "HASTE", HASTE_RANGED_RATING = "HASTE",
    EXPERTISE_RATING = "EXPERTISE", ARMOR_PENETRATION_RATING = "ARMORPEN", DEFENSE_SKILL_RATING = "DEFENSE",
    DODGE_RATING = "DODGE", PARRY_RATING = "PARRY", BLOCK_RATING = "BLOCK", BLOCK_VALUE = "BLOCKVALUE", RESILIENCE_RATING = "RESILIENCE",
    ATTACK_POWER = "ATTACKPOWER", RANGED_ATTACK_POWER = "RANGEDATTACKPOWER", FERAL_ATTACK_POWER = "ATTACKPOWERFERAL",
    SPELL_POWER = "SPELLPOW", SPELL_DAMAGE_DONE = "SPELLPOW", SPELL_PENETRATION = "SPELLPEN",
    MANA_REGENERATION = "MANAREG", HEALTH_REGENERATION = "HEALTHREG", HEALTH = "HEALTH", MANA = "MANA",
}
local function Esc(s) return (s:gsub("([%(%)%.%+%-%*%?%[%]%^%$])", "%%%1")) end
local function ToPattern(fmt)
    local p = Esc(fmt)                          -- escapa . + - ( ) ... y deja los "%" del formato tal cual
    p = p:gsub("%%c%%d", "\1")                  -- "%c%d" (signo y número) -> marcador
    p = p:gsub("%%%%%.1f", "\2")                -- "%.1f" (con el punto ya escapado: "%%.1f") -> marcador
    p = p:gsub("%%d", "(%%d+)")
    p = p:gsub("%%s", "(.+)")
    p = p:gsub("\1", "([%%+%%-]%%d+)")
    p = p:gsub("\2", "([%%d%%.,]+)")
    return "^" .. p .. "$"
end
local PASIVOS = {}      -- { patrón, clave }
local BASEKEY = {}      -- clave de GetItemStats -> clave
local LOOKUP = {}       -- nombre corto en minúsculas -> clave (o lista de claves)
local function Lower(s) return (s or ""):lower() end
local function AddLookup(name, key) if name and name ~= "" then LOOKUP[Lower(name)] = key end end

local RES = { [1] = "HOLYRES", [2] = "FIRERES", [3] = "NATURERES", [4] = "FROSTRES", [5] = "SHADOWRES", [6] = "ARCANERES" }
local function Construir()
    wipe(PASIVOS); wipe(LOOKUP)
    for g, key in pairs(MOD) do
        local full, short = _G["ITEM_MOD_" .. g], _G["ITEM_MOD_" .. g .. "_SHORT"]
        if full then PASIVOS[#PASIVOS + 1] = { ToPattern(full), key } end
        AddLookup(short, key)
        BASEKEY["ITEM_MOD_" .. g .. "_SHORT"] = key
    end
    BASEKEY.RESISTANCE0_NAME = "ARMOR"
    for i, k in pairs(RES) do BASEKEY["RESISTANCE" .. i .. "_NAME"] = k end
    if ARMOR_TEMPLATE then PASIVOS[#PASIVOS + 1] = { ToPattern(ARMOR_TEMPLATE), "ARMOR" } end
    for i = 1, 5 do AddLookup(_G["SPELL_STAT" .. i .. "_NAME"], ({ "STR", "AGI", "STA", "INT", "SPI" })[i]) end
    for i, k in pairs(RES) do AddLookup(_G["RESISTANCE" .. i .. "_NAME"], k) end
    AddLookup(RESISTANCE0_NAME, "ARMOR")
    -- sinónimos de gemas y encantamientos (esES / esMX / inglés)
    local SIN = {
        ["todas las estadísticas"] = { "STR", "AGI", "STA", "INT", "SPI" }, ["a todas las estadísticas"] = { "STR", "AGI", "STA", "INT", "SPI" },
        ["all stats"] = { "STR", "AGI", "STA", "INT", "SPI" },
        ["todas las resistencias"] = { "ARCANERES", "FIRERES", "FROSTRES", "NATURERES", "SHADOWRES" },
        ["all resistances"] = { "ARCANERES", "FIRERES", "FROSTRES", "NATURERES", "SHADOWRES" },
        ["fuerza"] = "STR", ["agilidad"] = "AGI", ["aguante"] = "STA", ["intelecto"] = "INT", ["espíritu"] = "SPI",
        ["índice de golpe crítico"] = "CRIT", ["índice de crítico"] = "CRIT", ["golpe crítico"] = "CRIT", ["índice de golpe"] = "TOHIT",
        ["índice de celeridad"] = "HASTE", ["celeridad"] = "HASTE", ["índice de pericia"] = "EXPERTISE", ["pericia"] = "EXPERTISE",
        ["índice de penetración de armadura"] = "ARMORPEN", ["penetración de armadura"] = "ARMORPEN",
        ["índice de defensa"] = "DEFENSE", ["defensa"] = "DEFENSE", ["índice de esquivar"] = "DODGE", ["esquivar"] = "DODGE",
        ["índice de parada"] = "PARRY", ["parada"] = "PARRY", ["índice de bloqueo"] = "BLOCK", ["índice de bloqueo con escudo"] = "BLOCK",
        ["valor de bloqueo"] = "BLOCKVALUE", ["valor de bloqueo de escudo"] = "BLOCKVALUE", ["índice de temple"] = "RESILIENCE", ["temple"] = "RESILIENCE",
        ["poder de ataque"] = "ATTACKPOWER", ["poder de ataque a distancia"] = "RANGEDATTACKPOWER", ["poder con hechizos"] = "SPELLPOW",
        ["penetración de hechizos"] = "SPELLPEN", ["maná cada 5 s"] = "MANAREG", ["p. de maná cada 5 s"] = "MANAREG", ["maná por 5 s"] = "MANAREG",
        ["salud"] = "HEALTH", ["armadura"] = "ARMOR", ["maná"] = "MANA",
        ["strength"] = "STR", ["agility"] = "AGI", ["stamina"] = "STA", ["intellect"] = "INT", ["spirit"] = "SPI",
        ["critical strike rating"] = "CRIT", ["hit rating"] = "TOHIT", ["haste rating"] = "HASTE", ["expertise rating"] = "EXPERTISE",
        ["armor penetration rating"] = "ARMORPEN", ["defense rating"] = "DEFENSE", ["dodge rating"] = "DODGE", ["parry rating"] = "PARRY",
        ["block rating"] = "BLOCK", ["block value"] = "BLOCKVALUE", ["resilience rating"] = "RESILIENCE", ["attack power"] = "ATTACKPOWER",
        ["spell power"] = "SPELLPOW", ["spell penetration"] = "SPELLPEN", ["mana every 5 seconds"] = "MANAREG", ["mp5"] = "MANAREG",
    }
    for k, v in pairs(SIN) do LOOKUP[k] = v end
end
Construir()
E.Reconstruir = Construir

-------------------------------------------------------------------------------
-- Lectura de una línea
-------------------------------------------------------------------------------
local function Add(stats, key, value)
    value = tonumber(value)
    if not value or value == 0 then return end
    if type(key) == "table" then for _, k in ipairs(key) do stats[k] = (stats[k] or 0) + value end
    else stats[key] = (stats[key] or 0) + value end
end
local PREPS = { "de la ", "de los ", "de las ", "del ", "de ", "al ", "a la ", "a los ", "a ", "en ", "to ", "of " }
local function Normal(token)
    token = Lower(token):gsub("|r", ""):gsub("^%s+", ""):gsub("%s+$", ""):gsub("%.$", "")
    token = token:gsub("%s+p%.?$", "")                 -- "... 20 p." (esES)
    for _, p in ipairs(PREPS) do if token:sub(1, #p) == p then token = token:sub(#p + 1) break end end
    return token
end
-- "+20 de fuerza", "Fuerza +20", "+10 de fuerza y +15 de aguante", "+6 a todas las estadísticas"
local function Generico(stats, text)
    local found = false
    text = text:gsub(" y %+", " / +"):gsub(", %+", " / +"):gsub(" and %+", " / +"):gsub(" & %+", " / +")
    for part in text:gmatch("[^/]+") do
        local value, token = part:match("^%s*%+(%d+)%%?%s*(.+)$")
        if not value then token, value = part:match("^%s*(.-)%s*%+(%d+)%%?%s*$") end
        if value and token then
            local key = LOOKUP[Normal(token)]
            if key then Add(stats, key, value); found = true end
        end
    end
    return found
end
local function Pasivo(stats, text)
    for _, p in ipairs(PASIVOS) do
        local v = text:match(p[1])
        if v then Add(stats, p[2], (v:gsub("^%+", ""))); return true end
    end
    -- resistencias "+15 resistencia a la Escarcha"
    if ITEM_RESIST_SINGLE then
        local v, school = text:match(ToPattern(ITEM_RESIST_SINGLE))
        if v and school then
            for i, k in pairs(RES) do
                local n = _G["RESISTANCE" .. i .. "_NAME"]
                if n and Lower(n):find(Lower(school), 1, true) then Add(stats, k, (v:gsub("^%+", ""))); return true end
            end
        end
    end
    return false
end

local EQUIP = ITEM_SPELL_TRIGGER_ONEQUIP or "Equipar:"
local BONUS = ITEM_SOCKET_BONUS and ITEM_SOCKET_BONUS:match("^(.-)%%s") or "Bonus ranura: "
local DPS = DPS_TEMPLATE and ToPattern(DPS_TEMPLATE)
local cache, cacheN = {}, 0

-------------------------------------------------------------------------------
-- Un objeto: estadísticas e info (ranuras, gemas, encantamiento)
-------------------------------------------------------------------------------
function E.Objeto(link)
    if type(link) ~= "string" then return nil end
    local c = cache[link]
    if c then return c.stats, c.info end
    local name, _, rar, lvl, _, _, sub, _, loc = GetItemInfo(link)
    if not name then return nil end              -- sin caché: quien llame lo reintentará
    tip:ClearLines()
    tip:SetOwner(WorldFrame, "ANCHOR_NONE")
    tip:SetHyperlink(link)
    local stats, bonus = {}, {}
    for i = 2, tip:NumLines() do
        local L = _G["WGSEscanerTipTextLeft" .. i]
        local text = L and L:GetText()
        if text and text ~= "" then
            text = text:gsub("|T.-|t", ""):gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", ""):gsub("^%s+", ""):gsub("%s+$", "")
            local r, g, b = L:GetTextColor()
            local gris = r and math.abs(r - g) < 0.05 and math.abs(g - b) < 0.05 and r < 0.6 and r > 0.4
            if text:sub(1, #BONUS) == BONUS then
                if not gris then Generico(stats, text:sub(#BONUS + 1)); Generico(bonus, text:sub(#BONUS + 1)) end   -- solo el bonus activo (verde)
            elseif text:sub(1, #EQUIP) == EQUIP then
                Pasivo(stats, (text:sub(#EQUIP + 1):gsub("^%s+", "")))
            elseif not gris then
                local dps = DPS and text:match(DPS)
                if dps then
                    stats[(loc == "INVTYPE_RANGED" or loc == "INVTYPE_RANGEDRIGHT" or loc == "INVTYPE_THROWN") and "DPSRANGED" or "DPSMAIN"] = tonumber((dps:gsub(",", ".")))
                elseif not Pasivo(stats, text) then
                    Generico(stats, text)
                end
            end
        end
        -- la parte derecha (velocidad, tipo) no se lee: no puede dejar marcas para la línea siguiente
    end
    -- ranuras: vacías por textura, llenas por GetItemGem
    local vacias, meta = 0, false
    for i = 1, 10 do
        local tx = _G["WGSEscanerTipTexture" .. i]
        local t = tx and tx:IsShown() and tx:GetTexture()
        if type(t) == "string" then
            local lt = t:lower()
            if lt:find("ui%-emptysocket") then vacias = vacias + 1; if lt:find("meta") then meta = true end end
        end
    end
    -- el enlace es item:id:encantamiento:gema1:gema2:gema3:gema4:... (las gemas son ids de efecto, como los encantamientos)
    local ids = { link:match("item:%-?%d+:(%-?%d+):(%-?%d+):(%-?%d+):(%-?%d+):(%-?%d+)") }
    local enchant = tonumber(ids[1]) or 0
    local ENC = WGS.Encantamientos or {}
    local llenas = 0
    local gemStats, encStats = {}, {}
    for i = 2, 5 do
        local g = tonumber(ids[i]) or 0
        if g ~= 0 then
            llenas = llenas + 1
            for k, v in pairs(ENC[g] or {}) do gemStats[k] = (gemStats[k] or 0) + v end
        end
    end
    if llenas == 0 then for i = 1, 4 do if GetItemGem and GetItemGem(link, i) then llenas = llenas + 1 end end end
    for k, v in pairs(ENC[enchant] or {}) do encStats[k] = (encStats[k] or 0) + v end
    -- base del objeto (GetItemStats no cuenta gemas ni encantamiento) + gemas + encantamiento + bonus de ranura
    local base, baseStats, extra
    if GetItemStats then
        local s = GetItemStats(link)
        if s then
            base, baseStats, extra = 0, {}, {}
            for k, v in pairs(s) do
                if k:find("^EMPTY_SOCKET_") then base = base + v
                elseif BASEKEY[k] then baseStats[BASEKEY[k]] = (baseStats[BASEKEY[k]] or 0) + v end
            end
            for _, t in ipairs({ gemStats, encStats, bonus }) do for k, v in pairs(t) do extra[k] = (extra[k] or 0) + v end end
            local total = {}
            for k, v in pairs(baseStats) do total[k] = v end
            for k, v in pairs(extra) do total[k] = (total[k] or 0) + v end
            -- lo que el tooltip lea de más (efectos raros) también cuenta, sin sumar dos veces
            for k, v in pairs(stats) do if v > (total[k] or 0) then total[k] = v end end
            stats = total
        end
    end
    -- BonusScanner (si está): rellena solo lo que nuestro lector no encontró; nunca suma dos veces
    local BS = _G.BonusScanner
    if BS and type(BS.ScanItem) == "function" and (not W.db or not W.db.gs or W.db.gs.legado ~= false) then
        local ok, bs = pcall(BS.ScanItem, BS, link)
        if ok and type(bs) == "table" then
            for k, v in pairs(bs) do
                if T.NOMBRE_STAT and T.NOMBRE_STAT[k] and type(v) == "number" and v > 0 and not stats[k] then stats[k] = v end
            end
        end
        tip:SetOwner(WorldFrame, "ANCHOR_NONE")
    end
    local info = { nivel = lvl, rareza = rar, loc = loc, subtipo = sub, vacias = vacias, llenas = llenas, base = base,
        encantado = enchant ~= 0, metaVacia = meta, baseStats = baseStats, extra = extra,
        gemas = gemStats, encantamiento = encStats, bonus = bonus }
    cacheN = cacheN + 1
    if cacheN > 600 then wipe(cache); cacheN = 0 end
    cache[link] = { stats = stats, info = info }
    return stats, info
end

-------------------------------------------------------------------------------
-- Equipo completo de una unidad
-------------------------------------------------------------------------------
local VARITA = { ["Varitas"] = true, ["Varita"] = true, ["Wands"] = true }
function E.Equipo(unit)
    local res = { stats = {}, extra = {}, piezas = {}, sinEncantar = {}, gemasVacias = 0, gemas = 0, incompleto = false, sinHebilla = false }
    local enchanter = false
    if unit == "player" then
        for i = 1, GetNumSkillLines() do
            local n, header, _, rank = GetSkillLineInfo(i)
            if not header and n and (n == "Encantamiento" or n == "Enchanting") and (rank or 0) >= 400 then enchanter = true end
        end
    end
    for _, slot in ipairs(T.RANURAS_PERSONAJE) do
        local link = GetInventoryItemLink(unit, slot)
        if link then
            local stats, info = E.Objeto(link)
            if not stats then
                res.incompleto = true
            else
                res.piezas[slot] = { link = link, stats = stats, info = info }
                for k, v in pairs(stats) do res.stats[k] = (res.stats[k] or 0) + v end
                res.gemasVacias = res.gemasVacias + info.vacias
                res.gemas = res.gemas + info.llenas
                if info.extra then for k, v in pairs(info.extra) do res.extra[k] = (res.extra[k] or 0) + v end else res.sinBase = true end
                local rn = T.RANURA[info.loc or ""]
                if rn and not info.encantado then
                    local need = rn.enc
                    if rn.varita and VARITA[info.subtipo or ""] then need = false end
                    if rn.encantador and enchanter then need = true end
                    if need then table.insert(res.sinEncantar, info.loc) end
                end
                if rn and rn.hebilla and info.base and (info.vacias + info.llenas) <= info.base then res.sinHebilla = true end
            end
        end
    end
    local mh, oh = GetInventoryItemLink(unit, 16), GetInventoryItemLink(unit, 17)
    if oh then
        local loc = select(9, GetItemInfo(oh))
        res.dosArmas = loc ~= "INVTYPE_SHIELD" and loc ~= "INVTYPE_HOLDABLE"
        local mloc = mh and select(9, GetItemInfo(mh))
        res.titan = mloc == "INVTYPE_2HWEAPON" and loc == "INVTYPE_2HWEAPON"
    else
        res.dosArmas = false
    end
    return res
end
function E.Limpiar() wipe(cache); cacheN = 0 end

-- para pruebas fuera del juego
E._Pasivo, E._Generico, E._ToPattern = Pasivo, Generico, ToPattern
