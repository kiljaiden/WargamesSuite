--[[
    Pathwatch Media - núcleo
    * Espacio de nombres global WGSMedios (alias local PW).
    * Datos en PathwatchMediaDB con valores por defecto.
    * Cargador de módulos: cada módulo registra sus bloques con PW.Chunk(clave, función).
      Los bloques solo se ejecutan si el módulo está activo, al cargar los datos guardados
      (ADDON_LOADED), así un módulo apagado no gasta memoria ni escucha eventos.
]]
local ADDON = ...
-- (6.3) Si está cargado el Pathwatch Media suelto (3.x, su propio global y PWMediaDB), se le deja su tabla en
-- PathwatchMediaSolo y la Suite usa una nueva: los dos conviven sin pisarse.
WGSMedios = WGSMedios or {}
WGSMedios.__suite = true
local PW = WGSMedios
PW.ADDON = ADDON
PW.VERSION = GetAddOnMetadata(ADDON, "Version") or "2.0.0"
PW.PATH = "Interface\\AddOns\\" .. ADDON .. "\\Medios\\"
PW.MEDIA = PW.PATH .. "Media\\"

-------------------------------------------------------------------------------
-- Datos
-------------------------------------------------------------------------------
local DEFAULTS = {
    lang = "auto", hideIcons = true, translateChat = true, embed = true,
    minimap = true, minimapPos = 200, last = "home",
    installed = false, installVersion = nil,
    theme = { accent = { 0.62, 0.12, 0.06 }, font = "Friz Quadrata TT", font2 = "Arial Narrow", fontSize = 0, scale = 1, alpha = 0.97, skin = true },
    modules = {},
    media = {
        custom = {}, favorites = {}, global = {},
        gameFonts = { enabled = false, normal = nil, combat = nil, names = nil, scale = 1 },
    },
}
PW.DEFAULTS = DEFAULTS

local function Merge(dst, src)
    for k, v in pairs(src) do
        if dst[k] == nil then
            if type(v) == "table" then dst[k] = {}; Merge(dst[k], v) else dst[k] = v end
        elseif type(v) == "table" and type(dst[k]) == "table" and next(v) then
            Merge(dst[k], v)
        end
    end
end
PW.Merge = Merge

function PW.DB()
    if not PW.db then
        PathwatchMediaDB = PathwatchMediaDB or {}
        Merge(PathwatchMediaDB, DEFAULTS)
        PW.db = PathwatchMediaDB
    end
    return PW.db
end

-------------------------------------------------------------------------------
-- Mensajes y utilidades
-------------------------------------------------------------------------------
function PW.Hex(c) return format("%02x%02x%02x", (c[1] or 1) * 255, (c[2] or 1) * 255, (c[3] or 1) * 255) end
function PW.Tag() return "|cff" .. PW.Hex(PW.Accent()) .. "[Wargames]|r " end
function PW.Print(msg) DEFAULT_CHAT_FRAME:AddMessage(PW.Tag() .. tostring(msg)) end
-- el granate de fábrica no se lee sobre negro: en las skins oscuras, mientras no elijas otro, manda el de la skin
function PW.Accent()
    local a, d = PW.db and PW.db.theme.accent or DEFAULTS.theme.accent, DEFAULTS.theme.accent
    local sk = WGS.Tema.skin
    if sk and not sk.light and a[1] == d[1] and a[2] == d[2] and a[3] == d[3] then return sk.acento end
    return a
end

-- temporizador sencillo (3.3.5 no tiene C_Timer)
local timerFrame = CreateFrame("Frame"); timerFrame:Hide()      -- oculto no gasta: solo corre con algo pendiente
local timers = {}
timerFrame:SetScript("OnUpdate", function(self, el)
    local i = 1
    while i <= #timers do
        local t = timers[i]
        t.left = t.left - el
        if t.left <= 0 then
            table.remove(timers, i)
            local ok, err = pcall(t.func)
            if not ok then geterrorhandler()(err) end
        else
            i = i + 1
        end
    end
    if #timers == 0 then self:Hide() end
end)
function PW.After(sec, func) timers[#timers + 1] = { left = sec or 0, func = func }; timerFrame:Show() end

-- eventos compartidos: PW.On("EVENTO", función)
local ev = CreateFrame("Frame")
local handlers = {}
ev:SetScript("OnEvent", function(_, e, ...)
    local list = handlers[e]
    if not list then return end
    for i = 1, #list do
        local ok, err = pcall(list[i], e, ...)
        if not ok then geterrorhandler()(err) end
    end
end)
function PW.On(e, func)
    if not handlers[e] then handlers[e] = {}; ev:RegisterEvent(e) end
    table.insert(handlers[e], func)
end

-------------------------------------------------------------------------------
-- Módulos
-------------------------------------------------------------------------------
PW.MODULES, PW.BYKEY = {}, {}
-- info: key, group, icon, native (página propia) o frame (ventana heredada), default (activo por defecto)
function PW.RegisterModule(info)
    if PW.BYKEY[info.key] then return PW.BYKEY[info.key] end
    if info.default == nil then info.default = true end
    info.order = info.order or (100 + #PW.MODULES)
    local pos = #PW.MODULES + 1
    for i, m in ipairs(PW.MODULES) do if info.order < m.order then pos = i break end end
    table.insert(PW.MODULES, pos, info)
    PW.BYKEY[info.key] = info
    return info
end

-- (7.0) los módulos de banda e interfaz se fueron a sus addons: aquí solo quedan medios, monturas y BiS
PW.OWNED, PW.OWNER_TEXT = {}, {}
function PW.IsEnabled(key)
    local m = PW.BYKEY[key]
    local v = PW.DB().modules[key]
    if v == nil then return not m or m.default ~= false end
    return v
end
function PW.SetEnabled(key, on) PW.DB().modules[key] = on and true or false end

-- bloques de código de cada módulo
local chunks = {}
function PW.Chunk(key, fn)
    chunks[#chunks + 1] = { key = key, fn = fn }
end

-- Algunos módulos se escribieron para cargarse antes que sus datos y esperan su propio
-- ADDON_LOADED. Como aquí se ejecutan después, se les entrega ese aviso al terminar.
local function MakeEnv(pending)
    local env = setmetatable({}, { __index = _G, __newindex = _G })
    rawset(env, "_G", env)
    rawset(env, "CreateFrame", function(...)
        local f = CreateFrame(...)
        local reg = f.RegisterEvent
        f.RegisterEvent = function(self, e, ...)
            if e == "ADDON_LOADED" then pending[#pending + 1] = self end
            return reg(self, e, ...)
        end
        return f
    end)
    return env
end

local ns = {}
PW.ns = ns
local function RunChunks()
    local done, pending = {}, {}
    for _, c in ipairs(chunks) do
        if PW.IsEnabled(c.key) then
            setfenv(c.fn, MakeEnv(pending))
            local ok, err = pcall(c.fn, ADDON, ns)
            if not ok then
                geterrorhandler()(err)
                PW.BYKEY[c.key] = PW.BYKEY[c.key] or {}
                PW.BYKEY[c.key].failed = err
            end
            done[c.key] = true
        end
    end
    -- el aviso de carga se entrega cuando ya están todos los archivos de todos los módulos,
    -- igual que haría el juego
    for _, f in ipairs(pending) do
        local h = f:GetScript("OnEvent")
        if h then
            local ok2, err2 = pcall(h, f, "ADDON_LOADED", ADDON)
            if not ok2 then geterrorhandler()(err2) end
        end
    end
    wipe(chunks)
    PW.loaded = done
end

-------------------------------------------------------------------------------
-- Arranque
-------------------------------------------------------------------------------
PW.onLoad, PW.onLogin = {}, {}
function PW.OnLoad(f) table.insert(PW.onLoad, f) end
function PW.OnLogin(f) table.insert(PW.onLogin, f) end

local function Run(list, ...)
    for _, f in ipairs(list) do
        local ok, err = pcall(f, ...)
        if not ok then geterrorhandler()(err) end
    end
end

local boot = CreateFrame("Frame")
boot:RegisterEvent("ADDON_LOADED")
boot:RegisterEvent("PLAYER_LOGIN")
boot:SetScript("OnEvent", function(self, event, arg1)
    if event == "ADDON_LOADED" and arg1 == ADDON then
        WGS.Tema.Aplicar()
        PW.DB()
        if PW.ResetCaches then PW.ResetCaches() end
        Run(PW.onLoad)
        RunChunks()
        self:UnregisterEvent("ADDON_LOADED")
    elseif event == "PLAYER_LOGIN" then
        Run(PW.onLogin)
        self:UnregisterEvent("PLAYER_LOGIN")
    end
end)
