--[[
    Wargames Suite 7 - portada del Cuartel
    * Estandarte de bienvenida: tu nombre, el lema del día, el emblema de la comunidad y accesos rápidos.
    * Tres tarjetas: tu ficha (GS, ELO, oro, colección), la comunidad ahora mismo (Red Wargames) y lo que viene
      (agenda, tablón, torneo en marcha). Abajo, el aviso del Vigía de versiones.
]]
local W = WGS
local UI, Libro = W.UI, W.Libro
local C = UI.C
local M = W.MEDIA

local LEMAS = {
    "Un buen pull empieza con la comida puesta.",
    "El botín pasa. Las risas en Discord se quedan.",
    "Si algo brilla en el suelo, no te quedes encima.",
    "Quien llega a su hora ya ha ganado medio jefe.",
    "Perder por un uno por ciento también cuenta como entrenar.",
    "Los tanques mueren los primeros, pero nunca solos.",
    "Reparar antes de entrar es gratis. Reparar dentro, no.",
    "Alianza u Horda, aquí todos tiramos del mismo carro.",
    "Un frasco hoy son tres intentos menos mañana.",
    "La montura rápida es la del que ya está en la puerta.",
    "Un duelo perdido es una lección ganada.",
    "El torneo lo gana quien se presenta.",
    "En la Red Wargames nadie juega solo.",
    "Honor a quien gana, respeto a quien pierde.",
}

local function Boton(p, texto, icono, func)
    local b = CreateFrame("Button", nil, p); b:SetSize(140, 34)
    b:SetBackdrop({ bgFile = UI.WHITE, edgeFile = UI.WHITE, edgeSize = 1 })
    b:SetBackdropColor(0.03, 0.035, 0.045, 0.82); b:SetBackdropBorderColor(0.32, 0.36, 0.44, 0.9)
    local ic = b:CreateTexture(nil, "ARTWORK"); ic:SetSize(24, 24); ic:SetPoint("LEFT", 6, 0); ic:SetTexture(icono); ic:SetTexCoord(0.08, 0.92, 0.08, 0.92)
    local t = UI.Text(b, 11, { 1, 1, 1 }); t:SetPoint("LEFT", ic, "RIGHT", 8, 0); t:SetPoint("RIGHT", -4, 0); t:SetText(texto)
    Libro.Brillo(b, 0.3)
    b:SetScript("OnEnter", function(self) self:SetBackdropBorderColor(0.86, 0.16, 0.12, 1) end)
    b:SetScript("OnLeave", function(self) self:SetBackdropBorderColor(0.32, 0.36, 0.44, 0.9) end)
    b:SetScript("OnClick", func)
    return b
end

local function Linea(p, y, size, col)
    local t = UI.Text(p, size or 12, col or C.text, "body"); t:SetPoint("TOPLEFT", 0, y); t:SetPoint("RIGHT", 0, 0); t:SetJustifyV("TOP")
    return t
end

function Libro.ConstruirInicio(z)
    -- estandarte de bienvenida
    local h = CreateFrame("Frame", nil, z); h:SetPoint("TOPLEFT", 18, -14); h:SetPoint("TOPRIGHT", -18, -14); h:SetHeight(206)
    z.heroe = h
    h:SetBackdrop({ bgFile = M .. "Heroe", edgeFile = UI.WHITE, edgeSize = 1 })
    h:SetBackdropColor(1, 1, 1, 1); h:SetBackdropBorderColor(0.30, 0.34, 0.42, 1)
    local logo = h:CreateTexture(nil, "ARTWORK"); logo:SetTexture(M .. "LogoGrande"); logo:SetSize(210, 210); logo:SetPoint("RIGHT", -24, 0)
    local brillo = h:CreateTexture(nil, "BORDER"); brillo:SetTexture(UI.T.glow); brillo:SetBlendMode("ADD"); brillo:SetVertexColor(0.86, 0.16, 0.12, 0.45)
    brillo:SetSize(300, 260); brillo:SetPoint("CENTER", logo, "CENTER")
    local ag = brillo:CreateAnimationGroup(); ag:SetLooping("BOUNCE")
    local an = ag:CreateAnimation("Alpha"); an:SetChange(-0.25); an:SetDuration(3); an:SetSmoothing("IN_OUT"); ag:Play()

    z.hola = UI.Text(h, 13, C.rune); z.hola:SetPoint("TOPLEFT", 28, -24); z.hola:SetText("B I E N V E N I D O   A L   C U A R T E L")
    z.nombre = UI.Text(h, 34, { 1, 1, 1 }); z.nombre:SetPoint("TOPLEFT", z.hola, "BOTTOMLEFT", 0, -8)
    z.nombre:SetShadowOffset(2, -2); z.nombre:SetShadowColor(0, 0, 0, 1)
    z.titulo = UI.Text(h, 12, C.dim, "body"); z.titulo:SetPoint("TOPLEFT", z.nombre, "BOTTOMLEFT", 2, -6)
    z.lema = UI.Text(h, 14, UI.ORO, "body"); z.lema:SetPoint("TOPLEFT", z.titulo, "BOTTOMLEFT", 0, -10); z.lema:SetWidth(560)
    local acc = {
        { "Marcador", "Interface\\Icons\\INV_BannerPVP_02", function() W:Show("wargames") end },
        { "Salón de la Fama", "Interface\\Icons\\Achievement_Arena_2v2_7", function() W:Show("fama") end },
        { "Convocar evento", "Interface\\Icons\\INV_Misc_Horn_01", function() W:Show("agenda") end },
        { "Montura aleatoria", "Interface\\Icons\\Ability_Mount_RidingHorse", function() if PathwatchMedia_RandomMount then PathwatchMedia_RandomMount() end end },
        { "Mascota aleatoria", "Interface\\Icons\\INV_Box_PetCarrier_01", function() if W.Mascotas then W.Mascotas:Aleatoria() end end },
    }
    for i, a in ipairs(acc) do
        local b = Boton(h, a[1], a[2], a[3]); b:SetPoint("BOTTOMLEFT", 28 + (i - 1) * 146, 20)
    end

    -- tres tarjetas
    local fila = CreateFrame("Frame", nil, z); fila:SetPoint("TOPLEFT", h, "BOTTOMLEFT", 0, -16); fila:SetPoint("BOTTOMRIGHT", -18, 52)
    local t1 = UI.Tarjeta(fila, "Tu ficha", "Interface\\Icons\\INV_Chest_Plate16")
    local t2 = UI.Tarjeta(fila, "La comunidad ahora", "Interface\\Icons\\INV_Misc_GroupNeedMore")
    local t3 = UI.Tarjeta(fila, "Lo que viene", "Interface\\Icons\\INV_Misc_PocketWatch_01")
    t1:SetPoint("TOPLEFT"); t1:SetPoint("BOTTOMLEFT")
    t2:SetPoint("TOPLEFT", t1, "TOPRIGHT", 14, 0); t2:SetPoint("BOTTOMLEFT", t1, "BOTTOMRIGHT", 14, 0)
    t3:SetPoint("TOPLEFT", t2, "TOPRIGHT", 14, 0); t3:SetPoint("BOTTOMRIGHT")
    fila:SetScript("OnSizeChanged", function(_, w) local x = (w - 28) / 3; t1:SetWidth(x); t2:SetWidth(x) end)
    t1:SetWidth(330); t2:SetWidth(330)
    z.t1, z.t2, z.t3 = t1, t2, t3

    -- ficha
    local b = t1.cuerpo
    local icf = UI.Icon(b, 48); icf:SetPoint("TOPLEFT", 0, -2); UI.ClassIcon(icf.icon, select(2, UnitClass("player"))); z.claseIc = icf
    z.fNom = UI.Text(b, 15, { 1, 1, 1 }); z.fNom:SetPoint("TOPLEFT", icf, "TOPRIGHT", 10, -2)
    z.fSub = UI.Text(b, 11, C.dim, "body"); z.fSub:SetPoint("TOPLEFT", z.fNom, "BOTTOMLEFT", 0, -4)
    local y = -64
    local function Dato(etq)
        local e = UI.Text(b, 11, C.dim, "body"); e:SetPoint("TOPLEFT", 0, y); e:SetText(etq)
        local v = UI.Text(b, 13, C.text, "body"); v:SetPoint("TOPRIGHT", 0, y); v:SetJustifyH("RIGHT")
        y = y - 24
        return v
    end
    z.fGS = Dato("GearScore")
    z.gsBarra = UI.Barra(b, 100, 6); z.gsBarra:SetPoint("TOPLEFT", 0, y + 8); z.gsBarra:SetPoint("RIGHT", 0, 0); y = y - 8
    z.fELO = Dato("ELO de duelos")
    z.fDue = Dato("Duelos")
    z.fOro = Dato("Oro de la cuenta")
    z.fCol = Dato("Colección")
    z.fBiS = Dato("Mejor equipo (BiS)")
    local ver = UI.Button(b, "Ver mi GearScore", 140, 24, nil, function() W:Show("gearscore") end); ver:SetPoint("BOTTOMLEFT", 0, 0)
    local pj = UI.Button(b, "Mis personajes", 130, 24, nil, function() W:Show("personajes") end); pj:SetPoint("LEFT", ver, "RIGHT", 6, 0)

    -- comunidad
    b = t2.cuerpo
    z.cN = UI.Text(b, 30, { 0.4, 1, 0.55 }); z.cN:SetPoint("TOPLEFT", 0, -2)
    z.cS = UI.Text(b, 11, C.dim, "body"); z.cS:SetPoint("BOTTOMLEFT", z.cN, "BOTTOMRIGHT", 8, 4)
    z.cLista = {}
    for i = 1, 9 do
        local r = CreateFrame("Frame", nil, b); r:SetHeight(26); r:SetPoint("TOPLEFT", 0, -44 - (i - 1) * 27); r:SetPoint("RIGHT")
        r.ic = r:CreateTexture(nil, "ARTWORK"); r.ic:SetSize(18, 18); r.ic:SetPoint("LEFT", 0, 0)
        r.n = UI.Text(r, 12, C.text); r.n:SetPoint("LEFT", r.ic, "RIGHT", 6, 0); r.n:SetWidth(120)
        r.l = UI.Text(r, 11, C.dim, "body"); r.l:SetPoint("LEFT", r.n, "RIGHT", 6, 0); r.l:SetPoint("RIGHT"); r.l:SetHeight(14)
        z.cLista[i] = r
    end
    z.cVacio = UI.Vacio(b, "")
    local red = UI.Button(b, "Abrir la Red Wargames", 170, 24, "red", function() W:Show("red") end); red:SetPoint("BOTTOMLEFT", 0, 0)

    -- lo que viene
    b = t3.cuerpo
    local function Bloque(y0, titulo, icono)
        local ic = b:CreateTexture(nil, "ARTWORK"); ic:SetSize(26, 26); ic:SetPoint("TOPLEFT", 0, y0); ic:SetTexture(icono); ic:SetTexCoord(0.08, 0.92, 0.08, 0.92)
        local t = UI.Text(b, 10, C.dim); t:SetPoint("TOPLEFT", ic, "TOPRIGHT", 8, 0); t:SetText(strupper(titulo))
        local v = UI.Text(b, 13, { 1, 1, 1 }, "body"); v:SetPoint("TOPLEFT", t, "BOTTOMLEFT", 0, -3); v:SetPoint("RIGHT", b, "RIGHT", 0, 0); v:SetJustifyV("TOP")
        local s = UI.Text(b, 11, C.dim, "body"); s:SetPoint("TOPLEFT", v, "BOTTOMLEFT", 0, -3); s:SetPoint("RIGHT", b, "RIGHT", 0, 0); s:SetJustifyV("TOP")
        local boton = CreateFrame("Button", nil, b); boton:SetPoint("TOPLEFT", ic, "TOPLEFT", -4, 4); boton:SetPoint("RIGHT", b, "RIGHT"); boton:SetHeight(78)
        Libro.Brillo(boton, 0.10)
        return v, s, boton
    end
    local be, bn, bt
    z.eV, z.eS, be = Bloque(-2, "Próximo evento", "Interface\\Icons\\INV_Misc_PocketWatch_02")
    z.nV, z.nS, bn = Bloque(-96, "Último en el Tablón", "Interface\\Icons\\INV_Misc_Note_02")
    z.tV, z.tS, bt = Bloque(-190, "Arena", "Interface\\Icons\\INV_BannerPVP_02")
    be:SetScript("OnClick", function() W:Show("agenda") end)
    bn:SetScript("OnClick", function() W:Show("tablon") end)
    bt:SetScript("OnClick", function() W:Show("wargames") end)

    -- cinta del vigía
    local v = CreateFrame("Button", nil, z); v:SetPoint("BOTTOMLEFT", 18, 14); v:SetPoint("BOTTOMRIGHT", -18, 14); v:SetHeight(28)
    v:SetBackdrop({ bgFile = UI.WHITE, edgeFile = UI.WHITE, edgeSize = 1 })
    v.t = UI.Text(v, 12, C.text, "body"); v.t:SetPoint("CENTER")
    Libro.Brillo(v, 0.15)
    v:SetScript("OnClick", function() W:Show("versiones") end)
    z.vigia = v
end

function Libro.RefrescarInicio(z)
    if not z or not z.nombre then return end
    local yo = UnitName("player")
    local _, cls = UnitClass("player")
    z.nombre:SetText(W.ColorName(yo, cls))
    local g = GetGuildInfo("player")
    z.titulo:SetText(format("Nivel %d %s %s%s  ·  %s", UnitLevel("player"), UnitRace("player") or "", UnitClass("player") or "", g and ("  ·  <" .. g .. ">") or "",
        W.Fecha(time())))
    local d = date("*t")
    z.lema:SetText("«" .. LEMAS[(d.yday % #LEMAS) + 1] .. "»")

    -- ficha
    z.fNom:SetText(W.ColorName(yo, cls))
    z.fSub:SetText(format("Nivel %d  ·  %s", UnitLevel("player"), GetRealmName()))
    local mio = W.GearScore and W.GearScore.mio
    if mio and mio.gs then
        local T = W.GSTablas
        z.fGS:SetText((T and T.Hex(mio.gs) or "") .. mio.gs .. "|r")
        z.gsBarra:Set(mio.gs, 6000)
        if T then z.gsBarra:Color({ T.Calidad(mio.gs) }) end
    else z.fGS:SetText("|cff666666abre GearScore|r"); z.gsBarra:Set(0, 1) end
    local elo, pos, x = 1500, nil, nil
    if W.Fama then elo, pos, x = W.Fama:Mio() end
    z.fELO:SetText(format("|cffffd152%d|r%s", elo, pos and ("  |cff8a949e#" .. pos .. "|r") or ""))
    z.fDue:SetText(x and format("|cff55ff77%d|r - |cffff6655%d|r", x.v, x.d) or "|cff666666ninguno todavía|r")
    z.fOro:SetText(W.Personajes and W.Oro(W.Personajes.Total()) or "-")
    local monturas = GetNumCompanions("MOUNT")
    z.fCol:SetText(format("%d monturas · %d mascotas", monturas, GetNumCompanions("CRITTER")))
    local bis = WGSMedios and WGSMedios.BYKEY and WGSMedios.BYKEY.BiS
    local st = bis and bis.status and W.call(bis.status)
    z.fBiS:SetText(st and st ~= "" and st or "|cff666666-|r")

    -- comunidad
    local R = W.Red
    local gente = R and R:Gente() or {}
    table.sort(gente, function(a, b) return (a.t or 0) > (b.t or 0) end)
    z.cN:SetText(R and R:Conectados() or 0)
    z.cS:SetText(R and R:Activa() and "conectados en la Red Wargames" or "la Red está apagada")
    for i, r in ipairs(z.cLista) do
        local p = gente[i]
        if p then
            if not UI.ClassIcon(r.ic, p.clase) then r.ic:SetTexture("Interface\\Icons\\INV_Misc_QuestionMark"); r.ic:SetTexCoord(0, 1, 0, 1) end
            r.n:SetText(W.ColorName(p.nombre, p.clase))
            r.l:SetText((p.lema or "") ~= "" and p.lema or ((p.spec or "") .. ((p.hermandad or "") ~= "" and ("  <" .. p.hermandad .. ">") or "")))
            r:Show()
        else r:Hide() end
    end
    if #gente == 0 then
        z.cVacio:SetText(R and R:Activa() and "Aún no ha aparecido nadie.\nLa Red tarda un minuto en llenarse." or "Enciende la Red Wargames para ver\na la comunidad conectada.")
        z.cVacio:Show()
    else z.cVacio:Hide() end

    -- lo que viene
    local e = W.Agenda and W.Agenda:Proximo()
    if e then
        z.eV:SetText(e.titulo)
        z.eS:SetText(format("%s · convoca %s · %d apuntados%s", W.Fecha(e.t, true), e.org, W.Agenda.Inscritos(e), W.Agenda.Mio(e) and " · |cff55ff77vas|r" or ""))
    else z.eV:SetText("|cff8a949eNada convocado|r"); z.eS:SetText("Convoca un torneo, una banda o un evento.") end
    local n = W.Tablon and W.Tablon.Ultima()
    if n then
        z.nV:SetText(n.titulo)
        local sin = W.Tablon.SinLeer()
        z.nS:SetText(format("de %s, %s%s", n.autor, W.Hace(n.t), sin > 0 and ("  ·  |cffffd152" .. sin .. " sin leer|r") or ""))
    else z.nV:SetText("|cff8a949eSin noticias|r"); z.nS:SetText("Publica la primera en el Tablón.") end
    local TN = W.Torneo
    local tv = TN and TN:View()
    if tv then
        z.tV:SetText(tv.name or "Torneo")
        z.tS:SetText(TN:Status() or "")
    else
        local m = W.db.wargames
        z.tV:SetText(format("|cffeb382e%s|r %d - %d |cff6bd6ff%s|r", m.teamA.name, m.scoreA or 0, m.scoreB or 0, m.teamB.name))
        z.tS:SetText("Marcador por equipos · sin torneo en marcha")
    end

    -- vigía
    local pend = 0
    if R then for _, a in ipairs(R.CATALOGO) do local mia, v = R.MiVersion(a[1]), W.db.red.versiones[a[1]]; if mia and v and W.CompararVersion(v.v, mia) > 0 then pend = pend + 1 end end end
    local v = z.vigia
    if pend > 0 then
        v:SetBackdropColor(0.30, 0.06, 0.05, 0.9); v:SetBackdropBorderColor(0.86, 0.16, 0.12, 1)
        v.t:SetText(format("|TInterface\\RaidFrame\\ReadyCheck-NotReady:14|t  Hay %d addon%s de la comunidad con versión nueva. Clic para verlo en el Vigía de versiones.", pend, pend == 1 and "" or "s"))
    else
        v:SetBackdropColor(0.04, 0.12, 0.07, 0.85); v:SetBackdropBorderColor(0.20, 0.45, 0.28, 1)
        v.t:SetText("|TInterface\\RaidFrame\\ReadyCheck-Ready:14|t  Todos tus addons de la comunidad están al día con lo que se ha visto en la Red.")
    end
end
