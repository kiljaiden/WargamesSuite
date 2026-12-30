if WargamesSuiteLite.reposo then return end --[[
    Wargames Suite 7 - Tablón de la comunidad
    Noticias cortas que viajan por la Red Wargames: avisos de los líderes, novedades de addons, convocatorias...
    * Cualquiera puede publicar; las de autores de confianza (los que eliges y los oficiales de tu hermandad) llevan sello.
    * Puedes silenciar a un autor o ver solo las de confianza.
    * El autor vuelve a mandar sus noticias de la última semana cuando alguien entra en la Red, así nadie se las pierde.
    Red: N;id;título;texto · NX;id (retirada)
]]
local W = WGS
local UI, R = W.UI, W.Red
local C = UI.C
local TB = {}
W.Tablon = TB
local me = UnitName("player")
local MAX_TITULO, MAX_TEXTO = 48, 170

local function DB() return W.db.tablon end

-------------------------------------------------------------------------------
-- Confianza: elegidos a mano + oficiales de tu hermandad
-------------------------------------------------------------------------------
local oficiales = {}
local function LeerHermandad()
    wipe(oficiales)
    if not IsInGuild() then return end
    for i = 1, GetNumGuildMembers(true) do
        local n, _, rank = GetGuildRosterInfo(i)
        if n and rank and rank <= 1 then oficiales[n] = true end
    end
end
W:On("GUILD_ROSTER_UPDATE", LeerHermandad)
function TB.Confianza(autor)
    if autor == me then return "tú" end
    if DB().confianza[autor] then return "de confianza" end
    if oficiales[autor] then return "oficial de tu hermandad" end
end

-------------------------------------------------------------------------------
-- Datos
-------------------------------------------------------------------------------
local function Guardar(id, autor, t, titulo, texto)
    local d = DB()
    if d.posts[id] then return false end
    d.posts[id] = { autor = autor, t = t, titulo = titulo, texto = texto }
    -- poda: 30 días y como mucho 40 noticias
    local lista = {}
    for k, v in pairs(d.posts) do if v.t < time() - 30 * 86400 then d.posts[k] = nil else lista[#lista + 1] = { k, v.t } end end
    table.sort(lista, function(a, b) return a[2] > b[2] end)
    for i = 41, #lista do d.posts[lista[i][1]] = nil end
    return true
end
function TB.Lista()
    local d, out = DB(), {}
    for id, v in pairs(d.posts) do
        if not d.silencio[v.autor] and (not d.soloConfianza or TB.Confianza(v.autor)) then
            local x = { id = id }
            for k, vv in pairs(v) do x[k] = vv end
            out[#out + 1] = x
        end
    end
    table.sort(out, function(a, b) return a.t > b.t end)
    return out
end
function TB.SinLeer()
    local n = 0
    for _, x in ipairs(TB.Lista()) do if not DB().leidas[x.id] and x.autor ~= me then n = n + 1 end end
    return n
end
function TB.Ultima() return TB.Lista()[1] end

local function Mandar(id, v) R:Enviar("N", id, W.Limpio(v.titulo, MAX_TITULO), W.Limpio(v.texto, MAX_TEXTO)) end
function TB.Publicar(titulo, texto)
    titulo, texto = W.Limpio(strtrim(titulo or ""), MAX_TITULO), W.Limpio(strtrim(texto or ""), MAX_TEXTO)
    if titulo == "" then W:Print("La noticia necesita un título.") return false end
    if not R:Activa() then W:Print("La Red Wargames está apagada: enciéndela en «Red Wargames» para publicar.") return false end
    local t = time()
    local id = me .. "-" .. t
    Guardar(id, me, t, titulo, texto)
    DB().posts[id].mio = true
    Mandar(id, DB().posts[id])
    W:Print("Noticia publicada en la Red: " .. titulo)
    W:Fire("TABLON")
    return true
end
function TB.Retirar(id)
    local v = DB().posts[id]
    if not v or v.autor ~= me then return end
    DB().posts[id] = nil
    R:Enviar("NX", id)
    W:Fire("TABLON")
end

R:On("N", function(c, quien)
    local id, titulo, texto = c[1], c[2], c[3]
    local autor, t = (id or ""):match("^(.+)%-(%d+)$")
    if autor ~= quien then return end                 -- solo el autor publica lo suyo
    t = tonumber(t)
    if not t or t > time() + 3600 then t = time() end
    if Guardar(id, quien, t, titulo or "", texto or "") then
        local d = DB()
        if not d.silencio[quien] and (not d.soloConfianza or TB.Confianza(quien)) and time() - t < 3600 then
            local sello = TB.Confianza(quien)
            W:Print(format("|cffffd152Tablón|r de %s%s: %s", quien, sello and (" (" .. sello .. ")") or "", titulo or ""))
        end
        W:Fire("TABLON")
    end
end)
R:On("NX", function(c, quien)
    local id = c[1]
    local v = id and DB().posts[id]
    if v and v.autor == quien then DB().posts[id] = nil; W:Fire("TABLON") end
end)
-- alguien entra: le reenvío mis noticias de la última semana (como mucho dos)
local ultimoReenvio = 0
R:On("Q", function()
    if time() - ultimoReenvio < 120 then return end
    ultimoReenvio = time()
    local mias = {}
    for id, v in pairs(DB().posts) do if v.autor == me and v.t > time() - 7 * 86400 then mias[#mias + 1] = { id, v } end end
    table.sort(mias, function(a, b) return a[2].t > b[2].t end)
    for i = 1, math.min(2, #mias) do local x = mias[i]; W:After(4 + i * 2 + math.random() * 4, function() Mandar(x[1], x[2]) end) end
end)

-------------------------------------------------------------------------------
-- Página
-------------------------------------------------------------------------------
local S = W:RegisterSection({
    key = "tablon", name = "Tablón", slash = "tablon", order = 20, icon = "Interface\\Icons\\INV_Misc_Note_02",
    desc = "Las noticias de la comunidad: avisos de los líderes, convocatorias y novedades. Publica la tuya.",
})
S.status = function() local n = TB.SinLeer(); return n > 0 and (n .. " sin leer") or "" end
S.badge = function() local n = TB.SinLeer(); return n > 0 and ("|cffffd152" .. n .. "|r") or nil end

local p
local function Ver(x)
    p.sel = x and x.id
    local v = p.lector
    if not x then v.vacio:Show(); v.cont:Hide() return end
    v.vacio:Hide(); v.cont:Show()
    DB().leidas[x.id] = true
    local cls = W.db.red.gente[x.autor] and W.db.red.gente[x.autor].clase
    if x.autor == me then cls = select(2, UnitClass("player")) end
    v.titulo:SetText(x.titulo)
    local sello = TB.Confianza(x.autor)
    v.autor:SetText(format("%s  ·  %s%s", W.ColorName(x.autor, cls), W.Fecha(x.t), sello and ("  ·  |cffffd152" .. sello .. "|r") or ""))
    v.texto:SetText(x.texto ~= "" and x.texto or "|cff8a949e(sin texto)|r")
    v.confiar:SetLabel(DB().confianza[x.autor] and "Quitar confianza" or "Confiar en el autor")
    if x.autor == me then v.confiar:Hide(); v.silenciar:Hide(); v.retirar:Show() else v.confiar:Show(); v.silenciar:Show(); v.retirar:Hide() end
    W:RefreshSide()
end

S.build = function(page)
    p = page
    W:PageHead(p)
    -- izquierda: noticias
    local izq = UI.Tarjeta(p, "Noticias", "Interface\\Icons\\INV_Letter_15")
    izq:SetPoint("TOPLEFT"); izq:SetPoint("BOTTOMLEFT"); izq:SetWidth(420)
    p.solo = UI.Check(izq, "Solo de confianza", function() return DB().soloConfianza end, function(v) DB().soloConfianza = v; S.refresh(p) end)
    p.solo:SetPoint("TOPRIGHT", -10, -6)
    p.lista = UI.Lista(izq.cuerpo, 58, function(r)
        r.dot = r:CreateTexture(nil, "OVERLAY"); r.dot:SetTexture(UI.T.glow); r.dot:SetBlendMode("ADD"); r.dot:SetSize(16, 16); r.dot:SetPoint("TOPLEFT", -2, -4)
        r.dot:SetVertexColor(1, 0.82, 0.3, 1)
        r.sello = r:CreateTexture(nil, "ARTWORK"); r.sello:SetSize(20, 20); r.sello:SetPoint("TOPRIGHT", -14, -6)
        r.sello:SetTexture("Interface\\Icons\\INV_Misc_Token_ArgentDawn3"); r.sello:SetTexCoord(0.08, 0.92, 0.08, 0.92)
        r.t = UI.Text(r, 13, { 1, 1, 1 }); r.t:SetPoint("TOPLEFT", 12, -8); r.t:SetPoint("RIGHT", -40, 0)
        r.a = UI.Text(r, 11, C.dim, "body"); r.a:SetPoint("TOPLEFT", r.t, "BOTTOMLEFT", 0, -3); r.a:SetPoint("RIGHT", -40, 0)
        r.x = UI.Text(r, 11, { 0.75, 0.78, 0.84 }, "body"); r.x:SetPoint("TOPLEFT", r.a, "BOTTOMLEFT", 0, -2); r.x:SetPoint("RIGHT", -12, 0); r.x:SetHeight(13)
        r.selt = UI.Tex(r, "BACKGROUND", C.red, 0.18); r.selt:SetAllPoints(); r.selt:Hide()
        local l = UI.Tex(r, "BORDER", { 0.20, 0.23, 0.29 }, 0.8); l:SetHeight(1); l:SetPoint("BOTTOMLEFT"); l:SetPoint("BOTTOMRIGHT")
        r:SetScript("OnClick", function(self) Ver(self.dato); p.lista:Refresh() end)
    end, function(r, x)
        r.t:SetText(x.titulo)
        local cls = W.db.red.gente[x.autor] and W.db.red.gente[x.autor].clase
        if x.autor == me then cls = select(2, UnitClass("player")) end
        r.a:SetText(W.ColorName(x.autor, cls) .. "  ·  " .. W.Hace(x.t))
        r.x:SetText(x.texto or "")
        if TB.Confianza(x.autor) and x.autor ~= me then r.sello:Show() else r.sello:Hide() end
        if DB().leidas[x.id] or x.autor == me then r.dot:Hide() else r.dot:Show() end
        if p.sel == x.id then r.selt:Show() else r.selt:Hide() end
    end)
    p.lista:SetAllPoints()

    -- derecha arriba: lector
    local der = UI.Tarjeta(p, "Leer", "Interface\\Icons\\INV_Misc_Book_09")
    der:SetPoint("TOPLEFT", izq, "TOPRIGHT", 14, 0); der:SetPoint("TOPRIGHT"); der:SetHeight(270)
    local v = {}
    p.lector = v
    v.vacio = UI.Vacio(der.cuerpo, "Elige una noticia de la izquierda.")
    v.cont = CreateFrame("Frame", nil, der.cuerpo); v.cont:SetAllPoints()
    v.titulo = UI.Text(v.cont, 18, UI.ORO); v.titulo:SetPoint("TOPLEFT", 6, -4); v.titulo:SetPoint("RIGHT", -6, 0)
    v.autor = UI.Text(v.cont, 11, C.dim, "body"); v.autor:SetPoint("TOPLEFT", v.titulo, "BOTTOMLEFT", 0, -6)
    local div = v.cont:CreateTexture(nil, "ARTWORK"); div:SetTexture(UI.T.divider); div:SetHeight(12); div:SetPoint("TOPLEFT", v.autor, "BOTTOMLEFT", -4, -6); div:SetPoint("RIGHT", -6, 0)
    v.texto = UI.Text(v.cont, 14, C.text, "body"); v.texto:SetPoint("TOPLEFT", div, "BOTTOMLEFT", 4, -8); v.texto:SetPoint("RIGHT", -6, 0); v.texto:SetJustifyV("TOP")
    v.texto:SetSpacing(3)
    v.confiar = UI.Button(v.cont, "", 160, 24, nil, function()
        local x = DB().posts[p.sel]; if not x then return end
        DB().confianza[x.autor] = not DB().confianza[x.autor] or nil
        S.refresh(p)
    end)
    v.confiar:SetPoint("BOTTOMLEFT", 0, 0)
    v.silenciar = UI.Button(v.cont, "Silenciar al autor", 150, 24, "danger", function()
        local x = DB().posts[p.sel]; if not x then return end
        DB().silencio[x.autor] = true
        W:Print("No verás más noticias de " .. x.autor .. ". Se deshace en Ajustes > Tablón.")
        p.sel = nil; S.refresh(p)
    end)
    v.silenciar:SetPoint("LEFT", v.confiar, "RIGHT", 8, 0)
    v.retirar = UI.Button(v.cont, "Retirar mi noticia", 150, 24, "danger", function() TB.Retirar(p.sel); p.sel = nil; S.refresh(p) end)
    v.retirar:SetPoint("BOTTOMLEFT", 0, 0)
    v.cont:Hide()

    -- derecha abajo: escribir
    local esc = UI.Tarjeta(p, "Publicar en el Tablón", "Interface\\Icons\\INV_Feather_12")
    esc:SetPoint("TOPLEFT", der, "BOTTOMLEFT", 0, -14); esc:SetPoint("BOTTOMRIGHT")
    local lt = UI.Text(esc.cuerpo, 11, C.dim, "body"); lt:SetPoint("TOPLEFT", 0, -2); lt:SetText("Título")
    p.titulo = UI.Edit(esc.cuerpo, 300, 24); p.titulo:SetPoint("TOPLEFT", lt, "BOTTOMLEFT", 0, -4); p.titulo:SetPoint("RIGHT", 0, 0); p.titulo:SetMaxLetters(MAX_TITULO)
    local lx = UI.Text(esc.cuerpo, 11, C.dim, "body"); lx:SetPoint("TOPLEFT", p.titulo, "BOTTOMLEFT", 0, -10); lx:SetText("Texto")
    p.cuenta = UI.Text(esc.cuerpo, 10, C.dim, "body"); p.cuenta:SetPoint("BOTTOMRIGHT", p.titulo, "BOTTOMRIGHT", 0, -22)
    p.texto = UI.MultiEdit(esc.cuerpo); p.texto:SetPoint("TOPLEFT", lx, "BOTTOMLEFT", 0, -4); p.texto:SetPoint("BOTTOMRIGHT", 0, 34)
    p.texto.edit:SetMaxLetters(MAX_TEXTO)
    p.texto.edit:SetScript("OnTextChanged", function(self) p.cuenta:SetText(#self:GetText() .. "/" .. MAX_TEXTO) end)
    local pub = UI.Button(esc.cuerpo, "Publicar en la Red", 170, 26, "red", function()
        if TB.Publicar(p.titulo:GetText(), p.texto.edit:GetText()) then p.titulo:SetText(""); p.texto.edit:SetText(""); p.titulo:ClearFocus(); p.texto.edit:ClearFocus() end
    end)
    pub:SetPoint("BOTTOMRIGHT", 0, 0)
    local nota = UI.Text(esc.cuerpo, 10, C.dim, "body"); nota:SetPoint("BOTTOMLEFT", 0, 6); nota:SetPoint("RIGHT", pub, "LEFT", -10, 0)
    nota:SetText("La verán todos los de la Red. Se vuelve a enviar sola una semana cuando entra alguien.")
    W:Listen("TABLON", function() if p:IsShown() then S.refresh(p) end; W:RefreshSide() end)
end

S.refresh = function(page)
    page = page or p
    page.solo:Update()
    local l = TB.Lista()
    page.lista:SetData(l)
    page.lista:Vacio("No hay noticias todavía. ¡Estrena el Tablón!")
    local x = page.sel and DB().posts[page.sel]
    if x then local y = { id = page.sel }; for k, vv in pairs(x) do y[k] = vv end; Ver(y) else Ver(l[1]) end
    page.lista:Refresh()
end
W:OnLogin(function() if IsInGuild() then GuildRoster() end end)
