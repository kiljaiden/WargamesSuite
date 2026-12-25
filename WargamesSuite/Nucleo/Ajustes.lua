--[[
    Wargames Suite 7 - ajustes y «acerca de»
      lib:ajustes   ventana, letra, minimapa, Red Wargames, BiS y monturas, y personas del Tablón
      lib:acerca    qué es la Suite, qué lleva cada addon de la comunidad y créditos
]]
local W = WGS
local UI, Libro = W.UI, W.Libro
local PW = WGSMedios
local C = UI.C

-- letra del Cuartel y sus ventanas (Nucleo/Letra.lua): W.db.letra = { font, letra }
local LT = select(2, ...).Letra
UI.Letra = LT      -- para las barras de Piezas.lua
LT.hayBarras = true
LT.escalaPropia = { leer = function() return W.db.window.scale or 1 end, poner = function(v) W.db.window.scale = v; Libro.Escala() end }
LT:Init(function()
    if not W.db then return nil end
    W.db.letra = W.db.letra or {}
    return W.db.letra
end)
for _, n in ipairs({ "WGSLibro", "WGSMatchPopup", "WGSDialog", "WGSTextDialog", "WGSDropdownMenu", "WGSMarcador" }) do LT:Add(n) end

-------------------------------------------------------------------------------
-- Ajustes
-------------------------------------------------------------------------------
local function Lista(t)
    local out = {}
    for k, v in pairs(t or {}) do if v then out[#out + 1] = k end end
    table.sort(out)
    return #out > 0 and table.concat(out, ", ") or "|cff666666nadie|r"
end

Libro.Registrar({
    key = "ajustes", name = "Ajustes", icon = "Interface\\Icons\\INV_Misc_Gear_01",
    desc = "Ventana, letra, minimapa, Red Wargames, módulos y personas del Tablón.",
    build = function(p)
        local izq = CreateFrame("Frame", nil, p); izq:SetPoint("TOPLEFT"); izq:SetPoint("BOTTOMLEFT"); izq:SetWidth(500)
        -- ventana
        local v = UI.Tarjeta(izq, "Ventana", "Interface\\Icons\\INV_Misc_Spyglass_03"); v:SetPoint("TOPLEFT"); v:SetPoint("TOPRIGHT"); v:SetHeight(236)
        local sc = UI.Slider(v.cuerpo, "Escala del Cuartel", 0.6, 1.3, 0.05, function() return W.db.window.scale or 1 end,
            function(x) W.db.window.scale = x; Libro.Escala() end, "%.2f")
        sc:SetPoint("TOPLEFT", 0, -4); sc:SetWidth(220)
        local ce = UI.Button(v.cuerpo, "Centrar", 100, 24, nil, function() Libro.Centrar() end); ce:SetPoint("TOPLEFT", 240, -10)
        p.mm = UI.Check(v.cuerpo, "Botón en el minimapa", function() return W.db.minimap.show end, function(x) W.db.minimap.show = x; W:ApplyMinimap() end)
        p.mm:SetPoint("TOPLEFT", 0, -52)
        local lt = UI.Text(v.cuerpo, 11, C.dim, "body"); lt:SetPoint("TOPLEFT", 0, -82); lt:SetText("Letra del Cuartel (común a los addons de la comunidad)")
        LT:Controls(v.cuerpo, 0, -98, { acento = C.red, texto = C.text, tenue = C.dim, fondo = { 0.05, 0.055, 0.07 } }, false, 160)

        -- red
        local r = UI.Tarjeta(izq, "Red Wargames", "Interface\\Icons\\INV_Misc_GroupNeedMore"); r:SetPoint("TOPLEFT", v, "BOTTOMLEFT", 0, -14); r:SetPoint("BOTTOMRIGHT")
        p.red = UI.Check(r.cuerpo, "Conectarme a la Red al entrar", function() return W.db.red.on end, function(x) W.Red:Encender(x) end,
            "El canal oculto «Wargames», el mismo para todos los addons Wargames, por el que viajan la presencia, el tablón, la agenda, los duelos y las versiones. No se ve en el chat.")
        p.red:SetPoint("TOPLEFT", 0, -2)
        local rt = UI.Text(r.cuerpo, 12, C.text, "body"); rt:SetPoint("TOPLEFT", 0, -30); rt:SetPoint("RIGHT", 0, 0); rt:SetJustifyV("TOP")
        rt:SetText("Por la Red solo viajan tu nombre, clase, nivel, GearScore, especialización, hermandad, facción, estado y lema, "
            .. "y las versiones de los addons de la comunidad que tengas. Nunca tu oro, tus personajes ni tu chat.")
        p.av = UI.Check(r.cuerpo, "Avisos de la agenda (15 minutos antes y al empezar)", function() return W.db.agenda.avisar end, function(x) W.db.agenda.avisar = x end)
        p.av:SetPoint("TOPLEFT", 0, -92)
        p.du = UI.Check(r.cuerpo, "Apuntar los duelos de otros que veo", function() return W.db.fama.vistos end, function(x) W.db.fama.vistos = x end)
        p.du:SetPoint("TOPLEFT", 0, -116)
        p.dc = UI.Check(r.cuerpo, "Compartir mis duelos en la Red", function() return W.db.fama.compartir end, function(x) W.db.fama.compartir = x end)
        p.dc:SetPoint("TOPLEFT", 0, -140)
        local olv = UI.Button(r.cuerpo, "Olvidar a los desconectados", 200, 24, nil, function()
            local lim = time() - 720
            for n, x in pairs(W.db.red.gente) do if (x.t or 0) < lim then W.db.red.gente[n] = nil end end
            W:Print("Lista de la Red limpia: solo quedan los conectados.")
        end)
        olv:SetPoint("BOTTOMLEFT", 0, 0)

        -- módulos
        local der = CreateFrame("Frame", nil, p); der:SetPoint("TOPLEFT", izq, "TOPRIGHT", 14, 0); der:SetPoint("BOTTOMRIGHT")
        local m = UI.Tarjeta(der, "BiS y monturas", "Interface\\Icons\\INV_Misc_Gem_Variety_02"); m:SetPoint("TOPLEFT"); m:SetPoint("TOPRIGHT"); m:SetHeight(200)
        local y = -2
        p.mods = {}
        for _, mod in ipairs(PW.MODULES) do
            if mod.key and not mod.core then
                local cb = UI.Check(m.cuerpo, PW.ModuleName(mod), function() return PW.IsEnabled(mod.key) end, function(x) PW.SetEnabled(mod.key, x); p.aviso:Show() end,
                    PW.ModuleDesc(mod))
                cb:SetPoint("TOPLEFT", 0, y); y = y - 26
                p.mods[#p.mods + 1] = cb
            end
        end
        p.aviso = UI.Text(m.cuerpo, 11, C.warn, "body"); p.aviso:SetPoint("TOPLEFT", 0, y - 6); p.aviso:SetText("Los cambios de módulos se ven al recargar la interfaz."); p.aviso:Hide()
        local rl = UI.Button(m.cuerpo, "Recargar la interfaz", 160, 24, "red", ReloadUI); rl:SetPoint("BOTTOMLEFT", 0, 0)

        -- tablón
        local t = UI.Tarjeta(der, "Personas del Tablón", "Interface\\Icons\\INV_Misc_Note_02"); t:SetPoint("TOPLEFT", m, "BOTTOMLEFT", 0, -14); t:SetPoint("BOTTOMRIGHT")
        local c1 = UI.Text(t.cuerpo, 11, C.dim, "body"); c1:SetPoint("TOPLEFT", 0, -2); c1:SetText("De confianza (sus noticias llevan sello)")
        p.conf = UI.Text(t.cuerpo, 12, C.text, "body"); p.conf:SetPoint("TOPLEFT", c1, "BOTTOMLEFT", 0, -4); p.conf:SetPoint("RIGHT", 0, 0)
        local e = UI.Edit(t.cuerpo, 180, 22); e:SetPoint("TOPLEFT", p.conf, "BOTTOMLEFT", 0, -8)
        local add = UI.Button(t.cuerpo, "Añadir", 80, 22, nil, function()
            local n = strtrim(e:GetText() or ""); if n == "" then return end
            n = n:sub(1, 1):upper() .. n:sub(2):lower()
            W.db.tablon.confianza[n] = true; e:SetText(""); e:ClearFocus(); Libro.pages.ajustes.refrescar()
        end)
        add:SetPoint("LEFT", e, "RIGHT", 6, 0)
        local quitar = UI.Button(t.cuerpo, "Quitar todos", 100, 22, "danger", function() wipe(W.db.tablon.confianza); Libro.pages.ajustes.refrescar() end)
        quitar:SetPoint("LEFT", add, "RIGHT", 6, 0)
        local c2 = UI.Text(t.cuerpo, 11, C.dim, "body"); c2:SetPoint("TOPLEFT", e, "BOTTOMLEFT", 0, -16); c2:SetText("Silenciados (no ves sus noticias)")
        p.sil = UI.Text(t.cuerpo, 12, C.text, "body"); p.sil:SetPoint("TOPLEFT", c2, "BOTTOMLEFT", 0, -4); p.sil:SetPoint("RIGHT", 0, 0)
        local des = UI.Button(t.cuerpo, "Quitar el silencio a todos", 190, 22, nil, function() wipe(W.db.tablon.silencio); Libro.pages.ajustes.refrescar() end)
        des:SetPoint("TOPLEFT", p.sil, "BOTTOMLEFT", 0, -8)
        local ofi = UI.Text(t.cuerpo, 10, C.dim, "body"); ofi:SetPoint("BOTTOMLEFT", 0, 0); ofi:SetPoint("RIGHT", 0, 0)
        ofi:SetText("Los oficiales de tu hermandad cuentan como de confianza sin añadirlos.")

        p.refrescar = function()
            p.mm:Update(); p.red:Update(); p.av:Update(); p.du:Update(); p.dc:Update()
            for _, cb in ipairs(p.mods) do cb:Update() end
            p.conf:SetText(Lista(W.db.tablon.confianza)); p.sil:SetText(Lista(W.db.tablon.silencio))
        end
    end,
    refresh = function(p) p.refrescar() end,
})

-------------------------------------------------------------------------------
-- Acerca de
-------------------------------------------------------------------------------
local REPARTO = {
    { "Wargames Suite", "El Cuartel de la comunidad: Red Wargames, tablón, agenda, reclutamiento, vigía de versiones, marcador, torneos, Salón de la Fama, GearScore, BiS, personajes y colecciones." },
    { "Pathwatch Media", "Letras, barras, fondos, bordes, sonidos y voces en español para todos los addons (también los que traía la Suite, con los mismos nombres); explorador, narrador y sonidos del juego. /pwm" },
    { "Centinela", "Boss mods, avisos de jefe e interfaz completa." },
    { "Pathwatch Raid Tools", "Todo lo de banda: composición, pase de lista, reglas, enfriamientos, marcas, amenaza (/agro) y anuncio de banda." },
    { "Wargames Medidor", "El medidor de daño y sanación." },
    { "Eternal Reapers / El Tártaro", "Botín, fallos, puntos y misiones de su hermandad." },
    { "Pathwatch Boss Loot", "Jefes, botín y mapas de cada instancia." },
    { "Arsenal BiS", "La armería BiS completa; convive con el BiS de la Suite, que se aparta de las descripciones si Arsenal está cargado." },
    { "Buscador de Bandas", "Las bandas que se anuncian en el chat, ordenadas y filtradas." },
    { "Wargames Colores", "El selector de color." },
}
Libro.Registrar({
    key = "acerca", name = "Acerca de", icon = "Interface\\Icons\\INV_Misc_Book_11",
    desc = "Qué es Wargames Suite, qué hace cada addon de la comunidad y los créditos.",
    build = function(p)
        local h = CreateFrame("Frame", nil, p); h:SetPoint("TOPLEFT"); h:SetPoint("TOPRIGHT"); h:SetHeight(150)
        h:SetBackdrop({ bgFile = W.MEDIA .. "Heroe", edgeFile = UI.WHITE, edgeSize = 1 }); h:SetBackdropBorderColor(0.30, 0.34, 0.42, 1)
        local lg = h:CreateTexture(nil, "ARTWORK"); lg:SetTexture(W.MEDIA .. "LogoGrande"); lg:SetSize(150, 150); lg:SetPoint("LEFT", 14, 0)
        local t = UI.Text(h, 28, { 1, 1, 1 }); t:SetPoint("TOPLEFT", lg, "TOPRIGHT", 18, -26); t:SetText("WARGAMES |cffdc2a1fSUITE|r  |cff8a949e" .. W.VERSION .. "|r")
        local s = UI.Text(h, 13, UI.ORO, "body"); s:SetPoint("TOPLEFT", t, "BOTTOMLEFT", 2, -8)
        s:SetText("Creado por Don Arequipa - Líder de la Comunidad Wargames")
        local d = UI.Text(h, 12, C.text, "body"); d:SetPoint("TOPLEFT", s, "BOTTOMLEFT", 0, -10); d:SetPoint("RIGHT", -20, 0)
        d:SetText("El Cuartel de la Comunidad Wargames: une a la comunidad de todas las hermandades y facciones, organiza sus torneos y eventos, "
            .. "y guarda su historia en el Salón de la Fama.")
        local r = UI.Tarjeta(p, "Cada addon, su especialidad", "Interface\\Icons\\INV_Misc_Map_01"); r:SetPoint("TOPLEFT", h, "BOTTOMLEFT", 0, -14); r:SetPoint("BOTTOMRIGHT", 0, 40)
        local y = -2
        for _, x in ipairs(REPARTO) do
            local a = UI.Text(r.cuerpo, 13, UI.ORO); a:SetPoint("TOPLEFT", 0, y); a:SetWidth(210); a:SetText(x[1])
            local b = UI.Text(r.cuerpo, 12, C.text, "body"); b:SetPoint("TOPLEFT", 220, y); b:SetPoint("RIGHT", 0, 0); b:SetText(x[2])
            y = y - math.max(22, b:GetStringHeight() + 8)
        end
        local cr = UI.Text(p, 10, C.dim, "body"); cr:SetPoint("BOTTOMLEFT", 2, 8); cr:SetPoint("RIGHT", 0, 0)
        cr:SetText("Créditos: datos BiS de Arsenal BiS y BiS-Tooltip (MIT) · GearScore 3.x y BonusScanner (ideas y fórmula) · LibSharedMedia-3.0 · comandos /wgs y /pwm")
    end,
})
