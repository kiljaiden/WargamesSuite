--[[
    Pathwatch Media - idiomas
    * Idioma automático según el cliente (enUS / esES / esMX) o elegido en el centro de mando.
    * WGSMedios.L[clave]      -> textos del centro de mando
    * PathwatchMedia_T  -> traduce un texto completo de los módulos (exacto, sin colores o por prefijo)
    * PathwatchMedia_P  -> traduce frases dentro de un mensaje de chat (respeta los enlaces)
]]
WGSMedios = WGSMedios or {}
local PW = WGSMedios
PW.locales = PW.locales or {}

local CLIENT = GetLocale and GetLocale() or "enUS"

function PW.Lang()
    local o = PathwatchMediaDB and PathwatchMediaDB.lang
    if o and o ~= "auto" then return o end
    if CLIENT == "esES" or CLIENT == "esMX" then return CLIENT end
    return "enUS"
end

-- registra un idioma: hub (L), textos de módulos (D), frases de chat (P), base (hereda de otro idioma)
function PW.AddLocale(code, t)
    PW.locales[code] = t
    t.L, t.D, t.P = t.L or {}, t.D or {}, t.P or {}
end

local function Get(kind, key)
    local lang = PW.Lang()
    local seen = 0
    while lang and seen < 4 do
        local t = PW.locales[lang]
        if t and t[kind][key] then return t[kind][key] end
        lang = t and t.base
        seen = seen + 1
    end
end

-- textos del centro de mando
PW.L = setmetatable({}, { __index = function(_, k) return Get("L", k) or k end })

-- prefijos (claves acabadas en ": " o ":"), calculados por idioma
local prefixCache = {}
local function Prefixes(lang)
    if prefixCache[lang] then return prefixCache[lang] end
    local list, seenKeys = {}, {}
    local l, seen = lang, 0
    while l and seen < 4 do
        local t = PW.locales[l]
        if not t then break end
        for k, v in pairs(t.D) do
            if not seenKeys[k] and #k >= 4 and (k:sub(-1) == ":" or k:sub(-2) == ": " or k:sub(-1) == " ") then
                seenKeys[k] = true
                list[#list + 1] = { k, v }
            end
        end
        l = t.base; seen = seen + 1
    end
    table.sort(list, function(a, b) return #a[1] > #b[1] end)
    prefixCache[lang] = list
    return list
end

function PathwatchMedia_T(s)
    if type(s) ~= "string" or s == "" then return s end
    local lang = PW.Lang()
    if lang == "enUS" then return s end
    local t = Get("D", s)
    if t then return t end
    -- mismo texto con colores alrededor: |cffxxxxxx texto |r
    local pre, mid, post = s:match("^(|c%x%x%x%x%x%x%x%x)(.-)(|r)$")
    if mid then
        t = Get("D", mid)
        if t then return pre .. t .. post end
    end
    for _, p in ipairs(Prefixes(lang)) do
        if s:sub(1, #p[1]) == p[1] then return p[2] .. s:sub(#p[1] + 1) end
    end
    return s
end

-- frases dentro de mensajes (los enlaces de objeto/hechizo no se tocan)
local phraseCache = {}
local function Phrases(lang)
    if phraseCache[lang] then return phraseCache[lang] end
    local list, seenKeys = {}, {}
    local l, seen = lang, 0
    while l and seen < 4 do
        local t = PW.locales[l]
        if not t then break end
        for k, v in pairs(t.P) do if not seenKeys[k] then seenKeys[k] = true; list[#list + 1] = { k, v } end end
        l = t.base; seen = seen + 1
    end
    table.sort(list, function(a, b) return #a[1] > #b[1] end)
    phraseCache[lang] = list
    return list
end
local function Plain(s) return (s:gsub("([%(%)%.%%%+%-%*%?%[%]%^%$])", "%%%1")) end

function PathwatchMedia_P(s)
    if type(s) ~= "string" or s == "" then return s end
    local lang = PW.Lang()
    if lang == "enUS" then return s end
    local exact = Get("D", s)
    if exact then return exact end
    local links = {}
    s = s:gsub("|H.-|h.-|h", function(l) links[#links + 1] = l; return "\001" .. #links .. "\001" end)
    for _, p in ipairs(Phrases(lang)) do
        if s:find(p[1], 1, true) then s = s:gsub(Plain(p[1]), (p[2]:gsub("%%", "%%%%"))) end
    end
    s = s:gsub("\001(%d+)\001", function(i) return links[tonumber(i)] end)
    return s
end

-- envoltorios para los módulos
function PathwatchMedia_Print(...)
    local n = select("#", ...)
    local parts = {}
    for i = 1, n do parts[i] = tostring((select(i, ...))) end
    DEFAULT_CHAT_FRAME:AddMessage(PathwatchMedia_P(table.concat(parts, " ")))
end
function PathwatchMedia_Chat(frame, msg, ...)
    return frame:AddMessage(PathwatchMedia_P(msg), ...)
end
function PathwatchMedia_Send(msg, ...)
    if PathwatchMediaDB and PathwatchMediaDB.translateChat == false then return SendChatMessage(msg, ...) end
    return SendChatMessage(PathwatchMedia_P(msg), ...)
end

function PW.ResetCaches() wipe(prefixCache); wipe(phraseCache) end
