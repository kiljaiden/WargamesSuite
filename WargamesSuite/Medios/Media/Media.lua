--[[ Wargames Suite - Medios/Media/Media.lua
     Desde la 7.0.1 la Suite no registra medios ni tiene explorador: eso es de Pathwatch Media (/pwm).
     Sus barras, fondos, bordes y sonidos pasaron a Pathwatch Media con los mismos nombres. Aquí solo quedan las dos ayudas que usan el tema y el BiS. ]]
local PW = WGSMedios
local LSM = LibStub and LibStub("LibSharedMedia-3.0", true)
PW.LSM = LSM
PW.MEDIA_LABEL = { font = "Fuentes", statusbar = "Barras", background = "Fondos", border = "Bordes", sound = "Sonidos" }

-- ruta de un medio de LibSharedMedia por nombre (nil si no existe)
function PW.RawMedia(kind, name)
    if not (LSM and name) then return nil end
    return LSM:Fetch(kind, name, true)
end

function PW.PlayMedia(name)
    local p = PW.RawMedia("sound", name)
    if not p and name == "Pathwatch Fanfarria" then p = "Sound\\Interface\\LevelUp.wav" end  -- sin Pathwatch Media
    if p then PlaySoundFile(p) end
end
