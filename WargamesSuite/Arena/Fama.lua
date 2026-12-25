--[[
    Wargames Suite 7 - Salón de la Fama
    * Duelos: cada duelo que ves (o que te llega por la Red) se apunta solo: quién ganó, a quién y si el otro huyó.
    * ELO: todos empiezan en 1500; cada duelo mueve los puntos según lo esperado (K = 32). Se calcula con todos los
      duelos apuntados, en orden, así que cuantos más duelos veas o recibas, más fiel es la clasificación.
    * Campeones: los torneos de la Suite anuncian a su campeón en la Red y quedan aquí para siempre.
    Red: D;ganador;perdedor;huida;clase ganador;clase perdedor · T;torneo;campeón;formato;participantes
]]
local W = WGS
local UI, R = W.UI, W.Red
local C = UI.C
local FA = {}
W.Fama = FA
local me = UnitName("player")
local INICIAL = 1500

local function DB() return W.db.fama end

-------------------------------------------------------------------------------
-- Duelos
-------------------------------------------------------------------------------
local function Patron(fmt)
    if not fmt then return end
    local orden = {}
    local pat = fmt:gsub("([%(%)%.%+%-%*%?%[%]%^])", "%%%1")
    pat = pat:gsub("%%(%d)%$s", function(n) orden[#orden + 1] = tonumber(n); return "(.+)" end)
    pat = pat:gsub("%%s", function() orden[#orden + 1] = #orden + 1; return "(.+)" end)
    return "^" .. pat .. "$", orden
end
local PATRONES = {}
for _, g in ipairs({ "DUEL_WINNER_KNOCKOUT", "DUEL_WINNER_RETREAT" }) do
    local pat, o = Patron(_G[g])
    if pat then PATRONES[#PATRONES + 1] = { pat, o, g == "DUEL_WINNER_RETREAT" } end
end

local cache        -- clasificación calculada (se rehace al cambiar los duelos)
local function ClaseDe(n)
    if n == me then return select(2, UnitClass("player")) end
    local u = W.UnitByName and W.UnitByName(n)
    if u then return select(2, UnitClass(u)) end
    if UnitExists("target") and UnitName("target") == n then return select(2, UnitClass("target")) end
    local g = W.db.red.gente[n]
    return g and g.clase
end
-- apunta un duelo si no está ya (mismo par en los últimos 2 minutos)
function FA.Apuntar(w, l, huida, cw, cl)
    if not w or not l or w == l then return false end
    local d = DB().duelos
    for i = #d, math.max(1, #d - 30), -1 do
        local x = d[i]
        if x.w == w and x.l == l and time() - x.t < 120 then
            x.cw, x.cl = x.cw or cw, x.cl or cl
            return false
        end
    end
    d[#d + 1] = { w = w, l = l, t = time(), h = huida and true or nil, cw = cw or ClaseDe(w), cl = cl or ClaseDe(l) }
    while #d > 3000 do table.remove(d, 1) end
    cache = nil
    W:Fire("FAMA")
    return true
end

W:On("CHAT_MSG_SYSTEM", function(_, msg)
    for _, p in ipairs(PATRONES) do
        local c = { msg:match(p[1]) }
        if #c >= 2 then
            local v = {}
            for k, idx in ipairs(p[2]) do v[idx] = c[k] end
            local w, l = v[1], v[2]                            -- %1$s gana a %2$s (también en la huida)
            local yoJugue = w == me or l == me
            if not DB().vistos and not yoJugue then return end
            local cw, cl = ClaseDe(w), ClaseDe(l)
            FA.Apuntar(w, l, p[3], cw, cl)
            if yoJugue and DB().compartir then
                if w == me then
                    R:Enviar("D", w, l, p[3] and 1 or 0, cw or "", cl or "")
                else
                    -- el perdedor solo lo cuenta si el ganador no lleva la Suite (espera a ver si llega su mensaje)
                    W:After(6, function()
                        if not FA.recibido or FA.recibido.w ~= w or FA.recibido.l ~= l or time() - FA.recibido.t > 30 then
                            R:Enviar("D", w, l, p[3] and 1 or 0, cw or "", cl or "")
                        end
                    end)
                end
            end
            if yoJugue then
                local elo = FA:Mio()
                W:Print(format("Duelo: %s gana a %s%s. Tu ELO: |cffffd152%d|r", w, l, p[3] and " (huyó)" or "", elo))
            end
            return
        end
    end
end)
R:On("D", function(c, quien)
    local w, l = c[1], c[2]
    if quien ~= w and quien ~= l then return end          -- solo lo cuentan los que jugaron
    FA.recibido = { w = w, l = l, t = time() }
    FA.Apuntar(w, l, c[3] == "1", c[4] ~= "" and c[4] or nil, c[5] ~= "" and c[5] or nil)
end)

-------------------------------------------------------------------------------
-- ELO
-------------------------------------------------------------------------------
function FA.Clasificacion()
    if cache then return cache end
    local K = DB().k or 32
    local t = {}
    local function P(n, cls)
        local x = t[n]
        if not x then x = { nombre = n, elo = INICIAL, v = 0, d = 0, racha = 0, mejor = 0, mejorElo = INICIAL }; t[n] = x end
        if cls then x.clase = cls end
        return x
    end
    for _, d in ipairs(DB().duelos) do
        local a, b = P(d.w, d.cw), P(d.l, d.cl)
        local ea = 1 / (1 + 10 ^ ((b.elo - a.elo) / 400))
        local delta = math.floor(K * (1 - ea) + 0.5)
        if delta < 1 then delta = 1 end
        a.elo, b.elo = a.elo + delta, b.elo - delta
        a.v, b.d = a.v + 1, b.d + 1
        a.racha = a.racha >= 0 and a.racha + 1 or 1
        b.racha = b.racha <= 0 and b.racha - 1 or -1
        if a.racha > a.mejor then a.mejor = a.racha end
        if a.elo > a.mejorElo then a.mejorElo = a.elo end
        a.t, b.t = d.t, d.t
    end
    -- títulos de los campeones
    for _, c in ipairs(DB().campeones) do local x = P(c.campeon); x.titulos = (x.titulos or 0) + 1 end
    local out = {}
    for _, x in pairs(t) do if x.v + x.d > 0 or (x.titulos or 0) > 0 then out[#out + 1] = x end end
    table.sort(out, function(a, b) if a.elo ~= b.elo then return a.elo > b.elo end return a.v > b.v end)
    for i, x in ipairs(out) do x.puesto = i end
    cache = out
    return out
end
function FA:Mio()
    for _, x in ipairs(FA.Clasificacion()) do if x.nombre == me then return x.elo, x.puesto, x end end
    return INICIAL, nil
end

-------------------------------------------------------------------------------
-- Campeones de torneo
-------------------------------------------------------------------------------
local function Campeon(torneo, campeon, formato, n, org)
    for _, c in ipairs(DB().campeones) do if c.torneo == torneo and c.campeon == campeon and time() - c.t < 6 * 3600 then return false end end
    table.insert(DB().campeones, 1, { torneo = torneo, campeon = campeon, formato = formato, n = n, org = org, t = time() })
    while #DB().campeones > 200 do table.remove(DB().campeones) end
    cache = nil
    W:Fire("FAMA")
    return true
end
W:Listen("TOURNEY_CHAMPION", function(t, id)
    if not t or t.remote then return end                     -- solo el organizador lo anuncia
    local TN = W.Torneo
    local nombre = TN and TN:Name(id) or tostring(id)
    local n = 0
    for _ in pairs(t.parts or {}) do n = n + 1 end
    local fmt = TN and TN.FMT[t.format] and TN.FMT[t.format].text or t.format or ""
    if Campeon(t.name or "Torneo", nombre, fmt, n, me) then
        R:Enviar("T", W.Limpio(t.name or "Torneo", 40), W.Limpio(nombre, 40), W.Limpio(fmt, 30), n)
    end
end)
R:On("T", function(c, quien)
    if Campeon(c[1] or "Torneo", c[2] or "?", c[3] or "", tonumber(c[4]) or 0, quien) then
        W:Print(format("|cffffd152Salón de la Fama|r: ¡%s gana «%s»! (organiza %s)", c[2] or "?", c[1] or "", quien))
    end
end)

-------------------------------------------------------------------------------
-- Página
-------------------------------------------------------------------------------
local S = W:RegisterSection({
    key = "fama", name = "Salón de la Fama", slash = "fama", order = 75, icon = "Interface\\Icons\\Achievement_Arena_2v2_7",
    desc = "Clasificación ELO de duelos de la comunidad, el registro de duelos y los campeones de cada torneo.",
})
S.status = function() local elo, pos = FA:Mio(); return format("Tu ELO: %d%s", elo, pos and (" (puesto " .. pos .. ")") or "") end

local p
local MEDALLA = { { 1, 0.82, 0.2 }, { 0.78, 0.82, 0.88 }, { 0.80, 0.50, 0.25 } }
local vista = "elo"

local function Podio(i)
    local f = CreateFrame("Frame", nil, p)
    local col = MEDALLA[i]
    f:SetBackdrop({ bgFile = UI.WHITE, edgeFile = UI.WHITE, edgeSize = 1 })
    f:SetBackdropColor(col[1] * 0.14, col[2] * 0.14, col[3] * 0.14, 0.95); f:SetBackdropBorderColor(col[1], col[2], col[3], 0.8)
    local g = f:CreateTexture(nil, "BACKGROUND", nil, 1); g:SetTexture(UI.T.glow); g:SetBlendMode("ADD"); g:SetVertexColor(col[1], col[2], col[3], 0.18); g:SetAllPoints()
    f.n = UI.Text(f, 30, col); f.n:SetPoint("LEFT", 16, 0); f.n:SetText(i)
    f.ic = f:CreateTexture(nil, "ARTWORK"); f.ic:SetSize(34, 34); f.ic:SetPoint("LEFT", 52, 0)
    f.nom = UI.Text(f, 15, { 1, 1, 1 }); f.nom:SetPoint("TOPLEFT", f.ic, "TOPRIGHT", 10, 0); f.nom:SetPoint("RIGHT", -10, 0)
    f.det = UI.Text(f, 11, C.dim, "body"); f.det:SetPoint("BOTTOMLEFT", f.ic, "BOTTOMRIGHT", 10, 0); f.det:SetPoint("RIGHT", -10, 0)
    f.elo = UI.Text(f, 22, col); f.elo:SetPoint("RIGHT", -14, 0); f.elo:SetJustifyH("RIGHT")
    return f
end

S.build = function(page)
    p = page
    W:PageHead(p)
    p.podio = {}
    for i = 1, 3 do
        local f = Podio(i); f:SetHeight(64)
        if i == 1 then f:SetPoint("TOPLEFT") else f:SetPoint("LEFT", p.podio[i - 1], "RIGHT", 12, 0) end
        p.podio[i] = f
    end
    p:SetScript("OnSizeChanged", function(self, w) for _, f in ipairs(self.podio) do f:SetWidth((w - 24) / 3) end end)
    for _, f in ipairs(p.podio) do f:SetWidth(320) end

    p.tabs = UI.Tabs(p, { { "elo", "Clasificación" }, { "duelos", "Duelos" }, { "campeones", "Campeones" } }, function(k) vista = k; S.refresh(p) end)
    p.tabs:SetPoint("TOPLEFT", p.podio[1], "BOTTOMLEFT", 0, -12); p.tabs:SetPoint("RIGHT", p, "RIGHT", 0, 0)
    p.yo = UI.Text(p, 12, UI.ORO, "body"); p.yo:SetPoint("BOTTOMRIGHT", p.tabs, "BOTTOMRIGHT", 0, 8); p.yo:SetJustifyH("RIGHT")

    -- tres juegos de columnas y una sola lista
    p.cols = {
        elo = UI.Columnas(p, { { "#", 8, 30 }, { "Nombre", 60, 170 }, { "ELO", 240, 60, "RIGHT" }, { "Victorias", 320, 70, "RIGHT" }, { "Derrotas", 400, 70, "RIGHT" },
            { "% victorias", 480, 80, "RIGHT" }, { "Racha", 580, 70, "RIGHT" }, { "Mejor ELO", 660, 80, "RIGHT" }, { "Títulos", 760, 60, "RIGHT" }, { "Último duelo", 840, 110, "RIGHT" } }),
        duelos = UI.Columnas(p, { { "Cuándo", 8, 120 }, { "Ganador", 140, 200 }, { "", 345, 30 }, { "Perdedor", 380, 200 }, { "Cómo", 590, 120 } }),
        campeones = UI.Columnas(p, { { "Cuándo", 8, 120 }, { "Torneo", 140, 260 }, { "Campeón", 410, 190 }, { "Formato", 610, 200 }, { "Organiza", 820, 130 } }),
    }
    for _, c in pairs(p.cols) do c:SetPoint("TOPLEFT", p.tabs, "BOTTOMLEFT", 0, -8); c:SetPoint("RIGHT", p, "RIGHT", 0, 0) end
    p.lista = UI.Lista(p, 26, function(r)
        r.c = {}
        for i = 1, 10 do r.c[i] = UI.Celda(r, 0, 10, 12) end
        r.ic = r:CreateTexture(nil, "ARTWORK"); r.ic:SetSize(16, 16)
        r.ic2 = r:CreateTexture(nil, "ARTWORK"); r.ic2:SetSize(16, 16)
        r.marco = UI.Tex(r, "BACKGROUND", UI.ORO, 0.10); r.marco:SetAllPoints(); r.marco:Hide()
    end, function(r, x)
        local function Pon(i, xx, w, txt, just, col, size)
            local c = r.c[i]; c:ClearAllPoints(); c:SetPoint("LEFT", xx, 0); c:SetWidth(w); c:SetJustifyH(just or "LEFT")
            c:SetFont(UI.BODY, size or 12, ""); local k = col or C.text; c:SetTextColor(k[1], k[2], k[3]); c:SetText(txt or ""); c:Show()
        end
        for i = 1, 10 do r.c[i]:Hide() end
        r.ic:Hide(); r.ic2:Hide(); r.marco:Hide()
        if vista == "elo" then
            local med = MEDALLA[x.puesto]
            Pon(1, 8, 30, x.puesto, nil, med or C.dim, 13)
            r.ic:ClearAllPoints(); r.ic:SetPoint("LEFT", 38, 0); if UI.ClassIcon(r.ic, x.clase) then r.ic:Show() end
            Pon(2, 60, 170, W.ColorName(x.nombre, x.clase), nil, nil, 13)
            Pon(3, 240, 60, x.elo, "RIGHT", UI.ORO, 13)
            Pon(4, 320, 70, x.v, "RIGHT", C.good); Pon(5, 400, 70, x.d, "RIGHT", C.bad)
            local tot = x.v + x.d
            Pon(6, 480, 80, tot > 0 and format("%d %%", x.v * 100 / tot) or "-", "RIGHT")
            Pon(7, 580, 70, x.racha > 0 and ("|cff55ff77+" .. x.racha .. "|r") or (x.racha < 0 and ("|cffff6655" .. x.racha .. "|r") or "0"), "RIGHT")
            Pon(8, 660, 80, x.mejorElo, "RIGHT", C.dim)
            Pon(9, 760, 60, (x.titulos or 0) > 0 and ("|cffffd152" .. x.titulos .. "|r") or "", "RIGHT")
            Pon(10, 840, 110, x.t and W.Hace(x.t) or "", "RIGHT", C.dim, 11)
            if x.nombre == me or x.nombre == FA.buscar then r.marco:Show() end
        elseif vista == "duelos" then
            Pon(1, 8, 120, W.Fecha(x.t, true), nil, C.dim, 11)
            r.ic:ClearAllPoints(); r.ic:SetPoint("LEFT", 140, 0); if UI.ClassIcon(r.ic, x.cw) then r.ic:Show() end
            Pon(2, 162, 180, W.ColorName(x.w, x.cw), nil, nil, 13)
            Pon(3, 345, 30, "|cffdc2a1fvs|r", "CENTER")
            r.ic2:ClearAllPoints(); r.ic2:SetPoint("LEFT", 380, 0); if UI.ClassIcon(r.ic2, x.cl) then r.ic2:Show() end
            Pon(4, 402, 180, W.ColorName(x.l, x.cl), nil, nil, 13)
            Pon(5, 590, 160, x.h and "|cffff9955el perdedor huyó|r" or "derrota", nil, C.dim)
            if x.w == me or x.l == me then r.marco:Show() end
        else
            Pon(1, 8, 120, W.Fecha(x.t, true), nil, C.dim, 11)
            Pon(2, 140, 260, x.torneo, nil, { 1, 1, 1 }, 13)
            Pon(3, 410, 190, "|TInterface\\Icons\\INV_Misc_Trophy_Argent:14|t " .. x.campeon, nil, UI.ORO, 13)
            Pon(4, 610, 200, (x.formato or "") .. ((x.n or 0) > 0 and (" · " .. x.n .. " particip.") or ""), nil, C.dim)
            Pon(5, 820, 130, x.org or "", nil, C.dim)
        end
    end)
    p.lista:SetPoint("TOPLEFT", p.cols.elo, "BOTTOMLEFT", 0, -2); p.lista:SetPoint("BOTTOMRIGHT", 0, 28)
    p.vistos = UI.Check(p, "Apuntar también los duelos que veo de otros", function() return DB().vistos end, function(v) DB().vistos = v end)
    p.vistos:SetPoint("BOTTOMLEFT", 0, 2)
    p.comp = UI.Check(p, "Compartir mis duelos en la Red", function() return DB().compartir end, function(v) DB().compartir = v end)
    p.comp:SetPoint("LEFT", p.vistos, "RIGHT", 24, 0)
    p.tabs:Select("elo")
    W:Listen("FAMA", function() if p:IsShown() then S.refresh(p) end end)
end

S.refresh = function(page)
    page = page or p
    local cl = FA.Clasificacion()
    for i, f in ipairs(page.podio) do
        local x = cl[i]
        if x then
            UI.ClassIcon(f.ic, x.clase); f.ic:Show()
            f.nom:SetText(W.ColorName(x.nombre, x.clase)); f.det:SetText(format("%d victorias · %d derrotas%s", x.v, x.d, (x.titulos or 0) > 0 and (" · " .. x.titulos .. " títulos") or ""))
            f.elo:SetText(x.elo)
        else
            f.ic:Hide(); f.nom:SetText("|cff666666Libre|r"); f.det:SetText("Gana duelos para subir al podio"); f.elo:SetText("")
        end
    end
    local elo, pos, mio = FA:Mio()
    page.yo:SetText(format("Tú: %d ELO%s%s", elo, pos and ("  ·  puesto " .. pos .. " de " .. #cl) or "", mio and ("  ·  " .. mio.v .. "-" .. mio.d) or ""))
    for k, c in pairs(page.cols) do if k == vista then c:Show() else c:Hide() end end
    if vista == "elo" then
        page.lista:SetData(cl); page.lista:Vacio("Aún no hay duelos apuntados. Reta a alguien: el duelo se apunta solo.")
        if FA.buscar then for i, x in ipairs(cl) do if x.nombre == FA.buscar then page.lista.off = math.max(0, i - 4); page.lista:Refresh() end end end
    elseif vista == "duelos" then
        local d = {}
        for i = #DB().duelos, 1, -1 do d[#d + 1] = DB().duelos[i] end
        page.lista:SetData(d); page.lista:Vacio("Aún no hay duelos apuntados.")
    else
        local d = {}
        for _, c in ipairs(DB().campeones) do d[#d + 1] = c end
        -- los torneos que organizaste antes de la 7.0 también cuentan
        for _, h in ipairs(W.db.torneo.history or {}) do
            if h.champion then
                local ya
                for _, c in ipairs(d) do if c.torneo == h.name and c.campeon == h.champion then ya = true end end
                if not ya then d[#d + 1] = { torneo = h.name, campeon = h.champion, t = h.at or 0, formato = W.Torneo and W.Torneo.FMT[h.format] and W.Torneo.FMT[h.format].text or "", org = me } end
            end
        end
        table.sort(d, function(a, b) return (a.t or 0) > (b.t or 0) end)
        page.lista:SetData(d); page.lista:Vacio("Todavía no hay campeones. ¡Organiza un torneo en Arena > Wargames!")
    end
end
