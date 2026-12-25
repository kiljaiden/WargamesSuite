--[[ Puente con la versión Lite (va en el addon completo). Creado por Don Arequipa - Líder de la Comunidad Wargames.
     Con los dos addons instalados comparten datos: al salir, el completo deja una copia a la Lite; y si después has usado
     la Lite sola, el completo recoge lo suyo al entrar. Nunca pisa datos que no vengan de esa copia. ]]
function WargamesPuente(var, lite, carpeta)
  local db, ldb, p = _G[var], _G[lite], _G[lite .. "Puente"]
  local guardar
  if type(p) == "table" and type(ldb) == "table" and p.usado then
    if type(db) ~= "table" or not next(db) or (db.puente and db.puente == p.base) then _G[var] = ldb
    else guardar = ldb end                       -- las dos cambiaron por su lado: manda el completo y lo otro se conserva
  end
  local f = CreateFrame("Frame")
  f:RegisterEvent("PLAYER_LOGOUT")
  f:SetScript("OnEvent", function()
    if not IsAddOnLoaded(carpeta) or type(_G[var]) ~= "table" then return end
    local t = time()
    _G[var].puente = t
    _G[lite], _G[lite .. "Puente"] = _G[var], { base = t, copia = guardar or (type(p) == "table" and p.copia) or nil }
  end)
end
