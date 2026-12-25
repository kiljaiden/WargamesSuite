--[[
    Wargames Suite 7 - Vigía de versiones
    Cada addon de la comunidad, la versión que llevas y la más nueva que se ha visto en la Red (y quién la lleva).
    Si alguien lleva una más nueva de un addon que tienes, la Suite te avisa una vez en el chat.
]]
local W = WGS
local UI, R = W.UI, W.Red
local C = UI.C

local S = W:RegisterSection({
    key = "versiones", name = "Vigía de versiones", slash = "versiones", order = 50, icon = "Interface\\Icons\\INV_Misc_Spyglass_02",
    desc = "Tus addons de la comunidad frente a las versiones más nuevas que lleva la gente de la Red.",
})
local function Pendientes()
    local n = 0
    for _, a in ipairs(R.CATALOGO) do
        local mia, v = R.MiVersion(a[1]), W.db.red.versiones[a[1]]
        if mia and v and W.CompararVersion(v.v, mia) > 0 then n = n + 1 end
    end
    return n
end
S.status = function() local n = Pendientes(); return n > 0 and (n .. " por actualizar") or "todo al día" end
S.badge = function() local n = Pendientes(); return n > 0 and ("|cffff6655" .. n .. "|r") or nil end

local function Quienes(cod)
    local por = {}
    for nombre, t in pairs(R.addons) do
        local v = t[cod]
        if v then por[v] = por[v] or {}; table.insert(por[v], nombre) end
    end
    local out = {}
    for v, l in pairs(por) do table.sort(l); out[#out + 1] = { v = v, gente = l } end
    table.sort(out, function(a, b) return W.CompararVersion(a.v, b.v) > 0 end)
    return out
end

S.build = function(p)
    W:PageHead(p)
    local top = UI.Tarjeta(p, "Cómo funciona", "Interface\\Icons\\INV_Misc_Note_06"); top:SetPoint("TOPLEFT"); top:SetPoint("TOPRIGHT"); top:SetHeight(78)
    local t = UI.Text(top.cuerpo, 12, C.text, "body"); t:SetPoint("TOPLEFT"); t:SetPoint("RIGHT", -150, 0); t:SetJustifyV("TOP")
    t:SetText("Cada vez que entras, la Suite cuenta a la Red qué versiones llevas de los addons de la comunidad, y escucha las de los demás. "
        .. "Así sabes enseguida si hay una versión nueva y quién te la puede pasar. Pasa el ratón por una fila para ver quién lleva cada versión.")
    local b = UI.Button(top.cuerpo, "Preguntar ahora", 130, 26, "red", function() R:PedirVersiones(); W:Print("Pidiendo versiones a la Red...") end)
    b:SetPoint("RIGHT", 0, 0)

    local cols = UI.Columnas(p, { { "Addon", 36, 240 }, { "Tu versión", 290, 110 }, { "La más nueva", 410, 110 }, { "La lleva", 530, 170 }, { "Estado", 710, 230 } })
    cols:SetPoint("TOPLEFT", top, "BOTTOMLEFT", 0, -12); cols:SetPoint("RIGHT", p, "RIGHT", 0, 0)
    p.lista = UI.Lista(p, 30, function(r)
        r.ic = r:CreateTexture(nil, "ARTWORK"); r.ic:SetSize(14, 14); r.ic:SetPoint("LEFT", 12, 0)
        r.nom = UI.Celda(r, 36, 240, 13, { 1, 1, 1 }, nil, "title")
        r.mia = UI.Celda(r, 290, 110, 12)
        r.nueva = UI.Celda(r, 410, 110, 12, UI.ORO)
        r.quien = UI.Celda(r, 530, 170, 12, C.dim)
        r.est = UI.Celda(r, 710, 230, 12)
        r:SetScript("OnEnter", function(self)
            local a = self.dato
            GameTooltip:SetOwner(self, "ANCHOR_RIGHT"); GameTooltip:AddLine(a[3], 1, 1, 1)
            GameTooltip:AddLine("Carpeta: " .. a[2], 0.6, 0.65, 0.7)
            local q = Quienes(a[1])
            if #q == 0 then GameTooltip:AddLine("Nadie de la Red lo ha anunciado todavía.", 0.7, 0.7, 0.7) end
            for i, x in ipairs(q) do
                if i > 8 then break end
                local nombres = table.concat(x.gente, ", ", 1, math.min(#x.gente, 8)) .. (#x.gente > 8 and (" y " .. (#x.gente - 8) .. " más") or "")
                GameTooltip:AddDoubleLine(x.v, nombres, 1, 0.82, 0.3, 0.85, 0.88, 0.92)
            end
            GameTooltip:Show()
        end)
        r:SetScript("OnLeave", function() GameTooltip:Hide() end)
    end, function(r, a)
        local mia, v = R.MiVersion(a[1]), W.db.red.versiones[a[1]]
        r.nom:SetText(a[3])
        r.mia:SetText(mia or "|cff666666no lo tienes|r")
        r.nueva:SetText(v and v.v or "|cff666666-|r")
        r.quien:SetText(v and (v.quien == UnitName("player") and "tú" or v.quien) or "")
        if mia and v and W.CompararVersion(v.v, mia) > 0 then
            r.est:SetText("|cffff6655Hay una versión nueva|r"); r.ic:SetTexture("Interface\\RaidFrame\\ReadyCheck-NotReady")
        elseif mia then r.est:SetText("|cff55ff77Al día|r"); r.ic:SetTexture("Interface\\RaidFrame\\ReadyCheck-Ready")
        else r.est:SetText("|cff8a949eSin instalar|r"); r.ic:SetTexture("Interface\\RaidFrame\\ReadyCheck-Waiting") end
        r:SetAlpha(mia and 1 or 0.6)
    end)
    p.lista:SetPoint("TOPLEFT", cols, "BOTTOMLEFT", 0, -2); p.lista:SetPoint("BOTTOMRIGHT")
    W:Listen("VERSIONES", function() if p:IsShown() then S.refresh(p) end end)
end
S.refresh = function(p)
    local d = {}
    for _, a in ipairs(R.CATALOGO) do d[#d + 1] = a end
    -- primero lo que hay que actualizar, luego lo instalado, luego lo demás
    local function peso(a)
        local mia, v = R.MiVersion(a[1]), W.db.red.versiones[a[1]]
        if mia and v and W.CompararVersion(v.v, mia) > 0 then return 0 end
        return mia and 1 or 2
    end
    table.sort(d, function(a, b) local x, y = peso(a), peso(b); if x ~= y then return x < y end return a[3] < b[3] end)
    p.lista:SetData(d)
end
