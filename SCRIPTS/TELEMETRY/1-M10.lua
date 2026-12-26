local shared = ...

local function ico_voiture() -- icone du bandeau
  lcd.drawFilledRectangle(119, 3, 5, 1, ERASE)
  lcd.drawFilledRectangle(118, 4, 7, 3, ERASE)
  lcd.drawFilledRectangle(120, 1, 3, 7, FORCE)
  lcd.drawFilledRectangle(119, 2, 4, 2, ERASE)
  lcd.drawFilledRectangle(120, 3, 2, 5, FORCE)
  lcd.drawFilledRectangle(117, 4, 9, 2, ERASE)
end

local items = {
  "0-XB8",
  "1-GLR",
  "2-PC"
}


local selected = 0 -- 0 = aucune ligne sélectionnée au démarrage

local function runAction(index)
  if index == 1 then
    -- Action pour la ligne 1
	if  switchModel then
  switchModel("0-XB8")   -- nom exact du modèle
  return 
end
	
  elseif index == 2 then
    -- Action pour la ligne 2
	
	
  elseif index == 3 then
    -- Action pour la ligne 3
	if  switchModel then
  switchModel("2-PC")   -- nom exact du modèle
  return 
end
	
  end
end





function shared.run(event)
    lcd.clear()



---- touche bascule entre ecran -----------------
 if event == EVT_VIRTUAL_NEXT_PAGE  then 
    playTone(1200, 120,5)
    shared.changeScreen(6)
 end

 if event == EVT_VIRTUAL_PREV_PAGE   then 
    playTone(1200, 120,5)
    shared.changeScreen(13)
 end

 if event == EVT_VIRTUAL_MENU_LONG   then 
    playTone(1200, 120,5)
    shared.changeScreen(1)
 end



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


ico_voiture() -- icone du bandeau
  

-- page:
lcd.drawNumber(118, 56, 11, 0+INVERS)
end