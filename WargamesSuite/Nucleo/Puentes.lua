--[[
    Wargames Suite 7 - puentes
    Las secciones de WGS y los módulos de Medios se escribieron para la ventana de su propio addon. Aquí se les da
    lo mismo que tenían, apuntando al Cuartel: abrir, cabeceras, comandos, atajos y un solo botón de minimapa.
]]
local W = WGS
local UI, Libro = W.UI, W.Libro
local PW = WGSMedios

-------------------------------------------------------------------------------
-- Secciones de WGS
-------------------------------------------------------------------------------
function W:PageHead(p) p.body = p; return p end         -- el título lo pone el Cuartel
function W:Frame() return Libro.F end
function W:Show(key) Libro.Abrir(key and (key:find(":", 1, true) and key or "wgs:" .. key) or nil) end
W.Select = W.Show
function W:Toggle() if Libro.EsVisible() then Libro.F:Hide() else Libro.Abrir() end end
function W:RefreshSide() Libro.RefrescarLado() end

-------------------------------------------------------------------------------
-- Módulos de Medios
-------------------------------------------------------------------------------
local L = PW.L
function PW.ModuleName(m) return m.name or L["M_" .. m.key] end
function PW.ModuleDesc(m) return m.desc or L["D_" .. m.key] end
function PW.Available(m)
    if m.core then return true end
    return PW.loaded and PW.loaded[m.key] and not m.failed
end
function PW.Hub() return Libro.F end
function PW.Show(key) Libro.Abrir(key and "pw:" .. key or nil) end
PW.Select = PW.Show
function PW.Toggle() W:Toggle() end
PW.ApplyHubLook = Libro.Escala
function PW.ApplyMinimap() W:ApplyMinimap() end
-- la cabecera es la del Cuartel: aquí solo el hueco de la derecha donde cada módulo pone sus botones
function PW.PageHeader(p, _, reserva)
    local h = CreateFrame("Frame", nil, p); h:SetHeight(42)
    h:SetPoint("BOTTOMLEFT", p, "TOPLEFT", 0, 8); h:SetPoint("BOTTOMRIGHT", p, "TOPRIGHT", 0, 8)
    h:SetFrameLevel(p:GetFrameLevel() + 3)
    p.header, p.body, p.reserva = h, p, reserva
    return p, h
end
function PW.ClassIcon(tex, cls) UI.ClassIcon(tex, cls or select(2, UnitClass("player"))) end

-- /pwm es de Pathwatch Media (desde la 7.0.1 la Suite ya no lo usa)

-------------------------------------------------------------------------------
-- Botón del minimapa: redondo, con el orbe del logo y aro de acero
-------------------------------------------------------------------------------
local mm
local function Place()
    local a = math.rad(W.db.minimap.angle or 215)
    mm:ClearAllPoints()
    mm:SetPoint("CENTER", Minimap, "CENTER", math.cos(a) * 80, math.sin(a) * 80)
end
local AYUDA = { "Clic: abrir el Cuartel", "Clic derecho: Red Wargames", "Mayús+clic: montura aleatoria", "Mayús+clic derecho: mascota aleatoria",
    "Ctrl+clic: Salón de la Fama", "Arrastrar: mover" }
local function Arrastre()
    local mx, my = Minimap:GetCenter()
    local cx, cy = GetCursorPosition()
    local s = Minimap:GetEffectiveScale()
    W.db.minimap.angle = math.deg(math.atan2(cy / s - my, cx / s - mx))
    Place()
end
W:OnLogin(function()
    mm = CreateFrame("Button", "WGSMinimapButton", Minimap)
    mm:SetSize(34, 34); mm:SetFrameStrata("MEDIUM"); mm:SetFrameLevel(Minimap:GetFrameLevel() + 8)
    local orb = mm:CreateTexture(nil, "BACKGROUND"); orb:SetTexture(UI.T.orb); orb:SetPoint("TOPLEFT", 5, -5); orb:SetPoint("BOTTOMRIGHT", -5, 5)
    local ring = mm:CreateTexture(nil, "OVERLAY"); ring:SetTexture(UI.T.ring); ring:SetAllPoints()
    local hl = mm:CreateTexture(nil, "HIGHLIGHT"); hl:SetTexture(UI.T.glow); hl:SetBlendMode("ADD"); hl:SetAllPoints(); hl:SetVertexColor(0.42, 0.84, 1, 0.6)
    mm:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    mm:RegisterForDrag("LeftButton", "RightButton")
    mm:SetScript("OnClick", function(_, btn)
        if btn == "RightButton" and IsShiftKeyDown() then if W.Mascotas then W.Mascotas:Aleatoria() end
        elseif btn == "RightButton" then Libro.Abrir("wgs:red")
        elseif IsShiftKeyDown() and PathwatchMedia_RandomMount then PathwatchMedia_RandomMount()
        elseif IsControlKeyDown() then Libro.Abrir("wgs:fama")
        else W:Toggle() end
    end)
    mm:SetScript("OnDragStart", function(self) self:SetScript("OnUpdate", Arrastre) end)
    mm:SetScript("OnDragStop", function(self) self:SetScript("OnUpdate", nil) end)
    mm:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_LEFT")
        GameTooltip:AddLine("Wargames Suite", 0.42, 0.84, 1)
        GameTooltip:AddLine("El Cuartel de la Comunidad Wargames", 0.8, 0.8, 0.8)
        if W.Red then GameTooltip:AddLine(format("%d en la Red Wargames", W.Red:Conectados()), 0.4, 1, 0.5) end
        local ev = W.Agenda and W.Agenda:Proximo()
        if ev then GameTooltip:AddLine("Próximo: " .. ev.titulo .. " · " .. W.Fecha(ev.t, true), 1, 0.82, 0.3) end
        GameTooltip:AddLine(" ")
        for _, s in ipairs(AYUDA) do GameTooltip:AddLine(s, 1, 1, 1) end
        GameTooltip:Show()
    end)
    mm:SetScript("OnLeave", function() GameTooltip:Hide() end)
    Place()
    W:ApplyMinimap()
end)
function W:ApplyMinimap() if mm then if W.db.minimap.show then mm:Show() else mm:Hide() end end end

-------------------------------------------------------------------------------
-- Atajos de teclado (Opciones > Atajos > Wargames Suite)
-------------------------------------------------------------------------------
BINDING_HEADER_WARGAMESSUITE = "Wargames Suite"
BINDING_NAME_WARGAMESSUITE_TOGGLE = "Abrir el Cuartel"
BINDING_NAME_WARGAMESSUITE_RED = "Abrir la Red Wargames"
BINDING_NAME_PATHWATCHMEDIA_MOUNT = "Montura aleatoria"
BINDING_NAME_WARGAMESSUITE_MASCOTA = "Mascota aleatoria"
