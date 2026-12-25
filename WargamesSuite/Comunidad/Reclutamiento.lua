--[[
    Wargames Suite - Reclutamiento y anuncios (portado de Anuncios de Pathwatch Media)
      * Se buscan: arma el anuncio de banda (banda, modo, roles, GearScore mínimo) y lo repite en los canales elegidos;
        bandeja con quién te susurra, su GearScore (de GearScore Scanner) y botones para invitar o responder.
      * Comunidad: mensaje de reclutamiento de la comunidad Wargames con el Discord; respuesta automática a "!wargames"
        e invitación a la hermandad.
      * Mensajes: hasta 8 mensajes que se repiten solos (cola anti-spam: uno cada 1,5 s). Todo empieza apagado al entrar.
]]
local W = WGS
local UI = W.UI
local C = UI.C

local RC = {}
W.Reclutamiento = RC
local function CFG()
    local c = W.db.recluta
    for i = 1, 8 do c.slots[i] = c.slots[i] or { enabled = false, text = "", interval = 60, channels = {} } end
    return c
end
local floor, format = math.floor, string.format

local CH = { "SAY", "YELL", "GUILD", "PARTY", "RAID", "CH1", "CH2", "CH3", "CH4", "CH5", "CH6", "CH7", "CH8", "CH9", "CH10" }
local CH_LABEL = { SAY = "Decir", YELL = "Gritar", GUILD = "Hermandad", PARTY = "Grupo", RAID = "Banda" }
local function ChannelName(key)
    local n = tonumber(key:match("^CH(%d+)$"))
    if not n then return CH_LABEL[key] end
    local id, name = GetChannelName(n)
    if id and id > 0 and name then return n .. ". " .. name end
    return n .. ". (sin canal)"
end

-------------------------------------------------------------------------------
-- Cola de envío (1,5 s entre mensajes)
-------------------------------------------------------------------------------
local queue, gap = {}, 0
local engine = CreateFrame("Frame"); engine:Hide()       -- solo corre con algo que enviar
local function Send(text, key, target)
    if not text or text == "" then return end
    local n = tonumber(key:match("^CH(%d+)$"))
    if n then local id = GetChannelName(n); if id and id > 0 then queue[#queue + 1] = { text, "CHANNEL", id } end
    elseif key == "GUILD" then if IsInGuild() then queue[#queue + 1] = { text, "GUILD" } end
    elseif key == "PARTY" then if GetNumPartyMembers() > 0 then queue[#queue + 1] = { text, "PARTY" } end
    elseif key == "RAID" then if GetNumRaidMembers() > 0 then queue[#queue + 1] = { text, "RAID" } end
    elseif key == "WHISPER" then queue[#queue + 1] = { text, "WHISPER", target }
    else queue[#queue + 1] = { text, key } end
    if #queue > 0 then engine:Show() end
end
RC.Send = Send

RC.running, RC.lfm, RC.community = false, false, false
local timers, lfmT, comT = {}, 0, 0
engine:SetScript("OnUpdate", function(self, el)
    gap = gap - el
    if #queue == 0 and gap <= 0 and not (RC.running or RC.lfm or RC.community) then self:Hide() return end
    if gap <= 0 and #queue > 0 then
        local m = table.remove(queue, 1)
        -- una barra suelta («| GS 5600+») es un código de escape inválido: se dobla; los enlaces y colores se respetan
        local txt = m[1]:gsub("|(.?)", function(c) if c:match("[cHhrTtn|]") then return "|" .. c end return "||" .. c end)
        SendChatMessage(txt, m[2], nil, m[3])
        gap = 1.5
    end
    local c = CFG()
    if not c then return end
    if RC.running then
        for i, s in ipairs(c.slots) do
            if s.enabled and s.text ~= "" then
                timers[i] = (timers[i] or 0) - el
                if timers[i] <= 0 then timers[i] = math.max(15, s.interval); for _, k in ipairs(CH) do if s.channels[k] then Send(s.text, k) end end end
            end
        end
    end
    if RC.lfm then
        lfmT = lfmT - el
        if lfmT <= 0 then lfmT = math.max(20, c.lfm.interval); for _, k in ipairs(CH) do if c.lfm.channels[k] then Send(RC.TextoLFM(), k) end end end
    end
    if RC.community then
        comT = comT - el
        if comT <= 0 then comT = math.max(60, c.com.interval); for _, k in ipairs(CH) do if c.com.channels[k] then Send(RC.TextoComunidad(), k) end end end
    end
end)

-------------------------------------------------------------------------------
-- Textos
-------------------------------------------------------------------------------
RC.SPECS = { "Guerrero armas", "Guerrero furia", "Guerrero protección", "Paladín sagrado", "Paladín protección", "Paladín reprensión", "CdM sangre",
    "CdM escarcha", "CdM profano", "Druida equilibrio", "Druida feral", "Druida restauración", "Sacerdote disciplina", "Sacerdote sagrado",
    "Sacerdote sombra", "Chamán elemental", "Chamán mejora", "Chamán restauración", "Cazador", "Pícaro", "Mago", "Brujo" }
RC.INSTANCES = { "ICC", "SR", "PdC", "Ulduar", "Naxx", "SO", "OdE", "CdA", "Onyxia", "Heroica" }
function RC.TextoLFM()
    local r = CFG().lfm
    local have = math.max(1, GetNumRaidMembers() > 0 and GetNumRaidMembers() or (GetNumPartyMembers() + 1))
    local cap = r.instance == "Heroica" and 5 or tonumber(r.mode) or 25
    local msg = format("[Wargames] LFM %s%s%s (%d/%d)", r.instance, r.instance ~= "Heroica" and (" " .. r.mode) or "", r.heroic and " HC" or "", have, cap)
    local need = {}
    for _, k in ipairs({ "Tank", "Heal", "mDPS", "rDPS" }) do if (r.roles[k] or 0) > 0 then need[#need + 1] = r.roles[k] .. " " .. k end end
    if r.specs and r.specs ~= "" then need[#need + 1] = r.specs end
    if #need > 0 then msg = msg .. " - Need: " .. table.concat(need, ", ") end
    if (r.minGS or 0) > 0 then msg = msg .. " | GS " .. r.minGS .. "+" end
    if r.logro then msg = msg .. " + logro" end
    if r.loot and r.loot ~= "" then msg = msg .. " | Botín: " .. r.loot end
    if r.extra and r.extra ~= "" then msg = msg .. " | " .. r.extra end
    msg = msg .. " | /w spec y GS"
    return #msg > 255 and msg:sub(1, 255) or msg          -- el chat no admite más
end
function RC.TextoComunidad()
    local c = CFG().com
    local t = c.text ~= "" and c.text or "La comunidad Wargames recluta: bandas ICC/SR, torneos y eventos."
    if c.discord and c.discord ~= "" then t = t .. " Discord: " .. c.discord end
    return t .. " Susúrrame !wargames para más info."
end

-------------------------------------------------------------------------------
-- Bandeja de susurros
-------------------------------------------------------------------------------
RC.inbox = {}
W:On("CHAT_MSG_WHISPER", function(_, msg, sender)
    local c = CFG()
    local low = (msg or ""):lower()
    -- respuesta automática con la información de la comunidad
    if c.com.autoReply and (low:match("^%s*!wargames") or low:match("^%s*!info")) then
        local lines = {}
        for l in (c.com.info or ""):gmatch("[^\r\n]+") do lines[#lines + 1] = l end
        if #lines == 0 then lines[1] = RC.TextoComunidad() end
        for _, l in ipairs(lines) do Send("[Wargames] " .. l, "WHISPER", sender) end
        RC.Apuntar(sender, msg, "comunidad")
        return
    end
    if low:match("^%s*!") then return end         -- comandos de otras partes del addon
    if RC.lfm then RC.Apuntar(sender, msg, "banda") end
end)
function RC.Apuntar(sender, msg, kind)
    local low = msg:lower()
    local gs = tonumber(low:match("(%d%d%d%d)")) or (tonumber(((low:match("(%d[%.,]%d)k") or ""):gsub(",", "."))) or 0) * 1000
    local rec = W.GearScore and W.GearScore.Get(sender)
    if gs == 0 and rec then gs = rec.gs end
    for _, e in ipairs(RC.inbox) do
        if e.name == sender then e.msg, e.t, e.gs = msg, time(), gs > 0 and gs or e.gs; RC.Refresh() return end
    end
    table.insert(RC.inbox, 1, { name = sender, msg = msg, gs = gs, t = time(), kind = kind, class = rec and rec.class })
    while #RC.inbox > 40 do table.remove(RC.inbox) end
    RC.Refresh()
end

-------------------------------------------------------------------------------
-- Página
-------------------------------------------------------------------------------
local section = W:RegisterSection({
    key = "reclutamiento", name = "Reclutamiento", slash = "recluta", order = 60, icon = "Interface\\Icons\\INV_Letter_15",
    desc = "Anuncios de \"se buscan\" con bandeja de susurros, reclutamiento de la comunidad y mensajes que se repiten solos.",
})
section.status = function()
    local t = {}
    if RC.lfm then t[#t + 1] = "LFM activo" end
    if RC.community then t[#t + 1] = "reclutando" end
    if RC.running then t[#t + 1] = "mensajes" end
    return #t > 0 and table.concat(t, " · ") or "Apagado"
end

local function Channels(parent, x, y, set, cols, w)
    local out = {}
    cols, w = cols or 5, w or 168
    for i, k in ipairs(CH) do
        local ck = UI.Check(parent, ChannelName(k), function() return set[k] end, function(v) set[k] = v end)
        ck:SetPoint("TOPLEFT", x + ((i - 1) % cols) * w, y - floor((i - 1) / cols) * 22)
        ck.label:SetWidth(w - 26); ck:SetWidth(w - 4)
        out[#out + 1] = ck
    end
    return out
end

section.build = function(p)
    RC.page = p
    local body = W:PageHead(p, section)
    local c = CFG()
    p.frames = {}
    local function show(k) for _, f in pairs(p.frames) do f:Hide() end; p.frames[k]:Show(); p.cur = k; RC.Refresh() end
    p.tabs = UI.Tabs(body, { { "lfm", "Se buscan" }, { "com", "Comunidad" }, { "msg", "Mensajes" } }, show)
    p.tabs:SetPoint("TOPLEFT", 16, -2); p.tabs:SetPoint("TOPRIGHT", -16, -2)
    local function frame(k) local f = CreateFrame("Frame", nil, body); f:SetPoint("TOPLEFT", 16, -36); f:SetPoint("BOTTOMRIGHT", -16, 10); f:Hide(); p.frames[k] = f; return f end
    p.ctl = {}
    local function add(w) p.ctl[#p.ctl + 1] = w; return w end

    -- Se buscan ---------------------------------------------------------------
    local fl = frame("lfm")
    local r = c.lfm
    -- vista previa arriba, en su recuadro (nada la tapa)
    local pv = CreateFrame("Frame", nil, fl); pv:SetPoint("TOPLEFT", 0, 0); pv:SetSize(440, 46)
    UI.Panel(pv, { 0.03, 0.04, 0.06 }, { 0.25, 0.30, 0.38 })
    local pvl = UI.Text(pv, 10, C.dim, "body"); pvl:SetPoint("TOPLEFT", 6, -4); pvl:SetText("Así se verá el mensaje:")
    p.preview = UI.Text(pv, 11, C.rune, "body"); p.preview:SetPoint("TOPLEFT", 6, -17); p.preview:SetWidth(428); p.preview:SetJustifyV("TOP")
    local inst = {}
    for _, v in ipairs(RC.INSTANCES) do inst[#inst + 1] = { value = v, text = v } end
    add(UI.Dropdown(fl, 110, inst, function() return r.instance end, function(v) r.instance = v; RC.Refresh() end)):SetPoint("TOPLEFT", 0, -54)
    add(UI.Dropdown(fl, 70, { { value = "10", text = "10" }, { value = "25", text = "25" } }, function() return r.mode end, function(v) r.mode = v; RC.Refresh() end)):SetPoint("TOPLEFT", 116, -54)
    add(UI.Check(fl, "Heroico", function() return r.heroic end, function(v) r.heroic = v; RC.Refresh() end)):SetPoint("TOPLEFT", 194, -56)
    add(UI.Check(fl, "Pedir logro", function() return r.logro end, function(v) r.logro = v; RC.Refresh() end)):SetPoint("TOPLEFT", 284, -56)
    local y = -84
    for i, k in ipairs({ "Tank", "Heal", "mDPS", "rDPS" }) do
        local s = add(UI.Slider(fl, k, 0, 15, 1, function() return r.roles[k] or 0 end, function(v) r.roles[k] = v; RC.Refresh() end))
        s:SetPoint("TOPLEFT", (i - 1) * 110, y); s:SetWidth(100)
    end
    local s5 = add(UI.Slider(fl, "GearScore mínimo", 0, 7000, 100, function() return r.minGS or 0 end, function(v) r.minGS = v; RC.Refresh() end))
    s5:SetPoint("TOPLEFT", 0, y - 40); s5:SetWidth(210)
    local s6 = add(UI.Slider(fl, "Repetir cada (s)", 20, 300, 5, function() return r.interval end, function(v) r.interval = v end))
    s6:SetPoint("TOPLEFT", 230, y - 40); s6:SetWidth(210)
    local function edit(label, key, yy)
        local l = UI.Text(fl, 11, C.dim, "body"); l:SetPoint("TOPLEFT", 0, yy); l:SetText(label)
        local e = UI.Edit(fl, 440, 20); e:SetPoint("TOPLEFT", 0, yy - 14); e:SetText(r[key] or "")
        e:SetScript("OnTextChanged", function(self, user) if user then r[key] = self:GetText(); RC.Refresh() end end)
        return e
    end
    local es = edit("Especializaciones que faltan (opcional)", "specs", y - 82)
    es:SetWidth(336)
    local pick = UI.Button(fl, "Añadir", 98, 20, nil, function(self)
        local list = {}
        for _, v in ipairs(RC.SPECS) do list[#list + 1] = { value = v, text = v } end
        UI.OpenMenu(self, list, nil, function(v)
            r.specs = (r.specs and r.specs ~= "") and (r.specs .. ", " .. v) or v
            es:SetText(r.specs); RC.Refresh()
        end, 180)
    end)
    pick:SetPoint("LEFT", es, "RIGHT", 6, 0)
    edit("Botín (p. ej. EC, DKP, SR 1 objeto, tiradas)", "loot", y - 118)
    edit("Texto extra", "extra", y - 154)
    local chL = UI.Text(fl, 11, C.dim, "body"); chL:SetPoint("TOPLEFT", 0, y - 194); chL:SetText("Canales")
    for _, ck in ipairs(Channels(fl, 0, y - 210, r.channels, 3, 148)) do add(ck) end
    p.lfmBtn = UI.Button(fl, "", 130, 26, "red", function() RC.lfm = not RC.lfm; lfmT = 0; engine:Show(); RC.Refresh() end); p.lfmBtn:SetPoint("BOTTOMLEFT", 0, 0)
    local once = UI.Button(fl, "Enviar una vez", 120, 26, nil, function() for _, k in ipairs(CH) do if r.channels[k] then Send(RC.TextoLFM(), k) end end end)
    once:SetPoint("LEFT", p.lfmBtn, "RIGHT", 6, 0)
    -- bandeja
    local box = CreateFrame("Frame", nil, fl); box:SetPoint("TOPLEFT", 456, 0); box:SetPoint("BOTTOMRIGHT")
    UI.Panel(box)
    local bt = UI.Text(box, 12, { 1, 1, 1 }); bt:SetPoint("TOPLEFT", 8, -6); bt:SetText("Te han susurrado")
    p.rows = {}
    for i = 1, 12 do
        local row = CreateFrame("Button", nil, box); row:SetHeight(28); row:SetPoint("TOPLEFT", 4, -26 - (i - 1) * 30); row:SetPoint("RIGHT", -4, 0)
        row.bg = UI.Tex(row, "BACKGROUND", { 1, 1, 1 }, i % 2 == 0 and 0.04 or 0); row.bg:SetAllPoints()
        row.n = UI.Text(row, 11, C.text, "body"); row.n:SetPoint("TOPLEFT", 4, -2); row.n:SetPoint("RIGHT", -130, 0)
        row.m = UI.Text(row, 10, C.dim, "body"); row.m:SetPoint("TOPLEFT", row.n, "BOTTOMLEFT", 0, -1); row.m:SetPoint("RIGHT", -130, 0)
        row.inv = UI.Button(row, "Invitar", 60, 20, "red"); row.inv:SetPoint("RIGHT", -64, 0)
        row.no = UI.Button(row, "Quitar", 58, 20, nil); row.no:SetPoint("RIGHT", -2, 0)
        p.rows[i] = row
    end

    -- Comunidad -----------------------------------------------------------------
    local fc = frame("com")
    local co = c.com
    local l1 = UI.Text(fc, 11, C.dim, "body"); l1:SetPoint("TOPLEFT", 0, 0); l1:SetText("Mensaje de reclutamiento")
    local e1 = UI.Edit(fc, 720, 22); e1:SetPoint("TOPLEFT", 0, -14); e1:SetText(co.text or "")
    e1:SetScript("OnTextChanged", function(self, user) if user then co.text = self:GetText(); RC.Refresh() end end)
    local l2 = UI.Text(fc, 11, C.dim, "body"); l2:SetPoint("TOPLEFT", 0, -44); l2:SetText("Enlace de Discord")
    local e2 = UI.Edit(fc, 360, 22); e2:SetPoint("TOPLEFT", 0, -58); e2:SetText(co.discord or "")
    e2:SetScript("OnTextChanged", function(self, user) if user then co.discord = self:GetText(); RC.Refresh() end end)
    local s7 = add(UI.Slider(fc, "Repetir cada (s)", 60, 1800, 30, function() return co.interval end, function(v) co.interval = v end))
    s7:SetPoint("TOPLEFT", 380, -46); s7:SetWidth(220)
    p.comPrev = UI.Text(fc, 11, C.rune, "body"); p.comPrev:SetPoint("TOPLEFT", 0, -90); p.comPrev:SetWidth(720)
    local l3 = UI.Text(fc, 11, C.dim, "body"); l3:SetPoint("TOPLEFT", 0, -116); l3:SetText("Respuesta a \"!wargames\" (una línea por mensaje)")
    local info = UI.MultiEdit(fc); info:SetPoint("TOPLEFT", 0, -130); info:SetSize(720, 90); info.edit:SetText(co.info or "")
    info.edit:SetScript("OnTextChanged", function(self, user) if user then co.info = self:GetText() end end)
    add(UI.Check(fc, "Responder solo a \"!wargames\" e \"!info\" por susurro", function() return co.autoReply end, function(v) co.autoReply = v end)):SetPoint("TOPLEFT", 0, -228)
    local chL2 = UI.Text(fc, 11, C.dim, "body"); chL2:SetPoint("TOPLEFT", 0, -256); chL2:SetText("Canales")
    for _, ck in ipairs(Channels(fc, 0, -272, co.channels)) do add(ck) end
    p.comBtn = UI.Button(fc, "", 150, 26, "red", function() RC.community = not RC.community; comT = 0; engine:Show(); RC.Refresh() end); p.comBtn:SetPoint("BOTTOMLEFT", 0, 0)
    local once2 = UI.Button(fc, "Enviar una vez", 120, 26, nil, function() for _, k in ipairs(CH) do if co.channels[k] then Send(RC.TextoComunidad(), k) end end end)
    once2:SetPoint("LEFT", p.comBtn, "RIGHT", 6, 0)
    local gi = UI.Button(fc, "Invitar a la hermandad al último que susurró", 280, 26, nil, function()
        local e = RC.inbox[1]
        if not e then W:Print("Nadie te ha susurrado todavía.") return end
        if not CanGuildInvite() then W:Print("Tu rango no puede invitar a la hermandad.") return end
        GuildInvite(e.name); W:Print("Invitación a la hermandad enviada a " .. e.name .. ".")
    end)
    gi:SetPoint("LEFT", once2, "RIGHT", 6, 0)

    -- Mensajes ----------------------------------------------------------------
    local fm = frame("msg")
    for i, s in ipairs(c.slots) do
        local yy = -(i - 1) * 46
        local en = add(UI.Check(fm, "", function() return s.enabled end, function(v) s.enabled = v end)); en:SetPoint("TOPLEFT", 0, yy - 4); en:SetWidth(18)
        local e = UI.Edit(fm, 440, 20); e:SetPoint("TOPLEFT", 22, yy); e:SetText(s.text or "")
        e:SetScript("OnTextChanged", function(self, user) if user then s.text = self:GetText() end end)
        local sl = add(UI.Slider(fm, "cada (s)", 15, 600, 5, function() return s.interval end, function(v) s.interval = v end)); sl:SetPoint("TOPLEFT", 470, yy + 2); sl:SetWidth(120)
        local chs = UI.Button(fm, "Canales", 80, 20, nil, function(self)
            local list = {}
            for _, k in ipairs(CH) do list[#list + 1] = { value = k, text = (s.channels[k] and "|cff66e070[x]|r " or "[  ] ") .. ChannelName(k) } end
            UI.OpenMenu(self, list, nil, function(v) s.channels[v] = not s.channels[v] end, 180)
        end)
        chs:SetPoint("TOPLEFT", 600, yy)
        local cl = UI.Text(fm, 10, C.dim, "body"); cl:SetPoint("TOPLEFT", 22, yy - 22); cl:SetWidth(440)
        s._label = cl
    end
    p.msgBtn = UI.Button(fm, "", 150, 26, "red", function() RC.running = not RC.running; wipe(timers); engine:Show(); RC.Refresh() end); p.msgBtn:SetPoint("BOTTOMLEFT", 0, 0)
    p.msgs = c.slots

    -- (7.0) el anuncio de banda es de Pathwatch Raid Tools: si está cargado, la pestaña lleva hasta él
    local prt = IsAddOnLoaded("PathwatchRaidTools")
    if prt then
        local cv = CreateFrame("Frame", nil, fl); cv:SetAllPoints(); cv:SetFrameLevel(fl:GetFrameLevel() + 30); cv:EnableMouse(true)
        UI.Panel(cv, { 0.035, 0.04, 0.052, 0.97 }, { 0.20, 0.23, 0.29 })
        local t = UI.Text(cv, 14, C.text, "body"); t:SetPoint("CENTER", 0, 30); t:SetWidth(520); t:SetJustifyH("CENTER")
        t:SetText("El anuncio de banda («se buscan») lo lleva |cff40dcc8Pathwatch Raid Tools|r, que ya está cargado: así no salen dos anuncios en los canales.")
        local b = UI.Button(cv, "Abrir el anuncio de banda", 210, 28, "red", function()
            local P = _G.PathwatchRaidTools
            if P and P.Hub and P.Hub.Open then P.Hub:Open("lfm") elseif SlashCmdList.PATHWATCHRT then SlashCmdList.PATHWATCHRT("lfm") end
        end)
        b:SetPoint("TOP", t, "BOTTOM", -110, -16)
        local aqui = UI.Button(cv, "Usar aquí igualmente", 210, 28, "dark", function() CFG().lfmAqui = true; cv:Hide(); RC.Refresh() end)
        aqui:SetPoint("LEFT", b, "RIGHT", 10, 0)
        if CFG().lfmAqui then cv:Hide() end
    end
    local primera = prt and "com" or "lfm"
    p.tabs:Select(primera); show(primera)
end

function RC.Refresh()
    local p = RC.page
    if not p or not p.cur or not p:IsVisible() then return end
    if p.cur == "lfm" then
        p.preview:SetText(RC.TextoLFM())
        p.lfmBtn:SetLabel(RC.lfm and "Parar anuncio" or "Empezar anuncio")
        for i, row in ipairs(p.rows) do
            local e = RC.inbox[i]
            if e then
                local gs = (e.gs or 0) > 0 and (W.GSTablas and W.GSTablas.Hex(e.gs) or "") .. "GS " .. e.gs .. "|r" or "|cff8a93a2GS ?|r"
                local min = CFG().lfm.minGS or 0
                row.n:SetText(W.ColorName(e.name, e.class) .. "  " .. gs .. ((e.gs or 0) > 0 and e.gs < min and " |cffff6a60(bajo)|r" or "") .. "  |cff8a93a2" .. date("%H:%M", e.t) .. "|r")
                row.m:SetText(e.msg)
                row.inv:SetScript("OnClick", function() InviteUnit(e.name) end)
                row.no:SetScript("OnClick", function() for k, x in ipairs(RC.inbox) do if x == e then table.remove(RC.inbox, k) break end end; RC.Refresh() end)
                row:SetScript("OnClick", function() ChatFrame_SendTell(e.name) end)
                row:Show()
            else row:Hide() end
        end
    elseif p.cur == "com" then
        p.comPrev:SetText(RC.TextoComunidad())
        p.comBtn:SetLabel(RC.community and "Parar reclutamiento" or "Empezar a reclutar")
    elseif p.cur == "msg" then
        p.msgBtn:SetLabel(RC.running and "Parar mensajes" or "Empezar mensajes")
        for _, s in ipairs(p.msgs) do
            local t = {}
            for _, k in ipairs(CH) do if s.channels[k] then t[#t + 1] = ChannelName(k) end end
            if s._label then s._label:SetText(#t > 0 and ("en: " .. table.concat(t, ", ")) or "sin canales") end
        end
    end
    for _, w in ipairs(p.ctl) do if w.Update then w:Update() end end
end
section.refresh = function() RC.Refresh() end
section.tick = function(p) if p.cur == "lfm" then RC.Refresh() end end
