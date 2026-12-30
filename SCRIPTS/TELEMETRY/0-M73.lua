local shared = ...

local function ico_cle() -- icone du bandeau
  lcd.drawFilledRectangle(120, 1, 5, 5, ERASE)
  lcd.drawFilledRectangle(121, 1, 3, 7, ERASE)
  lcd.drawFilledRectangle(119, 2, 7, 3, ERASE)
  lcd.drawFilledRectangle(121, 1, 3, 3, FORCE)
end

-- ============== REGLAGE ESC Hobbywing XR8 ==============
-- CH6  = mode pilotage / reglage + reglage selectionne
-- CH12 = valeur a ecrire sur l'ESC
-- 0-esc.txt = 5 presets (SAVE, VOIR puis APPLY)
-- Bat (variable "retour" ESP32, 0 a 99) = etat + valeurs lues sur l'ESC
--   0 a 54 valeur, 55 hors plage, 60 a 89 numero du reglage, 90 a 97 etat

local noms = {
"1A Run Mode","1B Rev Force","1C Lipo Cells","1D Cutoff V","1E ESC Temp",
"1F Mot. Temp","1G BEC Volt","1H Sensor","1I Rotation","1J Phase A/C",
"2A Thr Rate","2B Thr Curve","2C Neutral","2D Init Thr","2E Coast",
"2F Drive Freq","2G Softening","2H Soft Range","2I RPM Limit","3A Drag Brake",
"3B Max Brake","3C Init Brake","3D Brake Rate","3E Brk Curve","3F Brake Freq",
"4A Boost Tim","5A Turbo Tim","5B Turbo Dly","5C Turbo Inc","5D Turbo Dec"
}

-- valeur maxi de chaque reglage (mini = 0 sauf 2A et 3D = 1)
local maxi = {2,3,5,79,1, 1,24,1,1,1, 30,1,2,14,15, 7,30,13,6,100, 100,51,20,1,5, 48,48,15,10,10}

-- textes des reglages a choix (separes par |)
local listes = {
[1]="Fwd/Brk|Fwd/Rev/Br|Fwd/Rev",
[2]="25%|50%|75%|100%",
[3]="Auto|2S|3S|4S|5S|6S",
[5]="Enabled|Disabled",
[6]="Enabled|Disabled",
[8]="Full Sens.|Hybrid",
[9]="CCW|CW",
[10]="Enabled|Disabled",
[12]="Linear|Custom",
[13]="6%|8%|10%",
[16]="2K|3K|4K|8K|12K|16K|24K|32K|Custom",
[18]="0%|10%|20%|25%|30%|35%|40%|45%|50%|55%|60%|65%|70%|75%",
[19]="Unlimited|40 000|37 000|34 000|31 000|28 000|25 000",
[24]="Linear|Custom",
[25]="0.5K|1K|2K|4K|8K|16K|Custom",
[28]="Instant|0.05s|0.1s|0.15s|0.2s|0.25s|0.3s|0.35s|0.4s|0.45s|0.5s|0.6s|0.7s|0.8s|0.9s|1.0s",
[29]="3|6|9|12|15|18|21|24|27|30|Instant",
[30]="3|6|9|12|15|18|21|24|27|30|Instant"
}

-- codes CH6 (une des 64 positions)
local PILOTAGE = 12   -- offset 40 = valeur d'origine du mixage CH6
local REGLAGE  = 16   -- mode reglage, curseur sur MODE
local VUE      = 18   -- 18 a 47 : reglage 1 a 30 selectionne
local SEPARE   = 56   -- envoi : debut et separation entre deux valeurs
local APPLIQUE = 60   -- envoi : ecrire les valeurs recues

local actif = false   -- true = ESC en mode reglage
local choix = false   -- texte affiche : true = reglage, false = pilotage
local rot = 0         -- 0 = MODE, 1 a 30 = reglages
local modif = false
local rebound = 0
local entree = 0      -- heure du passage en reglage
local valeur = 0      -- valeur en cours de modif
local vals = {}       -- valeurs lues sur l'ESC
local idx = nil       -- reglage annonce par l'ESP32
local etat = nil      -- etat ESP32 (90 a 97)
local hors = false    -- la valeur est hors plage CH12
local brut = nil      -- valeur recue, pas encore confirmee
local pret = false    -- true quand les valeurs de la 1ere page sont recues

-- envoie une des 64 positions sur une voie (meme methode que 0-M6)
local function offsetCode(code)
  return math.floor(code * 3.0556 + 3.75 + 0.5)
end

local function envoie(ch, offset) -- ch : 5 = channel 6, 11 = channel 12
  if model.getMix(ch, 1).offset ~= offset then
    local tab = model.getMix(ch, 0) -- copier ligne 1
    tab.multiplex = 2 -- remplacer channel
    tab.offset = offset
    model.deleteMix(ch, 1) -- suppr ligne 2
    model.insertMix(ch, 1, tab) -- coller dans ligne 2
  end
end

local function mini(i)
  if i == 11 or i == 23 then return 1 end
  return 0
end

-- valeurs autorisees avec 64 positions
local function borne(i, v)
  if i == 4 then -- 1D : Disabled, Auto, puis 10.0 a 20.4 V
    if v >= 2 and v < 27 then v = 27 end
    return math.max(0, math.min(79, v))
  end
  if i == 20 then return math.max(0, math.min(50, v)) end   -- 3A : 0 a 50 %
  if i == 21 then return math.max(50, math.min(100, v)) end -- 3B : 50 a 100 %
  return math.max(mini(i), math.min(maxi[i], v))
end

local function suivant(i, v, pas)
  if i == 4 then
    if v == 1 and pas > 0 then return 27 end
    if v == 27 and pas < 0 then return 1 end
  end
  return borne(i, v + pas)
end

local function codeValeur(i, v)
  if i == 4 and v >= 27 then return v - 25 end
  if i == 21 then return v - 50 end
  return v
end

-- symbole recu -> valeur du reglage
local function decode(i, b)
  if i == 4 then
    if hors or b < 2 then return b end
    return b + 25
  end
  if i == 20 and hors then return b + 51 end
  if i == 21 and not hors then return b + 50 end
  return b
end

local function texte(i, v)
  if v == nil then return "..." end
  if listes[i] then
    local n = 0
    for mot in string.gmatch(listes[i], "[^|]+") do
      if n == v then return mot end
      n = n + 1
    end
    return "?" .. v
  end
  if i == 4 then
    if v == 0 then return "Disabled" end
    if v == 1 then return "Auto" end
    return string.format("%.1f V", 5.0 + (v - 2) * 0.2)
  end
  if i == 7 then return string.format("%.1f V", 6.0 + v * 0.1) end
  if i == 14 then return (v + 1) .. " %" end
  if i == 15 or i == 20 or i == 21 then return v .. " %" end
  if i == 22 then
    if v == 0 then return "= Drag Br" end
    return (v - 1) .. " %"
  end
  if i == 17 or i == 26 or i == 27 then return v .. " deg" end
  return tostring(v)
end

-- decodage de la variable retour de l'ESP32
local function lecture()
  local b = getValue('Bat')
  if b >= 90 then
    etat = b
    idx = nil
  elseif b >= 60 then
    local n = b - 59 -- numero du reglage (1 a 30)
    etat = nil
    if n ~= idx then
      -- la valeur n'est gardee que si le numero SUIVANT arrive juste apres :
      -- un symbole perdu ne peut pas la ranger dans un autre reglage
      if idx and brut and n == idx % 30 + 1 then vals[idx] = decode(idx, brut) end
      idx = n
      brut = nil
      hors = false
    end
  elseif idx then
    if b == 55 then
      hors = true
    else
      brut = b
    end
  end
end

local messages = {
[90]="lecture...", [91]="ecriture..", [92]="OK ecrit", [93]="ECHEC lect",
[94]="ECHEC ecr", [95]="moteur !!", [96]="retour...", [97]="ECHEC ret"
}

-- securite : a l'ouverture de la page on est toujours en pilotage
if model.getMix(5, 1).offset ~= offsetCode(PILOTAGE) then
  envoie(5, offsetCode(PILOTAGE))
  envoie(11, 90)
end

-- ============== PRESETS (fichier 0-esc.txt) ==============
-- 5 presets de 30 reglages, 3 caracteres par reglage completes par des x
local NB_PRESETS = 5
local fichEsc = "/SCRIPTS/TELEMETRY/" .. string.sub(model.getInfo().name,1,1) .. "-esc.txt"
local presets = {}    -- presets[p][i] = valeur
local preset = 1      -- preset choisi

local function litPresets()
  local file = io.open(fichEsc, "r")
  if not file then return end -- fichier absent : presets vides
  for p = 1, NB_PRESETS do
    local bloc = io.read(file, 90)
    local t = {}
    for i = 1, 30 do
      t[i] = tonumber((string.gsub(string.sub(bloc, i * 3 - 2, i * 3), "x", "")))
      if t[i] == nil then t = nil break end
    end
    presets[p] = t -- nil = preset vide
  end
  io.close(file)
end

local function ecritPreset() -- ecrit seulement le preset choisi (meme methode que 0-log)
  local file = io.open(fichEsc, "a")
  if not file then return false end
  io.seek(file, (preset - 1) * 90)
  for i = 1, 30 do
    local x = tostring(math.floor(presets[preset][i]))
    io.write(file, string.rep("x", 3 - #x) .. x)
  end
  io.close(file)
  return true
end

litPresets()

-- toutes les valeurs de l'ESC sont recues ?
local function complet()
  for i = 1, 30 do
    if vals[i] == nil then return false end
  end
  return true
end

local info = nil      -- petit message temporaire
local infoFin = 0
local function affiche(msg)
  info = msg
  infoFin = getTime() + 200
end

-- ============== ENVOI de valeurs a l'ESP32 (une modif, ou un preset avec APPLY) ==============
-- l'ESP32 renvoie chaque valeur pour controle avant d'ecrire l'ESC : une valeur mal recue
-- n'est jamais ecrite (message "ECHEC envoi")
local envoiP = nil    -- envoi en cours

local function demarreEnvoi(liste)
  envoiP = {liste = liste, k = 1, phase = "debut", t = getTime(), vu = false, ch12 = 90}
end

local function demarreApply()
  local liste = {}
  for i = 1, 30 do
    local v = presets[preset][i]
    -- borne() : on n'envoie pas une valeur que CH12 ne peut pas transmettre
    if v ~= vals[i] and borne(i, v) == v then
      liste[#liste + 1] = {i = i, v = v, code = codeValeur(i, v)}
    end
  end
  if #liste == 0 then
    affiche("deja OK")
    return
  end
  demarreEnvoi(liste)
end

local function phase(p)
  envoiP.phase = p
  envoiP.t = getTime()
  envoiP.vu = false
end

local function finApply()
  envoiP = nil
  idx = nil
  brut = nil
end

-- avance l'envoi et retourne le code CH6 et l'offset CH12
local function gereApply()
  local b = getValue('Bat')
  local e = envoiP.liste[envoiP.k]
  local duree = getTime() - envoiP.t
  local ph = envoiP.phase

  if ph == "debut" then            -- attendre que l'ESP32 soit pret
    if b == 98 then phase("pause") elseif duree > 300 then phase("abandon") end
  elseif ph == "pause" then        -- CH6 = separateur, CH12 inchange
    if duree > 50 then
      envoiP.ch12 = offsetCode(e.code)
      phase("valeur")
    end
  elseif ph == "valeur" then       -- CH12 = valeur
    if duree > 50 then phase("item") end
  elseif ph == "item" then         -- CH6 = reglage, attendre le renvoi de l'ESP32
    if b == 59 + e.i then
      envoiP.vu = true
    elseif envoiP.vu and b == e.code then
      if envoiP.k < #envoiP.liste then
        envoiP.k = envoiP.k + 1
        phase("pause")
      else
        phase("fin")
      end
    elseif duree > 500 then
      phase("abandon")
    end
  elseif ph == "fin" then          -- demande d'ecriture
    if b == 91 then phase("ecriture")
    elseif b == 92 then phase("ok")
    elseif b == 94 then phase("echec")
    elseif duree > 500 then phase("abandon") end
  elseif ph == "ecriture" then
    if b == 92 then phase("ok")
    elseif b == 94 then phase("echec")
    elseif duree > 6000 then phase("abandon") end
  end

  local ch6 = SEPARE
  ph = envoiP.phase
  if ph == "item" then
    ch6 = VUE + envoiP.liste[envoiP.k].i - 1
  elseif ph == "fin" then
    ch6 = APPLIQUE
  elseif ph == "ecriture" or ph == "abandon" then
    ch6 = REGLAGE
  end
  local ch12 = envoiP.ch12

  if ph == "ok" then
    for _, x in ipairs(envoiP.liste) do vals[x.i] = x.v end
    finApply()
    ch6 = REGLAGE
  elseif ph == "echec" then
    finApply()
    ch6 = REGLAGE
  elseif ph == "abandon" and getTime() - envoiP.t > 100 then
    finApply()
    affiche("ECHEC envoi")
    ch6 = REGLAGE
  end
  return ch6, ch12
end

-- ============== POPUP d'aide (affiche tant que le volant est tourne) ==============
-- textes a remplir : "|" = retour a la ligne, 6 lignes maxi d'environ 21 caracteres
local aide = {
"Running mode|Forward / Brake|Forward/Reverse/Brake|Forward / Reverse",  -- 1A Run Mode
"Max Reverse Force|Vitesse max marche|arriere",  -- 1B Rev Force
"Lipo Cells|Auto ou nb de S|Defaut= 6S",  -- 1C Lipo Cells
"Cutoff Voltage|Regler 19v pour lipo 6s|3.15 / cell",  -- 1D Cutoff V
"ESC Thermal Protection|Defaut= Disabled",  -- 1E ESC Temp
"Motor Thermal Protect.|Defaut= Disabled",  -- 1F Mot. Temp
"BEC Voltage|De 6 a 8.4 V|Defaut= 7.4V",  -- 1G BEC Volt
"Sensor Mode|Full Sensored|Hybrid= Sensored basse|vitesse et Sensorless|haute vitesse|Defaut= Full Sensored",  -- 1H Sensor
"Motor Rotation|CCW / CW|Defaut= CCW",  -- 1I Rotation
"Phase-AC Swap|Inversion fil moteur|Defaut= Disabled",  -- 1J Phase A/C
"Throttle Rate Control|Vitesse de reaction gaz|Petit= gaz souple|Grand= gaz rapide|Defaut= 20|>25 trop dur gerer gaz",  -- 2A Thr Rate
"Throttle Curve|Linear ou autre|Defaut= Linear",  -- 2B Thr Curve
"Neutral Range|Defaut= 6%",  -- 2C Neutral
"Initial Throttle Force|Defaut= 1%",  -- 2D Init Thr
"Coast|Defaut= 0",  -- 2E Coast
"PWM Drive Frequency|Petit= gaz agressif|Grand= gaz souple|Defaut= 12K",  -- 2F Drive Freq
"Softening Value|Couple a bas regime|Petit= fort couple|Grand= faible couple|Defaut= 5|>25 trop mou",  -- 2G Softening
"Softening Range|Plage softening (dans|les bas regimes (de 0%|a ... %|Defaut= 50%",  -- 2H Soft Range
"RPM Limit|Limite RPM pour moteur|4 poles|Defaut= unlimited",  -- 2I RPM Limit
"Drag Brake Force|Defaut= 0",  -- 3A Drag Brake
"Max Brake Force|Force de freinage|Defaut= 98% (car a 100% |frein non lineaire trop|fort d'un coup)",  -- 3B Max Brake
"Initial Brake Force|Defaut= 0",  -- 3C Init Brake
"Brake Rate Control|Vitesse reaction frein|Petit= frein souple|Grand= frein rapide|Defaut= 20",  -- 3D Brake Rate
"Brake Curve|Linear ou autre|Defaut= Linear",  -- 3E Brk Curve
"Brake Frequency|Petit= frein fort|Grand= frein faible|Defaut= 2K",  -- 3F Brake Freq
"Boost Timing|Timing effectif sur|toute la plage des gaz|et progressif|Defaut= 0 deg",  -- 4A Boost Tim
"Turbo Timing|Timing qui s'applique|seulement quand gaz a |100%|Defaut= 0 deg",  -- 5A Turbo Tim
"Turbo Delay|Delai avant activation|Turbo Timing|Defaut= 0.1s",  -- 5B Turbo Dly
"Turbo Increase Rate|Vitesse d'activation |Turbo timing en |deg/0.1sec|Defaut= 5 deg/0.1sec",  -- 5C Turbo Inc
"Turbo Decrease Rate|Vitesse desactivation |Turbo timing deg/0.1sec|(trop rapide= effet|frein non voulu)|Defaut= 10 deg/0.1sec"  -- 5D Turbo Dec
}
local SEUIL_VOLANT = 150 -- course du volant (0 a 1024) a partir de laquelle le popup s'affiche

local function popup(i)
  lcd.drawFilledRectangle(16, 10, 112, 54, ERASE) -- ligne blanche autour
  lcd.drawFilledRectangle(17, 11, 111, 53, FORCE) -- cadre noir
  lcd.drawFilledRectangle(18, 12, 109, 51, ERASE) -- fond blanc
  local x, y = 19, 13
  local att = SMLSIZE + INVERS -- premiere ligne en inverse
  for ligne in string.gmatch(aide[i] or "", "[^|]+") do
    lcd.drawText(x, y, ligne, att)
    if att ~= SMLSIZE then x, y = 20, 14 end -- les autres lignes restent 1 pixel en retrait
    att = SMLSIZE
    y = y + 8
  end
end

-- Alerte BEC : message a la place de "lecture...", "ecriture..", etc. quand il n'y en a pas
local function message(y, msg)
  if msg then
    lcd.drawText(74, y, msg, SMLSIZE)
  elseif getValue('Bat') == 99 then -- Alerte BEC
    lcd.drawText(74, y, "Alert ESC", SMLSIZE + INVERS + BLINK)
  end
end

-- ============== PAGE ==============
-- ecran principal : rot 0 = MODE, 1 = PRESET, 2 = SAVE, 3 = VOIR, 4 a 33 = reglages
-- apercu          : cur 0 = APPLY, 1 = RETOUR, 2 a 31 = reglages du preset
local apercu = false
local cur = 1

function shared.run(event)
  lcd.clear()

---- touche bascule entre ecran (bloquees en mode reglage ESC) -----------------
  if not actif and not modif then
    if event == EVT_VIRTUAL_NEXT_PAGE then -- bouton menu
      playTone(1200, 120,5) -- play tone
      shared.changeScreen(10)
    end
    if event == EVT_VIRTUAL_PREV_PAGE then -- bouton menu
      playTone(1200, 120,5) -- play tone
      shared.changeScreen(15)
    end
    if event == EVT_VIRTUAL_MENU_LONG then -- bouton menu
      playTone(1200, 120,5) -- play tone
      shared.changeScreen(1)
    end
  end

---- lecture ESP32 ----
  if not actif then
    local b = getValue('Bat')
    etat = (b == 96 or b == 97) and b or nil
  elseif envoiP then
    local b = getValue('Bat')
    etat = (b == 91 or b == 92 or b == 94) and b or nil
  else
    lecture()
  end

---- boutons ----
  -- 1 s sans rotary apres l'entree, pour que l'ESP32 voie bien le code "reglage"
  if actif and rot == 0 and not modif and getTime() - entree < 100 then
    if event == EVT_VIRTUAL_NEXT or event == EVT_VIRTUAL_PREV then event = 0 end
  end
  local enter = event == EVT_VIRTUAL_ENTER and (getTime() - rebound) > 20 -- anti rebond
  local pas = 0
  if event == EVT_VIRTUAL_NEXT then pas = 1 end
  if event == EVT_VIRTUAL_PREV then pas = -1 end
  local num = rot - 3   -- numero du reglage selectionne (1 a 30)

  if not envoiP then
    if apercu then
      if pas ~= 0 then
        local r = math.max(0, math.min(31, cur + pas))
        if r ~= cur then
          cur = r
          playTone(1200, 50,5) -- play tone
        end
      end
      if enter and cur < 2 then
        rebound = getTime()
        playTone(1200, 120,5) -- play tone
        if cur == 1 then
          apercu = false
        elseif complet() and etat == nil then
          apercu = false
          demarreApply()
        else
          affiche("pas pret")
        end
      end
    elseif not modif then
      if actif and pas ~= 0 then
        local r = math.max(0, math.min(33, rot + pas))
        if r ~= rot then
          rot = r
          playTone(1200, 50,5) -- play tone
        end
      end
      if enter then
        rebound = getTime()
        playTone(1200, 120,5) -- play tone
        if rot == 0 or rot == 1 then
          modif = true
        elseif rot == 2 then -- SAVE
          if complet() and etat == nil then
            presets[preset] = {}
            for i = 1, 30 do presets[preset][i] = vals[i] end
            if ecritPreset() then affiche("OK save") else affiche("ECHEC SD") end
          else
            affiche("pas pret")
          end
        elseif rot == 3 then -- VOIR
          if presets[preset] then
            apercu = true
            cur = 1 -- curseur sur RETOUR
          else
            affiche("vide")
          end
        elseif vals[num] ~= nil and etat == nil then
          modif = true
          valeur = borne(num, vals[num])
        end
      end
    elseif rot == 0 then
      if pas ~= 0 then
        choix = not choix
        playTone(1200, 50,5) -- play tone
      end
      if enter then -- valide le mode
        rebound = getTime()
        playTone(1200, 120,5) -- play tone
        modif = false
        if choix ~= actif then
          actif = choix
          entree = getTime()
          vals = {}
          pret = false
          idx = nil
          brut = nil
          etat = nil
        end
      end
    elseif rot == 1 then -- choix du preset
      if pas ~= 0 then
        preset = math.max(1, math.min(NB_PRESETS, preset + pas))
        playTone(1200, 50,5) -- play tone
      end
      if enter then
        rebound = getTime()
        playTone(1200, 120,5) -- play tone
        modif = false
      end
    else
      if pas ~= 0 then
        local v = suivant(num, valeur, pas)
        if v ~= valeur then
          valeur = v
          playTone(1200, 50,5) -- play tone
        end
      end
      if enter then -- valide et enregistre sur l'ESC
        rebound = getTime()
        playTone(1200, 120,5) -- play tone
        modif = false
        if valeur ~= vals[num] then
          demarreEnvoi({{i = num, v = valeur, code = codeValeur(num, valeur)}})
        end
      end
    end
  end

---- envoi CH6 / CH12 ----
  num = rot - 3
  local code = PILOTAGE
  local off12 = 90 -- valeur d'origine du mixage CH12
  if envoiP then
    code, off12 = gereApply()
  elseif actif then
    if not apercu and num >= 1 then
      code = VUE + num - 1
      if modif then off12 = offsetCode(codeValeur(num, valeur)) end
    else
      code = REGLAGE
    end
  end
  envoie(5, offsetCode(code))
  envoie(11, off12)

---- affichage ----
  lcd.drawText(1, 1, "REGLAGE ESC  XR8+ G2S                           " , 0+INVERS) -- TITRE

 ico_cle() -- icone du bandeau
  

  -- afficher la liste d'un coup, quand les 5 premieres valeurs sont la
  if actif and not pret then
    pret = vals[1] ~= nil and vals[2] ~= nil and vals[3] ~= nil and vals[4] ~= nil and vals[5] ~= nil
  end

  local msg = messages[etat]
  if actif and not pret and not msg and (idx or next(vals)) then msg = "lecture..." end
  if getTime() < infoFin then msg = info end
  if envoiP and envoiP.phase ~= "ecriture" then
    msg = "envoi " .. envoiP.k .. "/" .. #envoiP.liste
  end

  if apercu then
    lcd.drawText(1, 11, "APERCU PRESET " .. preset, SMLSIZE + INVERS)
    lcd.drawText(1, 20, "APPLY", cur == 0 and SMLSIZE + INVERS or SMLSIZE)
    lcd.drawText(40, 20, "RETOUR", cur == 1 and SMLSIZE + INVERS or SMLSIZE)
    message(20, msg) -- Alerte BEC
    local page = math.floor((math.max(cur - 2, 0)) / 3)
    for l = 1, 3 do
      local i = page * 3 + l
      local y = 20 + l * 9
      local v = presets[preset][i]
      lcd.drawText(1, y, noms[i], cur == i + 1 and SMLSIZE + INVERS or SMLSIZE)
      lcd.drawText(72, y, texte(i, v), SMLSIZE)
      if vals[i] ~= nil and vals[i] ~= v then
        lcd.drawText(123, y, "!", SMLSIZE) -- different de la valeur actuelle
      end
    end
    if cur >= 2 then
      lcd.drawText(1, 56, "ESC actuel: " .. texte(cur - 1, vals[cur - 1]), SMLSIZE)
    end
  else
    local fv = SMLSIZE
    if rot == 0 then
      fv = SMLSIZE + INVERS
      if modif then fv = SMLSIZE + INVERS + BLINK end
    end
    lcd.drawText(1, 11, "MODE:", SMLSIZE + INVERS)
    lcd.drawText(29, 11, choix and "reglage" or "pilotage", fv)
    message(11, msg) -- Alerte BEC

    if actif then
      local fp = SMLSIZE
      if rot == 1 then
        fp = SMLSIZE + INVERS
        if modif then fp = SMLSIZE + INVERS + BLINK end
      end
      lcd.drawText(1, 20, "PRESET:" .. preset, fp)
      lcd.drawText(48, 20, "SAVE", rot == 2 and SMLSIZE + INVERS or SMLSIZE)
      lcd.drawText(76, 20, "VOIR", rot == 3 and SMLSIZE + INVERS or SMLSIZE)
      if not presets[preset] then lcd.drawText(104, 20, "vide", SMLSIZE) end

      local page = math.floor((math.max(num, 1) - 1) / 4)
      for l = 1, 4 do
        local i = page * 4 + l
        if i <= 30 then
          local y = 20 + l * 9
          local fn = SMLSIZE
          local f = SMLSIZE
          local v = pret and vals[i] or nil
          if i == num then
            if modif then
              f = SMLSIZE + INVERS
              v = valeur
            elseif envoiP and #envoiP.liste == 1 and envoiP.liste[1].i == i then
              f = SMLSIZE + INVERS
              v = envoiP.liste[1].v
            else
              fn = SMLSIZE + INVERS
            end
          end
          lcd.drawText(1, y, noms[i], fn)
          lcd.drawText(72, y, texte(i, v), f)
        end
      end
    end

    -- page:
    lcd.drawNumber(123, 56,"9", 0+INVERS) -- texte numero page
  end

  ---- popup d'aide : en dernier pour passer par dessus la page ----
  local item = nil -- numero de l'item sous le curseur
  if apercu then
    if cur >= 2 then item = cur - 1 end
  elseif actif and rot >= 4 then
    item = rot - 3
  end
  if item and math.abs(getValue('input30')) > SEUIL_VOLANT then popup(item) end -- input30 = Vol

end
