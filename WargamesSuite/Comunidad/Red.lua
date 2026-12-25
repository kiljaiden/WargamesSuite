--[[
    Wargames Suite 7 - Red Wargames (directorio de la comunidad)
    Quién de la comunidad está conectado ahora mismo, de qué hermandad y facción, su especialización, su GearScore,
    su estado («busco grupo», «ocupado») y su lema. Clic en una fila: susurrar, invitar, ver en el Salón de la Fama.
]]
local W = WGS
local UI, R = W.UI, W.Red
local C = UI.C

local ESTADOS = {
    { value = "", text = "|cff55ff77Disponible|r" },
    { value = "grupo", text = "|cff6bd6ffBusco grupo|r" },
    { value = "torneo", text = "|cffffd152Listo para torneo|r" },
    { value = "ocupado", text = "|cffff8855Ocupado|r" },
    { value = "afk", text = "|cff999999Ausente|r" },
}
local EST = {}
for _, e in ipairs(ESTADOS) do EST[e.value] = e.text end
local FACCION = { A = "Interface\\FriendsFrame\\PlusManz-Alliance", H = "Interface\\FriendsFrame\\PlusManz-Horde" }

local S = W:RegisterSection({
    key = "red", name = "Red Wargames", slash = "red", order = 10, icon = "Interface\\Icons\\INV_Misc_GroupNeedMore",
    desc = "Toda la comunidad conectada, de cualquier hermandad o facción: estado, especialización, GearScore y lema.",
})
S.status = function() return R:Activa() and (R:Conectados() .. " conectados") or "Red apagada" end
S.badge = function() local n = R:Conectados(); return n > 1 and n or nil end

local p
local filtro = { texto = "", todos = false }

local function Datos()
    local out = {}
    local q = filtro.texto:lower()
    for _, x in ipairs(R:Gente(filtro.todos)) do
        if q == "" or x.nombre:lower():find(q, 1, true) or (x.hermandad or ""):lower():find(q, 1, true) or (x.spec or ""):lower():find(q, 1, true)
            or (x.lema or ""):lower():find(q, 1, true) then
            out[#out + 1] = x
        end
    end
    table.sort(out, function(a, b)
        if a.online ~= b.online then return a.online end
        if (a.estado == "grupo") ~= (b.estado == "grupo") then return a.estado == "grupo" end
        return a.nombre < b.nombre
    end)
    return out
end

local function Menu(fila)
    local x = fila.dato
    if not x then return end
    UI.OpenMenu(fila, {
        { value = "w", text = "Susurrar" },
        { value = "i", text = "Invitar al grupo" },
        { value = "f", text = "Ver en el Salón de la Fama" },
        { value = "a", text = "Añadir a amigos" },
    }, nil, function(v)
        if v == "w" then ChatFrame_SendTell(x.nombre)
        elseif v == "i" then InviteUnit(x.nombre)
        elseif v == "f" then if W.Fama then W.Fama.buscar = x.nombre end W:Show("fama")
        elseif v == "a" then AddFriend(x.nombre) end
    end, 200)
end

S.build = function(page)
    p = page
    W:PageHead(p)
    -- tu presencia
    local yo = UI.Tarjeta(p, "Tu presencia en la Red", "Interface\\Icons\\Spell_Holy_PrayerOfSpirit")
    yo:SetPoint("TOPLEFT"); yo:SetPoint("TOPRIGHT"); yo:SetHeight(84)
    local b = yo.cuerpo
    p.sw = UI.Check(b, "Conectado a la Red", function() return W.db.red.on end, function(v) R:Encender(v) end,
        "La Red es un canal oculto que no verás en el chat. Si la apagas, nadie te verá y tú no verás a nadie.")
    p.sw:SetPoint("LEFT", 0, 0)
    local et = UI.Text(b, 11, C.dim, "body"); et:SetPoint("LEFT", 170, 0); et:SetText("Estado")
    p.est = UI.Dropdown(b, 150, ESTADOS, function() return W.db.red.estado or "" end, function(v) R:Estado(v) end)
    p.est:SetPoint("LEFT", et, "RIGHT", 8, 0)
    local lt = UI.Text(b, 11, C.dim, "body"); lt:SetPoint("LEFT", p.est, "RIGHT", 18, 0); lt:SetText("Lema")
    p.lema = UI.Edit(b, 360, 22); p.lema:SetPoint("LEFT", lt, "RIGHT", 8, 0); p.lema:SetMaxLetters(80)
    p.lema:SetScript("OnEnterPressed", function(self) self:ClearFocus(); R:Lema(self:GetText()) end)
    UI.Tooltip(p.lema, "Tu lema", "Una frase corta que verá toda la comunidad: «busco tanque para ICC», «¡a por el torneo!»... Pulsa Intro para guardarla.")
    local up = UI.Button(b, "Actualizar", 100, 24, "red", function()
        if R:Preguntar() then W:Print("Preguntando a la Red quién está conectado...") else W:Print("Espera unos segundos antes de volver a preguntar.") end
        R:Hola(true)
    end)
    up:SetPoint("RIGHT", 0, 0)

    -- filtros
    local bus = UI.Edit(p, 260, 24); bus:SetPoint("TOPLEFT", yo, "BOTTOMLEFT", 0, -12)
    local ph = UI.Text(bus, 12, C.dim, "body"); ph:SetPoint("LEFT", 8, 0); ph:SetText("Nombre, hermandad, especialización o lema...")
    bus:SetScript("OnTextChanged", function(self) filtro.texto = strtrim(self:GetText()); if self:GetText() == "" then ph:Show() else ph:Hide() end S.refresh(p) end)
    local todos = UI.Check(p, "Ver también a los desconectados", function() return filtro.todos end, function(v) filtro.todos = v; S.refresh(p) end)
    todos:SetPoint("LEFT", bus, "RIGHT", 16, 0)
    p.cuenta = UI.Text(p, 12, C.rune, "body"); p.cuenta:SetPoint("TOPRIGHT", yo, "BOTTOMRIGHT", 0, -18); p.cuenta:SetJustifyH("RIGHT")

    local cols = UI.Columnas(p, { { "Nombre", 30, 160 }, { "Nv", 196, 30 }, { "Especialización", 232, 120 }, { "GS", 356, 50 }, { "Hermandad", 412, 160 },
        { "Estado y lema", 578, 290 }, { "Visto", 880, 80, "RIGHT" } })
    cols:SetPoint("TOPLEFT", bus, "BOTTOMLEFT", 0, -10); cols:SetPoint("RIGHT", p, "RIGHT", 0, 0)
    p.lista = UI.Lista(p, 28, function(r)
        r.fac = r:CreateTexture(nil, "ARTWORK"); r.fac:SetSize(16, 16); r.fac:SetPoint("LEFT", 6, 0)
        r.ic = r:CreateTexture(nil, "ARTWORK"); r.ic:SetSize(18, 18); r.ic:SetPoint("LEFT", 26, 0)
        r.nom = UI.Celda(r, 50, 140, 13, nil, nil, "title")
        r.nv = UI.Celda(r, 196, 30, 12)
        r.spec = UI.Celda(r, 232, 120, 12, C.dim)
        r.gs = UI.Celda(r, 356, 50, 12)
        r.her = UI.Celda(r, 412, 160, 12, { 0.75, 0.95, 0.75 })
        r.lema = UI.Celda(r, 578, 290, 12)
        r.visto = UI.Celda(r, 880, 80, 11, C.dim, "RIGHT")
        r:RegisterForClicks("LeftButtonUp", "RightButtonUp")
        r:SetScript("OnClick", function(self) Menu(self) end)
    end, function(r, x)
        if FACCION[x.faccion or ""] then r.fac:SetTexture(FACCION[x.faccion]); r.fac:Show() else r.fac:Hide() end
        if not UI.ClassIcon(r.ic, x.clase) then r.ic:SetTexture("Interface\\Icons\\INV_Misc_QuestionMark"); r.ic:SetTexCoord(0, 1, 0, 1) end
        r.nom:SetText(W.ColorName(x.nombre, x.clase))
        r.nv:SetText(x.nivel or "")
        r.spec:SetText(x.spec or "")
        r.gs:SetText((x.gs or 0) > 0 and ((W.GSTablas and W.GSTablas.Hex(x.gs) or "") .. x.gs .. "|r") or "|cff666666-|r")
        r.her:SetText(x.hermandad ~= "" and ("<" .. x.hermandad .. ">") or "|cff666666sin hermandad|r")
        local est = EST[x.estado or ""] or ""
        r.lema:SetText(est .. ((x.lema or "") ~= "" and ("  |cffd8dde6" .. x.lema .. "|r") or ""))
        r.visto:SetText(x.online and "|cff55ff77conectado|r" or W.Hace(x.t))
        r:SetAlpha(x.online and 1 or 0.6)
    end)
    p.lista:SetPoint("TOPLEFT", cols, "BOTTOMLEFT", 0, -2); p.lista:SetPoint("BOTTOMRIGHT", 0, 0)
    W:Listen("RED", function() if p:IsShown() then S.refresh(p) end end)
end

S.refresh = function(page)
    page = page or p
    page.sw:Update(); page.est:Update()
    if not page.lema:HasFocus() then page.lema:SetText(W.db.red.lema or "") end
    local d = Datos()
    page.lista:SetData(d)
    if not W.db.red.on then page.lista:Vacio("La Red está apagada. Enciéndela arriba para ver a la comunidad.")
    else page.lista:Vacio("Todavía no ha aparecido nadie. La Red tarda un minuto en llenarse al entrar; pulsa «Actualizar».") end
    page.cuenta:SetText(format("%d conectados · %d conocidos", R:Conectados(), #R:Gente(true) + 1))
end
S.tick = function(page) page.acc = (page.acc or 0) + 1; if page.acc % 10 == 0 then S.refresh(page) end end
