local shared = ...


local function ico_aide() -- icone du bandeau
  lcd.drawFilledRectangle(121, 1, 3, 7, ERASE)
  lcd.drawFilledRectangle(120, 2, 5, 5, ERASE)
  lcd.drawFilledRectangle(119, 3, 7, 3, ERASE)
  lcd.drawFilledRectangle(121, 2, 3, 1, FORCE)
  lcd.drawFilledRectangle(123, 3, 1, 1, FORCE)
  lcd.drawFilledRectangle(122, 4, 1, 1, FORCE)
  lcd.drawFilledRectangle(122, 6, 1, 1, FORCE)
end

local rot = 2 -- numero item a modifier (commande par rotary)
  
  
  
function shared.run(event)
  lcd.clear()



---- touche bascule entre ecran -----------------
 if event == EVT_VIRTUAL_NEXT_PAGE then -- bouton menu 
 playTone(1200, 120,5) -- play tone
    shared.changeScreen(16)
  end
   if event == EVT_VIRTUAL_PREV_PAGE then -- bouton menu 
 playTone(1200, 120,5) -- play tone
    shared.changeScreen(18)
  end
  
 if event == EVT_VIRTUAL_MENU_LONG then -- bouton menu 
 playTone(1200, 120,5) -- play tone
    shared.changeScreen(1)
  end

  
	if event == EVT_VIRTUAL_NEXT then -- bouton rotary next 
    rot = rot+1 -- allez item suivant
		if (rot >19) then -- max item
		rot =19
		else
		 playTone(1200, 120,5) -- play tone
		end
	end
	if event == EVT_VIRTUAL_PREV then -- bouton rotary  prev
    playTone(1200, 120,5) -- play tone
	rot = rot-1
		if (rot <2) then
		shared.changeScreen(10)
		
		end
	end

  
  
  

	  
	  
	  if rot == 2 then -- PAGE 0	  
lcd.drawText(1, 1, "PAGE 1: accueil 1                   " , 0+INVERS) -- TITRE	  


lcd.drawText(1, 11, "TRM St.mod" , SMLSIZE+INVERS) -- texte fond noir
lcd.drawText(lcd.getLastPos(), 11, " Delta de reglage" , SMLSIZE) -- texte fond noir
lcd.drawText(1, 20, "Rapide SA si Switch SA pas" , SMLSIZE) -- texte fond noir
lcd.drawText(1, 29, "centre" , SMLSIZE) -- texte fond noir
lcd.drawText(lcd.getLastPos()+4, 29, "DR BR.Abs" , SMLSIZE+INVERS) -- texte fond noir
lcd.drawText(lcd.getLastPos(), 29, " Reglage ABS" , SMLSIZE) -- texte fond noir
lcd.drawText(1, 38, "si gachette en freinage" , SMLSIZE) -- texte fond noir
lcd.drawText(1, 47, "MOD BR.Drg" , SMLSIZE+INVERS) -- texte fond noir
lcd.drawText(lcd.getLastPos(), 47, " Reglage Drg Brake" , SMLSIZE) -- texte fond noir
lcd.drawText(1, 56, "si gachette en freinage" , SMLSIZE) -- texte fond noir
end  
	  
	  
if rot == 3 then -- PAGE   
lcd.drawText(1, 1, "PAGE 1: accueil 2                   " , 0+INVERS) -- TITRE	  
 
lcd.drawText(1, 11, "MOD ST.BR" , SMLSIZE+INVERS) -- texte fond noir
lcd.drawText(lcd.getLastPos(), 11, " Reglage ratio BR:" , SMLSIZE) 
lcd.drawText(1, 20, "Force du Frein Arr" , SMLSIZE) 
lcd.drawText(1, 29, "& si volant en rotation:" , SMLSIZE) 
lcd.drawText(1, 38, "reglage Expo St" , SMLSIZE) 
end  
  
  
  if rot == 4 then -- PAGE   
lcd.drawText(1, 1, "PAGE 1: accueil 3                   " , 0+INVERS) -- TITRE	  
 
lcd.drawText(1, 11, "ENTER" , SMLSIZE+INVERS) -- texte fond noir
lcd.drawText(lcd.getLastPos(), 11, " Modif timer 2 ou capa" , SMLSIZE) 
 lcd.drawText(1, 20, "(Alerte a 80% de capa) ou Fan" , SMLSIZE) 
lcd.drawText(1, 29, "ROTARY" , SMLSIZE+INVERS) -- texte fond noir
 lcd.drawText(lcd.getLastPos(), 29, " Choix valeurs telem" , SMLSIZE) 


end  
  
  
    if rot == 5 then -- PAGE   
lcd.drawText(1, 1, "PAGE 1: accueil 4                   " , 0+INVERS) -- TITRE	  
 
lcd.drawText(1, 11, "SD" , SMLSIZE+INVERS) -- texte fond noir
 lcd.drawText(lcd.getLastPos(), 11, " lap (icon L): tour par tour" , SMLSIZE) 
   lcd.drawText(1, 20, "depuis 1er appui SD (lap 0)" , SMLSIZE) 
      lcd.drawText(1, 29, "puis autoLap GPS ou manuel" , SMLSIZE) 
	        lcd.drawText(1, 38, "par appui SD" , SMLSIZE) 
			

end  
  
  
if rot == 6 then -- PAGE   
lcd.drawText(1, 1, "PAGE 1: accueil 5                   " , 0+INVERS) -- TITRE	  
 
 lcd.drawText(1, 11, "SD Long" , SMLSIZE+INVERS) -- texte fond noir 
 lcd.drawText(lcd.getLastPos(), 11, " (icon T) Timer START:" , SMLSIZE) 
  lcd.drawText(0, 20, "Timer start au gaz et le 1er" , SMLSIZE) 
  lcd.drawText(0, 29, "passage ne compte pas puis" , SMLSIZE) 
	  lcd.drawText(0, 38, "autoLap ou lap SD" , SMLSIZE) 

lcd.drawText(0, 46, "& annonce minute, log telem" , SMLSIZE)
  lcd.drawText(0, 55, "Timer RESET: vide les lap" , SMLSIZE) 
  
end  
  
if rot == 7 then -- PAGE   
	 lcd.drawText(1, 1, "PAGE 2: log session                   " , 0+INVERS) -- TITRE 
  
  lcd.drawText(1, 11, "ENTER" , SMLSIZE+INVERS) -- texte fond noir
lcd.drawText(lcd.getLastPos(), 11, " Retour session 1" , SMLSIZE) 
lcd.drawText(1, 20, "ROTARY" , SMLSIZE+INVERS) -- texte fond noir
 lcd.drawText(lcd.getLastPos(), 20, " Choix session" , SMLSIZE) 
  
  lcd.drawText(1, 29, "ENTER Lg" , SMLSIZE+INVERS) -- texte fond noir  
lcd.drawText(lcd.getLastPos()+3, 29, "Reset session:  lap" , SMLSIZE) 
  lcd.drawText(0, 38, "et telem et lance nouvelle" , SMLSIZE)
    lcd.drawText(0, 46, "session  (save session que si" , SMLSIZE)
      lcd.drawText(0, 55, "tps roulage timr 1 non nul)" , SMLSIZE)
end  

if rot == 8 then -- PAGE   
	lcd.drawText(1, 1, "PAGE 3: memoire setup                   " , 0+INVERS) -- TITRE  
  
  
    lcd.drawText(1, 11, "ENTER" , SMLSIZE+INVERS) -- texte fond noir
lcd.drawText(lcd.getLastPos(), 11, " Modif" , SMLSIZE) 
lcd.drawText(1, 20, "ROTARY" , SMLSIZE+INVERS) -- texte fond noir
 lcd.drawText(lcd.getLastPos(), 20, " Choix memoire" , SMLSIZE) 
  
  lcd.drawText(1, 29, "TRIM / POT ou VOLANT" , SMLSIZE+INVERS) -- texte fond noir
 lcd.drawText(lcd.getLastPos(), 29, " Affiche" , SMLSIZE) 
  lcd.drawText(1, 38, "temporairement les valeurs" , SMLSIZE) 
   lcd.drawText(1, 47, "actuelles" , SMLSIZE) 
end  

if rot == 9 then -- PAGE   
	lcd.drawText(1, 1, "PAGE 4: Lap timer 1                       " , 0+INVERS) -- TITRE  
  
  
    lcd.drawText(1, 11, "Trigger lap auto" , SMLSIZE+INVERS) -- texte fond noir
lcd.drawText(lcd.getLastPos(), 11, "  Declenche" , SMLSIZE) 
lcd.drawText(1, 20, "auto lap: suite de gaz, RPM," , SMLSIZE) 
lcd.drawText(0, 29, "GPS. Lap 0 reste manuel au" , SMLSIZE) 
lcd.drawText(1, 38, "switch. Rond indique trigger" , SMLSIZE) 

    lcd.drawText(1, 47, "Bip alerte Best Lap" , SMLSIZE+INVERS) -- texte fond noir  

lcd.drawText(lcd.getLastPos(), 47, "  Bip au" , SMLSIZE) 
lcd.drawText(1, 56, "moment du best lap" , SMLSIZE) 
end  


if rot == 10 then -- PAGE   
	lcd.drawText(1, 1, "PAGE 4: Lap timer 2                       " , 0+INVERS) -- TITRE  
  
  

end  


if rot == 11 then -- PAGE   
	lcd.drawText(1, 1, "PAGE 4: Lap timer 3                        " , 0+INVERS) -- TITRE  
  
  
    lcd.drawText(1, 11, "Annonce Tps Secteur" , SMLSIZE+INVERS) -- texte fond noir
lcd.drawText(lcd.getLastPos(), 11, "  Annonce" , SMLSIZE) 
lcd.drawText(0, 20, "temps avance ou retard par" , SMLSIZE) 
lcd.drawText(0, 29, "rapport au meilleur temps" , SMLSIZE) 
lcd.drawText(0, 38, "point GPS premier secteur." , SMLSIZE) 
    lcd.drawText(1, 47, "Def pos" , SMLSIZE+INVERS) -- texte fond noir
	lcd.drawText(lcd.getLastPos(), 47, "  Definir point GPS" , SMLSIZE) 
	lcd.drawText(0, 56, "avec ENTER ou Switch SD" , SMLSIZE) 
end  



if rot == 12 then -- PAGE 	  
	lcd.drawText(1, 1, "PAGE 5: config. 1                         " , 0+INVERS) -- TITRE  
  
  
    lcd.drawText(1, 11, "Thr Speed point" , SMLSIZE+INVERS) -- texte fond noir
lcd.drawText(lcd.getLastPos(), 11, " Point avant" , SMLSIZE) 
lcd.drawText(1, 20, "lequel vitesse gaz  reduite" , SMLSIZE) 

    lcd.drawText(1, 29, "Feeling St" , SMLSIZE+INVERS) -- texte fond noir
lcd.drawText(lcd.getLastPos(), 29, " Vitesse reaction" , SMLSIZE) 

    lcd.drawText(1, 38, "DRAG Brake" , SMLSIZE+INVERS) -- texte fond noir  
	lcd.drawText(lcd.getLastPos()+5, 38, "Rise / Fall" , SMLSIZE+INVERS) -- texte fond noir
lcd.drawText(lcd.getLastPos()+2, 38, "Temps" , SMLSIZE) 
lcd.drawText(1, 47, "pour appliquer / relacher" , SMLSIZE) 
lcd.drawText(1, 56, "Drag brake    0 = immediat" , SMLSIZE) 
end  

if rot == 13 then -- PAGE 	  
	lcd.drawText(1, 1, "PAGE 5: config. 2                         " , 0+INVERS) -- TITRE  
  
  
    lcd.drawText(1, 11, "LIMITEUR DR Bouton" , SMLSIZE+INVERS) -- texte fond noir
lcd.drawText(lcd.getLastPos(), 11, " Limiteur" , SMLSIZE) 
lcd.drawText(1, 20, "Dual Rate Th par bouton ou" , SMLSIZE) 
lcd.drawText(1, 29, "sur toute la course Th" , SMLSIZE) 
    lcd.drawText(1, 38, "Courbe St" , SMLSIZE+INVERS) -- texte fond noir
	  lcd.drawText(lcd.getLastPos()+5, 38, "Linearity" , SMLSIZE+INVERS) -- texte fond noir
lcd.drawText(lcd.getLastPos(), 38, " Fin de" , SMLSIZE) 
lcd.drawText(1, 47, "courbe St" , SMLSIZE) 
lcd.drawText(lcd.getLastPos()+4, 47, "Prec. Neutre" , SMLSIZE+INVERS) -- texte fond noir
lcd.drawText(lcd.getLastPos(), 47, " Debut" , SMLSIZE) 
lcd.drawText(1, 56, "de courbe St", SMLSIZE) 
end  


if rot == 14 then -- PAGE 	  
	lcd.drawText(1, 1, "PAGE 5: config. 3                         " , 0+INVERS) -- TITRE  
  
  
    lcd.drawText(1, 11, "Reglage Rapide" , SMLSIZE+INVERS) -- texte fond noir
lcd.drawText(lcd.getLastPos(), 11, " Choix de la" , SMLSIZE) 
lcd.drawText(1, 20, "fonction sur laquelle agit" , SMLSIZE) 
lcd.drawText(1, 29, "reglage rapide switch 3 pos" , SMLSIZE) 

    lcd.drawText(1, 38, "Calibration St" , SMLSIZE+INVERS) -- texte fond noir
lcd.drawText(lcd.getLastPos(), 38, " Correction" , SMLSIZE) 
lcd.drawText(1, 47, "non linearite palonier servo" , SMLSIZE) 

end  


if rot == 15 then -- PAGE 	  
	lcd.drawText(1, 1, "PAGE 5: config. 4                         " , 0+INVERS) -- TITRE  
  
      lcd.drawText(1, 11, "Courbe Th" , SMLSIZE+INVERS) -- texte fond noir
lcd.drawText(lcd.getLastPos(), 11, " Courbe & gachette" , SMLSIZE) 
lcd.drawText(1, 20, "GAZ calibration max" , SMLSIZE) 

      lcd.drawText(1, 29, "Config ESP32" , SMLSIZE+INVERS) -- texte fond noir
lcd.drawText(lcd.getLastPos(), 29, " coeff ESP32" , SMLSIZE) 
    lcd.drawText(1, 38, "(Recepteur doit etre allume)" , SMLSIZE) -- texte fond noir

      lcd.drawText(1, 47, "20% Lipo" , SMLSIZE+INVERS) -- texte fond noir
lcd.drawText(lcd.getLastPos(), 47, " Tension alerte 20%" , SMLSIZE) 
lcd.drawText(1, 56, "de charge lipo (Std: 3710)" , SMLSIZE) 


end  


if rot == 16 then -- PAGE   
	lcd.drawText(1, 1, "PAGE 6: LOG Viewer                        " , 0+INVERS) -- TITRE  
  
  
    lcd.drawText(1, 11, "Toujours avoir mini 1 fichier" , SMLSIZE) -- texte fond noir
	 lcd.drawText(1, 20, "Log CSV par model pour " , SMLSIZE) -- texte fond noir
	  lcd.drawText(1, 29, "eviter BUG" , SMLSIZE) -- texte fond noir
	lcd.drawText(1, 46, "Nom de model avec maxi 3" , SMLSIZE) -- texte fond noir
	lcd.drawText(1, 55, "caracteres" , SMLSIZE) -- texte fond noir

end  

if rot == 17 then -- PAGE 	  
	lcd.drawText(1, 1, "PAGE 7: GPS sessions                  " , 0+INVERS) -- TITRE  
    
	lcd.drawText(1, 11, "Fichier -GPS.txt" , SMLSIZE+INVERS) -- texte fond noir

lcd.drawText(76, 11, "permet de" , SMLSIZE) 
lcd.drawText(1, 20, "lier loc GPS a nom du circuit" , SMLSIZE)
lcd.drawText(1, 29, "(max 6 caracteres) pour" , SMLSIZE)    
lcd.drawText(1, 38, "afficher dans les sessions" , SMLSIZE)   

end  


if rot == 18 then -- PAGE   
	lcd.drawText(1, 1, "PAGE 9: REGLAGE ESC                       " , 0+INVERS) -- TITRE  
  
  
    lcd.drawText(1, 11, "Tourner volant pour les" , SMLSIZE) -- texte fond noir
	 lcd.drawText(1, 20, "explications Item " , SMLSIZE) -- texte fond noir

	

end  

if rot == 19 then -- PAGE 	  
	lcd.drawText(1, 1, "NOTE: parametre MDL                   " , 0+INVERS) -- TITRE  
  
  


    lcd.drawText(1, 11, "Numero" , SMLSIZE+INVERS) -- texte fond noir
lcd.drawText(33, 11, "en" , SMLSIZE) 
lcd.drawText(33+11, 11, "debut nom de model" , SMLSIZE) 
lcd.drawText(3, 20, "= numero fichier log et mem" , SMLSIZE)
lcd.drawText(1, 29, "et timer et gps" , SMLSIZE)
    lcd.drawText(1, 38, "Drive mode" , SMLSIZE+INVERS) -- texte fond noir
lcd.drawText(lcd.getLastPos(), 38, " a renommer pour" , SMLSIZE) 
lcd.drawText(1, 47, "chaque model" , SMLSIZE) 
end  


  
  ico_aide() -- icone du bandeau
  
  -- page:
lcd.drawNumber(118, 56,"10", 0+INVERS) -- texte numero page

end