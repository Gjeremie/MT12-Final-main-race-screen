local shared = ...


local function ico_cle() -- icone du bandeau
  lcd.drawFilledRectangle(120, 1, 5, 5, ERASE)
  lcd.drawFilledRectangle(121, 1, 3, 7, ERASE)
  lcd.drawFilledRectangle(119, 2, 7, 3, ERASE)
  lcd.drawFilledRectangle(121, 1, 3, 3, FORCE)
end

-- ============== REGLAGE ESC Hobbywing Mini28 ==============
-- CH6  = mode pilotage / reglage + reglage selectionne
-- CH12 = valeur a ecrire sur l'ESC (valeurs 64 a 114 : autre separateur CH6)
-- 1-esc.txt = 5 presets (SAVE, VOIR puis APPLY)
-- Bat (envoye par le recepteur EPW6, 0 a 99) = etat + valeurs lues sur l'ESC
--   0 a 54 valeur, 55 = +55, 56 = +110, 60 a 85 numero du reglage, 90 a 99 etat

local noms = {
"1A Run Mode","1B Max Fwd","1C Max Rev","1D Cutoff V","1E ESC Temp","1F BEC Volt","1G Rotation",
"2A Thr Rate","2B Neutral","2C Init Force","2D Coast","2E PWM Freq","2F Soft Value","2G Soft Range",
"3A Drag Brake","3B Max Brake","3C Brake Rate","3D Brake Freq","4A Boost Tim","4B Boost Activ",
"4C Boost Start","4D Boost End","5A Turbo Tim","5B Turbo Delay","5C Turbo Inc","5D Turbo Dec"
}
local NB = #noms -- 26 reglages

-- valeur maxi de chaque reglage (mini = 0 sauf Thr Rate et Brake Rate = 1)
local maxi = {2,24,3,36,2,1,1, 30,7,14,15,8,30,13, 100,100,20,8,56,1, 69,114,56,11,10,10}

-- textes des reglages a choix (separes par |)
local listes = {
[1]="Fwd/Brk|Fwd/Rev/Br|Fwd/Rev",
[2]="30%|32%|34%|36%|38%|40%|42%|44%|46%|48%|50%|53%|56%|59%|62%|65%|68%|71%|74%|77%|80%|85%|90%|95%|100%",
[3]="25%|50%|75%|100%",
[5]="Off|105C|125C",
[6]="6.0 V|7.4 V",
[7]="CCW|CW",
[12]="1K|2K|4K|8K|12K|16K|24K|32K|Custom",
[14]="0%|10%|20%|25%|30%|35%|40%|45%|50%|55%|60%|65%|70%|75%",
[18]="1K|2K|3K|4K|6K|8K|12K|16K|Custom",
[20]="RPM|Auto",
[24]="Instant|0.02s|0.05s|0.1s|0.15s|0.2s|0.25s|0.3s|0.4s|0.5s|0.7s|1.0s"
}

-- codes CH6 (une des 64 positions)
local PILOTAGE = 9    -- offset 30 = valeur d'origine du mixage CH6
local REGLAGE  = 16   -- mode reglage, curseur sur MODE
local VUE      = 18   -- 18 a 43 : reglage 1 a 26 selectionne
local SEPARE_H = 54   -- envoi : separateur, la valeur qui suit est CH12 + 64
local SEPARE   = 56   -- envoi : debut et separation entre deux valeurs
local APPLIQUE = 60   -- envoi : ecrire les valeurs recues
local OFF6  = 30      -- offsets d'origine des mixages
local OFF12 = 150

local actif = false   -- true = ESC en mode reglage
local choix = false   -- texte affiche : true = reglage, false = pilotage
local rot = 0         -- 0 = MODE, 4 a 29 = reglages
local modif = false
local rebound = 0
local entree = 0      -- heure du passage en reglage
local valeur = 0      -- valeur en cours de modif
local vals = {}       -- valeurs lues sur l'ESC
local idx = nil       -- reglage annonce par l'ESP32
local etat = nil      -- etat ESP32 (90 a 97)
local niveau = 0      -- 1 = valeur +55, 2 = valeur +110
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
  if i == 8 or i == 17 then return 1 end
  return 0
end

local function borne(i, v)
  return math.max(mini(i), math.min(maxi[i], v))
end

local function codeValeur(v) -- CH12 ne transmet que 0 a 63
  return v % 64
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
    if v == 0 then return "Off" end
    if v == 1 then return "Auto" end
    return string.format("%.1f V", 4.0 + (v - 2) * 0.1)
  end
  if i == 9 then return (v + 3) .. " %" end
  if i == 10 then return (v + 1) .. " %" end
  if i == 11 or i == 15 or i == 16 then return v .. " %" end
  if i == 13 or i == 19 or i == 23 then return v .. " deg" end
  if i == 21 then return (500 + 500 * v) .. " rpm" end
  if i == 22 then return (3000 + 500 * v) .. " rpm" end
  if i == 25 or i == 26 then
    if v == 10 then return "Instant" end
    return tostring(3 * (v + 1))
  end
  return tostring(v)
end

-- decodage de la variable retour de l'ESP32
local function lecture()
  local b = getValue('Bat')
  if b >= 86 then
    etat = b
    idx = nil
  elseif b >= 60 then
    local n = b - 59 -- numero du reglage (1 a 26)
    etat = nil
    if n ~= idx then
      -- la valeur n'est gardee que si le numero SUIVANT arrive juste apres :
      -- un symbole perdu ne peut pas la ranger dans un autre reglage
      if idx and brut and n == idx % NB + 1 then vals[idx] = brut + 55 * niveau end
      idx = n
      brut = nil
      niveau = 0
    end
  elseif idx then
    if b == 55 or b == 56 then
      niveau = b - 54
    else
      brut = b
    end
  end
end

local messages = {
[86]="rep abimee",
[90]="lecture...", [91]="ecriture..", [92]="OK ecrit", [93]="code rate",
[94]="ECHEC ecr", [95]="gaz !!", [96]="rien recu", [97]="ESC muet", [99]="rallumer"
}

-- securite : a l'ouverture de la page on est toujours en pilotage
if model.getMix(5, 1).offset ~= OFF6 then
  envoie(5, OFF6)
  envoie(11, OFF12)
end

-- ============== PRESETS (fichier 1-esc.txt) ==============
-- 5 presets de 26 reglages, 3 caracteres par reglage completes par des x
local NB_PRESETS = 5
local fichEsc = "/SCRIPTS/TELEMETRY/" .. string.sub(model.getInfo().name,1,1) .. "-esc.txt"
local presets = {}    -- presets[p][i] = valeur
local preset = 1      -- preset choisi

local function litPresets()
  local file = io.open(fichEsc, "r")
  if not file then return end -- fichier absent : presets vides
  for p = 1, NB_PRESETS do
    local bloc = io.read(file, NB * 3)
    local t = {}
    for i = 1, NB do
      t[i] = tonumber((string.gsub(string.sub(bloc, i * 3 - 2, i * 3), "x", "")))
      if t[i] == nil or borne(i, t[i]) ~= t[i] then t = nil break end
    end
    presets[p] = t -- nil = preset vide
  end
  io.close(file)
end

local function ecritPreset() -- ecrit seulement le preset choisi (meme methode que 0-log)
  local file = io.open(fichEsc, "a")
  if not file then return false end
  io.seek(file, (preset - 1) * NB * 3)
  for i = 1, NB do
    local x = tostring(math.floor(presets[preset][i]))
    io.write(file, string.rep("x", 3 - #x) .. x)
  end
  io.close(file)
  return true
end

litPresets()

-- toutes les valeurs de l'ESC sont recues ?
local function complet()
  for i = 1, NB do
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

-- ============== ENVOI de valeurs au recepteur (une modif, ou un preset avec APPLY) ==============
-- le recepteur renvoie chaque valeur pour controle avant d'ecrire l'ESC : une valeur mal recue
-- n'est jamais ecrite (message "ECHEC envoi")
local envoiP = nil    -- envoi en cours

local function demarreEnvoi(liste)
  envoiP = {liste = liste, k = 1, phase = "debut", t = getTime(), vu = false, ch12 = OFF12, niveau = 0}
end

local function demarreApply()
  local liste = {}
  for i = 1, NB do
    local v = presets[preset][i]
    if v ~= vals[i] then
      liste[#liste + 1] = {i = i, v = v}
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
  envoiP.niveau = 0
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
      envoiP.ch12 = offsetCode(codeValeur(e.v))
      phase("valeur")
    end
  elseif ph == "valeur" then       -- CH12 = valeur
    if duree > 50 then phase("item") end
  elseif ph == "item" then         -- CH6 = reglage, attendre le renvoi de l'ESP32
    if b == 59 + e.i then
      envoiP.vu = true
      envoiP.niveau = 0
    elseif envoiP.vu and (b == 55 or b == 56) then
      envoiP.niveau = b - 54
    elseif envoiP.vu and b < 55 and b + 55 * envoiP.niveau == e.v then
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
  if envoiP.liste[envoiP.k].v >= 64 then ch6 = SEPARE_H end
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
"Max Forward Force|Force gaz max|Defaut= 100",  -- 1B Max Fwd
"Max Reverse Force|Vitesse max marche|arriere|Defaut= 50%",  -- 1C Max Rev
"Cutoff Voltage|Regler 7.0v pour lipo 2s|3.5 / cell",  -- 1D Cutoff V
"ESC Thermal Protection|Defaut= 105 deg",  -- 1E ESC Temp
"BEC Voltage|6.0V / 7.4V|Defaut= 6V",  -- 1F BEC Volt
"Motor Rotation|CCW / CW|Defaut= CCW",  -- 1G Rotation
"Throttle Rate Control|Vitesse de reaction gaz|Petit= gaz souple|Grand= gaz rapide|Defaut= 15|>25 trop dur gerer gaz",  -- 2A Thr Rate
"Neutral Range|Defaut= 4%",  -- 2B Neutral
"Initial Throttle Force|Defaut= 2%",  -- 2C Init Force
"Coast|Defaut= 0",  -- 2D Coast
"PWM Drive Frequency|Petit= gaz agressif|Grand= gaz souple|Defaut= 4K",  -- 2E PWM Freq
"Softening Value|Couple a bas regime|Petit= fort couple|Grand= faible couple|Defaut= 15|>25 trop mou",  -- 2F Soft Value
"Softening Range|Plage softening (dans|les bas regimes (de 0%|a ... %|Defaut= 70%",  -- 2G Soft Range
"Drag Brake|Defaut= 0",  -- 3A Drag Brake
"Max Brake Force|Force de freinage|Defaut= 98% (car a 100% |frein non lineaire trop|fort d'un coup)",  -- 3B Max Brake
"Brake Rate Control|Vitesse reaction frein|Petit= frein souple|Grand= frein rapide|Defaut= 15",  -- 3C Brake Rate
"Brake Frequency|Petit= frein fort|Grand= frein faible|Defaut= 2K",  -- 3D Brake Freq
"Boost Timing|Timing seulement sur |plage gaz defini (haut|regime)|Defaut= 25 deg",  -- 4A Boost Tim
"Boost Timing Activation|Timing max quand gaz a|100%.    Defaut= RPM|RPM= activ selon Start|et End RPM. Plage choisi|AUTO= auto selon rpm",  -- 4B Boost Activ
"Boost Start RPM|Debut de plage activ|timing |proportionnel jusqu'a|End RPM|Defaut= 5000",  -- 4C Boost Start
"Boost End RPM|Fin plage timing.|Au dessus le Turbo|Timing max regle est|actif|Defaut= 20 000",  -- 4D Boost End
"Turbo Timing|Timing qui s'applique|seulement quand gaz a |100%|Defaut= 30 deg",  -- 5A Turbo Tim
"Turbo Delay|Delai avant activation|Turbo Timing|Defaut= Instant",  -- 5B Turbo Delay
"Turbo Increase Rate|Vitesse d'activation |Turbo timing en |deg/0.1sec|Defaut= 30 deg/0.1sec",  -- 5C Turbo Inc
"Turbo Decrease Rate|Vitesse desactivation |Turbo timing deg/0.1sec|(trop rapide= effet|frein non voulu)|Defaut= 30 deg/0.1sec"  -- 5D Turbo Dec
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

-- ============== PAGE ==============
-- ecran principal : rot 0 = MODE, 1 = PRESET, 2 = SAVE, 3 = VOIR, 4 a 33 = reglages
-- apercu          : cur 0 = APPLY, 1 = RETOUR, 2 a 27 = reglages du preset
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
      shared.changeScreen(12)
    end
    if event == EVT_VIRTUAL_MENU_LONG then -- bouton menu
      playTone(1200, 120,5) -- play tone
      shared.changeScreen(1)
    end
  end

---- lecture ESP32 ----
  if not actif then
    local b = getValue('Bat')
    etat = (b == 95 or b == 99) and b or nil -- gaz pas au neutre / rallumer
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
  local num = rot - 3   -- numero du reglage selectionne (1 a 26)

  if not envoiP then
    if apercu then
      if pas ~= 0 then
        local r = math.max(0, math.min(NB + 1, cur + pas))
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
        local r = math.max(0, math.min(NB + 3, rot + pas))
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
            for i = 1, NB do presets[preset][i] = vals[i] end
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
        local v = borne(num, valeur + pas)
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
          demarreEnvoi({{i = num, v = valeur}})
        end
      end
    end
  end

---- envoi CH6 / CH12 ----
  num = rot - 3
  local off6 = OFF6    -- pilotage
  local off12 = OFF12
  if envoiP then
    local code
    code, off12 = gereApply()
    off6 = offsetCode(code)
  elseif actif then
    if not apercu and num >= 1 then
      off6 = offsetCode(VUE + num - 1)
      if modif then off12 = offsetCode(codeValeur(valeur)) end
    else
      off6 = offsetCode(REGLAGE)
    end
  end
  envoie(5, off6)
  envoie(11, off12)

---- affichage ----
  lcd.drawText(1, 1, "REGLAGE ESC   MINI 28                          " , 0+INVERS) -- TITRE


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
    if msg then lcd.drawText(74, 20, msg, SMLSIZE) end
    local page = math.floor((math.max(cur - 2, 0)) / 3)
    for l = 1, 3 do
      local i = page * 3 + l
      local y = 20 + l * 9
      if i > NB then break end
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
    if msg then lcd.drawText(74, 11, msg, SMLSIZE) end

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
        if i <= NB then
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
    lcd.drawNumber(123, 56,"8", 0+INVERS) -- texte numero page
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
