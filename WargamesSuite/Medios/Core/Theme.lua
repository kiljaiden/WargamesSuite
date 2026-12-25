--[[
    Pathwatch Media - tema y piezas de interfaz
    Estilo plano: paneles oscuros, borde de 1 px y un color de acento que elige el jugador.
    Todo lo que usa el acento se registra para recolorearse al cambiarlo.
]]
local PW = WGSMedios
local LSM = LibStub("LibSharedMedia-3.0")
local WHITE = "Interface\\Buttons\\WHITE8X8"
PW.WHITE = WHITE
local Tema = WGS.Tema

local G = PW.MEDIA .. "Guia\\"
PW.GUIA = {
    paper = G .. "Pergamino", stone = G .. "Piedra", leather = G .. "Barra", red = G .. "BotonRojo", tab = G .. "Pestana",
    ring = G .. "Anillo", spine = G .. "Lomo", arrow = G .. "Flecha", gold = G .. "BordeOro", shade = G .. "SombraPagina",
    frame = G .. "Marco", wall = G .. "Fondo", nav = G .. "Nav", divider = G .. "Divisor", glow = G .. "Brillo",
    -- piezas de Blizzard que trae el propio cliente 3.3.5a
    search = "Interface\\Common\\UI-Searchbox-Icon", down = "Interface\\Buttons\\Arrow-Down-Up",
    next = "Interface\\Buttons\\UI-SpellbookIcon-NextPage", prev = "Interface\\Buttons\\UI-SpellbookIcon-PrevPage",
}
-- colores del diario de retail: oro de títulos, beige de texto sobre oscuro
PW.RETAIL = { title = { 1, 0.82, 0 }, light = { 0.93, 0.87, 0.73 }, ink = { 0.24, 0.14, 0.06 } }
local T = PW.GUIA

-- colores pensados para tinta sobre pergamino; "light" y "gold" para texto sobre cuero o piedra
local C = {
    bg = { 1, 1, 1, 1 }, side = { 0.20, 0.13, 0.07, 1 }, panel = { 1, 1, 1, 1 },
    panel2 = { 0.88, 0.78, 0.60, 1 }, sunk = { 1.0, 0.95, 0.82, 0.45 }, border = { 0.50, 0.35, 0.17, 1 },
    text = { 0.20, 0.11, 0.04 }, dim = { 0.33, 0.22, 0.11 }, light = { 0.96, 0.91, 0.78 },
    green = { 0.12, 0.45, 0.12 }, gold = { 1.0, 0.82, 0.25 }, red = { 0.70, 0.10, 0.08 },
}
PW.C = C
C.accent = { 0.62, 0.12, 0.06 }

-- se conserva por compatibilidad: el diseño es único (guía de aventuras)
PW.PALETTES = {}
function PW.Palette() return nil end
function PW.ApplyPalette() end

PW.ACCENTS = {
    { "Carmesí", 0.62, 0.12, 0.06 }, { "Oro viejo", 0.62, 0.42, 0.06 }, { "Esmeralda", 0.10, 0.45, 0.22 },
    { "Zafiro", 0.10, 0.28, 0.62 }, { "Púrpura", 0.42, 0.16, 0.55 }, { "Bronce", 0.55, 0.30, 0.12 },
    { "Vino", 0.45, 0.06, 0.20 }, { "Pizarra", 0.22, 0.28, 0.35 }, { "Bosque", 0.25, 0.40, 0.10 },
    { "Ébano", 0.12, 0.10, 0.08 },
}

-------------------------------------------------------------------------------
-- Acento
-------------------------------------------------------------------------------
local accented = {}   -- { obj, modo, alfa }
local function Paint(e)
    local a = C.accent
    local o, mode, al = e[1], e[2], e[3]
    if mode == "tex" then o:SetVertexColor(a[1], a[2], a[3], al or 1)
    elseif mode == "text" then o:SetTextColor(a[1], a[2], a[3], al or 1)
    elseif mode == "border" then o:SetBackdropBorderColor(a[1], a[2], a[3], al or 1)
    elseif mode == "bg" then o:SetBackdropColor(a[1] * 0.25, a[2] * 0.25, a[3] * 0.25, al or 1)
    elseif mode == "func" then o(a) end
end
function PW.Accentize(obj, mode, alpha)
    local e = { obj, mode or "tex", alpha }
    accented[#accented + 1] = e
    Paint(e)
    return obj
end
function PW.SetAccent(r, g, b)
    C.accent[1], C.accent[2], C.accent[3] = r, g, b
    local t = PW.DB().theme.accent
    t[1], t[2], t[3] = r, g, b
    for _, e in ipairs(accented) do Paint(e) end
end
PW.OnLoad(function()
    local a = PW.DB().theme.accent
    C.accent[1], C.accent[2], C.accent[3] = a[1], a[2], a[3]
end)
function PW.AccentHex() return PW.Hex(C.accent) end

-------------------------------------------------------------------------------
-- Fuentes
-------------------------------------------------------------------------------
local fontObjs = {}
function PW.Font(kind)
    local th = PW.db and PW.db.theme
    local name = th and (kind == "body" and th.font2 or th.font)
    if kind == "title" then return "Fonts\\MORPHEUS.TTF" end
    local path = name and PW.RawMedia and PW.RawMedia("font", name)
    if path then return path end
    return kind == "body" and "Fonts\\ARIALN.TTF" or "Fonts\\FRIZQT__.TTF"
end
function PW.ApplyFonts()
    local off = (PW.db and PW.db.theme.fontSize) or 0
    for fs, info in pairs(fontObjs) do
        fs:SetFont(PW.Font(info[1]), info[2] + off, info[3] or "")
    end
end

-------------------------------------------------------------------------------
-- Piezas básicas
-------------------------------------------------------------------------------
function PW.Flat(f, bg, bd)
    bg, bd = bg or C.panel, bd or C.border
    f:SetBackdrop({ bgFile = WHITE, edgeFile = WHITE, edgeSize = 1 })
    Tema.Marco(f, "claro")
    f:SetBackdropColor(bg[1], bg[2], bg[3], bg[4] or 1)
    f:SetBackdropBorderColor(bd[1], bd[2], bd[3], bd[4] or 1)
    return f
end

-- en la skin plana no hay texturas: fondo liso y línea de 1 px
local function Plano(f, c, edge)
    f:SetBackdrop({ bgFile = WHITE, edgeFile = edge ~= false and WHITE or nil, edgeSize = 1 })
    f:SetBackdropColor(c[1], c[2], c[3], c[4] or 1)
    f:SetBackdropBorderColor(C.border[1], C.border[2], C.border[3], 1)
    return f
end
-- pergamino con marco dorado
function PW.Paper(f, edge, tint)
    if T.paper == WHITE then return Plano(f, C.bg, edge) end
    f:SetBackdrop({ bgFile = T.paper, edgeFile = edge ~= false and T.gold or nil, edgeSize = 12,
        insets = { left = 3, right = 3, top = 3, bottom = 3 } })
    tint = tint or 1
    f:SetBackdropColor(tint, tint, tint, 1)
    f:SetBackdropBorderColor(1, 1, 1, 1)
    return f
end
-- piedra oscura con marco de hierro y moldura dorada (ventanas)
function PW.Stone(f, edge)
    if T.stone == WHITE then return Plano(f, C.bg, edge) end
    f:SetBackdrop({ bgFile = T.stone, tile = true, tileSize = 256, edgeFile = edge ~= false and T.frame or nil, edgeSize = 26,
        insets = { left = 6, right = 6, top = 6, bottom = 6 } })
    f:SetBackdropColor(1, 1, 1, 1)
    f:SetBackdropBorderColor(1, 1, 1, 1)
    return f
end
-- barra de cuero
function PW.Leather(f, tint, edge)
    if T.leather == WHITE then return Plano(f, C.panel2, edge and true or false) end
    f:SetBackdrop({ bgFile = T.leather, edgeFile = edge and T.gold or nil, edgeSize = 10, insets = { left = 2, right = 2, top = 2, bottom = 2 } })
    tint = tint or 1
    f:SetBackdropColor(tint, tint, tint, 1)
    f:SetBackdropBorderColor(1, 1, 1, 1)
    return f
end

function PW.Text(p, size, col, kind, flags)
    local t = p:CreateFontString(nil, "OVERLAY")
    size = size or 12
    kind = kind or "head"
    fontObjs[t] = { kind, size, flags }
    t:SetFont(PW.Font(kind), size + ((PW.db and PW.db.theme.fontSize) or 0), flags or "")
    if col == "light" or col == "gold" then
        t:SetShadowOffset(1, -1); t:SetShadowColor(0, 0, 0, 0.9)
        col = C[col]
    else
        t:SetShadowOffset(0, 0); t:SetShadowColor(0, 0, 0, 0)
        if not flags or flags == "" then Tema.Texto(t, "claro") end
    end
    if col == "accent" then PW.Accentize(t, "text")
    else col = col or C.text; t:SetTextColor(col[1], col[2], col[3], col[4] or 1) end
    t:SetJustifyH("LEFT")
    return t
end

function PW.Tex(p, layer, col, a)
    local t = p:CreateTexture(nil, layer or "ARTWORK")
    t:SetTexture(WHITE)
    Tema.Textura(t, "claro")
    if col == "accent" then PW.Accentize(t, "tex", a)
    else t:SetVertexColor(col[1], col[2], col[3], a or col[4] or 1) end
    return t
end

function PW.Tooltip(owner, title, body)
    owner:HookScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        GameTooltip:AddLine(title, 1, 1, 1)
        if body then GameTooltip:AddLine(body, 0.88, 0.84, 0.76, true) end
        GameTooltip:Show()
    end)
    owner:HookScript("OnLeave", function() GameTooltip:Hide() end)
end

-- fondo de botón rojo de la guía de retail: "accent" el más vivo, normal algo más apagado, "danger" oscuro
function PW.RedSkin(b, kind)
    if T.red == WHITE then
        return Plano(b, kind == "accent" and { 0.40, 0.28, 0.06 } or kind == "danger" and { 0.32, 0.07, 0.06 } or C.panel2)
    end
    b:SetBackdrop({ bgFile = T.red, edgeFile = T.gold, edgeSize = 8, insets = { left = 2, right = 2, top = 2, bottom = 2 } })
    local k = kind == "accent" and 1 or (kind == "danger" and 0.6 or 0.8)
    b:SetBackdropColor(k, k, k, 1)
    b:SetBackdropBorderColor(1, 1, 1, 1)
end

function PW.Button(p, label, w, h, kind)
    local b = CreateFrame("Button", nil, p)
    b:SetSize(w or 120, h or 24)
    PW.RedSkin(b, kind)
    b.t = PW.Text(b, 11, "gold"); b.t:SetPoint("CENTER"); b.t:SetJustifyH("CENTER"); b.t:SetText(label or "")
    local hl = b:CreateTexture(nil, "HIGHLIGHT"); hl:SetTexture(T.glow); hl:SetBlendMode("ADD"); hl:SetVertexColor(1, 0.55, 0.3, 0.35)
    hl:SetPoint("TOPLEFT", 2, -2); hl:SetPoint("BOTTOMRIGHT", -2, 2)
    b:HookScript("OnEnter", function(self) self.t:SetTextColor(1, 1, 1) end)
    b:HookScript("OnLeave", function(self) self.t:SetTextColor(C.gold[1], C.gold[2], C.gold[3]) end)
    b:HookScript("OnMouseDown", function(self) self.t:SetPoint("CENTER", 1, -1) end)
    b:HookScript("OnMouseUp", function(self) self.t:SetPoint("CENTER", 0, 0) end)
    b.SetLabel = function(self, s) self.t:SetText(s) end
    b:SetScript("OnDisable", function(self) self.t:SetAlpha(0.4) end)
    b:SetScript("OnEnable", function(self) self.t:SetAlpha(1) end)
    return b
end

function PW.Check(p, label, get, set, tip)
    local cb = CreateFrame("Button", nil, p); cb:SetHeight(18)
    local box = CreateFrame("Frame", nil, cb); box:SetSize(14, 14); box:SetPoint("LEFT"); PW.Flat(box, C.sunk, C.border)
    local m = PW.Tex(box, "ARTWORK", "accent"); m:SetPoint("TOPLEFT", 3, -3); m:SetPoint("BOTTOMRIGHT", -3, 3)
    cb.label = PW.Text(cb, 12, C.text, "body"); cb.label:SetPoint("LEFT", box, "RIGHT", 6, 0); cb.label:SetText(label)
    cb:SetWidth(cb.label:GetStringWidth() + 26)
    local function upd() if get() then m:Show() else m:Hide() end end
    cb:SetScript("OnClick", function() set(not get()); upd() end)
    cb:SetScript("OnEnter", function() box:SetBackdropBorderColor(C.accent[1], C.accent[2], C.accent[3], 1) end)
    cb:SetScript("OnLeave", function() box:SetBackdropBorderColor(C.border[1], C.border[2], C.border[3], 1) end)
    if tip then PW.Tooltip(cb, label, tip) end
    cb.Update = upd; upd()
    return cb
end

-- interruptor (misma interfaz que PW.Check)
function PW.Switch(p, label, get, set, tip)
    local b = CreateFrame("Button", nil, p); b:SetHeight(20)
    local track = CreateFrame("Frame", nil, b); track:SetSize(32, 16); track:SetPoint("LEFT")
    PW.Flat(track, C.sunk, C.border)
    local fill = PW.Tex(track, "BACKGROUND", "accent", 0.35); fill:SetPoint("TOPLEFT", 1, -1); fill:SetPoint("BOTTOMRIGHT", -1, 1)
    local knob = track:CreateTexture(nil, "OVERLAY"); knob:SetTexture(WHITE); knob:SetSize(12, 12)
    b.label = PW.Text(b, 12, C.text, "body"); b.label:SetPoint("LEFT", track, "RIGHT", 8, 0); b.label:SetText(label)
    b:SetWidth(b.label:GetStringWidth() + 44)
    local function upd()
        knob:ClearAllPoints()
        if get() then
            knob:SetPoint("RIGHT", -2, 0); knob:SetVertexColor(1, 1, 1, 1); fill:Show()
            track:SetBackdropBorderColor(C.accent[1], C.accent[2], C.accent[3], 1)
        else
            knob:SetPoint("LEFT", 2, 0); knob:SetVertexColor(C.dim[1], C.dim[2], C.dim[3], 1); fill:Hide()
            track:SetBackdropBorderColor(C.border[1], C.border[2], C.border[3], 1)
        end
    end
    b:SetScript("OnClick", function() set(not get()); upd() end)
    if tip then PW.Tooltip(b, label, tip) end
    b.Update = upd; upd()
    return b
end

function PW.Edit(p, w, h, numeric)
    local e = CreateFrame("EditBox", nil, p)
    e:SetSize(w or 120, h or 22)
    PW.Flat(e, C.sunk, C.border)
    e:SetFont(PW.Font("body"), 12, ""); fontObjs[e] = { "body", 12 }
    e:SetTextColor(C.text[1], C.text[2], C.text[3])
    e:SetTextInsets(6, 6, 0, 0)
    e:SetAutoFocus(false)
    if numeric then e:SetNumeric(true) end
    e:SetScript("OnEscapePressed", function(self) self:ClearFocus() end)
    e:SetScript("OnEnterPressed", function(self) self:ClearFocus() end)
    e:SetScript("OnEditFocusGained", function(self) self:SetBackdropBorderColor(C.accent[1], C.accent[2], C.accent[3], 1) end)
    e:SetScript("OnEditFocusLost", function(self) self:SetBackdropBorderColor(C.border[1], C.border[2], C.border[3], 1) end)
    return e
end

-- caja de texto de varias líneas con desplazamiento
function PW.MultiEdit(p, w, h)
    local box = CreateFrame("Frame", nil, p); box:SetSize(w, h); PW.Flat(box, C.sunk, C.border)
    local sf = CreateFrame("ScrollFrame", nil, box)
    sf:SetPoint("TOPLEFT", 6, -6); sf:SetPoint("BOTTOMRIGHT", -6, 6)
    local e = CreateFrame("EditBox", nil, sf)
    e:SetMultiLine(true); e:SetAutoFocus(false); e:SetWidth(w - 12)
    e:SetFont(PW.Font("body"), 12, ""); e:SetTextColor(C.text[1], C.text[2], C.text[3])
    e:SetScript("OnEscapePressed", function(self) self:ClearFocus() end)
    e:SetScript("OnCursorChanged", function(_, _, y, _, ch)
        local top = sf:GetVerticalScroll()
        y = -y
        if y < top then sf:SetVerticalScroll(y)
        elseif y + ch > top + sf:GetHeight() then sf:SetVerticalScroll(y + ch - sf:GetHeight()) end
    end)
    sf:SetScrollChild(e)
    sf:EnableMouseWheel(true)
    sf:SetScript("OnMouseWheel", function(self, d)
        local v = self:GetVerticalScroll() - d * 30
        local m = self:GetVerticalScrollRange()
        self:SetVerticalScroll(math.max(0, math.min(m, v)))
    end)
    box:EnableMouse(true)
    box:SetScript("OnMouseDown", function() e:SetFocus() end)
    box.edit = e
    return box
end

function PW.Slider(p, label, minV, maxV, step, get, set, fmt)
    local f = CreateFrame("Frame", nil, p); f:SetSize(220, 38)
    f.label = PW.Text(f, 11, C.text, "body"); f.label:SetPoint("TOPLEFT"); f.label:SetText(label)
    f.val = PW.Text(f, 11, "accent", "body"); f.val:SetPoint("TOPRIGHT")
    local s = CreateFrame("Slider", nil, f)
    s:SetOrientation("HORIZONTAL"); s:SetHeight(10)
    s:SetPoint("TOPLEFT", 0, -18); s:SetPoint("TOPRIGHT", 0, -18)
    PW.Flat(s, C.sunk, C.border)
    local th = s:CreateTexture(nil, "OVERLAY"); th:SetTexture(WHITE); th:SetSize(8, 14)
    PW.Accentize(th, "tex")
    s:SetThumbTexture(th)
    s:SetMinMaxValues(minV, maxV); s:SetValueStep(step or 1)
    fmt = fmt or "%d"
    local busy
    s:SetScript("OnValueChanged", function(self, v)
        v = math.floor(v / (step or 1) + 0.5) * (step or 1)
        f.val:SetText(format(fmt, v))
        if not busy then set(v) end
    end)
    s:EnableMouseWheel(true)
    s:SetScript("OnMouseWheel", function(self, d) self:SetValue(self:GetValue() + d * (step or 1)) end)
    f.Update = function() busy = true; s:SetValue(get()); f.val:SetText(format(fmt, get())); busy = false end
    f.slider = s
    f.Update()
    return f
end

-------------------------------------------------------------------------------
-- Lista virtual con desplazamiento (solo crea las filas visibles)
-------------------------------------------------------------------------------
function PW.List(p, rowH, makeRow, fillRow)
    local L = CreateFrame("Frame", nil, p)
    L.rowH, L.rows, L.data, L.offset = rowH, {}, {}, 0
    local bar = CreateFrame("Slider", nil, L)
    bar:SetOrientation("VERTICAL"); bar:SetWidth(6)
    bar:SetPoint("TOPRIGHT", 0, 0); bar:SetPoint("BOTTOMRIGHT", 0, 0)
    PW.Flat(bar, C.sunk, { 0, 0, 0, 0 })
    local th = bar:CreateTexture(nil, "OVERLAY"); th:SetTexture(WHITE); th:SetSize(6, 30)
    PW.Accentize(th, "tex", 0.8)
    bar:SetThumbTexture(th)
    bar:SetMinMaxValues(0, 0); bar:SetValueStep(1)
    L.bar = bar
    local function Visible() return math.max(1, math.floor(L:GetHeight() / rowH)) end
    function L:Refresh()
        local n, vis = #self.data, Visible()
        local maxOff = math.max(0, n - vis)
        if self.offset > maxOff then self.offset = maxOff end
        bar:SetMinMaxValues(0, maxOff)
        if maxOff == 0 then bar:Hide() else bar:Show() end
        for i = 1, vis do
            local r = self.rows[i]
            if not r then
                r = makeRow(self, i)
                r:SetHeight(rowH)
                r:SetPoint("TOPLEFT", 0, -(i - 1) * rowH)
                r:SetPoint("RIGHT", self, "RIGHT", -10, 0)
                self.rows[i] = r
            end
            local d = self.data[self.offset + i]
            if d then r.data = d; r.index = self.offset + i; fillRow(self, r, d); r:Show() else r.data = nil; r:Hide() end
        end
        for i = vis + 1, #self.rows do self.rows[i]:Hide() end
    end
    function L:SetData(t) self.data = t or {}; self:Refresh() end
    bar:SetScript("OnValueChanged", function(_, v)
        v = math.floor(v + 0.5)
        if v ~= L.offset then L.offset = v; L:Refresh() end
    end)
    L:EnableMouseWheel(true)
    L:SetScript("OnMouseWheel", function(self, d)
        bar:SetValue(math.max(0, math.min(select(2, bar:GetMinMaxValues()), self.offset - d * 3)))
    end)
    L:SetScript("OnSizeChanged", function(self) self:Refresh() end)
    return L
end

-------------------------------------------------------------------------------
-- Desplegable plano con búsqueda y vista previa (sirve para listas largas de medios)
-------------------------------------------------------------------------------
local popup
local function Popup()
    if popup then return popup end
    popup = CreateFrame("Frame", "PathwatchMediaDropdown", UIParent)
    popup:SetFrameStrata("FULLSCREEN_DIALOG"); popup:SetClampedToScreen(true); popup:EnableMouse(true)
    PW.Paper(popup)
    popup:Hide()
    popup.search = PW.Edit(popup, 100, 20)
    popup.search:SetPoint("TOPLEFT", 6, -6); popup.search:SetPoint("TOPRIGHT", -6, -6)
    popup.list = PW.List(popup, 20, function(list)
        local r = CreateFrame("Button", nil, list)
        r.hl = PW.Tex(r, "HIGHLIGHT", "accent", 0.18); r.hl:SetAllPoints()
        r.sel = PW.Tex(r, "BACKGROUND", "accent", 0.10); r.sel:SetAllPoints()
        r.prev = r:CreateTexture(nil, "ARTWORK"); r.prev:SetPoint("TOPLEFT", 2, -2); r.prev:SetPoint("BOTTOMRIGHT", -2, 2)
        r.t = r:CreateFontString(nil, "OVERLAY"); r.t:SetPoint("LEFT", 6, 0); r.t:SetPoint("RIGHT", -4, 0); r.t:SetJustifyH("LEFT")
        r.t:SetShadowOffset(0, 0)
        r:SetScript("OnClick", function(self) local pp = popup; pp:Hide(); if pp.onPick then pp.onPick(self.data.value) end end)
        return r
    end, function(list, r, d)
        local face = popup.kind == "font" and d.preview or PW.Font("body")
        r.t:SetFont(face or PW.Font("body"), 12, "")
        r.t:SetText(d.label)
        r.t:SetTextColor(C.text[1], C.text[2], C.text[3])
        if popup.kind == "statusbar" and d.preview then
            r.prev:SetTexture(d.preview); local a = C.accent; r.prev:SetVertexColor(a[1], a[2], a[3], 0.85); r.prev:Show()
        else r.prev:Hide() end
        if d.value == popup.current then r.sel:Show() else r.sel:Hide() end
    end)
    popup.list:SetPoint("TOPLEFT", 6, -30); popup.list:SetPoint("BOTTOMRIGHT", -6, 6)
    popup.search:SetScript("OnTextChanged", function(self)
        local q = self:GetText():lower()
        local out = {}
        for _, d in ipairs(popup.items) do
            if q == "" or d.label:lower():find(q, 1, true) then out[#out + 1] = d end
        end
        popup.list.offset = 0
        popup.list:SetData(out)
    end)
    popup:SetScript("OnHide", function(self) self.search:ClearFocus() end)
    tinsert(UISpecialFrames, "PathwatchMediaDropdown")
    return popup
end

-- items(): { {value=, label=, preview=} ... }. kind: "font" | "statusbar" | nil
function PW.Dropdown(p, w, items, get, set, kind)
    local b = PW.Button(p, "", w or 200, 22)
    b.t:ClearAllPoints(); b.t:SetPoint("LEFT", 8, 0); b.t:SetPoint("RIGHT", -18, 0); b.t:SetJustifyH("LEFT")
    local arrow = b:CreateTexture(nil, "OVERLAY"); arrow:SetTexture(T.down); arrow:SetSize(12, 12); arrow:SetPoint("RIGHT", -6, -1)
    function b:Update()
        local v = get()
        local label = v
        for _, d in ipairs(items()) do if d.value == v then label = d.label end end
        self.t:SetText(label or "-")
    end
    b:SetScript("OnClick", function(self)
        local pp = Popup()
        if pp:IsShown() and pp.owner == self then pp:Hide() return end
        pp.owner, pp.kind, pp.current = self, kind, get()
        pp.items = items()
        pp.onPick = function(v) set(v); self:Update() end
        pp:ClearAllPoints()
        pp:SetPoint("TOPLEFT", self, "BOTTOMLEFT", 0, -2)
        pp:SetWidth(math.max(self:GetWidth(), 220))
        pp:SetHeight(math.min(#pp.items, 14) * 20 + 38)
        pp.search:SetText("")
        pp:Show()
        pp.search:GetScript("OnTextChanged")(pp.search)
        -- deja visible la opción elegida
        for i, d in ipairs(pp.items) do
            if d.value == pp.current then pp.list.bar:SetValue(math.max(0, i - 5)) break end
        end
    end)
    b:Update()
    return b
end

-- lista de medios de LibSharedMedia para un desplegable
function PW.MediaItems(kind)
    return function()
        local out = {}
        for _, name in ipairs(LSM:List(kind)) do
            out[#out + 1] = { value = name, label = name, preview = PW.RawMedia(kind, name) }
        end
        return out
    end
end

-------------------------------------------------------------------------------
-- Muestra de color (abre el selector de color)
-------------------------------------------------------------------------------
function PW.Swatch(p, get, set, hasAlpha)
    local b = CreateFrame("Button", nil, p); b:SetSize(22, 22)
    PW.Flat(b, C.sunk, C.border)
    local t = b:CreateTexture(nil, "ARTWORK"); t:SetTexture(WHITE); t:SetPoint("TOPLEFT", 3, -3); t:SetPoint("BOTTOMRIGHT", -3, 3)
    function b:Update() local r, g, bb, a = get(); t:SetVertexColor(r, g, bb, a or 1) end
    b:SetScript("OnClick", function()
        local r, g, bb, a = get()
        local prev = { r, g, bb, a }
        ColorPickerFrame.hasOpacity = hasAlpha and true or false
        ColorPickerFrame.opacity = hasAlpha and (1 - (a or 1)) or 0
        ColorPickerFrame.previousValues = prev
        local function apply(restore)
            local nr, ng, nb, na
            if restore then nr, ng, nb, na = unpack(restore)
            else nr, ng, nb = ColorPickerFrame:GetColorRGB(); na = hasAlpha and (1 - OpacitySliderFrame:GetValue()) or nil end
            set(nr, ng, nb, na); b:Update()
        end
        ColorPickerFrame.func = function() apply() end
        ColorPickerFrame.opacityFunc = function() apply() end
        ColorPickerFrame.cancelFunc = function(pv) apply(pv) end
        ColorPickerFrame:SetColorRGB(r, g, bb)
        ColorPickerFrame:Hide(); ColorPickerFrame:Show()
    end)
    b:SetScript("OnEnter", function(self) self:SetBackdropBorderColor(1, 1, 1, 0.8) end)
    b:SetScript("OnLeave", function(self) self:SetBackdropBorderColor(C.border[1], C.border[2], C.border[3], 1) end)
    b:Update()
    return b
end

-------------------------------------------------------------------------------
-- Encabezados de sección y tarjetas
-------------------------------------------------------------------------------
-- título de sección sobre pergamino, con la filigrana dorada de la guía
function PW.Header(p, text)
    local t = PW.Text(p, 13, PW.RETAIL.ink)
    t:SetText(text)
    local line = p:CreateTexture(nil, "ARTWORK"); line:SetTexture(T.divider)
    line:SetHeight(12); line:SetPoint("LEFT", t, "RIGHT", 6, -1); line:SetPoint("RIGHT", p, "RIGHT", -16, 0)
    return t
end

function PW.Card(p, w, h)
    local c = CreateFrame("Frame", nil, p); c:SetSize(w, h)
    local sk = Tema.skin
    if sk and sk.key == "libro" then       -- recuadro de tinta sobre la página
        c:SetBackdrop({ bgFile = WHITE, edgeFile = sk.filete, edgeSize = 14, insets = { left = 4, right = 4, top = 4, bottom = 4 } })
        c:SetBackdropColor(1, 0.94, 0.78, 0.22); c:SetBackdropBorderColor(1, 1, 1, 1)
    elseif sk and not sk.light then PW.Flat(c, C.panel, C.border)
    else PW.Paper(c, true, 0.90) end
    return c
end

-- página con desplazamiento vertical para contenido largo
function PW.ScrollPage(p)
    local sf = CreateFrame("ScrollFrame", nil, p)
    sf:SetAllPoints()
    local child = CreateFrame("Frame", nil, sf)
    child:SetSize(10, 10)
    sf:SetScrollChild(child)
    sf:SetScript("OnSizeChanged", function(self, w) child:SetWidth(w) end)
    sf:EnableMouseWheel(true)
    sf:SetScript("OnMouseWheel", function(self, d)
        local m = math.max(0, child:GetHeight() - self:GetHeight())
        self:SetVerticalScroll(math.max(0, math.min(m, self:GetVerticalScroll() - d * 40)))
    end)
    sf.child = child
    return sf, child
end
