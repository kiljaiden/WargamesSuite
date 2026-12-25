--[[
    Pathwatch Media - lista BiS
    Basada en Arsenal BiS (Don Arequipa, comunidad Wargames) y BiS-Tooltip (Hellixoid, Dweem, Silver,
    Tyrus), licencia MIT: ver Modules\BiS\LICENSE-ArsenalBiS.txt. Datos en Modules\BiS.

    * Tres fuentes: WoWTBC.gg, Wowhead y la lista de clase; por clase, especialización y fase.
    * Libro: a la izquierda las ranuras con sus seis mejores objetos y las gemas y encantamientos;
      a la derecha el detalle del objeto elegido (procedencia, si lo tienes, ligado...).
    * Imagen de talentos y glifos recomendados (lista de clase).
    * Líneas BiS en la descripción emergente de cualquier objeto y aviso cuando cae uno de tu lista.
    (7.0) Convive con Arsenal BiS, el addon propio: si está cargado, Arsenal pone las líneas en las descripciones y el
    aviso de botín (no salen dos veces) y desde aquí se abre su armería con un botón. La página de la Suite sigue igual.
]]
local PW = WGSMedios
local C = PW.C

local mod = PW.RegisterModule({ key = "BiS", group = "CHAR", slash = "bis", icon = "Interface\\Icons\\INV_Chest_Plate16",
    name = "Lista BiS",
    desc = "Mejor equipo por clase, especialización y fase, con gemas, encantamientos, procedencia y talentos." })

local function Arsenal() return IsAddOnLoaded("ArsenalBiS") end
PW.ArsenalBiS = Arsenal

PW.Chunk("BiS", function()
    local SOURCES = {
        order = { "wowtbc", "wowhead", "hermandad" },
        wowtbc = { label = "WoWTBC.gg", short = "TBC", prefix = "PathwatchArsenal_wowtbc" },
        wowhead = { label = "Wowhead", short = "WH", prefix = "PathwatchArsenal_wh" },
        hermandad = { label = "Lista de clase", short = "Clase", prefix = "PathwatchArsenal_vintage" },
    }
    local function SourceData(key)
        local s = SOURCES[key]
        local lists = s and _G[s.prefix .. "_bislists"]
        if type(lists) ~= "table" then return nil end
        return lists, _G[s.prefix .. "_classes"], _G[s.prefix .. "_phases"]
    end

    local CLASS_ES = {
        ["Death knight"] = "Caballero de la Muerte", ["Druid"] = "Druida", ["Hunter"] = "Cazador", ["Mage"] = "Mago",
        ["Paladin"] = "Paladín", ["Priest"] = "Sacerdote", ["Rogue"] = "Pícaro", ["Shaman"] = "Chamán", ["Warlock"] = "Brujo", ["Warrior"] = "Guerrero" }
    local CLASS_TOKEN = {
        ["Death knight"] = "DEATHKNIGHT", ["Druid"] = "DRUID", ["Hunter"] = "HUNTER", ["Mage"] = "MAGE", ["Paladin"] = "PALADIN",
        ["Priest"] = "PRIEST", ["Rogue"] = "ROGUE", ["Shaman"] = "SHAMAN", ["Warlock"] = "WARLOCK", ["Warrior"] = "WARRIOR" }
    local SPEC_ES = {
        ["Blood tank"] = "Sangre (tanque)", ["Blood dps"] = "Sangre (daño)", ["Frost"] = "Escarcha", ["Unholy"] = "Profano",
        ["Balance"] = "Equilibrio", ["Feral tank"] = "Feral (tanque)", ["Feral dps"] = "Feral (daño)", ["Restoration"] = "Restauración",
        ["Beast mastery"] = "Bestias", ["Marksmanship"] = "Puntería", ["Survival"] = "Supervivencia", ["Arcane"] = "Arcano",
        ["Fire"] = "Fuego", ["Fire FFB"] = "Fuego (FFB)", ["Holy"] = "Sagrado", ["Protection"] = "Protección", ["Retribution"] = "Reprensión",
        ["Discipline"] = "Disciplina", ["Shadow"] = "Sombra", ["Assassination"] = "Asesinato", ["Combat"] = "Combate", ["Subtlety"] = "Sutileza",
        ["Elemental"] = "Elemental", ["Enhancement"] = "Mejora", ["Affliction"] = "Aflicción", ["Demonology"] = "Demonología",
        ["Destruction"] = "Destrucción", ["Arms"] = "Armas", ["Fury"] = "Furia" }
    local SLOT_ES = {
        ["Head"] = "Cabeza", ["Neck"] = "Cuello", ["Shoulder"] = "Hombros", ["Back"] = "Espalda", ["Chest"] = "Pecho", ["Wrist"] = "Muñecas",
        ["Hands"] = "Manos", ["Waist"] = "Cintura", ["Legs"] = "Piernas", ["Feet"] = "Pies", ["Finger"] = "Anillos", ["Trinket"] = "Abalorios",
        ["Weapon"] = "Arma", ["Weapon 1h"] = "Arma (una mano)", ["Weapon 2h"] = "Arma (dos manos)", ["Off hand"] = "Mano izquierda",
        ["One Hand"] = "Una mano", ["Two Hand"] = "Dos manos", ["Ranged"] = "A distancia", ["Relic"] = "Reliquia" }
    local PHASES = { PR = "Pre-raid", T7 = "T7 · Naxxramas", T8 = "T8 · Ulduar", T9 = "T9 · Cruzado", T10 = "T10 · Ciudadela",
        RS = "Sagrario Rubí", Class = "Lista de clase" }
    local PHASE_SHORT = { PR = "PR", T7 = "T7", T8 = "T8", T9 = "T9", T10 = "T10", RS = "RS", Class = "" }
    local TALENT_FILES = {
        ["warrior"] = { ["fury"] = "WarriorFury", ["protection"] = "WarriorProtection" },
        ["paladin"] = { ["holy"] = "PaladinHoly", ["protection"] = "PaladinProtection", ["retribution"] = "PaladinRetribution" },
        ["hunter"] = { ["beast mastery"] = "HunterBeast", ["marksmanship"] = "HunterMarksman", ["survival"] = "HunterSurvival" },
        ["rogue"] = { ["assassination"] = "RogueAssassin", ["combat"] = "RogueCombat" },
        ["priest"] = { ["discipline"] = "PriestDiscipline", ["holy"] = "PriestHoly", ["shadow"] = "PriestShadow" },
        ["death knight"] = { ["blood tank"] = "DKBloodTank", ["frost"] = "DKFrost", ["unholy"] = "DKUnholy" },
        ["shaman"] = { ["elemental"] = "ShamanElemental", ["enhancement"] = "ShamanEnhancement", ["restoration"] = "ShamanRestoration" },
        ["mage"] = { ["arcane"] = "MageArcane", ["fire"] = "MageFire", ["frost"] = "MageFrost" },
        ["warlock"] = { ["affliction"] = "WarlockAffliction", ["demonology"] = "WarlockDemo", ["destruction"] = "WarlockDestruction" },
        ["druid"] = { ["balance"] = "DruidBalance", ["feral dps"] = "DruidFeralDPS", ["feral tank"] = "DruidFeralTank", ["restoration"] = "DruidRestoration" },
    }
    local TALENTS = PW.MEDIA .. "Talentos\\"
    local isHorde = UnitFactionGroup("player") == "Horde"
    local function ClassES(c) return CLASS_ES[c] or c or "" end
    local function SpecES(s) return SPEC_ES[s] or s or "" end
    local function ClassColor(c)
        local cc = RAID_CLASS_COLORS[CLASS_TOKEN[c] or ""]
        if cc then return cc.r, cc.g, cc.b end
        return 1, 0.82, 0
    end
    local function IsDouble(slot) local s = (slot or ""):lower(); return s:find("trinket") or s:find("finger") end
    local function Rank(rank, slot) if rank == 1 or (rank == 2 and IsDouble(slot)) then return 1 end return rank end
    local function Translate(id)
        local m = PathwatchArsenal_horde_to_ali
        if isHorde and m and m[id] then return m[id] end
        return id
    end

    ---------------------------------------------------------------------------
    -- datos guardados
    ---------------------------------------------------------------------------
    local function DB()
        local d = PW.DB()
        d.bis = d.bis or {}
        local b = d.bis
        PW.Merge(b, { source = "wowtbc", sel = {}, tooltip = true, tooltipMine = false, alert = true })
        return b
    end
    local function FindClass(classes, name) for _, c in ipairs(classes or {}) do if c.name == name then return c end end end
    local function State()
        local db = DB()
        local lists, classes, phases = SourceData(db.source)
        if not lists then db.source = "wowtbc"; lists, classes, phases = SourceData("wowtbc") end
        local s = db.sel[db.source] or {}
        db.sel[db.source] = s
        if not FindClass(classes, s.class) then
            local _, token = UnitClass("player")
            for _, c in ipairs(classes) do if CLASS_TOKEN[c.name] == token then s.class = c.name end end
            s.class = s.class or classes[1].name
        end
        local c = FindClass(classes, s.class)
        if not tContains(c.specs, s.spec) then s.spec = c.specs[1] end
        if not tContains(phases, s.phase) then s.phase = phases[#phases] end
        return s, lists, classes, phases
    end
    local function Slots()
        local s, lists = State()
        return lists[s.class] and lists[s.class][s.spec] and lists[s.class][s.spec][s.phase] or {}
    end

    ---------------------------------------------------------------------------
    -- objetos: información, si lo tienes, procedencia
    ---------------------------------------------------------------------------
    local scan = CreateFrame("GameTooltip", "PathwatchMediaBisScan", nil, "GameTooltipTemplate")
    scan:SetOwner(WorldFrame, "ANCHOR_NONE")
    local asked = {}
    local function Info(id)
        local name, link, q, _, _, _, _, _, _, tex = GetItemInfo(id)
        if not name and not asked[id] then asked[id] = true; scan:SetHyperlink("item:" .. id .. ":0:0:0:0:0:0:0") end
        return name, link, q, tex
    end
    local boe = {}
    local function IsBoE(id)
        if boe[id] ~= nil then return boe[id] end
        scan:ClearLines(); scan:SetHyperlink("item:" .. id)
        for i = 2, scan:NumLines() do
            local t = _G["PathwatchMediaBisScanTextLeft" .. i]; t = t and t:GetText()
            if t == ITEM_BIND_ON_EQUIP then boe[id] = true return true end
            if t == ITEM_BIND_ON_PICKUP then boe[id] = false return false end
        end
        return false
    end
    local owned = {}
    local function ScanOwned()
        wipe(owned)
        for slot = 1, 19 do
            local l = GetInventoryItemLink("player", slot)
            local id = l and tonumber(l:match("item:(%d+)"))
            if id then owned[id] = 2 end
        end
    end
    local function Owned(id)
        if owned[id] then return owned[id] end
        if GetItemCount(id, true) > 0 then return 1 end
    end
    local eq = CreateFrame("Frame"); eq:RegisterEvent("PLAYER_EQUIPMENT_CHANGED"); eq:RegisterEvent("PLAYER_LOGIN")
    eq:SetScript("OnEvent", ScanOwned)

    local sourceIndex
    local ZONE_FIX = { ["the obsidian sanctum (heroic)"] = "El Sagrario Obsidiana (25)", ["the eye of eternity (heroic)"] = "El Ojo de la Eternidad (25)",
        ["naxxramas (heroic)"] = "Naxxramas (25)", ["ulduar (heroic)"] = "Ulduar (25)" }
    local function Source(id)
        if not sourceIndex then
            sourceIndex = {}
            for zone, bosses in pairs(PathwatchArsenal_loot or {}) do
                local z = ZONE_FIX[zone:lower()] or zone
                for boss, items in pairs(bosses) do
                    for _, i in pairs(items) do if type(i) == "number" and not sourceIndex[i] then sourceIndex[i] = z .. " - " .. boss end end
                end
            end
        end
        local s = sourceIndex[id]
        local m = PathwatchArsenal_horde_to_ali
        if not s and m and m[id] then s = sourceIndex[m[id]] end
        return s
    end

    ---------------------------------------------------------------------------
    -- índice para la descripción emergente: objeto -> especializaciones que lo usan
    ---------------------------------------------------------------------------
    local index
    local function BuildIndex()
        index = {}
        local map = PathwatchArsenal_horde_to_ali or {}
        local rev = {}
        for h, a in pairs(map) do rev[a] = h end
        for _, src in ipairs(SOURCES.order) do
            local lists, _, phases = SourceData(src)
            for class, specs in pairs(lists or {}) do
                for spec, data in pairs(specs) do
                    for pi, phase in ipairs(phases or {}) do
                        for _, slot in ipairs(data[phase] or {}) do
                            for rank, id in ipairs(slot) do
                                if type(id) == "number" and id > 0 then
                                    local e = { src = src, phase = phase, pi = pi, order = Rank(rank, slot.slot_name) }
                                    for _, key in ipairs({ id, map[id], rev[id] }) do
                                        local it = index[key] or {}
                                        index[key] = it
                                        local gk = class .. "|" .. spec
                                        local g = it[gk] or { class = class, spec = spec, entries = {}, best = 99 }
                                        it[gk] = g
                                        g.entries[#g.entries + 1] = e
                                        if e.order < g.best then g.best = e.order end
                                    end
                                end
                            end
                        end
                    end
                end
            end
        end
    end
    local function Users(id)
        if not index then BuildIndex() end
        local out = {}
        for _, g in pairs(index[id] or {}) do out[#out + 1] = g end
        table.sort(out, function(a, b)
            if a.best ~= b.best then return a.best < b.best end
            if a.class ~= b.class then return ClassES(a.class) < ClassES(b.class) end
            return SpecES(a.spec) < SpecES(b.spec)
        end)
        return out
    end
    local function Describe(g)
        local ph, seenP, src, seenS = {}, {}, {}, {}
        table.sort(g.entries, function(a, b) return a.pi < b.pi end)
        for _, e in ipairs(g.entries) do
            if e.order == g.best then
                local p = PHASE_SHORT[e.phase] or e.phase
                if p ~= "" and not seenP[p] then seenP[p] = true; ph[#ph + 1] = p end
            end
            if not seenS[e.src] then seenS[e.src] = true; src[#src + 1] = SOURCES[e.src].short end
        end
        local t = g.best == 1 and "BiS" or ("Top " .. g.best)
        if #ph > 4 then ph = { ph[1], ph[2], "...", ph[#ph] } end
        if #ph > 0 then t = t .. " · " .. table.concat(ph, " ") end
        return t, table.concat(src, "·")
    end

    local function OnTip(tt)
        if tt.__pwBis or Arsenal() then return end
        local db = DB()
        if not db.tooltip then return end
        local _, link = tt:GetItem()
        local id = link and tonumber(link:match("item:(%d+)"))
        if not id then return end
        tt.__pwBis = true
        local users = Users(id)
        if db.tooltipMine and not IsAltKeyDown() then
            local _, token = UnitClass("player")
            local mine = {}
            for _, g in ipairs(users) do if CLASS_TOKEN[g.class] == token then mine[#mine + 1] = g end end
            users = mine
        end
        local src = Source(id)
        if #users == 0 and not src then return end
        tt:AddLine(" ")
        if #users > 0 then
            tt:AddDoubleLine("|cffffd100Lista BiS|r", "|cff8a949e" .. #users .. (#users == 1 and " especialización" or " especializaciones") .. "|r")
            for i, g in ipairs(users) do
                if i > 10 then tt:AddLine("|cff8a949e... y " .. (#users - 10) .. " más (/pwm bis)|r") break end
                local icons = PathwatchArsenal_spec_icons and PathwatchArsenal_spec_icons[g.class]
                local icon = icons and icons[g.spec]
                local r, gg, b = ClassColor(g.class)
                local text, srcs = Describe(g)
                tt:AddDoubleLine(format("%s|cff%02x%02x%02x%s|r %s", icon and ("|T" .. icon .. ":14|t ") or "", r * 255, gg * 255, b * 255, ClassES(g.class), SpecES(g.spec)),
                    (g.best == 1 and "|cffffd100" or "|cffc0c6cf") .. text .. "|r |cff6f7a84" .. srcs .. "|r")
            end
        end
        local own = Owned(id)
        if own == 2 then tt:AddLine("|TInterface\\RaidFrame\\ReadyCheck-Ready:14|t Lo llevas puesto", 0.25, 1, 0.4)
        elseif own == 1 then tt:AddLine("|TInterface\\RaidFrame\\ReadyCheck-Waiting:14|t Lo tienes en bolsas o banco", 1, 0.82, 0.2) end
        if src then tt:AddLine("|cff8a949eBotín:|r |cff7fd8ff" .. src .. "|r", 1, 1, 1, true) end
        tt:Show()
    end
    PW.OnLogin(function()
        for _, tt in ipairs({ GameTooltip, ItemRefTooltip, ShoppingTooltip1, ShoppingTooltip2 }) do
            if tt then
                tt:HookScript("OnTooltipSetItem", OnTip)
                tt:HookScript("OnTooltipCleared", function(self) self.__pwBis = nil end)
            end
        end
    end)

    -- aviso al caer un objeto de tu lista
    local loot = CreateFrame("Frame"); loot:RegisterEvent("CHAT_MSG_LOOT")
    loot:SetScript("OnEvent", function(_, _, msg)
        if not DB().alert or not msg or Arsenal() then return end
        local id = tonumber(msg:match("item:(%d+)"))
        if not id then return end
        for _, slot in ipairs(Slots()) do
            for _, i in ipairs(slot) do
                if type(i) == "number" and (i == id or Translate(i) == id) then
                    local _, link = Info(id)
                    RaidNotice_AddMessage(RaidWarningFrame, "Objeto de tu lista BiS: " .. (link or ""), { r = 1, g = 0.82, b = 0 })
                    PW.PlayMedia("Pathwatch Fanfarria")
                    return
                end
            end
        end
    end)

    mod.status = function()
        local have, total = 0, 0
        for _, slot in ipairs(Slots()) do
            local id = slot[1]
            if type(id) == "number" and id > 0 then total = total + 1; if Owned(Translate(id)) or Owned(id) then have = have + 1 end end
        end
        return format("%d de %d ranuras con su BiS", have, total)
    end

    ---------------------------------------------------------------------------
    -- imagen de talentos
    ---------------------------------------------------------------------------
    local talentWin
    local function ShowTalents()
        local s = State()
        if not talentWin then
            local L, R, T, B = 80 / 1024, 942 / 1024, 165 / 1024, 858 / 1024
            local W = 760
            local H = math.floor(W * (B - T) / (R - L))
            talentWin = CreateFrame("Frame", "PathwatchMediaBisTalents", UIParent)
            talentWin:SetSize(W + 24, H + 70); talentWin:SetPoint("CENTER"); talentWin:SetFrameStrata("DIALOG"); talentWin:SetToplevel(true)
            talentWin:EnableMouse(true); talentWin:SetMovable(true); talentWin:RegisterForDrag("LeftButton"); talentWin:SetClampedToScreen(true)
            talentWin:SetScript("OnDragStart", talentWin.StartMoving); talentWin:SetScript("OnDragStop", talentWin.StopMovingOrSizing)
            PW.Paper(talentWin)
            talentWin.title = PW.Text(talentWin, 16, "accent"); talentWin.title:SetPoint("TOPLEFT", 18, -16)
            local x = PW.Button(talentWin, "X", 22, 22, "accent"); x:SetPoint("TOPRIGHT", -12, -12); x:SetScript("OnClick", function() talentWin:Hide() end)
            talentWin.tex = talentWin:CreateTexture(nil, "ARTWORK"); talentWin.tex:SetPoint("TOPLEFT", 12, -48); talentWin.tex:SetSize(W, H)
            talentWin.tex:SetTexCoord(L, R, T, B)
            talentWin.none = PW.Text(talentWin, 13, C.dim, "body"); talentWin.none:SetPoint("CENTER")
            talentWin.none:SetText("La lista de clase no trae imagen de talentos para esta especialización.")
            tinsert(UISpecialFrames, "PathwatchMediaBisTalents")
        end
        talentWin.title:SetText("Talentos y glifos · " .. ClassES(s.class) .. " " .. SpecES(s.spec))
        local c = TALENT_FILES[(s.class or ""):lower()]
        local file = c and c[(s.spec or ""):lower()]
        if file then talentWin.tex:SetTexture(TALENTS .. file); talentWin.tex:Show(); talentWin.none:Hide()
        else talentWin.tex:Hide(); talentWin.none:Show() end
        talentWin:Show()
    end
    PW.ShowBisTalents = ShowTalents

    ---------------------------------------------------------------------------
    -- página
    ---------------------------------------------------------------------------
    local pick   -- { id, slot, rank }
    local function Tip(owner, id, enh)
        GameTooltip:SetOwner(owner, "ANCHOR_RIGHT")
        if enh and enh.type == "spell" then GameTooltip:SetHyperlink("spell:" .. enh.id) else GameTooltip:SetHyperlink("item:" .. id) end
        GameTooltip:Show()
    end
    local function ItemButton(parent, size)
        local b = CreateFrame("Button", nil, parent); b:SetSize(size, size)
        b.icon = b:CreateTexture(nil, "ARTWORK"); b.icon:SetPoint("TOPLEFT", 2, -2); b.icon:SetPoint("BOTTOMRIGHT", -2, 2)
        b.icon:SetTexCoord(0.07, 0.93, 0.07, 0.93)
        b:SetBackdrop({ edgeFile = PW.WHITE, edgeSize = 2 })
        b.check = b:CreateTexture(nil, "OVERLAY"); b.check:SetSize(14, 14); b.check:SetPoint("BOTTOMRIGHT", 2, -2)
        b.rank = b:CreateFontString(nil, "OVERLAY"); b.rank:SetFont(PW.Font("body"), 9, "OUTLINE"); b.rank:SetPoint("TOPLEFT", 2, -1)
        b:SetScript("OnLeave", function() GameTooltip:Hide() end)
        return b
    end
    local function FillItem(b, id, slotName, rank)
        local shown = Translate(id)
        local _, link, q, tex = Info(shown)
        b.icon:SetTexture(tex or "Interface\\Icons\\INV_Misc_QuestionMark")
        local r, g, bb = GetItemQualityColor(q or 1)
        b:SetBackdropBorderColor(r, g, bb, 1)
        local own = Owned(shown) or Owned(id)
        if own == 2 then b.check:SetTexture("Interface\\RaidFrame\\ReadyCheck-Ready"); b.check:Show()
        elseif own == 1 then b.check:SetTexture("Interface\\RaidFrame\\ReadyCheck-Waiting"); b.check:Show()
        else b.check:Hide() end
        b.rank:SetText(Rank(rank, slotName) == 1 and "|cffffd100BiS|r" or tostring(rank))
        b.id, b.slot, b.rk, b.link = shown, slotName, rank, link
    end

    local function Detail(p)
        local d = p.det
        if not pick then d:Hide() return end
        d:Show()
        local name, link, q, tex = Info(pick.id)
        d.icon:SetTexture(tex or "Interface\\Icons\\INV_Misc_QuestionMark")
        local r, g, b = GetItemQualityColor(q or 4)
        d.name:SetText(name or ("Objeto " .. pick.id)); d.name:SetTextColor(r * 0.6, g * 0.6, b * 0.6)
        d.rank:SetText((Rank(pick.rank, pick.slot) == 1 and "Mejor en su ranura" or ("Opción " .. pick.rank)) .. " · " .. (SLOT_ES[pick.slot] or pick.slot))
        local own = Owned(pick.id)
        d.own:SetText(own == 2 and "|cff1a7a1aLo llevas puesto|r" or (own == 1 and "|cff7a5a10Lo tienes en bolsas o banco|r" or "|cffa01a10No lo tienes|r"))
        d.boe:SetText(IsBoE(pick.id) and "Se liga al equiparlo: puedes comprarlo en la subasta." or "")
        d.src:SetText("Procedencia: " .. (Source(pick.id) or "sin datos (insignias, profesión o misión)"))
        local users = Users(pick.id)
        local lines = {}
        for i, g in ipairs(users) do
            if i > 8 then lines[#lines + 1] = "..." break end
            local text = Describe(g)
            lines[#lines + 1] = ClassES(g.class) .. " " .. SpecES(g.spec) .. ": " .. text
        end
        d.users:SetText(#lines > 0 and ("También lo usan:\n" .. table.concat(lines, "\n")) or "")
        d.link = link
    end

    mod.build = function(p)
        local body = PW.PageHeader(p, mod, 640)
        local function items(list) return function() return list() end end
        p.dSrc = PW.Dropdown(p.header, 130, function()
            local t = {}
            for _, k in ipairs(SOURCES.order) do if SourceData(k) then t[#t + 1] = { value = k, label = SOURCES[k].label } end end
            return t
        end, function() return DB().source end, function(v) DB().source = v; pick = nil; mod.refresh(p) end)
        p.dPhase = PW.Dropdown(p.header, 150, function()
            local _, _, _, phases = State(); local t = {}
            for _, ph in ipairs(phases) do t[#t + 1] = { value = ph, label = PHASES[ph] or ph } end
            return t
        end, function() return (State()).phase end, function(v) (State()).phase = v; mod.refresh(p) end)
        p.dSpec = PW.Dropdown(p.header, 150, function()
            local s, _, classes = State(); local t = {}
            for _, sp in ipairs(FindClass(classes, s.class).specs) do t[#t + 1] = { value = sp, label = SpecES(sp) } end
            return t
        end, function() return (State()).spec end, function(v) (State()).spec = v; mod.refresh(p) end)
        p.dClass = PW.Dropdown(p.header, 180, function()
            local _, _, classes = State(); local t = {}
            for _, c in ipairs(classes) do t[#t + 1] = { value = c.name, label = ClassES(c.name) } end
            return t
        end, function() return (State()).class end, function(v) local s = State(); s.class = v; s.spec = nil; mod.refresh(p) end)
        p.dPhase:SetPoint("RIGHT", -12, 0); p.dSpec:SetPoint("RIGHT", p.dPhase, "LEFT", -6, 0)
        p.dClass:SetPoint("RIGHT", p.dSpec, "LEFT", -6, 0); p.dSrc:SetPoint("RIGHT", p.dClass, "LEFT", -6, 0)

        -- página izquierda: ranuras
        local left = CreateFrame("Frame", nil, body); left:SetPoint("TOPLEFT", 0, -2); left:SetPoint("BOTTOMLEFT"); left:SetWidth(640)
        p.summary = PW.Text(left, 12, C.dim, "body"); p.summary:SetPoint("TOPLEFT", 12, -6)
        p.list = PW.List(left, 46, function(list)
            local r = CreateFrame("Frame", nil, list)
            r:SetBackdrop({ bgFile = PW.GUIA.leather, insets = { left = 0, right = 0, top = 2, bottom = 2 } })
            r:SetBackdropColor(0.8, 0.8, 0.8, 1)
            r.slot = PW.Text(r, 12, "light", "body"); r.slot:SetPoint("LEFT", 8, 0); r.slot:SetWidth(96)
            r.items = {}
            for i = 1, 6 do
                local b = ItemButton(r, 36); b:SetPoint("LEFT", 106 + (i - 1) * 40, 0)
                b:SetScript("OnEnter", function(self) Tip(self, self.id) end)
                b:SetScript("OnClick", function(self)
                    if IsShiftKeyDown() and self.link then ChatEdit_InsertLink(self.link) return end
                    pick = { id = self.id, slot = self.slot, rank = self.rk }; Detail(p)
                end)
                r.items[i] = b
            end
            r.enh = {}
            for i = 1, 4 do
                local b = ItemButton(r, 24); b:SetPoint("LEFT", 352 + (i - 1) * 27, 0)
                b:SetScript("OnEnter", function(self) Tip(self, self.id, self.enh) end)
                r.enh[i] = b
            end
            return r
        end, function(list, r, d)
            r.slot:SetText(SLOT_ES[d.slot_name] or d.slot_name)
            for i, b in ipairs(r.items) do
                local id = d[i]
                if type(id) == "number" and id > 0 then FillItem(b, id, d.slot_name, i); b:Show() else b:Hide() end
            end
            local n = 0
            for _, e in ipairs(d.enhs or {}) do
                if e.type ~= "none" and e.id and e.id > 0 then
                    n = n + 1
                    local b = r.enh[n]
                    if not b then break end
                    b.enh, b.id = e, e.id
                    if e.type == "spell" then local _, _, ic = GetSpellInfo(e.id); b.icon:SetTexture(ic) else local _, _, _, ic = Info(e.id); b.icon:SetTexture(ic) end
                    b:SetBackdropBorderColor(0.75, 0.58, 0.25, 1); b.check:Hide(); b.rank:SetText("")
                    b:Show()
                end
            end
            for i = n + 1, 4 do r.enh[i]:Hide() end
        end)
        p.list:SetPoint("TOPLEFT", 8, -26); p.list:SetPoint("BOTTOMRIGHT", -8, 34)
        local tb = PW.Button(left, "Ver talentos y glifos", 190, 24, "accent"); tb:SetPoint("BOTTOMLEFT", 10, 6)
        tb:SetScript("OnClick", ShowTalents)
        p.sw1 = PW.Switch(left, "Datos BiS en la descripción de los objetos", function() return DB().tooltip end, function(v) DB().tooltip = v end)
        p.sw1:SetPoint("LEFT", tb, "RIGHT", 14, 0)
        p.sw2 = PW.Switch(left, "Avisar si cae", function() return DB().alert end, function(v) DB().alert = v end)
        p.sw2:SetPoint("LEFT", p.sw1, "RIGHT", 12, 0)

        -- página derecha: detalle
        local right = CreateFrame("Frame", nil, body); right:SetPoint("TOPLEFT", left, "TOPRIGHT", 0, 0); right:SetPoint("BOTTOMRIGHT")
        local sp = body:CreateTexture(nil, "OVERLAY"); sp:SetTexture(PW.GUIA.spine); sp:SetWidth(40)
        sp:SetPoint("TOP", left, "TOPRIGHT", 0, 0); sp:SetPoint("BOTTOM", left, "BOTTOMRIGHT", 0, 0)
        p.hint = PW.Text(right, 13, C.dim, "body"); p.hint:SetPoint("TOPLEFT", 30, -20); p.hint:SetPoint("RIGHT", -16, 0)
        p.hint:SetText("Elige un objeto de la izquierda para ver de dónde sale.\nMayús+clic lo enlaza en el chat.\n\nMarca verde: lo llevas puesto.\nReloj amarillo: lo tienes en bolsas o banco.")
        p.hint:SetJustifyV("TOP")
        local d = CreateFrame("Frame", nil, right); d:SetAllPoints(); d:Hide()
        p.det = d
        d.icon = d:CreateTexture(nil, "ARTWORK"); d.icon:SetSize(52, 52); d.icon:SetPoint("TOPLEFT", 30, -16)
        d.name = PW.Text(d, 16); d.name:SetPoint("TOPLEFT", d.icon, "TOPRIGHT", 10, -2); d.name:SetPoint("RIGHT", -16, 0)
        d.rank = PW.Text(d, 11, C.dim, "body"); d.rank:SetPoint("TOPLEFT", d.name, "BOTTOMLEFT", 0, -4)
        d.own = PW.Text(d, 12, C.text, "body"); d.own:SetPoint("TOPLEFT", d.icon, "BOTTOMLEFT", 0, -14)
        d.boe = PW.Text(d, 11, C.dim, "body"); d.boe:SetPoint("TOPLEFT", d.own, "BOTTOMLEFT", 0, -6)
        d.src = PW.Text(d, 12, C.text, "body"); d.src:SetPoint("TOPLEFT", d.boe, "BOTTOMLEFT", 0, -10); d.src:SetPoint("RIGHT", -16, 0)
        d.users = PW.Text(d, 11, C.text, "body"); d.users:SetPoint("TOPLEFT", d.src, "BOTTOMLEFT", 0, -14); d.users:SetPoint("RIGHT", -16, 0)
        d.users:SetJustifyV("TOP")
        local lk = PW.Button(d, "Enlazar en el chat", 160, 24); lk:SetPoint("BOTTOMLEFT", 30, 10)
        lk:SetScript("OnClick", function() if d.link then ChatEdit_InsertLink(d.link) end end)
        d:SetScript("OnShow", function() p.hint:Hide() end)
        d:SetScript("OnHide", function() p.hint:Show() end)
        local credit = PW.Text(right, 9, C.dim, "body"); credit:SetPoint("BOTTOMRIGHT", -12, 12)
        credit:SetText("Datos: Arsenal BiS (Don Arequipa) · BiS-Tooltip · MIT")
        if Arsenal() then
            local ab = PW.Button(right, "Abrir Arsenal BiS", 170, 24, "accent"); ab:SetPoint("BOTTOMRIGHT", -12, 30)
            ab:SetScript("OnClick", function() if SlashCmdList.ARSENALBIS then SlashCmdList.ARSENALBIS("") end end)
            local an = PW.Text(right, 10, C.dim, "body"); an:SetPoint("BOTTOMRIGHT", ab, "TOPRIGHT", 0, 6); an:SetWidth(330); an:SetJustifyH("RIGHT")
            an:SetText("Arsenal BiS está cargado: él pone las líneas BiS en las descripciones y el aviso de botín.")
        end
        p.ctl = { p.dSrc, p.dClass, p.dSpec, p.dPhase, p.sw1, p.sw2 }
    end

    mod.refresh = function(p)
        for _, w in ipairs(p.ctl) do w:Update() end
        local s = State()
        local slots = Slots()
        p.list:SetData(slots)
        local have, total = 0, 0
        for _, sl in ipairs(slots) do
            local id = sl[1]
            if type(id) == "number" and id > 0 then total = total + 1; if Owned(Translate(id)) or Owned(id) then have = have + 1 end end
        end
        p.summary:SetText(format("%s %s · %s · tienes el BiS de %d de %d ranuras", ClassES(s.class), SpecES(s.spec), PHASES[s.phase] or s.phase, have, total))
        Detail(p)
    end
    -- los objetos que el cliente aún no conocía llegan poco a poco
    mod.tick = function(p) p.list:Refresh(); Detail(p) end
end)
