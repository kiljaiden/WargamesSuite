--[[
    Wargames Suite - GearScore Scanner (GearScore 3.0 + BonusScanner 2.0)
    Integra GearScore 3.1.17 (Mirrikat45) y BonusScanner Continued 5.3 (edición UltimoWoW) en un solo módulo, con sus
    fallos corregidos:
      * el GearScore salía bajo la primera vez que inspeccionabas a alguien (objetos sin caché se contaban como 0):
        ahora se reintenta hasta tenerlos todos y se marca "incompleto" mientras tanto;
      * división por cero en el nivel medio sin objetos; variables globales sueltas; colores con el verde y el azul
        cambiados; la puntuación por especialización contaminaba unas especializaciones con otras;
      * la comparación de mejoras usaba variables inexistentes (no la llevamos: lo que importa es la afinidad).
    Tablas en Data/GearScoreTablas.lua; lector de estadísticas en Core/Escaner.lua.
    Comparte la puntuación con quien tenga Wargames Suite (WGS4: GS y GQ).
]]
local W = WGS
local UI = W.UI
local C = UI.C
local T = W.GSTablas
local E = W.Escaner

local G = {}
W.GearScore = G
G.VERSION = "3.0"
local function CFG() return W.db.gs end
local floor = math.floor

-------------------------------------------------------------------------------
-- Puntuaciones
-------------------------------------------------------------------------------
-- puntuación de un objeto: score, nivel, r, g, b  (o score mínimo y máximo de una ficha)
function G.Item(link)
    if not link then return 0 end
    local id = tonumber(link:match("item:(%d+)"))
    local lo, hi, nivel = T.Ficha(id)
    if lo then return lo, nivel, hi end
    local name, _, rar, lvl, _, _, _, _, loc = GetItemInfo(link)
    if not name then return nil end
    local s, nv = T.Puntuacion(lvl, rar, loc)
    return s, nv
end

-- puntuación de una unidad: gs, nivel medio, completo (todos los objetos en caché)
function G.Unidad(unit)
    if not UnitExists(unit) or not UnitIsPlayer(unit) then return nil end
    local _, cls = UnitClass(unit)
    local gs, niveles, n, completo = 0, 0, 0, true
    local mh, oh = GetInventoryItemLink(unit, 16), GetInventoryItemLink(unit, 17)
    local titan = 1
    if mh and oh then
        local l1, l2 = select(9, GetItemInfo(mh)), select(9, GetItemInfo(oh))
        if l1 == "INVTYPE_2HWEAPON" or l2 == "INVTYPE_2HWEAPON" then titan = T.TITAN end
    end
    for _, slot in ipairs(T.RANURAS_PERSONAJE) do
        local link = GetInventoryItemLink(unit, slot)
        if link then
            local s, nv = G.Item(link)
            if not s then
                completo = false
            else
                if cls == "HUNTER" then
                    if slot == 16 or slot == 17 then s = s * T.CAZADOR.melee elseif slot == 18 then s = s * T.CAZADOR.distancia end
                end
                if slot == 16 or slot == 17 then s = s * titan end
                gs = gs + s
                if nv and nv > 0 then niveles = niveles + nv; n = n + 1 end
            end
        end
    end
    return floor(gs), n > 0 and floor(niveles / n + 0.5) or 0, completo
end

-------------------------------------------------------------------------------
-- Base de datos (propia + inspecciones + lo que comparten los demás)
-------------------------------------------------------------------------------
local function DB() return CFG().players end
function G.Get(name) return name and DB()[name] end

-- análisis completo de una unidad: GS, nivel, estadísticas, afinidad por especialización, encantamientos y gemas
function G.Analizar(unit)
    local gs, ilvl, completo = G.Unidad(unit)
    if not gs then return nil end
    local name = UnitName(unit)
    local _, cls = UnitClass(unit)
    local eq = E.Equipo(unit)
    local specs = {}
    for i, sp in ipairs(T.SPECS[cls] or {}) do
        local pct, mot = T.Afinidad(sp, eq.stats, eq)
        specs[i] = { nombre = sp.nombre, rol = sp.rol, pct = pct, motivos = mot }
    end
    local best
    for _, s in ipairs(specs) do if not best or s.pct > best.pct then best = s end end
    return { name = name, gs = gs, ilvl = ilvl, class = cls, completo = completo and not eq.incompleto, eq = eq, specs = specs, best = best,
        level = UnitLevel(unit), guild = GetGuildInfo(unit), unit = unit }
end

local function Guardar(a, by)
    if not a or not a.name or a.gs <= 0 then return end
    local prev = DB()[a.name]
    -- un análisis incompleto no pisa uno completo reciente
    if prev and prev.completo and not a.completo and time() - (prev.t or 0) < 3600 then return end
    DB()[a.name] = { gs = a.gs, ilvl = a.ilvl, class = a.class, t = time(), by = by or UnitName("player"), completo = a.completo,
        spec = a.best and a.best.nombre, pct = a.best and floor(a.best.pct * 100), enc = a.eq and #a.eq.sinEncantar or nil,
        gemas = a.eq and a.eq.gemasVacias or nil, level = a.level, guild = a.guild }
end

-- recorta lo viejo
local function Podar()
    local lim = time() - (CFG().days or 30) * 86400
    for n, r in pairs(DB()) do if (r.t or 0) < lim then DB()[n] = nil end end
end

-------------------------------------------------------------------------------
-- Compartir (WGS4)
-------------------------------------------------------------------------------
local function Mensaje(name, r)
    return table.concat({ name, r.gs, r.ilvl or 0, r.class or "", r.t or time(), (r.spec or ""):gsub(":", ""), r.pct or 0, r.enc or -1, r.gemas or -1 }, ":")
end
local lastSend = 0
function G.Compartir(force)
    if not CFG().share then return end
    if not force and GetTime() - lastSend < 30 then return end
    lastSend = GetTime()
    local me = UnitName("player")
    local r = DB()[me]
    if not r then return end
    local msg = Mensaje(me, r)
    if IsInGuild() then W:SendComm("GS", msg, "GUILD") end
    if W:InGroup() then W:SendComm("GS", msg) end
end
W:OnComm("GS", function(payload, sender)
    local name, gs, ilvl, cls, t, spec, pct, enc, gem = strsplit(":", payload)
    gs, t = tonumber(gs), tonumber(t)
    if not name or not gs or name ~= sender then return end           -- cada uno manda solo su propia puntuación
    local prev = DB()[name]
    if prev and (prev.t or 0) > t and prev.by == UnitName("player") then return end   -- mi inspección es más nueva
    DB()[name] = { gs = gs, ilvl = tonumber(ilvl), class = cls ~= "" and cls or nil, t = t, by = name, completo = true,
        spec = spec ~= "" and spec or nil, pct = tonumber(pct), enc = tonumber(enc) ~= -1 and tonumber(enc) or nil,
        gemas = tonumber(gem) ~= -1 and tonumber(gem) or nil }
end)
W:OnComm("GQ", function(_, sender)
    local r = DB()[UnitName("player")]
    if r and CFG().share then W:SendComm("GS", Mensaje(UnitName("player"), r), "WHISPER", sender) end
end)

-------------------------------------------------------------------------------
-- Otros GearScore: GearScore 3.x (base GS_Data y mensajes GSY de la hermandad), GearScore2 y GearScoreLite.
-- Rellenan lo que no tengamos medido; nunca pisan una inspección nuestra más reciente.
-------------------------------------------------------------------------------
local CLASES_GS = { WA = "WARRIOR", DK = "DEATHKNIGHT", PA = "PALADIN", SH = "SHAMAN", HU = "HUNTER",
    DR = "DRUID", RO = "ROGUE", WK = "WARLOCK", PR = "PRIEST", MA = "MAGE" }
-- GearScore guarda la fecha como AAAAMMDDhhmm (hora del servidor)
local function FechaGS(n)
    n = tonumber(n)
    if not n or n < 200001010000 then return nil end
    local t = time({ year = floor(n / 1e8), month = floor(n / 1e6) % 100, day = floor(n / 1e4) % 100, hour = floor(n / 100) % 100, min = n % 100 })
    return t
end
local function Valido(gs) gs = tonumber(gs); return gs and gs > 0 and gs < 20000 and gs end

-- guarda lo que traen los otros si no tenemos nada mejor
function G.Adoptar(name, x)
    if not name or name == "" or not x or not Valido(x.gs) then return end
    if name == UnitName("player") then return end
    local prev = DB()[name]
    local t = x.t or time()
    if prev then
        if (prev.t or 0) >= t then return end
        -- lo medido por nosotros vale más que lo de otro accesorio de los últimos 10 minutos
        if not prev.fuente and prev.completo and t - (prev.t or 0) < 600 then return end
    end
    DB()[name] = { gs = floor(x.gs), ilvl = tonumber(x.ilvl) and floor(tonumber(x.ilvl) + 0.5) or (prev and prev.ilvl), class = x.class or (prev and prev.class),
        t = t, by = x.by or x.fuente, completo = true, fuente = x.fuente, level = prev and prev.level, guild = prev and prev.guild }
    if G.page and G.page:IsVisible() then G.Refresh() end
    return DB()[name]
end

local function LiteActivo() return IsAddOnLoaded("GearScoreLite") or IsAddOnLoaded("GearScoreLite_Reborn") or IsAddOnLoaded("GearScoreLiteReborn") end

-- lo que saben los demás accesorios de esta persona (el más reciente)
function G.Externo(name, unit)
    if not CFG().legado or not name or name == UnitName("player") then return nil end
    local best
    local function Tomar(gs, ilvl, cls, t, fuente)
        gs = Valido(gs)
        if not gs then return end
        if not best or (t or 0) > (best.t or 0) then best = { gs = gs, ilvl = ilvl, class = cls, t = t or time(), fuente = fuente } end
    end
    local realm = GS_Data and type(GS_Data) == "table" and GS_Data[GetRealmName()]
    local r = type(realm) == "table" and type(realm.Players) == "table" and realm.Players[name]
    if type(r) == "table" then Tomar(r.GearScore, r.Average, CLASES_GS[r.Class or ""], FechaGS(r.Date), "GearScore") end
    if unit and UnitExists(unit) and UnitIsPlayer(unit) and UnitName(unit) == name then
        local _, cls = UnitClass(unit)
        if type(GS_GetRecord) == "function" then          -- GearScore2: su inspección guarda también la puntuación clásica
            local ok, rec = pcall(GS_GetRecord, unit)
            if ok and type(rec) == "table" then Tomar(rec.legacy, rec.average, cls, time(), "GearScore2") end
        end
        -- GearScoreLite calcula al momento: solo vale con el equipo de verdad, no con el que se ve
        if LiteActivo() and type(GearScore_GetScore) == "function" and G.Listo(unit) then
            local ok, gs, avg = pcall(GearScore_GetScore, name, unit)
            if ok then Tomar(gs, avg, cls, time(), "GearScoreLite") end
        end
    end
    return best
end

function G.Importar(name, unit)
    local x = G.Externo(name, unit)
    if x then return G.Adoptar(name, x) end
end

-- lo que dejó guardado el GearScore clásico (en esta cuenta), una vez al entrar
local function ImportarBase()
    local realm = GS_Data and type(GS_Data) == "table" and GS_Data[GetRealmName()]
    if type(realm) ~= "table" or type(realm.Players) ~= "table" then return end
    local lim, n = time() - (CFG().days or 30) * 86400, 0
    for name, r in pairs(realm.Players) do
        local t = type(r) == "table" and FechaGS(r.Date)
        if t and t >= lim and t <= time() + 86400 and G.Adoptar(name, { gs = r.GearScore, ilvl = r.Average, class = CLASES_GS[r.Class or ""], t = t, fuente = "GearScore", by = r.Scanned }) then n = n + 1 end
    end
    if n > 0 then W:Print(format("GearScore Scanner: %d puntuaciones tomadas del GearScore clásico.", n)) end
end

-- mensajes GSY del GearScore clásico: Nombre$GS$Fecha$Clase$Media$Raza$Facción$Zona$Nivel$Hermandad$QuiénLoVio$equipo...
W:On("CHAT_MSG_ADDON", function(_, prefix, msg, canal, sender)
    if prefix ~= "GSY" or not CFG().legado or type(msg) ~= "string" then return end
    if sender == UnitName("player") then return end
    local tbl = {}
    for v in msg:gmatch("[^$]+") do tbl[#tbl + 1] = v end
    local name, t = tbl[1], FechaGS(tbl[3])
    if not name or name:find("[%s%d<>%$]") or not t or t > time() + 86400 then return end
    if (tonumber(tbl[9]) or 0) < 1 then return end
    local por = tbl[11] and tbl[11] ~= " " and tbl[11] or sender
    if por == "LOLGearScore" or por == "GearScoreBreaker" then return end      -- los mismos filtros del original
    G.Adoptar(name, { gs = tonumber(tbl[2]), ilvl = tonumber(tbl[5]), class = CLASES_GS[tbl[4] or ""], t = t, fuente = "GearScore", by = por })
end)

-- pedir a la hermandad (quien lleve el GearScore clásico contesta con lo que tenga guardado)
local pedidos, ultimoPedido = {}, 0
function G.PedirLegado(name)
    if not CFG().legado or not name or not IsInGuild() or InCombatLockdown() then return end
    if GetTime() - ultimoPedido < 5 or (pedidos[name] and GetTime() - pedidos[name] < 600) then return end
    ultimoPedido, pedidos[name] = GetTime(), GetTime()
    SendAddonMessage("GSY_Request", name, "GUILD")
end

-------------------------------------------------------------------------------
-- Tu propio equipo
-------------------------------------------------------------------------------
local selfTask, tries = nil, 0
function G.Propio()
    local a = G.Analizar("player")
    if not a then return end
    if not a.completo and tries < 8 then
        tries = tries + 1
        if selfTask then W:Cancel(selfTask) end
        selfTask = W:After(1.5, G.Propio)
    else
        tries = 0
    end
    Guardar(a)
    G.mio = a
    G.Compartir()
    if G.page and G.page:IsVisible() then G.Refresh() end
    G.PaperDoll()
end
W:OnLogin(function()
    Podar()
    W:After(8, ImportarBase)
    W:After(5, G.Propio)
    W:After(20, function() G.Compartir(true) end)
end)
W:On("PLAYER_EQUIPMENT_CHANGED", function() W:After(0.5, G.Propio) end)
W:On("UNIT_INVENTORY_CHANGED", function(_, unit) if unit == "player" then W:After(1, G.Propio) end end)

-------------------------------------------------------------------------------
-- Inspección: la propia del juego, la de la cola de banda y al pasar el ratón
-------------------------------------------------------------------------------
G.inspeccion = nil        -- unidad que inspeccionamos nosotros

-- ¿Ha contestado ya el servidor por esta persona? Hasta entonces el juego solo da el equipo a la vista
-- (el que se ve en el modelo): sin gemas ni encantamientos. Leerlo antes era lo que dejaba las gemas a cero.
local insp = { guid = nil, listo = false }
hooksecurefunc("NotifyInspect", function(u)
    local g = u and UnitGUID(u)
    if g ~= insp.guid then insp.guid, insp.listo = g, false end
end)
hooksecurefunc("ClearInspectPlayer", function() insp.guid, insp.listo = nil, false end)
W:On("INSPECT_TALENT_READY", function() if insp.guid then insp.listo = true end end)
function G.Listo(unit)
    if not unit or not UnitExists(unit) then return false end
    if UnitIsUnit(unit, "player") then return true end
    -- Centinela sigue la inspección también cuando su ventana frena las peticiones de otros accesorios
    local CUI = _G.Centinela_UI
    if CUI and CUI.IsInspectDataFor then
        local ok, si = pcall(CUI.IsInspectDataFor, CUI, unit)
        if ok then return si and true or false end
    end
    return insp.listo and UnitGUID(unit) == insp.guid
end

local retry = {}
local function DespuesDeInspeccion(unit, espera)
    if not unit or not UnitExists(unit) then return end
    local name = UnitName(unit)
    if not G.Listo(unit) then
        espera = (espera or 0) + 1
        if espera <= 8 then
            W:After(0.75, function() if UnitName(unit) == name then DespuesDeInspeccion(unit, espera) end end)
        elseif G.Importar then
            G.Importar(name, unit)        -- el servidor no contestó: lo que sepan los otros GearScore
        end
        return
    end
    local a = G.Analizar(unit)
    if not a then return end
    Guardar(a)
    G.ultimo = a
    name = a.name
    if not a.completo then
        retry[name] = (retry[name] or 0) + 1
        if retry[name] <= 5 then W:After(1, function() if UnitName(unit) == name then DespuesDeInspeccion(unit) end end) end
    else retry[name] = nil end
    if G.page and G.page:IsVisible() then G.Refresh() end
    G.InspectFrame(a)
end
W:On("INSPECT_TALENT_READY", function()
    local unit = G.inspeccion
    if InspectFrame and InspectFrame:IsShown() and InspectFrame.unit then unit = InspectFrame.unit end
    if not unit then
        -- la respuesta puede ser de una inspección de otro accesorio (Centinela, GearScore...): se busca de quién es
        local cand = { "target", "mouseover", "focus" }
        for i = 1, 4 do cand[#cand + 1] = "party" .. i end
        for i = 1, 40 do cand[#cand + 1] = "raid" .. i end
        for _, u in ipairs(cand) do
            if UnitExists(u) and UnitIsPlayer(u) and not UnitIsUnit(u, "player") and (UnitGUID(u) == insp.guid or G.Listo(u)) then unit = u break end
        end
    end
    W:After(0.2, function() DespuesDeInspeccion(unit) end)
    G.inspeccion = nil
end)
function G.Inspeccionar(unit)
    if not unit or not UnitExists(unit) or not UnitIsPlayer(unit) then return false, "Selecciona a un jugador." end
    if UnitIsUnit(unit, "player") then G.Propio(); G.ultimo = G.mio; return true end
    -- con la ventana de inspección del juego abierta sobre esa persona, sus datos ya están: se leen directamente
    if InspectFrame and InspectFrame:IsShown() and InspectFrame.unit and UnitName(InspectFrame.unit) == UnitName(unit) then
        DespuesDeInspeccion(InspectFrame.unit)
        return true
    end
    if InCombatLockdown() then return false, "No se puede inspeccionar en combate." end
    if not CanInspect(unit) then return false, "No se puede inspeccionar a " .. (UnitName(unit) or "?") .. "." end
    if not CheckInteractDistance(unit, 1) then return false, (UnitName(unit) or "?") .. " está demasiado lejos (acércate a unos 28 m)." end
    if InspectFrame and InspectFrame:IsShown() then HideUIPanel(InspectFrame) end
    G.inspeccion = unit
    local name = UnitName(unit)
    NotifyInspect(unit)
    -- si el servidor no avisa (INSPECT_TALENT_READY), se lee igualmente al poco
    W:After(1.5, function() if G.inspeccion == unit and UnitName(unit) == name then G.inspeccion = nil; DespuesDeInspeccion(unit) end end)
    return true
end
-- cola de la banda (uno cada 1,5 s)
local queue = {}
function G.InspeccionarBanda()
    wipe(queue)
    for _, m in ipairs(W:Roster()) do if m.unit ~= "player" then queue[#queue + 1] = m.unit end end
    G.Propio()
    W:Print("Inspeccionando a " .. #queue .. " miembros (los que estén cerca).")
end
local qf = CreateFrame("Frame")
qf:SetScript("OnUpdate", function(self, el)
    self.a = (self.a or 0) + el
    if self.a < 1.5 then return end
    self.a = 0
    if #queue == 0 or G.inspeccion or InCombatLockdown() then return end
    for i = 1, #queue do
        local u = table.remove(queue, 1)
        if (G.Inspeccionar(u)) then return end
    end
end)

-------------------------------------------------------------------------------
-- Tooltips
-------------------------------------------------------------------------------
local function Edad(t)
    local d = time() - (t or 0)
    if d < 3600 then return floor(d / 60) .. " min" elseif d < 86400 then return floor(d / 3600) .. " h" end
    return floor(d / 86400) .. " d"
end
local lastMouse = 0
GameTooltip:HookScript("OnTooltipSetUnit", function(tt)
    if not CFG().tipUnit then return end
    local _, unit = tt:GetUnit()
    if not unit or not UnitIsPlayer(unit) then return end
    local name = UnitName(unit)
    if UnitIsUnit(unit, "player") and not G.mio then G.Propio() end
    local r = DB()[name]
    -- sin datos propios: lo que sepan los otros GearScore (y se pregunta a la hermandad)
    if (not r or r.fuente) and not UnitIsUnit(unit, "player") then
        r = G.Importar(name, unit) or DB()[name]
        if not r then G.PedirLegado(name) end
    end
    -- al pasar el ratón: inspección silenciosa si no lo tenemos o es viejo
    if CFG().autoInspect and (not r or r.fuente or time() - (r.t or 0) > 600) and GetTime() - lastMouse > 3 and not UnitIsUnit(unit, "player") then
        lastMouse = GetTime()
        if not G.Inspeccionar(unit) and not r and (UnitInRaid(unit) or UnitInParty(unit)) then W:SendComm("GQ", "", "WHISPER", name) end
    end
    if r then
        local rr, gg, bb, q = T.Calidad(r.gs)
        tt:AddDoubleLine("GearScore: " .. r.gs .. (r.completo == false and " (incompleto)" or ""), q .. (r.ilvl and r.ilvl > 0 and ("  ·  iLvl " .. r.ilvl) or ""), rr, gg, bb, rr, gg, bb)
        if r.fuente then tt:AddLine("Dato de " .. r.fuente .. (r.by and r.by ~= r.fuente and (" (visto por " .. r.by .. ")") or ""), 0.5, 0.5, 0.5) end
        if CFG().tipSpec and r.spec then tt:AddLine(format("Equipo de %s: %d %%", r.spec, r.pct or 0), 0.7, 0.75, 0.85) end
        if CFG().tipSpec and ((r.enc or 0) > 0 or (r.gemas or 0) > 0) then
            tt:AddLine(format("|cffff6a60%s%s|r", (r.enc or 0) > 0 and (r.enc .. " sin encantar  ") or "", (r.gemas or 0) > 0 and (r.gemas .. " ranuras vacías") or ""))
        end
        if not UnitIsUnit(unit, "player") and time() - (r.t or 0) > 1800 then tt:AddLine("Visto hace " .. Edad(r.t), 0.5, 0.5, 0.5) end
        tt:Show()
    end
end)
local function TipItem(tt)
    if not CFG().tipItem then return end
    local _, link = tt:GetItem()
    if not link then return end
    local s, nv, hi = G.Item(link)
    if not s or (s <= 0 and not hi) then return end
    local r, g, b = T.Calidad(s / ((T.RANURA[select(9, GetItemInfo(link)) or ""] or { mod = 1 }).mod or 1) * 12.25)   -- color como en GearScore: el objeto llevado a la escala de un equipo completo
    if hi and hi ~= s then tt:AddLine(format("GearScore: %d - %d (según la pieza)", s, hi), r, g, b)
    else tt:AddDoubleLine("GearScore: " .. s, nv and nv > 0 and ("iLvl " .. nv) or "", r, g, b, 0.8, 0.8, 0.8) end
    tt:Show()
end
for _, t in ipairs({ GameTooltip, ItemRefTooltip, ShoppingTooltip1, ShoppingTooltip2 }) do
    if t then t:HookScript("OnTooltipSetItem", TipItem) end
end

-------------------------------------------------------------------------------
-- Ficha de personaje y de inspección
-------------------------------------------------------------------------------
-- placa con el GearScore encima del nombre, fuera del marco (ficha de personaje y de inspección)
local function Placa(parent, nameText, frame)
    local f = CreateFrame("Frame", nil, parent)
    f:SetSize(240, 22)
    if nameText then f:SetPoint("BOTTOM", nameText, "TOP", 0, 16) else f:SetPoint("BOTTOM", frame, "TOP", 0, 2) end
    f:SetFrameStrata("HIGH")
    UI.Panel(f, { 0.03, 0.035, 0.045, 0.92 }, { 0.35, 0.38, 0.45 })
    f.t = UI.Text(f, 12, { 1, 1, 1 }, "body", "OUTLINE"); f.t:SetPoint("CENTER", 0, 0)
    f.Set = function(self, gs, ilvl, spec)
        self.t:SetText(T.Hex(gs) .. "GearScore " .. gs .. "|r  ·  iLvl " .. (ilvl or 0) .. (spec and ("  ·  " .. spec) or ""))
        self:SetWidth(math.max(160, self.t:GetStringWidth() + 20))
        self:Show()
    end
    f:Hide()
    return f
end
local pdText, inText

-- ¿Lleva la ficha de personaje el diseño de Centinela? Entonces el GearScore va dentro de su panel de estadísticas.
local function PanelCentinela()
    local CUI = _G.Centinela_UI
    local CP = CUI and CUI.CharacterPanel
    if not CP or not CP.Enabled then return nil end
    local ok, on = pcall(CP.Enabled, CP)
    return ok and on and CP or nil
end
G.PanelCentinela = PanelCentinela

-- datos para la ficha de Centinela (Centinela_UI/modules/characterpanel/sidebar.lua)
function G.Ficha()
    if not CFG().frames then return nil end
    local r = DB()[UnitName("player")]
    if not r then return nil end
    local rr, gg, bb, q = T.Calidad(r.gs)
    return { gs = r.gs, ilvl = r.ilvl, calidad = q, r = rr, g = gg, b = bb, spec = r.spec, pct = r.pct, enc = r.enc, gemas = r.gemas,
        completo = r.completo }
end
function G.EnFicha() return CFG().frames and true or false end
function G.AbrirPagina() W:Show("gearscore") end

function G.PaperDoll()
    if not CharacterFrame or not PaperDollFrame then return end
    local CP = PanelCentinela()
    if CP then
        if pdText then pdText:Hide() end
        if CharacterFrame:IsShown() then
            if CP.ApplyGearSummaryVisibility then pcall(CP.ApplyGearSummaryVisibility) elseif CP.RefreshSidebar then pcall(CP.RefreshSidebar) end
        end
        return
    end
    if not pdText then pdText = Placa(PaperDollFrame, CharacterNameText, CharacterFrame) end
    local r = DB()[UnitName("player")]
    if r and CFG().frames then pdText:Set(r.gs, r.ilvl, r.spec and (r.spec .. " " .. (r.pct or 0) .. "%")) else pdText:Hide() end
end
-- al abrir la ficha se repinta (por si se activa o desactiva el panel de Centinela)
W:OnLogin(function() if PaperDollFrame then PaperDollFrame:HookScript("OnShow", function() G.PaperDoll() end) end end)
function G.InspectFrame(a)
    if not InspectPaperDollFrame or not CFG().frames then return end
    if not inText then inText = Placa(InspectPaperDollFrame, InspectNameText, InspectFrame) end
    if a and InspectFrame:IsShown() and InspectFrame.unit and UnitName(InspectFrame.unit) == a.name then
        inText:Set(a.gs, a.ilvl, a.best and (a.best.nombre .. " " .. floor(a.best.pct * 100) .. "%"))
    else inText:Hide() end
end
W:On("ADDON_LOADED", function(_, name) if name == "Blizzard_InspectUI" and InspectFrame then InspectFrame:HookScript("OnHide", function() if inText then inText:Hide() end end) end end)

-------------------------------------------------------------------------------
-- Comandos: /wgs gs [nombre]  (y /gs si ningún otro addon lo usa)
-------------------------------------------------------------------------------
function G.Comando(arg)
    arg = (arg or ""):gsub("^%s+", ""):gsub("%s+$", "")
    if arg == "" then W:Show("gearscore") return end
    local nom = arg:sub(1, 1):upper() .. arg:sub(2):lower()
    local r = DB()[arg] or DB()[nom] or G.Importar(arg) or G.Importar(nom)
    if not r then G.PedirLegado(nom) end
    if r then W:Print(format("%s: %sGearScore %d|r · iLvl %d%s · hace %s", arg, T.Hex(r.gs), r.gs, r.ilvl or 0, r.spec and (" · " .. r.spec .. " " .. (r.pct or 0) .. "%") or "", Edad(r.t)))
    else W:Print("No tengo la puntuación de " .. arg .. ". Inspecciónalo o espera a que la comparta.") end
end
W:OnLogin(function()
    if not SlashCmdList["GEARSCORE"] and not SlashCmdList["GEARSCORELITE"] and not SlashCmdList["GS"] then
        SLASH_WGSGEARSCORE1 = "/gs"
        SLASH_WGSGEARSCORE2 = "/gearscore"
        SlashCmdList["WGSGEARSCORE"] = G.Comando
    end
    local otros = {}
    for _, n in ipairs({ "GearScore", "GearScoreLite", "GearScore2", "BonusScanner" }) do if IsAddOnLoaded(n) then otros[#otros + 1] = n end end
    if #otros > 0 then
        W:Print("GearScore Scanner también lee los datos de " .. table.concat(otros, ", ") .. ". Si el tooltip enseña la puntuación dos veces, apaga el GearScore del otro accesorio o la línea de Wargames en Fórmula y ajustes.")
    end
end)

-------------------------------------------------------------------------------
-- Página del Cuartel
-------------------------------------------------------------------------------
local section = W:RegisterSection({
    key = "gearscore", name = "GearScore Scanner", slash = "gs", order = 25, icon = "Interface\\Icons\\INV_Misc_Spyglass_02",
    desc = "GearScore 3.0 y BonusScanner 2.0 en uno: puntuación, estadísticas del equipo, encantamientos y gemas, afinidad por especialización y la banda.",
})
section.status = function()
    local r = DB()[UnitName("player")]
    return r and ("GearScore " .. r.gs) or "sin calcular"
end

local CATS = {
    { "Atributos", { "STR", "AGI", "STA", "INT", "SPI" } },
    { "Combate", { "ATTACKPOWER", "RANGEDATTACKPOWER", "CRIT", "TOHIT", "HASTE", "EXPERTISE", "ARMORPEN", "DPSMAIN", "DPSRANGED" } },
    { "Hechizos", { "SPELLPOW", "SPELLPEN", "MANAREG" } },
    { "Defensa", { "ARMOR", "DEFENSE", "DODGE", "PARRY", "BLOCK", "BLOCKVALUE", "RESILIENCE", "HEALTH" } },
    { "Resistencias", { "ARCANERES", "FIRERES", "FROSTRES", "NATURERES", "SHADOWRES" } },
}
-- conversión del índice a % a nivel 80
local CONV = { CRIT = 45.91, TOHIT = 32.79, HASTE = 32.79, DODGE = 45.25, PARRY = 45.25, BLOCK = 16.39, RESILIENCE = 94.27, ARMORPEN = 13.99 }
local function StatLine(k, v)
    local extra = ""
    if CONV[k] then extra = format("  |cff8a93a2(%.2f %%)|r", v / CONV[k]) end
    if k == "EXPERTISE" then extra = format("  |cff8a93a2(%d de pericia)|r", v / 8.2) end
    if k == "DEFENSE" then extra = format("  |cff8a93a2(%d de defensa)|r", 400 + v / 4.92) end
    if k == "DPSMAIN" or k == "DPSRANGED" then return format("%s: |cffffffff%.1f|r", T.NOMBRE_STAT[k] or k, v) end
    return format("%s: |cffffffff%d|r%s", T.NOMBRE_STAT[k] or k, v, extra)
end

-- vista estilo armería de un análisis (sirve para ti y para quien inspecciones):
-- modelo 3D con las piezas alrededor, estadísticas del equipo y afinidad por especialización
local LEFT_SLOTS, RIGHT_SLOTS, BOTTOM_SLOTS = { 1, 2, 3, 15, 5, 9 }, { 10, 6, 7, 8, 11, 12, 13, 14 }, { 16, 17, 18 }
local SLOT_BG = { [1] = "Head", [2] = "Neck", [3] = "Shoulder", [15] = "Chest", [5] = "Chest", [9] = "Wrists", [10] = "Hands", [6] = "Waist",
    [7] = "Legs", [8] = "Feet", [11] = "Finger", [12] = "Finger", [13] = "Trinket", [14] = "Trinket", [16] = "MainHand", [17] = "SecondaryHand", [18] = "Ranged" }

local function SlotButton(parent, slot)
    local b = CreateFrame("Button", nil, parent); b:SetSize(38, 38)
    UI.Panel(b, { 0, 0, 0 }, { 0.3, 0.3, 0.3 })
    b.icon = b:CreateTexture(nil, "ARTWORK"); b.icon:SetPoint("TOPLEFT", 2, -2); b.icon:SetPoint("BOTTOMRIGHT", -2, 2); b.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
    b.lvl = UI.Text(b, 10, { 1, 1, 1 }, "body", "OUTLINE"); b.lvl:SetPoint("BOTTOMRIGHT", -1, 1)
    b.warn = UI.Text(b, 11, C.bad, nil, "OUTLINE"); b.warn:SetPoint("TOPRIGHT", -1, -1)
    b.gem = b:CreateTexture(nil, "OVERLAY"); b.gem:SetSize(12, 12); b.gem:SetPoint("TOPLEFT", 1, -1)
    b.gem:SetTexture("Interface\\ItemSocketingFrame\\UI-EmptySocket-Prismatic")
    local hl = b:CreateTexture(nil, "HIGHLIGHT"); hl:SetTexture(UI.T.glow); hl:SetBlendMode("ADD"); hl:SetAllPoints(); hl:SetVertexColor(1, 1, 1, 0.3)
    b.slot = slot
    b:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        if self.link then
            GameTooltip:SetHyperlink(self.link)
            local p = self.p
            if p then
                if p.flags then for _, f in ipairs(p.flags) do GameTooltip:AddLine(f, 1, 0.4, 0.35) end end
                if p.info.extra and next(p.info.extra) then
                    local t = {}
                    for k, v in pairs(p.info.extra) do t[#t + 1] = "+" .. v .. " " .. (T.NOMBRE_STAT[k] or k) end
                    GameTooltip:AddLine("Gemas, encantamiento y bonus: " .. table.concat(t, ", "), 0.42, 0.84, 1, true)
                end
            end
        else
            GameTooltip:AddLine(T.NOMBRE_RANURA[self.slot] or "", 0.6, 0.6, 0.6)
        end
        GameTooltip:Show()
    end)
    b:SetScript("OnLeave", function() GameTooltip:Hide() end)
    return b
end

local function BuildView(parent)
    local v = CreateFrame("Frame", nil, parent); v:SetAllPoints()
    v.gs = UI.Text(v, 20, { 1, 1, 1 }); v.gs:SetPoint("TOPLEFT", 0, 0)
    v.sub = UI.Text(v, 11, C.dim, "body"); v.sub:SetPoint("TOPLEFT", v.gs, "BOTTOMLEFT", 0, -2); v.sub:SetWidth(560)
    -- armería
    local arm = CreateFrame("Frame", nil, v); arm:SetPoint("TOPLEFT", 0, -44); arm:SetSize(330, 400)
    UI.Panel(arm, { 0.03, 0.035, 0.045 }, { 0.22, 0.25, 0.30 })
    v.model = CreateFrame("PlayerModel", nil, arm); v.model:SetPoint("TOPLEFT", 50, -6); v.model:SetPoint("BOTTOMRIGHT", -50, 50)
    v.model:EnableMouse(true)
    v.model:SetScript("OnMouseDown", function(self) self.drag = GetCursorPosition() end)
    v.model:SetScript("OnMouseUp", function(self) self.drag = nil end)
    v.model:SetScript("OnUpdate", function(self)
        if not self.drag then return end
        local x = GetCursorPosition()
        self.facing = (self.facing or 0) + (x - self.drag) * 0.02
        self.drag = x
        self:SetFacing(self.facing)
    end)
    v.cls = arm:CreateTexture(nil, "ARTWORK"); v.cls:SetSize(96, 96); v.cls:SetPoint("CENTER", 0, 20)
    v.slots = {}
    for i, s in ipairs(LEFT_SLOTS) do local b = SlotButton(arm, s); b:SetPoint("TOPLEFT", 6, -6 - (i - 1) * 44); v.slots[s] = b end
    for i, s in ipairs(RIGHT_SLOTS) do local b = SlotButton(arm, s); b:SetPoint("TOPRIGHT", -6, -6 - (i - 1) * 44); v.slots[s] = b end
    for i, s in ipairs(BOTTOM_SLOTS) do local b = SlotButton(arm, s); b:SetPoint("BOTTOM", (i - 2) * 46, 6); v.slots[s] = b end
    -- estadísticas en dos columnas
    local hs = UI.Header(v, "Estadísticas del equipo", 12); hs:SetPoint("TOPLEFT", 346, -44)
    v.colA = UI.Text(v, 11, C.text, "body"); v.colA:SetPoint("TOPLEFT", 346, -66); v.colA:SetWidth(250); v.colA:SetJustifyV("TOP")
    v.colB = UI.Text(v, 11, C.text, "body"); v.colB:SetPoint("TOPLEFT", 604, -66); v.colB:SetWidth(250); v.colB:SetJustifyV("TOP")
    v.specH = UI.Header(v, "Afinidad por especialización", 12)
    v.bars = {}
    for i = 1, 4 do
        local b = CreateFrame("Frame", nil, v); b:SetSize(500, 18)
        b.bg = UI.Tex(b, "BACKGROUND", { 0.12, 0.13, 0.16 }); b.bg:SetAllPoints()
        b.fill = b:CreateTexture(nil, "ARTWORK"); b.fill:SetTexture(UI.T.bar); b.fill:SetPoint("TOPLEFT"); b.fill:SetPoint("BOTTOMLEFT")
        b.t = UI.Text(b, 11, { 1, 1, 1 }, "body"); b.t:SetPoint("LEFT", 6, 0)
        b.v = UI.Text(b, 11, { 1, 1, 1 }, "body"); b.v:SetPoint("RIGHT", -6, 0)
        b:EnableMouse(true)
        b:SetScript("OnEnter", function(self)
            if not self.spec then return end
            GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
            GameTooltip:AddLine(self.spec.nombre .. ": " .. floor(self.spec.pct * 100) .. " %", 1, 1, 1)
            GameTooltip:AddLine("Cuánto del presupuesto de estadísticas sirve a esta especialización.", 0.75, 0.75, 0.75, true)
            for _, m in ipairs(self.spec.motivos) do GameTooltip:AddDoubleLine(m[1], m[2] ~= 0 and format("%.1f %%", m[2] * 100) or "", 1, 0.6, 0.5, 1, 0.4, 0.4) end
            GameTooltip:Show()
        end)
        b:SetScript("OnLeave", function() GameTooltip:Hide() end)
        v.bars[i] = b
    end
    v.Show2 = function(self, a)
        if not a then
            self.gs:SetText("|cff8a93a2Sin datos|r"); self.sub:SetText("Selecciona a un jugador y pulsa \"Inspeccionar objetivo\" (o inspecciónalo con el juego).")
            for _, b in pairs(self.slots) do b.link = nil; b.icon:SetTexture(nil); b.lvl:SetText(""); b.warn:SetText(""); b.gem:Hide() end
            self.colA:SetText(""); self.colB:SetText(""); for _, b in ipairs(self.bars) do b:Hide() end
            self.model:Hide(); self.cls:Hide()
            return
        end
        local rr, gg, bb, q = T.Calidad(a.gs)
        self.gs:SetText(format("%s · |cff%02x%02x%02xGearScore %d|r", W.ColorName(a.name, a.class), rr * 255, gg * 255, bb * 255, a.gs))
        self.sub:SetText(format("%s · iLvl medio %d · %d gemas puestas · %d ranuras vacías · %d sin encantar%s%s", q, a.ilvl, a.eq.gemas or 0, a.eq.gemasVacias,
            #a.eq.sinEncantar, a.eq.sinHebilla and " · sin hebilla" or "", a.completo and "" or "  ·  |cffffcc33cargando objetos...|r"))
        -- modelo: solo si la unidad sigue siendo ese jugador
        if a.unit and UnitExists(a.unit) and UnitName(a.unit) == a.name and UnitIsVisible(a.unit) then
            self.model:Show(); self.model:SetUnit(a.unit); self.model:SetFacing(self.model.facing or 0); self.cls:Hide()
        else
            self.model:Hide(); UI.ClassIcon(self.cls, a.class); self.cls:Show()
        end
        local sinEnc = {}
        for _, loc in ipairs(a.eq.sinEncantar) do sinEnc[loc] = true end
        for slot, b in pairs(self.slots) do
            local p = a.eq.piezas[slot]
            b.p, b.link = p, p and p.link
            if p then
                local _, _, rar, _, _, _, _, _, _, tex = GetItemInfo(p.link)
                b.icon:SetTexture(tex)
                local qc = ITEM_QUALITY_COLORS[rar or 1]
                if qc then b:SetBackdropBorderColor(qc.r, qc.g, qc.b, 1) end
                b.lvl:SetText(p.info.nivel or "")
                p.flags = {}
                if sinEnc[p.info.loc] and not p.info.encantado then p.flags[#p.flags + 1] = "Sin encantar" end
                if p.info.vacias > 0 then p.flags[#p.flags + 1] = p.info.vacias .. " ranura(s) sin gema" end
                b.warn:SetText(#p.flags > 0 and "!" or "")
                if p.info.vacias > 0 then b.gem:Show() else b.gem:Hide() end
            else
                b.icon:SetTexture("Interface\\PaperDoll\\UI-PaperDoll-Slot-" .. (SLOT_BG[slot] or "Chest"))
                b:SetBackdropBorderColor(0.3, 0.3, 0.3, 1); b.lvl:SetText(""); b.warn:SetText(""); b.gem:Hide()
            end
        end
        -- columnas de estadísticas
        local function block(cats)
            local lines = {}
            for _, cat in ipairs(cats) do
                local part = {}
                for _, k in ipairs(cat[2]) do local val = (cat.src or a.eq.stats)[k]; if val and val ~= 0 then part[#part + 1] = "  " .. StatLine(k, val) end end
                if #part > 0 then lines[#lines + 1] = "|cff6bd6ff" .. cat[1] .. "|r"; for _, l in ipairs(part) do lines[#lines + 1] = l end end
            end
            return table.concat(lines, "\n")
        end
        self.colA:SetText(block({ CATS[1], CATS[2], CATS[3] }))
        local extraKeys = {}
        for k in pairs(a.eq.extra or {}) do extraKeys[#extraKeys + 1] = k end
        table.sort(extraKeys)
        local extraCat = { "Gemas, encantamientos y bonus", extraKeys, src = a.eq.extra or {} }
        local b2 = block({ CATS[4], CATS[5], extraCat })
        if a.eq.sinBase then b2 = b2 .. "\n|cff8a93a2(Tu cliente no separa la base de las gemas: se muestra el total.)|r" end
        self.colB:SetText(b2 ~= "" and b2 or "|cff8a93a2Sin estadísticas leídas todavía.|r")
        local h = math.max(self.colA:GetStringHeight(), self.colB:GetStringHeight())
        local top = -72 - math.min(h, 250)
        self.specH:ClearAllPoints(); self.specH:SetPoint("TOPLEFT", 346, top)
        for i, b in ipairs(self.bars) do
            local s = a.specs[i]
            b.spec = s
            if s then
                b:ClearAllPoints(); b:SetPoint("TOPLEFT", 346, top - 22 - (i - 1) * 22)
                local gsS = floor(a.gs * s.pct + 0.5)
                local r1, g1, b1 = T.Calidad(gsS)
                b.fill:SetWidth(math.max(1, 500 * s.pct)); b.fill:SetVertexColor(r1, g1, b1, 0.8)
                b.t:SetText(s.nombre .. (s == a.best and "  |cffffd24d(mejor)|r" or ""))
                b.v:SetText(floor(s.pct * 100) .. " %  ·  " .. gsS)
                b:Show()
            else b:Hide() end
        end
    end
    return v
end

-- las columnas se repartieron para la ventana de 760; aquí se estiran al ancho del libro
local function Ensanchar(cols)
    local fin = 0
    for _, c in ipairs(cols) do fin = math.max(fin, c[2] + c[3]) end
    local k = 1030 / fin
    for _, c in ipairs(cols) do c[2], c[3] = math.floor(c[2] * k), math.floor(c[3] * k) end
end
local function DataTable(parent, cols, rowsN)
    Ensanchar(cols)
    local v = CreateFrame("Frame", nil, parent)
    v.rows, v.offset, v.data = {}, 0, {}
    for _, c in ipairs(cols) do
        local fs = UI.Text(v, 11, C.dim, "body"); fs:SetPoint("TOPLEFT", c[2], -4); fs:SetWidth(c[3]); fs:SetText(c[1])
        if c[4] then fs:SetJustifyH(c[4]) end
    end
    for i = 1, rowsN do
        local r = CreateFrame("Button", nil, v); r:SetHeight(18); r:SetPoint("TOPLEFT", 0, -22 - (i - 1) * 18); r:SetPoint("RIGHT")
        r.bg = UI.Tex(r, "BACKGROUND", { 1, 1, 1 }, i % 2 == 0 and 0.035 or 0); r.bg:SetAllPoints()
        local hl = UI.Tex(r, "HIGHLIGHT", C.rune, 0.08); hl:SetAllPoints()
        r.cells = {}
        for j, c in ipairs(cols) do
            local fs = UI.Text(r, 12, C.text, "body"); fs:SetPoint("LEFT", c[2], 0); fs:SetWidth(c[3])
            if c[4] then fs:SetJustifyH(c[4]) end
            r.cells[j] = fs
        end
        v.rows[i] = r
    end
    v:EnableMouseWheel(true)
    v:SetScript("OnMouseWheel", function(self, d) self.offset = math.max(0, math.min(math.max(0, #self.data - rowsN), self.offset - d * 3)); self:Paint() end)
    function v:SetData(data, fill) self.data, self.fill = data, fill; self.offset = math.min(self.offset, math.max(0, #data - rowsN)); self:Paint() end
    function v:Paint() for i, r in ipairs(self.rows) do local d = self.data[self.offset + i]; if d then self.fill(r, d, self.offset + i); r:Show() else r:Hide() end end end
    return v
end

section.build = function(p)
    G.page = p
    local body = W:PageHead(p, section)
    p.frames = {}
    local function show(k) for _, f in pairs(p.frames) do f:Hide() end; p.frames[k]:Show(); p.cur = k; G.Refresh() end
    p.tabs = UI.Tabs(body, { { "mine", "Mi equipo" }, { "insp", "Inspeccionar" }, { "raid", "Banda" }, { "db", "Base de datos" }, { "formula", "Fórmula y ajustes" } }, show)
    p.tabs:SetPoint("TOPLEFT", 16, -2); p.tabs:SetPoint("TOPRIGHT", -16, -2)
    local function frame(k) local f = CreateFrame("Frame", nil, body); f:SetPoint("TOPLEFT", 16, -36); f:SetPoint("BOTTOMRIGHT", -16, 10); f:Hide(); p.frames[k] = f; return f end
    -- Mi equipo
    local fm = frame("mine")
    p.mine = BuildView(fm)
    local an = UI.Button(fm, "Anunciar mi GearScore", 170, 22, "red", function()
        local r = DB()[UnitName("player")]
        local ch = W:Channel("auto") or (IsInGuild() and "GUILD")
        if r and ch then SendChatMessage(format("[Wargames] Mi GearScore: %d (iLvl %d%s)", r.gs, r.ilvl or 0, r.spec and (", " .. r.spec .. " " .. (r.pct or 0) .. "%") or ""), ch) end
    end)
    an:SetPoint("TOPRIGHT", 0, 0); an:SetFrameLevel(fm:GetFrameLevel() + 20)
    local rc = UI.Button(fm, "Recalcular", 100, 22, nil, function() E.Limpiar(); G.Propio() end); rc:SetPoint("RIGHT", an, "LEFT", -6, 0); rc:SetFrameLevel(fm:GetFrameLevel() + 20)
    -- Inspeccionar
    local fi = frame("insp")
    p.insp = BuildView(fi)
    local ib = UI.Button(fi, "Inspeccionar objetivo", 160, 22, "red", function()
        local ok, why = G.Inspeccionar("target")
        if ok then W:Print("Inspeccionando a " .. (UnitName("target") or "?") .. "...") else W:Print(why or "No se puede inspeccionar ahora.") end
        G.Refresh()
    end)
    ib:SetPoint("TOPRIGHT", 0, 0); ib:SetFrameLevel(fi:GetFrameLevel() + 20)
    -- Banda
    local fr = frame("raid")
    p.raid = DataTable(fr, { { "Jugador", 4, 150 }, { "GearScore", 156, 70, "RIGHT" }, { "iLvl", 230, 40, "RIGHT" }, { "Mejor especialización", 280, 170 },
        { "Sin enc.", 456, 56, "RIGHT" }, { "Ranuras", 516, 56, "RIGHT" }, { "Visto", 580, 70, "RIGHT" } }, 24)
    p.raid:SetPoint("TOPLEFT", 0, -28); p.raid:SetPoint("BOTTOMRIGHT")
    local b1 = UI.Button(fr, "Inspeccionar a la banda", 170, 22, "red", G.InspeccionarBanda); b1:SetPoint("TOPLEFT", 0, 0)
    local minLbl = UI.Text(fr, 11, C.dim, "body"); minLbl:SetPoint("LEFT", b1, "RIGHT", 12, 0); minLbl:SetText("GS mínimo")
    p.min = UI.Edit(fr, 60, 22, true); p.min:SetPoint("LEFT", minLbl, "RIGHT", 6, 0); p.min:SetText(CFG().min or 5000)
    p.min:SetScript("OnTextChanged", function(self) CFG().min = tonumber(self:GetText()) or 0 end)
    local b2 = UI.Button(fr, "Anunciar quién no llega", 170, 22, nil, function()
        local ch = W:Channel("auto")
        if not ch then W:Print("No estás en grupo.") return end
        local low, unknown = {}, {}
        for _, m in ipairs(W:Roster()) do
            local r = DB()[m.name]
            if not r then unknown[#unknown + 1] = m.name elseif r.gs < (CFG().min or 0) then low[#low + 1] = m.name .. " " .. r.gs end
        end
        local lines = { format("[Wargames] GearScore mínimo %d. No llegan: %s", CFG().min or 0, #low > 0 and table.concat(low, ", ") or "nadie") }
        if #unknown > 0 then lines[2] = "[Wargames] Sin datos: " .. table.concat(unknown, ", ") end
        W:SendLines(lines, ch)
    end)
    b2:SetPoint("LEFT", p.min, "RIGHT", 6, 0)
    local b3 = UI.Button(fr, "Susurrar encant. y gemas", 170, 22, nil, function()
        local n = 0
        for _, m in ipairs(W:Roster()) do
            local r = DB()[m.name]
            if r and ((r.enc or 0) > 0 or (r.gemas or 0) > 0) and m.name ~= UnitName("player") then
                SendChatMessage(format("[Wargames] Tu equipo: %d piezas sin encantar y %d ranuras sin gema.", r.enc or 0, r.gemas or 0), "WHISPER", nil, m.name); n = n + 1
            end
        end
        W:Print("Susurrados " .. n .. " jugadores.")
    end)
    b3:SetPoint("LEFT", b2, "RIGHT", 6, 0)
    -- Base de datos
    local fd = frame("db")
    p.q = UI.Edit(fd, 160, 22); p.q:SetPoint("TOPLEFT", 0, 0); p.q:SetScript("OnTextChanged", function() G.Refresh() end)
    local ql = UI.Text(fd, 10, C.dim, "body"); ql:SetPoint("LEFT", p.q, "RIGHT", 6, 0); ql:SetText("buscar")
    p.dbInfo = UI.Text(fd, 11, C.dim, "body"); p.dbInfo:SetPoint("TOPRIGHT", 0, -4)
    p.db = DataTable(fd, { { "#", 4, 30 }, { "Jugador", 36, 150 }, { "GearScore", 190, 70, "RIGHT" }, { "Calidad", 270, 90 }, { "iLvl", 364, 40, "RIGHT" },
        { "Especialización", 414, 150 }, { "Visto", 570, 70, "RIGHT" }, { "Por", 646, 90 } }, 24)
    p.db:SetPoint("TOPLEFT", 0, -28); p.db:SetPoint("BOTTOMRIGHT")
    -- Fórmula y ajustes
    local ff = frame("formula")
    local fh = UI.Header(ff, "GearScore 3.0 · BonusScanner 2.0"); fh:SetPoint("TOPLEFT", 0, -2)
    local tx = UI.Text(ff, 12, C.text, "body"); tx:SetPoint("TOPLEFT", 0, -22); tx:SetWidth(430); tx:SetJustifyV("TOP")
    tx:SetText("• La puntuación de cada objeto usa la fórmula original de GearScore (mismos números que el resto del servidor): " ..
        "(nivel − A) ÷ B × ranura × 1,8618 × calidad.\n• Cazadores: arma cuerpo a cuerpo ×0,3164 y a distancia ×5,3224. Dos armas de dos manos: la mitad cada una.\n" ..
        "• Mejorado: colores hasta 7000+, fichas T9 y T10, qué ranuras se encantan de verdad, hebilla de cinturón.\n" ..
        "• Afinidad: pesos reales por especialización con topes de golpe según talentos, pericia y defensa 540; " ..
        "resta por piezas sin encantar, ranuras vacías y golpe que falta.\n• BonusScanner 2.0 lee los tooltips con los textos de tu propio cliente.\n" ..
        "• También lee GearScore (su base y lo que comparte la hermandad), GearScore2, GearScoreLite y BonusScanner si los tienes: rellenan a quien no hayas inspeccionado.")
    local qh = UI.Header(ff, "Escala de calidad"); qh:SetPoint("TOPLEFT", 450, -2)
    local qt = {}
    for _, q in ipairs(T.CALIDAD) do local mid = q.desde + 500; qt[#qt + 1] = T.Hex(mid) .. q.nombre .. "|r  " .. q.desde .. (q.hasta < 1e8 and ("–" .. q.hasta) or "+") end
    local qx = UI.Text(ff, 12, C.text, "body"); qx:SetPoint("TOPLEFT", 452, -22); qx:SetJustifyV("TOP"); qx:SetText(table.concat(qt, "\n"))
    local oh = UI.Header(ff, "Ajustes"); oh:SetPoint("TOPLEFT", 0, -232)
    local c = CFG()
    local opts = {
        { "tipUnit", "GearScore en el tooltip de los jugadores" }, { "tipSpec", "Especialización, encantamientos y gemas en el tooltip" },
        { "tipItem", "GearScore en el tooltip de los objetos" }, { "autoInspect", "Inspeccionar al pasar el ratón (fuera de combate)" },
        { "frames", "Mostrar en la ficha de personaje y de inspección" }, { "share", "Compartir mi puntuación con la banda y la hermandad" },
        { "legado", "Leer también GearScore, GearScore2, GearScoreLite y BonusScanner" },
    }
    p.ctl = {}
    for i, o in ipairs(opts) do
        local ck = UI.Check(ff, o[2], function() return c[o[1]] end, function(v) c[o[1]] = v; G.PaperDoll() end)
        ck:SetPoint("TOPLEFT", (i - 1) % 2 * 370, -254 - math.floor((i - 1) / 2) * 24)
        p.ctl[#p.ctl + 1] = ck
    end
    local dd = UI.Slider(ff, "Olvidar puntuaciones de hace más de (días)", 1, 90, 1, function() return c.days end, function(v) c.days = v end)
    dd:SetPoint("TOPLEFT", 0, -356); dd:SetWidth(300); p.ctl[#p.ctl + 1] = dd
    local cl = UI.Button(ff, "Vaciar base de datos", 160, 22, "danger", function() wipe(DB()); G.Propio(); W:Print("Base de datos de GearScore vaciada.") end)
    cl:SetPoint("TOPLEFT", 330, -366)
    p.tabs:Select("mine"); show("mine")
end

function G.Refresh()
    local p = G.page
    if not p or not p.cur then return end
    if p.cur == "mine" then
        if not G.mio then G.Propio() end
        p.mine:Show2(G.mio)
    elseif p.cur == "insp" then
        p.insp:Show2(G.ultimo)
    elseif p.cur == "raid" then
        local data = {}
        for _, m in ipairs(W:Roster()) do data[#data + 1] = { name = m.name, class = m.class, r = DB()[m.name] or G.Importar(m.name, m.unit) } end
        table.sort(data, function(a, b) return (a.r and a.r.gs or -1) > (b.r and b.r.gs or -1) end)
        p.raid:SetData(data, function(row, d)
            local c, r = row.cells, d.r
            c[1]:SetText(W.ColorName(d.name, d.class))
            if r then
                local low = r.gs < (CFG().min or 0)
                c[2]:SetText(T.Hex(r.gs) .. r.gs .. "|r" .. (low and " |cffff6a60!|r" or "")); c[3]:SetText(r.ilvl or "")
                c[4]:SetText(r.spec and (r.spec .. " " .. (r.pct or 0) .. "%") or ""); c[5]:SetText(r.enc and (r.enc > 0 and ("|cffff6a60" .. r.enc .. "|r") or "0") or "?")
                c[6]:SetText(r.gemas and (r.gemas > 0 and ("|cffff6a60" .. r.gemas .. "|r") or "0") or "?"); c[7]:SetText(Edad(r.t))
            else
                c[2]:SetText("|cff8a93a2?|r"); for k = 3, 7 do c[k]:SetText("") end
            end
        end)
    elseif p.cur == "db" then
        local q = (p.q:GetText() or ""):lower()
        local data = {}
        local total = 0
        for name, r in pairs(DB()) do total = total + 1; if q == "" or name:lower():find(q, 1, true) then data[#data + 1] = { name = name, r = r } end end
        table.sort(data, function(a, b) return a.r.gs > b.r.gs end)
        p.dbInfo:SetText(total .. " jugadores guardados")
        p.db:SetData(data, function(row, d, i)
            local c, r = row.cells, d.r
            local _, _, _, qn = T.Calidad(r.gs)
            c[1]:SetText(i); c[2]:SetText(W.ColorName(d.name, r.class)); c[3]:SetText(T.Hex(r.gs) .. r.gs .. "|r"); c[4]:SetText(qn)
            c[5]:SetText(r.ilvl or ""); c[6]:SetText(r.spec and (r.spec .. " " .. (r.pct or 0) .. "%") or ""); c[7]:SetText(Edad(r.t)); c[8]:SetText(r.by or "")
        end)
    elseif p.cur == "formula" then
        for _, w in ipairs(p.ctl) do w:Update() end
    end
end
section.refresh = function() G.Refresh() end
section.tick = function(p) if p.cur == "raid" or p.cur == "db" then G.Refresh() end end
