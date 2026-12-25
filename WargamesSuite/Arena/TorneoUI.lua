--[[
    Wargames Suite 4 - interfaz del modo torneo (Wargames > Torneo)
      * Crear: nombre, formato, tipo de participantes, "al mejor de", opciones de cada formato y la lista de
        participantes (de la banda, por grupos, equipos aleatorios, a mano o inscritos por susurro).
      * Cuadro: las llaves dibujadas con líneas (eliminación directa, doble, eliminatoria tras grupos);
        se mueve arrastrando y con la rueda (Mayús + rueda: en horizontal). Clic en un partido para apuntarlo.
      * Clasificación: tabla por formato (grupos, Buchholz en suizo, racha en rey de la colina, puntos en FFA).
      * Partidos: lo que se puede jugar ya, con botones para apuntar; desafíos de la escalera; rondas de FFA.
]]
local W = WGS
local UI = W.UI
local C = UI.C
local TN = W.Torneo

local function D() return W.db.torneo end
local function S() return D().setup end

local UIT = {}
TN.UI = UIT

-------------------------------------------------------------------------------
-- Participantes del formulario
-------------------------------------------------------------------------------
local function Clean(s) return (tostring(s or ""):gsub("[|~;:]", ""):gsub("^%s+", ""):gsub("%s+$", "")) end
local function AddPart(name, class, members)
    name = Clean(name)
    if name == "" then return end
    for _, p in ipairs(S().list) do if p.name == name then return end end
    table.insert(S().list, { name = name, class = class, members = members or {} })
end
local function AddFromRaid()
    local s = S()
    local roster = W:Roster()
    if #roster <= 1 and not W:InGroup() then W:Print("No estás en grupo.") return end
    if s.ptype == "player" then
        for _, m in ipairs(roster) do AddPart(m.name, m.class) end
    elseif s.ptype == "groups" then
        local g = {}
        for _, m in ipairs(roster) do g[m.group] = g[m.group] or {}; table.insert(g[m.group], m.name) end
        for i = 1, 8 do if g[i] then AddPart("Grupo " .. i, nil, g[i]) end end
    elseif s.ptype == "random" then
        local names = {}
        for _, m in ipairs(roster) do names[#names + 1] = m.name end
        TN.Shuffle(names)
        local size = s.teamSize or 2
        local n = 0
        for i = 1, #names, size do
            n = n + 1
            local mem = {}
            for j = i, math.min(#names, i + size - 1) do mem[#mem + 1] = names[j] end
            AddPart("Equipo " .. n, nil, mem)
        end
    else
        for _, m in ipairs(roster) do AddPart(m.name, m.class) end
    end
end

-------------------------------------------------------------------------------
-- Vista: crear torneo
-------------------------------------------------------------------------------
local PTYPES = {
    { value = "player", text = "Jugadores (1 contra 1)" }, { value = "manual", text = "Equipos a mano" },
    { value = "groups", text = "Grupos de la banda" }, { value = "random", text = "Equipos aleatorios" },
}
local BO = { { value = 1, text = "Al mejor de 1" }, { value = 3, text = "Al mejor de 3" }, { value = 5, text = "Al mejor de 5" }, { value = 7, text = "Al mejor de 7" } }

local function BuildSetup(f)
    local v = CreateFrame("Frame", nil, f); v:SetAllPoints(); v:Hide()
    local s = S()
    -- columna izquierda
    local l = CreateFrame("Frame", nil, v); l:SetPoint("TOPLEFT"); l:SetPoint("BOTTOMLEFT"); l:SetWidth(350)
    local y = -2
    local function label(text) local t = UI.Text(l, 11, C.dim, "body"); t:SetPoint("TOPLEFT", 0, y); t:SetText(text); y = y - 15; return t end
    label("Nombre del torneo")
    local name = UI.Edit(l, 340, 22); name:SetPoint("TOPLEFT", 0, y); y = y - 30
    name:SetScript("OnTextChanged", function(self, user) if user then S().name = Clean(self:GetText()) end end)
    label("Formato")
    local fmt = UI.Dropdown(l, 340, TN.FORMATS, function() return S().format end, function(val) S().format = val; v.refresh() end)
    fmt:SetPoint("TOPLEFT", 0, y); y = y - 26
    v.desc = UI.Text(l, 11, C.rune, "body"); v.desc:SetPoint("TOPLEFT", 0, y); v.desc:SetWidth(340); v.desc:SetJustifyV("TOP"); v.desc:SetHeight(42); y = y - 46
    label("Participantes")
    local pt = UI.Dropdown(l, 200, PTYPES, function() return S().ptype end, function(val) S().ptype = val; v.refresh() end)
    pt:SetPoint("TOPLEFT", 0, y)
    v.size = UI.Dropdown(l, 134, { { value = 2, text = "de 2" }, { value = 3, text = "de 3" }, { value = 5, text = "de 5" } },
        function() return S().teamSize end, function(val) S().teamSize = val end)
    v.size:SetPoint("LEFT", pt, "RIGHT", 6, 0); y = y - 30
    label("Partidos                                        Final")
    local bo = UI.Dropdown(l, 167, BO, function() return S().opts.bestOf end, function(val) S().opts.bestOf = val end); bo:SetPoint("TOPLEFT", 0, y)
    local fbo = UI.Dropdown(l, 167, BO, function() return S().opts.finalBestOf end, function(val) S().opts.finalBestOf = val end)
    fbo:SetPoint("LEFT", bo, "RIGHT", 6, 0); y = y - 32
    -- opciones de cada formato
    local hdr = UI.Header(l, "Opciones del formato", 12); hdr:SetPoint("TOPLEFT", 0, y); y = y - 22
    local oy = y
    local o = S().opts
    local opt = {}
    opt.third = UI.Check(l, "Partido por el tercer puesto", function() return o.third end, function(val) o.third = val end)
    opt.reset = UI.Check(l, "Reinicio en la gran final", function() return o.reset end, function(val) o.reset = val end,
        "Si gana la final quien viene del cuadro de perdedores, se juega otra (los dos tienen una derrota).")
    opt.double = UI.Check(l, "Ida y vuelta", function() return o.double end, function(val) o.double = val end)
    opt.swiss = UI.Slider(l, "Rondas (0 = automático)", 0, 9, 1, function() return o.swissRounds end, function(val) o.swissRounds = val end); opt.swiss:SetWidth(330)
    opt.groups = UI.Dropdown(l, 160, { { value = 2, text = "2 grupos" }, { value = 4, text = "4 grupos" }, { value = 8, text = "8 grupos" } },
        function() return o.groups end, function(val) o.groups = val end)
    opt.advance = UI.Dropdown(l, 170, { { value = 1, text = "Pasa 1 por grupo" }, { value = 2, text = "Pasan 2 por grupo" } },
        function() return o.advance end, function(val) o.advance = val end)
    opt.streak = UI.Dropdown(l, 160, { { value = 2, text = "Racha de 2" }, { value = 3, text = "Racha de 3" }, { value = 5, text = "Racha de 5" },
        { value = 7, text = "Racha de 7" }, { value = 10, text = "Racha de 10" } }, function() return o.streak end, function(val) o.streak = val end)
    opt.koth = UI.Dropdown(l, 170, { { value = "cola", text = "El que pierde vuelve a la cola" }, { value = "eliminar", text = "El que pierde queda fuera" } },
        function() return o.kothMode end, function(val) o.kothMode = val end)
    opt.ladder = UI.Dropdown(l, 220, { { value = 1, text = "Retar 1 puesto por encima" }, { value = 2, text = "Retar hasta 2 puestos" },
        { value = 3, text = "Retar hasta 3 puestos" }, { value = 5, text = "Retar hasta 5 puestos" } }, function() return o.ladderUp end, function(val) o.ladderUp = val end)
    opt.ffa = UI.Slider(l, "Rondas", 1, 10, 1, function() return o.ffaRounds end, function(val) o.ffaRounds = val end); opt.ffa:SetWidth(330)
    opt.ffaInfo = UI.Text(l, 10, C.dim, "body"); opt.ffaInfo:SetText("Puntos por puesto: 10, 8, 6, 5, 4, 3, 2, 1")
    local SHOW = { single = { "third" }, double = { "reset" }, league = { "double" }, swiss = { "swiss" }, groups = { "groups", "advance", "third", "double" },
        koth = { "streak", "koth" }, ladder = { "ladder" }, ffa = { "ffa", "ffaInfo" } }
    local create = UI.Button(l, "Crear torneo", 160, 30, "red", function()
        local ss = S()
        if ss.ptype == "random" or ss.ptype == "groups" then
            if #ss.list == 0 then AddFromRaid() end
        end
        local list = {}
        for _, p in ipairs(ss.list) do list[#list + 1] = p end
        local t, err = TN:Create(ss.name ~= "" and ss.name or "Torneo", ss.format, (function()
            local oo = {}; for k, val in pairs(ss.opts) do oo[k] = val end; oo.ptype = ss.ptype; return oo end)(), list)
        if not t then W:Print(err) return end
        W:Print("Torneo creado: " .. t.name .. " (" .. TN.FMT[t.format].text .. ", " .. #list .. " participantes).")
        UIT.Refresh()
    end)
    create:SetPoint("BOTTOMLEFT", 0, 0)
    -- columna derecha: lista de participantes
    local r = CreateFrame("Frame", nil, v); r:SetPoint("TOPLEFT", l, "TOPRIGHT", 16, 0); r:SetPoint("BOTTOMRIGHT")
    UI.Panel(r)
    v.count = UI.Text(r, 13, { 1, 1, 1 }); v.count:SetPoint("TOPLEFT", 10, -8)
    local hint = UI.Text(r, 10, C.dim, "body"); hint:SetPoint("TOPRIGHT", -10, -10); hint:SetText("el orden es el de cabeza de serie")
    v.rows = {}
    v.offset = 0
    local ROWS = 11
    for i = 1, ROWS do
        local row = CreateFrame("Frame", nil, r); row:SetHeight(20); row:SetPoint("TOPLEFT", 8, -30 - (i - 1) * 21); row:SetPoint("RIGHT", -8, 0)
        row.bg = UI.Tex(row, "BACKGROUND", { 1, 1, 1 }, i % 2 == 0 and 0.03 or 0); row.bg:SetAllPoints()
        row.n = UI.Text(row, 12, C.text, "body"); row.n:SetPoint("LEFT", 4, 0); row.n:SetPoint("RIGHT", -70, 0)
        row.up = UI.Button(row, "^", 20, 18, nil); row.up:SetPoint("RIGHT", -46, 0)
        row.dn = UI.Button(row, "v", 20, 18, nil); row.dn:SetPoint("RIGHT", -24, 0)
        row.x = UI.Button(row, "x", 20, 18, "danger"); row.x:SetPoint("RIGHT", -2, 0)
        v.rows[i] = row
    end
    r:EnableMouseWheel(true)
    r:SetScript("OnMouseWheel", function(_, d) v.offset = math.max(0, math.min(math.max(0, #S().list - ROWS), v.offset - d * 2)); v.refresh() end)
    local add = UI.Edit(r, 200, 22); add:SetPoint("BOTTOMLEFT", 8, 62); add:SetPoint("RIGHT", -96, 0)
    local function doAdd()
        local txt = add:GetText()
        local nm, mem = txt:match("^([^:]+):(.+)$")
        if nm then
            local members = {}
            for x in mem:gmatch("[^,]+") do members[#members + 1] = Clean(x) end
            AddPart(nm, nil, members)
        else
            local u = W.UnitByName(Clean(txt))
            AddPart(txt, u and select(2, UnitClass(u)))
        end
        add:SetText(""); v.refresh()
    end
    add:SetScript("OnEnterPressed", function(self) doAdd(); self:ClearFocus() end)
    UI.Tooltip(add, "Añadir a mano", "Un jugador: su nombre.\nUn equipo: Nombre: miembro1, miembro2, miembro3")
    local addB = UI.Button(r, "Añadir", 80, 22, nil, doAdd); addB:SetPoint("LEFT", add, "RIGHT", 6, 0)
    local b1 = UI.Button(r, "Añadir la banda", 130, 22, "red", function() AddFromRaid(); v.refresh() end); b1:SetPoint("BOTTOMLEFT", 8, 34)
    local b2 = UI.Button(r, "Mezclar", 80, 22, nil, function() TN.Shuffle(S().list); v.refresh() end); b2:SetPoint("LEFT", b1, "RIGHT", 6, 0)
    local b3 = UI.Button(r, "Vaciar", 70, 22, "danger", function() wipe(S().list); v.offset = 0; v.refresh() end); b3:SetPoint("LEFT", b2, "RIGHT", 6, 0)
    local reg = UI.Check(r, "Inscripción por susurro (!torneo, !baja)", function() return D().reg end, function(val) D().reg = val
        if val then W:Print("Inscripción abierta: susurradme \"!torneo\" para apuntarse y \"!baja\" para salir.") end end,
        "Quien te susurre !torneo queda inscrito (y recibe respuesta). Con el torneo en marcha, !partido le dice contra quién le toca.")
    reg:SetPoint("BOTTOMLEFT", 8, 8)
    local ann = UI.Button(r, "Anunciar inscripción", 140, 20, nil, function()
        local ch = W:Channel("auto")
        if not ch then W:Print("No estás en grupo.") return end
        W:SendLines({ format("[Torneo] Abierta la inscripción a \"%s\" (%s). Susúrrame !torneo para apuntarte.", S().name, TN.FMT[S().format].text) }, ch)
    end)
    ann:SetPoint("BOTTOMRIGHT", -8, 8)

    v.refresh = function()
        local ss = S()
        if not name:HasFocus() then name:SetText(ss.name or "") end
        fmt:Update(); pt:Update(); bo:Update(); fbo:Update()
        v.desc:SetText(TN.FMT[ss.format] and TN.FMT[ss.format].desc or "")
        if ss.ptype == "random" then v.size:Show(); v.size:Update() else v.size:Hide() end
        -- opciones visibles
        for _, w in pairs(opt) do w:Hide() end
        local yy = oy
        for _, k in ipairs(SHOW[ss.format] or {}) do
            local w = opt[k]
            w:ClearAllPoints(); w:SetPoint("TOPLEFT", 0, yy); w:Show()
            if w.Update then w:Update() end
            yy = yy - ((k == "swiss" or k == "ffa") and 40 or 26)
        end
        v.count:SetText(format("Participantes: %d", #ss.list))
        for i, row in ipairs(v.rows) do
            local idx = v.offset + i
            local p = ss.list[idx]
            if p then
                local nm = p.class and W.ColorName(p.name, p.class) or ("|cffffffff" .. p.name .. "|r")
                if #(p.members or {}) > 0 then nm = nm .. " |cff8a93a2(" .. table.concat(p.members, ", ") .. ")|r" end
                row.n:SetText("|cff6bd6ff" .. idx .. ".|r " .. nm)
                row.up:SetScript("OnClick", function() if idx > 1 then ss.list[idx], ss.list[idx - 1] = ss.list[idx - 1], ss.list[idx]; v.refresh() end end)
                row.dn:SetScript("OnClick", function() if idx < #ss.list then ss.list[idx], ss.list[idx + 1] = ss.list[idx + 1], ss.list[idx]; v.refresh() end end)
                row.x:SetScript("OnClick", function() table.remove(ss.list, idx); v.refresh() end)
                row:Show()
            else row:Hide() end
        end
    end
    return v
end

-------------------------------------------------------------------------------
-- Partido: ventanita para apuntar el resultado
-------------------------------------------------------------------------------
local pop
local function MatchPopup(m)
    if not TN:IsOwner() or not m or not m.a or not m.b or m.a == 0 or m.b == 0 then return end
    if not pop then
        pop = CreateFrame("Frame", "WGSMatchPopup", UIParent); pop:SetSize(330, 150); pop:SetFrameStrata("DIALOG"); pop:SetToplevel(true)
        UI.Frame(pop); pop:EnableMouse(true); pop:SetMovable(true); pop:RegisterForDrag("LeftButton")
        pop:SetScript("OnDragStart", pop.StartMoving); pop:SetScript("OnDragStop", pop.StopMovingOrSizing)
        pop.title = UI.Text(pop, 12, C.rune); pop.title:SetPoint("TOP", 0, -10)
        local x = UI.Button(pop, "X", 20, 20, "red", function() pop:Hide() end); x:SetPoint("TOPRIGHT", -6, -6)
        pop.side = {}
        for i, sd in ipairs({ "a", "b" }) do
            local col = CreateFrame("Frame", nil, pop); col:SetSize(150, 100); col:SetPoint("TOPLEFT", 10 + (i - 1) * 160, -30)
            col.n = UI.Text(col, 12, C.text); col.n:SetPoint("TOP"); col.n:SetWidth(148); col.n:SetJustifyH("CENTER")
            col.s = UI.Text(col, 26, { 1, 1, 1 }, nil, "OUTLINE"); col.s:SetPoint("TOP", col.n, "BOTTOM", 0, -4)
            col.minus = UI.Button(col, "-", 24, 22, nil, function() TN:AddGame(pop.m.id, sd, -1); pop.paint() end); col.minus:SetPoint("RIGHT", col.s, "LEFT", -10, 0)
            col.plus = UI.Button(col, "+", 24, 22, "red", function() TN:AddGame(pop.m.id, sd, 1); pop.paint() end); col.plus:SetPoint("LEFT", col.s, "RIGHT", 10, 0)
            col.win = UI.Button(col, "Gana", 100, 22, nil, function() TN:SetWinner(pop.m.id, sd); pop.paint() end); col.win:SetPoint("BOTTOM", 0, 0)
            pop.side[sd] = col
        end
        pop.paint = function()
            local t = TN:Get()
            local mm = t and t.matches[pop.m.id]
            if not mm then pop:Hide() return end
            pop.m = mm
            pop.title:SetText(TN.RoundName(t, mm) .. ((mm.bo or 1) > 1 and ("  ·  al mejor de " .. mm.bo) or ""))
            for _, sd in ipairs({ "a", "b" }) do
                local col = pop.side[sd]
                col.n:SetText(TN:ColorName(mm[sd])); col.s:SetText(sd == "a" and mm.sa or mm.sb)
                local can = not mm.done
                if can then col.plus:Enable(); col.minus:Enable(); col.win:Enable() else col.plus:Disable(); col.minus:Disable(); col.win:Disable() end
                col.win:SetLabel(mm.done and (mm.w == mm[sd] and "Ganador" or "") or "Gana")
            end
        end
        tinsert(UISpecialFrames, "WGSMatchPopup")
    end
    pop.m = m
    pop.paint()
    pop:ClearAllPoints(); pop:SetPoint("CENTER", UIParent, "CENTER", 0, 60)
    pop:Show()
end

-------------------------------------------------------------------------------
-- Vista: cuadro
-------------------------------------------------------------------------------
local BW, BH, COLW, VGAP = 150, 38, 176, 10
local function BuildBracket(parent)
    local sf = CreateFrame("ScrollFrame", nil, parent); sf:SetAllPoints()
    local child = CreateFrame("Frame", nil, sf); child:SetSize(10, 10); sf:SetScrollChild(child)
    sf.child, sf.boxes, sf.lines, sf.labels = child, {}, {}, {}
    sf:EnableMouseWheel(true)
    sf:SetScript("OnMouseWheel", function(self, d)
        if IsShiftKeyDown() then
            local m = math.max(0, child:GetWidth() - self:GetWidth())
            self:SetHorizontalScroll(math.max(0, math.min(m, self:GetHorizontalScroll() - d * 60)))
        else
            local m = math.max(0, child:GetHeight() - self:GetHeight())
            self:SetVerticalScroll(math.max(0, math.min(m, self:GetVerticalScroll() - d * 40)))
        end
    end)
    sf:EnableMouse(true)
    sf:SetScript("OnMouseDown", function(self)
        local x, y = GetCursorPosition()
        self.drag = { x, y, self:GetHorizontalScroll(), self:GetVerticalScroll() }
        self:SetScript("OnUpdate", function(s2)
            local cx, cy = GetCursorPosition()
            local sc = s2:GetEffectiveScale()
            local mx, my = math.max(0, child:GetWidth() - s2:GetWidth()), math.max(0, child:GetHeight() - s2:GetHeight())
            s2:SetHorizontalScroll(math.max(0, math.min(mx, s2.drag[3] - (cx - s2.drag[1]) / sc)))
            s2:SetVerticalScroll(math.max(0, math.min(my, s2.drag[4] + (cy - s2.drag[2]) / sc)))
        end)
    end)
    sf:SetScript("OnMouseUp", function(self) self:SetScript("OnUpdate", nil) end)
    return sf
end
local function Box(sf, i)
    local b = sf.boxes[i]
    if b then return b end
    b = CreateFrame("Button", nil, sf.child); b:SetSize(BW, BH)
    UI.Panel(b, { 0.08, 0.09, 0.11 }, { 0.30, 0.34, 0.40 })
    b.mid = UI.Tex(b, "ARTWORK", { 0.22, 0.25, 0.30 }); b.mid:SetHeight(1); b.mid:SetPoint("LEFT", 1, 0); b.mid:SetPoint("RIGHT", -1, 0)
    b.wa = UI.Tex(b, "BACKGROUND", C.rune, 0.12); b.wa:SetPoint("TOPLEFT", 1, -1); b.wa:SetPoint("BOTTOMRIGHT", b, "RIGHT", -1, 0)
    b.wb = UI.Tex(b, "BACKGROUND", C.rune, 0.12); b.wb:SetPoint("TOPLEFT", b, "LEFT", 1, 0); b.wb:SetPoint("BOTTOMRIGHT", -1, 1)
    b.na = UI.Text(b, 11, C.text, "body"); b.na:SetPoint("TOPLEFT", 5, -3); b.na:SetPoint("RIGHT", -22, 0)
    b.nb = UI.Text(b, 11, C.text, "body"); b.nb:SetPoint("BOTTOMLEFT", 5, 4); b.nb:SetPoint("RIGHT", -22, 0)
    b.sa = UI.Text(b, 11, { 1, 1, 1 }); b.sa:SetPoint("TOPRIGHT", -5, -3)
    b.sb = UI.Text(b, 11, { 1, 1, 1 }); b.sb:SetPoint("BOTTOMRIGHT", -5, 4)
    local hl = UI.Tex(b, "HIGHLIGHT", C.rune, 0.08); hl:SetAllPoints()
    b:SetScript("OnClick", function(self) MatchPopup(self.m) end)
    b:SetScript("OnEnter", function(self)
        local t = TN:View()
        if not t or not self.m then return end
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        GameTooltip:AddLine(TN.RoundName(t, self.m), C.rune[1], C.rune[2], C.rune[3])
        GameTooltip:AddLine(TN:Name(self.m.a) .. "  contra  " .. TN:Name(self.m.b), 1, 1, 1)
        if (self.m.bo or 1) > 1 then GameTooltip:AddLine("Al mejor de " .. self.m.bo, 0.8, 0.8, 0.8) end
        if TN:IsOwner() and not self.m.done and self.m.a and self.m.b then GameTooltip:AddLine("Clic: apuntar el resultado", 0.6, 0.8, 1) end
        GameTooltip:Show()
    end)
    b:SetScript("OnLeave", function() GameTooltip:Hide() end)
    sf.boxes[i] = b
    return b
end
local function Line(sf, i)
    local l = sf.lines[i]
    if not l then l = UI.Tex(sf.child, "BORDER", { 0.40, 0.45, 0.52 }); sf.lines[i] = l end
    return l
end
local function Label(sf, i)
    local l = sf.labels[i]
    if not l then l = UI.Text(sf.child, 11, C.rune); sf.labels[i] = l end
    return l
end

local function Layout(sf, t)
    local pos = {}            -- id -> x, y
    local feeders = {}
    for id, m in pairs(t.matches) do
        if m.to then feeders[m.to[1]] = feeders[m.to[1]] or {}; table.insert(feeders[m.to[1]], id) end
    end
    local function sorted(sec)
        local list = {}
        for _, m in pairs(t.matches) do if m.sec == sec then list[#list + 1] = m end end
        table.sort(list, function(a, b) if a.round ~= b.round then return a.round < b.round end return a.idx < b.idx end)
        return list
    end
    local function place(sec, x0, y0)
        local maxY, maxR = y0, 0
        for _, m in ipairs(sorted(sec)) do
            local x = x0 + (m.round - 1) * COLW
            local fs, sum, n = feeders[m.id] or {}, 0, 0
            for _, fid in ipairs(fs) do if pos[fid] and t.matches[fid].sec == sec then sum = sum + pos[fid][2]; n = n + 1 end end
            local y = n > 0 and (sum / n) or (y0 + (m.idx - 1) * (BH + VGAP))
            pos[m.id] = { x, y }
            if y + BH > maxY then maxY = y + BH end
            if m.round > maxR then maxR = m.round end
        end
        return maxY, maxR
    end
    local lbl = {}
    local main = (t.format == "groups") and "P" or "W"
    local wy, wr = place(main, 0, 22)
    lbl[#lbl + 1] = { t.format == "double" and "Cuadro de ganadores" or (main == "P" and "Eliminatoria final" or "Cuadro"), 0, 2 }
    local right = wr * COLW
    local bottom = wy
    if t.format == "double" then
        local ly, lr = place("L", 0, wy + 44)
        lbl[#lbl + 1] = { "Cuadro de perdedores", 0, wy + 24 }
        right = math.max(right, lr * COLW)
        bottom = ly
        for _, m in ipairs(sorted("GF")) do
            local wf, lf = pos[t.wFinal], pos[t.lFinal]
            local y = (wf and lf) and ((wf[2] + lf[2]) / 2) or wy / 2
            pos[m.id] = { right + (m.round - 1) * COLW, y }
        end
        right = right + #sorted("GF") * COLW
    end
    for _, m in ipairs(sorted("TP")) do
        local f = pos[t.final]
        if f then pos[m.id] = { f[1], f[2] + BH + 34 }; lbl[#lbl + 1] = { "Tercer puesto", f[1], f[2] + BH + 18 }; bottom = math.max(bottom, f[2] + BH * 2 + 40) end
    end
    return pos, right, bottom, lbl
end

local function PaintBracket(sf)
    local t = TN:View()
    for _, b in ipairs(sf.boxes) do b:Hide() end
    for _, l in ipairs(sf.lines) do l:Hide() end
    for _, l in ipairs(sf.labels) do l:Hide() end
    if not t then return end
    local pos, right, bottom, lbl = Layout(sf, t)
    local i, li = 0, 0
    for id, p in pairs(pos) do
        local m = t.matches[id]
        i = i + 1
        local b = Box(sf, i)
        b.m = m
        b:ClearAllPoints(); b:SetPoint("TOPLEFT", sf.child, "TOPLEFT", p[1], -p[2])
        local bye = (m.a == 0 or m.b == 0)
        b.na:SetText(TN:ColorName(m.a)); b.nb:SetText(TN:ColorName(m.b))
        b.sa:SetText((m.a and m.b and not bye and (m.sa > 0 or m.sb > 0 or m.done)) and m.sa or "")
        b.sb:SetText((m.a and m.b and not bye and (m.sa > 0 or m.sb > 0 or m.done)) and m.sb or "")
        if m.done and m.w == m.a and m.a ~= 0 then b.wa:Show() else b.wa:Hide() end
        if m.done and m.w == m.b and m.b ~= 0 then b.wb:Show() else b.wb:Hide() end
        b:SetAlpha(bye and 0.35 or 1)
        local playable = not m.done and m.a and m.b and not bye
        if m.id == t.final and m.done then b:SetBackdropBorderColor(1, 0.82, 0.2, 1)
        elseif playable then b:SetBackdropBorderColor(C.red[1], C.red[2], C.red[3], 1)
        else b:SetBackdropBorderColor(0.30, 0.34, 0.40, 1) end
        b:Show()
        -- línea hasta el siguiente partido
        if m.to and pos[m.to[1]] then
            local q = pos[m.to[1]]
            local x1, y1 = p[1] + BW, p[2] + BH / 2
            local x2, y2 = q[1], q[2] + BH / 2
            local mx = x1 + (x2 - x1) / 2
            li = li + 1; local l1 = Line(sf, li); l1:ClearAllPoints(); l1:SetPoint("TOPLEFT", sf.child, "TOPLEFT", x1, -y1); l1:SetSize(math.max(1, mx - x1), 1); l1:Show()
            li = li + 1; local l2 = Line(sf, li); l2:ClearAllPoints(); l2:SetPoint("TOPLEFT", sf.child, "TOPLEFT", mx, -math.min(y1, y2)); l2:SetSize(1, math.max(1, math.abs(y2 - y1))); l2:Show()
            li = li + 1; local l3 = Line(sf, li); l3:ClearAllPoints(); l3:SetPoint("TOPLEFT", sf.child, "TOPLEFT", mx, -y2); l3:SetSize(math.max(1, x2 - mx), 1); l3:Show()
            local col = m.done and m.w ~= 0 and C.rune or { 0.40, 0.45, 0.52 }
            for _, l in ipairs({ l1, l2, l3 }) do l:SetVertexColor(col[1], col[2], col[3], m.done and 0.8 or 0.6) end
        end
    end
    for k, e in ipairs(lbl) do
        local l = Label(sf, k); l:ClearAllPoints(); l:SetPoint("TOPLEFT", sf.child, "TOPLEFT", e[2], -e[3]); l:SetText(e[1]); l:Show()
    end
    sf.child:SetSize(math.max(right + 20, sf:GetWidth()), math.max(bottom + 20, sf:GetHeight()))
end

-------------------------------------------------------------------------------
-- Vista: clasificación
-------------------------------------------------------------------------------
local TCOLS = { { "pos", 4, 26 }, { "name", 34, 230 }, { "pj", 280, 40 }, { "w", 330, 40 }, { "l", 380, 40 }, { "games", 430, 70 }, { "pts", 510, 60 }, { "extra", 580, 110 } }
local function BuildTable(parent)
    local v = CreateFrame("Frame", nil, parent); v:SetAllPoints()
    v.group = nil
    v.sel = UI.Dropdown(v, 160, function()
        local t = TN:View()
        local items = { { value = "all", text = "General" } }
        for g = 1, (t and t.groups and #t.groups or 0) do items[#items + 1] = { value = "G" .. g, text = "Grupo " .. g } end
        return items
    end, function() return v.group or "all" end, function(val) v.group = val ~= "all" and val or nil; UIT.Refresh() end)
    v.sel:SetPoint("TOPRIGHT", 0, 0)
    local function line(y, size, col)
        local r = {}
        for _, c in ipairs(TCOLS) do
            local fs = UI.Text(v, size, col, "body"); fs:SetPoint("TOPLEFT", c[2], y); fs:SetWidth(c[3])
            if c[1] ~= "name" then fs:SetJustifyH(c[1] == "pos" and "LEFT" or "CENTER") end
            r[c[1]] = fs
        end
        return r
    end
    v.head = line(-6, 11, C.dim)
    v.rows = {}
    for i = 1, 16 do
        local bg = UI.Tex(v, "BACKGROUND", { 1, 1, 1 }, i % 2 == 0 and 0.035 or 0); bg:SetPoint("TOPLEFT", 0, -25 - (i - 1) * 18); bg:SetPoint("RIGHT", v, "RIGHT", 0, 0); bg:SetHeight(18)
        v.rows[i] = line(-28 - (i - 1) * 18, 12, C.text)
    end
    v.offset = 0
    v:EnableMouseWheel(true)
    v:SetScript("OnMouseWheel", function(self, d) self.offset = math.max(0, self.offset - d * 3); UIT.Refresh() end)
    return v
end
local function PaintTable(v)
    local t = TN:View()
    if not t then return end
    if t.groups then v.sel:Show(); v.sel:Update() else v.sel:Hide() end
    local rows = TN:Standings(v.group)
    local extra = (t.format == "swiss" and "Buchholz") or (t.format == "koth" and "Mejor racha") or ""
    local H = { pos = "#", name = "Participante", pj = "PJ", w = "G", l = "P", games = "Juegos", pts = t.format == "ffa" and "Puntos" or "Pts", extra = extra }
    for k, fs in pairs(v.head) do fs:SetText(H[k]) end
    v.offset = math.min(v.offset, math.max(0, #rows - #v.rows))
    for i, line in ipairs(v.rows) do
        local r = rows[v.offset + i]
        if r then
            local pos = v.offset + i
            local medal = pos == 1 and "|cffffd24d" or (pos == 2 and "|cffc0c8d0" or (pos == 3 and "|cffd08a4a" or "|cff8a93a2"))
            local name = TN:ColorName(r.id)
            if t.format == "koth" and r.id == t.king and not t.champion then name = name .. " |cffffd24d(rey)|r" end
            if t.format == "koth" and t.parts[r.id].out then name = name .. " |cff8a93a2(fuera)|r" end
            if t.champion == r.id then name = name .. " |cffffd24d(campeón)|r" end
            line.pos:SetText(medal .. pos .. ".|r"); line.name:SetText(name)
            line.pj:SetText(r.pj); line.w:SetText(r.w); line.l:SetText(r.l); line.games:SetText(r.gf .. "-" .. r.ga); line.pts:SetText(r.pts)
            line.extra:SetText((t.format == "swiss" and r.buch) or (t.format == "koth" and r.streak) or "")
            for _, fs in pairs(line) do fs:Show() end
        else for _, fs in pairs(line) do fs:Hide() end end
    end
end

-------------------------------------------------------------------------------
-- Vista: partidos (también desafíos de la escalera y rondas de FFA)
-------------------------------------------------------------------------------
local function BuildMatches(parent)
    local v = CreateFrame("Frame", nil, parent); v:SetAllPoints()
    v.rows = {}
    for i = 1, 11 do
        local r = CreateFrame("Frame", nil, v); r:SetHeight(26); r:SetPoint("TOPLEFT", 0, -34 - (i - 1) * 28); r:SetPoint("RIGHT", 0, 0)
        UI.Panel(r, { 0.08, 0.09, 0.11 }, { 0.20, 0.23, 0.28 })
        r.rn = UI.Text(r, 10, C.rune, "body"); r.rn:SetPoint("LEFT", 6, 0); r.rn:SetWidth(150)
        r.t = UI.Text(r, 12, C.text, "body"); r.t:SetPoint("LEFT", 160, 0); r.t:SetWidth(320)
        r.ga = UI.Button(r, "+1", 34, 20, nil); r.ga:SetPoint("RIGHT", -190, 0)
        r.gb = UI.Button(r, "+1", 34, 20, nil); r.gb:SetPoint("RIGHT", -152, 0)
        r.wa = UI.Button(r, "Gana A", 70, 20, "red"); r.wa:SetPoint("RIGHT", -78, 0)
        r.wb = UI.Button(r, "Gana B", 70, 20, "red"); r.wb:SetPoint("RIGHT", -4, 0)
        v.rows[i] = r
    end
    -- escalera
    v.lad = CreateFrame("Frame", nil, v); v.lad:SetPoint("TOPLEFT"); v.lad:SetPoint("TOPRIGHT"); v.lad:SetHeight(28)
    local function ladItems()
        local t = TN:Get(); local items = {}
        if t and t.ladder then for i, id in ipairs(t.ladder) do items[#items + 1] = { value = id, text = i .. ". " .. TN:Name(id) } end end
        return items
    end
    local lc = UI.Text(v.lad, 11, C.dim, "body"); lc:SetPoint("LEFT", 0, 0); lc:SetText("Reta")
    v.ch = UI.Dropdown(v.lad, 180, ladItems, function() return v.chId end, function(val) v.chId = val end); v.ch:SetPoint("LEFT", lc, "RIGHT", 6, 0)
    local la = UI.Text(v.lad, 11, C.dim, "body"); la:SetPoint("LEFT", v.ch, "RIGHT", 6, 0); la:SetText("a")
    v.df = UI.Dropdown(v.lad, 180, ladItems, function() return v.dfId end, function(val) v.dfId = val end); v.df:SetPoint("LEFT", la, "RIGHT", 6, 0)
    local go = UI.Button(v.lad, "Crear desafío", 120, 22, "red", function()
        local ok, err = TN:Challenge(v.chId, v.dfId)
        if not ok then W:Print(err or "Elige retador y retado.") end
    end)
    go:SetPoint("LEFT", v.df, "RIGHT", 8, 0)
    -- FFA: orden de llegada de la ronda
    v.ffa = CreateFrame("Frame", nil, v); v.ffa:SetAllPoints()
    v.ffa.title = UI.Text(v.ffa, 12, { 1, 1, 1 }); v.ffa.title:SetPoint("TOPLEFT", 0, -2)
    v.ffa.rows = {}
    for i = 1, 16 do
        local col, row = math.floor((i - 1) / 8), (i - 1) % 8
        local r = CreateFrame("Frame", nil, v.ffa); r:SetSize(350, 26); r:SetPoint("TOPLEFT", col * 364, -26 - row * 30)
        UI.Panel(r, { 0.08, 0.09, 0.11 }, { 0.20, 0.23, 0.28 })
        r.t = UI.Text(r, 12, C.text, "body"); r.t:SetPoint("LEFT", 8, 0)
        r.up = UI.Button(r, "^", 22, 20, nil); r.up:SetPoint("RIGHT", -28, 0)
        r.dn = UI.Button(r, "v", 22, 20, nil); r.dn:SetPoint("RIGHT", -4, 0)
        v.ffa.rows[i] = r
    end
    v.ffa.save = UI.Button(v.ffa, "Guardar ronda", 150, 26, "red", function()
        TN:SaveFFARound(v.ffa.order); v.ffa.order = nil
    end)
    v.ffa.save:SetPoint("BOTTOMLEFT", 0, 0)
    return v
end
local function PaintMatches(v)
    local t = TN:View()
    if not t then return end
    local owner = TN:IsOwner()
    if t.format == "ffa" then
        v.lad:Hide(); for _, r in ipairs(v.rows) do r:Hide() end
        v.ffa:Show()
        if not v.ffa.order or #v.ffa.order == 0 then
            local st = TN:Standings()
            v.ffa.order = {}
            for _, r in ipairs(st) do v.ffa.order[#v.ffa.order + 1] = r.id end
        end
        local r = #(t.ffa or {}) + 1
        v.ffa.title:SetText(t.champion and ("Terminado · campeón: " .. TN:ColorName(t.champion))
            or format("Ronda %d de %d: ordena según quién quedó primero, segundo... y guárdala", r, t.ffaRounds))
        for i, row in ipairs(v.ffa.rows) do
            local id = v.ffa.order[i]
            if id then
                row.t:SetText(format("|cff6bd6ff%d.|r %s  |cff8a93a2+%d|r", i, TN:ColorName(id), TN.FFA_POINTS[i] or 0))
                row.up:SetScript("OnClick", function() if i > 1 then local o = v.ffa.order; o[i], o[i - 1] = o[i - 1], o[i]; UIT.Refresh() end end)
                row.dn:SetScript("OnClick", function() local o = v.ffa.order; if i < #o then o[i], o[i + 1] = o[i + 1], o[i]; UIT.Refresh() end end)
                if owner and not t.champion then row.up:Show(); row.dn:Show() else row.up:Hide(); row.dn:Hide() end
                row:Show()
            else row:Hide() end
        end
        if owner and not t.champion then v.ffa.save:Show() else v.ffa.save:Hide() end
        return
    end
    v.ffa:Hide()
    if t.format == "ladder" and owner then v.lad:Show(); v.ch:Update(); v.df:Update() else v.lad:Hide() end
    local list = {}
    for _, m in ipairs(TN:Playable()) do list[#list + 1] = m end
    -- y los últimos terminados
    local done = {}
    for i = #t.order, 1, -1 do local m = t.matches[t.order[i]]; if m.done and m.a ~= 0 and m.b ~= 0 and m.l ~= 0 then done[#done + 1] = m end end
    for i = 1, math.min(#done, #v.rows - #list) do list[#list + 1] = done[i] end
    for i, r in ipairs(v.rows) do
        local m = list[i]
        if m then
            r.rn:SetText(TN.RoundName(t, m))
            if m.done then
                r.t:SetText(format("%s %d - %d %s", TN:ColorName(m.a), m.sa, m.sb, TN:ColorName(m.b)))
                r:SetAlpha(0.55)
                r.ga:Hide(); r.gb:Hide(); r.wa:Hide(); r.wb:Hide()
            else
                r.t:SetText(format("%s  |cffffffff%d - %d|r  %s%s", TN:ColorName(m.a), m.sa, m.sb, TN:ColorName(m.b), (m.bo or 1) > 1 and ("  |cff8a93a2(al mejor de " .. m.bo .. ")|r") or ""))
                r:SetAlpha(1)
                if owner then
                    r.ga:SetScript("OnClick", function() TN:AddGame(m.id, "a", 1) end); r.gb:SetScript("OnClick", function() TN:AddGame(m.id, "b", 1) end)
                    r.wa:SetScript("OnClick", function() TN:SetWinner(m.id, "a") end); r.wb:SetScript("OnClick", function() TN:SetWinner(m.id, "b") end)
                    r.wa:SetLabel("Gana " .. TN:Name(m.a):sub(1, 6)); r.wb:SetLabel("Gana " .. TN:Name(m.b):sub(1, 6))
                    local multi = (m.bo or 1) > 1
                    if multi then r.ga:Show(); r.gb:Show() else r.ga:Hide(); r.gb:Hide() end
                    r.wa:Show(); r.wb:Show()
                else r.ga:Hide(); r.gb:Hide(); r.wa:Hide(); r.wb:Hide() end
            end
            r:Show()
        else r:Hide() end
    end
    if #list == 0 then
        v.rows[1].rn:SetText(""); v.rows[1].t:SetText(t.champion and ("Torneo terminado. Campeón: " .. TN:ColorName(t.champion)) or "No hay partidos por jugar.")
        v.rows[1].ga:Hide(); v.rows[1].gb:Hide(); v.rows[1].wa:Hide(); v.rows[1].wb:Hide(); v.rows[1]:SetAlpha(1); v.rows[1]:Show()
    end
end

-------------------------------------------------------------------------------
-- Vista: torneo en marcha
-------------------------------------------------------------------------------
StaticPopupDialogs["WGS_TOURNEY_END"] = {
    text = "¿Terminar el torneo? Se guarda en el historial y podrás crear otro.", button1 = YES, button2 = NO,
    OnAccept = function() TN:End(); UIT.Refresh() end, timeout = 0, whileDead = 1, hideOnEscape = 1,
}
local function BuildActive(f)
    local v = CreateFrame("Frame", nil, f); v:SetAllPoints(); v:Hide()
    v.title = UI.Text(v, 15, { 1, 1, 1 }); v.title:SetPoint("TOPLEFT", 0, -2)
    v.sub = UI.Text(v, 11, C.rune, "body"); v.sub:SetPoint("TOPLEFT", v.title, "BOTTOMLEFT", 0, -3)
    v.views = {}
    local VIEWS = { { "bracket", "Cuadro" }, { "table", "Clasificación" }, { "matches", "Partidos" } }
    v.tabs = UI.Tabs(v, VIEWS, function(k) v.view = k; UIT.Refresh() end)
    v.tabs:SetPoint("TOPRIGHT", 0, 0); v.tabs:SetWidth(300)
    -- ajustar la barra de pestañas a la derecha
    local x = 0
    for i = #v.tabs.tabs, 1, -1 do local tb = v.tabs.tabs[i]; tb:ClearAllPoints(); tb:SetPoint("BOTTOMRIGHT", v.tabs, "BOTTOMRIGHT", -x, 0); x = x + tb:GetWidth() + 2 end
    local area = CreateFrame("Frame", nil, v); area:SetPoint("TOPLEFT", 0, -40); area:SetPoint("BOTTOMRIGHT", 0, 34)
    UI.Panel(area, { 0.035, 0.04, 0.05, 0.85 })
    local inner = CreateFrame("Frame", nil, area); inner:SetPoint("TOPLEFT", 6, -6); inner:SetPoint("BOTTOMRIGHT", -6, 6)
    v.bracket = BuildBracket(inner)
    v.table = BuildTable(inner)
    v.matches = BuildMatches(inner)
    -- barra de acciones (organizador)
    v.actions = CreateFrame("Frame", nil, v); v.actions:SetPoint("BOTTOMLEFT"); v.actions:SetPoint("BOTTOMRIGHT"); v.actions:SetHeight(28)
    local a1 = UI.Button(v.actions, "Anunciar ronda", 120, 24, "red", function() TN:AnnounceRound() end); a1:SetPoint("LEFT", 0, 0)
    local a2 = UI.Button(v.actions, "Susurrar rivales", 120, 24, nil, function() TN:WhisperMatches() end); a2:SetPoint("LEFT", a1, "RIGHT", 4, 0)
    local a3 = UI.Button(v.actions, "Deshacer", 80, 24, nil, function() TN:Undo() end); a3:SetPoint("LEFT", a2, "RIGHT", 4, 0)
    local a4 = UI.Button(v.actions, "Compartir", 84, 24, nil, function() TN:Share(true); W:Print("Torneo enviado a la banda.") end); a4:SetPoint("LEFT", a3, "RIGHT", 4, 0)
    UI.Tooltip(a4, "Compartir", "Envía el torneo a quien tenga Wargames Suite en la banda (se hace solo con cada cambio si está activado).")
    local c1 = UI.Check(v.actions, "Duelos solos", function() return D().autoDuel end, function(val) D().autoDuel = val end,
        "En torneos de 1 contra 1, cada duelo entre los dos rivales de un partido pendiente se apunta solo.")
    c1:SetPoint("LEFT", a4, "RIGHT", 10, 0)
    local c2 = UI.Check(v.actions, "Anunciar resultados", function() return D().announce end, function(val) D().announce = val end)
    c2:SetPoint("LEFT", c1, "RIGHT", 8, 0)
    local a5 = UI.Button(v.actions, "Terminar", 80, 24, "danger", function() StaticPopup_Show("WGS_TOURNEY_END") end); a5:SetPoint("RIGHT", 0, 0)
    v.remoteNote = UI.Text(v, 11, C.dim, "body"); v.remoteNote:SetPoint("BOTTOMLEFT", 2, 8)
    v.leave = UI.Button(v, "Dejar de verlo", 120, 24, nil, function() D().remote = nil; UIT.Refresh() end); v.leave:SetPoint("BOTTOMRIGHT", 0, 0)
    v.refresh = function()
        local t = TN:View()
        if not t then return end
        local fmt = TN.FMT[t.format]
        v.title:SetText(t.name)
        local n = 0; for _ in pairs(t.parts) do n = n + 1 end
        v.sub:SetText(format("%s  ·  %d participantes  ·  %s", fmt.text, n, TN:Status()))
        if t.remote then
            v.actions:Hide(); v.leave:Show(); v.remoteNote:Show()
            v.remoteNote:SetText("Torneo de " .. (t.sender or "?") .. " · solo lectura, se actualiza en directo")
        else v.actions:Show(); v.leave:Hide(); v.remoteNote:Hide() end
        local hasBracket = fmt.bracket and (t.format ~= "groups" or t.phase == "playoffs")
        if not v.view or (v.view == "bracket" and not hasBracket) then v.view = hasBracket and "bracket" or (t.format == "ffa" and "matches" or "table") end
        v.tabs:Select(v.view)
        v.tabs.tabs[1]:SetAlpha(hasBracket and 1 or 0.35)
        v.bracket:Hide(); v.table:Hide(); v.matches:Hide()
        if v.view == "bracket" then v.bracket:Show(); PaintBracket(v.bracket)
        elseif v.view == "table" then v.table:Show(); PaintTable(v.table)
        else v.matches:Show(); PaintMatches(v.matches) end
    end
    return v
end

-------------------------------------------------------------------------------
-- Montaje en la pestaña
-------------------------------------------------------------------------------
local root
function UIT.Build(f)
    root = f
    f.setup = BuildSetup(f)
    f.active = BuildActive(f)
    TN.OnChanged = function() UIT.Refresh(); if W.RefreshSide then W:RefreshSide() end end
    UIT.Refresh()
end
function UIT.Refresh()
    if not root or not root:IsVisible() then return end
    if TN:View() then root.setup:Hide(); root.active:Show(); root.active.refresh()
    else root.active:Hide(); root.setup:Show(); root.setup.refresh() end
end
