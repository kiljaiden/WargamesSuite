--[[
    Wargames Suite 4 - motor de torneos (sección Wargames > Torneo)

    Formatos:
      single   Eliminación directa (cabezas de serie, pases directos, 3.er puesto opcional)
      double   Doble eliminación (cuadro de ganadores y de perdedores, gran final con reinicio opcional)
      league   Liga todos contra todos (una vuelta o ida y vuelta)
      swiss    Sistema suizo (emparejamiento por puntos sin repetir rival, desempate Buchholz)
      groups   Fase de grupos + eliminatoria
      koth     Rey de la colina (el ganador se queda; racha objetivo o último en pie)
      ladder   Escalera (desafíos a puestos de arriba; si ganas, ocupas su puesto)
      ffa      Todos contra todos por puntos (rondas libres tipo Gurubashi; puntos por puesto)

    Partido: { id, sec, round, idx, a, b, sa, sb, bo, w, l, done, to = {id, side}, lto = {id, side} }
      a/b = id de participante, 0 = pase directo (bye), nil = por decidir.
    El organizador es quien crea el torneo; los demás lo reciben por WGS4 (TB) y lo ven sin poder tocarlo.
]]
local W = WGS
local TN = {}
W.Torneo = TN

TN.FORMATS = {
    { value = "single", text = "Eliminación directa", bracket = true,
      desc = "Quien pierde queda fuera. Cabezas de serie, pases directos si no sois potencia de 2 y partido por el 3.er puesto." },
    { value = "double", text = "Doble eliminación", bracket = true,
      desc = "Hace falta perder dos veces para quedar fuera: cuadro de ganadores, cuadro de perdedores y gran final." },
    { value = "league", text = "Liga (todos contra todos)",
      desc = "Cada participante juega contra todos los demás, a una vuelta o ida y vuelta. Gana quien más victorias sume." },
    { value = "swiss", text = "Sistema suizo",
      desc = "Varias rondas emparejando a quienes van igual de puntos, sin repetir rival. Ideal para muchos participantes." },
    { value = "groups", text = "Grupos + eliminatoria", bracket = true,
      desc = "Liga dentro de cada grupo y los mejores de cada grupo pasan a un cuadro de eliminación directa." },
    { value = "koth", text = "Rey de la colina",
      desc = "El ganador se queda en la arena y entra el siguiente. Gana quien encadene la racha objetivo o quede el último." },
    { value = "ladder", text = "Escalera de desafíos",
      desc = "Ranking abierto: se reta a quien está unos puestos por encima y, si ganas, ocupas su puesto." },
    { value = "ffa", text = "Todos contra todos por puntos",
      desc = "Rondas libres (arena de Gurubashi, todos a la vez): se apunta el orden de cada ronda y se suman puntos por puesto." },
}
TN.FMT = {}
for _, f in ipairs(TN.FORMATS) do TN.FMT[f.value] = f end
TN.FFA_POINTS = { 10, 8, 6, 5, 4, 3, 2, 1 }

local function DB() return W.db.torneo end
function TN:Get() return DB().current end
function TN:IsOwner() local t = DB().current; return t and not t.remote end
function TN:View() local d = DB(); return d.current or d.remote end

-------------------------------------------------------------------------------
-- Serialización segura (sin loadstring): n<num>; s<len>:<texto> T F { k v ... }
-------------------------------------------------------------------------------
local function Enc(v, out)
    local t = type(v)
    if t == "number" then out[#out + 1] = "n" .. v .. ";"
    elseif t == "string" then out[#out + 1] = "s" .. #v .. ":" .. v
    elseif t == "boolean" then out[#out + 1] = v and "T" or "F"
    elseif t == "table" then
        out[#out + 1] = "{"
        for k, vv in pairs(v) do if type(vv) ~= "function" then Enc(k, out); Enc(vv, out) end end
        out[#out + 1] = "}"
    end
end
function TN.Encode(v) local out = {}; Enc(v, out); return table.concat(out) end
local function Dec(s, i)
    local c = s:sub(i, i)
    if c == "n" then local j = s:find(";", i, true); return tonumber(s:sub(i + 1, j - 1)), j + 1
    elseif c == "s" then
        local j = s:find(":", i, true); local len = tonumber(s:sub(i + 1, j - 1))
        return s:sub(j + 1, j + len), j + len + 1
    elseif c == "T" then return true, i + 1
    elseif c == "F" then return false, i + 1
    elseif c == "{" then
        local t = {}
        i = i + 1
        while s:sub(i, i) ~= "}" do
            if i > #s then error("datos cortados") end
            local k, v
            k, i = Dec(s, i); v, i = Dec(s, i)
            if k ~= nil then t[k] = v end
        end
        return t, i + 1
    end
    error("dato no válido")
end
function TN.Decode(s) local ok, v = pcall(Dec, s, 1); if ok then return v end end

-------------------------------------------------------------------------------
-- Utilidades
-------------------------------------------------------------------------------
function TN:P(id) local t = TN:View(); return t and t.parts[id] end
function TN:Name(id)
    if id == 0 then return "pase directo" end
    if not id then return "por decidir" end
    local p = TN:P(id)
    return p and p.name or "?"
end
function TN:ColorName(id)
    local p = TN:P(id)
    if not p then return TN:Name(id) end
    if p.class then return W.ColorName(p.name, p.class) end
    return "|cffffffff" .. p.name .. "|r"
end
local function NewMatch(t, sec, round, idx, a, b, bo)
    t.nextId = (t.nextId or 0) + 1
    local m = { id = t.nextId, sec = sec, round = round, idx = idx, a = a, b = b, sa = 0, sb = 0, bo = bo or t.opts.bestOf or 1 }
    t.matches[m.id] = m
    t.order[#t.order + 1] = m.id
    return m
end
local function Shuffle(list) for i = #list, 2, -1 do local j = math.random(i); list[i], list[j] = list[j], list[i] end return list end
TN.Shuffle = Shuffle
local function Pow2(n) local p = 1; while p < n do p = p * 2 end return p end
local function SeedOrder(P)
    local o = { 1, 2 }
    while #o < P do
        local n, nx = #o * 2, {}
        for _, s in ipairs(o) do nx[#nx + 1] = s; nx[#nx + 1] = n + 1 - s end
        o = nx
    end
    return o
end

-------------------------------------------------------------------------------
-- Avance de los cuadros
-------------------------------------------------------------------------------
local Finish
local function Fill(t, ref, pid)
    if not ref then return end
    local m = t.matches[ref[1]]
    if not m then return end
    m[ref[2]] = pid
    if m.a ~= nil and m.b ~= nil and not m.done then
        if m.a == 0 and m.b == 0 then Finish(t, m, 0, 0)
        elseif m.a == 0 then Finish(t, m, m.b, 0)
        elseif m.b == 0 then Finish(t, m, m.a, 0) end
    end
end
Finish = function(t, m, w, l)
    m.w, m.l, m.done = w, l, true
    Fill(t, m.to, w)
    Fill(t, m.lto, l)
    if TN.OnFinish then TN.OnFinish(t, m) end
end

local function RoundName(t, m)
    if m.sec == "GF" then return m.round == 2 and "Gran final (reinicio)" or "Gran final" end
    if m.sec == "TP" then return "Tercer puesto" end
    if m.sec == "L" then return "Perdedores · ronda " .. m.round end
    if m.sec == "W" or m.sec == "P" then
        local total = m.sec == "P" and t.pRounds or t.wRounds
        local left = total - m.round
        local prefix = (t.format == "double" and m.sec == "W") and "Ganadores · " or ""
        if left == 0 then return prefix .. (t.format == "double" and "final" or "Final") end
        if left == 1 then return prefix .. "Semifinal" end
        if left == 2 then return prefix .. "Cuartos" end
        if left == 3 then return prefix .. "Octavos" end
        return prefix .. "Ronda " .. m.round
    end
    if m.sec:find("^G") then return "Grupo " .. m.sec:sub(2) .. " · jornada " .. m.round end
    if m.sec == "R" then return "Jornada " .. m.round end
    if m.sec == "S" then return "Ronda " .. m.round end
    if m.sec == "K" then return "Combate " .. m.round end
    if m.sec == "X" then return "Desafío " .. m.round end
    return "Ronda " .. m.round
end
TN.RoundName = RoundName

-------------------------------------------------------------------------------
-- Construcción por formato
-------------------------------------------------------------------------------
-- cuadro de eliminación directa en la sección sec con los participantes en orden de cabeza de serie
local function BuildElim(t, sec, seeds, withThird, finalBo)
    local n = #seeds
    local P = math.max(2, Pow2(n))
    local k = math.log(P) / math.log(2)
    k = math.floor(k + 0.5)
    local order = SeedOrder(P)
    local rounds = {}
    rounds[1] = {}
    for i = 1, P / 2 do
        local sa, sb = order[2 * i - 1], order[2 * i]
        rounds[1][i] = NewMatch(t, sec, 1, i, nil, nil)
        rounds[1][i].seedA, rounds[1][i].seedB = sa, sb
    end
    for r = 2, k do
        rounds[r] = {}
        for i = 1, #rounds[r - 1] / 2 do
            local m = NewMatch(t, sec, r, i, nil, nil, r == k and (finalBo or t.opts.finalBestOf) or nil)
            rounds[r][i] = m
            rounds[r - 1][2 * i - 1].to = { m.id, "a" }
            rounds[r - 1][2 * i].to = { m.id, "b" }
        end
    end
    if k == 1 then rounds[1][1].bo = finalBo or t.opts.finalBestOf or rounds[1][1].bo end
    if withThird and k >= 2 then
        local tp = NewMatch(t, "TP", k, 1, nil, nil, t.opts.finalBestOf)
        rounds[k - 1][1].lto = { tp.id, "a" }
        rounds[k - 1][2].lto = { tp.id, "b" }
        t.third = tp.id
    end
    return rounds, k, function()
        for i, m in ipairs(rounds[1]) do
            Fill(t, { m.id, "a" }, seeds[m.seedA] or 0)
            Fill(t, { m.id, "b" }, seeds[m.seedB] or 0)
        end
    end
end

local function BuildSingle(t, seeds)
    local rounds, k, start = BuildElim(t, "W", seeds, t.opts.third)
    t.wRounds = k
    t.final = rounds[k][1].id
    start()
end

local function BuildDouble(t, seeds)
    if #seeds < 3 then return BuildSingle(t, seeds) end
    local rounds, k, start = BuildElim(t, "W", seeds, false, t.opts.bestOf)
    t.wRounds = k
    -- cuadro de perdedores
    local L = {}
    local lr = 0
    -- ronda 1 de perdedores: perdedores de la ronda 1 de ganadores, por parejas
    lr = lr + 1; L[lr] = {}
    for i = 1, #rounds[1] / 2 do
        local m = NewMatch(t, "L", lr, i)
        L[lr][i] = m
        rounds[1][2 * i - 1].lto = { m.id, "a" }
        rounds[1][2 * i].lto = { m.id, "b" }
    end
    for j = 2, k do
        -- ronda de "caída": ganadores de la anterior de perdedores contra los que caen de la ronda j de ganadores
        lr = lr + 1; L[lr] = {}
        local prev = L[lr - 1]
        local drop = rounds[j]
        for i = 1, #prev do
            local m = NewMatch(t, "L", lr, i)
            L[lr][i] = m
            prev[i].to = { m.id, "a" }
            local di = (j % 2 == 0) and (#drop + 1 - i) or i     -- orden invertido para evitar revanchas
            drop[di].lto = { m.id, "b" }
        end
        -- ronda interna (si quedan más de uno)
        if j < k then
            lr = lr + 1; L[lr] = {}
            local pv = L[lr - 1]
            for i = 1, #pv / 2 do
                local m = NewMatch(t, "L", lr, i)
                L[lr][i] = m
                pv[2 * i - 1].to = { m.id, "a" }
                pv[2 * i].to = { m.id, "b" }
            end
        end
    end
    t.lRounds = lr
    local gf = NewMatch(t, "GF", 1, 1, nil, nil, t.opts.finalBestOf)
    rounds[k][1].to = { gf.id, "a" }
    L[lr][1].to = { gf.id, "b" }
    t.final = gf.id
    t.wFinal = rounds[k][1].id
    t.lFinal = L[lr][1].id
    start()
end

-- liga por el método del círculo; devuelve las jornadas
local function RoundRobin(t, sec, ids, double)
    local list = {}
    for _, id in ipairs(ids) do list[#list + 1] = id end
    if #list % 2 == 1 then list[#list + 1] = 0 end
    local n = #list
    local rounds = n - 1
    local made = 0
    for leg = 1, double and 2 or 1 do
        local arr = {}
        for i, v in ipairs(list) do arr[i] = v end
        for r = 1, rounds do
            for i = 1, n / 2 do
                local a, b = arr[i], arr[n + 1 - i]
                if leg == 2 then a, b = b, a end
                if a ~= 0 and b ~= 0 then
                    made = made + 1
                    local m = NewMatch(t, sec, r + (leg - 1) * rounds, made, a, b)
                end
            end
            -- rotar todos menos el primero
            local last = table.remove(arr)
            table.insert(arr, 2, last)
        end
    end
    return rounds * (double and 2 or 1)
end

local function BuildLeague(t, seeds) t.leagueRounds = RoundRobin(t, "R", seeds, t.opts.double) end

local function BuildGroups(t, seeds)
    local G = math.max(2, math.min(8, t.opts.groups or 2))
    while G > 1 and #seeds < G * 2 do G = G / 2 end
    G = math.floor(G)
    t.groups = {}
    for g = 1, G do t.groups[g] = {} end
    -- reparto en serpiente: 1-2-3-4-4-3-2-1...
    for i, id in ipairs(seeds) do
        local row = math.floor((i - 1) / G)
        local pos = (i - 1) % G + 1
        local g = (row % 2 == 0) and pos or (G + 1 - pos)
        table.insert(t.groups[g], id)
        t.parts[id].group = g
    end
    for g = 1, G do RoundRobin(t, "G" .. g, t.groups[g], t.opts.double) end
    t.phase = "groups"
end

local function SwissRound(t)
    t.sRound = (t.sRound or 0) + 1
    local r = t.sRound
    local st = TN:Standings()
    local ids = {}
    for _, row in ipairs(st) do ids[#ids + 1] = row.id end
    if r == 1 then
        -- primera ronda: mitad de arriba contra mitad de abajo
        ids = {}
        for _, id in ipairs(t.seeds) do ids[#ids + 1] = id end
        local half = math.ceil(#ids / 2)
        local top, bot = {}, {}
        for i, id in ipairs(ids) do if i <= half then top[#top + 1] = id else bot[#bot + 1] = id end end
        ids = {}
        for i = 1, half do ids[#ids + 1] = top[i]; if bot[i] then ids[#ids + 1] = bot[i] end end
    end
    -- pase directo al más bajo que aún no lo haya tenido
    if #ids % 2 == 1 then
        for i = #ids, 1, -1 do
            local p = t.parts[ids[i]]
            if not p.bye then
                p.bye = true
                local m = NewMatch(t, "S", r, 0, ids[i], 0)
                m.w, m.l, m.done = ids[i], 0, true
                table.remove(ids, i)
                break
            end
        end
    end
    local played = {}
    for _, m in pairs(t.matches) do if m.a and m.b then played[m.a .. "-" .. m.b] = true; played[m.b .. "-" .. m.a] = true end end
    local used, idx = {}, 0
    for i, a in ipairs(ids) do
        if not used[a] then
            used[a] = true
            local pick
            for j = i + 1, #ids do local b = ids[j]; if not used[b] and not played[a .. "-" .. b] then pick = b break end end
            if not pick then for j = i + 1, #ids do if not used[ids[j]] then pick = ids[j] break end end end
            if pick then
                used[pick] = true
                idx = idx + 1
                NewMatch(t, "S", r, idx, a, pick)
            end
        end
    end
end

local function KothNext(t)
    local q = t.queue
    if #q == 0 then return end
    t.kRound = (t.kRound or 0) + 1
    local challenger = table.remove(q, 1)
    NewMatch(t, "K", t.kRound, 1, t.king, challenger)
end

-------------------------------------------------------------------------------
-- Crear
-------------------------------------------------------------------------------
-- opts: formato y opciones; list: { {name=, class=, members={...}} } en orden de cabeza de serie
function TN:Create(name, format, opts, list)
    if #list < 2 then return nil, "Hacen falta al menos 2 participantes." end
    local t = { name = name, format = format, opts = {}, parts = {}, matches = {}, order = {}, created = time(),
        owner = UnitName("player"), seeds = {}, ptype = opts.ptype }
    for k, v in pairs(opts) do t.opts[k] = v end
    for i, p in ipairs(list) do
        local members = {}
        for _, mm in ipairs(p.members or {}) do members[#members + 1] = mm end
        t.parts[i] = { id = i, name = p.name, class = p.class, members = members, seed = i }
        t.seeds[i] = i
    end
    DB().current = t
    DB().remote = nil
    wipe(DB().undo)
    if format == "single" then BuildSingle(t, t.seeds)
    elseif format == "double" then BuildDouble(t, t.seeds)
    elseif format == "league" then BuildLeague(t, t.seeds)
    elseif format == "groups" then BuildGroups(t, t.seeds)
    elseif format == "swiss" then
        t.sRounds = (opts.swissRounds and opts.swissRounds > 0) and opts.swissRounds or math.ceil(math.log(#list) / math.log(2))
        SwissRound(t)
    elseif format == "koth" then
        t.king = t.seeds[1]
        t.queue = {}
        for i = 2, #t.seeds do t.queue[#t.queue + 1] = t.seeds[i] end
        t.streak, t.best = 0, {}
        KothNext(t)
    elseif format == "ladder" then
        t.ladder = {}
        for i, id in ipairs(t.seeds) do t.ladder[i] = id end
        t.xRound = 0
    elseif format == "ffa" then
        t.ffa = {}
        t.ffaRounds = opts.ffaRounds or 3
    end
    TN:Changed()
    return t
end

-------------------------------------------------------------------------------
-- Resultados
-------------------------------------------------------------------------------
function TN:Snapshot()
    local t = DB().current
    if not t then return end
    local u = DB().undo
    u[#u + 1] = TN.Encode(t)
    while #u > 15 do table.remove(u, 1) end
end
function TN:Undo()
    local u = DB().undo
    local s = table.remove(u)
    if not s then W:Print("No hay nada que deshacer.") return end
    local t = TN.Decode(s)
    if t then DB().current = t; TN:Changed(); W:Print("Último cambio deshecho.") end
end

local function GroupsDone(t)
    for _, m in pairs(t.matches) do if m.sec:find("^G") and not m.done then return false end end
    return true
end
local function AllDone(t, sec)
    for _, m in pairs(t.matches) do if (not sec or m.sec == sec) and not m.done then return false end end
    return true
end

-- después de cada resultado: rondas nuevas, reinicio de la gran final, fin del torneo
local function AfterResult(t, m)
    if t.format == "double" and m.sec == "GF" and m.round == 1 and m.w == m.b and t.opts.reset then
        local gf2 = NewMatch(t, "GF", 2, 1, m.a, m.b, t.opts.finalBestOf)
        t.final = gf2.id
    elseif t.format == "groups" and t.phase == "groups" and GroupsDone(t) then
        local adv = math.max(1, t.opts.advance or 2)
        local seeds = {}
        for place = 1, adv do
            local gs = {}
            for g = 1, #t.groups do gs[#gs + 1] = g end
            if place % 2 == 0 then local r = {}; for i = #gs, 1, -1 do r[#r + 1] = gs[i] end; gs = r end
            for _, g in ipairs(gs) do
                local row = TN:Standings("G" .. g)[place]
                if row then seeds[#seeds + 1] = row.id end
            end
        end
        t.phase = "playoffs"
        local rounds, k, start = BuildElim(t, "P", seeds, t.opts.third)
        t.pRounds = k
        t.final = rounds[k][1].id
        start()
    elseif t.format == "swiss" and AllDone(t, "S") and (t.sRound or 0) < t.sRounds then
        SwissRound(t)
    elseif t.format == "koth" then
        local loser = m.l
        if m.w == t.king then t.streak = t.streak + 1 else t.king = m.w; t.streak = 1 end
        local p = t.parts[t.king]
        p.bestStreak = math.max(p.bestStreak or 0, t.streak)
        if (t.opts.kothMode or "cola") == "cola" then table.insert(t.queue, loser) else t.parts[loser].out = true end
        local target = t.opts.streak or 5
        if (target > 0 and t.streak >= target) or #t.queue == 0 then t.champion = t.king
        else KothNext(t) end
    elseif t.format == "ladder" then
        local lad = t.ladder
        if m.w == m.a then -- el retador (a) gana: ocupa el puesto del defensor
            local pa, pb
            for i, id in ipairs(lad) do if id == m.a then pa = i elseif id == m.b then pb = i end end
            if pa and pb and pa > pb then table.remove(lad, pa); table.insert(lad, pb, m.a) end
        end
    end
    -- campeón
    local f = t.final and t.matches[t.final]
    if f and f.done and (t.format ~= "double" or f.sec ~= "GF" or f.round == 2 or f.w == f.a or not t.opts.reset) then
        t.champion = f.w
    end
    if (t.format == "league" and AllDone(t)) or (t.format == "swiss" and AllDone(t) and (t.sRound or 0) >= t.sRounds) then
        local st = TN:Standings()
        t.champion = st[1] and st[1].id
    end
end

-- suma un juego al lado ("a"/"b"); cierra el partido al llegar a la mitad + 1 del "al mejor de"
function TN:AddGame(id, side, delta)
    local t = DB().current
    local m = t and t.matches[id]
    if not m or m.done or not m.a or not m.b then return end
    TN:Snapshot()
    local key = side == "a" and "sa" or "sb"
    m[key] = math.max(0, m[key] + (delta or 1))
    local need = math.floor((m.bo or 1) / 2) + 1
    if m.sa >= need then Finish(t, m, m.a, m.b); AfterResult(t, m)
    elseif m.sb >= need then Finish(t, m, m.b, m.a); AfterResult(t, m) end
    TN:Changed()
end
-- da el partido por ganado a un lado directamente
function TN:SetWinner(id, side)
    local t = DB().current
    local m = t and t.matches[id]
    if not m or m.done or not m.a or not m.b then return end
    TN:Snapshot()
    local need = math.floor((m.bo or 1) / 2) + 1
    if side == "a" then m.sa = math.max(m.sa, need); Finish(t, m, m.a, m.b) else m.sb = math.max(m.sb, need); Finish(t, m, m.b, m.a) end
    AfterResult(t, m)
    TN:Changed()
end
-- escalera: crear un desafío
function TN:Challenge(challenger, defender)
    local t = DB().current
    if not t or t.format ~= "ladder" then return end
    local pc, pd
    for i, id in ipairs(t.ladder) do if id == challenger then pc = i elseif id == defender then pd = i end end
    if not pc or not pd or pd >= pc then return nil, "Solo se reta a alguien que está por encima." end
    if pc - pd > (t.opts.ladderUp or 2) then return nil, "Solo se puede retar hasta " .. (t.opts.ladderUp or 2) .. " puestos por encima." end
    for _, m in pairs(t.matches) do if not m.done and (m.a == challenger or m.b == challenger or m.a == defender or m.b == defender) then
        return nil, "Uno de los dos ya tiene un desafío pendiente." end end
    TN:Snapshot()
    t.xRound = (t.xRound or 0) + 1
    NewMatch(t, "X", t.xRound, 1, challenger, defender)
    TN:Changed()
    return true
end
-- todos contra todos por puntos: guardar el orden de llegada de una ronda
function TN:SaveFFARound(orderIds)
    local t = DB().current
    if not t or t.format ~= "ffa" then return end
    TN:Snapshot()
    t.ffa[#t.ffa + 1] = orderIds
    if #t.ffa >= t.ffaRounds then local st = TN:Standings(); t.champion = st[1] and st[1].id end
    TN:Changed()
end
function TN:End()
    local t = DB().current
    if not t then return end
    local st = TN:Standings()
    local h = DB().history
    table.insert(h, 1, { name = t.name, format = t.format, at = time(), n = 0, champion = t.champion and TN:Name(t.champion),
        podium = { st[1] and TN:Name(st[1].id), st[2] and TN:Name(st[2].id), st[3] and TN:Name(st[3].id) } })
    for _ in pairs(t.parts) do h[1].n = h[1].n + 1 end
    while #h > 20 do table.remove(h) end
    DB().current = nil
    wipe(DB().undo)
    TN:Changed()
end

-------------------------------------------------------------------------------
-- Clasificación
-------------------------------------------------------------------------------
-- sec: nil = todo el torneo; "G1".. = un grupo
function TN:Standings(sec)
    local t = TN:View()
    if not t then return {} end
    local rows, by = {}, {}
    local ids = {}
    if sec and sec:find("^G") then ids = t.groups[tonumber(sec:sub(2))] or {}
    else for id in pairs(t.parts) do ids[#ids + 1] = id end end
    for _, id in ipairs(ids) do
        local r = { id = id, pj = 0, w = 0, l = 0, gf = 0, ga = 0, pts = 0, buch = 0, streak = t.parts[id].bestStreak or 0 }
        rows[#rows + 1] = r; by[id] = r
    end
    local opp = {}
    for _, m in pairs(t.matches) do
        if m.done and (not sec or m.sec == sec) and m.a and m.b then
            for _, side in ipairs({ { m.a, m.sa, m.sb, m.b }, { m.b, m.sb, m.sa, m.a } }) do
                local r = by[side[1]]
                if r then
                    if side[4] ~= 0 then r.pj = r.pj + 1; r.gf = r.gf + side[2]; r.ga = r.ga + side[3]; opp[side[1]] = opp[side[1]] or {}; table.insert(opp[side[1]], side[4]) end
                    if m.w == side[1] then r.w = r.w + 1 elseif side[1] ~= 0 and side[4] ~= 0 then r.l = r.l + 1 end
                end
            end
        end
    end
    if t.format == "ffa" then
        for _, order in ipairs(t.ffa or {}) do
            for pos, id in ipairs(order) do local r = by[id]; if r then r.pts = r.pts + (TN.FFA_POINTS[pos] or 0); r.pj = r.pj + 1; if pos == 1 then r.w = r.w + 1 end end end
        end
    else
        for _, r in ipairs(rows) do r.pts = r.w * 3 end
    end
    for _, r in ipairs(rows) do for _, o in ipairs(opp[r.id] or {}) do if by[o] then r.buch = r.buch + by[o].w end end end
    if t.format == "ladder" then
        local pos = {}
        for i, id in ipairs(t.ladder) do pos[id] = i end
        table.sort(rows, function(a, b) return (pos[a.id] or 99) < (pos[b.id] or 99) end)
    elseif t.format == "koth" then
        table.sort(rows, function(a, b)
            if a.id == t.champion then return true elseif b.id == t.champion then return false end
            if a.streak ~= b.streak then return a.streak > b.streak end
            return a.w > b.w
        end)
    elseif t.format == "single" or t.format == "double" or (t.format == "groups" and t.phase == "playoffs" and not sec) then
        -- por hasta dónde llegó cada uno
        local reach = {}
        for _, m in pairs(t.matches) do
            if m.a or m.b then
                local depth = (m.sec == "GF" and 100 + m.round) or (m.sec == "TP" and 50) or (m.sec == "L" and m.round * 0.5) or (m.sec == "P" and 10 + m.round) or m.round
                for _, id in ipairs({ m.a, m.b }) do if id and id ~= 0 then reach[id] = math.max(reach[id] or 0, depth) end end
            end
        end
        local place = {}
        local f = t.final and t.matches[t.final]
        if t.champion then place[t.champion] = 1 end
        if f and f.done then place[f.l] = 2 end
        local tp = t.third and t.matches[t.third]
        if tp and tp.done then place[tp.w] = 3; place[tp.l] = 4 end
        if t.lFinal and t.matches[t.lFinal].done then place[t.matches[t.lFinal].l] = place[t.matches[t.lFinal].l] or 3 end
        table.sort(rows, function(a, b)
            local pa, pb = place[a.id] or 99, place[b.id] or 99
            if pa ~= pb then return pa < pb end
            local ra, rb = reach[a.id] or 0, reach[b.id] or 0
            if ra ~= rb then return ra > rb end
            if a.w ~= b.w then return a.w > b.w end
            return (a.gf - a.ga) > (b.gf - b.ga)
        end)
    else
        table.sort(rows, function(a, b)
            if a.pts ~= b.pts then return a.pts > b.pts end
            if t.format == "swiss" and a.buch ~= b.buch then return a.buch > b.buch end
            local da, db = a.gf - a.ga, b.gf - b.ga
            if da ~= db then return da > db end
            return (t.parts[a.id].seed or 0) < (t.parts[b.id].seed or 0)
        end)
    end
    return rows
end

-- partidos que se pueden jugar ya (los dos lados decididos y sin terminar)
function TN:Playable()
    local t = TN:View()
    local out = {}
    if not t then return out end
    for _, id in ipairs(t.order) do
        local m = t.matches[id]
        if not m.done and m.a and m.b and m.a ~= 0 and m.b ~= 0 then out[#out + 1] = m end
    end
    return out
end
-- partido pendiente de un participante (por nombre de jugador o de miembro)
function TN:MatchOf(name)
    local t = TN:View()
    if not t then return end
    for _, m in ipairs(TN:Playable()) do
        for _, side in ipairs({ "a", "b" }) do
            local p = t.parts[m[side]]
            if p and (p.name == name) then return m, side end
            if p then for _, mm in ipairs(p.members or {}) do if mm == name then return m, side end end end
        end
    end
end
function TN:Status()
    local t = TN:View()
    if not t then return "Sin torneo" end
    if t.champion then return "Campeón: " .. TN:Name(t.champion) end
    local n = #TN:Playable()
    if t.format == "ladder" then return "Escalera abierta · " .. n .. " desafíos pendientes" end
    if t.format == "ffa" then return format("Ronda %d de %d", #(t.ffa or {}) + 1, t.ffaRounds) end
    return n .. (n == 1 and " partido por jugar" or " partidos por jugar")
end

-------------------------------------------------------------------------------
-- Avisos, sincronización y duelos
-------------------------------------------------------------------------------
local function Chan() return W:Channel(DB().channel or "auto") end
function TN:AnnounceRound()
    local t = DB().current
    if not t then return end
    local ch = Chan()
    if not ch then W:Print("No estás en grupo.") return end
    local lines = { "[Torneo] " .. t.name .. " (" .. TN.FMT[t.format].text .. ")" }
    for _, m in ipairs(TN:Playable()) do
        lines[#lines + 1] = format("[Torneo] %s: %s contra %s%s", RoundName(t, m), TN:Name(m.a), TN:Name(m.b), (m.bo or 1) > 1 and (" (al mejor de " .. m.bo .. ")") or "")
        if #lines >= 9 then break end
    end
    if #lines == 1 then lines[2] = "[Torneo] " .. TN:Status() end
    W:SendLines(lines, ch)
end
function TN:WhisperMatches()
    local t = DB().current
    if not t then return end
    local n = 0
    for _, m in ipairs(TN:Playable()) do
        for _, side in ipairs({ { m.a, m.b }, { m.b, m.a } }) do
            local p, o = t.parts[side[1]], side[2]
            local targets = (#(p.members or {}) > 0) and p.members or { p.name }
            for _, who in ipairs(targets) do
                SendChatMessage(format("[Torneo] %s: te toca contra %s%s.", RoundName(t, m), TN:Name(o), (m.bo or 1) > 1 and (" al mejor de " .. m.bo) or ""), "WHISPER", nil, who)
                n = n + 1
            end
        end
    end
    W:Print(n > 0 and ("Susurrados " .. n .. " jugadores.") or "No hay partidos por jugar.")
end
TN.OnFinish = function(t, m)
    if t.remote or not DB().announce or m.l == 0 or m.w == 0 then return end
    local ch = Chan()
    if ch then
        W:After(0.2, function()
            W:SendLines({ format("[Torneo] %s gana a %s %d-%d (%s)", TN:Name(m.w), TN:Name(m.l), math.max(m.sa, m.sb), math.min(m.sa, m.sb), RoundName(t, m)) }, ch)
        end)
    end
end
local lastChamp
function TN:Changed()
    local t = DB().current
    if t and t.champion and lastChamp ~= tostring(t.created) .. t.champion then
        lastChamp = tostring(t.created) .. t.champion
        if W.Fire then W:Fire("TOURNEY_CHAMPION", t, t.champion) end
        local st = TN:Standings()
        local ch = Chan()
        local msg = format("[Torneo] ¡%s es el campeón de %s!%s%s", TN:Name(t.champion), t.name,
            st[2] and (" 2.º " .. TN:Name(st[2].id)) or "", st[3] and (" · 3.º " .. TN:Name(st[3].id)) or "")
        if DB().announce then if ch then W:SendLines({ msg }, ch) else W:Print(msg) end end
        PlaySound("LEVELUPSOUND")
    end
    if TN.Share and DB().share then TN:Share() end
    if TN.OnChanged then W.call(TN.OnChanged) end
end

-- compartir el torneo con la banda (WGS4 TB, en trozos)
local sendTask
function TN:Share(force)
    local t = DB().current
    if not t or not W:InGroup() then return end
    if sendTask then W:Cancel(sendTask) end
    sendTask = W:After(force and 0 or 1.5, function()
        sendTask = nil
        local data = TN.Encode(DB().current or { ended = true })
        local id = tostring(time() % 100000)
        local size, parts = 200, {}
        for i = 1, #data, size do parts[#parts + 1] = data:sub(i, i + size - 1) end
        for i, part in ipairs(parts) do
            W:After((i - 1) * 0.08, function() W:SendComm("TB", id .. ":" .. i .. ":" .. #parts .. ":" .. part) end)
        end
    end)
end
local incoming = {}
W:OnComm("TB", function(payload, sender)
    if sender == UnitName("player") then return end
    local id, i, n, part = payload:match("^(%d+):(%d+):(%d+):(.*)$")
    if not id then return end
    local key = sender .. id
    local r = incoming[key] or { parts = {}, got = 0, n = tonumber(n) }
    incoming[key] = r
    i = tonumber(i)
    if not r.parts[i] then r.parts[i] = part; r.got = r.got + 1 end
    if r.got >= r.n then
        incoming[key] = nil
        local t = TN.Decode(table.concat(r.parts))
        if type(t) == "table" then
            if t.ended then DB().remote = nil
            else
                local old = DB().remote
                local me = UnitName("player")
                local function mine(tt, id)
                    local p = tt.parts and tt.parts[id]
                    return p and (p.name == me or tContains(p.members or {}, me))
                end
                if W.Fire and old and old.created == t.created then
                    for id, m in pairs(t.matches or {}) do
                        local o = old.matches and old.matches[id]
                        if m.done and not (o and o.done) and m.w and m.w ~= 0 and m.l ~= 0 and mine(t, m.w) then W:Fire("TOURNEY_MATCH_WON", t, m) end
                    end
                    if t.champion and not old.champion and mine(t, t.champion) then W:Fire("TOURNEY_CHAMPION", t, t.champion) end
                end
                t.remote = true; t.sender = sender; DB().remote = t
            end
            if TN.OnChanged then W.call(TN.OnChanged) end
        end
    end
end)

-- duelos: "X ha derrotado a Y en un duelo" / "Y ha huido de X en un duelo"
local function DuelPattern(fmt)
    if not fmt then return end
    local order = {}
    local pat = fmt:gsub("([%(%)%.%+%-%*%?%[%]%^])", "%%%1")
    pat = pat:gsub("%%(%d)%$s", function(n) order[#order + 1] = tonumber(n); return "(.+)" end)
    pat = pat:gsub("%%s", function() order[#order + 1] = #order + 1; return "(.+)" end)
    return "^" .. pat .. "$", order
end
local DUELS = {}
for _, g in ipairs({ "DUEL_WINNER_KNOCKOUT", "DUEL_WINNER_RETREAT" }) do
    local p, o = DuelPattern(_G[g])
    if p then DUELS[#DUELS + 1] = { p, o } end
end
W:On("CHAT_MSG_SYSTEM", function(_, msg)
    local t = DB().current
    if not t or t.champion or not DB().autoDuel then return end
    for _, d in ipairs(DUELS) do
        local c = { msg:match(d[1]) }
        if #c >= 2 then
            local v = {}
            for k, idx in ipairs(d[2]) do v[idx] = c[k] end
            local winner, loser = v[1], v[2]          -- %1$s gana a %2$s
            local m, side = TN:MatchOf(winner)
            if m then
                local other = side == "a" and m.b or m.a
                local op = t.parts[other]
                if op and (op.name == loser or tContains(op.members or {}, loser)) then
                    TN:AddGame(m.id, side, 1)
                    W:Print(format("Duelo del torneo: %s gana a %s (%d-%d).", winner, loser, m.sa, m.sb))
                end
            end
            return
        end
    end
end)

-- inscripción y consultas por susurro
W:On("CHAT_MSG_WHISPER", function(_, msg, sender)
    local d = DB()
    local cmd = (msg or ""):lower():match("^%s*!(%S+)")
    if not cmd then return end
    if cmd == "torneo" or cmd == "inscribir" then
        if not d.reg then return end
        for _, p in ipairs(d.setup.list) do if p.name == sender then SendChatMessage("[Torneo] Ya estás inscrito.", "WHISPER", nil, sender) return end end
        local u = W.UnitByName and W.UnitByName(sender)
        local cls = u and select(2, UnitClass(u))
        table.insert(d.setup.list, { name = sender, class = cls, members = {} })
        SendChatMessage(format("[Torneo] Inscrito en \"%s\". Sois %d. Escribe !baja para salir.", d.setup.name, #d.setup.list), "WHISPER", nil, sender)
        if TN.OnChanged then W.call(TN.OnChanged) end
    elseif cmd == "baja" then
        for i, p in ipairs(d.setup.list) do
            if p.name == sender then table.remove(d.setup.list, i); SendChatMessage("[Torneo] Te has dado de baja.", "WHISPER", nil, sender)
                if TN.OnChanged then W.call(TN.OnChanged) end; return end
        end
    elseif cmd == "partido" then
        if not d.current then return end
        local m, side = TN:MatchOf(sender)
        local t = d.current
        if m then
            SendChatMessage(format("[Torneo] %s: contra %s (%d-%d, al mejor de %d).", RoundName(t, m), TN:Name(side == "a" and m.b or m.a), m.sa, m.sb, m.bo or 1), "WHISPER", nil, sender)
        else
            SendChatMessage("[Torneo] Ahora no tienes partido pendiente. " .. TN:Status(), "WHISPER", nil, sender)
        end
    end
end)
