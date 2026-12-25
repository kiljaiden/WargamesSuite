--[[
    Pathwatch Media - monturas
    Montura aleatoria que elige voladora o de tierra según dónde estés. El tipo se deduce de la
    descripción del hechizo y del nombre, y puedes corregirlo a mano (se respeta siempre).
]]
local PW = WGSMedios
local C = PW.C

local mod = PW.RegisterModule({ key = "Mount", group = "CHAR", slash = "monturas", icon = "Interface\\Icons\\Ability_Mount_RidingHorse",
    name = "Monturas",
    desc = "Montura aleatoria voladora o de tierra según la zona. Elige cuáles entran en el sorteo." })

PW.Chunk("Mount", function()
    local function DB()
        PathwatchMountDB = PathwatchMountDB or {}
        PathwatchMountDB.mounts = PathwatchMountDB.mounts or {}
        return PathwatchMountDB
    end

    -- palabras que delatan una montura voladora en la descripción del hechizo o en el nombre
    local AIR_TEXT = { "Terrallende", "Rasganorte", "Outland", "Northrend", "volador", "voladora", "flying", "vuela",
        "cambia según", "changes depending", "habilidad de equitación y la ubicación", "Riding skill and location" }
    local AIR_NAME = { "Draco", "Dragón", "Grifo", "Dracoleón", "Hipogrifo", "Raya", "Fénix", "Máquina voladora", "Alfombra",
        "Murciélago", "Invencible", "decapitado", "Cohete", "Escoba", "Corcel del viento", "Jinete del viento", "Vermis", "Vencedor",
        "alado", "Alado", "Dracohalcón", "Drake", "Gryphon", "Wyvern", "Hippogryph", "Ray", "Phoenix", "Carpet", "Proto", "Rocket",
        "Broom", "Celestial", "Wind Rider", "Windrider", "Wyrm", "Vanquisher", "Winged", "Horseman", "Al'ar", "Netherdrake", "Nether Ray" }

    local tip = CreateFrame("GameTooltip", "PathwatchMediaMountScan", nil, "GameTooltipTemplate")
    tip:SetOwner(WorldFrame, "ANCHOR_NONE")
    local function Has(text, list) for _, w in ipairs(list) do if text:find(w, 1, true) then return true end end end
    local function Guess(spellID, name)
        tip:ClearLines()
        tip:SetHyperlink("spell:" .. spellID)
        for i = 2, tip:NumLines() do
            local fs = _G["PathwatchMediaMountScanTextLeft" .. i]
            local t = fs and fs:GetText()
            if t and Has(t, AIR_TEXT) then return true end
        end
        return Has(name or "", AIR_NAME) and true or false
    end

    local function Refresh()
        local db = DB()
        for i = 1, GetNumCompanions("MOUNT") do
            local _, name, spellID, icon = GetCompanionInfo("MOUNT", i)
            if spellID then
                local m = db.mounts[spellID]
                if not m then m = { enabled = true }; db.mounts[spellID] = m end
                m.name, m.icon, m.index = name, icon, i
                if m.manual == nil then m.isAir = Guess(spellID, name) end
            end
        end
    end

    local function KnowsSpell(id)
        local want = GetSpellInfo(id)
        if not want then return false end
        for tab = 1, GetNumSpellTabs() do
            local _, _, off, n = GetSpellTabInfo(tab)
            for i = off + 1, off + n do if GetSpellName(i, "spell") == want then return true end end
        end
        return false
    end
    local KRASUS = { ["Krasus' Landing"] = true, ["Alto de Krasus"] = true, ["Aterrizaje de Krasus"] = true, ["Pista de Krasus"] = true }
    local function CanFly()
        if not IsFlyableArea() then return false end
        SetMapToCurrentZone()
        local cont = GetCurrentMapContinent()
        if cont == 4 and not KnowsSpell(54197) then return false end   -- Rasganorte sin Vuelo en clima frío
        local zone = GetRealZoneText()
        if (zone == "Dalaran") and not KRASUS[GetSubZoneText()] then return false end
        return true
    end

    function PathwatchMedia_RandomMount()
        if IsMounted() then Dismount() return end
        if InCombatLockdown() then UIErrorsFrame:AddMessage("No puedes montar en combate.", 1, 0.2, 0.2) return end
        Refresh()
        local fly = CanFly()
        local pick = {}
        for _, m in pairs(DB().mounts) do
            if m.enabled and m.index and (m.isAir and true or false) == fly then pick[#pick + 1] = m.index end
        end
        if #pick == 0 and fly then  -- sin voladoras: vale una de tierra
            for _, m in pairs(DB().mounts) do if m.enabled and m.index and not m.isAir then pick[#pick + 1] = m.index end end
        end
        if #pick == 0 then UIErrorsFrame:AddMessage("No hay monturas elegidas para esta zona.", 1, 0.2, 0.2) return end
        CallCompanion("MOUNT", pick[math.random(#pick)])
    end
    SLASH_PATHWATCHMOUNT1 = "/montura"
    SlashCmdList["PATHWATCHMOUNT"] = PathwatchMedia_RandomMount

    local function List(filter)
        local out = {}
        for id, m in pairs(DB().mounts) do
            if m.index and (filter == "all" or (filter == "air") == (m.isAir and true or false)) then out[#out + 1] = m; m.id = id end
        end
        table.sort(out, function(a, b) return (a.name or "") < (b.name or "") end)
        return out
    end
    mod.status = function()
        local n, a = 0, 0
        for _, m in pairs(DB().mounts) do if m.index and m.enabled then n = n + 1; if m.isAir then a = a + 1 end end end
        return format("%d en el sorteo (%d voladoras)", n, a)
    end

    local filter = "all"
    mod.build = function(p)
        local body = PW.PageHeader(p, mod, 420)
        local go = PW.Button(p.header, "Montar ahora", 120, 24, "accent"); go:SetPoint("RIGHT", -12, 0)
        go:SetScript("OnClick", PathwatchMedia_RandomMount)
        local none = PW.Button(p.header, "Ninguna", 80, 24); none:SetPoint("RIGHT", go, "LEFT", -6, 0)
        local all = PW.Button(p.header, "Todas", 80, 24); all:SetPoint("RIGHT", none, "LEFT", -6, 0)
        all:SetScript("OnClick", function() for _, m in ipairs(List(filter)) do m.enabled = true end; mod.refresh(p) end)
        none:SetScript("OnClick", function() for _, m in ipairs(List(filter)) do m.enabled = false end; mod.refresh(p) end)
        p.tabs = {}
        for i, e in ipairs({ { "all", "Todas" }, { "air", "Voladoras" }, { "ground", "De tierra" } }) do
            local b = PW.Button(body, e[2], 120, 24); b:SetPoint("TOPLEFT", 12 + (i - 1) * 124, -10)
            b:SetScript("OnClick", function() filter = e[1]; mod.refresh(p) end)
            b.key = e[1]; p.tabs[i] = b
        end
        p.info = PW.Text(body, 11, C.dim, "body"); p.info:SetPoint("LEFT", p.tabs[3], "RIGHT", 16, 0)
        p.info:SetText("Atajo: Opciones > Atajos > Wargames Suite  ·  /montura  ·  Mayús+clic en el icono")
        local box = CreateFrame("Frame", nil, body); box:SetPoint("TOPLEFT", 12, -42); box:SetPoint("BOTTOMRIGHT", -12, 12)
        PW.Flat(box, C.sunk, C.border)
        p.list = PW.List(box, 30, function(list)
            local r = CreateFrame("Frame", nil, list)
            local hl = PW.Tex(r, "BACKGROUND", { 1, 1, 1 }, 0.03); hl:SetPoint("TOPLEFT", 0, -1); hl:SetPoint("BOTTOMRIGHT", 0, 1)
            r.ck = PW.Check(r, "", function() return r.data and r.data.enabled end, function(v) r.data.enabled = v end)
            r.ck:SetPoint("LEFT", 8, 0)
            r.ic = r:CreateTexture(nil, "ARTWORK"); r.ic:SetSize(24, 24); r.ic:SetPoint("LEFT", 32, 0); r.ic:SetTexCoord(0.08, 0.92, 0.08, 0.92)
            r.n = PW.Text(r, 12, C.text, "body"); r.n:SetPoint("LEFT", r.ic, "RIGHT", 10, 0)
            r.t = PW.Button(r, "", 120, 22); r.t:SetPoint("RIGHT", -8, 0)
            r.t:SetScript("OnClick", function() r.data.isAir = not r.data.isAir; r.data.manual = true; mod.refresh(p) end)
            r.auto = PW.Button(r, "Auto", 50, 22); r.auto:SetPoint("RIGHT", r.t, "LEFT", -4, 0)
            r.auto:SetScript("OnClick", function() r.data.manual = nil; Refresh(); mod.refresh(p) end)
            return r
        end, function(list, r, d)
            r.ck:Update(); r.ic:SetTexture(d.icon); r.n:SetText(d.name or "?")
            r.t:SetLabel((d.isAir and "Voladora" or "De tierra") .. (d.manual and " *" or ""))
            if d.manual then r.auto:Show() else r.auto:Hide() end
        end)
        p.list:SetPoint("TOPLEFT", 4, -4); p.list:SetPoint("BOTTOMRIGHT", -2, 4)
    end
    mod.refresh = function(p)
        Refresh()
        for _, b in ipairs(p.tabs) do b:SetBackdropBorderColor(unpack(b.key == filter and C.accent or C.border)) end
        p.list:SetData(List(filter))
    end
end)
