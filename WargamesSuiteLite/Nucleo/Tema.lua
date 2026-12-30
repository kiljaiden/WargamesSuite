if WargamesSuiteLite.reposo then return end --[[
    Wargames Suite 7 - diseño único «Estandarte de Guerra»
    Los colores del logo de la comunidad: acero del aro, rojo del orbe y azul de las runas, sobre pizarra muy oscura.
    En la 7.0 ya no hay skins: queda un solo diseño, hecho para la ventana nueva del Cuartel.
    * Tema.Aplicar() pone la paleta oscura en las piezas de la suite (W.UI) y en las de Medios (PW), que se escribieron
      para pergamino: sus textos de tinta se traducen al vuelo a texto claro (Tema.Texto, Tema.Marco, Tema.Textura).
]]
local ADDON = ...
WGS = WGS or {}
local W = WGS
local Tema = {}
W.Tema = Tema

local BASE = "Interface\\AddOns\\" .. ADDON .. "\\"
Tema.BASE = BASE
local GUIA, WGM = BASE .. "Medios\\Media\\Guia\\", BASE .. "Media\\"
local LIB = GUIA
local WHITE = "Interface\\Buttons\\WHITE8X8"
Tema.LIB = LIB

-------------------------------------------------------------------------------
-- Paletas
-------------------------------------------------------------------------------
local function Oscura(bg, panel, panel2, sunk, border, text, dim, accent)
    return {
        pw = { bg = bg, side = sunk, panel = panel, panel2 = panel2, sunk = { sunk[1], sunk[2], sunk[3], 0.85 }, border = border, text = text,
            dim = dim, light = { 0.93, 0.94, 0.96 }, green = { 0.35, 0.88, 0.48 }, gold = { 1, 0.82, 0.25 }, red = { 1, 0.40, 0.36 } },
        retail = { title = accent, light = text, ink = text },
        s = { bg = bg, side = sunk, panel = panel, panel2 = panel2, hover = { panel2[1] * 1.4, panel2[2] * 1.4, panel2[3] * 1.4, 1 }, border = border,
            accent = accent, accentDim = { accent[1], accent[2], accent[3], 0.18 }, text = text, muted = dim,
            good = { 0.35, 0.88, 0.48, 1 }, bad = { 1, 0.40, 0.36, 1 } },
        ui = { text = text, dim = dim, title = text, rune = accent, red = { 0.90, 0.22, 0.18 }, steel = border, good = { 0.40, 0.90, 0.50 },
            warn = { 1, 0.80, 0.30 }, bad = { 1, 0.40, 0.38 }, panel = panel, sunk = sunk },
    }
end

-- cada skin: texturas de la ventana (hub), de los juegos de piezas y paleta
Tema.SKINS = {
    { key = "wargames", name = "Estandarte de Guerra", light = false,
        desc = "Pizarra oscura, aro de acero, orbe rojo y runas azules: los colores de la Comunidad Wargames.",
        pal = Oscura({ 0.035, 0.04, 0.052, 0.97 }, { 0.062, 0.07, 0.088, 0.95 }, { 0.10, 0.115, 0.14, 1 }, { 0.025, 0.028, 0.036, 1 }, { 0.24, 0.27, 0.33, 1 },
            { 0.91, 0.93, 0.96, 1 }, { 0.60, 0.64, 0.72, 1 }, { 0.42, 0.84, 1, 1 }),
        acento = { 0.42, 0.84, 1 }, borde = { 0.24, 0.27, 0.33 }, papel = WGM .. "Fondo", filete = WHITE,
        hub = { estilo = "plano", fondo = WGM .. "Fondo", marco = WGM .. "Borde", marcoSize = 16, barra = WGM .. "Cabecera", titulo = { 1, 1, 1 },
            claro = { 0.91, 0.93, 0.96 }, dim = { 0.60, 0.64, 0.72 }, ranura = WGM .. "BotonAcero", ranuraBorde = WGM .. "Borde", medallon = WGM .. "Aro",
            cinta = WGM .. "Barra", cintaTexto = { 1, 1, 1 } },
        ui = {}, nativo = "ui",
        guia = { paper = WGM .. "Fondo", stone = WGM .. "Fondo", leather = WGM .. "BotonAcero", red = WGM .. "Boton", gold = WGM .. "Borde", frame = WGM .. "Borde",
            divider = WGM .. "Divisor", wall = WGM .. "Fondo", nav = WGM .. "BotonAcero", ring = WGM .. "Aro" } },
}
local PORCLAVE = {}
for _, s in ipairs(Tema.SKINS) do PORCLAVE[s.key] = s end

-------------------------------------------------------------------------------
-- Traducción de colores
-------------------------------------------------------------------------------
local max, min, floor = math.max, math.min, math.floor
local function Lum(r, g, b) return 0.30 * r + 0.59 * g + 0.11 * b end

-- texto pensado para fondo oscuro -> tinta
local function TextoClaro(r, g, b)
    local M, m = max(r, g, b), min(r, g, b)
    if M <= 0 then return r, g, b end
    local sat = (M - m) / M
    if sat < 0.25 then
        -- grises: cuanto más claro era, más oscura la tinta
        local k = max(0, min(1, (M - 0.40) / 0.55))
        return 0.50 - 0.34 * k, 0.39 - 0.30 * k, 0.25 - 0.22 * k
    end
    local l = Lum(r, g, b)
    if l <= 0.29 then return r, g, b end
    local q = m * 0.75                      -- más saturación: sobre papel los colores se lavan
    r, g, b = r - q, g - q, b - q
    if r > 0.6 * M and g > 0.45 * M and b < 0.5 * M then g = g * 0.72 end   -- amarillos: a bronce, no a oliva
    l = Lum(r, g, b)
    local k = l > 0.25 and 0.25 / l or 1
    return r * k, g * k, b * k
end
-- tinta -> texto para fondo oscuro
local function TextoOscuro(r, g, b)
    local l = Lum(r, g, b)
    if l >= 0.45 then return r, g, b end
    local M, m = max(r, g, b), min(r, g, b)
    local sat = M > 0 and (M - m) / M or 0
    local pal = Tema.skin.pal.ui
    if sat < 0.2 or (r >= g and g >= b and g > r * 0.42 and l < 0.36) then
        local c = l < 0.17 and pal.text or pal.dim
        return c[1], c[2], c[3]
    end
    local k = 1 / M
    r, g, b = r * k, g * k, b * k
    l = Lum(r, g, b)
    if l < 0.50 then local w = (0.50 - l) / (1 - l); r, g, b = r + (1 - r) * w, g + (1 - g) * w, b + (1 - b) * w end
    return r, g, b
end
Tema.TextoClaro, Tema.TextoOscuro = TextoClaro, TextoOscuro
local MapTexto = function(r, g, b) return r, g, b end

local HEX = setmetatable({}, { __index = function(t, k)
    local r, g, b = tonumber(k:sub(1, 2), 16), tonumber(k:sub(3, 4), 16), tonumber(k:sub(5, 6), 16)
    r, g, b = MapTexto(r / 255, g / 255, b / 255)
    local v = string.format("|cff%02x%02x%02x", floor(max(0, min(1, r)) * 255 + 0.5), floor(max(0, min(1, g)) * 255 + 0.5), floor(max(0, min(1, b)) * 255 + 0.5))
    t[k] = v
    return v
end })
local function Hex(s)
    if type(s) ~= "string" or not s:find("|c", 1, true) then return s end
    return (s:gsub("|c%x%x(%x%x%x%x%x%x)", HEX))
end
Tema.Hex = Hex

-- fondos planos: devuelve el color traducido
local function Opaco(f)
    local p = f.GetParent and f:GetParent()
    return p == UIParent or p == WorldFrame
end
local function FondoClaro(r, g, b, a)
    a = a or 1
    local M, m = max(r, g, b), min(r, g, b)
    if M >= 0.36 then return r, g, b, a end
    if M > 0.10 and (M - m) / M > 0.5 then return r / M, g / M, b / M, a * 0.20 end   -- tintes: rojo oscuro, verde oscuro...
    if M < 0.06 then return 0.42, 0.27, 0.12, a * 0.16 end
    return 1, 0.94, 0.78, a * 0.30
end
local function FondoOscuro(r, g, b, a)
    a = a or 1
    local M, m = max(r, g, b), min(r, g, b)
    if M < 0.5 or (M - m) / M > 0.55 then return r, g, b, a end
    local c = Tema.skin.pal.ui
    c = a < 0.5 and c.sunk or c.panel
    return c[1], c[2], c[3], max(a, 0.6)
end
local MapFondo = function(r, g, b, a) return r, g, b, a end
local MapBorde = MapFondo
local MapTextura = MapFondo

-------------------------------------------------------------------------------
-- Adaptadores (funciones compartidas que se ponen en cada objeto)
-------------------------------------------------------------------------------
local FS   -- métodos de FontString
local function fsColor(self, r, g, b, a) r, g, b = MapTexto(r, g, b); return FS.SetTextColor(self, r, g, b, a or 1) end
local function fsText(self, s) return FS.SetText(self, Hex(s)) end
local function fsFormat(self, f, ...) return FS.SetText(self, Hex(string.format(f, ...))) end
local function frBg(self, r, g, b, a)
    r, g, b, a = MapFondo(r, g, b, a)
    if a < 0.9 and a > 0 and Tema.light and Opaco(self) then r, g, b, a = 0.88, 0.77, 0.58, 1 end
    return getmetatable(self).__index.SetBackdropColor(self, r, g, b, a)
end
local function frEdge(self, r, g, b, a)
    r, g, b, a = MapBorde(r, g, b, a)
    return getmetatable(self).__index.SetBackdropBorderColor(self, r, g, b, a)
end
local function txColor(self, r, g, b, a)
    r, g, b, a = MapTextura(r, g, b, a)
    return getmetatable(self).__index.SetVertexColor(self, r, g, b, a)
end

-- tono: el de las piezas que lo crean, "oscuro" (WGS, Boss Loot) o "claro" (Pathwatch)
local function Cambia(tono) return Tema.skin and not Tema.crudo and (tono == "oscuro") == Tema.light end
Tema.Cambia = Cambia
function Tema.Texto(fs, tono)
    if not Cambia(tono) then return fs end
    FS = FS or getmetatable(fs).__index
    fs.SetTextColor, fs.SetText, fs.SetFormattedText = fsColor, fsText, fsFormat
    if Tema.light then fs:SetShadowColor(0, 0, 0, 0) else fs:SetShadowOffset(1, -1); fs:SetShadowColor(0, 0, 0, 0.9) end
    return fs
end
function Tema.Marco(f, tono)
    if Cambia(tono) then f.SetBackdropColor, f.SetBackdropBorderColor = frBg, frEdge end
    return f
end
function Tema.Textura(t, tono)
    if Cambia(tono) then t.SetVertexColor = txColor end
    return t
end
-- ejecuta una función de creación sin traducir nada (textos sobre botones, iconos y elementos sobre el mundo)
function Tema.Crudo(fn, ...)
    local antes = Tema.crudo
    Tema.crudo = true
    local a = fn(...)
    Tema.crudo = antes
    return a
end

-------------------------------------------------------------------------------
-- Aplicar
-------------------------------------------------------------------------------
local function Copia(dst, src)
    if not dst or not src then return end
    for k, c in pairs(src) do
        if type(c) == "table" then
            dst[k] = dst[k] or {}
            dst[k][1], dst[k][2], dst[k][3], dst[k][4] = c[1], c[2], c[3], c[4]
        else dst[k] = c end
    end
end
function Tema.Aplicar()
    if Tema.skin then return end
    local skin = Tema.SKINS[1]
    Tema.skin, Tema.light = skin, skin.light
    if skin.light then
        MapTexto, MapFondo = TextoClaro, FondoClaro
        MapBorde = function(r, g, b, a)
            local M, m = max(r, g, b), min(r, g, b)
            if M < 0.75 and (M == 0 or (M - m) / M < 0.40) then return 0.50, 0.35, 0.17, a or 1 end
            return r, g, b, a or 1
        end
        MapTextura = function(r, g, b, a)
            a = a or 1
            local M, m = max(r, g, b), min(r, g, b)
            if M > 0.9 and m > 0.85 and a < 0.35 then return 0.45, 0.30, 0.15, min(1, a * 2.5) end
            if M < 0.36 and (M < 0.08 or (M - m) / M < 0.5) then return 0.42, 0.27, 0.12, a * 0.45 end
            return r, g, b, a
        end
    else
        MapTexto, MapFondo, MapTextura = TextoOscuro, FondoOscuro, FondoOscuro
        MapBorde = function(r, g, b, a)
            if r >= g and g >= b and r < 0.72 and r - b > 0.12 and g > r * 0.45 then local c = skin.borde; return c[1], c[2], c[3], a or 1 end
            return r, g, b, a or 1
        end
    end
    local UI, PW = W.UI, WGSMedios
    if UI then
        if skin.nativo ~= "ui" then Copia(UI.C, skin.pal.ui) end
        Copia(UI.T, skin.ui)
    end
    if PW then
        Copia(PW.C, skin.pal.pw); Copia(PW.RETAIL, skin.pal.retail); Copia(PW.GUIA, skin.guia)
    end
end

function Tema.Elegida() return "wargames" end
function Tema.PorClave(k) return PORCLAVE[k] end
