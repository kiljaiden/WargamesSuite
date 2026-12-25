--[[
    Wargames Suite 7 - el Cuartel (ventana única de la suite)
    * Arriba, el estandarte: medallón con el orbe de la comunidad, el nombre y el pulso de la Red Wargames.
    * A la izquierda, la barra de mando: buscador y los capítulos con sus herramientas.
    * A la derecha, la herramienta abierta con su cabecera (título, descripción y botones del módulo).
    * Registro de herramientas con tres orígenes:
        wgs:<sección>   secciones de WGS (W:RegisterSection)
        pw:<módulo>     módulos de Medios (PW.RegisterModule)
        lib:<página>    páginas propias del Cuartel (Libro.Registrar): inicio y ajustes
    Se sigue llamando W.Libro para que los módulos y comandos de siempre abran lo suyo.
    Creado por Don Arequipa - Líder de la Comunidad Wargames.
]]
local W = WGS
local UI, Tema = W.UI, W.Tema
local PW = WGSMedios
local C = UI.C
local WHITE = UI.WHITE
local M = W.MEDIA

local Libro = { pages = {} }
W.Libro = Libro
local F
local actual
local AN, AL = 1280, 790          -- tamaño de la ventana
local LAT, CAB = 214, 104         -- ancho de la barra lateral y alto del estandarte

function W.call(f, ...) if type(f) == "function" then local ok, a = pcall(f, ...); if ok then return a end; geterrorhandler()(a) end end
local call = W.call
PW.call = call

-------------------------------------------------------------------------------
-- Capítulos
-------------------------------------------------------------------------------
Libro.CAPITULOS = {
    { key = "cuartel", name = "Cuartel", "lib:inicio" },
    { key = "comunidad", name = "Comunidad", "wgs:red", "wgs:tablon", "wgs:agenda", "wgs:reclutamiento", "wgs:versiones" },
    { key = "arena", name = "Arena", "wgs:wargames", "wgs:fama" },
    { key = "personaje", name = "Personaje", "wgs:gearscore", "pw:BiS", "wgs:personajes", "pw:Mount", "wgs:mascotas" },
    { key = "ajustes", name = "Ajustes", "lib:ajustes", "lib:acerca" },
}
local CAP_DE = {}
for _, c in ipairs(Libro.CAPITULOS) do for _, id in ipairs(c) do CAP_DE[id] = c end end
-- claves antiguas (6.x) que siguen abriendo algo
local ALIAS = { ["wgs:inicio"] = "lib:inicio", inicio = "lib:inicio", ["lib:aspecto"] = "lib:ajustes", ["lib:modulos"] = "lib:ajustes",
    ["pw:settings"] = "lib:ajustes", ["pw:home"] = "lib:inicio", ["pw:Anuncios"] = "wgs:reclutamiento",
    ["pw:media"] = "lib:ajustes", ["pw:library"] = "lib:ajustes" }

local propias = {}
function Libro.Registrar(p) propias[p.key] = p; return p end

local cache = {}
function Libro.Ficha(id)
    local t = cache[id]
    if t then return t end
    local src, key = id:match("^(%a+):(.+)$")
    local o
    if src == "wgs" then o = W.byKey[key]
        if o then t = { name = o.name, desc = o.desc, icon = o.icon, slash = o.slash and ("/wgs " .. o.slash), status = o.status } end
    elseif src == "pw" then o = PW.BYKEY[key]
        if o and o.key then
            t = { name = PW.ModuleName(o), desc = PW.ModuleDesc(o), icon = o.icon, status = o.status, mod = not o.core and o or nil }
        end
    elseif src == "lib" then o = propias[key]
        if o then t = { name = o.name, desc = o.desc, icon = o.icon, status = o.status } end
    end
    if not t then return nil end
    t.id, t.src, t.key, t.obj, t.cap = id, src, key, o, CAP_DE[id]
    cache[id] = t
    return t
end
function Libro.Disponible(t)
    if t.src == "pw" then return PW.Available(t.obj) end
    return true
end
function Libro.Lista(c)
    local out = {}
    for _, id in ipairs(c) do local t = Libro.Ficha(id); if t then out[#out + 1] = t end end
    return out
end

-------------------------------------------------------------------------------
-- Piezas propias
-------------------------------------------------------------------------------
local function Brillo(f, a, col)
    col = col or C.rune
    local hl = f:CreateTexture(nil, "HIGHLIGHT"); hl:SetTexture(UI.T.glow); hl:SetBlendMode("ADD"); hl:SetVertexColor(col[1], col[2], col[3], a or 0.35); hl:SetAllPoints()
    return hl
end
local function Txt(p, size, col, kind, flags) return UI.Text(p, size, col, kind, flags) end
local function Caja(f, color, borde)
    f:SetBackdrop({ bgFile = WHITE, edgeFile = WHITE, edgeSize = 1 })
    color, borde = color or { 0.05, 0.055, 0.07, 0.95 }, borde or { 0.20, 0.23, 0.29, 1 }
    f:SetBackdropColor(color[1], color[2], color[3], color[4] or 1); f:SetBackdropBorderColor(borde[1], borde[2], borde[3], borde[4] or 1)
end
local function Degradado(p, layer, dir, r, g, b, a1, a2)
    local t = p:CreateTexture(nil, layer or "ARTWORK"); t:SetTexture(WHITE)
    t:SetGradientAlpha(dir or "VERTICAL", r, g, b, a1 or 0, r, g, b, a2 or 0)
    return t
end
Libro.Brillo, Libro.Txt, Libro.Caja, Libro.Degradado = Brillo, Txt, Caja, Degradado

-- recuadro con título centrado (lo usan Inicio y Ajustes)
function Libro.Recuadro(p, titulo) return UI.Tarjeta(p, titulo) end

-------------------------------------------------------------------------------
-- Estandarte (cabecera) y pulso
-------------------------------------------------------------------------------
local function CrearEstandarte()
    local e = CreateFrame("Frame", nil, F); e:SetPoint("TOPLEFT", 4, -4); e:SetPoint("TOPRIGHT", -4, -4); e:SetHeight(CAB)
    F.cab = e
    local fondo = e:CreateTexture(nil, "BACKGROUND"); fondo:SetTexture(M .. "Estandarte"); fondo:SetAllPoints()
    local sombra = Degradado(e, "BORDER", "VERTICAL", 0, 0, 0, 0.75, 0); sombra:SetPoint("BOTTOMLEFT"); sombra:SetPoint("BOTTOMRIGHT"); sombra:SetHeight(30)
    local filo = e:CreateTexture(nil, "ARTWORK"); filo:SetTexture(M .. "Filo"); filo:SetPoint("BOTTOMLEFT", 0, -6); filo:SetPoint("BOTTOMRIGHT", 0, -6); filo:SetHeight(14)
    e:EnableMouse(true); e:RegisterForDrag("LeftButton")
    e:SetScript("OnDragStart", function() F:StartMoving() end)
    e:SetScript("OnDragStop", function()
        F:StopMovingOrSizing()
        local p, _, rp, x, y = F:GetPoint(1)
        W.db.window.point = { p, rp, math.floor(x + 0.5), math.floor(y + 0.5) }
    end)

    -- medallón: aro de acero con el orbe; sobresale por arriba a la izquierda
    local med = CreateFrame("Frame", nil, F); med:SetSize(150, 150); med:SetPoint("TOPLEFT", -26, 28); med:SetFrameLevel(e:GetFrameLevel() + 20)
    local aura = med:CreateTexture(nil, "BACKGROUND"); aura:SetTexture(UI.T.glow); aura:SetBlendMode("ADD"); aura:SetVertexColor(0.86, 0.16, 0.12, 0.55)
    aura:SetPoint("CENTER"); aura:SetSize(170, 170)
    local orb = med:CreateTexture(nil, "ARTWORK"); orb:SetTexture(M .. "LogoOrbe"); orb:SetSize(96, 96); orb:SetPoint("CENTER")
    local aro = med:CreateTexture(nil, "OVERLAY"); aro:SetTexture(M .. "Medallon"); aro:SetAllPoints()
    -- el aura late despacio
    local ag = aura:CreateAnimationGroup(); ag:SetLooping("BOUNCE")
    local an = ag:CreateAnimation("Alpha"); an:SetChange(-0.35); an:SetDuration(2.4); an:SetSmoothing("IN_OUT"); ag:Play()
    med:EnableMouse(true)
    med:SetScript("OnMouseUp", function() Libro.Abrir("lib:inicio") end)
    UI.Tooltip(med, "Comunidad Wargames", "Volver a la portada del Cuartel.")

    local t = Txt(e, 30, { 1, 1, 1 }); t:SetPoint("TOPLEFT", 132, -20); t:SetText("WARGAMES |cffdc2a1fSUITE|r")
    t:SetShadowOffset(2, -2); t:SetShadowColor(0, 0, 0, 1)
    local s = Txt(e, 12, C.rune); s:SetPoint("TOPLEFT", t, "BOTTOMLEFT", 2, -4); s:SetText("C U A R T E L   D E   L A   C O M U N I D A D")
    local v = Txt(e, 10, C.dim, "body"); v:SetPoint("LEFT", s, "RIGHT", 12, 0); v:SetText("v" .. W.VERSION)

    -- pulso: quién eres y cuánta gente hay en la Red
    local p = CreateFrame("Frame", nil, e); p:SetSize(470, 58); p:SetPoint("RIGHT", -52, -4)
    F.pulso = p
    local function Ficha(x, w, icono)
        local f = CreateFrame("Button", nil, p); f:SetSize(w, 50); f:SetPoint("LEFT", x, 0)
        Caja(f, { 0.02, 0.025, 0.035, 0.72 }, { 0.24, 0.27, 0.33, 0.9 })
        f.ic = f:CreateTexture(nil, "ARTWORK"); f.ic:SetSize(30, 30); f.ic:SetPoint("LEFT", 9, 0)
        if icono then f.ic:SetTexture(icono); f.ic:SetTexCoord(0.08, 0.92, 0.08, 0.92) end
        f.a = Txt(f, 14, { 1, 1, 1 }); f.a:SetPoint("TOPLEFT", f.ic, "TOPRIGHT", 8, 0); f.a:SetPoint("RIGHT", -6, 0)
        f.b = Txt(f, 10, C.dim, "body"); f.b:SetPoint("BOTTOMLEFT", f.ic, "BOTTOMRIGHT", 8, 0); f.b:SetPoint("RIGHT", -6, 0)
        Brillo(f, 0.18)
        return f
    end
    p.yo = Ficha(0, 190)
    UI.ClassIcon(p.yo.ic, select(2, UnitClass("player")))
    p.yo:SetScript("OnClick", function() Libro.Abrir("wgs:gearscore") end)
    p.red = Ficha(196, 132, "Interface\\Icons\\INV_Misc_GroupNeedMore")
    p.red:SetScript("OnClick", function() Libro.Abrir("wgs:red") end)
    p.red.dot = p.red:CreateTexture(nil, "OVERLAY"); p.red.dot:SetTexture(UI.T.glow); p.red.dot:SetBlendMode("ADD"); p.red.dot:SetSize(18, 18)
    p.red.dot:SetPoint("CENTER", p.red.ic, "TOPRIGHT", -2, -2)
    local dg = p.red.dot:CreateAnimationGroup(); dg:SetLooping("BOUNCE")
    local da = dg:CreateAnimation("Alpha"); da:SetChange(-0.8); da:SetDuration(0.9); dg:Play()
    p.fama = Ficha(334, 136, "Interface\\Icons\\Achievement_Arena_2v2_7")
    p.fama:SetScript("OnClick", function() Libro.Abrir("wgs:fama") end)

    local x = CreateFrame("Button", nil, e); x:SetSize(30, 30); x:SetPoint("TOPRIGHT", -10, -10)
    Caja(x, { 0.30, 0.05, 0.04, 0.95 }, { 0.62, 0.18, 0.14, 1 })
    local xt = Txt(x, 14, { 1, 0.85, 0.8 }); xt:SetPoint("CENTER", 1, 0); xt:SetText("X"); Brillo(x, 0.5, { 1, 0.4, 0.3 })
    x:SetScript("OnClick", function() F:Hide() end)
end

function Libro.Estado()
    if not F then return end
    local p = F.pulso
    local _, cls = UnitClass("player")
    local mio = W.GearScore and W.GearScore.mio
    local gs = mio and mio.gs
    p.yo.a:SetText(W.ColorName(UnitName("player"), cls))
    p.yo.b:SetText(format("Nivel %d  ·  GS %s", UnitLevel("player"), gs and (W.GSTablas and W.GSTablas.Hex(gs) or "") .. gs .. "|r" or "-"))
    local n = W.Red and W.Red:Conectados() or 0
    p.red.a:SetText(tostring(n))
    p.red.b:SetText(W.Red and W.Red:Activa() and "en la Red" or "Red apagada")
    if W.Red and W.Red:Activa() then p.red.dot:SetVertexColor(0.3, 1, 0.45, 0.9) else p.red.dot:SetVertexColor(1, 0.3, 0.25, 0.9) end
    local elo, pos = 1500, nil
    if W.Fama then elo, pos = W.Fama:Mio() end
    p.fama.a:SetText("|cffffd152" .. elo .. "|r")
    p.fama.b:SetText(pos and ("puesto " .. pos .. " en duelos") or "ELO de duelos")
end

-------------------------------------------------------------------------------
-- Barra lateral
-------------------------------------------------------------------------------
local function Entrada(lat, t)
    local b = CreateFrame("Button", nil, lat.lista); b:SetHeight(30)
    b.sel = b:CreateTexture(nil, "BACKGROUND"); b.sel:SetTexture(M .. "Seleccion"); b.sel:SetAllPoints(); b.sel:Hide()
    b.barra = UI.Tex(b, "ARTWORK", C.red); b.barra:SetWidth(3); b.barra:SetPoint("TOPLEFT"); b.barra:SetPoint("BOTTOMLEFT"); b.barra:Hide()
    b.ic = b:CreateTexture(nil, "ARTWORK"); b.ic:SetSize(20, 20); b.ic:SetPoint("LEFT", 14, 0); b.ic:SetTexCoord(0.08, 0.92, 0.08, 0.92)
    b.ic:SetTexture(t.icon)
    b.t = Txt(b, 12, C.text); b.t:SetPoint("LEFT", b.ic, "RIGHT", 9, 0); b.t:SetPoint("RIGHT", -24, 0); b.t:SetText(t.name)
    b.n = Txt(b, 10, C.rune, "body"); b.n:SetPoint("RIGHT", -8, 0)
    Brillo(b, 0.14)
    b:SetScript("OnClick", function() PlaySound("igMainMenuOptionCheckBoxOn"); Libro.Abrir(t.id) end)
    b:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT"); GameTooltip:AddLine(t.name, 1, 1, 1); GameTooltip:AddLine(t.desc or "", 0.8, 0.84, 0.9, true)
        if t.slash then GameTooltip:AddLine(t.slash, 0.42, 0.84, 1) end
        local st = t.status and call(t.status)
        if st and st ~= "" then GameTooltip:AddLine(st, 1, 0.82, 0.3, true) end
        GameTooltip:Show()
    end)
    b:SetScript("OnLeave", function() GameTooltip:Hide() end)
    b.ficha = t
    return b
end

local function PintarLateral()
    local lat = F.lat
    local q = strtrim(lat.buscar:GetText() or ""):lower()
    local y = 0
    for _, h in ipairs(lat.cabs) do h:Hide() end
    for _, b in pairs(lat.entradas) do b:Hide() end
    for ci, c in ipairs(Libro.CAPITULOS) do
        local lista = {}
        for _, t in ipairs(Libro.Lista(c)) do
            if q == "" or t.name:lower():find(q, 1, true) or (t.desc or ""):lower():find(q, 1, true) then lista[#lista + 1] = t end
        end
        if #lista > 0 then
            local h = lat.cabs[ci]
            if not h then
                h = CreateFrame("Frame", nil, lat.lista); h:SetHeight(24)
                h.t = Txt(h, 10, { 0.55, 0.60, 0.68 }); h.t:SetPoint("BOTTOMLEFT", 14, 4)
                h.l = UI.Tex(h, "ARTWORK", { 0.24, 0.27, 0.33 }, 0.8); h.l:SetHeight(1); h.l:SetPoint("LEFT", h.t, "RIGHT", 8, 0); h.l:SetPoint("RIGHT", -12, 0)
                lat.cabs[ci] = h
            end
            h.t:SetText(strupper(c.name))
            h:ClearAllPoints(); h:SetPoint("TOPLEFT", 0, -y); h:SetPoint("RIGHT"); h:Show()
            y = y + 24
            for _, t in ipairs(lista) do
                local b = lat.entradas[t.id]
                if not b then b = Entrada(lat, t); lat.entradas[t.id] = b end
                b:ClearAllPoints(); b:SetPoint("TOPLEFT", 0, -y); b:SetPoint("RIGHT"); b:Show()
                local on = t.id == actual
                if on then b.sel:Show(); b.barra:Show(); b.t:SetTextColor(1, 1, 1) else b.sel:Hide(); b.barra:Hide(); b.t:SetTextColor(C.text[1], C.text[2], C.text[3]) end
                local ok = Libro.Disponible(t)
                b.ic:SetDesaturated(not ok); b:SetAlpha(ok and 1 or 0.55)
                local badge = t.obj and t.obj.badge and call(t.obj.badge)
                b.n:SetText(badge and badge ~= 0 and tostring(badge) or "")
                y = y + 30
            end
        end
    end
    lat.primera = nil
    for _, c in ipairs(Libro.CAPITULOS) do
        for _, id in ipairs(c) do local b = lat.entradas[id]; if b and b:IsShown() and not lat.primera then lat.primera = id end end
    end
end
Libro.PintarLateral = function() if F and F:IsShown() then PintarLateral() end end

local function CrearLateral()
    local lat = CreateFrame("Frame", nil, F); lat:SetPoint("TOPLEFT", 4, -(CAB + 10)); lat:SetPoint("BOTTOMLEFT", 4, 4); lat:SetWidth(LAT)
    F.lat = lat
    lat.cabs, lat.entradas = {}, {}
    local fondo = lat:CreateTexture(nil, "BACKGROUND"); fondo:SetTexture(M .. "Lateral"); fondo:SetAllPoints()
    local borde = UI.Tex(lat, "BORDER", { 0.24, 0.27, 0.33 }, 0.9); borde:SetWidth(1); borde:SetPoint("TOPRIGHT"); borde:SetPoint("BOTTOMRIGHT")

    local s = CreateFrame("EditBox", nil, lat); s:SetPoint("TOPLEFT", 12, -12); s:SetPoint("TOPRIGHT", -12, -12); s:SetHeight(26)
    Caja(s, { 0.02, 0.025, 0.035, 0.9 }, { 0.24, 0.27, 0.33, 1 })
    s:SetAutoFocus(false); s:SetFont(UI.BODY, 13, ""); s:SetTextColor(C.text[1], C.text[2], C.text[3]); s:SetTextInsets(24, 6, 0, 0)
    local lu = s:CreateTexture(nil, "OVERLAY"); lu:SetTexture("Interface\\Common\\UI-Searchbox-Icon"); lu:SetSize(14, 14); lu:SetPoint("LEFT", 6, -1)
    local ph = Txt(s, 12, C.dim, "body"); ph:SetPoint("LEFT", 24, 0); ph:SetText("Buscar herramienta...")
    s:SetScript("OnTextChanged", function(self) if self:GetText() == "" then ph:Show() else ph:Hide() end PintarLateral() end)
    s:SetScript("OnEnterPressed", function(self) self:ClearFocus(); if lat.primera then Libro.Abrir(lat.primera) end end)
    s:SetScript("OnEscapePressed", function(self) self:SetText(""); self:ClearFocus() end)
    s:SetScript("OnEditFocusGained", function(self) self:SetBackdropBorderColor(C.rune[1], C.rune[2], C.rune[3], 1) end)
    s:SetScript("OnEditFocusLost", function(self) self:SetBackdropBorderColor(0.24, 0.27, 0.33, 1) end)
    lat.buscar = s

    lat.lista = CreateFrame("Frame", nil, lat); lat.lista:SetPoint("TOPLEFT", 0, -44); lat.lista:SetPoint("BOTTOMRIGHT", -1, 58)

    -- pie con la dedicatoria
    local pie = CreateFrame("Frame", nil, lat); pie:SetPoint("BOTTOMLEFT"); pie:SetPoint("BOTTOMRIGHT", -1, 0); pie:SetHeight(56)
    local l = UI.Tex(pie, "ARTWORK", C.red, 0.6); l:SetHeight(1); l:SetPoint("TOPLEFT", 14, 0); l:SetPoint("TOPRIGHT", -14, 0)
    local a = Txt(pie, 10, C.dim, "body"); a:SetPoint("TOP", 0, -9); a:SetWidth(LAT - 20); a:SetJustifyH("CENTER")
    a:SetText("Creado por |cffffffffDon Arequipa|r\nLíder de la Comunidad Wargames")
    local v = Txt(pie, 9, { 0.42, 0.84, 1 }, "body"); v:SetPoint("BOTTOM", 0, 6); v:SetText("Wargames Suite " .. W.VERSION)
end

-------------------------------------------------------------------------------
-- Zona de contenido
-------------------------------------------------------------------------------
function Libro.Cabecera(titulo, desc, reserva)
    local h = F.titulo
    h.t:SetText(titulo or "")
    local w = (F.hoja:GetWidth() or 900) - 30 - (reserva or 0) - h.t:GetStringWidth()
    if w < 120 then h.d:Hide() else h.d:SetWidth(w); h.d:SetText(desc or ""); h.d:Show() end
end
local function Ocultar()
    for _, p in pairs(Libro.pages) do p:Hide() end
    if F.apagada then F.apagada:Hide() end
    if F.inicio then F.inicio:Hide() end
end

local function PintarApagada(t)
    local o = F.apagada
    if not o then
        o = UI.Tarjeta(F.hoja, "Esta herramienta está apagada"); o:SetSize(560, 200); o:SetPoint("CENTER", 0, 30)
        F.apagada = o
        o.s = Txt(o.cuerpo, 13, C.text, "body"); o.s:SetPoint("TOPLEFT", 10, -10); o.s:SetPoint("RIGHT", -10, 0); o.s:SetJustifyH("CENTER")
        o.b = UI.Button(o.cuerpo, "", 200, 28, "red"); o.b:SetPoint("BOTTOMRIGHT", o.cuerpo, "BOTTOM", -5, 12)
        local rl = UI.Button(o.cuerpo, "Recargar la interfaz", 180, 28, nil, ReloadUI); rl:SetPoint("BOTTOMLEFT", o.cuerpo, "BOTTOM", 5, 12)
    end
    local m = t.mod
    local function paint()
        if m.failed then o.s:SetText("Dio un error al cargar. Mira el error de Lua o apágala para que no vuelva a intentarlo.")
        elseif PW.IsEnabled(m.key) then o.s:SetText("Encendida: estará lista en cuanto recargues la interfaz.")
        else o.s:SetText("No se carga, así que no gasta memoria. Enciéndela y recarga la interfaz para usarla.") end
        o.b:SetLabel(PW.IsEnabled(m.key) and "Apagar" or "Encender")
    end
    o.b:SetScript("OnClick", function() PW.SetEnabled(m.key, not PW.IsEnabled(m.key)); paint() end)
    paint()
    o:Show()
end

function Libro.Abrir(id)
    if not F then Libro.Crear() end
    if not F:IsShown() then F:Show() end
    id = id or W.db.window.last or "lib:inicio"
    if not id:find(":", 1, true) and id ~= "inicio" then id = "wgs:" .. id end
    id = ALIAS[id] or id
    local t = Libro.Ficha(id)
    if not t then id = "lib:inicio"; t = Libro.Ficha(id) end
    Ocultar()
    actual = id
    W.db.window.last = id
    if id == "lib:inicio" then
        F.titulo:Hide()
        if not F.inicio then
            F.inicio = CreateFrame("Frame", nil, F.zona); F.inicio:SetAllPoints()
            call(Libro.ConstruirInicio, F.inicio)
        end
        F.inicio:Show(); call(Libro.RefrescarInicio, F.inicio)
        PintarLateral(); Libro.Estado()
        return
    end
    F.titulo:Show()
    PintarLateral(); Libro.Estado()
    if not Libro.Disponible(t) then Libro.Cabecera(t.name, t.desc); PintarApagada(t) return end
    local p = Libro.pages[t.key]
    if not p then
        p = CreateFrame("Frame", nil, F.hoja); p:SetPoint("TOPLEFT", 0, -54); p:SetPoint("BOTTOMRIGHT")
        Libro.pages[t.key] = p
        call(t.obj.build, p)
    end
    Libro.Cabecera(t.name, t.desc, p.reserva)
    F.titulo.ic:SetTexture(t.icon)
    p:Show()
    if t.obj.refresh then call(t.obj.refresh, p) end
end

function Libro.Actual() return actual end
function Libro.EsVisible() return F and F:IsShown() end
function Libro.RefrescarLado()
    if not Libro.EsVisible() then return end
    Libro.Estado(); PintarLateral()
end

-------------------------------------------------------------------------------
-- Ventana
-------------------------------------------------------------------------------
function Libro.Escala()
    if not F then return end
    local cabe = math.min(1, UIParent:GetHeight() / (AL + 60), UIParent:GetWidth() / (AN + 40))
    F:SetScale(cabe * (W.db.window.scale or 1))
end
function Libro.Centrar() W.db.window.point = nil; if F then F:ClearAllPoints(); F:SetPoint("CENTER", 0, 10) end end

function Libro.Crear()
    F = CreateFrame("Frame", "WGSLibro", UIParent)
    Libro.F = F
    F.pages = Libro.pages
    F:SetSize(AN, AL); F:SetFrameStrata("HIGH"); F:SetFrameLevel(4); F:SetToplevel(true); F:SetClampedToScreen(true)
    F:SetClampRectInsets(30, -4, -30, 4)
    F:EnableMouse(true); F:SetMovable(true); F:Hide()
    tinsert(UISpecialFrames, "WGSLibro")
    F:SetBackdrop({ bgFile = M .. "Fondo", tile = true, tileSize = 256, edgeFile = M .. "Borde", edgeSize = 16, insets = { left = 4, right = 4, top = 4, bottom = 4 } })
    F:SetBackdropColor(1, 1, 1, 0.99); F:SetBackdropBorderColor(1, 1, 1, 1)
    local vi = F:CreateTexture(nil, "BORDER"); vi:SetTexture(M .. "Vineta"); vi:SetPoint("TOPLEFT", 4, -4); vi:SetPoint("BOTTOMRIGHT", -4, 4); vi:SetAlpha(0.9)
    local pt = W.db.window.point
    if pt then F:SetPoint(pt[1], UIParent, pt[2], pt[3], pt[4]) else F:SetPoint("CENTER", 0, 10) end
    Libro.Escala()

    CrearEstandarte()
    CrearLateral()

    -- zona de la derecha
    F.zona = CreateFrame("Frame", nil, F); F.zona:SetPoint("TOPLEFT", LAT + 4, -(CAB + 10)); F.zona:SetPoint("BOTTOMRIGHT", -4, 4)
    F.hoja = CreateFrame("Frame", nil, F.zona); F.hoja:SetPoint("TOPLEFT", 22, -14); F.hoja:SetPoint("BOTTOMRIGHT", -20, 16)
    F.content = F.hoja
    local h = CreateFrame("Frame", nil, F.hoja); h:SetPoint("TOPLEFT"); h:SetPoint("TOPRIGHT"); h:SetHeight(46)
    F.titulo = h
    h.ic = h:CreateTexture(nil, "ARTWORK"); h.ic:SetSize(34, 34); h.ic:SetPoint("LEFT", 0, 2); h.ic:SetTexCoord(0.08, 0.92, 0.08, 0.92)
    local icb = CreateFrame("Frame", nil, h); icb:SetPoint("TOPLEFT", h.ic, -2, 2); icb:SetPoint("BOTTOMRIGHT", h.ic, 2, -2)
    icb:SetBackdrop({ edgeFile = WHITE, edgeSize = 1 }); icb:SetBackdropBorderColor(0.42, 0.84, 1, 0.55)
    h.t = Txt(h, 20, { 1, 1, 1 }); h.t:SetPoint("LEFT", h.ic, "RIGHT", 12, 1)
    h.d = Txt(h, 12, C.dim, "body"); h.d:SetPoint("LEFT", h.t, "RIGHT", 14, -1); h.d:SetHeight(30); h.d:SetJustifyV("MIDDLE")
    local l = h:CreateTexture(nil, "ARTWORK"); l:SetTexture(M .. "Filo"); l:SetHeight(10); l:SetPoint("BOTTOMLEFT", 0, -8); l:SetPoint("BOTTOMRIGHT", 0, -8); l:SetAlpha(0.8)

    F:SetScript("OnShow", function() PlaySound("igCharacterInfoOpen"); Libro.Estado() end)
    F:SetScript("OnHide", function() PlaySound("igCharacterInfoClose") end)
    -- refresco suave de lo que está a la vista (solo corre con el Cuartel abierto)
    F:SetScript("OnUpdate", function(self, el)
        self.acc = (self.acc or 0) + el
        if self.acc < 1 then return end
        self.acc = 0
        self.n = (self.n or 0) + 1
        if self.n % 5 == 0 then Libro.Estado() end
        if actual == "lib:inicio" then if self.n % 3 == 0 then call(Libro.RefrescarInicio, F.inicio) end return end
        local t = Libro.Ficha(actual or "")
        local p = t and Libro.pages[t.key]
        if p and p:IsShown() and t.obj.tick then call(t.obj.tick, p) end
    end)
end
