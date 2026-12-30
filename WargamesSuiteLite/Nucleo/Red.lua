if WargamesSuiteLite.reposo then return end --[[
    Wargames Suite 7 - la Red Wargames
    El canal oculto común de los addons Wargames («Wargames», ver Canal.lua) une a toda la comunidad que lleva la Suite, sea de la hermandad o facción
    que sea (en UltimoWoW los canales son de las dos facciones). No se ve en ningún chat.

    Mensajes: WGS7;<tipo>;campo;campo...   (máximo 255 letras; los textos van sin ';' ni '|')
      H   presencia      ver;clase;nivel;gs;spec;hermandad;facción;estado;lema
      Q   ¿quién hay?    (los demás contestan con H, como mucho una vez cada 90 s)
      V   versiones      parte;total;COD=ver,COD=ver...
      VQ  pedir versiones
      (los demás tipos los registran sus módulos con R:On: D duelos, T campeones, N noticias, E/EX/I agenda)
    El envío va por la cola común de Canal.lua: un mensaje por segundo, para no saltar el antispam del servidor.
]]
local W = WGS
local R = { canal = WargamesCanal.nombre, PROTO = "WGS7" }
W.Red = R

local me = UnitName("player")
local handlers = {}
local C, QUIEN = WargamesCanal, "WargamesSuite"
local ultimoH, ultimoQ, ultimoV = 0, 0, 0
R.addons = {}        -- versiones de cada uno en esta sesión: addons[nombre] = { COD = "1.2.3" }

-------------------------------------------------------------------------------
-- Catálogo de addons de la comunidad (para el Vigía de versiones)
-------------------------------------------------------------------------------
R.CATALOGO = {
    { "WGS", "WargamesSuite", "Wargames Suite" },
    { "WGL", "WargamesSuiteLite", "Wargames Suite Lite" },
    { "WDL", "WargamesDominionLite", "Wargames Dominion Lite" },
    { "CEN", "Centinela", "Centinela" },
    { "CUI", "Centinela_UI", "Centinela UI" },
    { "CBM", "Centinela_BossMods", "Centinela Boss Mods" },
    { "CBA", "Centinela_Banda", "Centinela Marcos de Banda" },
    { "PRT", "PathwatchRaidTools", "Pathwatch Raid Tools" },
    { "PBL", "PathwatchBossLoot", "Pathwatch Boss Loot" },
    { "PWQ", "PathwatchQuester", "Pathwatch Quester" },
    { "PTR", "PathwatchTraductor", "Pathwatch Traductor" },
    { "PWM", "Pathwatch Media", "Pathwatch Media" },
    { "ACP", "PathwatchAddonControlPanel", "Pathwatch ACP" },
    { "PWG", "PathwatchGrupos", "Pathwatch Grupos" },
    { "PW", "Pathwatch", "Pathwatch" },
    { "ER", "EternalReapers", "Eternal Reapers" },
    { "ETT", "ElTartaro", "El Tártaro" },
    { "WBB", "WargamesBuscadorBandas", "Buscador de Bandas" },
    { "WMD", "WargamesMedidor", "Wargames Medidor" },
    { "WPP", "WargamesPallyPower", "Wargames Pally Power" },
    { "WPL", "WargamesPlater", "Wargames Plater" },
    { "WRH", "WargamesRotationHelper", "Rotation Helper" },
    { "WCM", "WargamesCooldownManager", "Cooldown Manager" },
    { "WGG", "WargamesGuias", "Guías Wargames" },
    { "WMC", "WargamesMacros", "Wargames Macros" },
    { "WDO", "WargamesDominion", "Wargames Dominion" },
    { "WCO", "WargamesColores", "Wargames Colores" },
    { "WRG", "WargamesReglas", "Wargames Reglas" },
    { "CDG", "CampanasDeGuerra", "Campañas de Guerra" },
    { "CAS", "CasaDeSubastas", "Casa de Subastas" },
    { "RP", "RaiderPoints", "RaiderPoints" },
    { "ABS", "ArsenalBiS", "Arsenal BiS" },
}
R.POR_COD = {}
for _, a in ipairs(R.CATALOGO) do R.POR_COD[a[1]] = a end

-- versión instalada de un addon del catálogo (nil si no está o está desactivado)
function R.MiVersion(cod)
    local a = R.POR_COD[cod]
    if not a then return end
    local _, _, _, enabled, loadable = GetAddOnInfo(a[2])
    if not enabled and not IsAddOnLoaded(a[2]) then return end
    local ok, v = pcall(GetAddOnMetadata, a[2], "Version")
    if ok and v and v ~= "" then return (v:gsub("[^%w%.%-]", "")) end
end

-------------------------------------------------------------------------------
-- Canal
-------------------------------------------------------------------------------
function R:Activa() return W.db.red.on and self:Indice() ~= nil end
function R:EsSuCanal(nombre) return C:EsSuCanal(nombre) end
function R:Indice() return C:Indice() end
function R:Unirse() if W.db.red.on then C:Usar(QUIEN) else C:Soltar(QUIEN) end end
function R:Salir() C:Soltar(QUIEN) end
function R:Encender(on)
    W.db.red.on = on and true or false
    if on then self:Unirse(); W:After(3, function() R:Hola(true); R:Preguntar() end) else self:Salir() end
    W:Fire("RED")
end

-------------------------------------------------------------------------------
-- Envío (en cola) y recepción
-------------------------------------------------------------------------------
-- R:Enviar("H", campo1, campo2...) · los campos ya deben venir limpios (W.Limpio)
function R:Enviar(tipo, ...)
    if not self:Activa() then return false end
    local t = { self.PROTO, tipo }
    for i = 1, select("#", ...) do t[#t + 1] = tostring((select(i, ...)) or "") end
    local msg = table.concat(t, ";")
    return C:Enviar(msg)
end
function R:On(tipo, f) handlers[tipo] = handlers[tipo] or {}; table.insert(handlers[tipo], f) end

W:On("CHAT_MSG_CHANNEL", function(_, msg, autor, _, _, _, _, _, _, nombre)
    if not R:EsSuCanal(nombre) or type(msg) ~= "string" or msg:sub(1, 5) ~= R.PROTO .. ";" then return end
    autor = autor and autor:gsub("%-.*$", "")
    if not autor or autor == me then return end
    local c = {}
    for campo in (msg .. ";"):gmatch("([^;]*);") do c[#c + 1] = campo end
    local tipo = c[2]
    table.remove(c, 1); table.remove(c, 1)
    for _, f in ipairs(handlers[tipo] or {}) do
        local ok, err = pcall(f, c, autor)
        if not ok then geterrorhandler()(err) end
    end
end)

-------------------------------------------------------------------------------
-- Presencia
-------------------------------------------------------------------------------
local function MiSpec()
    local mejor, nombre = -1, nil
    for i = 1, GetNumTalentTabs() or 0 do
        local n, _, pts = GetTalentTabInfo(i)
        if (pts or 0) > mejor then mejor, nombre = pts or 0, n end
    end
    return mejor > 0 and nombre or ""
end
function R:Hola(forzar)
    if not forzar and time() - ultimoH < 90 then return end
    ultimoH = time()
    local _, cls = UnitClass("player")
    local mio = W.GearScore and W.GearScore.mio
    local d = W.db.red
    self:Enviar("H", W.VERSION, cls, UnitLevel("player"), mio and mio.gs or 0, W.Limpio(MiSpec(), 24), W.Limpio(GetGuildInfo("player") or "", 32),
        (UnitFactionGroup("player") or ""):sub(1, 1), W.Limpio(d.estado, 10), W.Limpio(d.lema, 80))
end
function R:Preguntar()
    if time() - ultimoQ < 30 then return false end
    ultimoQ = time()
    return self:Enviar("Q")
end
function R:Lema(texto)
    W.db.red.lema = W.Limpio(strtrim(texto or ""), 80)
    W:Print(W.db.red.lema ~= "" and ("Tu lema en la Red: " .. W.db.red.lema) or "Lema borrado.")
    self:Hola(true)
    W:Fire("RED")
end
function R:Estado(e) W.db.red.estado = e or ""; self:Hola(true); W:Fire("RED") end

R:On("H", function(c, quien)
    local g = W.db.red.gente
    local p = g[quien] or { primera = time() }
    g[quien] = p
    p.ver, p.clase, p.nivel, p.gs = c[1], c[2], tonumber(c[3]), tonumber(c[4])
    p.spec, p.hermandad, p.faccion, p.estado, p.lema = c[5], c[6], c[7], c[8], c[9]
    p.t = time()
    W:Fire("RED", quien)
end)
R:On("Q", function(_, quien)
    local g = W.db.red.gente
    if not g[quien] then g[quien] = { primera = time(), t = time() } else g[quien].t = time() end
    W:After(1 + math.random() * 6, function() R:Hola() end)
end)

-- conectados: vistos en los últimos 12 minutos (la presencia se repite cada 5)
function R:Conectados()
    local n, lim = 0, time() - 720
    for _, p in pairs(W.db.red.gente) do if (p.t or 0) >= lim then n = n + 1 end end
    return n + (self:Activa() and 1 or 0)
end
function R:Gente(todos)
    local out, lim = {}, time() - 720
    for nombre, p in pairs(W.db.red.gente) do
        if todos or (p.t or 0) >= lim then
            local x = { nombre = nombre, online = (p.t or 0) >= lim }
            for k, v in pairs(p) do x[k] = v end
            out[#out + 1] = x
        end
    end
    return out
end

-------------------------------------------------------------------------------
-- Versiones
-------------------------------------------------------------------------------
function R:MisVersiones()
    local t = {}
    for _, a in ipairs(self.CATALOGO) do
        local v = self.MiVersion(a[1])
        if v then t[#t + 1] = a[1] .. "=" .. v end
    end
    return t
end
function R:EnviarVersiones(forzar)
    if not forzar and time() - ultimoV < 300 then return end
    ultimoV = time()
    local t, partes, cur = self:MisVersiones(), {}, ""
    for _, s in ipairs(t) do
        if #cur + #s + 1 > 200 then partes[#partes + 1] = cur; cur = s else cur = cur == "" and s or (cur .. "," .. s) end
    end
    if cur ~= "" then partes[#partes + 1] = cur end
    for i, p in ipairs(partes) do self:Enviar("V", i, #partes, p) end
end
function R:PedirVersiones() self:Enviar("VQ"); self:EnviarVersiones(true) end

local function Anotar(quien, cod, v)
    R.addons[quien] = R.addons[quien] or {}
    R.addons[quien][cod] = v
    local vs = W.db.red.versiones
    local cur = vs[cod]
    if not cur or W.CompararVersion(v, cur.v) > 0 then
        vs[cod] = { v = v, quien = quien, t = time() }
        -- aviso una vez por versión si tú la llevas más vieja
        local mia = R.MiVersion(cod)
        local clave = cod .. v
        if mia and W.CompararVersion(v, mia) > 0 and not W.db.red.avisadas[clave] then
            W.db.red.avisadas[clave] = true
            local a = R.POR_COD[cod]
            W:Print(format("Hay una versión más nueva de |cffffd152%s|r: %s (tú llevas %s; la lleva %s). Mira el Vigía de versiones.", a and a[3] or cod, v, mia, quien))
        end
    end
end
R:On("V", function(c, quien)
    for par in (c[3] or ""):gmatch("[^,]+") do
        local cod, v = par:match("^(%w+)=(.+)$")
        if cod and R.POR_COD[cod] then Anotar(quien, cod, v) end
    end
    W:Fire("VERSIONES", quien)
end)
R:On("VQ", function() W:After(2 + math.random() * 8, function() R:EnviarVersiones() end) end)

-------------------------------------------------------------------------------
-- Arranque
-------------------------------------------------------------------------------
W:OnLogin(function()
    -- limpieza: fuera quien no se ve desde hace 45 días
    local lim = time() - 45 * 86400
    for n, p in pairs(W.db.red.gente) do if (p.t or 0) < lim then W.db.red.gente[n] = nil end end
    -- mis versiones cuentan como vistas
    for _, s in ipairs(R:MisVersiones()) do local cod, v = s:match("^(%w+)=(.+)$"); Anotar(me, cod, v) end
    W:After(9, function() R:Unirse() end)
    W:After(14, function() R:Hola(true); R:Preguntar() end)
    W:After(24, function() R:EnviarVersiones(true) end)
    W:Every(300, function()
        if not W.db.red.on then return end
        if not R:Indice() then R:Unirse() return end
        R:Hola(true)
    end)
    W:Every(1800, function() R:EnviarVersiones(true) end)
end)
W:On("PLAYER_LEVEL_UP", function() W:After(2, function() R:Hola(true) end) end)
W:On("PLAYER_GUILD_UPDATE", function() W:After(2, function() R:Hola() end) end)
