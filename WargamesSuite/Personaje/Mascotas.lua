--[[
    Wargames Suite 7 - Mascotas
    Tu colección de mascotas de compañía: favoritas, mascota aleatoria (entre todas o solo las favoritas) y,
    si quieres, que saque una sola cuando no llevas ninguna (nunca en combate, montado, en sigilo, comiendo o en JcJ).
]]
local W = WGS
local UI = W.UI
local C = UI.C
local MA = {}
W.Mascotas = MA
local POR_FILA = 6

local function DB() return W.db.mascotas end
function MA.Lista()
    local out = {}
    for i = 1, GetNumCompanions("CRITTER") do
        local id, nombre, hechizo, icono, activa = GetCompanionInfo("CRITTER", i)
        if nombre then out[#out + 1] = { i = i, id = id, nombre = nombre, hechizo = hechizo, icono = icono, activa = activa, fav = DB().favoritas[hechizo] } end
    end
    table.sort(out, function(a, b) if (a.fav or false) ~= (b.fav or false) then return a.fav end return a.nombre < b.nombre end)
    return out
end
function MA.Activa() for _, m in ipairs(MA.Lista()) do if m.activa then return m end end end
function MA:Aleatoria()
    local l, pool = MA.Lista(), {}
    local soloFav = DB().soloFavoritas
    for _, m in ipairs(l) do if not m.activa and (not soloFav or m.fav) then pool[#pool + 1] = m end end
    if #pool == 0 then for _, m in ipairs(l) do if not m.activa then pool[#pool + 1] = m end end end
    if #pool == 0 then W:Print("No tienes mascotas que sacar.") return end
    local m = pool[math.random(#pool)]
    CallCompanion("CRITTER", m.i)
end

-- sacar una sola si no llevas ninguna
local COMER, BEBER = GetSpellInfo(433), GetSpellInfo(430)
local function PuedeSacar()
    if InCombatLockdown() or IsMounted() or IsStealthed() or UnitIsDeadOrGhost("player") or UnitOnTaxi("player") or UnitInVehicle("player") then return false end
    if UnitCastingInfo("player") or UnitChannelInfo("player") or IsFlying() then return false end
    local _, tipo = IsInInstance()
    if tipo == "pvp" or tipo == "arena" then return false end
    if (COMER and UnitBuff("player", COMER)) or (BEBER and UnitBuff("player", BEBER)) then return false end
    return true
end
W:OnLogin(function()
    W:Every(12, function()
        if DB().auto and GetNumCompanions("CRITTER") > 0 and not MA.Activa() and PuedeSacar() then MA:Aleatoria() end
    end)
end)

-------------------------------------------------------------------------------
-- Página
-------------------------------------------------------------------------------
local S = W:RegisterSection({
    key = "mascotas", name = "Mascotas", slash = "mascotas", order = 86, icon = "Interface\\Icons\\INV_Box_PetCarrier_01",
    desc = "Tu colección de mascotas: favoritas, mascota aleatoria y sacar una sola cuando no llevas ninguna.",
})
S.status = function() return GetNumCompanions("CRITTER") .. " mascotas" end

local p
S.build = function(page)
    p = page
    W:PageHead(p)
    local cab = UI.Tarjeta(p, "Tu colección", "Interface\\Icons\\INV_Box_PetCarrier_01"); cab:SetPoint("TOPLEFT"); cab:SetPoint("TOPRIGHT"); cab:SetHeight(84)
    p.total = UI.Text(cab.cuerpo, 22, UI.ORO); p.total:SetPoint("LEFT", 4, 0)
    p.activa = UI.Text(cab.cuerpo, 12, C.text, "body"); p.activa:SetPoint("LEFT", p.total, "RIGHT", 16, 0)
    local rnd = UI.Button(cab.cuerpo, "Mascota aleatoria", 160, 28, "red", function() MA:Aleatoria() end); rnd:SetPoint("RIGHT", 0, 0)
    local fuera = UI.Button(cab.cuerpo, "Guardar", 90, 28, nil, function() DismissCompanion("CRITTER") end); fuera:SetPoint("RIGHT", rnd, "LEFT", -8, 0)
    p.sf = UI.Check(cab.cuerpo, "Solo favoritas", function() return DB().soloFavoritas end, function(v) DB().soloFavoritas = v end)
    p.sf:SetPoint("RIGHT", fuera, "LEFT", -16, 0)
    p.au = UI.Check(cab.cuerpo, "Sacar una si no llevo", function() return DB().auto end, function(v) DB().auto = v end,
        "Cada pocos segundos, si no llevas mascota y no estás en combate, montado, en sigilo, comiendo, volando ni en JcJ, saca una al azar.")
    p.au:SetPoint("RIGHT", p.sf, "LEFT", -16, 0)

    p.lista = UI.Lista(p, 74, function(r)
        r.t = {}
        for k = 1, POR_FILA do
            local b = CreateFrame("Button", nil, r); b:SetSize(150, 66)
            b:SetPoint("TOPLEFT", (k - 1) * 158, -4)
            UI.Panel(b, { 0.05, 0.055, 0.07, 0.95 }, { 0.20, 0.23, 0.29, 1 })
            local f = UI.Icon(b, 38); f:SetPoint("TOP", 0, -6); b.ic = f.icon
            b.nom = UI.Text(b, 10, C.text, "body"); b.nom:SetPoint("BOTTOM", 0, 5); b.nom:SetWidth(144); b.nom:SetJustifyH("CENTER"); b.nom:SetHeight(12)
            b.star = b:CreateTexture(nil, "OVERLAY"); b.star:SetSize(16, 16); b.star:SetPoint("TOPRIGHT", -4, -4)
            b.star:SetTexture("Interface\\TargetingFrame\\UI-RaidTargetingIcon_1")
            b.on = b:CreateTexture(nil, "OVERLAY"); b.on:SetTexture(UI.T.glow); b.on:SetBlendMode("ADD"); b.on:SetVertexColor(0.3, 1, 0.45, 0.35); b.on:SetAllPoints()
            local hl = b:CreateTexture(nil, "HIGHLIGHT"); hl:SetTexture(UI.T.glow); hl:SetBlendMode("ADD"); hl:SetVertexColor(C.rune[1], C.rune[2], C.rune[3], 0.25); hl:SetAllPoints()
            b:RegisterForClicks("LeftButtonUp", "RightButtonUp")
            b:SetScript("OnClick", function(self, btn)
                local m = self.m; if not m then return end
                if btn == "RightButton" then DB().favoritas[m.hechizo] = not DB().favoritas[m.hechizo] or nil; S.refresh(p)
                elseif m.activa then DismissCompanion("CRITTER") else CallCompanion("CRITTER", m.i) end
            end)
            b:SetScript("OnEnter", function(self)
                if not self.m then return end
                GameTooltip:SetOwner(self, "ANCHOR_RIGHT"); GameTooltip:SetHyperlink("spell:" .. self.m.hechizo)
                GameTooltip:AddLine(" "); GameTooltip:AddLine("Clic: sacar o guardar", 0.42, 0.84, 1); GameTooltip:AddLine("Clic derecho: favorita", 0.42, 0.84, 1)
                GameTooltip:Show()
            end)
            b:SetScript("OnLeave", function() GameTooltip:Hide() end)
            r.t[k] = b
        end
    end, function(r, fila)
        for k = 1, POR_FILA do
            local b, m = r.t[k], fila[k]
            b.m = m
            if m then
                b.ic:SetTexture(m.icono); b.nom:SetText(m.nombre)
                b.star:SetAlpha(m.fav and 1 or 0.12)
                if m.activa then b.on:Show() else b.on:Hide() end
                b:Show()
            else b:Hide() end
        end
    end)
    p.lista:SetPoint("TOPLEFT", cab, "BOTTOMLEFT", 0, -12); p.lista:SetPoint("BOTTOMRIGHT")
    W:On("COMPANION_UPDATE", function() if p:IsShown() then S.refresh(p) end end)
    W:On("COMPANION_LEARNED", function() if p:IsShown() then S.refresh(p) end end)
end
S.refresh = function(page)
    page = page or p
    page.sf:Update(); page.au:Update()
    local l = MA.Lista()
    local filas, cur = {}, nil
    for i, m in ipairs(l) do
        if (i - 1) % POR_FILA == 0 then cur = {}; filas[#filas + 1] = cur end
        cur[#cur + 1] = m
    end
    page.lista:SetData(filas)
    page.lista:Vacio("Aún no tienes mascotas de compañía.")
    local nf = 0
    for _, m in ipairs(l) do if m.fav then nf = nf + 1 end end
    page.total:SetText(#l .. " mascotas")
    local a = MA.Activa()
    page.activa:SetText(format("%d favoritas%s", nf, a and ("  ·  te acompaña |cff55ff77" .. a.nombre .. "|r") or ""))
end
