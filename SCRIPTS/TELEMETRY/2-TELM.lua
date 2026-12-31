-- Visualiseur manette Xbox monochrome (MT12, 128x64)

local PRESS_HOLD = 40       -- duree de maintien en centiemes de seconde (400 ms)
local lastPrevTime = -1000  -- dernier evenement PREV_PAGE  -> MENU   (GV2 -> ch20)
local lastNextTime = -1000  -- dernier evenement NEXT_PAGE  -> SELECT (GV1 -> ch19)

local page = 1              -- 1 = manette, 2 = page schema, 3 = page speciale (MENU long)
local NB_PAGES = 2          -- pages accessibles a la molette (la page 3 n'en fait pas partie)
local returnPage = 1        -- page a laquelle on revient en quittant la page 3

local items = { -- nom des modeles
  "0-XB8",
  "1-GLR",
  "2-PC"
}

local selected = 0 -- 0 = aucune ligne sélectionnée au démarrage

local function runAction(index)
  if index == 1 then
    -- Action pour la ligne 1
	if switchModel then
  switchModel("0-XB8")   -- nom exact du modèle
  return 0
end
	
  elseif index == 2 then
    -- Action pour la ligne 2
		if  switchModel then
  switchModel("1-GLR")   -- nom exact du modèle
  return 0
end
	
  elseif index == 3 then
    -- Action pour la ligne 3

	
  end
end


local function clamp(v, minVal, maxVal)
  if v < minVal then return minVal end
  if v > maxVal then return maxVal end
  return v
end

local function isPressed(chName)
  return (getValue(chName) or 0) > 0
end

local function line(x1, y1, x2, y2)
  lcd.drawLine(x1, y1, x2, y2, SOLID, FORCE)
end

-- Cercle (point median) : symetrie exacte sur 8 octants
local function drawCircleOutline(cx, cy, r)
  local x, y, err = r, 0, 0
  while x >= y do
    lcd.drawPoint(cx + x, cy + y, FORCE)
    lcd.drawPoint(cx - x, cy + y, FORCE)
    lcd.drawPoint(cx + x, cy - y, FORCE)
    lcd.drawPoint(cx - x, cy - y, FORCE)
    lcd.drawPoint(cx + y, cy + x, FORCE)
    lcd.drawPoint(cx - y, cy + x, FORCE)
    lcd.drawPoint(cx + y, cy - x, FORCE)
    lcd.drawPoint(cx - y, cy - x, FORCE)
    y = y + 1
    err = err + 1 + 2 * y
    if 2 * (err - x) + 1 > 0 then
      x = x - 1
      err = err + 1 - 2 * x
    end
  end
end

-- Disque plein (memes iterations, lignes horizontales)
local function drawCircleSolid(cx, cy, r)
  local x, y, err = r, 0, 0
  while x >= y do
    line(cx - x, cy + y, cx + x, cy + y)
    line(cx - x, cy - y, cx + x, cy - y)
    line(cx - y, cy + x, cx + y, cy + x)
    line(cx - y, cy - x, cx + y, cy - x)
    y = y + 1
    err = err + 1 + 2 * y
    if 2 * (err - x) + 1 > 0 then
      x = x - 1
      err = err + 1 - 2 * x
    end
  end
end

-- Mini-police 3x5 (1 = pixel allume)
-- Utilisee pour les boutons A/B/X/Y, les bumpers LB/RB et SELECT/MENU
local GLYPH = {
  A = {0,1,0, 1,0,1, 1,1,1, 1,0,1, 1,0,1},
  B = {1,1,0, 1,0,1, 1,1,0, 1,0,1, 1,1,0},
  C = {0,1,1, 1,0,0, 1,0,0, 1,0,0, 0,1,1},
  E = {1,1,1, 1,0,0, 1,1,0, 1,0,0, 1,1,1},
  L = {1,0,0, 1,0,0, 1,0,0, 1,0,0, 1,1,1},
  M = {1,0,0,0,1, 1,1,0,1,1, 1,0,1,0,1, 1,0,0,0,1, 1,0,0,0,1},
  N = {1,0,0,1, 1,1,0,1, 1,1,1,1, 1,0,1,1, 1,0,0,1},
  R = {1,1,0, 1,0,1, 1,1,0, 1,0,1, 1,0,1},
  S = {0,1,1, 1,0,0, 0,1,0, 0,0,1, 1,1,0},
  T = {1,1,1, 0,1,0, 0,1,0, 0,1,0, 0,1,0},
  U = {1,0,1, 1,0,1, 1,0,1, 1,0,1, 1,1,1},
  X = {1,0,1, 1,0,1, 0,1,0, 1,0,1, 1,0,1},
  Y = {1,0,1, 1,0,1, 0,1,0, 0,1,0, 0,1,0},
}

-- Glyphe dessine a partir de son coin haut-gauche (largeur variable)
-- flag = FORCE (noir) ou ERASE (blanc)
local function drawGlyphAt(x0, y0, label, flag)
  local g = GLYPH[label]
  if not g then return end
  local w = #g / 5
  for i = 0, #g - 1 do
    if g[i + 1] == 1 then
      lcd.drawPoint(x0 + (i % w), y0 + math.floor(i / w), flag)
    end
  end
end

-- Glyphe centre sur (cx, cy) : utilise par les boutons A, B, X, Y
local function drawGlyph(cx, cy, label, flag)
  drawGlyphAt(cx - 1, cy - 2, label, flag)
end

-- Largeur totale d'un texte (lettres + 1 px d'espace entre chaque)
local function labelWidth(s)
  local total = 0
  for i = 1, #s do
    local g = GLYPH[string.sub(s, i, i)]
    total = total + (g and (#g / 5) or 3)
    if i < #s then total = total + 1 end
  end
  return total
end

-- Texte avec la mini-police
local function drawLabel(x, y, s, flag)
  local cx = x
  for i = 1, #s do
    local ch = string.sub(s, i, i)
    local g = GLYPH[ch]
    drawGlyphAt(cx, y, ch, flag)
    cx = cx + (g and (#g / 5) or 3) + 1
  end
end

-- Texte actif : rectangle noir + lettres blanches (aucune option INVERS)
local function drawLabelBtn(x, y, s, chName)
  if isPressed(chName) then
    lcd.drawFilledRectangle(x - 2, y - 2, labelWidth(s) + 4, 9, FORCE)
    drawLabel(x, y, s, ERASE)
  else
    drawLabel(x, y, s, FORCE)
  end
end

-- Corps de la manette : moitie gauche, miroir pour la droite
local BODY = {
  {32,13},{20,15},{12,20},{8,29},{6,40},{5,51},{7,58},
  {12,62},{18,62},{22,58},{27,52},{33,48},{42,47}
}

local function drawBody()
  for i = 1, #BODY - 1 do
    local a, b = BODY[i], BODY[i + 1]
    line(a[1], a[2], b[1], b[2])
    line(127 - a[1], a[2], 127 - b[1], b[2])
  end
  line(BODY[1][1], BODY[1][2], 127 - BODY[1][1], BODY[1][2])
  line(BODY[#BODY][1], BODY[#BODY][2], 127 - BODY[#BODY][1], BODY[#BODY][2])
end

local function getTriggerLevel(chName)
  local raw = getValue(chName) or 0
  return clamp((raw + 1024) / 2048, 0, 1)
end

-- Jauge verticale : se remplit de bas en haut
local function drawTriggerBarV(x, y, w, h, chName)
  local lvl = getTriggerLevel(chName)
  lcd.drawRectangle(x, y, w, h, FORCE)
  local fillH = math.floor(lvl * (h - 2) + 0.5)
  if fillH > 0 then
    lcd.drawFilledRectangle(x + 1, y + h - 1 - fillH, w - 2, fillH, FORCE)
  end
end

-- Bumper colle a la manette : coins superieurs arrondis (rayon 2),
-- bord inferieur y1 pose sur le dessus du corps, deux lettres a l'interieur
local function drawBumperRound(x0, y0, x1, y1, chName, letter1, letter2)
  if isPressed(chName) then
    line(x0 + 2, y0, x1 - 2, y0)
    line(x0 + 1, y0 + 1, x1 - 1, y0 + 1)
    for y = y0 + 2, y1 do
      line(x0, y, x1, y)
    end
    drawGlyphAt(x0 + 4, y0 + 2, letter1, ERASE)
    drawGlyphAt(x0 + 8, y0 + 2, letter2, ERASE)
  else
    line(x0 + 2, y0, x1 - 2, y0)
    lcd.drawPoint(x0 + 1, y0 + 1, FORCE)
    lcd.drawPoint(x1 - 1, y0 + 1, FORCE)
    line(x0, y0 + 2, x0, y1)
    line(x1, y0 + 2, x1, y1)
    line(x0, y1, x1, y1)
    drawGlyphAt(x0 + 4, y0 + 2, letter1, FORCE)
    drawGlyphAt(x0 + 8, y0 + 2, letter2, FORCE)
  end
end

local function drawStick(cx, cy, outerR, travel, chX, chY)
  local vx = clamp((getValue(chX) or 0) / 1024, -1, 1)
  local vy = clamp((getValue(chY) or 0) / 1024, -1, 1)

  drawCircleOutline(cx, cy, outerR)
  line(cx, cy - 1, cx, cy + 1)
  line(cx - 1, cy, cx + 1, cy)

  local kx = cx + math.floor(vx * travel + 0.5)
  local ky = cy + math.floor(vy * travel + 0.5)
  drawCircleSolid(kx, ky, 3)
end

-- Bouton rond : disque plein de meme rayon que le contour quand enfonce
local function drawBtn(cx, cy, r, label, chName)
  if isPressed(chName) then
    drawCircleSolid(cx, cy, r)
    drawGlyph(cx, cy, label, ERASE)
  else
    drawCircleOutline(cx, cy, r)
    drawGlyph(cx, cy, label, FORCE)
  end
end

-- ===== Page 1 : manette =====
local function drawPage1(event)
  local ls01 = getValue("ls01") or 0
  local ls02 = getValue("ls02") or 0
  local ls03 = getValue("ls03") or 0

  -- Jauges verticales LT / RT
  drawTriggerBarV(24, 0, 6, 15, "ch3")
  drawTriggerBarV(98, 0, 6, 15, "ch6")
  lcd.drawText(14, 7, "LT", SMLSIZE)
  lcd.drawText(106, 7, "RT", SMLSIZE)

  -- Bumpers LB (ch13) et RB (ch14)
  drawBumperRound(32, 5, 46, 13, "ch13", "L", "B")
  drawBumperRound(81, 5, 95, 13, "ch14", "R", "B")

  -- Corps
  drawBody()

  -- Stick gauche et droit
  drawStick(50, 36, 9, 5, "ch1", "ch2")
  drawStick(78, 36, 9, 5, "ch4", "ch5")

  -- Boutons Y X B A
  drawBtn(100, 20, 4, "Y", "ch12")
  drawBtn(92, 28, 4, "X", "ch11")
  drawBtn(108, 28, 4, "B", "ch10")
  drawBtn(100, 36, 4, "A", "ch9")

  -- SELECT (ch19) et MENU (ch20) : etat reel des canaux
  drawLabelBtn(39, 17, "SELECT", "ch19")
  drawLabelBtn(68, 17, "MENU", "ch20")

  -- Tension batterie de la radio : pile verticale + valeur (haut, milieu)
  -- 8.4 V = pleine, 7.2 V = vide
  local txV = getValue("tx-voltage") or 0
  local battLvl = clamp((txV - 7.2) / (8.4 - 7.2), 0, 1)
  local battFill = math.floor(battLvl * 7 + 0.5)
  lcd.drawFilledRectangle(51, 1, 3, 1, FORCE)      -- tetine
  lcd.drawRectangle(50, 2, 5, 9, FORCE)            -- corps
  if battFill > 0 then
    lcd.drawFilledRectangle(51, 3 + (7 - battFill), 3, battFill, FORCE)
  end
  lcd.drawText(58, 3, string.format("%.1fV", txV), SMLSIZE)

  -- Etat logique
  if ls02 > 0 then
    lcd.drawText(20, 52, "MODE:gaz separe 50%", SMLSIZE + FORCE)
  elseif ls01 > 0 then
    lcd.drawText(27, 52, "MODE:gaz combine", SMLSIZE + FORCE)
  elseif ls03 > 0 then
    lcd.drawText(18, 52, "MODE:gaz separe 100%", SMLSIZE + FORCE)
  end


if event == EVT_VIRTUAL_ENTER then -- si appui enter calibration gaz

model.setGlobalVariable(2, 0, 1024*100/(2*math.abs(getValue('input16'))) ) -- gv3 pour calibration gaz


end

    lcd.drawText(1, 23, "ENTER", SMLSIZE + INVERS)
	lcd.drawText(0, 31, "Calib.", SMLSIZE)
	lcd.drawText(0, 39, math.floor(5000/getValue('gvar3')) .. "%", SMLSIZE)

lcd.drawPoint(12,21, ERASE)
lcd.drawPoint(8,30, ERASE)
lcd.drawPoint(6,38, ERASE)
-- page:
lcd.drawNumber(123, 56, 1, 0+INVERS)
lcd.drawNumber(123, 56, 1, 0+INVERS)

end

-- ===== Page 2 =====
local function drawPage2()
  lcd.drawLine(41,6,42,6, SOLID, FORCE)
  lcd.drawLine(43,5,44,5, SOLID, FORCE)
  lcd.drawLine(45,4,46,4, SOLID, FORCE)
  lcd.drawLine(51,1,77,1, SOLID, FORCE)
  lcd.drawLine(49,2,50,2, SOLID, FORCE)
  lcd.drawPoint(78,2)
  lcd.drawLine(47,3,48,3, SOLID, FORCE)
  lcd.drawLine(51,3,77,3, SOLID, FORCE)
  lcd.drawLine(71,7,81,7, SOLID, FORCE)
  lcd.drawLine(30,8,46,8, SOLID, FORCE)
  lcd.drawPoint(70,8)
  lcd.drawLine(48,9,50,9, SOLID, FORCE)
  lcd.drawLine(66,9,68,9, SOLID, FORCE)
  lcd.drawLine(33,10,34,10, SOLID, FORCE)
  lcd.drawLine(48,10,51,10, SOLID, FORCE)
  lcd.drawLine(55,10,61,10, SOLID, FORCE)
  lcd.drawLine(65,10,68,10, SOLID, FORCE)
  lcd.drawLine(48,11,52,11, SOLID, FORCE)
  lcd.drawPoint(54,11)
  lcd.drawPoint(62,11)
  lcd.drawLine(64,11,68,11, SOLID, FORCE)
  lcd.drawLine(39,12,41,12, SOLID, FORCE)
  lcd.drawLine(49,12,53,12, SOLID, FORCE)
  lcd.drawLine(63,12,67,12, SOLID, FORCE)
  lcd.drawLine(73,12,75,12, SOLID, FORCE)
  lcd.drawLine(38,13,42,13, SOLID, FORCE)
  lcd.drawLine(50,13,51,13, SOLID, FORCE)
  lcd.drawLine(65,13,66,13, SOLID, FORCE)
  lcd.drawLine(72,13,76,13, SOLID, FORCE)
  lcd.drawLine(28,14,36,14, SOLID, FORCE)
  lcd.drawLine(38,14,39,14, SOLID, FORCE)
  lcd.drawLine(41,14,42,14, SOLID, FORCE)
  lcd.drawPoint(51,14)
  lcd.drawPoint(65,14)
  lcd.drawLine(72,14,73,14, SOLID, FORCE)
  lcd.drawLine(75,14,76,14, SOLID, FORCE)
  lcd.drawLine(78,14,85,14, SOLID, FORCE)
  lcd.drawLine(38,15,42,15, SOLID, FORCE)
  lcd.drawPoint(50,15)
  lcd.drawPoint(66,15)
  lcd.drawLine(72,15,76,15, SOLID, FORCE)
  lcd.drawLine(39,16,41,16, SOLID, FORCE)
  lcd.drawLine(73,16,75,16, SOLID, FORCE)
  lcd.drawPoint(58,19)
  lcd.drawPoint(33,20)
  lcd.drawPoint(78,20)
  lcd.drawLine(34,21,41,21, SOLID, FORCE)
  lcd.drawLine(70,21,77,21, SOLID, FORCE)
  lcd.drawPoint(42,22)
  lcd.drawPoint(50,23)
  lcd.drawPoint(66,23)
  lcd.drawPoint(65,24)


  lcd.drawPoint(51,24)
  lcd.drawLine(56,24,60,24, SOLID, FORCE)

  lcd.drawLine(50,25,51,25, SOLID, FORCE)
  lcd.drawLine(56,25,60,25, SOLID, FORCE)
  lcd.drawLine(49,26,53,26, SOLID, FORCE)
  lcd.drawLine(57,26,59,26, SOLID, FORCE)
  lcd.drawLine(63,26,67,26, SOLID, FORCE)
  lcd.drawLine(27,27,46,27, SOLID, FORCE)
  lcd.drawLine(48,27,52,27, SOLID, FORCE)
  lcd.drawPoint(54,27)
  lcd.drawPoint(62,27)
  lcd.drawLine(64,27,68,27, SOLID, FORCE)
  lcd.drawLine(48,28,51,28, SOLID, FORCE)
  lcd.drawLine(55,28,61,28, SOLID, FORCE)
  lcd.drawLine(65,28,68,28, SOLID, FORCE)
  lcd.drawPoint(43,29)
  lcd.drawLine(48,29,50,29, SOLID, FORCE)
  lcd.drawLine(66,29,68,29, SOLID, FORCE)
  lcd.drawLine(70,30,80,30, SOLID, FORCE)
  lcd.drawPoint(35,45)
  lcd.drawLine(45,34,47,34, SOLID, FORCE)
  lcd.drawLine(31,35,42,35, SOLID, FORCE)
  lcd.drawLine(44,35,48,35, SOLID, FORCE)

  lcd.drawLine(45,36,47,36, SOLID, FORCE)

  lcd.drawPoint(39,37)
  lcd.drawLine(28,43,40,43, SOLID, FORCE)


 
 
  lcd.drawLine(46,53,53,53, SOLID, FORCE)
 
  lcd.drawLine(54,53,61,53, SOLID, FORCE)
 
  lcd.drawPoint(62,54)
  lcd.drawLine(26,56,28,56, SOLID, FORCE)
  lcd.drawPoint(48,56)
  lcd.drawPoint(57,56)
  lcd.drawLine(61,58,70,58, SOLID, FORCE)
  lcd.drawPoint(33,62)
  lcd.drawPoint(62,62)
  lcd.drawLine(34,63,61,63, SOLID, FORCE)
  lcd.drawLine(30,55,30,58, SOLID, FORCE)
  lcd.drawLine(31,54,31,59, SOLID, FORCE)
  lcd.drawLine(32,11,32,12, SOLID, FORCE)
  lcd.drawLine(32,16,32,19, SOLID, FORCE)
  lcd.drawLine(32,50,32,61, SOLID, FORCE)
  lcd.drawLine(33,48,33,49, SOLID, FORCE)
  lcd.drawLine(34,46,34,47, SOLID, FORCE)
  lcd.drawLine(37,40,37,41, SOLID, FORCE)
  lcd.drawLine(38,38,38,39, SOLID, FORCE)
  lcd.drawLine(41,32,41,33, SOLID, FORCE)
  lcd.drawLine(42,30,42,31, SOLID, FORCE)
  lcd.drawLine(42,42,42,44, SOLID, FORCE)
  lcd.drawLine(43,23,43,25, SOLID, FORCE)
  lcd.drawLine(43,41,43,45, SOLID, FORCE)
  lcd.drawLine(44,42,44,44, SOLID, FORCE)
  lcd.drawLine(45,51,45,53, SOLID, FORCE)
  lcd.drawLine(46,49,46,50, SOLID, FORCE)
  lcd.drawLine(46,57,46,59, SOLID, FORCE)
  lcd.drawLine(47,47,47,48, SOLID, FORCE)
  lcd.drawLine(47,56,47,60, SOLID, FORCE)
  lcd.drawLine(48,45,48,46, SOLID, FORCE)
  lcd.drawLine(48,59,48,60, SOLID, FORCE)
  lcd.drawLine(49,16,49,22, SOLID, FORCE)
  lcd.drawLine(49,43,49,44, SOLID, FORCE)
  lcd.drawLine(49,56,49,60, SOLID, FORCE)
  lcd.drawLine(50,41,50,42, SOLID, FORCE)
  lcd.drawLine(50,57,50,59, SOLID, FORCE)
  lcd.drawLine(51,39,51,40, SOLID, FORCE)
  lcd.drawLine(52,37,52,38, SOLID, FORCE)
  lcd.drawLine(53,35,53,36, SOLID, FORCE)
  lcd.drawLine(54,31,54,34, SOLID, FORCE)
  lcd.drawLine(55,57,55,59, SOLID, FORCE)
  lcd.drawLine(56,56,56,60, SOLID, FORCE)
  lcd.drawLine(57,31,57,33, SOLID, FORCE)
  lcd.drawLine(57,59,57,60, SOLID, FORCE)
  lcd.drawLine(58,29,58,33, SOLID, FORCE)
  lcd.drawLine(58,56,58,60, SOLID, FORCE)
  lcd.drawLine(59,31,59,33, SOLID, FORCE)
  lcd.drawLine(59,57,59,59, SOLID, FORCE)
  lcd.drawLine(63,55,63,56, SOLID, FORCE)
  lcd.drawLine(63,60,63,61, SOLID, FORCE)
  lcd.drawLine(67,16,67,22, SOLID, FORCE)
  lcd.drawLine(78,3,78,5, SOLID, FORCE)
  lcd.drawLine(78,9,78,12, SOLID, FORCE)
  lcd.drawLine(78,16,78,19, SOLID, FORCE)

  lcd.drawText(25, 2, "RB" , SMLSIZE+INVERS) -- texte fond noir       RB

  lcd.drawText(19, 13, "LT" , SMLSIZE+INVERS) -- texte fond noir           LT

  lcd.drawText(18, 23, "LB" , SMLSIZE+INVERS) -- texte fond noir       LB

  lcd.drawText(10, 32, "A et B" , SMLSIZE+INVERS) -- texte fond noir       A et B

  lcd.drawText(25, 41, "X" , SMLSIZE+INVERS) -- texte fond noir      X

  lcd.drawText(22, 56, "Y" , SMLSIZE+INVERS) -- texte fond noir           Y

  lcd.drawText(82, 1, "RStick U/D" , SMLSIZE+INVERS) -- texte fond noir  RStick U/D

  lcd.drawText(86, 10, "RT" , SMLSIZE+INVERS) -- texte fond noir      RT

  lcd.drawText(74, 28, "RStick L/R" , SMLSIZE+INVERS) -- texte fond noir        R Stick L/R

  lcd.drawText(72, 57, "Choix MODE" , SMLSIZE+INVERS) -- texte fond noir
  
  
    lcd.drawText(70, 38, "PAGE<" , SMLSIZE) -- texte     
      lcd.drawText(96, 38, "select" , SMLSIZE+INVERS) -- texte fond noir 
  
      lcd.drawText(70, 47, "PAGE>" , SMLSIZE) -- texte     
      lcd.drawText(96, 47, "menu" , SMLSIZE+INVERS) -- texte fond noir 
  
-- page:
lcd.drawNumber(123, 56, 2, 0+INVERS)



end



-- ===== Page 3 : accessible uniquement par un appui long sur MDL (EVT_VIRTUAL_MENU_LONG) =====
-- La molette n'y change pas de page : les evenements EVT_VIRTUAL_NEXT / EVT_VIRTUAL_PREV
-- arrivent dans 'event' et sont a toi.
local function drawPage3(event)
  -- ton contenu ici

  if event == EVT_VIRTUAL_NEXT then
    if selected == 0 then
      selected = 1
    else
      selected = (selected % #items) + 1
    end
    playTone(1200, 50, 5)
  elseif event == EVT_VIRTUAL_PREV then
    if selected <= 1 then
      selected = #items
    else
      selected = selected - 1
    end
    playTone(1200, 50, 5)
  elseif event == EVT_VIRTUAL_ENTER then
    if selected > 0 then
playTone(1200, 120,5) -- play tone
      runAction(selected)
    end
  end


for i = 1, #items do
    local y = 15 + (i - 1) * 12
    local flags = (selected == i) and INVERS or 0
    lcd.drawText(4, y, items[i], flags)
  end





    -- Affichage
    lcd.drawText(1, 1, "MODEL SELECT                                   " , 0+INVERS)


-- page:
lcd.drawNumber(123, 56, 3, 0+INVERS)

  
  
  
end

-- ===== Ecran de demarrage (2 secondes) =====
local SPLASH_TIME = 200        -- centiemes de seconde (2 s)
local splashStart = nil        -- date du premier passage dans run()
local splashName = ""          -- nom du modele, lu au demarrage

-- Icone PC portable (environ 33 x 14 px, meme zone que l'ancienne icone voiture)
local function drawPcIcon()
-- ecran du pc fixe (x: 2..21, y: 50..59)
  lcd.drawRectangle(2, 50, 19, 10, FORCE)
  -- invite de commande ">_" dans l'ecran
  lcd.drawPoint(5, 53)
  lcd.drawPoint(6, 54)
  lcd.drawPoint(7, 55)
  lcd.drawPoint(6, 56)
  lcd.drawPoint(5, 57)
  lcd.drawLine(9, 57, 11, 57, SOLID, FORCE)
  -- pied et socle de l'ecran (y: 60..62)
  lcd.drawLine(11, 60, 11, 61, SOLID, FORCE)
  lcd.drawLine(8, 62, 14, 62, SOLID, FORCE)
  lcd.drawLine(7, 63, 15, 63, SOLID, FORCE)

  -- unite centrale / tour (x: 25..32, y: 50..63)
  lcd.drawRectangle(24, 50, 8, 14, FORCE)
  -- bouton power et fentes/aeration
  lcd.drawPoint(29, 53)
  lcd.drawLine(26, 57, 29, 57, SOLID, FORCE)
  lcd.drawLine(26, 59, 29, 59, SOLID, FORCE)
  lcd.drawLine(25, 62, 30, 62, SOLID, FORCE)
end

local function drawSplash()
  -- fond noir
  lcd.drawFilledRectangle(0, 23, 128, 17, SOLID)
  lcd.drawPoint(0, 23)
  lcd.drawPoint(0, 39)
  lcd.drawPoint(127, 23)
  lcd.drawPoint(127, 39)

  -- fond
  lcd.drawPoint(27, 25)
  lcd.drawPoint(44, 25)
  lcd.drawPoint(49, 25)
  lcd.drawPoint(60, 25)
  lcd.drawPoint(71, 25)
  lcd.drawLine(71, 26, 72, 26, SOLID, ERASE)
  lcd.drawLine(29, 29, 32, 29, SOLID, ERASE)
  lcd.drawLine(62, 29, 65, 29, SOLID, ERASE)
  lcd.drawPoint(75, 29)
  lcd.drawLine(71, 32, 72, 32, SOLID, ERASE)
  lcd.drawPoint(27, 33)
  lcd.drawPoint(44, 33)
  lcd.drawPoint(49, 33)
  lcd.drawPoint(60, 33)
  lcd.drawPoint(71, 33)
  lcd.drawLine(39, 28, 39, 32, SOLID, ERASE)
  lcd.drawLine(54, 29, 54, 32, SOLID, ERASE)
  lcd.drawLine(55, 29, 55, 33, SOLID, ERASE)
  lcd.drawLine(56, 29, 56, 32, SOLID, ERASE)
  lcd.drawLine(70, 24, 70, 26, SOLID, ERASE)
  lcd.drawLine(70, 32, 70, 34, SOLID, ERASE)
  lcd.drawLine(74, 28, 74, 30, SOLID, ERASE)
  lcd.drawLine(84, 26, 84, 34, SOLID, ERASE)
  lcd.drawLine(90, 24, 90, 25, SOLID, ERASE)
  lcd.drawLine(90, 33, 90, 34, SOLID, ERASE)
  lcd.drawLine(91, 24, 91, 26, SOLID, ERASE)
  lcd.drawLine(91, 32, 91, 34, SOLID, ERASE)
  lcd.drawLine(92, 24, 92, 28, SOLID, ERASE)
  lcd.drawLine(92, 30, 92, 34, SOLID, ERASE)
  lcd.drawLine(93, 26, 93, 32, SOLID, ERASE)
  lcd.drawLine(94, 28, 94, 30, SOLID, ERASE)
  lcd.drawLine(95, 26, 95, 32, SOLID, ERASE)
  lcd.drawLine(96, 24, 96, 28, SOLID, ERASE)
  lcd.drawLine(96, 30, 96, 34, SOLID, ERASE)
  lcd.drawLine(97, 24, 97, 26, SOLID, ERASE)
  lcd.drawLine(97, 32, 97, 34, SOLID, ERASE)
  lcd.drawLine(98, 24, 98, 25, SOLID, ERASE)
  lcd.drawLine(98, 33, 98, 34, SOLID, ERASE)

  -- dessin manuel
  lcd.drawFilledRectangle(70, 27, 4, 5, ERASE)
  lcd.drawRectangle(79, 24, 9, 2, ERASE)
  lcd.drawRectangle(28, 24, 7, 2, ERASE)
  lcd.drawRectangle(28, 33, 7, 2, ERASE)
  lcd.drawRectangle(37, 24, 7, 2, ERASE)
  lcd.drawRectangle(50, 24, 7, 2, ERASE)
  lcd.drawRectangle(37, 33, 7, 2, ERASE)
  lcd.drawRectangle(61, 24, 7, 2, ERASE)
  lcd.drawRectangle(61, 33, 7, 2, ERASE)
  lcd.drawRectangle(50, 33, 5, 2, ERASE)
  lcd.drawRectangle(37, 28, 2, 5, ERASE)
  lcd.drawRectangle(82, 26, 2, 9, ERASE)
  lcd.drawFilledRectangle(26, 26, 3, 7, ERASE)
  lcd.drawFilledRectangle(43, 26, 3, 7, ERASE)
  lcd.drawFilledRectangle(48, 26, 3, 7, ERASE)
  lcd.drawFilledRectangle(59, 26, 3, 7, ERASE)

  lcd.drawRectangle(26, 37, 42, 2, ERASE)

  -- nom du modele
  lcd.drawText(42, 51, splashName, MIDSIZE)

  -- icone PC (remplace l'icone voiture)
  drawPcIcon()
end

local function run(event)
  lcd.clear()

  -- Premier passage : on memorise l'heure de demarrage et le nom du modele
  if splashStart == nil then
    splashStart = getTime()
    splashName = model.getInfo().name
  end


  -- Appui long MDL : ouvre la page 3, ou la ferme et revient a la page precedente
  if event == EVT_VIRTUAL_MENU_LONG then
 playTone(1200, 120,5) -- play tone
    if page == 3 then
      page = returnPage
    else
      returnPage = page
      page = 3
    end
  end



  -- Molette : changement de page 1 <-> 2 (desactive en page 3)
  if page ~= 3 then
    if event == EVT_VIRTUAL_NEXT then
playTone(1200, 50,5) -- play tone
      page = page + 1
      if page > NB_PAGES then page = 1 end
    elseif event == EVT_VIRTUAL_PREV then
playTone(1200, 50,5) -- play tone
      page = page - 1
      if page < 1 then page = NB_PAGES end
    end
  end

  -- Evenements touches PAGE : actifs sur toutes les pages
  -- (l'evenement n'arrive qu'a l'appui, donc on maintient PRESS_HOLD)
  local now = getTime()
  if event == EVT_VIRTUAL_PREV_PAGE then lastPrevTime = now end
  if event == EVT_VIRTUAL_NEXT_PAGE then lastNextTime = now end

  -- GV1 -> ch19 (SELECT), GV2 -> ch20 (MENU) via le mixeur
  model.setGlobalVariable(1, 0, (now - lastNextTime) < PRESS_HOLD and 1024 or -1024)
  model.setGlobalVariable(0, 0, (now - lastPrevTime) < PRESS_HOLD and 1024 or -1024)

  if (getTime() - splashStart) < SPLASH_TIME then
    drawSplash()
  elseif page == 1 then
    drawPage1(event)
  elseif page == 2 then
    drawPage2()
  else
    drawPage3(event)
  end

  return 0
end

return { run = run }