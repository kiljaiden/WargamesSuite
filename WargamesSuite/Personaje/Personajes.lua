--[[
    Wargames Suite 7 - Personajes
    Todos tus personajes de la cuenta en una ficha: nivel, oro, GearScore, profesiones y bandas ya hechas esta semana.
    Se apunta solo al entrar con cada uno y al cambiar algo (oro, nivel, profesiones, bloqueos).
]]
local W = WGS
local UI = W.UI
local C = UI.C
local PJ = {}
W.Personajes = PJ
local me, reino = UnitName("player"), GetRealmName()

local function Lista() W.db.pjs[reino] = W.db.pjs[reino] or {}; return W.db.pjs[reino] end

local SECUNDARIAS = { [PROFESSIONS_COOKING or "Cocina"] = true, [PROFESSIONS_FIRST_AID or "Primeros auxilios"] = true, [PROFESSIONS_FISHING or "Pesca"] = true }
local function Profesiones()
    local out = {}
    local cab
    for i = 1, GetNumSkillLines() do
        local nombre, esCab, _, rango, _, _, maximo = GetSkillLineInfo(i)
        if esCab then cab = i
        elseif cab and maximo and maximo > 1 and (rango or 0) > 0 then
            -- las profesiones son las líneas con tope de 75/150/300/375/450
            if maximo == 75 or maximo == 150 or maximo == 225 or maximo == 300 or maximo == 375 or maximo == 450 then
                out[#out + 1] = { nombre, rango, maximo, SECUNDARIAS[nombre] and true or nil }
            end
        end
    end
    table.sort(out, function(a, b) if (a[4] or false) ~= (b[4] or false) then return not a[4] end return a[1] < b[1] end)
    return out
end
local function Bloqueos()
    local out = {}
    for i = 1, GetNumSavedInstances() do
        local nombre, _, reset, dif, bloq, _, _, banda, maxJug, difNombre = GetSavedInstanceInfo(i)
        if bloq and reset and reset > 0 and banda then out[#out + 1] = { nombre, maxJug or 0, difNombre or "", time() + reset } end
    end
    return out
end

function PJ.Guardar()
    local _, cls = UnitClass("player")
    local x = Lista()[me] or {}
    x.clase, x.nivel, x.oro = cls, UnitLevel("player"), GetMoney()
    x.raza = UnitRace("player")
    x.hermandad = GetGuildInfo("player")
    x.zona = GetRealZoneText()
    local mio = W.GearScore and W.GearScore.mio
    if mio and mio.gs then x.gs = mio.gs end
    x.prof = Profesiones()
    x.t = time()
    Lista()[me] = x
end
local function Bloq() local x = Lista()[me]; if x then x.bandas = Bloqueos() end end

W:OnLogin(function()
    PJ.Guardar()
    RequestRaidInfo()
    W:After(10, PJ.Guardar)
end)
W:On("PLAYER_MONEY", function() local x = Lista()[me]; if x then x.oro = GetMoney() end end)
W:On("PLAYER_LEVEL_UP", function() W:After(1, PJ.Guardar) end)
W:On("SKILL_LINES_CHANGED", function() W:After(1, PJ.Guardar) end)
W:On("UPDATE_INSTANCE_INFO", Bloq)
W:On("PLAYER_LOGOUT", function() pcall(PJ.Guardar) end)

function PJ.Total()
    local t = 0
    for _, x in pairs(Lista()) do t = t + (x.oro or 0) end
    return t
end

-------------------------------------------------------------------------------
-- Página
-------------------------------------------------------------------------------
local S = W:RegisterSection({
    key = "personajes", name = "Personajes", slash = "pjs", order = 82, icon = "Interface\\Icons\\INV_Misc_GroupLooking",
    desc = "Todos tus personajes: nivel, oro, GearScore, profesiones y las bandas que ya hicieron esta semana.",
})
S.status = function() local n = 0; for _ in pairs(Lista()) do n = n + 1 end return n .. " personajes · " .. W.Oro(PJ.Total()) end

local p
S.build = function(page)
    p = page
    W:PageHead(p)
    local cab = CreateFrame("Frame", nil, p); cab:SetPoint("TOPLEFT"); cab:SetPoint("TOPRIGHT"); cab:SetHeight(56)
    UI.Panel(cab, { 0.10, 0.08, 0.03, 0.9 }, { 0.62, 0.48, 0.18, 0.9 })
    local g = cab:CreateTexture(nil, "BACKGROUND", nil, 1); g:SetTexture(UI.T.glow); g:SetBlendMode("ADD"); g:SetVertexColor(1, 0.8, 0.3, 0.12); g:SetAllPoints()
    local ic = cab:CreateTexture(nil, "ARTWORK"); ic:SetSize(36, 36); ic:SetPoint("LEFT", 12, 0); ic:SetTexture("Interface\\Icons\\INV_Misc_Coin_02"); ic:SetTexCoord(0.08, 0.92, 0.08, 0.92)
    p.oro = UI.Text(cab, 22, UI.ORO); p.oro:SetPoint("LEFT", ic, "RIGHT", 12, 6)
    p.oroS = UI.Text(cab, 11, C.dim, "body"); p.oroS:SetPoint("TOPLEFT", p.oro, "BOTTOMLEFT", 0, -2)
    p.resumen = UI.Text(cab, 12, C.text, "body"); p.resumen:SetPoint("RIGHT", -14, 0); p.resumen:SetJustifyH("RIGHT")

    p.lista = UI.Lista(p, 96, function(r)
        UI.Panel(r, { 0.05, 0.055, 0.07, 0.9 }, { 0.20, 0.23, 0.29, 1 })
        r:SetHeight(90)
        r.ic = r:CreateTexture(nil, "ARTWORK"); r.ic:SetSize(52, 52); r.ic:SetPoint("TOPLEFT", 12, -12)
        r.nom = UI.Text(r, 16, { 1, 1, 1 }); r.nom:SetPoint("TOPLEFT", r.ic, "TOPRIGHT", 12, -2)
        r.sub = UI.Text(r, 11, C.dim, "body"); r.sub:SetPoint("TOPLEFT", r.nom, "BOTTOMLEFT", 0, -4)
        r.visto = UI.Text(r, 10, C.dim, "body"); r.visto:SetPoint("TOPLEFT", r.sub, "BOTTOMLEFT", 0, -4)
        r.oro = UI.Text(r, 14, UI.ORO, "body"); r.oro:SetPoint("TOPLEFT", 300, -14); r.oro:SetWidth(140); r.oro:SetJustifyH("RIGHT")
        r.gs = UI.Text(r, 12, C.text, "body"); r.gs:SetPoint("TOPRIGHT", r.oro, "BOTTOMRIGHT", 0, -6); r.gs:SetJustifyH("RIGHT")
        r.prof = UI.Text(r, 11, C.text, "body"); r.prof:SetPoint("TOPLEFT", 470, -12); r.prof:SetWidth(210); r.prof:SetJustifyV("TOP"); r.prof:SetSpacing(2)
        r.band = UI.Text(r, 11, C.text, "body"); r.band:SetPoint("TOPLEFT", 690, -12); r.band:SetPoint("RIGHT", -40, 0); r.band:SetJustifyV("TOP"); r.band:SetSpacing(2)
        r.borrar = CreateFrame("Button", nil, r); r.borrar:SetSize(18, 18); r.borrar:SetPoint("TOPRIGHT", -8, -8)
        local x = UI.Text(r.borrar, 12, C.bad); x:SetPoint("CENTER"); x:SetText("x")
        UI.Tooltip(r.borrar, "Olvidar este personaje", "Lo quita de la lista. Vuelve solo si entras con él.")
        r.borrar:SetScript("OnClick", function(self) local d = self:GetParent().dato; if d and d.nombre ~= me then Lista()[d.nombre] = nil; S.refresh(p) end end)
    end, function(r, x)
        UI.ClassIcon(r.ic, x.clase)
        r.nom:SetText(W.ColorName(x.nombre, x.clase) .. (x.nombre == me and "  |cff6bd6ff(conectado)|r" or ""))
        r.sub:SetText(format("Nivel %d %s%s", x.nivel or 0, x.raza or "", x.hermandad and ("  ·  <" .. x.hermandad .. ">") or ""))
        r.visto:SetText((x.zona and (x.zona .. "  ·  ") or "") .. (x.nombre == me and "ahora" or W.Hace(x.t)))
        r.oro:SetText(W.Oro(x.oro))
        r.gs:SetText(x.gs and ("GS " .. (W.GSTablas and W.GSTablas.Hex(x.gs) or "") .. x.gs .. "|r") or "|cff666666GS -|r")
        local pr = {}
        for _, q in ipairs(x.prof or {}) do
            local col = q[2] >= q[3] and "|cff55ff77" or "|cffd8dde6"
            pr[#pr + 1] = format("%s%s|r |cff8a949e%d/%d|r", col, q[1], q[2], q[3])
        end
        r.prof:SetText(#pr > 0 and table.concat(pr, "\n") or "|cff666666Sin profesiones apuntadas|r")
        local b = {}
        for _, q in ipairs(x.bandas or {}) do
            if q[4] > time() then b[#b + 1] = format("|TInterface\\RaidFrame\\ReadyCheck-NotReady:12|t %s %d%s", q[1], q[2], q[3] ~= "" and (" " .. q[3]) or "") end
        end
        r.band:SetText(#b > 0 and ("|cffff9955Bandas hechas:|r\n" .. table.concat(b, "\n", 1, math.min(#b, 4)) .. (#b > 4 and ("\n|cff8a949e... y " .. (#b - 4) .. " más|r") or ""))
            or "|cff55ff77Sin bandas hechas esta semana|r")
        if x.nombre ~= me then r.borrar:Show() else r.borrar:Hide() end
    end)
    p.lista:SetPoint("TOPLEFT", cab, "BOTTOMLEFT", 0, -12); p.lista:SetPoint("BOTTOMRIGHT")
end
S.refresh = function(page)
    page = page or p
    PJ.Guardar()
    local d, niv80 = {}, 0
    for n, x in pairs(Lista()) do
        local y = { nombre = n }; for k, v in pairs(x) do y[k] = v end
        d[#d + 1] = y
        if (x.nivel or 0) >= 80 then niv80 = niv80 + 1 end
    end
    table.sort(d, function(a, b) if a.nombre == me then return true elseif b.nombre == me then return false end return (a.nivel or 0) > (b.nivel or 0) end)
    page.lista:SetData(d)
    page.oro:SetText(W.Oro(PJ.Total()))
    page.oroS:SetText("Oro de todos tus personajes en " .. reino)
    page.resumen:SetText(format("%d personajes  ·  %d de nivel 80", #d, niv80))
end
