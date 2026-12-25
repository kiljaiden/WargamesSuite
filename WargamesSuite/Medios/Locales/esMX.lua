-- Pathwatch Media - Español (México): hereda de esES y cambia lo que se dice distinto
WGSMedios.AddLocale("esMX", {
    base = "esES",
    L = {
        ["Settings"] = "Configuración",
        ["OPTIONS"] = "CONFIGURACIÓN",
        ["HOME_SUB"] = "Todas las herramientas de Pathwatch en un solo lugar. Haz clic en una para abrirla aquí adentro.",
        ["HOME_TITLE"] = "¿Qué quieres hacer?",
        ["Embed windows in the command center"] = "Abrir las ventanas adentro del centro de mando",
        ["TIP_MINIMAP"] = "Clic: centro de mando  ·  Shift+clic: montura aleatoria  ·  Clic derecho y arrastrar: mover",
        ["D_Comp"] = "Clases de la banda, sinergias (celeridad cuerpo a cuerpo, daño de hechizos, reabastecimiento) y quién va sin frasco o sin comida.",
        ["D_LFM"] = "Arma el anuncio de \"se buscan\" con la banda, los roles y el equipo mínimo, y lo repite solo en los canales que elijas.",
        ["D_Automsg"] = "Hasta 4 mensajes que se repiten solos cada X segundos en los canales que quieras (comercio, reclutamiento...).",
    },
    D = {
        ["Grab All Loot"] = "Tomar todo el botín",
        ["Shift-Click item to add:"] = "Shift+clic en un objeto para agregarlo:",
        ["Shift-Click: Settings"] = "Shift+clic: configuración",
        ["Add"] = "Agregar", ["Custom Added"] = "Agregado a mano", ["Add Fake Spellers"] = "Agregar lanzadores de prueba",
        ["Delete"] = "Eliminar", ["Save Text"] = "Guardar texto", ["Paste SR CSV (Ctrl+V), click Import"] = "Pega el CSV de SR (Ctrl+V) y haz clic en Importar",
        ["Paste HR CSV, click Import"] = "Pega el CSV de HR y haz clic en Importar",
        ["Click SCAN to start."] = "Haz clic en ESCANEAR para empezar.",
        ["Click to edit wishlist"] = "Clic para editar la lista",
        ["Paste an export string below and click Import:"] = "Pega abajo un texto exportado y haz clic en Importar:",
    },
    P = {
        ["Item placed in trade. Confirm manually."] = "Objeto puesto en el comercio. Confírmalo tú mismo.",
        [" w me spec/gs!"] = " mándenme susurro con espe/GS!",
    },
})
-- inglés: todo tal cual
WGSMedios.AddLocale("enUS", { L = {
    ["SUBTITLE"] = "COMMAND CENTER", ["GROUP_GENERAL"] = "GENERAL", ["GROUP_RAID"] = "RAID", ["GROUP_LOOT"] = "LOOT",
    ["GROUP_CHAR"] = "CHARACTER", ["GROUP_CHAT"] = "CHAT", ["HOME_TITLE"] = "What do you want to do?",
    ["HOME_SUB"] = "Every Pathwatch tool in one place. Click one to open it right here.", ["QUICK"] = "QUICK ACTIONS",
    ["OPTIONS"] = "OPTIONS", ["Automatic"] = "Automatic",
    ["LANG_RELOAD"] = "Language changed. Some texts update when each window is reopened; /reload to change everything.",
    ["TIP_MINIMAP"] = "Click: command center  ·  Shift+click: random mount  ·  Right-drag: move",
    ["WINDOW_CLOSED"] = "The module window was closed.", ["Loaded"] = "loaded. Type /pw to open the command center.",
    ["M_Comp"] = "Raid composition", ["D_Comp"] = "Raid classes, synergies (melee haste, spell damage, replenishment) and who is missing flask or food.",
    ["M_LFM"] = "Recruiting (LFM)", ["D_LFM"] = "Builds your LFM message with raid, roles and minimum gear, and repeats it in the channels you pick.",
    ["M_Threat"] = "Threat & Salvation", ["D_Threat"] = "Threat grid for paladins, hunters and rogues: coordinates Hand of Salvation, Misdirection and Tricks.",
    ["M_Strats"] = "Strategies", ["D_Strats"] = "Short Naxxramas and heroic dungeon tactics per role, to read or share with the raid.",
    ["M_SR"] = "Soft reserves (SR)", ["D_SR"] = "Soft-reserve loot distribution: import the CSV, run MS/OS rolls and keep the history.",
    ["M_Bis"] = "BiS list", ["D_Bis"] = "Best items per slot and phase, with alternatives, notes and a warning when one drops.",
    ["M_Talents"] = "Talents & bars", ["D_Talents"] = "Save and load talent and action bar profiles, also across characters and realms.",
    ["M_Mount"] = "Mounts", ["D_Mount"] = "Random mount that picks flying or ground for the zone. Choose which ones are in the draw.",
    ["M_Automsg"] = "Auto messages", ["D_Automsg"] = "Up to 4 messages repeated every X seconds in the channels you want (trade, recruiting...).",
} })
