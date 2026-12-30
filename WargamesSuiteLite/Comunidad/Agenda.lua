if WargamesSuiteLite.reposo then return end --[[
    Wargames Suite 7 - Agenda de la comunidad
    Torneos, bandas y eventos con fecha, que cualquiera puede convocar y a los que todos se apuntan por la Red.
    * El organizador vuelve a anunciar sus eventos y la lista de apuntados cuando alguien entra en la Red.
    * Si estás apuntado (o lo organizas), aviso 15 minutos antes y al empezar.
    Red: E;id;hora;tipo;plazas;título;texto · EL;id;nombres · EX;id · I;id;1|0
]]
local W = WGS
local UI, R = W.UI, W.Red
local C = UI.C
local AG = {}
W.Agenda = AG
local me = UnitName("player")

AG.TIPOS = {
    { value = "torneo", text = "Torneo", icon = "Interface\\Icons\\Achievement_Arena_2v2_7" },
    { value = "banda", text = "Banda", icon = "Interface\\Icons\\Achievement_Dungeon_Icecrown_IcecrownEntrance" },
    { value = "jcj", text = "JcJ", icon = "Interface\\Icons\\Achievement_BG_winWSG" },
    { value = "evento", text = "Evento de la comunidad", icon = "Interface\\Icons\\INV_Misc_Toy_07" },
    { value = "reunion", text = "Reunión", icon = "Interface\\Icons\\INV_Misc_GroupLooking" },
}
local TIPO = {}
for _, t in ipairs(AG.TIPOS) do TIPO[t.value] = t end

local function DB() return W.db.agenda end

-------------------------------------------------------------------------------
-- Datos
-------------------------------------------------------------------------------
local function Poda()
    for id, e in pairs(DB().eventos) do if e.t < time() - 6 * 3600 then DB().eventos[id] = nil end end
end
function AG.Lista()
    Poda()
    local out = {}
    for id, e in pairs(DB().eventos) do
        if not e.cancelado then local x = { id = id }; for k, v in pairs(e) do x[k] = v end; out[#out + 1] = x end
    end
    table.sort(out, function(a, b) return a.t < b.t end)
    return out
end
function AG.Inscritos(e) local n = 0; for _ in pairs(e.ins or {}) do n = n + 1 end return n end
function AG:Proximo()
    for _, e in ipairs(AG.Lista()) do if e.t > time() - 1800 then return e end end
end
function AG.Mio(e) return e.org == me or (e.ins and e.ins[me]) end

local function Mandar(id, e)
    R:Enviar("E", id, e.t, e.tipo, e.max or 0, W.Limpio(e.titulo, 40), W.Limpio(e.texto, 110))
    local n = {}
    for nombre in pairs(e.ins or {}) do n[#n + 1] = nombre end
    if #n > 0 then
        local s = table.concat(n, ","):sub(1, 200)
        R:Enviar("EL", id, s)
    end
end
function AG.Crear(titulo, tipo, t, max, texto)
    titulo = W.Limpio(strtrim(titulo or ""), 40)
    if titulo == "" then W:Print("El evento necesita un título.") return end
    if t < time() then W:Print("La fecha ya ha pasado.") return end
    local id = me .. "-" .. time()
    DB().eventos[id] = { org = me, t = t, tipo = tipo, max = max or 0, titulo = titulo, texto = W.Limpio(strtrim(texto or ""), 110), ins = { [me] = true } }
    Mandar(id, DB().eventos[id])
    W:Print(format("Evento convocado: %s, %s.", titulo, W.Fecha(t)))
    W:Fire("AGENDA")
    return id
end
function AG.Cancelar(id)
    local e = DB().eventos[id]
    if not e or e.org ~= me then return end
    e.cancelado = true
    R:Enviar("EX", id)
    W:Fire("AGENDA")
end
function AG.Apuntar(id, si)
    local e = DB().eventos[id]
    if not e then return end
    e.ins = e.ins or {}
    if si and (e.max or 0) > 0 and AG.Inscritos(e) >= e.max and not e.ins[me] then W:Print("No quedan plazas.") return end
    e.ins[me] = si and true or nil
    R:Enviar("I", id, si and 1 or 0)
    W:Fire("AGENDA")
end

R:On("E", function(c, quien)
    local id = c[1]
    local org = (id or ""):match("^(.+)%-%d+$")
    if org ~= quien then return end
    local t = tonumber(c[2])
    if not t or t < time() - 6 * 3600 then return end
    local e = DB().eventos[id] or { ins = {} }
    if e.cancelado then return end
    e.org, e.t, e.tipo, e.max, e.titulo, e.texto = quien, t, TIPO[c[3]] and c[3] or "evento", tonumber(c[4]) or 0, c[5] or "?", c[6] or ""
    e.ins[quien] = true
    local nuevo = not DB().eventos[id]
    DB().eventos[id] = e
    if nuevo then W:Print(format("|cffffd152Agenda|r: %s convoca «%s» para el %s. Apúntate en el Cuartel (/wgs agenda).", quien, e.titulo, W.Fecha(t))) end
    W:Fire("AGENDA")
end)
R:On("EL", function(c, quien)
    local e = DB().eventos[c[1] or ""]
    if not e or e.org ~= quien then return end
    for n in (c[2] or ""):gmatch("[^,]+") do e.ins[n] = true end
    W:Fire("AGENDA")
end)
R:On("EX", function(c, quien)
    local e = DB().eventos[c[1] or ""]
    if e and e.org == quien then
        e.cancelado = true
        if AG.Mio(e) then W:Print(format("|cffffd152Agenda|r: %s ha cancelado «%s».", quien, e.titulo)) end
        W:Fire("AGENDA")
    end
end)
R:On("I", function(c, quien)
    local e = DB().eventos[c[1] or ""]
    if not e then return end
    e.ins = e.ins or {}
    e.ins[quien] = c[2] == "1" or nil
    if e.org == me and c[2] == "1" then W:Print(format("|cffffd152Agenda|r: %s se apunta a «%s» (%d).", quien, e.titulo, AG.Inscritos(e))) end
    W:Fire("AGENDA")
end)
local ultimo = 0
R:On("Q", function()
    if time() - ultimo < 120 then return end
    ultimo = time()
    local i = 0
    for id, e in pairs(DB().eventos) do
        if e.org == me and not e.cancelado and e.t > time() then
            i = i + 1
            if i > 3 then break end
            W:After(5 + i * 3 + math.random() * 4, function() Mandar(id, e) end)
        end
    end
end)

-- avisos
W:OnLogin(function()
    W:Every(30, function()
        if not DB().avisar then return end
        for _, e in pairs(DB().eventos) do
            if not e.cancelado and AG.Mio(e) then
                local falta = e.t - time()
                if falta <= 900 and falta > 0 and not e.aviso15 then
                    e.aviso15 = true
                    RaidNotice_AddMessage(RaidWarningFrame, format("%s empieza en %d min", e.titulo, math.ceil(falta / 60)), { r = 1, g = 0.82, b = 0.3 })
                    PlaySound("ReadyCheck")
                elseif falta <= 0 and falta > -600 and not e.aviso0 then
                    e.aviso0 = true
                    RaidNotice_AddMessage(RaidWarningFrame, "¡Empieza " .. e.titulo .. "!", { r = 0.42, g = 0.84, b = 1 })
                    PlaySound("RaidWarning")
                end
            end
        end
    end)
end)

-------------------------------------------------------------------------------
-- Página
-------------------------------------------------------------------------------
local S = W:RegisterSection({
    key = "agenda", name = "Agenda", slash = "agenda", order = 30, icon = "Interface\\Icons\\INV_Misc_PocketWatch_01",
    desc = "Torneos, bandas y eventos de la comunidad con fecha. Convoca uno o apúntate; te avisa antes de empezar.",
})
S.status = function() local e = AG:Proximo(); return e and ("Próximo: " .. e.titulo .. ", " .. W.Fecha(e.t, true)) or "" end
S.badge = function() local n = 0; for _, e in ipairs(AG.Lista()) do if e.t > time() and e.t - time() < 86400 then n = n + 1 end end return n > 0 and n or nil end

local p
local form = { tipo = "torneo", dia = 0, hora = 21, min = 0, max = 0 }

local function DiaTexto(d)
    if d == 0 then return "Hoy" elseif d == 1 then return "Mañana" end
    local t = date("*t", time() + d * 86400)
    return format("%s %d", (W.DIAS[t.wday]:gsub("^%l", string.upper)), t.day)
end
local function HoraForm()
    local t = date("*t", time() + form.dia * 86400)
    t.hour, t.min, t.sec = form.hora, form.min, 0
    return time(t)
end
local function Falta(t)
    local d = t - time()
    if d <= 0 then return d > -1800 and "|cff55ff77¡en marcha!|r" or "terminado" end
    if d < 3600 then return format("en %d min", math.ceil(d / 60)) end
    if d < 86400 then return format("en %d h %d min", math.floor(d / 3600), math.floor(d % 3600 / 60)) end
    return format("en %d días", math.floor(d / 86400))
end

local function Detalle(e)
    local v = p.det
    p.sel = e and e.id
    if not e then v.vacio:Show(); v.cont:Hide() return end
    v.vacio:Hide(); v.cont:Show()
    local tp = TIPO[e.tipo] or TIPO.evento
    v.ic:SetTexture(tp.icon)
    v.titulo:SetText(e.titulo)
    local cls = W.db.red.gente[e.org] and W.db.red.gente[e.org].clase
    if e.org == me then cls = select(2, UnitClass("player")) end
    v.info:SetText(format("%s  ·  convoca %s\n|cffffffff%s|r  ·  %s", tp.text, W.ColorName(e.org, cls), W.Fecha(e.t), Falta(e.t)))
    v.texto:SetText(e.texto ~= "" and e.texto or "|cff8a949eSin descripción.|r")
    local nombres = {}
    for n in pairs(e.ins or {}) do
        local c = W.db.red.gente[n] and W.db.red.gente[n].clase
        if n == me then c = select(2, UnitClass("player")) end
        nombres[#nombres + 1] = W.ColorName(n, c)
    end
    table.sort(nombres)
    local n = AG.Inscritos(e)
    v.ins:SetText(format("|cffffd152Apuntados: %d%s|r\n%s", n, (e.max or 0) > 0 and (" de " .. e.max) or "", table.concat(nombres, ", ")))
    local yo = e.ins and e.ins[me]
    if e.org == me then v.boton:SetLabel("Cancelar el evento"); v.boton.accion = "cancelar"
    elseif yo then v.boton:SetLabel("Quitarme"); v.boton.accion = "quitar"
    else v.boton:SetLabel("¡Me apunto!"); v.boton.accion = "apuntar" end
    if e.tipo == "torneo" then v.torneo:Show() else v.torneo:Hide() end
end

S.build = function(page)
    p = page
    W:PageHead(p)
    local izq = UI.Tarjeta(p, "Próximos eventos", "Interface\\Icons\\INV_Misc_PocketWatch_02")
    izq:SetPoint("TOPLEFT"); izq:SetPoint("BOTTOMLEFT"); izq:SetWidth(430)
    p.lista = UI.Lista(izq.cuerpo, 64, function(r)
        r.fecha = CreateFrame("Frame", nil, r); r.fecha:SetSize(52, 52); r.fecha:SetPoint("LEFT", 4, 0)
        UI.Panel(r.fecha, { 0.12, 0.03, 0.025, 0.95 }, { 0.62, 0.18, 0.14, 1 })
        r.dia = UI.Text(r.fecha, 20, { 1, 1, 1 }); r.dia:SetPoint("TOP", 0, -6)
        r.mes = UI.Text(r.fecha, 9, { 1, 0.75, 0.7 }, "body"); r.mes:SetPoint("BOTTOM", 0, 6)
        r.ic = r:CreateTexture(nil, "ARTWORK"); r.ic:SetSize(18, 18); r.ic:SetPoint("TOPLEFT", r.fecha, "TOPRIGHT", 10, -2); r.ic:SetTexCoord(0.08, 0.92, 0.08, 0.92)
        r.t = UI.Text(r, 13, { 1, 1, 1 }); r.t:SetPoint("LEFT", r.ic, "RIGHT", 6, 0); r.t:SetPoint("RIGHT", -10, 0)
        r.a = UI.Text(r, 11, C.dim, "body"); r.a:SetPoint("TOPLEFT", r.ic, "BOTTOMLEFT", 0, -4); r.a:SetPoint("RIGHT", -10, 0)
        r.b = UI.Text(r, 11, C.rune, "body"); r.b:SetPoint("TOPLEFT", r.a, "BOTTOMLEFT", 0, -2); r.b:SetPoint("RIGHT", -10, 0)
        r.selt = UI.Tex(r, "BACKGROUND", C.red, 0.18); r.selt:SetAllPoints(); r.selt:Hide()
        local l = UI.Tex(r, "BORDER", { 0.20, 0.23, 0.29 }, 0.8); l:SetHeight(1); l:SetPoint("BOTTOMLEFT"); l:SetPoint("BOTTOMRIGHT")
        r:SetScript("OnClick", function(self) Detalle(self.dato); p.lista:Refresh() end)
    end, function(r, e)
        local d = date("*t", e.t)
        r.dia:SetText(d.day); r.mes:SetText(strupper(W.MESES[d.month]:sub(1, 3)) .. format(" %02d:%02d", d.hour, d.min))
        r.ic:SetTexture((TIPO[e.tipo] or TIPO.evento).icon)
        r.t:SetText(e.titulo)
        r.a:SetText(format("%s · %s", e.org, Falta(e.t)))
        local n = AG.Inscritos(e)
        r.b:SetText(format("%d apuntados%s%s", n, (e.max or 0) > 0 and (" de " .. e.max) or "", AG.Mio(e) and "  ·  |cff55ff77vas|r" or ""))
        if p.sel == e.id then r.selt:Show() else r.selt:Hide() end
    end)
    p.lista:SetAllPoints()

    -- detalle
    local der = UI.Tarjeta(p, "Evento", "Interface\\Icons\\INV_Misc_Note_01")
    der:SetPoint("TOPLEFT", izq, "TOPRIGHT", 14, 0); der:SetPoint("TOPRIGHT"); der:SetHeight(262)
    local v = {}
    p.det = v
    v.vacio = UI.Vacio(der.cuerpo, "No hay eventos a la vista. Convoca el primero aquí abajo.")
    v.cont = CreateFrame("Frame", nil, der.cuerpo); v.cont:SetAllPoints(); v.cont:Hide()
    local icf = UI.Icon(v.cont, 46); icf:SetPoint("TOPLEFT", 2, -2); v.ic = icf.icon
    v.titulo = UI.Text(v.cont, 18, UI.ORO); v.titulo:SetPoint("TOPLEFT", icf, "TOPRIGHT", 12, -2); v.titulo:SetPoint("RIGHT", -6, 0)
    v.info = UI.Text(v.cont, 11, C.dim, "body"); v.info:SetPoint("TOPLEFT", v.titulo, "BOTTOMLEFT", 0, -4); v.info:SetPoint("RIGHT", -6, 0)
    v.texto = UI.Text(v.cont, 13, C.text, "body"); v.texto:SetPoint("TOPLEFT", icf, "BOTTOMLEFT", 0, -14); v.texto:SetPoint("RIGHT", -6, 0); v.texto:SetJustifyV("TOP")
    v.ins = UI.Text(v.cont, 12, C.text, "body"); v.ins:SetPoint("TOPLEFT", v.texto, "BOTTOMLEFT", 0, -12); v.ins:SetPoint("RIGHT", -6, 0); v.ins:SetJustifyV("TOP")
    v.boton = UI.Button(v.cont, "", 170, 26, "red", function(self)
        if self.accion == "cancelar" then AG.Cancelar(p.sel) elseif self.accion == "quitar" then AG.Apuntar(p.sel, false) else AG.Apuntar(p.sel, true) end
        S.refresh(p)
    end)
    v.boton:SetPoint("BOTTOMLEFT", 0, 0)
    v.torneo = UI.Button(v.cont, "Abrir Torneos", 140, 26, nil, function() W:Show("wargames") end)
    v.torneo:SetPoint("LEFT", v.boton, "RIGHT", 8, 0)

    -- convocar
    local f = UI.Tarjeta(p, "Convocar un evento", "Interface\\Icons\\INV_Misc_Horn_01")
    f:SetPoint("TOPLEFT", der, "BOTTOMLEFT", 0, -14); f:SetPoint("BOTTOMRIGHT")
    local b = f.cuerpo
    local function Et(txt, x, y) local t = UI.Text(b, 11, C.dim, "body"); t:SetPoint("TOPLEFT", x, y); t:SetText(txt); return t end
    Et("Título", 0, 0)
    p.ftitulo = UI.Edit(b, 330, 24); p.ftitulo:SetPoint("TOPLEFT", 0, -16); p.ftitulo:SetMaxLetters(40)
    Et("Tipo", 344, 0)
    local dt = UI.Dropdown(b, 180, AG.TIPOS, function() return form.tipo end, function(x) form.tipo = x end); dt:SetPoint("TOPLEFT", 344, -17)
    Et("Día", 0, -48)
    local dias = {}
    for d = 0, 20 do dias[#dias + 1] = { value = d, text = DiaTexto(d) } end
    local dd = UI.Dropdown(b, 130, dias, function() return form.dia end, function(x) form.dia = x end); dd:SetPoint("TOPLEFT", 0, -64)
    Et("Hora", 140, -48)
    local horas = {}
    for h = 0, 23 do horas[#horas + 1] = { value = h, text = format("%02d h", h) } end
    local dh = UI.Dropdown(b, 80, horas, function() return form.hora end, function(x) form.hora = x end); dh:SetPoint("TOPLEFT", 140, -64)
    local mins = { { value = 0, text = ":00" }, { value = 15, text = ":15" }, { value = 30, text = ":30" }, { value = 45, text = ":45" } }
    local dm = UI.Dropdown(b, 64, mins, function() return form.min end, function(x) form.min = x end); dm:SetPoint("TOPLEFT", 226, -64)
    Et("Plazas", 300, -48)
    local plazas = { { value = 0, text = "Sin límite" } }
    for _, n in ipairs({ 2, 4, 5, 8, 10, 16, 20, 25, 32, 40 }) do plazas[#plazas + 1] = { value = n, text = tostring(n) } end
    local dp = UI.Dropdown(b, 110, plazas, function() return form.max end, function(x) form.max = x end); dp:SetPoint("TOPLEFT", 300, -64)
    Et("Descripción (dónde, requisitos, premios...)", 0, -96)
    p.ftexto = UI.Edit(b, 520, 24); p.ftexto:SetPoint("TOPLEFT", 0, -112); p.ftexto:SetPoint("RIGHT", 0, 0); p.ftexto:SetMaxLetters(110)
    local go = UI.Button(b, "Convocar en la Red", 170, 26, "red", function()
        if not R:Activa() then W:Print("La Red Wargames está apagada: enciéndela en «Red Wargames».") return end
        local id = AG.Crear(p.ftitulo:GetText(), form.tipo, HoraForm(), form.max, p.ftexto:GetText())
        if id then p.ftitulo:SetText(""); p.ftexto:SetText(""); p.sel = id; S.refresh(p) end
    end)
    go:SetPoint("BOTTOMRIGHT", 0, 0)
    p.avisar = UI.Check(b, "Avisarme 15 minutos antes y al empezar", function() return DB().avisar end, function(x) DB().avisar = x end)
    p.avisar:SetPoint("BOTTOMLEFT", 0, 4)
    W:Listen("AGENDA", function() if p:IsShown() then S.refresh(p) end; W:RefreshSide() end)
end

S.refresh = function(page)
    page = page or p
    local l = AG.Lista()
    page.lista:SetData(l)
    page.lista:Vacio("Ningún evento convocado.")
    local e = page.sel and DB().eventos[page.sel]
    if e and not e.cancelado then local x = { id = page.sel }; for k, v in pairs(e) do x[k] = v end; Detalle(x) else Detalle(l[1]) end
    page.lista:Refresh()
end
S.tick = function(page) page.acc = (page.acc or 0) + 1; if page.acc % 15 == 0 then S.refresh(page) end end
