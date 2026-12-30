if WargamesSuiteLite.reposo then return end --[[ Wargames Suite Lite - la ventana pequeña: Red, Tablón, Agenda, GearScore y Marcador.
     Mismo motor y mismos mensajes que la completa. Creado por Don Arequipa - Líder de la Comunidad Wargames. ]]
local _, ns = ...
local W, UI = WGS, ns.UI
local C, R, TB, AG, G = UI.C, W.Red, W.Tablon, W.Agenda, W.GearScore
local V = UI.Window({ name = "WGSLibro", title = "Wargames", sub = "Suite Lite", logo = W.MEDIA .. "Logo", w = 740, h = 520, rail = 150,
  saved = function() W.db.lite = W.db.lite or {}; return W.db.lite end, credit = "Lite " .. W.VERSION .. "\nCreado por Don Arequipa\nLíder de la Comunidad Wargames", print = function(t) W:Print(t) end })
W.LiteWindow = V
-- lo que el motor espera del Cuartel
local ALIAS = { wargames = "marcador", fama = "marcador", versiones = "red", inicio = "red" }
function W:Show(key) V:Open(ALIAS[key] or key) end
function W:Toggle() V:Toggle() end
function W:RefreshSide() if V:IsOpen() then V:Refresh() end end
function W:PageHead(p) p.body = p; return p end
function W:Frame() return V.frame end

local function name(n) local p = W.db.red.gente[n]; return W.ColorName(n, n == UnitName("player") and select(2, UnitClass("player")) or p and p.clase) end
local function trim(t) return strtrim(t or "") end

-- Red
local all = false
V:Add({ key = "red", order = 1, name = "Red", icon = "Interface\\Icons\\INV_Misc_GroupNeedMore", desc = "Quién de la comunidad está conectado, de cualquier hermandad o facción.",
  badge = function() local n = R:Conectados(); return n > 0 and n or nil end,
  build = function(pg)
    pg.list = UI.List(pg, 40, function(r)
      r.ic = UI.Icon(r, 28); r.ic:SetPoint("LEFT", 6, 0); r.n = UI.Line(r, 13); r.n:SetPoint("TOPLEFT", 42, -6); r.n:SetPoint("RIGHT", -170, 0); r.s = UI.Line(r, 10, C.dim); r.s:SetPoint("TOPLEFT", 42, -23); r.s:SetPoint("RIGHT", -170, 0)
      r.i = UI.Button(r, "Invitar", 70, 24, "soft", function() InviteUnit(r.item.nombre) end); r.i:SetPoint("RIGHT", -6, 0)
      r.w = UI.Button(r, "Hablar", 70, 24, "main", function() ChatFrame_SendTell(r.item.nombre) end); r.w:SetPoint("RIGHT", r.i, "LEFT", -4, 0)
    end, function(r, x)
      UI.ClassIcon(r.ic, x.clase); r.n:SetText(W.ColorName(x.nombre, x.clase) .. ((x.lema or "") ~= "" and ("  |cff9aa3b2" .. x.lema .. "|r") or ""))
      r.s:SetText(("Nivel %s%s%s · %s"):format(x.nivel or "?", (x.gs or 0) > 0 and (" · GS " .. x.gs) or "", (x.hermandad or "") ~= "" and (" · <" .. x.hermandad .. ">") or "", x.online and "conectado" or W.Hace(x.t)))
      r:SetAlpha(x.online and 1 or 0.5); UI.Shown(r.i, x.online); UI.Shown(r.w, x.online)
    end)
    pg.list:SetPoint("TOPLEFT", 12, -12); pg.list:SetPoint("BOTTOMRIGHT", -20, 52)
    pg.none = UI.Text(pg, 12, C.dim); pg.none:SetPoint("CENTER", 0, 20); pg.none:SetWidth(360); pg.none:SetJustifyH("CENTER")
    local s = UI.SwitchRow(pg, "También los desconectados", nil, function() return all end, function(v) all = v; V:Refresh() end); s:SetWidth(230); s:SetPoint("BOTTOMLEFT", 12, 14)
    pg.on = UI.Button(pg, "", 110, 28, "soft", function() R:Encender(not W.db.red.on) end); pg.on:SetPoint("BOTTOMRIGHT", -12, 12)
    local l = UI.Button(pg, "Mi lema", 80, 28, "soft", function() UI.Ask("Tu lema, lo ven los demás", W.db.red.lema or "", function(t) R:Lema(t) end) end); l:SetPoint("RIGHT", pg.on, "LEFT", -6, 0)
  end,
  show = function(pg)
    local l = R:Gente(all); table.sort(l, function(a, b) if a.online ~= b.online then return a.online end return a.nombre < b.nombre end)
    pg.list:SetData(l); pg.on:SetText(W.db.red.on and "Apagar la Red" or "Encender la Red"); UI.Shown(pg.none, #l == 0)
    pg.none:SetText(W.db.red.on and "Ahora mismo no se ve a nadie más. En cuanto alguien entre saldrá aquí." or "La Red está apagada.")
  end })

-- Tablón
V:Add({ key = "tablon", order = 2, name = "Tablón", icon = "Interface\\Icons\\INV_Misc_Note_02", desc = "Noticias cortas de la comunidad.", badge = function() local n = TB.SinLeer(); return n > 0 and n or nil end,
  build = function(pg)
    pg.list = UI.List(pg, 66, function(r)
      r.n = UI.Line(r, 13, C.gold); r.n:SetPoint("TOPLEFT", 10, -7); r.n:SetPoint("RIGHT", -96, 0); r.a = UI.Line(r, 10, C.dim); r.a:SetPoint("TOPLEFT", 10, -24)
      r.t = UI.Text(r, 11); r.t:SetPoint("TOPLEFT", 10, -38); r.t:SetPoint("RIGHT", -96, 0); r.t:SetHeight(26); r.t:SetJustifyV("TOP")
      r.b = UI.Button(r, "", 80, 22, "ghost", function() local x = r.item; if x.autor == UnitName("player") then TB.Retirar(x.id) else UI.Confirm("¿No ver más noticias de " .. x.autor .. "?", function() W.db.tablon.silencio[x.autor] = true; V:Refresh() end) end end); r.b:SetPoint("RIGHT", -6, 0)
    end, function(r, x)
      local seal = TB.Confianza(x.autor)
      r.n:SetText(x.titulo); r.a:SetText(name(x.autor) .. " · " .. W.Hace(x.t) .. (seal and x.autor ~= UnitName("player") and " · " .. seal or "")); r.t:SetText(x.texto or ""); r.b:SetText(x.autor == UnitName("player") and "Retirar" or "Silenciar")
      W.db.tablon.leidas[x.id] = true
    end)
    pg.list:SetPoint("TOPLEFT", 12, -12); pg.list:SetPoint("BOTTOMRIGHT", -20, 52)
    pg.none = UI.Text(pg, 12, C.dim); pg.none:SetPoint("CENTER", 0, 20); pg.none:SetText("No hay noticias todavía.")
    local p = UI.Button(pg, "Publicar una noticia", 160, 28, "main", function() UI.Ask("Título (hasta 48 letras)", "", function(t) if trim(t) == "" then return end W:After(0.1, function() UI.Ask("Texto (hasta 170 letras)", "", function(x) TB.Publicar(t, x) end) end) end) end); p:SetPoint("BOTTOMRIGHT", -12, 12)
    local m = UI.Button(pg, "Quitar silencios", 120, 28, "ghost", function() wipe(W.db.tablon.silencio); V:Refresh() end); m:SetPoint("BOTTOMLEFT", 12, 12)
  end,
  show = function(pg) local l = TB.Lista(); pg.list:SetData(l); UI.Shown(pg.none, #l == 0) end })

-- Agenda
local KIND = {}
for _, t in ipairs(AG.TIPOS) do KIND[t.value] = t end
--- «25/12 21:30», «hoy 21:30», «mañana 21:00»
local function when(s)
  s = (s or ""):lower()
  local h, m = s:match("(%d%d?):(%d%d)"); if not h then return end
  local d, now = date("*t", s:find("ma.*ana") and time() + 86400 or time()), time()
  local dd, mm = s:match("(%d%d?)/(%d%d?)")
  local t = { year = d.year, month = tonumber(mm) or d.month, day = tonumber(dd) or d.day, hour = tonumber(h), min = tonumber(m), sec = 0 }
  local r = time(t); if dd and r and r < now - 86400 then t.year = t.year + 1; r = time(t) end     -- en diciembre, «3/01» es del año que viene
  return r
end
W.LiteFecha = when
local function create(b)
  local items = { { text = "¿Qué convocas?", title = true } }
  for _, k in ipairs(AG.TIPOS) do items[#items + 1] = { text = k.text, icon = k.icon, func = function() UI.Ask("Título", "", function(t)
    if trim(t) == "" then return end
    W:After(0.1, function() UI.Ask("¿Cuándo? Por ejemplo: hoy 21:30, mañana 20:00 o 25/12 21:30", "hoy 21:30", function(f) local x = when(f); if x then AG.Crear(t, k.value, x, 0, "") else V:Toast("No entiendo la fecha.") end end) end)
  end) end } end
  UI.Menu(b, items)
end
V:Add({ key = "agenda", order = 3, name = "Agenda", icon = "Interface\\Icons\\INV_Misc_PocketWatch_01", desc = "Torneos, bandas y eventos. Te avisa un cuarto de hora antes.",
  build = function(pg)
    pg.list = UI.List(pg, 52, function(r)
      r.ic = UI.Icon(r, 34); r.ic:SetPoint("LEFT", 8, 0); r.n = UI.Line(r, 13); r.n:SetPoint("TOPLEFT", 52, -8); r.n:SetPoint("RIGHT", -110, 0); r.s = UI.Line(r, 11, C.dim); r.s:SetPoint("TOPLEFT", 52, -28); r.s:SetPoint("RIGHT", -110, 0)
      r.b = UI.Button(r, "", 92, 26, "main", function() local x = r.item; if x.org == UnitName("player") then UI.Confirm("¿Cancelar «" .. x.titulo .. "»?", function() AG.Cancelar(x.id) end) else AG.Apuntar(x.id, not AG.Mio(x)) end end); r.b:SetPoint("RIGHT", -8, 0)
    end, function(r, x)
      local own, me = x.org == UnitName("player"), AG.Mio(x)
      r.ic:SetTexture((KIND[x.tipo] or KIND.evento).icon); r.n:SetText(x.titulo); r.s:SetText(W.Fecha(x.t) .. " · " .. name(x.org) .. " · " .. AG.Inscritos(x) .. ((x.max or 0) > 0 and "/" .. x.max or "") .. " apuntados")
      r.b:SetText(own and "Cancelar" or me and "Borrarme" or "Apuntarme"); r.b:SetStyle(own and "danger" or me and "soft" or "main")
    end)
    pg.list:SetPoint("TOPLEFT", 12, -12); pg.list:SetPoint("BOTTOMRIGHT", -20, 52)
    pg.none = UI.Text(pg, 12, C.dim); pg.none:SetPoint("CENTER", 0, 20); pg.none:SetText("No hay nada convocado.")
    UI.Button(pg, "Convocar algo", 140, 28, "main", create):SetPoint("BOTTOMRIGHT", -12, 12)
  end, show = function(pg) local l = AG.Lista(); pg.list:SetData(l); UI.Shown(pg.none, #l == 0) end })

-- GearScore
local every = false
V:Add({ key = "gearscore", order = 4, name = "GearScore", icon = "Interface\\Icons\\INV_Misc_Spyglass_02", desc = "La puntuación de tu grupo o de todos los que conoces.",
  build = function(pg)
    pg.me = UI.Line(pg, 15, C.gold); pg.me:SetPoint("TOPLEFT", 16, -16); pg.me:SetPoint("RIGHT", -12, 0)
    pg.list = UI.List(pg, 26, function(r)
      r.ic = UI.Icon(r, 20); r.ic:SetPoint("LEFT", 6, 0); r.n = UI.Line(r, 12); r.n:SetPoint("LEFT", 34, 0); r.n:SetWidth(150); r.g = UI.Line(r, 12); r.g:SetPoint("LEFT", 190, 0)
      r.s = UI.Line(r, 11, C.dim); r.s:SetPoint("LEFT", 250, 0); r.s:SetPoint("RIGHT", -8, 0)
    end, function(r, x)
      UI.ClassIcon(r.ic, x.class); r.n:SetText(W.ColorName(x.name, x.class)); local g = x.r
      r.g:SetText(g and (W.GSTablas.Hex(g.gs) .. g.gs .. "|r") or "|cff666a75?|r")
      r.s:SetText(g and ("Nivel " .. (g.ilvl or 0) .. (g.spec and " · " .. g.spec or "") .. ((g.enc or 0) > 0 and " · |cffffb84d" .. g.enc .. " sin encantar|r" or "") .. ((g.gemas or 0) > 0 and " · |cffffb84d" .. g.gemas .. " huecos sin gema|r" or "") .. " · " .. W.Hace(g.t)) or "acércate e inspecciona")
    end)
    pg.list:SetPoint("TOPLEFT", 12, -44); pg.list:SetPoint("BOTTOMRIGHT", -20, 52)
    local s = UI.SwitchRow(pg, "Todos los conocidos", nil, function() return every end, function(v) every = v; V:Refresh() end); s:SetWidth(200); s:SetPoint("BOTTOMLEFT", 12, 14)
    local i = UI.Button(pg, "Inspeccionar al grupo", 160, 28, "main", function() G.InspeccionarBanda() end); i:SetPoint("BOTTOMRIGHT", -12, 12)
    local t = UI.Button(pg, "Mi objetivo", 100, 28, "soft", function() local ok, e = G.Inspeccionar("target"); if not ok then V:Toast(e) else every = true end end); t:SetPoint("RIGHT", i, "LEFT", -6, 0)
  end,
  show = function(pg)
    local l, me = {}, G.Get(UnitName("player"))
    if every then for n, r in pairs(W.db.gs.players) do l[#l + 1] = { name = n, class = r.class, r = r } end else for _, m in ipairs(W:Roster()) do l[#l + 1] = { name = m.name, class = m.class, r = G.Get(m.name) } end end
    table.sort(l, function(a, b) local x, y = a.r and a.r.gs or 0, b.r and b.r.gs or 0; if x ~= y then return x > y end return a.name < b.name end)
    pg.list:SetData(l); pg.me:SetText(me and ("Tu GearScore: " .. W.GSTablas.Hex(me.gs) .. me.gs .. "|r · nivel medio " .. (me.ilvl or 0)) or "Calculando el tuyo...")
  end })

-- Marcador
local MK = W.Marcador
V:Add({ key = "marcador", order = 5, name = "Marcador", icon = "Interface\\Icons\\Achievement_Arena_2v2_7", desc = "Para vuestras wargames: puntos, tiempo y anuncio. Lo ve todo el grupo.",
  build = function(pg)
    local d = function() return W.db.wargames end
    pg.t = {}
    for i, k in ipairs({ "teamA", "teamB" }) do
      local c = UI.Card(pg); pg.t[i] = c; c:SetWidth(272); c:SetHeight(150); c:SetPoint("TOPLEFT", 12 + (i - 1) * 282, -12)
      c.n = UI.Button(c, "", 200, 26, "ghost", function() UI.Ask("Nombre del equipo", d()[k].name, function(t) if trim(t) ~= "" then d()[k].name = trim(t); MK:Refresh(); V:Refresh() end end) end); c.n:SetPoint("TOP", 0, -10); UI.Tip(c.n, "Clic: cambiar el nombre")
      c.s = UI.Text(c, 44, C.text, "OUTLINE"); c.s:SetPoint("CENTER", 0, 0)
      UI.Button(c, "-", 40, 28, "soft", function() MK:AddPoint(i, -1); V:Refresh() end):SetPoint("BOTTOMLEFT", 12, 12)
      UI.Button(c, "+ Punto", 100, 28, "main", function() MK:AddPoint(i, 1); V:Refresh() end):SetPoint("BOTTOMRIGHT", -12, 12)
    end
    local y = -176
    local function at(f, x) f:SetPoint("TOPLEFT", x, y) end
    at(UI.Button(pg, "Anunciar", 110, 30, "soft", function() MK:Announce() end), 12); at(UI.Button(pg, "Decir equipos", 120, 30, "soft", function() MK:AnnounceTeams() end), 128)
    pg.clock = UI.Button(pg, "", 130, 30, "soft", function() MK:ToggleTimer(); V:Refresh() end); at(pg.clock, 254); at(UI.Button(pg, "A cero", 80, 30, "danger", function() StaticPopup_Show("WGS_WG_RESET") end), 390)
    y = -220; local s = UI.SwitchRow(pg, "Verlo en pantalla", nil, function() return d().show end, function(v) d().show = v; MK:Apply() end); s:SetWidth(260); at(s, 12)
    y = -254; local l = UI.Line(pg, 12); at(l, 20); l:SetText("Serie"); at(UI.Choice(pg, 160, { { 0, "Libre" }, { 1, "A un punto" }, { 3, "Al mejor de 3" }, { 5, "Al mejor de 5" }, { 7, "Al mejor de 7" } }, function() return d().bestOf end, function(v) MK:Command("serie " .. v); V:Refresh() end), 110)
  end,
  show = function(pg) local d = W.db.wargames; for i, c in ipairs(pg.t) do local t = i == 1 and d.teamA or d.teamB; c.n:SetText(t.name); c.s:SetText(i == 1 and d.scoreA or d.scoreB); c.s:SetTextColor(t.color[1], t.color[2], t.color[3]); c.edge:Color(t.color, 0.6) end pg.clock:SetText(d.startedAt and "Parar el tiempo" or "Iniciar el tiempo") end })

V:Add({ key = "ajustes", order = 6, name = "Ajustes", icon = "Interface\\Icons\\INV_Misc_Gear_01", desc = "Lo justo.", build = function(pg)
  local y, LT, gs = -14, ns.Letra, function() return W.db.gs end
  local function sw(t, get, set) local r = UI.SwitchRow(pg, t, nil, get, set); r:SetPoint("TOPLEFT", 12, y); r:SetWidth(420); y = y - 32 end
  local function row(t, w) local l = UI.Line(pg, 12); l:SetPoint("TOPLEFT", 20, y - 6); l:SetText(t); w:SetPoint("TOPLEFT", 240, y); y = y - 34 end
  sw("Botón en el minimapa", function() return W.db.minimap.show end, function(v) W.db.minimap.show = v; W.LiteMini:Apply() end)
  sw("GearScore al pasar el ratón por un jugador", function() return gs().tipUnit end, function(v) gs().tipUnit = v end)
  sw("GearScore al pasar el ratón por un objeto", function() return gs().tipItem end, function(v) gs().tipItem = v end)
  sw("Compartir mi GearScore", function() return gs().share end, function(v) gs().share = v end)
  sw("Avisarme de los eventos a los que voy", function() return W.db.agenda.avisar end, function(v) W.db.agenda.avisar = v end)
  row("Letra", UI.Choice(pg, 170, function() return LT.FontList() end, function() return W.db.letra and W.db.letra.font or "" end, function(v) LT:Set("font", v) end))
  row("Tamaño de letra", UI.Slider(pg, 170, 0.8, 1.3, 0.05, function() return W.db.letra and W.db.letra.letra or 1 end, function(v) LT:Set("letra", v) end))
  local t = UI.Text(pg, 11, C.dim); t:SetPoint("TOPLEFT", 20, y - 10); t:SetWidth(500)
  t:SetText("La completa añade torneos, Salón de la Fama, reclutamiento, vigía de versiones, tus personajes, monturas, mascotas y BiS. Si la activas, la Lite se aparta sola y compartes los datos.")
end })
W:OnLogin(function()
  W.LiteMini = UI.MinimapButton({ name = "WGSMinimapButton", texture = W.MEDIA .. "LogoIcono",
    saved = function() return setmetatable({}, { __index = function(_, k) if k == "hide" then return not W.db.minimap.show end return W.db.minimap[k] end, __newindex = function(_, k, v) W.db.minimap[k] = v end }) end,
    onClick = function(_, m) if m == "RightButton" then V:Open("red") else V:Toggle() end end, tip = { "Wargames Suite Lite", "Clic: abrir", "Clic derecho: la Red", "Arrastra para moverlo" } })
  ns.Letra:Init(function() W.db.letra = W.db.letra or {}; return W.db.letra end); ns.Letra:Add("WGSLibro"); ns.Letra:Add("WGSMarcador")
  W:Every(3, function() if V:IsOpen("gearscore") or V:IsOpen("marcador") then V:Refresh() end end)
end)
for _, m in ipairs({ "RED", "TABLON", "AGENDA" }) do W:Listen(m, function() if V:IsOpen() then V:Refresh() end end) end
