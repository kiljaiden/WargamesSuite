if WargamesSuiteLite.reposo then return end --[[
    Wargames Suite - GearScore Scanner: tablas de GearScore 3.0
    Parten de GearScore 3.1.17 (Mirrikat45, edición UltimoWoW) y las mejoran:
      * FÓRMULA de cada objeto: idéntica a la original, para que "5800 de GearScore" signifique lo mismo que en el
        resto del servidor (filas A y B por nivel de objeto, escalas de rareza, modificador de ranura, Titán y cazador).
      * CALIDAD: la original se cortaba en 6000 (con ICC 25 heroico todo se veía igual) y además cambiaba el verde por el
        azul. Ahora hay tramos hasta 7000+ y el color sale como dice la tabla. Nombres en español.
      * RANURAS: qué se puede encantar en 3.3.5 de verdad (arcos, armas de fuego y ballestas llevan mira; las varitas y
        los objetos de mano izquierda no), hebilla de cinturón y los encantamientos que solo ponen los encantadores.
      * FICHAS: T8 y T8.5 (las de siempre) calculadas con la fórmula, más las de T9 y T10 que faltaban.
      * ESPECIALIZACIONES: los pesos de la original eran 0 o 1 (sirve / no sirve) y había topes mal puestos (pícaros con
        66 de golpe, tanques sin tope de defensa). Ahora son pesos reales de 3.3.5 por especialización, con topes de
        golpe que tienen en cuenta los talentos, pericia y defensa (540).
]]
local W = WGS
local T = {}
W.GSTablas = T
T.VERSION = "3.0"

-------------------------------------------------------------------------------
-- Fórmula (igual que GearScore: puntuación = (nivel - A) / B * modificador de ranura * 1.8618 * escala de calidad)
-------------------------------------------------------------------------------
T.ESCALA = 1.8618
T.FORMULA = {
    A = { [4] = { A = 91.4500, B = 0.6500 }, [3] = { A = 81.3750, B = 0.8125 }, [2] = { A = 73.0000, B = 1.0000 } },   -- nivel > 120
    B = { [4] = { A = 26.0000, B = 1.2000 }, [3] = { A = 0.7500, B = 1.8000 }, [2] = { A = 8.0000, B = 2.0000 }, [1] = { A = 0.0000, B = 2.2500 } },
}
-- rareza del objeto -> fila de la fórmula y escala (legendario cuenta como épico ×1,3; gris y blanco casi nada)
T.RAREZA = {
    [0] = { fila = 2, escala = 0.005 }, [1] = { fila = 2, escala = 0.005 }, [2] = { fila = 2, escala = 1 },
    [3] = { fila = 3, escala = 1 }, [4] = { fila = 4, escala = 1 }, [5] = { fila = 4, escala = 1.3 },
    [7] = { fila = 3, escala = 1, nivel = 187.05 },   -- reliquias de familia: como un azul de nivel 187 (lo que hacía GearScore)
}
-- ranuras: modificador, número de ranura de personaje, se encanta, notas
T.RANURA = {
    INVTYPE_HEAD           = { mod = 1.0000, slot = 1,  enc = true },              -- arcano de reputación
    INVTYPE_NECK           = { mod = 0.5625, slot = 2,  enc = false },
    INVTYPE_SHOULDER       = { mod = 0.7500, slot = 3,  enc = true },              -- inscripción
    INVTYPE_CHEST          = { mod = 1.0000, slot = 5,  enc = true },
    INVTYPE_ROBE           = { mod = 1.0000, slot = 5,  enc = true },
    INVTYPE_WAIST          = { mod = 0.7500, slot = 6,  enc = false, hebilla = true }, -- hebilla de cinturón eterna (ranura extra)
    INVTYPE_LEGS           = { mod = 1.0000, slot = 7,  enc = true },              -- armadura de piernas / hilo
    INVTYPE_FEET           = { mod = 0.7500, slot = 8,  enc = true },
    INVTYPE_WRIST          = { mod = 0.5625, slot = 9,  enc = true },
    INVTYPE_HAND           = { mod = 0.7500, slot = 10, enc = true },
    INVTYPE_FINGER         = { mod = 0.5625, slot = 11, enc = false, encantador = true }, -- solo encantadores
    INVTYPE_TRINKET        = { mod = 0.5625, slot = 13, enc = false },
    INVTYPE_CLOAK          = { mod = 0.5625, slot = 15, enc = true },
    INVTYPE_2HWEAPON       = { mod = 2.0000, slot = 16, enc = true },
    INVTYPE_WEAPONMAINHAND = { mod = 1.0000, slot = 16, enc = true },
    INVTYPE_WEAPON         = { mod = 1.0000, slot = 16, enc = true },
    INVTYPE_WEAPONOFFHAND  = { mod = 1.0000, slot = 17, enc = true },
    INVTYPE_SHIELD         = { mod = 1.0000, slot = 17, enc = true },
    INVTYPE_HOLDABLE       = { mod = 1.0000, slot = 17, enc = false },
    INVTYPE_RANGED         = { mod = 0.3164, slot = 18, enc = true },              -- arcos (mira)
    INVTYPE_RANGEDRIGHT    = { mod = 0.3164, slot = 18, enc = true, varita = true }, -- armas de fuego y ballestas sí; varitas no
    INVTYPE_THROWN         = { mod = 0.3164, slot = 18, enc = false },
    INVTYPE_RELIC          = { mod = 0.3164, slot = 18, enc = false },
}
-- multiplicadores especiales (los de GearScore)
T.CAZADOR = { melee = 0.3164, distancia = 5.3224 }
T.TITAN = 0.5                     -- dos armas de dos manos (Empuñadura de titán): cada una cuenta la mitad
T.RANURAS_PERSONAJE = { 1, 2, 3, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14, 15, 16, 17, 18 }   -- sin camisa (4) ni tabardo (19)
T.NOMBRE_RANURA = { [1] = "Cabeza", [2] = "Cuello", [3] = "Hombros", [5] = "Pecho", [6] = "Cintura", [7] = "Piernas", [8] = "Pies",
    [9] = "Muñecas", [10] = "Manos", [11] = "Anillo 1", [12] = "Anillo 2", [13] = "Abalorio 1", [14] = "Abalorio 2", [15] = "Espalda",
    [16] = "Mano derecha", [17] = "Mano izquierda", [18] = "A distancia" }

-------------------------------------------------------------------------------
-- Calidad (color) de una puntuación. Cada tramo: base + (puntuación - desde) × pendiente, por canal.
-------------------------------------------------------------------------------
T.CALIDAD = {
    { hasta = 1000, nombre = "Basura",     desde = 0,    r = { 0.55, 0.00045 }, g = { 0.55, 0.00045 }, b = { 0.55, 0.00045 } },
    { hasta = 2000, nombre = "Común",      desde = 1000, r = { 1.00, -0.00088 }, g = { 1.00, 0 },       b = { 1.00, -0.001 } },
    { hasta = 3000, nombre = "Poco común", desde = 2000, r = { 0.12, -0.00012 }, g = { 1.00, -0.00050 }, b = { 0.00, 0.001 } },
    { hasta = 4000, nombre = "Superior",   desde = 3000, r = { 0.00, 0.00069 },  g = { 0.50, -0.00022 }, b = { 1.00, -0.00003 } },
    { hasta = 5000, nombre = "Épico",      desde = 4000, r = { 0.69, 0.00025 },  g = { 0.28, 0.00019 },  b = { 0.97, -0.00096 } },
    { hasta = 6000, nombre = "Legendario", desde = 5000, r = { 0.94, 0.00006 },  g = { 0.47, -0.00047 }, b = { 0.00, 0 } },
    { hasta = 7000, nombre = "Mítico",     desde = 6000, r = { 1.00, 0 },        g = { 0.00, 0.00020 },  b = { 0.00, 0.00060 } },   -- rojo -> rosa
    { hasta = 1e9,  nombre = "Ascendido",  desde = 7000, r = { 0.90, 0 },        g = { 0.80, 0 },        b = { 0.50, 0 } },         -- oro de reliquia
}
function T.Calidad(score)
    score = math.max(0, score or 0)
    for _, q in ipairs(T.CALIDAD) do
        if score <= q.hasta then
            local d = score - q.desde
            local function ch(c) return math.max(0, math.min(1, c[1] + d * c[2])) end
            return ch(q.r), ch(q.g), ch(q.b), q.nombre
        end
    end
    return 0.9, 0.8, 0.5, "Ascendido"
end
function T.Hex(score) local r, g, b = T.Calidad(score); return format("|cff%02x%02x%02x", r * 255, g * 255, b * 255) end

-------------------------------------------------------------------------------
-- Puntuación de un objeto a partir de sus datos (pura: se prueba fuera del juego)
-------------------------------------------------------------------------------
function T.Puntuacion(nivel, rareza, equipLoc)
    local rz = T.RAREZA[rareza or -1]
    local rn = T.RANURA[equipLoc or ""]
    if not rz or not rn or not nivel then return 0, nivel end
    if rz.nivel then nivel = rz.nivel end
    local fila = (nivel > 120 and T.FORMULA.A or T.FORMULA.B)[rz.fila]
    if not fila then return 0, nivel end
    local s = math.floor(((nivel - fila.A) / fila.B) * rn.mod * T.ESCALA * rz.escala)
    if s < 0 then s = 0 end
    return s, (rz.nivel and 0 or nivel)
end

-------------------------------------------------------------------------------
-- Fichas de conjunto: nivel de las piezas que dan y ranura (nil = cualquier pieza: se muestra el intervalo)
-------------------------------------------------------------------------------
local FICHAS = {
    -- T8 (Ulduar 10): cabeza, manos, pecho, hombros, piernas de Vencedor / Conquistador / Protector
    [45649] = { 219, "INVTYPE_HEAD" }, [45647] = { 219, "INVTYPE_HEAD" }, [45648] = { 219, "INVTYPE_HEAD" },
    [45646] = { 219, "INVTYPE_HAND" }, [45644] = { 219, "INVTYPE_HAND" }, [45645] = { 219, "INVTYPE_HAND" },
    [45637] = { 219, "INVTYPE_CHEST" }, [45635] = { 219, "INVTYPE_CHEST" }, [45636] = { 219, "INVTYPE_CHEST" },
    [45661] = { 219, "INVTYPE_SHOULDER" }, [45659] = { 219, "INVTYPE_SHOULDER" }, [45660] = { 219, "INVTYPE_SHOULDER" },
    [45652] = { 219, "INVTYPE_LEGS" }, [45650] = { 219, "INVTYPE_LEGS" }, [45651] = { 219, "INVTYPE_LEGS" },
    -- T8.5 (Ulduar 25)
    [45632] = { 226, "INVTYPE_CHEST" }, [45633] = { 226, "INVTYPE_CHEST" }, [45634] = { 226, "INVTYPE_CHEST" },
    [45643] = { 226, "INVTYPE_HAND" }, [45641] = { 226, "INVTYPE_HAND" }, [45642] = { 226, "INVTYPE_HAND" },
    [45638] = { 226, "INVTYPE_HEAD" }, [45639] = { 226, "INVTYPE_HEAD" }, [45640] = { 226, "INVTYPE_HEAD" },
    [45653] = { 226, "INVTYPE_LEGS" }, [45654] = { 226, "INVTYPE_LEGS" }, [45655] = { 226, "INVTYPE_LEGS" },
    [45656] = { 226, "INVTYPE_SHOULDER" }, [45657] = { 226, "INVTYPE_SHOULDER" }, [45658] = { 226, "INVTYPE_SHOULDER" },
    -- T9: trofeos de la cruzada (cualquier pieza del conjunto de nivel 245/258)
    [47242] = { 245 }, [47557] = { 258 }, [47558] = { 258 }, [47559] = { 258 },
    -- T10: marcas de santificación (cualquier pieza 264) y heroicas (277)
    [52025] = { 264 }, [52026] = { 264 }, [52027] = { 264 }, [52028] = { 277 }, [52029] = { 277 }, [52030] = { 277 },
}
-- devuelve puntuación (o mínimo y máximo si sirve para varias piezas), nivel y ranura
function T.Ficha(itemId)
    local f = FICHAS[tonumber(itemId) or 0]
    if not f then return nil end
    if f[2] then local s = T.Puntuacion(f[1], 4, f[2]); return s, s, f[1], f[2] end
    local lo = T.Puntuacion(f[1], 4, "INVTYPE_HAND")      -- piezas de 0,75
    local hi = T.Puntuacion(f[1], 4, "INVTYPE_CHEST")     -- piezas de 1,0
    return lo, hi, f[1]
end

-------------------------------------------------------------------------------
-- Estadísticas (claves de BonusScanner): normalización de su valor en el "presupuesto" del objeto
-------------------------------------------------------------------------------
T.PRESUPUESTO = {
    STR = 1, AGI = 1, STA = 2 / 3, INT = 1, SPI = 1, BLOCK = 1, BLOCKVALUE = 0.65, DODGE = 1, PARRY = 1, RESILIENCE = 1,
    ARMORPEN = 1, EXPERTISE = 1, DEFENSE = 1, ATTACKPOWER = 0.5, RANGEDATTACKPOWER = 0.5, CRIT = 1, RANGEDCRIT = 1, TOHIT = 1,
    RANGEDHIT = 1, HASTE = 1, SPELLPEN = 0.8, SPELLPOW = 6 / 7, MANAREG = 2, ATTACKPOWERFERAL = 0.5,
}
T.NOMBRE_STAT = { STR = "Fuerza", AGI = "Agilidad", STA = "Aguante", INT = "Intelecto", SPI = "Espíritu", ARMOR = "Armadura",
    BLOCK = "Índice de bloqueo", BLOCKVALUE = "Valor de bloqueo", DODGE = "Índice de esquivar", PARRY = "Índice de parada",
    RESILIENCE = "Índice de temple", ARMORPEN = "Penetración de armadura", EXPERTISE = "Índice de pericia", DEFENSE = "Índice de defensa",
    ATTACKPOWER = "Poder de ataque", RANGEDATTACKPOWER = "Poder de ataque a distancia", ATTACKPOWERFERAL = "Poder de ataque feral",
    CRIT = "Índice de golpe crítico", RANGEDCRIT = "Crítico a distancia", TOHIT = "Índice de golpe", RANGEDHIT = "Golpe a distancia",
    HASTE = "Índice de celeridad", SPELLPEN = "Penetración de hechizos", SPELLPOW = "Poder con hechizos", MANAREG = "Maná cada 5 s",
    HEALTH = "Salud", MANA = "Maná", HEALTHREG = "Salud cada 5 s", ARCANERES = "Resistencia arcana", FIRERES = "Resistencia al fuego",
    FROSTRES = "Resistencia a la escarcha", NATURERES = "Resistencia a la naturaleza", SHADOWRES = "Resistencia a las sombras",
    HOLYRES = "Resistencia a lo sagrado", DPSMAIN = "DPS de arma", DPSRANGED = "DPS a distancia" }

-- índice por 1 % a nivel 80 (3.3.5)
T.INDICE = { golpe = 32.79, golpeHechizo = 26.23, pericia = 8.2, defensa = 4.92 }
local MELEE, SPELL = T.INDICE.golpe, T.INDICE.golpeHechizo

-------------------------------------------------------------------------------
-- Especializaciones: pesos relativos (la estadística principal = 1), topes y si llevan dos armas
--   golpe = { índice para el tope (con talentos), índice por 1 % }   pericia = índice del tope (26 de pericia)
--   defensa = true (tanque: 540 de defensa = 689 de índice)   dosArmas = true / false (nil = da igual)
-------------------------------------------------------------------------------
T.SPECS = {
    WARRIOR = {
        { nombre = "Armas", rol = "DAMAGER", dosArmas = false, golpe = { 8 * MELEE, MELEE }, pericia = 214,
          pesos = { STR = 1, ARMORPEN = 0.95, CRIT = 0.75, TOHIT = 0.9, EXPERTISE = 0.7, HASTE = 0.45, ATTACKPOWER = 0.45, AGI = 0.45, STA = 0.05 } },
        { nombre = "Furia", rol = "DAMAGER", dosArmas = true, golpe = { 5 * MELEE, MELEE }, pericia = 214,           -- Precisión 3 %
          pesos = { STR = 1, ARMORPEN = 1, CRIT = 0.85, TOHIT = 0.95, EXPERTISE = 0.8, HASTE = 0.6, ATTACKPOWER = 0.45, AGI = 0.5, STA = 0.05 } },
        { nombre = "Protección", rol = "TANK", dosArmas = false, defensa = true, pericia = 214,
          pesos = { STA = 1, DEFENSE = 0.85, DODGE = 0.65, PARRY = 0.6, BLOCK = 0.5, BLOCKVALUE = 0.45, EXPERTISE = 0.55, TOHIT = 0.45, STR = 0.5, AGI = 0.6 } },
    },
    PALADIN = {
        { nombre = "Sagrado", rol = "HEALER",
          pesos = { INT = 1, SPELLPOW = 0.85, CRIT = 0.75, HASTE = 0.6, MANAREG = 0.7, SPI = 0.1, STA = 0.1 } },
        { nombre = "Protección", rol = "TANK", defensa = true, pericia = 214,
          pesos = { STA = 1, DEFENSE = 0.85, DODGE = 0.65, PARRY = 0.6, BLOCK = 0.4, BLOCKVALUE = 0.35, EXPERTISE = 0.55, TOHIT = 0.45, STR = 0.5, AGI = 0.55, SPELLPOW = 0.15 } },
        { nombre = "Reprensión", rol = "DAMAGER", golpe = { 8 * MELEE, MELEE }, pericia = 214,
          pesos = { STR = 1, TOHIT = 1, EXPERTISE = 0.85, CRIT = 0.65, HASTE = 0.45, ARMORPEN = 0.45, ATTACKPOWER = 0.42, AGI = 0.55, SPELLPOW = 0.15, STA = 0.05 } },
    },
    DEATHKNIGHT = {
        { nombre = "Sangre (DPS)", rol = "DAMAGER", dosArmas = false, golpe = { 8 * MELEE, MELEE }, pericia = 214,
          pesos = { STR = 1, ARMORPEN = 0.9, TOHIT = 0.95, EXPERTISE = 0.6, CRIT = 0.55, HASTE = 0.45, ATTACKPOWER = 0.4, AGI = 0.25, STA = 0.05 } },
        { nombre = "Escarcha (DPS)", rol = "DAMAGER", dosArmas = true, golpe = { 5 * MELEE, MELEE }, pericia = 214,  -- Nervios de acero frío 3 %
          pesos = { STR = 1, TOHIT = 1, EXPERTISE = 0.7, HASTE = 0.55, CRIT = 0.5, ARMORPEN = 0.45, ATTACKPOWER = 0.4, AGI = 0.25, STA = 0.05 } },
        { nombre = "Profano (DPS)", rol = "DAMAGER", golpe = { 8 * MELEE, MELEE }, pericia = 214,
          pesos = { STR = 1, TOHIT = 0.9, HASTE = 0.6, CRIT = 0.55, EXPERTISE = 0.45, ARMORPEN = 0.35, ATTACKPOWER = 0.37, AGI = 0.25, STA = 0.05 } },
        { nombre = "Tanque", rol = "TANK", dosArmas = false, defensa = true, pericia = 214,
          pesos = { STA = 1, DEFENSE = 0.85, DODGE = 0.7, PARRY = 0.65, EXPERTISE = 0.55, TOHIT = 0.4, STR = 0.6, AGI = 0.45 } },
    },
    HUNTER = {
        { nombre = "Puntería", rol = "DAMAGER", golpe = { 5 * MELEE, MELEE },                                       -- Puntería enfocada 3 %
          pesos = { AGI = 1, ARMORPEN = 0.9, TOHIT = 1, CRIT = 0.6, RANGEDCRIT = 0.6, ATTACKPOWER = 0.45, RANGEDATTACKPOWER = 0.45, HASTE = 0.5, INT = 0.2, DPSRANGED = 0.5 } },
        { nombre = "Bestias", rol = "DAMAGER", golpe = { 5 * MELEE, MELEE },
          pesos = { AGI = 1, TOHIT = 1, CRIT = 0.7, RANGEDCRIT = 0.7, HASTE = 0.6, ATTACKPOWER = 0.45, RANGEDATTACKPOWER = 0.45, ARMORPEN = 0.45, INT = 0.2, DPSRANGED = 0.5 } },
        { nombre = "Supervivencia", rol = "DAMAGER", golpe = { 5 * MELEE, MELEE },
          pesos = { AGI = 1, TOHIT = 1, CRIT = 0.7, RANGEDCRIT = 0.7, HASTE = 0.55, ARMORPEN = 0.55, ATTACKPOWER = 0.45, RANGEDATTACKPOWER = 0.45, INT = 0.2, DPSRANGED = 0.5 } },
    },
    ROGUE = {
        { nombre = "Combate", rol = "DAMAGER", dosArmas = true, golpe = { 3 * MELEE, MELEE }, pericia = 214,         -- Precisión 5 %
          pesos = { AGI = 1, ARMORPEN = 0.9, TOHIT = 0.9, EXPERTISE = 0.85, HASTE = 0.7, CRIT = 0.7, ATTACKPOWER = 0.45, STR = 0.45, STA = 0.05 } },
        { nombre = "Asesinato", rol = "DAMAGER", dosArmas = true, golpe = { 3 * MELEE, MELEE }, pericia = 214,
          pesos = { AGI = 1, TOHIT = 0.9, EXPERTISE = 0.8, HASTE = 0.75, CRIT = 0.7, ARMORPEN = 0.55, ATTACKPOWER = 0.45, STR = 0.45, STA = 0.05 } },
        { nombre = "Sutileza", rol = "DAMAGER", dosArmas = true, golpe = { 3 * MELEE, MELEE }, pericia = 214,
          pesos = { AGI = 1, TOHIT = 0.85, ARMORPEN = 0.75, EXPERTISE = 0.75, CRIT = 0.7, HASTE = 0.65, ATTACKPOWER = 0.45, STR = 0.45, STA = 0.05 } },
    },
    PRIEST = {
        { nombre = "Disciplina", rol = "HEALER", pesos = { SPELLPOW = 1, INT = 0.65, HASTE = 0.6, CRIT = 0.45, SPI = 0.45, MANAREG = 0.5, STA = 0.1 } },
        { nombre = "Sagrado", rol = "HEALER", pesos = { SPELLPOW = 1, SPI = 0.65, HASTE = 0.6, INT = 0.55, CRIT = 0.45, MANAREG = 0.55, STA = 0.1 } },
        { nombre = "Sombra", rol = "DAMAGER", golpe = { 11 * SPELL, SPELL },                                          -- Foco de sombra 3 % + Miseria 3 %
          pesos = { SPELLPOW = 1, TOHIT = 1, HASTE = 0.75, CRIT = 0.55, SPI = 0.35, INT = 0.2, STA = 0.05 } },
    },
    SHAMAN = {
        { nombre = "Elemental", rol = "DAMAGER", golpe = { 14 * SPELL, SPELL },                                     -- Precisión elemental 3 %
          pesos = { SPELLPOW = 1, TOHIT = 1, HASTE = 0.75, CRIT = 0.55, INT = 0.3, MANAREG = 0.2, STA = 0.05 } },
        { nombre = "Mejora", rol = "DAMAGER", dosArmas = true, golpe = { 5 * MELEE, MELEE }, pericia = 214,          -- Doble empuñadura 3 %
          pesos = { AGI = 0.85, ATTACKPOWER = 0.45, STR = 0.45, INT = 0.3, SPELLPOW = 0.4, TOHIT = 1, EXPERTISE = 0.8, HASTE = 0.65, CRIT = 0.7, ARMORPEN = 0.3, STA = 0.05 } },
        { nombre = "Restauración", rol = "HEALER", pesos = { SPELLPOW = 1, HASTE = 0.85, MANAREG = 0.7, INT = 0.6, CRIT = 0.5, STA = 0.1 } },
    },
    MAGE = {
        { nombre = "Arcano", rol = "DAMAGER", golpe = { 14 * SPELL, SPELL },                                        -- Foco arcano 3 %
          pesos = { SPELLPOW = 1, TOHIT = 1, HASTE = 0.7, CRIT = 0.6, INT = 0.5, SPI = 0.25, STA = 0.05 } },
        { nombre = "Fuego", rol = "DAMAGER", golpe = { 14 * SPELL, SPELL },                                         -- Precisión 3 %
          pesos = { SPELLPOW = 1, TOHIT = 1, CRIT = 0.75, HASTE = 0.65, INT = 0.3, STA = 0.05 } },
        { nombre = "Escarcha", rol = "DAMAGER", golpe = { 14 * SPELL, SPELL },
          pesos = { SPELLPOW = 1, TOHIT = 1, HASTE = 0.7, CRIT = 0.6, INT = 0.3, STA = 0.05 } },
    },
    WARLOCK = {
        { nombre = "Aflicción", rol = "DAMAGER", golpe = { 14 * SPELL, SPELL },                                     -- Supresión 3 %
          pesos = { SPELLPOW = 1, TOHIT = 1, HASTE = 0.8, CRIT = 0.45, SPI = 0.4, INT = 0.3, STA = 0.05 } },
        { nombre = "Demonología", rol = "DAMAGER", golpe = { 17 * SPELL, SPELL },
          pesos = { SPELLPOW = 1, TOHIT = 1, HASTE = 0.75, CRIT = 0.55, SPI = 0.45, INT = 0.3, STA = 0.05 } },
        { nombre = "Destrucción", rol = "DAMAGER", golpe = { 17 * SPELL, SPELL },
          pesos = { SPELLPOW = 1, TOHIT = 1, HASTE = 0.75, CRIT = 0.65, SPI = 0.3, INT = 0.3, STA = 0.05 } },
    },
    DRUID = {
        { nombre = "Equilibrio", rol = "DAMAGER", golpe = { 13 * SPELL, SPELL },                                    -- Equilibrio de poder 4 %
          pesos = { SPELLPOW = 1, TOHIT = 1.05, HASTE = 0.8, CRIT = 0.6, INT = 0.3, SPI = 0.25, STA = 0.05 } },
        { nombre = "Feral (gato)", rol = "DAMAGER", golpe = { 8 * MELEE, MELEE }, pericia = 214,
          pesos = { AGI = 1, ARMORPEN = 0.9, STR = 0.8, ATTACKPOWERFERAL = 0.4, ATTACKPOWER = 0.4, CRIT = 0.6, TOHIT = 0.6, EXPERTISE = 0.55, HASTE = 0.35, STA = 0.05 } },
        { nombre = "Feral (oso)", rol = "TANK", pericia = 214,                        -- los osos no necesitan defensa
          pesos = { STA = 1, AGI = 0.75, DODGE = 0.6, DEFENSE = 0.45, EXPERTISE = 0.4, TOHIT = 0.3, STR = 0.3, ATTACKPOWERFERAL = 0.15, ARMORPEN = 0.15 } },
        { nombre = "Restauración", rol = "HEALER", pesos = { SPELLPOW = 1, HASTE = 0.85, SPI = 0.55, INT = 0.5, CRIT = 0.35, MANAREG = 0.6, STA = 0.1 } },
    },
}

-------------------------------------------------------------------------------
-- Afinidad del equipo con una especialización (pura).
--   stats = { CLAVE = valor } sumados de todo el equipo · flags = { sinEncantar = { ranuras... }, gemasVacias = n,
--   dosArmas = bool, escudo = bool }
-- Devuelve: porcentaje 0..1 y la lista de motivos { texto, efecto } para enseñarla.
-------------------------------------------------------------------------------
function T.Afinidad(spec, stats, flags)
    flags = flags or {}
    local total, util, motivos = 0, 0, {}
    local s = {}
    for k, v in pairs(stats) do s[k] = v end          -- copia: la original no se toca (fallo de GearScore 3.1)
    -- el golpe por encima del tope no sirve
    if spec.golpe and s.TOHIT then
        local tope = spec.golpe[1]
        if s.TOHIT > tope then
            motivos[#motivos + 1] = { format("Golpe por encima del tope (%d de %d)", s.TOHIT, math.floor(tope)), 0 }
            s.TOHITSOBRA = s.TOHIT - tope
            s.TOHIT = tope
        end
    end
    if spec.pericia and s.EXPERTISE and s.EXPERTISE > spec.pericia then s.EXPERTISE = spec.pericia end
    for k, v in pairs(s) do
        local p = T.PRESUPUESTO[k]
        if p and v > 0 then
            local valor = v * p
            total = total + valor
            util = util + valor * math.min(1, spec.pesos[k] or 0)
        end
    end
    if s.TOHITSOBRA then total = total + s.TOHITSOBRA end
    if total <= 0 then return 0, motivos end
    local pct = util / total
    -- penalizaciones
    if spec.golpe then
        local tope, porPct = spec.golpe[1], spec.golpe[2]
        local falta = tope - (stats.TOHIT or 0)
        if falta > porPct * 0.5 then
            local pen = math.min(0.25, (falta / porPct) * 0.02)
            pct = pct - pen
            motivos[#motivos + 1] = { format("Le faltan %.1f %% de golpe (%d de índice)", falta / porPct, math.floor(falta)), -pen }
        end
    end
    if spec.defensa then
        local def = (stats.DEFENSE or 0) / T.INDICE.defensa
        if def < 140 then
            local pen = ((140 - def) / 140) * 0.25
            pct = pct - pen
            motivos[#motivos + 1] = { format("Por debajo del tope de defensa (%d de 540)", 400 + math.floor(def)), -pen }
        end
    end
    if spec.dosArmas == true and flags.dosArmas == false then pct = pct - 0.1; motivos[#motivos + 1] = { "No lleva dos armas", -0.1 } end
    if spec.dosArmas == false and flags.dosArmas == true and not flags.titan then pct = pct - 0.1; motivos[#motivos + 1] = { "Lleva dos armas", -0.1 } end
    for _, slot in ipairs(flags.sinEncantar or {}) do
        local pen = 0.02 * (T.RANURA[slot] and T.RANURA[slot].mod or 1)
        pct = pct - pen
        motivos[#motivos + 1] = { "Sin encantar: " .. (T.NOMBRE_RANURA[T.RANURA[slot] and T.RANURA[slot].slot or 0] or slot), -pen }
    end
    if (flags.gemasVacias or 0) > 0 then
        local pen = 0.01 * flags.gemasVacias
        pct = pct - pen
        motivos[#motivos + 1] = { flags.gemasVacias .. " ranuras sin gema", -pen }
    end
    if flags.sinHebilla then pct = pct - 0.01; motivos[#motivos + 1] = { "Cinturón sin hebilla", -0.01 } end
    return math.max(0, math.min(1, pct)), motivos
end
