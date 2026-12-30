-- Compilation au choix : a mettre en ecran telemetrie a la place de TELM, le temps de compiler
-- molette = choisir, ENTER = compiler
local fichiers = {
  "0-TELM", "0-M1S", "0-M11", "0-M12", "0-M13", "0-M2", "0-M3", "0-M4S", "0-M4", "0-M5",
  "0-M6", "0-M7", "0-M71", "0-M72", "0-M73", "0-M8", "0-M9", "0-M91", "0-M10",
  "1-TELM", "1-M1S", "1-M11", "1-M2", "1-M4S", "1-M4", "1-M7", "1-M72", "1-M73",
  "1-M8", "1-M9", "1-M91", "1-M10"
}
local res = {}      -- resultat de chaque fichier
local cur = 1       -- fichier sous le curseur
local demande = nil -- fichier a compiler au cycle suivant
local erreur = ""

local function run(event)
  if demande then
    if collectgarbage then collectgarbage() end
    -- "tc" : part du .lua et force l'ecriture du .luac, sans executer le script
    local ok, err = loadScript("/SCRIPTS/TELEMETRY/" .. fichiers[demande] .. ".lua", "tc")
    res[demande] = ok and "OK" or "ECHEC"
    erreur = ok and "" or tostring(err)
    demande = nil
  elseif event == EVT_VIRTUAL_NEXT then
    cur = cur % #fichiers + 1
  elseif event == EVT_VIRTUAL_PREV then
    cur = (cur - 2) % #fichiers + 1
  elseif event == EVT_VIRTUAL_ENTER then
    demande = cur
    res[cur] = "..."
    erreur = ""
  end

  lcd.clear()
  lcd.drawText(1, 0, "COMPILATION", SMLSIZE + INVERS)
  local debut = math.floor((cur - 1) / 6) * 6
  for l = 1, 6 do
    local k = debut + l
    if fichiers[k] then
      lcd.drawText(1, l * 8, fichiers[k], cur == k and SMLSIZE + INVERS or SMLSIZE)
      lcd.drawText(50, l * 8, res[k] or "", SMLSIZE)
    end
  end
  lcd.drawText(1, 56, string.sub(erreur, -25), SMLSIZE) -- fin du message d'erreur
end

return { run = run }
