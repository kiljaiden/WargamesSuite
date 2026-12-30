if WargamesSuiteLite.reposo then return end --[[
    Wargames Suite 4 - sección Wargames: el marcador de equipo contra equipo
    Recupera el marcador de la 3.0 y lo amplía:
      * dos equipos con nombre y color; serie al mejor de 1, 3, 5, 7 o libre (gana quien llega a la mitad + 1);
      * tiempo de la serie que sobrevive a /reload; historial de puntos y de series terminadas;
      * plantilla por grupos de banda (10: grupo 1 contra 2; 25: grupos 1-2 contra 3-4);
      * marco flotante con +/- y anuncio; los puntos del líder o un asistente se sincronizan con todos
        los que tengan Wargames Suite (WGS4: WG).
]]
local W = WGS
local UI = W.UI
local C = UI.C

local M = {}
W.Marcador = M
local frame

local section = W:RegisterSection({
    key = "wargames", name = "Marcador y torneos", slash = "wargames", order = 30, icon = "Interface\\Icons\\INV_BannerPVP_02",
    desc = "Marcador de equipo contra equipo y modo torneo: eliminatorias, doble eliminación, liga, suizo, grupos, rey de la colina, escalera y FFA.",
})

local function D() return W.db.wargames end
local function Elapsed() local d = D(); return (d.elapsed or 0) + (d.startedAt and (time() - d.startedAt) or 0) end
local function Need() local b = D().bestOf or 0; return b > 0 and math.floor(b / 2) + 1 or nil end
local function TeamName(t) local d = D(); return (t == 1 and d.teamA or d.teamB).name end
local function TeamHex(t) local c = (t == 1 and D().teamA or D().teamB).color; return UI.Hex(c) end
local function SeriesLabel() local b = D().bestOf or 0; return b > 0 and ("al mejor de " .. b) or "serie libre" end
local function Winner()
    local d, n = D(), Need()
    if not n then return nil end
    if d.scoreA >= n then return 1 elseif d.scoreB >= n then return 2 end
end

-- plantilla por grupos de banda
local function TeamOfGroup(g, size) if size <= 10 then return g == 2 and 2 or 1 end; return (g == 3 or g == 4) and 2 or 1 end
local function Team(t)
    local list = {}
    local n = GetNumRaidMembers()
    for _, m in ipairs(W:Roster()) do
        if (n > 0 and TeamOfGroup(m.group, n) == t) or (n == 0 and t == 1) then list[#list + 1] = m end
    end
    table.sort(list, function(a, b) return a.name < b.name end)
    return list
end

-------------------------------------------------------------------------------
-- Sincronización: solo cuenta lo que mande el líder o un asistente
-------------------------------------------------------------------------------
local function Encode()
    local d = D()
    return table.concat({ d.scoreA, d.scoreB, d.bestOf or 0, d.startedAt and (time() - d.startedAt) or -1, d.elapsed or 0,
        (d.teamA.name:gsub("[;~]", "")), (d.teamB.name:gsub("[;~]", "")) }, ";")
end
local function Broadcast()
    if W.db.wargames.sync ~= false and W:InGroup() and W:IsLeaderOrAssist() then W:SendComm("WG", Encode()) end
end
local function RankOf(name)
    if GetNumRaidMembers() == 0 then return 2 end
    for i = 1, GetNumRaidMembers() do local n, r = GetRaidRosterInfo(i); if n == name then return r end end
    return 0
end
W:OnComm("WG", function(payload, sender)
    if sender == UnitName("player") or W.db.wargames.sync == false or RankOf(sender) < 1 then return end
    local a, b, bo, run, el, na, nb = strsplit(";", payload)
    local d = D()
    local before = Winner()
    d.scoreA, d.scoreB, d.bestOf = tonumber(a) or 0, tonumber(b) or 0, tonumber(bo) or 0
    run = tonumber(run) or -1
    d.elapsed = tonumber(el) or 0
    d.startedAt = run >= 0 and (time() - run) or nil
    if na and na ~= "" then d.teamA.name = na end
    if nb and nb ~= "" then d.teamB.name = nb end
    local after = Winner()
    if after and not before and W.Fire then
        local me, mine = UnitName("player"), nil
        for tt = 1, 2 do for _, mm in ipairs(Team(tt)) do if mm.name == me then mine = tt end end end
        W:Fire("WG_SERIES", after, mine)
    end
    M:Refresh()
end)

-------------------------------------------------------------------------------
-- Acciones
-------------------------------------------------------------------------------
local function Archive(winner)
    local d = D()
    table.insert(d.series, 1, { a = d.scoreA, b = d.scoreB, nameA = d.teamA.name, nameB = d.teamB.name, winner = winner,
        bestOf = d.bestOf, dur = Elapsed(), at = time() })
    while #d.series > 20 do table.remove(d.series) end
end

function M:AddPoint(team, delta)
    local d = D()
    local key = team == 1 and "scoreA" or "scoreB"
    local before = d[key]
    d[key] = math.max(0, before + (delta or 1))
    if d[key] == before then return end
    if (delta or 1) > 0 then
        if not d.startedAt and (d.elapsed or 0) == 0 then d.startedAt = time() end
        table.insert(d.history, { a = d.scoreA, b = d.scoreB, at = time(), team = team })
        while #d.history > 40 do table.remove(d.history, 1) end
        local win = Winner()
        if win then
            d.elapsed = Elapsed(); d.startedAt = nil
            Archive(win)
            local me, mine = UnitName("player"), nil
            for tt = 1, 2 do for _, mm in ipairs(Team(tt)) do if mm.name == me then mine = tt end end end
            if W.Fire then W:Fire("WG_SERIES", win, mine) end
            PlaySound("ReadyCheck")
            W:Print(format("¡%s%s|r gana la serie %d-%d!", TeamHex(win), TeamName(win), d.scoreA, d.scoreB))
        else
            W:Print(format("Punto para %s%s|r: %d-%d", TeamHex(team), TeamName(team), d.scoreA, d.scoreB))
        end
    end
    Broadcast()
    M:Refresh()
end
function M:Reset()
    local d = D()
    d.scoreA, d.scoreB, d.startedAt, d.elapsed = 0, 0, nil, 0
    wipe(d.history)
    Broadcast()
    M:Refresh()
    W:Print("Marcador a cero.")
end
function M:ToggleTimer()
    local d = D()
    if d.startedAt then d.elapsed = Elapsed(); d.startedAt = nil else d.startedAt = time() - (d.elapsed or 0); d.elapsed = 0 end
    Broadcast()
    M:Refresh()
end
function M:Announce()
    local d = D()
    local ch = W:Channel(d.channel or "auto")
    if not ch then W:Print("No estás en grupo.") return end
    local win = Winner()
    local msg = format("[Wargames] %s %d - %d %s (%s · %s)%s", TeamName(1), d.scoreA, d.scoreB, TeamName(2), SeriesLabel(),
        W.FormatTime(Elapsed()), win and (" · ¡Gana " .. TeamName(win) .. "!") or "")
    W:SendLines({ msg }, ch)
end
function M:AnnounceTeams()
    local ch = W:Channel(D().channel or "auto")
    if not ch then W:Print("No estás en grupo.") return end
    local lines = {}
    for t = 1, 2 do
        local names = {}
        for _, m in ipairs(Team(t)) do names[#names + 1] = m.name end
        lines[#lines + 1] = "[Wargames] " .. TeamName(t) .. ": " .. (#names > 0 and table.concat(names, ", ") or "nadie")
    end
    W:SendLines(lines, ch)
end

StaticPopupDialogs["WGS_WG_RESET"] = {
    text = "¿Poner el marcador de Wargames a cero?", button1 = YES, button2 = NO,
    OnAccept = function() M:Reset() end, timeout = 0, whileDead = 1, hideOnEscape = 1,
}

function M:Command(rest)
    local a, b = rest:match("^(%S+)%s*(.-)$")
    if a == "a" then M:AddPoint(1, 1) elseif a == "b" then M:AddPoint(2, 1)
    elseif a == "a-" then M:AddPoint(1, -1) elseif a == "b-" then M:AddPoint(2, -1)
    elseif a == "reset" then StaticPopup_Show("WGS_WG_RESET")
    elseif a == "anunciar" then M:Announce()
    elseif a == "equipos" then M:AnnounceTeams()
    elseif a == "iniciar" or a == "parar" then M:ToggleTimer()
    elseif a == "mostrar" then D().show = not D().show; M:Apply()
    elseif a == "serie" then D().bestOf = tonumber(b) or 0; Broadcast(); M:Refresh()
    else W:Show("wargames") end
end

-------------------------------------------------------------------------------
-- Marco flotante
-------------------------------------------------------------------------------
local function TeamBlock(parent, t)
    local b = CreateFrame("Frame", nil, parent); b:SetSize(118, 82)
    b.bar = UI.Tex(b, "ARTWORK", { 1, 1, 1 }); b.bar:SetHeight(3); b.bar:SetPoint("TOPLEFT"); b.bar:SetPoint("TOPRIGHT")
    b.name = UI.Text(b, 11, C.text); b.name:SetPoint("TOP", 0, -8); b.name:SetWidth(112); b.name:SetJustifyH("CENTER")
    b.score = UI.Text(b, 32, { 1, 1, 1 }, nil, "OUTLINE"); b.score:SetPoint("TOP", b.name, "BOTTOM", 0, -4)
    local plus = UI.Button(b, "+", 26, 20, "red", function() M:AddPoint(t, 1) end); plus:SetPoint("BOTTOMRIGHT", -4, 2)
    local minus = UI.Button(b, "-", 26, 20, nil, function() M:AddPoint(t, -1) end); minus:SetPoint("BOTTOMLEFT", 4, 2)
    b.roster = UI.Text(b, 10, C.dim, "body"); b.roster:SetPoint("TOP", b, "BOTTOM", 0, -4); b.roster:SetWidth(116)
    b.roster:SetJustifyH("CENTER"); b.roster:SetJustifyV("TOP")
    return b
end

local function Create()
    frame = CreateFrame("Frame", "WGSMarcador", UIParent)
    frame:SetSize(320, 150); frame:SetFrameStrata("MEDIUM"); frame:SetClampedToScreen(true)
    frame:SetMovable(true); frame:EnableMouse(true); frame:RegisterForDrag("LeftButton")
    frame:SetScript("OnDragStart", frame.StartMoving)
    frame:SetScript("OnDragStop", function(self)
        self:StopMovingOrSizing()
        local p, _, rp, x, y = self:GetPoint(1); D().point = { p, rp, math.floor(x), math.floor(y) }
    end)
    UI.Frame(frame)
    local orb = frame:CreateTexture(nil, "ARTWORK"); orb:SetTexture(UI.T.orb); orb:SetSize(22, 22); orb:SetPoint("TOPLEFT", 8, -7)
    frame.title = UI.Text(frame, 12, { 1, 1, 1 }); frame.title:SetPoint("LEFT", orb, "RIGHT", 6, 0); frame.title:SetText("WARGAMES")
    frame.series = UI.Text(frame, 10, C.rune, "body"); frame.series:SetPoint("LEFT", frame.title, "RIGHT", 8, -1)
    frame.timer = CreateFrame("Button", nil, frame); frame.timer:SetSize(44, 18); frame.timer:SetPoint("TOPRIGHT", -8, -9)
    frame.timer.t = UI.Text(frame.timer, 12, C.text); frame.timer.t:SetPoint("RIGHT")
    frame.timer:SetScript("OnClick", function() M:ToggleTimer() end)
    UI.Tooltip(frame.timer, "Tiempo de la serie", "Clic: parar o seguir.")
    frame.a = TeamBlock(frame, 1); frame.a:SetPoint("TOPLEFT", 8, -34)
    frame.b = TeamBlock(frame, 2); frame.b:SetPoint("TOPRIGHT", -8, -34)
    frame.vs = UI.Text(frame, 14, C.dim); frame.vs:SetPoint("TOP", 0, -66); frame.vs:SetText("VS")
    frame.win = UI.Text(frame, 12, C.warn); frame.win:SetPoint("BOTTOM", 0, 8)
    -- (6.2.2) «Anunciar» en la cabecera: entre los botones de los equipos quedaba tapado
    local ann = UI.Button(frame, "Anunciar", 70, 20, nil, function() M:Announce() end); ann:SetPoint("RIGHT", frame.timer, "LEFT", -6, 0)
    frame:SetScript("OnUpdate", function(self, el)
        self.acc = (self.acc or 0) + el
        if self.acc < 0.5 then return end
        self.acc = 0
        self.timer.t:SetText(W.FormatTime(Elapsed()))
        if D().startedAt then self.timer.t:SetTextColor(C.good[1], C.good[2], C.good[3]) else self.timer.t:SetTextColor(C.dim[1], C.dim[2], C.dim[3]) end
    end)
end

-- (6.2.2) el equipo rojo en rojo y el azul en azul (había partidas guardadas con los colores cambiados)
local function FixColors(d)
    for _, tm in ipairs({ d.teamA, d.teamB }) do
        local n, c = (tm.name or ""):lower(), tm.color
        if c and n:find("rojo") and c[3] > c[1] then tm.color = { 0.92, 0.22, 0.18 }
        elseif c and n:find("azul") and c[1] > c[3] then tm.color = { 0.42, 0.84, 1 } end
    end
end

function M:Refresh()
    if frame and frame:IsShown() then
        local d = D()
        FixColors(d)
        frame.series:SetText(SeriesLabel())
        for t, blk in ipairs({ frame.a, frame.b }) do
            local team = t == 1 and d.teamA or d.teamB
            blk.bar:SetVertexColor(team.color[1], team.color[2], team.color[3])
            blk.name:SetText(team.name); blk.name:SetTextColor(team.color[1], team.color[2], team.color[3])
            blk.score:SetText(t == 1 and d.scoreA or d.scoreB)
            local names = {}
            for i, m in ipairs(Team(t)) do if i <= 6 then names[#names + 1] = W.ColorName(m.name, m.class) end end
            blk.roster:SetText(table.concat(names, "\n"))
        end
        local rows = math.min(6, math.max(#Team(1), #Team(2)))
        frame:SetHeight(140 + rows * 12 + (Winner() and 12 or 0))
        local win = Winner()
        frame.win:SetText(win and ("¡Gana " .. TeamHex(win) .. TeamName(win) .. "|r!") or "")
    end
    local F = W:Frame()
    if F and F:IsShown() and section.page and section.page:IsShown() and section.page.marcador:IsShown() then section.refresh(section.page) end
end
function M:Apply()
    local d = D()
    if d.show then
        if not frame then Create() end
        frame:ClearAllPoints()
        if d.point then frame:SetPoint(d.point[1], UIParent, d.point[2], d.point[3], d.point[4]) else frame:SetPoint("BOTTOMLEFT", 30, 220) end
        frame:SetScale(d.scale or 1)
        frame:Show()
    elseif frame then frame:Hide() end
    M:Refresh()
end
W:OnLogin(function() M:Apply() end)
W:On("RAID_ROSTER_UPDATE", function() if frame and frame:IsShown() then M:Refresh() end end)
W:On("PARTY_MEMBERS_CHANGED", function() if frame and frame:IsShown() then M:Refresh() end end)

-------------------------------------------------------------------------------
-- Página
-------------------------------------------------------------------------------
local COLORS = {
    { value = "rojo", text = "Rojo orbe", c = { 0.92, 0.22, 0.18 } }, { value = "azul", text = "Azul rúnico", c = { 0.42, 0.84, 1 } },
    { value = "acero", text = "Acero", c = { 0.70, 0.75, 0.82 } }, { value = "oro", text = "Oro", c = { 1, 0.78, 0.30 } },
    { value = "verde", text = "Verde", c = { 0.40, 0.90, 0.45 } }, { value = "morado", text = "Morado", c = { 0.70, 0.45, 1 } },
    { value = "naranja", text = "Naranja", c = { 1, 0.55, 0.15 } },
}
local function ColorKey(c) for _, it in ipairs(COLORS) do if math.abs(it.c[1] - c[1]) < 0.01 and math.abs(it.c[3] - c[3]) < 0.01 then return it.value end end end
local function SetColor(team, key) for _, it in ipairs(COLORS) do if it.value == key then team.color = { it.c[1], it.c[2], it.c[3] } end end end

section.build = function(p)
    section.page = p
    local page = W:PageHead(p, section)
    -- dos pestañas: el marcador de siempre y el modo torneo
    local body = CreateFrame("Frame", nil, page); body:SetPoint("TOPLEFT", 0, -32); body:SetPoint("BOTTOMRIGHT")
    local tour = CreateFrame("Frame", nil, page); tour:SetPoint("TOPLEFT", 16, -40); tour:SetPoint("BOTTOMRIGHT", -16, 10); tour:Hide()
    p.marcador, p.torneo = body, tour
    local function show(k)
        W.db.wargames.tab = k
        if k == "torneo" then
            body:Hide(); tour:Show()
            if not tour.built then tour.built = true; W.Torneo.UI.Build(tour) else W.Torneo.UI.Refresh() end
        else tour:Hide(); body:Show(); section.refresh(p) end
    end
    p.tabs = UI.Tabs(page, { { "marcador", "Marcador" }, { "torneo", "Torneo" } }, show)
    p.tabs:SetPoint("TOPLEFT", 16, -2); p.tabs:SetPoint("TOPRIGHT", -16, -2)
    p.showTab = show
    local d = D()
    -- marcador grande
    local big = CreateFrame("Frame", nil, body); big:SetPoint("TOPLEFT", 16, -6); big:SetPoint("TOPRIGHT", -16, -6); big:SetHeight(132)
    UI.Panel(big)
    p.teams = {}
    for t = 1, 2 do
        local team = t == 1 and d.teamA or d.teamB
        local blk = CreateFrame("Frame", nil, big); blk:SetSize(300, 120)
        if t == 1 then blk:SetPoint("TOPLEFT", 10, -6) else blk:SetPoint("TOPRIGHT", -10, -6) end
        blk.bar = UI.Tex(blk, "ARTWORK", team.color); blk.bar:SetHeight(3); blk.bar:SetPoint("TOPLEFT"); blk.bar:SetPoint("TOPRIGHT")
        local name = UI.Edit(blk, 180, 22); name:SetPoint("TOP", 0, -10); name:SetJustifyH("CENTER")
        name:SetScript("OnTextChanged", function(self, user) if user then team.name = self:GetText() ~= "" and self:GetText() or team.name; M:Refresh() end end)
        name:SetScript("OnEditFocusLost", function() Broadcast() end)
        blk.nameEdit = name
        blk.score = UI.Text(blk, 44, { 1, 1, 1 }, nil, "OUTLINE"); blk.score:SetPoint("TOP", name, "BOTTOM", 0, -6)
        local plus = UI.Button(blk, "+1", 50, 26, "red", function() M:AddPoint(t, 1) end); plus:SetPoint("LEFT", blk.score, "RIGHT", 24, 0)
        local minus = UI.Button(blk, "-1", 50, 26, nil, function() M:AddPoint(t, -1) end); minus:SetPoint("RIGHT", blk.score, "LEFT", -24, 0)
        local col = UI.Dropdown(blk, 110, COLORS, function() return ColorKey(team.color) end, function(v) SetColor(team, v); M:Refresh() end)
        col:SetPoint("BOTTOM", 0, 4)
        p.teams[t] = blk
    end
    p.vs = UI.Text(big, 20, C.dim); p.vs:SetPoint("TOP", 0, -24); p.vs:SetText("VS")
    p.series = UI.Text(big, 12, C.rune, "body"); p.series:SetPoint("TOP", p.vs, "BOTTOM", 0, -6)
    p.time = UI.Text(big, 16, C.text); p.time:SetPoint("TOP", p.series, "BOTTOM", 0, -6)
    p.win = UI.Text(big, 13, C.warn); p.win:SetPoint("BOTTOM", 0, 12)
    -- controles
    local row = -150
    local bo = UI.Dropdown(body, 150, { { value = 0, text = "Serie libre" }, { value = 1, text = "Al mejor de 1" }, { value = 3, text = "Al mejor de 3" },
        { value = 5, text = "Al mejor de 5" }, { value = 7, text = "Al mejor de 7" } }, function() return D().bestOf end,
        function(v) D().bestOf = v; Broadcast(); M:Refresh() end)
    bo:SetPoint("TOPLEFT", 16, row)
    local t1 = UI.Button(body, "Iniciar / parar tiempo", 160, 22, nil, function() M:ToggleTimer() end); t1:SetPoint("LEFT", bo, "RIGHT", 6, 0)
    local an = UI.Button(body, "Anunciar resultado", 150, 22, "red", function() M:Announce() end); an:SetPoint("LEFT", t1, "RIGHT", 6, 0)
    local ae = UI.Button(body, "Anunciar equipos", 130, 22, nil, function() M:AnnounceTeams() end); ae:SetPoint("LEFT", an, "RIGHT", 6, 0)
    local rs = UI.Button(body, "A cero", 80, 22, "danger", function() StaticPopup_Show("WGS_WG_RESET") end); rs:SetPoint("LEFT", ae, "RIGHT", 6, 0)
    local c1 = UI.Check(body, "Marcador flotante en pantalla", function() return D().show end, function(v) D().show = v; M:Apply() end)
    c1:SetPoint("TOPLEFT", 16, row - 34)
    local c2 = UI.Check(body, "Sincronizar con la banda", function() return D().sync ~= false end, function(v) D().sync = v end,
        "Los puntos que apunte el líder o un asistente llegan a todos los que tengan Wargames Suite.")
    c2:SetPoint("LEFT", c1, "RIGHT", 24, 0)
    local chl = UI.Text(body, 11, C.dim, "body"); chl:SetPoint("LEFT", c2, "RIGHT", 24, 0); chl:SetText("Anunciar por")
    local ch = UI.Dropdown(body, 140, { { value = "auto", text = "Automático" }, { value = "RAID_WARNING", text = "Aviso de banda" },
        { value = "RAID", text = "Banda" }, { value = "PARTY", text = "Grupo" }, { value = "SAY", text = "Decir" }, { value = "none", text = "No anunciar" } },
        function() return D().channel or "auto" end, function(v) D().channel = v end)
    ch:SetPoint("LEFT", chl, "RIGHT", 6, 0)
    -- plantilla y series
    local hp = UI.Header(body, "Plantilla por grupos"); hp:SetPoint("TOPLEFT", 16, row - 70); hp.line:SetPoint("RIGHT", body, "CENTER", -10, 0)
    p.rosterA = UI.Text(body, 11, C.text, "body"); p.rosterA:SetPoint("TOPLEFT", 18, row - 92); p.rosterA:SetWidth(170); p.rosterA:SetJustifyV("TOP")
    p.rosterB = UI.Text(body, 11, C.text, "body"); p.rosterB:SetPoint("TOPLEFT", 196, row - 92); p.rosterB:SetWidth(170); p.rosterB:SetJustifyV("TOP")
    local hs = UI.Header(body, "Series terminadas"); hs:SetPoint("TOPLEFT", body, "TOP", 10, row - 70)
    p.hist = UI.Text(body, 11, C.text, "body"); p.hist:SetPoint("TOPLEFT", hs, "BOTTOMLEFT", 2, -10); p.hist:SetWidth(350); p.hist:SetJustifyV("TOP")
    p.help = UI.Text(body, 10, C.dim, "body"); p.help:SetPoint("BOTTOMLEFT", 16, 10); p.help:SetPoint("RIGHT", -16, 0)
    p.help:SetText("En 10 juega el grupo 1 contra el 2; en 25, los grupos 1-2 contra 3-4. Comandos: /wgs wg a · b · a- · b- · reset · anunciar · equipos · serie 3")
    local tab = W.db.wargames.tab or "marcador"
    p.tabs:Select(tab); show(tab)
end

section.refresh = function(p)
    local d = D()
    for t, blk in ipairs(p.teams) do
        local team = t == 1 and d.teamA or d.teamB
        blk.bar:SetVertexColor(team.color[1], team.color[2], team.color[3])
        if not blk.nameEdit:HasFocus() then blk.nameEdit:SetText(team.name) end
        blk.nameEdit:SetTextColor(team.color[1], team.color[2], team.color[3])
        blk.score:SetText(t == 1 and d.scoreA or d.scoreB)
    end
    p.series:SetText(SeriesLabel())
    p.time:SetText(W.FormatTime(Elapsed()) .. (d.startedAt and "" or "  |cff8a93a2(parado)|r"))
    local win = Winner()
    p.win:SetText(win and ("¡Gana " .. TeamHex(win) .. TeamName(win) .. "|r!") or "")
    for t, fs in ipairs({ p.rosterA, p.rosterB }) do
        local lines = { TeamHex(t) .. TeamName(t) .. "|r" }
        for i, m in ipairs(Team(t)) do if i <= 13 then lines[#lines + 1] = W.ColorName(m.name, m.class) end end
        if #lines == 1 then lines[2] = "|cff8a93a2(nadie)|r" end
        fs:SetText(table.concat(lines, "\n"))
    end
    local hl = {}
    for i, s in ipairs(d.series) do
        if i > 10 then break end
        local wn = s.winner == 1 and s.nameA or s.nameB
        hl[#hl + 1] = format("|cff8a93a2%s|r  %s %d-%d %s  ·  gana |cffffffff%s|r  ·  %s", date("%d/%m %H:%M", s.at), s.nameA, s.a, s.b, s.nameB, wn, W.FormatTime(s.dur))
    end
    p.hist:SetText(#hl > 0 and table.concat(hl, "\n") or "|cff8a93a2Aún no hay series terminadas.|r")
end
section.tick = function(p)
    if p.torneo and p.torneo:IsShown() then W.Torneo.UI.Refresh() else section.refresh(p) end
end
section.status = function()
    if W.Torneo and W.Torneo:View() then return W.Torneo:Status() end
    local d = D()
    return format("%s %d - %d %s", TeamName(1):sub(1, 8), d.scoreA, d.scoreB, TeamName(2):sub(1, 8))
end

-- Sitios de las ventanas flotantes: JaidenUI+ los lee y los reparte para que nada se pise.
-- Cada uno: { id, nombre, ctx = "siempre"|"banda"|"jcj"|"mundo", w, h, marco(), esc(), leer(), poner(pos) }; pos = { punto, relativo, x, y } o nil (de serie)
do
	local E = _G.WargamesEstilo or {}; _G.WargamesEstilo = E; E.sitios = E.sitios or {}
	E.sitios.WargamesSuite = function()
		if not (W.db and W.db.wargames) then return {} end
		return { { id = "marcador", nombre = "Marcador", ctx = "jcj", w = 320, h = 150, marco = function() return frame end, esc = function() return D().scale or 1 end,
			leer = function() return D().point end, poner = function(p) D().point = p; if frame then M:Apply() end end } }
	end
end
