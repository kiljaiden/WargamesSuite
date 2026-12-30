if WargamesSuiteLite.reposo then return end --[[
    Wargames Suite 7 - piezas de interfaz
    Identidad del logo de la comunidad: aro de acero, orbe rojo y runas azules sobre pizarra oscura.
    Piezas: WGS.UI.Panel, Text, Button, Check, Edit, MultiEdit, Dropdown, Slider, Header, Tabs, Icon, Tooltip,
    y en la 7.0 Tarjeta, Lista (con desplazamiento), Barra, Vacio.
]]
local W = WGS
local UI = {}
W.UI = UI
local Tema = W.Tema

local M = W.MEDIA
local WHITE = "Interface\\Buttons\\WHITE8X8"
UI.WHITE = WHITE
UI.T = {
    bg = M .. "Fondo", edge = M .. "Borde", header = M .. "Cabecera", bar = M .. "Barra", red = M .. "Boton",
    steel = M .. "BotonAcero", glow = M .. "Brillo", divider = M .. "Divisor", logo = M .. "Logo", logoBig = M .. "LogoGrande",
    orb = M .. "LogoIcono", ring = M .. "Aro", down = "Interface\\Buttons\\Arrow-Down-Up",
}
local T = UI.T
UI.FONT, UI.BODY = "Fonts\\FRIZQT__.TTF", "Fonts\\ARIALN.TTF"

-- colores (r, g, b)
UI.C = {
    text = { 0.90, 0.92, 0.95 }, dim = { 0.58, 0.62, 0.70 }, title = { 0.86, 0.90, 0.96 },
    rune = { 0.42, 0.84, 1 }, red = { 0.90, 0.22, 0.18 }, steel = { 0.47, 0.52, 0.60 },
    good = { 0.40, 0.90, 0.50 }, warn = { 1, 0.80, 0.30 }, bad = { 1, 0.40, 0.38 },
    panel = { 0.075, 0.085, 0.105 }, sunk = { 0.035, 0.04, 0.05 },
}
local C = UI.C
function UI.Hex(c) return format("|cff%02x%02x%02x", c[1] * 255, c[2] * 255, c[3] * 255) end

-------------------------------------------------------------------------------
-- Fondos
-------------------------------------------------------------------------------
-- marco de ventana: pizarra con aro de acero y filo rúnico
function UI.Frame(f)
    local plano = T.bg == WHITE
    local e = plano and 1 or 4
    f:SetBackdrop({ bgFile = T.bg, tile = not plano and not Tema.light, tileSize = 256, edgeFile = T.edge, edgeSize = plano and 1 or 16,
        insets = { left = e, right = e, top = e, bottom = e } })
    if plano then
        f:SetBackdropColor(0.055, 0.06, 0.075, 0.97); f:SetBackdropBorderColor(C.steel[1], C.steel[2], C.steel[3], 1)
    else f:SetBackdropColor(1, 1, 1, 0.98); f:SetBackdropBorderColor(1, 1, 1, 1) end
    return f
end
-- tarjeta o recuadro: plano oscuro con borde de 1 px
function UI.Panel(f, bg, border)
    bg, border = bg or C.panel, border or { 0.20, 0.23, 0.28 }
    f:SetBackdrop({ bgFile = WHITE, edgeFile = WHITE, edgeSize = 1 })
    Tema.Marco(f, "oscuro")
    f:SetBackdropColor(bg[1], bg[2], bg[3], bg[4] or 0.95)
    f:SetBackdropBorderColor(border[1], border[2], border[3], border[4] or 1)
    return f
end
function UI.Tex(p, layer, col, a)
    local t = p:CreateTexture(nil, layer or "ARTWORK"); t:SetTexture(WHITE)
    Tema.Textura(t, "oscuro")
    t:SetVertexColor(col[1], col[2], col[3], a or col[4] or 1)
    return t
end

-------------------------------------------------------------------------------
-- Texto
-------------------------------------------------------------------------------
-- kind: "title" (Friz) o "body" (Arial Narrow)
function UI.Text(p, size, col, kind, flags)
    local t = p:CreateFontString(nil, "OVERLAY")
    t:SetFont(kind == "body" and UI.BODY or UI.FONT, size or 12, flags or "")
    col = col or C.text
    t:SetShadowOffset(1, -1); t:SetShadowColor(0, 0, 0, 0.9)
    if not flags or flags == "" then Tema.Texto(t, "oscuro") end     -- con contorno va sobre iconos: no se traduce
    t:SetTextColor(col[1], col[2], col[3], col[4] or 1)
    t:SetJustifyH("LEFT")
    return t
end

function UI.Tooltip(owner, title, body)
    owner:HookScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        GameTooltip:AddLine(type(title) == "function" and title() or title, W.RUNE[1], W.RUNE[2], W.RUNE[3])
        local b = type(body) == "function" and body() or body
        if b then GameTooltip:AddLine(b, 0.9, 0.9, 0.9, true) end
        GameTooltip:Show()
    end)
    owner:HookScript("OnLeave", function() GameTooltip:Hide() end)
end

-- título de sección con divisor rúnico
function UI.Header(p, text, size)
    local t = UI.Text(p, size or 13, C.title)
    t:SetText(text)
    local line = p:CreateTexture(nil, "ARTWORK"); line:SetTexture(T.divider)
    line:SetHeight(12); line:SetPoint("LEFT", t, "RIGHT", 8, -1); line:SetPoint("RIGHT", p, "RIGHT", -12, 0)
    t.line = line
    return t
end

-------------------------------------------------------------------------------
-- Botones: "red" (principal, como el orbe), normal (acero), "danger"
-------------------------------------------------------------------------------
function UI.SkinButton(b, kind)
    if T.steel == WHITE then
        b:SetBackdrop({ bgFile = WHITE, edgeFile = WHITE, edgeSize = 1 })
        if kind == "red" then b:SetBackdropColor(0.40, 0.28, 0.06, 1) elseif kind == "danger" then b:SetBackdropColor(0.32, 0.07, 0.06, 1)
        else b:SetBackdropColor(0.12, 0.13, 0.16, 1) end
        b:SetBackdropBorderColor(C.steel[1], C.steel[2], C.steel[3], 1)
        return
    end
    b:SetBackdrop({ bgFile = (kind == "red" or kind == "danger") and T.red or T.steel, edgeFile = T.edge, edgeSize = 8,
        insets = { left = 2, right = 2, top = 2, bottom = 2 } })
    local k = kind == "danger" and 0.65 or 1
    b:SetBackdropColor(k, k, k, 1); b:SetBackdropBorderColor(1, 1, 1, 1)
end
function UI.Button(p, label, w, h, kind, onClick)
    local b = CreateFrame("Button", nil, p)
    b:SetSize(w or 120, h or 24)
    UI.SkinButton(b, kind)
    b.t = Tema.Crudo(UI.Text, b, 11, Tema.light and { 1, 0.90, 0.66 } or { 1, 1, 1 }); b.t:SetPoint("CENTER", 0, 0); b.t:SetJustifyH("CENTER"); b.t:SetText(label or "")
    local hl = b:CreateTexture(nil, "HIGHLIGHT"); hl:SetTexture(T.glow); hl:SetBlendMode("ADD")
    hl:SetVertexColor(C.rune[1], C.rune[2], C.rune[3], 0.35); hl:SetPoint("TOPLEFT", 2, -2); hl:SetPoint("BOTTOMRIGHT", -2, 2)
    b:SetScript("OnMouseDown", function(self) if self:IsEnabled() then self.t:SetPoint("CENTER", 1, -1) end end)
    b:SetScript("OnMouseUp", function(self) self.t:SetPoint("CENTER", 0, 0) end)
    b:SetScript("OnDisable", function(self) self.t:SetAlpha(0.4) end)
    b:SetScript("OnEnable", function(self) self.t:SetAlpha(1) end)
    b.SetLabel = function(self, s) self.t:SetText(s) end
    if onClick then b:SetScript("OnClick", onClick) end
    return b
end

-------------------------------------------------------------------------------
-- Casilla
-------------------------------------------------------------------------------
function UI.Check(p, label, get, set, tip)
    local cb = CreateFrame("Button", nil, p); cb:SetHeight(18)
    local box = CreateFrame("Frame", nil, cb); box:SetSize(14, 14); box:SetPoint("LEFT")
    UI.Panel(box, C.sunk, C.steel)
    local m = UI.Tex(box, "ARTWORK", C.rune); m:SetPoint("TOPLEFT", 3, -3); m:SetPoint("BOTTOMRIGHT", -3, 3)
    cb.label = UI.Text(cb, 12, C.text, "body"); cb.label:SetPoint("LEFT", box, "RIGHT", 6, 0); cb.label:SetText(label)
    cb:SetWidth(cb.label:GetStringWidth() + 26)
    local function upd() if get() then m:Show() else m:Hide() end end
    cb:SetScript("OnClick", function() set(not get()); upd() end)
    cb:SetScript("OnEnter", function() box:SetBackdropBorderColor(C.rune[1], C.rune[2], C.rune[3], 1) end)
    cb:SetScript("OnLeave", function() box:SetBackdropBorderColor(C.steel[1], C.steel[2], C.steel[3], 1) end)
    if tip then UI.Tooltip(cb, label, tip) end
    cb.Update = upd; upd()
    return cb
end

-------------------------------------------------------------------------------
-- Cajas de texto
-------------------------------------------------------------------------------
function UI.Edit(p, w, h, numeric)
    local e = CreateFrame("EditBox", nil, p)
    e:SetSize(w or 140, h or 22)
    UI.Panel(e, C.sunk, { 0.25, 0.28, 0.34 })
    e:SetFont(UI.BODY, 13, ""); e:SetTextColor(C.text[1], C.text[2], C.text[3])
    e:SetTextInsets(6, 6, 0, 0); e:SetAutoFocus(false)
    if numeric then e:SetNumeric(true) end
    e:SetScript("OnEscapePressed", function(self) self:ClearFocus() end)
    e:SetScript("OnEnterPressed", function(self) self:ClearFocus() end)
    e:SetScript("OnEditFocusGained", function(self) self:SetBackdropBorderColor(C.rune[1], C.rune[2], C.rune[3], 1) end)
    e:SetScript("OnEditFocusLost", function(self) self:SetBackdropBorderColor(0.25, 0.28, 0.34, 1) end)
    return e
end

-- caja de varias líneas con desplazamiento; box.edit es el EditBox
function UI.MultiEdit(p, readOnly)
    local box = CreateFrame("Frame", nil, p)
    UI.Panel(box, C.sunk, { 0.25, 0.28, 0.34 })
    local sf = CreateFrame("ScrollFrame", nil, box)
    sf:SetPoint("TOPLEFT", 8, -8); sf:SetPoint("BOTTOMRIGHT", -8, 8)
    local e = CreateFrame("EditBox", nil, sf)
    e:SetMultiLine(true); e:SetAutoFocus(false); e:SetWidth(200)
    e:SetFont(UI.BODY, 14, ""); e:SetTextColor(C.text[1], C.text[2], C.text[3])
    e:SetScript("OnEscapePressed", function(self) self:ClearFocus() end)
    e:SetScript("OnCursorChanged", function(_, _, y, _, ch)
        local top = sf:GetVerticalScroll()
        y = -y
        if y < top then sf:SetVerticalScroll(y)
        elseif y + ch > top + sf:GetHeight() then sf:SetVerticalScroll(y + ch - sf:GetHeight()) end
    end)
    if readOnly then
        e:SetScript("OnTextChanged", function(self, user) if user and self.locked then self:SetText(self.locked) end end)
    end
    sf:SetScrollChild(e)
    sf:SetScript("OnSizeChanged", function(_, w) e:SetWidth(w) end)
    sf:EnableMouseWheel(true)
    sf:SetScript("OnMouseWheel", function(self, d)
        local m = math.max(0, e:GetHeight() - self:GetHeight())
        self:SetVerticalScroll(math.max(0, math.min(m, self:GetVerticalScroll() - d * 30)))
    end)
    box:EnableMouse(true)
    box:SetScript("OnMouseDown", function() e:SetFocus() end)
    box.edit, box.scroll = e, sf
    return box
end

-------------------------------------------------------------------------------
-- Desplegable: items() -> { {value=, text=} ... }
-------------------------------------------------------------------------------
local menu
local function Menu()
    if menu then return menu end
    menu = CreateFrame("Frame", "WGSDropdownMenu", UIParent)
    menu:SetFrameStrata("FULLSCREEN_DIALOG"); menu:SetClampedToScreen(true); menu:EnableMouse(true)
    UI.Panel(menu, { 0.05, 0.055, 0.07 }, C.steel)
    menu.rows = {}
    menu:Hide()
    tinsert(UISpecialFrames, "WGSDropdownMenu")
    return menu
end
local MENU_MAX = 20            -- filas a la vista; con más, se pasa con la rueda
local function PintarMenu(m)
    local n = math.min(#m.list, MENU_MAX)
    m.off = math.max(0, math.min(m.off, #m.list - n))
    for i = 1, n do
        local it = m.list[m.off + i]
        local r = m.rows[i]
        if not r then
            r = CreateFrame("Button", nil, m); r:SetHeight(20)
            r:SetPoint("TOPLEFT", 3, -3 - (i - 1) * 20); r:SetPoint("RIGHT", -3, 0)
            r.hl = UI.Tex(r, "HIGHLIGHT", C.rune, 0.18); r.hl:SetAllPoints()
            r.sel = UI.Tex(r, "BACKGROUND", C.red, 0.25); r.sel:SetAllPoints()
            r.t = UI.Text(r, 12, C.text, "body"); r.t:SetPoint("LEFT", 8, 0); r.t:SetPoint("RIGHT", -4, 0)
            m.rows[i] = r
        end
        r.t:SetText(it.text)
        if it.value == m.current then r.sel:Show() else r.sel:Hide() end
        r:SetScript("OnClick", function() m:Hide(); m.onPick(it.value) end)
        r:Show()
    end
    for i = n + 1, #m.rows do m.rows[i]:Hide() end
    m.mas:SetText(#m.list > n and format("%d-%d de %d (rueda)", m.off + 1, m.off + n, #m.list) or "")
    m:SetHeight(n * 20 + (#m.list > n and 22 or 6))
end
function UI.OpenMenu(anchor, list, current, onPick, width)
    local m = Menu()
    if m:IsShown() and m.anchor == anchor then m:Hide() return end
    m.anchor, m.list, m.current, m.onPick, m.off = anchor, list, current, onPick, 0
    if not m.mas then
        m.mas = UI.Text(m, 10, C.dim, "body"); m.mas:SetPoint("BOTTOM", 0, 5)
        m:EnableMouseWheel(true)
        m:SetScript("OnMouseWheel", function(self, d) self.off = self.off - d * 3; PintarMenu(self) end)
    end
    for i, it in ipairs(list) do if it.value == current and i > MENU_MAX then m.off = i - 10 end end
    m:SetWidth(math.max(width or anchor:GetWidth(), 140))
    PintarMenu(m)
    m:ClearAllPoints(); m:SetPoint("TOPLEFT", anchor, "BOTTOMLEFT", 0, -2)
    m:Show()
end
function UI.Dropdown(p, w, items, get, set)
    local b = UI.Button(p, "", w or 180, 22)
    b.t:ClearAllPoints(); b.t:SetPoint("LEFT", 8, 0); b.t:SetPoint("RIGHT", -20, 0); b.t:SetFont(UI.BODY, 12, "")
    local ar = b:CreateTexture(nil, "OVERLAY"); ar:SetTexture(T.down); ar:SetSize(12, 12); ar:SetPoint("RIGHT", -6, -1)
    function b:Update()
        local v, label = get(), nil
        for _, it in ipairs(type(items) == "function" and items() or items) do if it.value == v then label = it.text end end
        self.t:SetText(label or tostring(v or "-"))
    end
    b:SetScript("OnClick", function(self)
        UI.OpenMenu(self, type(items) == "function" and items() or items, get(), function(v) set(v); self:Update() end)
    end)
    b:Update()
    return b
end

-------------------------------------------------------------------------------
-- Deslizador
-------------------------------------------------------------------------------
function UI.Slider(p, label, minV, maxV, step, get, set, fmt)
    local f = CreateFrame("Frame", nil, p); f:SetSize(220, 36)
    f.label = UI.Text(f, 11, C.dim, "body"); f.label:SetPoint("TOPLEFT"); f.label:SetText(label)
    f.val = UI.Text(f, 11, C.rune, "body"); f.val:SetPoint("TOPRIGHT")
    local s = CreateFrame("Slider", nil, f)
    s:SetOrientation("HORIZONTAL"); s:SetHeight(8)
    s:SetPoint("TOPLEFT", 0, -18); s:SetPoint("TOPRIGHT", 0, -18)
    UI.Panel(s, C.sunk, { 0.25, 0.28, 0.34 })
    local th = s:CreateTexture(nil, "OVERLAY"); th:SetTexture(WHITE); th:SetSize(8, 14); th:SetVertexColor(C.red[1], C.red[2], C.red[3])
    s:SetThumbTexture(th)
    s:SetMinMaxValues(minV, maxV); s:SetValueStep(step or 1)
    fmt = fmt or "%d"
    local busy
    s:SetScript("OnValueChanged", function(_, v)
        v = math.floor(v / (step or 1) + 0.5) * (step or 1)
        f.val:SetText(format(fmt, v))
        if not busy then set(v) end
    end)
    s:EnableMouseWheel(true)
    s:SetScript("OnMouseWheel", function(self, d) self:SetValue(self:GetValue() + d * (step or 1)) end)
    f.Update = function() busy = true; s:SetValue(get()); f.val:SetText(format(fmt, get())); busy = false end
    f.Update()
    return f
end

-------------------------------------------------------------------------------
-- Pestañas: items { {key, text} }, onSelect(key). Devuelve la barra con :Select(key)
-------------------------------------------------------------------------------
function UI.Tabs(p, items, onSelect)
    local bar = CreateFrame("Frame", nil, p); bar:SetHeight(28)
    bar.tabs = {}
    local x = 0
    for _, it in ipairs(items) do
        local t = CreateFrame("Button", nil, bar)
        t.key = it[1]
        t.t = UI.Text(t, 12, C.dim); t.t:SetPoint("CENTER", 0, 1); t.t:SetText(it[2])
        t:SetSize(t.t:GetStringWidth() + 30, 28); t:SetPoint("BOTTOMLEFT", x, 0)
        t.line = UI.Tex(t, "ARTWORK", C.red); t.line:SetHeight(2); t.line:SetPoint("BOTTOMLEFT", 6, 0); t.line:SetPoint("BOTTOMRIGHT", -6, 0)
        t.glow = t:CreateTexture(nil, "BACKGROUND"); t.glow:SetTexture(T.glow); t.glow:SetBlendMode("ADD")
        t.glow:SetVertexColor(C.rune[1], C.rune[2], C.rune[3], 0.18); t.glow:SetAllPoints()
        local hl = UI.Tex(t, "HIGHLIGHT", C.rune, 0.06); hl:SetAllPoints()
        t:SetScript("OnClick", function() bar:Select(it[1]); onSelect(it[1]) end)
        bar.tabs[#bar.tabs + 1] = t
        x = x + t:GetWidth() + 2
    end
    local base = UI.Tex(bar, "BACKGROUND", { 0.25, 0.28, 0.34 }); base:SetHeight(1); base:SetPoint("BOTTOMLEFT"); base:SetPoint("BOTTOMRIGHT")
    function bar:Select(key)
        self.current = key
        for _, t in ipairs(self.tabs) do
            local on = t.key == key
            if on then t.t:SetTextColor(1, 1, 1); t.line:Show(); t.glow:Show()
            else t.t:SetTextColor(C.dim[1], C.dim[2], C.dim[3]); t.line:Hide(); t.glow:Hide() end
        end
    end
    return bar
end

-------------------------------------------------------------------------------
-- Iconos
-------------------------------------------------------------------------------
function UI.Icon(p, size, tex)
    local f = CreateFrame("Frame", nil, p); f:SetSize(size, size)
    UI.Panel(f, { 0, 0, 0 }, { 0.30, 0.34, 0.40 })
    f.icon = f:CreateTexture(nil, "ARTWORK"); f.icon:SetPoint("TOPLEFT", 1, -1); f.icon:SetPoint("BOTTOMRIGHT", -1, 1)
    f.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
    if tex then f.icon:SetTexture(tex) end
    return f
end
UI.READY = "|TInterface\\RaidFrame\\ReadyCheck-Ready:14|t"
UI.NOTREADY = "|TInterface\\RaidFrame\\ReadyCheck-NotReady:14|t"
UI.WAITING = "|TInterface\\RaidFrame\\ReadyCheck-Waiting:14|t"
function UI.ClassIcon(tex, class)
    local tc = class and CLASS_ICON_TCOORDS and CLASS_ICON_TCOORDS[class]
    tex:SetTexture("Interface\\Glues\\CharacterCreate\\UI-CharacterCreate-Classes")
    if tc then tex:SetTexCoord(tc[1], tc[2], tc[3], tc[4]); return true end
    return false
end
UI.ROLE_TC = { TANK = { 0, 0.26171875, 0.26171875, 0.5234375 }, HEALER = { 0.26171875, 0.5234375, 0, 0.26171875 },
    DAMAGER = { 0.26171875, 0.5234375, 0.26171875, 0.5234375 } }

-------------------------------------------------------------------------------
-- 7.0: tarjeta con cabecera grabada (título a la izquierda, filo rojo y brillo rúnico)
-------------------------------------------------------------------------------
UI.ORO = { 1, 0.82, 0.32 }
function UI.Tarjeta(p, titulo, icono)
    local f = CreateFrame("Frame", nil, p)
    f:SetBackdrop({ bgFile = WHITE, edgeFile = WHITE, edgeSize = 1 })
    f:SetBackdropColor(0.045, 0.052, 0.066, 0.94); f:SetBackdropBorderColor(0.20, 0.23, 0.29, 1)
    local cab = f:CreateTexture(nil, "BORDER"); cab:SetTexture(M .. "CabTarjeta"); cab:SetPoint("TOPLEFT", 1, -1); cab:SetPoint("TOPRIGHT", -1, -1); cab:SetHeight(28)
    cab:SetVertexColor(1, 1, 1, 1)
    local filo = UI.Tex(f, "ARTWORK", C.red, 0.9); filo:SetSize(3, 18); filo:SetPoint("TOPLEFT", 8, -6)
    local x = 18
    if icono then
        local ic = f:CreateTexture(nil, "ARTWORK"); ic:SetSize(18, 18); ic:SetPoint("TOPLEFT", 16, -6); ic:SetTexture(icono); ic:SetTexCoord(0.08, 0.92, 0.08, 0.92)
        f.ic, x = ic, 40
    end
    f.titulo = UI.Text(f, 13, { 1, 1, 1 }); f.titulo:SetPoint("TOPLEFT", x, -8); f.titulo:SetText(titulo or "")
    f.der = UI.Text(f, 11, C.rune, "body"); f.der:SetPoint("TOPRIGHT", -10, -9); f.der:SetJustifyH("RIGHT")
    local glow = f:CreateTexture(nil, "BACKGROUND", nil, 1); glow:SetTexture(T.glow); glow:SetBlendMode("ADD")
    glow:SetVertexColor(C.rune[1], C.rune[2], C.rune[3], 0.05); glow:SetPoint("TOPLEFT", 1, -29); glow:SetPoint("BOTTOMRIGHT", -1, 1)
    f.cuerpo = CreateFrame("Frame", nil, f); f.cuerpo:SetPoint("TOPLEFT", 10, -36); f.cuerpo:SetPoint("BOTTOMRIGHT", -10, 10)
    return f
end

-- barra de progreso fina con texto
function UI.Barra(p, w, h, col)
    local f = CreateFrame("Frame", nil, p); f:SetSize(w or 120, h or 10)
    UI.Panel(f, C.sunk, { 0.20, 0.23, 0.29 })
    local b = f:CreateTexture(nil, "ARTWORK"); b:SetTexture(T.bar or WHITE); b:SetPoint("TOPLEFT", 1, -1); b:SetPoint("BOTTOMLEFT", 1, 1)
    col = col or C.rune; b:SetVertexColor(col[1], col[2], col[3], 1)
    if UI.Letra and UI.Letra.Barra then UI.Letra:Barra(b) end
    f.t = UI.Text(f, 10, { 1, 1, 1 }, "body", "OUTLINE"); f.t:SetPoint("CENTER", 0, 0)
    function f:Set(v, max, txt)
        local k = (max and max > 0) and math.min(1, math.max(0, v / max)) or 0
        b:SetWidth(math.max(1, (self:GetWidth() - 2) * k)); if k <= 0 then b:Hide() else b:Show() end
        self.t:SetText(txt or "")
    end
    function f:Color(c) b:SetVertexColor(c[1], c[2], c[3], 1) end
    return f
end

-- aviso centrado para listas vacías
function UI.Vacio(p, texto)
    local t = UI.Text(p, 13, C.dim, "body"); t:SetPoint("CENTER", 0, 0); t:SetWidth(420); t:SetJustifyH("CENTER"); t:SetText(texto or "")
    return t
end

-- lista con desplazamiento. crear(fila, i) arma la fila una vez; pintar(fila, dato, i) la rellena.
-- lista:SetData(tabla) · lista:Refresh() · lista.alto = alto de fila
function UI.Lista(p, alto, crear, pintar)
    local L = CreateFrame("Frame", nil, p)
    L.alto, L.datos, L.off, L.filas = alto or 26, {}, 0, {}
    L:EnableMouseWheel(true)
    local barra = CreateFrame("Slider", nil, L); barra:SetWidth(6); barra:SetPoint("TOPRIGHT", 0, -2); barra:SetPoint("BOTTOMRIGHT", 0, 2)
    barra:SetOrientation("VERTICAL"); UI.Panel(barra, C.sunk, { 0.16, 0.18, 0.22 })
    local th = barra:CreateTexture(nil, "OVERLAY"); th:SetTexture(WHITE); th:SetVertexColor(C.rune[1], C.rune[2], C.rune[3], 0.7); th:SetSize(6, 30)
    barra:SetThumbTexture(th); barra:SetMinMaxValues(0, 0); barra:SetValueStep(1)
    local ocupado
    barra:SetScript("OnValueChanged", function(_, v) if ocupado then return end L.off = math.floor(v + 0.5); L:Refresh() end)
    L.barra = barra
    local function Visibles() return math.max(1, math.floor((L:GetHeight() or 0) / L.alto)) end
    function L:Refresh()
        local n = Visibles()
        local maxoff = math.max(0, #self.datos - n)
        if self.off > maxoff then self.off = maxoff end
        ocupado = true; barra:SetMinMaxValues(0, maxoff); barra:SetValue(self.off); ocupado = false
        if maxoff > 0 then barra:Show() else barra:Hide() end
        for i = 1, n do
            local r = self.filas[i]
            if not r then
                r = CreateFrame("Button", nil, self); r:SetHeight(self.alto)
                r:SetPoint("TOPLEFT", 0, -(i - 1) * self.alto); r:SetPoint("RIGHT", -10, 0)
                r.fondo = UI.Tex(r, "BACKGROUND", { 1, 1, 1 }, i % 2 == 0 and 0.025 or 0); r.fondo:SetAllPoints()
                local hl = r:CreateTexture(nil, "HIGHLIGHT"); hl:SetTexture(T.glow); hl:SetBlendMode("ADD"); hl:SetVertexColor(C.rune[1], C.rune[2], C.rune[3], 0.16); hl:SetAllPoints()
                crear(r, i)
                self.filas[i] = r
            end
            local d = self.datos[self.off + i]
            if d then r.dato = d; pintar(r, d, self.off + i); r:Show() else r.dato = nil; r:Hide() end
        end
        for i = n + 1, #self.filas do self.filas[i]:Hide() end
        if self.vacio then if #self.datos == 0 then self.vacio:Show() else self.vacio:Hide() end end
    end
    function L:SetData(t) self.datos = t or {}; self:Refresh() end
    function L:Vacio(texto) self.vacio = self.vacio or UI.Vacio(self, texto); self.vacio:SetText(texto) end
    L:SetScript("OnMouseWheel", function(self, d) self.off = math.max(0, self.off - d * 3); self:Refresh() end)
    L:SetScript("OnSizeChanged", function(self) self:Refresh() end)
    return L
end

-- fila de cabecera de columnas: cols = { {texto, x, ancho, "RIGHT"?} }
function UI.Columnas(p, cols)
    local f = CreateFrame("Frame", nil, p); f:SetHeight(20)
    local fondo = UI.Tex(f, "BACKGROUND", { 0.10, 0.115, 0.14 }, 0.9); fondo:SetAllPoints()
    local l = UI.Tex(f, "BORDER", C.red, 0.7); l:SetHeight(1); l:SetPoint("BOTTOMLEFT"); l:SetPoint("BOTTOMRIGHT")
    for _, c in ipairs(cols) do
        local t = UI.Text(f, 10, C.dim, "body"); t:SetPoint("LEFT", c[2], 0); t:SetWidth(c[3]); t:SetJustifyH(c[4] or "LEFT"); t:SetText(strupper(c[1]))
    end
    return f
end

-- celda de texto en una fila (para las columnas)
function UI.Celda(r, x, w, size, col, just, kind)
    local t = UI.Text(r, size or 12, col or C.text, kind or "body"); t:SetPoint("LEFT", x, 0); t:SetWidth(w); t:SetJustifyH(just or "LEFT"); t:SetHeight(r:GetHeight())
    return t
end
