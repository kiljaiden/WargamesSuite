--[[
    Wargames Suite 7 - núcleo
    El Cuartel de la Comunidad Wargames: comunidad, arena y personaje (los medios son de Pathwatch Media).
    (Boss mods e interfaz: Centinela. Banda: Pathwatch Raid Tools. Botín, fallos y misiones: Eternal Reapers.)

    * Espacio de nombres global WGS.
    * Datos en WargamesSuiteDB (esquema 7). Al pasar de la 6.x se borran los datos de los módulos que se fueron.
    * Secciones: WGS:RegisterSection{ key, name, icon, desc, order, build(page), refresh(page), tick(page), status() }.
    * Mensajes entre addons con el prefijo WGS4 (grupo, banda, hermandad, susurro) y la Red Wargames (Nucleo/Red.lua).
    * Avisos internos: W:Listen(nombre, f) / W:Fire(nombre, ...).
]]
local ADDON = ...
WGS = WGS or {}
local W = WGS
W.ADDON = ADDON
W.VERSION = GetAddOnMetadata(ADDON, "Version") or "4.0.0"
W.PREFIX = "WGS4"
W.MEDIA = "Interface\\AddOns\\" .. ADDON .. "\\Media\\"

-------------------------------------------------------------------------------
-- Datos
-------------------------------------------------------------------------------
W.defaults = {
    schema = 7,
    minimap = { show = true, angle = 215 },
    window = { scale = 1, point = nil, last = "inicio" },
    wargames = {
        show = false, point = nil, scale = 1,
        teamA = { name = "Equipo rojo", color = { 0.92, 0.22, 0.18 } },
        teamB = { name = "Equipo azul", color = { 0.42, 0.84, 1 } },
        bestOf = 3, scoreA = 0, scoreB = 0, startedAt = nil, elapsed = 0, running = false,
        history = {}, series = {},
        channel = "auto", sync = true,
    },
    gs = { players = {}, tipUnit = true, tipSpec = true, tipItem = true, autoInspect = true, frames = true, share = true, legado = true, days = 30, min = 5000 },
    recluta = {
        lfm = { instance = "ICC", mode = "25", heroic = false, roles = { Tank = 0, Heal = 0, mDPS = 0, rDPS = 0 }, minGS = 0, interval = 60,
            channels = {}, specs = "", loot = "", extra = "" },
        com = { text = "", discord = "", interval = 300, channels = {}, autoReply = true,
            info = "La comunidad Wargames hace bandas de ICC y SR, torneos y eventos.\nEl botín se reparte con puntos y tiradas.\nTe invito si te interesa." },
        slots = {},
    },
    torneo = {
        setup = { name = "Torneo de la comunidad", format = "single", ptype = "player", teamSize = 2, list = {},
            opts = { bestOf = 1, finalBestOf = 3, third = true, reset = true, double = false, swissRounds = 0, groups = 2, advance = 2,
                streak = 5, kothMode = "cola", ffaRounds = 3, ladderUp = 2 } },
        history = {}, undo = {}, autoDuel = true, announce = true, reg = false, channel = "auto", share = true,
    },
    -- 7.0
    red = { on = true, lema = "", estado = "", gente = {}, versiones = {}, avisadas = {} },
    fama = { duelos = {}, campeones = {}, vistos = true, compartir = true, k = 32 },
    agenda = { eventos = {}, avisar = true },
    tablon = { posts = {}, confianza = {}, silencio = {}, leidas = {}, soloConfianza = false },
    pjs = {},
    mascotas = { favoritas = {}, auto = false, soloFavoritas = false },
}

local function CopyDefaults(src, dst)
    if type(dst) ~= "table" then dst = {} end
    for k, v in pairs(src) do
        if type(v) == "table" then
            if dst[k] == nil or type(dst[k]) ~= "table" then dst[k] = CopyDefaults(v, {})
            elseif next(v) then CopyDefaults(v, dst[k]) end
        elseif dst[k] == nil then
            dst[k] = v
        end
    end
    return dst
end
W.CopyDefaults = CopyDefaults

-------------------------------------------------------------------------------
-- Eventos
-------------------------------------------------------------------------------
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
function W:On(e, func)
    if not handlers[e] then handlers[e] = {}; ev:RegisterEvent(e) end
    table.insert(handlers[e], func)
end

-------------------------------------------------------------------------------
-- Temporizador (3.3.5 no tiene C_Timer)
-------------------------------------------------------------------------------
local tasks = {}
local tf = CreateFrame("Frame"); tf:Hide()
tf:SetScript("OnUpdate", function(self)
    local now = GetTime()
    local i = 1
    while i <= #tasks do
        local t = tasks[i]
        if t.at <= now then
            table.remove(tasks, i)
            local ok, err = pcall(t.func)
            if not ok then geterrorhandler()(err) end
        else i = i + 1 end
    end
    if #tasks == 0 then self:Hide() end
end)
function W:After(sec, func)
    local t = { at = GetTime() + (sec or 0), func = func }
    tasks[#tasks + 1] = t
    tf:Show()
    return t
end
function W:Cancel(t)
    for i = #tasks, 1, -1 do if tasks[i] == t then table.remove(tasks, i) end end
end

-------------------------------------------------------------------------------
-- Utilidades
-------------------------------------------------------------------------------
-- colores del logo de la comunidad: azul de las runas, rojo del orbe y acero del aro
W.RUNE, W.RED, W.STEEL = { 0.42, 0.84, 1 }, { 0.86, 0.16, 0.12 }, { 0.62, 0.67, 0.75 }
W.TAG = "|cff6bd6ffWargames|r |cffdc2a1fSuite|r"
function W:Print(msg) DEFAULT_CHAT_FRAME:AddMessage(W.TAG .. ": " .. tostring(msg)) end

function W.ClassColor(class)
    local c = class and RAID_CLASS_COLORS[class]
    if c then return c.r, c.g, c.b end
    return 0.8, 0.8, 0.8
end
function W.ColorName(name, class)
    local r, g, b = W.ClassColor(class)
    return format("|cff%02x%02x%02x%s|r", r * 255, g * 255, b * 255, name or "?")
end
function W.FormatTime(sec)
    sec = math.max(0, math.floor(sec or 0))
    if sec >= 3600 then return format("%d:%02d:%02d", sec / 3600, (sec % 3600) / 60, sec % 60) end
    return format("%d:%02d", sec / 60, sec % 60)
end

-- miembros del grupo: { unit, name, class, group, rank, online, dead, role }
function W:Roster()
    local list = {}
    local n = GetNumRaidMembers()
    if n > 0 then
        for i = 1, n do
            local name, rank, subgroup, _, _, class, _, online, dead, role = GetRaidRosterInfo(i)
            if name then
                list[#list + 1] = { unit = "raid" .. i, name = name, class = class, group = subgroup, rank = rank,
                    online = online, dead = dead, mainTank = role == "MAINTANK" or role == "maintank" }
            end
        end
    else
        local _, pc = UnitClass("player")
        list[1] = { unit = "player", name = UnitName("player"), class = pc, group = 1, rank = IsPartyLeader() and 2 or 0, online = true, dead = UnitIsDeadOrGhost("player") }
        for i = 1, GetNumPartyMembers() do
            local u = "party" .. i
            local _, c = UnitClass(u)
            list[#list + 1] = { unit = u, name = UnitName(u), class = c, group = 1, rank = 0, online = UnitIsConnected(u), dead = UnitIsDeadOrGhost(u) }
        end
    end
    for _, m in ipairs(list) do
        local r = UnitGroupRolesAssigned and UnitGroupRolesAssigned(m.unit)
        if r == "TANK" or m.mainTank then m.role = "TANK" elseif r == "HEALER" then m.role = "HEALER" elseif r == "DAMAGER" then m.role = "DAMAGER" end
    end
    return list
end
-- unidad del grupo con ese nombre (o nil)
function W.UnitByName(name)
    for _, m in ipairs(W:Roster()) do if m.name == name then return m.unit end end
end
function W:InGroup() return GetNumRaidMembers() > 0 or GetNumPartyMembers() > 0 end
function W:IsLeaderOrAssist()
    if GetNumRaidMembers() > 0 then return IsRaidLeader() or IsRaidOfficer() end
    return GetNumPartyMembers() == 0 or IsPartyLeader()
end
-- canal para anunciar: "auto" = aviso de banda si se puede, si no banda o grupo
function W:Channel(pref)
    if pref == "none" then return nil end
    local raid = GetNumRaidMembers() > 0
    if pref == "RAID_WARNING" and raid and W:IsLeaderOrAssist() then return "RAID_WARNING" end
    if pref == "SAY" then return "SAY" end
    if pref == "auto" or pref == "RAID_WARNING" or pref == "RAID" then
        if raid then return (pref == "auto" or pref == "RAID") and "RAID" or "RAID" end
        if GetNumPartyMembers() > 0 then return "PARTY" end
        return nil
    end
    if pref == "PARTY" and GetNumPartyMembers() > 0 then return "PARTY" end
    return nil
end
-- manda varias líneas con pausa (el servidor corta si van todas juntas)
function W:SendLines(lines, channel, target)
    if not channel then return end
    for i, line in ipairs(lines) do
        W:After((i - 1) * 0.35, function() SendChatMessage(line, channel, nil, target) end)
    end
end

-- cada cierto tiempo (mientras dure la sesión)
function W:Every(sec, func)
    local function tick() W:After(sec, tick); func() end
    W:After(sec, tick)
end

-------------------------------------------------------------------------------
-- Avisos internos entre secciones
-------------------------------------------------------------------------------
local listeners = {}
function W:Listen(name, f) listeners[name] = listeners[name] or {}; table.insert(listeners[name], f) end
function W:Fire(name, ...)
    for _, f in ipairs(listeners[name] or {}) do
        local ok, err = pcall(f, ...)
        if not ok then geterrorhandler()(err) end
    end
end

-- texto seguro para la red y el chat: sin separadores ni códigos de color
function W.Limpio(s, max)
    s = tostring(s or ""):gsub("|", "/"):gsub("[;~\n\r]", " ")
    if max and #s > max then s = s:sub(1, max) end
    return s
end
-- compara versiones "6.10.2" con "6.9": 1 si a es más nueva, -1 si b, 0 si iguales
function W.CompararVersion(a, b)
    local function partes(v) local t = {}; for n in tostring(v or ""):gmatch("%d+") do t[#t + 1] = tonumber(n) end return t end
    local x, y = partes(a), partes(b)
    for i = 1, math.max(#x, #y) do
        local p, q = x[i] or 0, y[i] or 0
        if p > q then return 1 elseif p < q then return -1 end
    end
    return 0
end
function W.Hace(t)
    local d = time() - (t or 0)
    if d < 60 then return "ahora" end
    if d < 3600 then return format("hace %d min", math.floor(d / 60)) end
    if d < 86400 then return format("hace %d h", math.floor(d / 3600)) end
    return format("hace %d d", math.floor(d / 86400))
end
W.DIAS = { "domingo", "lunes", "martes", "miércoles", "jueves", "viernes", "sábado" }
W.MESES = { "enero", "febrero", "marzo", "abril", "mayo", "junio", "julio", "agosto", "septiembre", "octubre", "noviembre", "diciembre" }
function W.Fecha(t, corta)
    local d = date("*t", t)
    if corta then return format("%d/%02d %02d:%02d", d.day, d.month, d.hour, d.min) end
    return format("%s %d de %s, %02d:%02d", W.DIAS[d.wday], d.day, W.MESES[d.month], d.hour, d.min)
end
function W.Oro(c)
    c = math.floor(c or 0)
    local g = math.floor(c / 10000)
    local txt = tostring(g):reverse():gsub("(%d%d%d)", "%1."):reverse():gsub("^%.", "")
    return txt .. "|TInterface\\MoneyFrame\\UI-GoldIcon:0|t"
end

-------------------------------------------------------------------------------
-- Mensajes entre addons (WGS4)
-------------------------------------------------------------------------------
local comm = {}
function W:OnComm(kind, func) comm[kind] = func end
function W:SendComm(kind, payload, channel, target)
    channel = channel or (GetNumRaidMembers() > 0 and "RAID") or (GetNumPartyMembers() > 0 and "PARTY")
    if not channel then return end
    SendAddonMessage(W.PREFIX, kind .. "~" .. (payload or ""), channel, target)
end
W:On("CHAT_MSG_ADDON", function(_, prefix, msg, channel, sender)
    if prefix ~= W.PREFIX then return end
    local kind, payload = msg:match("^([^~]+)~(.*)$")
    if kind and comm[kind] then comm[kind](payload, sender, channel) end
end)
-- comprobación de versiones
local versions = {}
W:OnComm("VQ", function(_, sender, channel)
    if sender ~= UnitName("player") then W:SendComm("VR", W.VERSION, channel == "WHISPER" and "WHISPER" or channel, channel == "WHISPER" and sender or nil) end
end)
W:OnComm("VR", function(payload, sender) versions[sender] = payload end)
function W:VersionCheck()
    wipe(versions)
    versions[UnitName("player")] = W.VERSION
    W:SendComm("VQ", "")
    if IsInGuild() then W:SendComm("VQ", "", "GUILD") end
    W:After(3, function()
        local have, none = {}, {}
        for n, v in pairs(versions) do have[#have + 1] = n .. " " .. v end
        for _, m in ipairs(W:Roster()) do if not versions[m.name] then none[#none + 1] = m.name end end
        table.sort(have)
        W:Print("Con Wargames Suite: " .. (#have > 0 and table.concat(have, ", ") or "nadie"))
        if #none > 0 then W:Print("Sin Wargames Suite en el grupo: " .. table.concat(none, ", ")) end
    end)
end

-------------------------------------------------------------------------------
-- Secciones del Cuartel
-------------------------------------------------------------------------------
W.sections, W.byKey = {}, {}
function W:RegisterSection(s)
    s.order = s.order or (100 + #W.sections)
    local pos = #W.sections + 1
    for i, o in ipairs(W.sections) do if s.order < o.order then pos = i break end end
    table.insert(W.sections, pos, s)
    W.byKey[s.key] = s
    return s
end

-------------------------------------------------------------------------------
-- Arranque
-------------------------------------------------------------------------------
W.onLoad, W.onLogin = {}, {}
function W:OnLoad(f) table.insert(W.onLoad, f) end
function W:OnLogin(f) table.insert(W.onLogin, f) end
local function Run(list)
    for _, f in ipairs(list) do local ok, err = pcall(f); if not ok then geterrorhandler()(err) end end
end

W:On("ADDON_LOADED", function(_, name)
    if name ~= ADDON then return end
    if WargamesPuente then WargamesPuente("WargamesSuiteDB", "WargamesSuiteLiteDB", "WargamesSuiteLite") end
    local db = WargamesSuiteDB
    if type(db) ~= "table" or (db.schema or 0) < 4 then
        db = {}       -- los datos de la 3.x eran de la copia de Centinela: no sirven aquí
    end
    if (db.schema or 0) < 7 then
        -- 7.0: banda, botín, puntos, misiones, instancias y skins pasaron a otros addons
        for _, k in ipairs({ "banda", "grp", "misiones", "botin", "ledger", "moneda", "skin", "skinForever62", "fusion", "fallos", "rastreador" }) do db[k] = nil end
        db.schema = 7
        if db.window then db.window.last = "inicio" end
    end
    WargamesSuiteDB = CopyDefaults(W.defaults, db)
    W.db = WargamesSuiteDB
    W.Tema.Aplicar()
    Run(W.onLoad)
end)
W:On("PLAYER_LOGIN", function()
    Run(W.onLogin)
    W:Print("v" .. W.VERSION .. " · el Cuartel de la Comunidad Wargames. Escribe |cff6bd6ff/wgs|r.")
end)

-------------------------------------------------------------------------------
-- Comandos
-------------------------------------------------------------------------------
SLASH_WARGAMESSUITE1 = "/wgs"
SLASH_WARGAMESSUITE2 = "/wargames"
SlashCmdList["WARGAMESSUITE"] = function(msg)
    local cmd, rest = (msg or ""):lower():match("^%s*(%S*)%s*(.-)%s*$")
    if cmd == "" then W:Toggle() return end
    if cmd == "ver" or cmd == "version" then W:VersionCheck() return end
    if cmd == "wg" or cmd == "marcador" then
        if W.Marcador and rest ~= "" then W.Marcador:Command(rest) else W:Show("wargames") end
        return
    end
    if cmd == "lema" then if W.Red then W.Red:Lema(rest) end return end
    if cmd == "montura" then if PathwatchMedia_RandomMount then PathwatchMedia_RandomMount() end return end
    if cmd == "mascota" then if W.Mascotas then W.Mascotas:Aleatoria() end return end
    for _, s in ipairs(W.sections) do
        if s.key == cmd or (s.slash and s.slash == cmd) then W:Show(s.key) return end
    end
    local t = {}
    for _, s in ipairs(W.sections) do if s.slash then t[#t + 1] = s.slash end end
    W:Print("/wgs · /wgs " .. table.concat(t, " · /wgs ") .. " · /wgs lema <texto> · /wgs montura · /wgs mascota · /wgs ver")
end
