local shared = ...    -- varaiabe partage entre ecran

-------------- VARIABLES ------------------------

local icon_drawers = {} -- La table qui stockera nos fonctions de dessin

local blink1 = 0 -- variable stockage temps pour clignotement
local blink2 = 0 -- variable stockage temps pour clignotement
local blink3 = 0 -- variable stockage temps pour clignotement
local blink4 = 0 -- variable stockage temps pour clignotement

local modif = 0 -- modif start timer 2
local start = 0 -- modif start timer 2
local rebound = 0 -- anti rebond Enter key
local pag = 1 -- page telem
local horl = 0

local FMode = 0  -- mode de vol
local FModeName = {}      -- table nom MODE DE VOL :  largeur max 6 carac
FModeName[0]=model.getFlightMode(0).name-- "Normal"                
  FModeName[1]=model.getFlightMode(1).name-- "Astro"
  FModeName[2]=model.getFlightMode(2).name-- "Grip"
  FModeName[3]=model.getFlightMode(3).name-- "Terre"
  FModeName[4]=model.getFlightMode(4).name-- "Glisse"
  FModeName[5]=model.getFlightMode(5).name-- "Humide"

local TxV -- tension tx         en volt
local Thr -- valeur  channel 2 (throttle)       de -1024 a 1024
local Rbr -- valeur  channel 4 (Frein Arr)       de -1024 a 1024
local St -- valeur  channel 1 (steering)       de -1024 a 1024


local gaz --  pour donne brute gaz
local vol --  pour donne brute volant

local TrimSt -- valeur trim steering de de -4194 a 4194


local sa --  valeur  switch sa   de -1024 a 1024 et 0 en pos centrale


local G2 --  valeur  g2 vitesse gaz  de 0 a 100
local G6 --  valeur  g6 force ABS
local G7 --  valeur  g7 force drag brake
local G8 --  valeur  g8 force SA
local G9 --  valeur  g9 frein arr magnet

local val -- valeur temp
local saval -- valeur switch sa input
local fan --  pour ventilo

local vls58 -- valeur alerte tension TX - ls58

local ls26 -- etat frein ou pas - ls26
local ls27 -- volant neutre ou pas - ls27

local link1 -- qualité signal
local link2 -- qualité signal

local capa  -- en mA/h - variable capacité calculé  
  
local tempM  -- en °C - variable temperature MAX calculé
local tempM2  -- en °C - variable temperature MAX calculé
local voltM  -- en mv - variable tension lipo MIN calculé  (utiliser getvalue avec  RXBt-  )

local temp  -- en °C - variable temperature live
local temp2  -- en °C - variable temperature live
local volt  -- en mv - variable tension lipo live
local voltaff = 0  
local courant  -- en ma - variable courant live

local tempON  -- true si telem transmise 
local tempON2  -- true si telem transmise 
local voltON  -- true si telem transmise 
local courantON  -- true si telem transmise 
local courantM
local rpm
local rpmON
local dist

local dent


fan = model.getOutput(2).max/10  -- recup valeur output max de ch3 (2) (vitesse max ventilo) 0 a 100
vls58 = model.getLogicalSwitch(57).v2 -- valeur alerte tension TX - ls58
dent = model.getLogicalSwitch(7).v2 -- nb de dent pignon moteur stocké dans LS08




-- fonction dessin:

-- 0= th   1=st    2= br   3 = D   4 = M  5 = eclair  6 = C  7 = thermo  8 = timer 9 = chrono  10= ventil   11 =  fleche 12 = compteur vitesse
--  13 = icone abs  14 = icone dr Brake   15 = Abs    16= drg  17 = icone etage frein  18 = icone drag     19 = icone distance    20= icone expo ST     21= icone balance frein Arr

icon_drawers[0] = function(x, y)    
		lcd.drawLine(0+x,0+y,2+x,0+y, SOLID, FORCE)
lcd.drawLine(5+x,3+y,6+x,3+y, SOLID, FORCE)
lcd.drawLine(1+x,1+y,1+x,6+y, SOLID, FORCE)
lcd.drawLine(4+x,0+y,4+x,6+y, SOLID, FORCE)
lcd.drawLine(7+x,0+y,7+x,6+y, SOLID, FORCE)
	
end
icon_drawers[1] = function(x, y)    
	lcd.drawLine(1+x,0+y,2+x,0+y, SOLID, FORCE)
lcd.drawLine(5+x,0+y,7+x,0+y, SOLID, FORCE)
lcd.drawPoint(3+x,1+y)
lcd.drawLine(1+x,3+y,2+x,3+y, SOLID, FORCE)
lcd.drawPoint(0+x,5+y)
lcd.drawLine(1+x,6+y,2+x,6+y, SOLID, FORCE)
lcd.drawLine(0+x,1+y,0+x,2+y, SOLID, FORCE)
lcd.drawLine(3+x,4+y,3+x,5+y, SOLID, FORCE)
lcd.drawLine(6+x,1+y,6+x,6+y, SOLID, FORCE)
	
end
icon_drawers[2] = function(x, y)    
	lcd.drawLine(0+x,0+y,2+x,0+y, SOLID, FORCE)
lcd.drawLine(5+x,0+y,7+x,0+y, SOLID, FORCE)
lcd.drawLine(1+x,3+y,2+x,3+y, SOLID, FORCE)
lcd.drawLine(6+x,3+y,7+x,3+y, SOLID, FORCE)
lcd.drawPoint(7+x,4+y)
lcd.drawLine(0+x,6+y,2+x,6+y, SOLID, FORCE)
lcd.drawLine(0+x,1+y,0+x,5+y, SOLID, FORCE)
lcd.drawLine(3+x,1+y,3+x,2+y, SOLID, FORCE)
lcd.drawLine(3+x,4+y,3+x,5+y, SOLID, FORCE)
lcd.drawLine(5+x,1+y,5+x,6+y, SOLID, FORCE)
lcd.drawLine(8+x,1+y,8+x,2+y, SOLID, FORCE)
lcd.drawLine(8+x,5+y,8+x,6+y, SOLID, FORCE)
	
end
icon_drawers[3] = function(x, y)    
	lcd.drawFilledRectangle(x, y, 6, 11, FORCE)
lcd.drawLine(1+x,1+y,1+x,9+y, SOLID, ERASE)
lcd.drawLine(4+x,4+y,4+x,6+y, SOLID, ERASE)
lcd.drawLine(x+2,y+1,x+4,y+3, SOLID, ERASE)
lcd.drawLine(x+2,y+9,x+4,y+7, SOLID, ERASE)
	
end
icon_drawers[4] = function(x, y)    
	lcd.drawFilledRectangle(x, y, 7, 11, FORCE)
lcd.drawLine(x+1,y+1,x+3,y+3, SOLID, ERASE)
lcd.drawLine(x+4,y+2,x+5,y+1, SOLID, ERASE)
lcd.drawLine(1+x,2+y,1+x,9+y, SOLID, ERASE)
lcd.drawLine(5+x,2+y,5+x,9+y, SOLID, ERASE)
	
end
icon_drawers[5] = function(x, y)    
	lcd.drawPoint(x+3,y+0)
lcd.drawPoint(x+2,y+1)
lcd.drawLine(x+1,y+2,x+2,y+2, SOLID, FORCE)
lcd.drawLine(x+0,y+3,x+1,y+3, SOLID, FORCE)
lcd.drawLine(x+0,y+4,x+3,y+4, SOLID, FORCE)
lcd.drawLine(x+2,y+5,x+3,y+5, SOLID, FORCE)
lcd.drawLine(x+1,y+6,x+2,y+6, SOLID, FORCE)
lcd.drawPoint(x+1,y+7)
lcd.drawPoint(x+0,y+8)
	
end
icon_drawers[6] = function(x, y)    
	lcd.drawLine(x+2,y+0,x+4,y+0, SOLID, FORCE)
lcd.drawPoint(x+1,y+1)
lcd.drawPoint(x+5,y+1)
lcd.drawPoint(x+1,y+7)
lcd.drawPoint(x+5,y+7)
lcd.drawLine(x+2,y+8,x+4,y+8, SOLID, FORCE)
lcd.drawLine(x+0,y+2,x+0,y+6, SOLID, FORCE)
lcd.drawLine(x+1,y+2,x+1,y+6, SOLID, FORCE)
	
end
icon_drawers[7] = function(x, y)    
	lcd.drawLine(x+2,y+0,x+3,y+0, SOLID, FORCE)
lcd.drawPoint(x+3,y+2)
lcd.drawPoint(x+3,y+4)
lcd.drawPoint(x+1,y+8)
lcd.drawPoint(x+4,y+8)
lcd.drawLine(x+2,y+9,x+3,y+9, SOLID, FORCE)
lcd.drawLine(x+0,y+6,x+0,y+7, SOLID, FORCE)
lcd.drawLine(x+1,y+1,x+1,y+5, SOLID, FORCE)
lcd.drawLine(x+4,y+1,x+4,y+5, SOLID, FORCE)
lcd.drawLine(x+5,y+6,x+5,y+7, SOLID, FORCE)
	
end
icon_drawers[8] = function(x, y)    
	lcd.drawLine(x+3,y+1,x+5,y+1, SOLID, FORCE)
lcd.drawLine(x+1,y+2,x+2,y+2, SOLID, FORCE)
lcd.drawLine(x+6,y+2,x+7,y+2, SOLID, FORCE)
lcd.drawPoint(x+1,y+3)
lcd.drawPoint(x+7,y+3)
lcd.drawPoint(x+3,y+5)
lcd.drawPoint(x+1,y+7)
lcd.drawPoint(x+7,y+7)
lcd.drawLine(x+1,y+8,x+2,y+8, SOLID, FORCE)
lcd.drawLine(x+6,y+8,x+7,y+8, SOLID, FORCE)
lcd.drawLine(x+3,y+9,x+5,y+9, SOLID, FORCE)
lcd.drawLine(x+0,y+4,x+0,y+6, SOLID, FORCE)
lcd.drawLine(x+4,y+3,x+4,y+5, SOLID, FORCE)
lcd.drawLine(x+8,y+4,x+8,y+6, SOLID, FORCE)
lcd.drawLine(103,56,103,57, SOLID, FORCE)
lcd.drawLine(103,60,103,61, SOLID, FORCE)
lcd.drawText(82, 58, 8-7 , SMLSIZE)
	
end
icon_drawers[9] = function(x, y)    
	lcd.drawLine(x+3,y+1,x+5,y+1, SOLID, FORCE)
lcd.drawLine(x+1,y+2,x+2,y+2, SOLID, FORCE)
lcd.drawLine(x+6,y+2,x+7,y+2, SOLID, FORCE)
lcd.drawPoint(x+1,y+3)
lcd.drawPoint(x+7,y+3)
lcd.drawPoint(x+3,y+5)
lcd.drawPoint(x+1,y+7)
lcd.drawPoint(x+7,y+7)
lcd.drawLine(x+1,y+8,x+2,y+8, SOLID, FORCE)
lcd.drawLine(x+6,y+8,x+7,y+8, SOLID, FORCE)
lcd.drawLine(x+3,y+9,x+5,y+9, SOLID, FORCE)
lcd.drawLine(x+0,y+4,x+0,y+6, SOLID, FORCE)
lcd.drawLine(x+4,y+3,x+4,y+5, SOLID, FORCE)
lcd.drawLine(x+8,y+4,x+8,y+6, SOLID, FORCE)
lcd.drawLine(103,56,103,57, SOLID, FORCE)
lcd.drawLine(103,60,103,61, SOLID, FORCE)
lcd.drawText(82, 58, 9-7 , SMLSIZE)
	lcd.drawLine(x+1,y+0,x+2,y+0, SOLID, FORCE)
lcd.drawLine(x+6,y+0,x+7,y+0, SOLID, FORCE)
lcd.drawLine(x+1,y+1,x+2,y+1, SOLID, FORCE)
lcd.drawLine(x+6,y+1,x+7,y+1, SOLID, FORCE)
end
icon_drawers[10] = function(x, y)    
	lcd.drawLine(x+4,y+0,x+5,y+0, SOLID, FORCE)
lcd.drawPoint(x+4,y+1)
lcd.drawPoint(x+0,y+3)
lcd.drawLine(x+5,y+3,x+8,y+3, SOLID, FORCE)
lcd.drawLine(x+0,y+4,x+1,y+4, SOLID, FORCE)
lcd.drawPoint(x+4,y+4)
lcd.drawLine(x+7,y+4,x+8,y+4, SOLID, FORCE)
lcd.drawLine(x+0,y+5,x+3,y+5, SOLID, FORCE)
lcd.drawPoint(x+8,y+5)
lcd.drawPoint(x+4,y+7)
lcd.drawLine(x+3,y+8,x+4,y+8, SOLID, FORCE)
lcd.drawLine(x+3,y+0,x+3,y+3, SOLID, FORCE)
lcd.drawLine(x+5,y+5,x+5,y+8, SOLID, FORCE)
	
end
icon_drawers[11] = function(x, y)    
	lcd.drawPoint(x,y) -- dessin point fleche
	lcd.drawLine(x-1, y+1, x+1, y+1, SOLID, FORCE) -- dessin ligne fleche
		lcd.drawLine(x-2, y+2, x+2, y+2, SOLID, FORCE) -- dessin ligne fleche
	
end
icon_drawers[12] = function(x, y)    
	lcd.drawLine(4+x,0+y,7+x,0+y, SOLID, FORCE)
lcd.drawLine(2+x,1+y,3+x,1+y, SOLID, FORCE)
lcd.drawPoint(5+x,1+y)
lcd.drawLine(8+x,1+y,9+x,1+y, SOLID, FORCE)
lcd.drawPoint(2+x,2+y)
lcd.drawPoint(8+x,2+y)
lcd.drawPoint(3+x,3+y)
lcd.drawPoint(4+x,4+y)
lcd.drawPoint(1+x,5+y)
lcd.drawLine(5+x,5+y,6+x,5+y, SOLID, FORCE)
lcd.drawPoint(10+x,5+y)
lcd.drawLine(5+x,6+y,6+x,6+y, SOLID, FORCE)
lcd.drawLine(1+x,8+y,10+x,8+y, SOLID, FORCE)
lcd.drawLine(0+x,4+y,0+x,7+y, SOLID, FORCE)
lcd.drawLine(1+x,2+y,1+x,3+y, SOLID, FORCE)
lcd.drawLine(10+x,2+y,10+x,3+y, SOLID, FORCE)
lcd.drawLine(11+x,4+y,11+x,7+y, SOLID, FORCE)
	
end
icon_drawers[13] = function(x, y)    
	lcd.drawLine(1+x,y,2+x,y, SOLID, FORCE)
lcd.drawPoint(x,y+1)
lcd.drawPoint(x+3,y+1)
lcd.drawPoint(x,y+6)
lcd.drawPoint(x+3,y+6)
lcd.drawLine(x+1,y+7,x+2,y+7, SOLID, FORCE)
lcd.drawFilledRectangle(x, y+2, 4, 4, SOLID)
	
end
icon_drawers[14] = function(x, y)    
	-- Dr brake 
lcd.drawLine(x,y,x,y+9, SOLID, FORCE)
lcd.drawLine(x+1,y+3,x+1,y+9, SOLID, FORCE)
lcd.drawLine(x+2,y+6,x+2,y+9, SOLID, FORCE)
lcd.drawLine(x+3,y+8,x+3,y+9, SOLID, FORCE)
lcd.drawPoint(x+4,y+9)
	
end
icon_drawers[15] = function(x, y)    
	-- abs
lcd.drawLine(1+x,0+y,2+x,0+y, SOLID, FORCE)
lcd.drawLine(5+x,0+y,7+x,0+y, SOLID, FORCE)
lcd.drawLine(11+x,0+y,12+x,0+y, SOLID, FORCE)
lcd.drawPoint(13+x,1+y)
lcd.drawLine(1+x,3+y,2+x,3+y, SOLID, FORCE)
lcd.drawLine(6+x,3+y,7+x,3+y, SOLID, FORCE)
lcd.drawLine(11+x,3+y,12+x,3+y, SOLID, FORCE)
lcd.drawPoint(10+x,5+y)
lcd.drawLine(5+x,6+y,7+x,6+y, SOLID, FORCE)
lcd.drawLine(11+x,6+y,12+x,6+y, SOLID, FORCE)
lcd.drawLine(0+x,1+y,0+x,6+y, SOLID, FORCE)
lcd.drawLine(3+x,1+y,3+x,6+y, SOLID, FORCE)
lcd.drawLine(5+x,1+y,5+x,5+y, SOLID, FORCE)
lcd.drawLine(8+x,1+y,8+x,2+y, SOLID, FORCE)
lcd.drawLine(8+x,4+y,8+x,5+y, SOLID, FORCE)
lcd.drawLine(10+x,1+y,10+x,2+y, SOLID, FORCE)
lcd.drawLine(13+x,4+y,13+x,5+y, SOLID, FORCE)
	
end
icon_drawers[16] = function(x, y)    
	-- drg
lcd.drawLine(1+x,0+y,2+x,0+y, SOLID, FORCE)
lcd.drawLine(6+x,0+y,7+x,0+y, SOLID, FORCE)
lcd.drawLine(11+x,0+y,12+x,0+y, SOLID, FORCE)
lcd.drawPoint(13+x,1+y)
lcd.drawLine(6+x,3+y,7+x,3+y, SOLID, FORCE)
lcd.drawPoint(7+x,4+y)
lcd.drawLine(12+x,4+y,13+x,4+y, SOLID, FORCE)
lcd.drawPoint(13+x,5+y)
lcd.drawLine(1+x,6+y,2+x,6+y, SOLID, FORCE)
lcd.drawLine(11+x,6+y,12+x,6+y, SOLID, FORCE)
lcd.drawLine(0+x,0+y,0+x,6+y, SOLID, FORCE)
lcd.drawLine(3+x,1+y,3+x,5+y, SOLID, FORCE)
lcd.drawLine(5+x,0+y,5+x,6+y, SOLID, FORCE)
lcd.drawLine(8+x,1+y,8+x,2+y, SOLID, FORCE)
lcd.drawLine(8+x,5+y,8+x,6+y, SOLID, FORCE)
lcd.drawLine(10+x,1+y,10+x,5+y, SOLID, FORCE)
	
end
icon_drawers[17] = function(x, y)    
	-- icone etage frein
lcd.drawLine(10+x,0+y,12+x,0+y, SOLID, FORCE)
lcd.drawPoint(9+x,1+y)
lcd.drawLine(4+x,2+y,8+x,2+y, SOLID, FORCE)
lcd.drawPoint(6+x,5+y)
lcd.drawPoint(9+x,5+y)
lcd.drawLine(5+x,6+y,6+x,6+y, SOLID, FORCE)
lcd.drawLine(9+x,6+y,10+x,6+y, SOLID, FORCE)
lcd.drawPoint(2+x,9+y)
lcd.drawLine(0+x,10+y,1+x,10+y, SOLID, FORCE)
lcd.drawLine(3+x,3+y,3+x,8+y, SOLID, FORCE)
lcd.drawLine(7+x,4+y,7+x,9+y, SOLID, FORCE)
lcd.drawLine(8+x,4+y,8+x,9+y, SOLID, FORCE)
	
end
icon_drawers[18] = function(x, y)    
	-- icone drag
lcd.drawPoint(3+x,0+y)
lcd.drawPoint(2+x,1+y)
lcd.drawPoint(2+x,6+y)
lcd.drawPoint(3+x,7+y)
lcd.drawLine(0+x,3+y,0+x,4+y, SOLID, FORCE)
lcd.drawLine(1+x,3+y,1+x,4+y, SOLID, FORCE)
	
end
icon_drawers[19] = function(x, y)    
	lcd.drawLine(6+x,4+y,7+x,4+y, SOLID, FORCE)
lcd.drawLine(3+x,9+y,4+x,9+y, SOLID, FORCE)
lcd.drawLine(0+x,6+y,0+x,7+y, SOLID, FORCE)
lcd.drawLine(1+x,5+y,1+x,9+y, SOLID, FORCE)
lcd.drawLine(2+x,6+y,2+x,7+y, SOLID, FORCE)
lcd.drawLine(5+x,5+y,5+x,8+y, SOLID, FORCE)
lcd.drawLine(8+x,1+y,8+x,2+y, SOLID, FORCE)
lcd.drawLine(9+x,0+y,9+x,4+y, SOLID, FORCE)
lcd.drawLine(10+x,1+y,10+x,2+y, SOLID, FORCE)
	
end
icon_drawers[20] = function(x, y)    
	lcd.drawPoint(6+x,5+y)
lcd.drawPoint(5+x,6+y)
lcd.drawLine(3+x,7+y,4+x,7+y, SOLID, FORCE)
lcd.drawLine(1+x,8+y,8+x,8+y, SOLID, FORCE)
lcd.drawLine(0+x,0+y,0+x,8+y, SOLID, FORCE)
lcd.drawLine(7+x,3+y,7+x,4+y, SOLID, FORCE)
lcd.drawLine(8+x,0+y,8+x,2+y, SOLID, FORCE)
	
end
icon_drawers[21] = function(x, y)    
	lcd.drawRectangle(x, y-1, 2, 3, SOLID)
lcd.drawRectangle(x, y+6, 2, 3, SOLID)
lcd.drawRectangle(x+5, y-1, 2, 3, SOLID)
lcd.drawRectangle(x+5, y+6, 2, 3, SOLID)

lcd.drawLine(3+x,y,3+x,7+y, SOLID, FORCE)

lcd.drawPoint(2+x,y)
lcd.drawPoint(4+x,y)
lcd.drawPoint(2+x,7+y)
lcd.drawPoint(4+x,7+y)
	
end


local function drawicon(x, y, z)
    local drawer = icon_drawers[z] -- Récupération directe de la fonction
   
        drawer(x, y) -- Exécution de la fonction
    
end


local function jaugelive(x,y,live)  -- x>200= affiche echelle

if live <-1024 then
live = -1024
end
if live >1024 then
live = 1024
end

if x>200 then
lcd.drawLine(67+16,y-2,111+16,y-2, SOLID, FORCE) -- ligne principale
lcd.drawLine(67+16,y-1,68+16,y-1, SOLID, FORCE)
lcd.drawLine(67+16,y-3,68+16,y-3, SOLID, FORCE)

lcd.drawLine(75+16,y-1,75+16,y-3, SOLID, FORCE)
lcd.drawLine(82+16,y-1,82+16,y-3, SOLID, FORCE)
lcd.drawLine(89+16,y-1,89+16,y-3, SOLID, FORCE)
lcd.drawLine(96+16,y-1,96+16,y-3, SOLID, FORCE)
lcd.drawLine(103+16,y-1,103+16,y-3, SOLID, FORCE)

lcd.drawLine(110+16,y-1,111+16,y-1, SOLID, FORCE)
lcd.drawLine(110+16,y-3,111+16,y-3, SOLID, FORCE)

x=x-200

end


if (live > 50) then
	lcd.drawLine(x, y, x + math.floor(live*22/1024), y, SOLID, FORCE)   -- jauge de 22 pixel avec max steering  de 1024 et debut a
	
else	
	if (live < -50) then
		lcd.drawLine(x- math.floor(-live*22/1024), y,  x , y, SOLID, FORCE)   -- jauge de 22 pixel avec min steering  de - 1024
	else
		lcd.drawPoint(x,y) -- dessin ligne centrale
	end
end


end

 
local function sadiff(a,b,z)   -- z:  1= sadiff    10= sadiff2  3= sadiff3

local inv = 0
if getValue('ls9') > 0 then -- ecart reglage sa
inv = 0+INVERS
end

	if sa ~= 0 then

		if z == 1 or z == 10 then


		if math.floor((a * b /100 - a)*z+0.5)/z > 0 then
		
			lcd.drawText(55, 9, "+" .. math.floor(math.floor((a * b /100 - a)*z+0.5)/z) ,  inv) -- valeur avec sa  corrigé
		
		
		else
			if math.floor((a * b /100 - a)*z+0.5)/z < 0 then
			
			lcd.drawText(56, 9, math.floor(math.floor((a * b /100 - a)*z+0.5)/z) ,  inv) -- valeur avec sa  corrigé
			
				
			else
			
			lcd.drawNumber(62, 9, 0 ,  inv) -- valeur 0
			
		
		
			end
		end

				
		elseif z == 3 then
		if (b-a) > 0 then
		
			lcd.drawText(55, 9, "+" .. (b-a) ,  inv) -- valeur avec sa  corrigé
		
		else
			if (b-a) < 0 then
			
			lcd.drawText(56, 9, (b-a) ,  inv) -- valeur avec sa  corrigé
	
			else
			
			lcd.drawNumber(62, 9, 0 ,  inv) -- valeur 0
		
			end
		end
		end
	end
end



local function mod(x,y,val,z) -- z:  99= dualrate0  9= mod1



	if (val>z) then
			-- dessin 100 pourcent
					
			lcd.drawPoint(0+x,1+y) -- 10
			lcd.drawRectangle(x+1, y, 2, 10, SOLID)
			lcd.drawFilledRectangle(x+4, y, 5, 10, SOLID)
			lcd.drawLine(x+6,y+1,x+6,y+8, SOLID, ERASE) 
			
			if z >9 then
			lcd.drawFilledRectangle(x+10, y, 5, 10, SOLID) -- 0 en pluss
			lcd.drawLine(x+12,y+1,x+12,y+8, SOLID, ERASE) 
			end
			
		else
		lcd.drawNumber(x+1, y-1, val , MIDSIZE) -- valeur DR  
	end

		
end




function shared.run(event)  -- BOUCLE PRINCIPALE -- DEBUT  ---------------------- run is called periodically only when screen is visible


---- touche bascule entre ecran -----------------
 if event == EVT_VIRTUAL_NEXT_PAGE then -- bouton menu 
  playTone(1200, 120,5) -- play tone
    shared.changeScreen(3)
  end
   if event == EVT_VIRTUAL_PREV_PAGE then -- bouton menu 
  playTone(1200, 120,5) -- play tone
    shared.changeScreen(4)
  end
  
 if event == EVT_VIRTUAL_MENU_LONG then -- bouton menu 
  playTone(1200, 120,5) -- play tone
    shared.changeScreen(5)
  end


------ affectation valeur ----------


TxV = getValue('tx-voltage')  -- tension tx
Thr = getValue('ch2')  -- valeur  channel 2 (throttle) 
Rbr = getValue('ch4')  -- valeur  channel 4 (frein arr magnetique) 
St = getValue('ch1')  -- valeur  channel 1 (steering) 
gaz = getValue('ch7') -- valeur channel 7 gaz brute
vol = getValue('ch6') -- valeur channel 6 volant brute

sa = getValue('sa')  -- valeur  switch sa

G2 = getValue('gvar2')/1.024  -- valeur  g2 de 0 a 1000
G6 = getValue('gvar6')  -- valeur  g6 de 0 a 100
G7 = getValue('gvar7')  -- valeur  g7 de -100 a 100
G8 = getValue('gvar8')  -- valeur  g8 de 0 a 150
G9 = getValue('gvar9')  -- valeur  g8 de 0 a 100
TrimSt = getValue('gvar5') -- valeur subtrim steering de -80 a 80 par pas de 1 (GVAR5)


saval = getValue('input12')/10.24  -- valeur  input 12 de switch SA en pourcentage


ls26 = getValue('ls26')-- etat frein ou pas - ls26
ls27 = getValue('ls27')-- volant neutre ou pas - ls27

link1 = getValue('1RSS') -- qualité signal
link2 = getValue('2RSS') -- qualité signal


capa = getSourceValue('Capa+') -- en mA/h - variable capacité calculé
tempM = getSourceValue('Temp+') -- en °C - variable temperature MAX calculé
tempM2 = getSourceValue('Tmp2+') -- en °C - variable temperature MAX calculé
voltM = getSourceValue('Lipo-') -- en mv - variable tension lipo MIN calculé  (utiliser getvalue avec  RXBt-  )

-- la deusieme variable (exemple :tempON) contient true ou false en fcontion de si la telemetrei est transmise ou non
temp, tempON = getSourceValue('Temp') -- en °C - variable temperature live
temp2, tempON2 = getSourceValue('Tmp2') -- en °C - variable temperature live

courant, courantON  = getSourceValue('Curr') -- en ma - variable courant live
volt, voltON = getSourceValue('Lipo') -- en mv - variable tension lipo live

courantM  = getSourceValue('Curr+') -- en ma - variable courant maximum

rpm, rpmON = getSourceValue('Rpm') -- var altitude fake tranmission vitesse

dist = getSourceValue('dist+') -- var satellite fake tranmission distance

-------------- AFFICHAGE sur LCD : -------------------------
lcd.clear()

----  DESSIN FOND ------ DEBUT -- 

-- fond noir

lcd.drawFilledRectangle(0, 0, 54, 17, FORCE)

-- Erase carré manuel:
lcd.drawRectangle(10, 2, 5, 2, ERASE)
lcd.drawRectangle(23, 14, 5, 2, ERASE)
lcd.drawRectangle(25, 9, 4, 2, ERASE)
lcd.drawRectangle(8, 14, 2, 2, ERASE)
lcd.drawRectangle(11, 13, 2, 3, ERASE)
lcd.drawRectangle(14, 11, 2, 5, ERASE)
lcd.drawRectangle(17, 9, 2, 7, ERASE)

lcd.drawLine(2,13,3,12, SOLID, ERASE)
lcd.drawLine(4,12,5,13, SOLID, ERASE)
lcd.drawLine(25,11,26,12, SOLID, ERASE)

lcd.drawLine(13,1,14,1, SOLID, ERASE)
lcd.drawLine(11,5,13,5, SOLID, ERASE)
lcd.drawLine(11,7,13,7, SOLID, ERASE)
lcd.drawLine(2,10,5,10, SOLID, ERASE)
lcd.drawPoint(31,10)
lcd.drawPoint(51,10)
lcd.drawPoint(1,11)
lcd.drawPoint(6,11)
lcd.drawPoint(23,11)
lcd.drawPoint(27,11)
lcd.drawLine(3,15,4,15, SOLID, ERASE)
lcd.drawPoint(31,15)
lcd.drawPoint(51,15)
lcd.drawLine(1,3,1,5, SOLID, ERASE)
lcd.drawLine(2,2,2,6, SOLID, ERASE)
lcd.drawLine(3,1,3,7, SOLID, ERASE)
lcd.drawLine(10,4,10,7, SOLID, ERASE)
lcd.drawLine(14,4,14,7, SOLID, ERASE)
lcd.drawLine(24,10,24,13, SOLID, ERASE)
lcd.drawLine(52,12,52,13, SOLID, ERASE)



-- carré manuel
lcd.drawFilledRectangle(31, 10, 21, 6, ERASE)


lcd.drawRectangle(25, 21, 2, 7, SOLID)
lcd.drawRectangle(29, 33, 2, 4, SOLID)
lcd.drawFilledRectangle(32, 33, 3, 4, FORCE)
lcd.drawLine(104,19,109,19, SOLID, FORCE)
lcd.drawLine(106,22,107,22, SOLID, FORCE)
lcd.drawLine(105,23,108,23, SOLID, FORCE)
lcd.drawLine(103,24,105,24, SOLID, FORCE)
lcd.drawLine(108,24,110,24, SOLID, FORCE)
lcd.drawLine(103,25,104,25, SOLID, FORCE)
lcd.drawLine(109,25,110,25, SOLID, FORCE)
lcd.drawLine(104,26,105,26, SOLID, FORCE)
lcd.drawLine(108,26,109,26, SOLID, FORCE)
lcd.drawPoint(22,27)
lcd.drawLine(106,27,107,27, SOLID, FORCE)



lcd.drawLine(23,26,23,27, SOLID, FORCE)
lcd.drawLine(24,24,24,27, SOLID, FORCE)
lcd.drawLine(35,30,35,39, SOLID, FORCE)
lcd.drawLine(36,31,36,38, SOLID, FORCE)
lcd.drawLine(37,33,37,36, SOLID, FORCE)
lcd.drawLine(38,34,38,35, SOLID, FORCE)
lcd.drawLine(102,22,102,23, SOLID, FORCE)
lcd.drawLine(103,20,103,21, SOLID, FORCE)

lcd.drawLine(110,20,110,21, SOLID, FORCE)
lcd.drawLine(111,22,111,23, SOLID, FORCE)


lcd.drawFilledRectangle(6, 18, 5, 11, FORCE)
lcd.drawFilledRectangle(7, 30, 4, 11, FORCE)
lcd.drawFilledRectangle(0, 42, 8, 11, FORCE)
lcd.drawLine(7,19,8,19, SOLID, ERASE)
lcd.drawLine(7,23,8,23, SOLID, ERASE)
lcd.drawLine(8,31,9,31, SOLID, ERASE)
lcd.drawLine(8,39,9,39, SOLID, ERASE)
lcd.drawLine(1,43,3,43, SOLID, ERASE)
lcd.drawLine(5,51,7,51, SOLID, ERASE)
lcd.drawLine(2,44,2,51, SOLID, ERASE)
lcd.drawLine(5,43,5,50, SOLID, ERASE)
lcd.drawLine(6,19,6,27, SOLID, ERASE)
lcd.drawLine(7,32,7,38, SOLID, ERASE)
lcd.drawLine(8,24,8,25, SOLID, ERASE)
lcd.drawLine(9,20,9,22, SOLID, ERASE)
lcd.drawLine(9,26,9,27, SOLID, ERASE)
lcd.drawLine(10,32,10,38, SOLID, ERASE)

  
  -- cadre pour swith SA
 lcd.drawLine(116-57,0,125-57,0, SOLID, FORCE)
  lcd.drawLine(116-57,6,125-57,6, SOLID, FORCE)
  lcd.drawLine(115-57,1,115-57,5, SOLID, FORCE)
  lcd.drawLine(126-57,1,126-57,5, SOLID, FORCE)

lcd.drawFilledRectangle(15, 42, 3, 11, FORCE)



drawicon(74,0,0) -- th de jauge live

drawicon(13,18,0)
drawicon(19,30,0)

drawicon(74,9,1) -- st de jauge live

drawicon(93,18,1)


drawicon(0,18,3)
drawicon(11,30,3)

drawicon(0,30,4)
drawicon(8,42,4)

----  DESSIN FOND ------ FIN --

-- mode de vol --
	FMode = getFlightMode() -- recup flight mode actuel
	lcd.drawText(17, 1,FModeName[FMode], 0+INVERS) -- texte mode de vol
  

-- link --
	if ((link1 < -98 and link2 < -98) or link1 == nil  or link1 == 0 ) then 
		lcd.drawLine(8, 14, 9, 14, SOLID, FORCE) -- -- dessin puissance link  à 1	
	end
	if ((link1 < -88 and link2 < -88)  or link1 == nil or link1 == 0) then 
		lcd.drawRectangle(11, 13, 2, 2) -- -- dessin puissance link  à 2	
	end
	if ((link1 < -75 and link2 < -75)  or link1 == nil or link1 == 0) then 
		lcd.drawRectangle(14, 11, 2, 4) -- -- dessin puissance link  à 3	
	end
	if ((link1 < -50 and link2 < -50)  or link1 == nil or link1 == 0) then 
		lcd.drawRectangle(17, 9, 2, 6) -- -- dessin puissance link  à 4	
	end

	
-- Affichage mode volume ou Mute --

if (getValue('ls10') > 0) then --   ls volume ou mute

lcd.drawLine(5,4,7,6, SOLID, ERASE)
lcd.drawPoint(7,4)
lcd.drawPoint(5,6)



end
	
	
-- Jauge tension TX --

if (((TxV-vls58/10)*19/(8.4-vls58/10)) > 2) then
	lcd.drawRectangle(32, 11, math.floor((TxV-vls58/10)*19/(8.4-vls58/10)), 2)        -- Jauge tension Tx ( mini recup de LS 58 et 8.4 max) ) jauge de 19 case
	lcd.drawRectangle(32, 13,  math.floor((TxV-vls58/10)*19/(8.4-vls58/10)), 2)
else

	if getValue('ls58') >0 then -- si alerte tension
	
	if (getTime()> (50+ blink2) ) then -- attente 50 x 10ms = 500 ms
				lcd.drawRectangle(32, 11, 2, 4) -- affiche barre
			end
			if (getTime()> (100+ blink2) ) then -- attente 100 x 10ms = 1000 ms avant de reinitialiser
				blink2 =  getTime()
			end
	
	else
	lcd.drawRectangle(32, 11, 2, 4)
	end
end



-- SWITCH sa
	lcd.drawLine(118-57,2-sa/512,123-57,2-sa/512, SOLID, FORCE)
		lcd.drawLine(117-57,3-sa/512,124-57,3-sa/512, SOLID, FORCE)
		lcd.drawLine(118-57,4-sa/512,123-57,4-sa/512, SOLID, FORCE)




-- trim steering
if (TrimSt >0) then -- trim positif

	drawicon(89+math.floor((TrimSt*10+13)/13)+16,9+3,11)
		
	lcd.drawNumber(89+12+16, 9+2, math.abs(TrimSt*10) , SMLSIZE) -- valeur trim
	
else
if (TrimSt <0) then  -- trim negatif
	
	drawicon(89+math.ceil((TrimSt*10-13)/13)+16,9+3,11)
				
	lcd.drawNumber(89-20+16, 9+2, math.abs(TrimSt*10) , SMLSIZE) -- valeur trim

else -- trim central
	drawicon(89+16,9+3,11)
		
end
end


-- Affiche horloge heure actuelle --

 if math.floor(getValue('input28')) ~= math.floor(getValue('input29')) then -- verif si volant et gaz pas au milieu
 horl= getTime()

 end



if getTime() > horl +500  then -- verif si volant et gaz pas touché depuis 5 sec
 lcd.drawText(92, 1, getDateTime().hour .. ":" .. getDateTime().min .. ":" .. getDateTime().sec .. "        "  , 0+INVERS)

 

    
   lcd.drawLine(83,6,89,6, SOLID, FORCE)
   lcd.drawLine(83,7,84,7, SOLID, FORCE)
 lcd.drawLine(83,5,84,5, SOLID, FORCE)
 
 lcd.drawPoint(89+16,10)
 
 
 
 else
 
 -- Valeur live throttle --
 jaugelive(105,3,Thr)
 jaugelive(105,4,Thr)
 jaugelive(105,0,gaz)

 -- Valeur live frein Arr magnet --
 jaugelive(105,1,Rbr)
 jaugelive(105,2,Rbr)

-- Valeur live steering --
jaugelive(305,8,St)
jaugelive(105,9,St)
jaugelive(105,10,vol)
 
end


-- Dual rate  throttle --
val = math.floor(getValue('input5')/10.24)  -- valeur  Dualrate throttle  remis a 100

if getValue('ls44') > 0 then -- si mode bouton limiteur dr th
-- avec bouton limiteur DR Th
lcd.drawLine(23,20,31,20, SOLID, FORCE)
lcd.drawLine(29,22,30,22, SOLID, FORCE)
lcd.drawLine(28,23,31,23, SOLID, FORCE)
lcd.drawLine(29,24,29,27, SOLID, FORCE)
lcd.drawLine(30,24,30,27, SOLID, FORCE)
else
-- sans bouton reglage DR th
lcd.drawLine(26,18,26,20, SOLID, FORCE)
end



if (getValue('ls50')>0) then -- valeur ls choix fonction SA1
sadiff (val,saval,1)
val = math.floor(val * saval /100+0.5)
lcd.drawLine(13,26,13+7,26, SOLID, FORCE)
lcd.drawLine(13+2,26+1,13+7-2,26+1, SOLID, FORCE)
end



if model.getOutput(1).max == 1000 then --si PAS mode enfant
mod(34,18,val,99)
else
lcd.drawText(34, 21,"KID", 0) -- texte mode enfant
end


-- Dual rate  brake --
if ls26>0 then -- si on freine
val = math.abs(G6-100)
	drawicon(53,18,15) -- abs
	
else -- si pas frein
drawicon(53,18,2) -- br
drawicon(64,18,14) -- br icon
val = getValue('gvar1') -- dr frein de 0 a 100

	if (getValue('ls51')>0) then -- valeur ls choix focntion sa2
	sadiff (val,saval,1)

	val = math.floor(val * saval /100+0.5)
	lcd.drawLine(53,26,53+8,26, SOLID, FORCE)
	lcd.drawLine(53+2,26+1,53+8-2,26+1, SOLID, FORCE)
	end

	
end

mod(69,18,val,99) -- affiche valeur frein ou Abs

	-- affiche icone ABS :
	
if G6 <100 then
	
	if ls26>0 then -- si on freine
			
			if getValue('ch8') ~= 0 then -- si abs en marche
					if (getTime()> (25+ blink3) ) then -- attente 30 x 10ms = 350 ms
						drawicon(85,19,13) -- affiche icone abs
					end
					if (getTime()> (50+ blink3) ) then -- attente 55 x 10ms = 600 ms avant de reinitialiser
						blink3 =  getTime()
					end
			end		
					
	else -- si pas frein
	drawicon(85,19,13) -- affiche icone abs
	end
	
end



-- Dual rate  steering --
val = math.floor(getValue('input4')/10.24) -- dualrate steering remis a 100
if (getValue('ls52')>0) then -- ls choix fonction sa 3
sadiff (val,saval,1)

val = math.floor(val * saval /100+0.5)
lcd.drawLine(93,26,93+7,26, SOLID, FORCE)
lcd.drawLine(93+2,26+1,93+7-2,26+1, SOLID, FORCE)
end

mod(113,18,val,99)


-- vitesse gaz
val = math.floor(G2/100 +0.5)

if (getValue('ls53')>0) then -- si choix SA 4

		val = math.floor(G2/100+saval/10 +0.5)
		
		sadiff(math.floor(G2/100 +0.5),val,3)
		
		if val < 0 then
		val = 0
		end
		if val > 10 then
		val = 10
		end
		
	

	lcd.drawLine(19,38,19+7,38, SOLID, FORCE)
	lcd.drawLine(19+2,38+1,19+7-2,38+1, SOLID, FORCE)
end

mod(41,30,val,9)


-- etage frein

if ls26>0 then -- si on freine

	val = G7 -- affiche valeur drag brake
	
	drawicon(54,30,16) -- texte drag brake

		
		if (getValue('ls17')>0) then -- si choix sa 8
	
	sadiff(val,saval,1)

	val = math.floor(val * saval /100+0.5)
	lcd.drawLine(54,38,67,38, SOLID, FORCE) -- ligne selection MOD
	lcd.drawLine(54+2,38+1,67-2,38+1, SOLID, FORCE) -- ligne selection MOD
	end
	
	if val > 4 then -- affiche icone drag brake si sup a 4
	drawicon(87,31,18) -- icone drag brake
	else
	val = 0 -- affiche 0 si G7 = 4
	end
	
mod(70,30,val,99) --  affiche drag brake

else -- si on freine pas
	val = getValue('gvar3')/10  -- valeur  g3 de 0 a 10

	if (getValue('ls54')>0) then -- si choix sa 5
	sadiff(val,saval,10)

	val = math.floor(val * saval /100+0.5)
	lcd.drawLine(54,38,54+8,38, SOLID, FORCE) -- ligne selection MOD
	lcd.drawLine(54+2,38+1,54+8-2,38+1, SOLID, FORCE) -- ligne selection MOD
	end
	
	if (getValue('ls17')>0) then -- si choix sa 8
	sadiff(G7,saval,1)
	G7 = math.floor(G7 * saval /100+0.5) -- correction G7
	
	end
	
	
	if G7 > 4 then -- affiche icone drag brake si sup a 4
	
	if getValue('ls43') > 0 and getValue('ch19') ~= 0  then -- ICI SI L43 > 0 (etat neutre)  AND ch19 ~= 0 THEN faire clignoter ELSE fixe
	    if (getTime()> (25+ blink4) ) then -- attente 30 x 10ms = 350 ms
						drawicon(87,31,18) -- affiche icone drag brake
					end
					if (getTime()> (50+ blink4) ) then -- attente 55 x 10ms = 600 ms avant de reinitialiser
						blink4 =  getTime()
					end
		else
		drawicon(87,31,18) -- affiche icone drag brake
	end
	
	end

drawicon(54,30,2) -- texte br
drawicon(62,30,17) -- icone etage frein
mod(77,30,val,9) -- afiche mod etage frein
end



-- expo steering

if ls27>0 then -- si volant pas au neutre

		
		drawicon(98,30,1) -- icone texte ST
		drawicon(108,31,20) -- icone expo ST
		
		val = getValue('gvar4')/7 -- pour que valeur G4 0 a 70 apparaisse de 0 a 10

		 
		if (getValue('ls55')>0)  then -- si choix sa 6

					if  saval ~= 0	then
				sadiff(val,val-saval/math.abs(saval)*math.floor(G8/5+0.5)/10,3)
				
				val = val-saval/math.abs(saval)*math.floor(G8/50+0.5)
				
				if val < 0 then
				val = 0
				end
				if val > 10 then
				val = 10
				end
					end
		lcd.drawLine(98,38,98+7,38, SOLID, FORCE)
		lcd.drawLine(98+2,38+1,98+7-2,38+1, SOLID, FORCE)
		end

		if (getValue('ls28')>0)  then -- si choix sa 7
					
		sadiff(G9,saval,1)
		
		end


		mod(118,30,val,9)

else -- si volant au neutre

		val = G9 -- affiche valeur g9 frein Arr
		
		drawicon(94,30,2) -- icone texte BR
		drawicon(105,31,21) -- icone balance frein Arr

		
	if (getValue('ls28')>0)  then -- si choix sa 7
					
	sadiff(val,saval,1)

	val = math.floor(val * saval /100+0.5)
		lcd.drawLine(94,38,94+8,38, SOLID, FORCE)
		lcd.drawLine(94+2,38+1,94+8-2,38+1, SOLID, FORCE)
	end

	mod(113,30,val,99) -- affiche valeur G9
end





---- touche ROTARY -----------------
if modif == 1 then -- si en mode modif
-- bloque pag
	else
	if event == EVT_VIRTUAL_NEXT then -- bouton rotary 
		pag = pag-1
	if (pag <1) then
	pag =1
	else
	playTone(1200, 120,5) -- play tone
	end
	  end



	  
	if event == EVT_VIRTUAL_PREV then -- bouton rotary 
			pag = pag+1
	if (pag >3) then
	pag =3
	else
	playTone(1200, 120,5) -- play tone
	end
	  end
  
end






-------- ECRAN 1 TELEM   -------
if (pag == 1) then

lcd.drawRectangle(15, 49, 2, 3, ERASE)



-- icone capa :
lcd.drawFilledRectangle(20, 44, 5, 9, SOLID)
   
lcd.drawPoint(20,52)
lcd.drawPoint(24,52)
lcd.drawLine(22,47,23,47, SOLID, ERASE)
lcd.drawLine(22,51,23,51, SOLID, ERASE)
lcd.drawLine(21,48,21,50, SOLID, ERASE)





drawicon(58,43,5) -- 0= th   1=st    2= br   3 = d   4 = m  5 = eclair  6 = C  7 = thermo  8 = timer 9 = chrono
lcd.drawText(96, 45, "M" , 0)
lcd.drawLine(102,46,102,51, SOLID, FORCE) -- I
lcd.drawText(104, 46, "N" , SMLSIZE)
lcd.drawPoint(109,48)
lcd.drawPoint(109,51)
drawicon(0,54,7)
drawicon(72,54,8)



-- tps de roulage venant de timer 1
lcd.drawNumber(88, 53, math.floor(model.getTimer(0).value/60) , MIDSIZE ) -- minute tps ecoulé timer 1
lcd.drawNumber(106, 53, math.floor(math.fmod(model.getTimer(0).value,60)) , MIDSIZE ) -- seconde tps ecoulé timer 1




-- affiche tension LIPO Live
if volt == nil or voltON == false then
	lcd.drawText(64, 41, " ...." , BLINK)-- affiche vide tiret clignotant
	else
	
	if volt<4700 then
	voltaff = volt
	end
	
		if getValue('ls59') >0 then -- si alerte tension lipo clignote
		lcd.drawNumlocal shared = ...

local erreur = 1  

local files = {}
local z = 0  
local filestemp = {}
local nbfile = 0 -- nb de fichier log dans dossier LOGS
local item = string.sub(model.getInfo().name,1,1) -- recup numero model

if getValue('ls3') > 0 then -- si Log en cours
-- ne rien faire
else -- si log pas en cour :
erreur = 0

		for fname in dir("/LOGS") do -- lister fichier dans LOGS
			
				if string.sub(fname,1,1) == item then -- trie seulement fichier log correspondant au model en cours
				z = z+1
				filestemp[z] = fname
				
				end
		end


		-- Fonction de tri par insertion (ordre alphabétique décroissant)
		for i = 2, #filestemp do
			local current = filestemp[i]
			local j = i - 1
			while j >= 1 and filestemp[j] < current do  -- On compare dans l'ordre décroissant
				filestemp[j + 1] = filestemp[j]
				j = j - 1
			end
			filestemp[j + 1] = current
		end


		-- Garder seulement les 30 premiers fichiers (les plus proches de la fin de l'alphabet)

		 nbfile = math.min(30, #filestemp)

		for i = 1, nbfile do
			files[i] = filestemp[i]  -- On insère directement dans le tableau avec un indice
		end

		local filestemp = {} -- vider filestemp

end

local lititem = 0
local affich = 1
local nbmoy = 0
local moy = 0 -- pour moyenne visu long log
local saute  = 0 -- pour  ne prendre que une ligne sur 1 /2 /3 /4 pour vue totale log

z = 1 -- Compteur pour indexer la table des valeurs de la 3e colonne
local fich = 1 -- index fichier log a lire

local rot = 1  -- numero item a modifier (commande par rotary)
local modif = 0  --   =0 si pas mode modif et =valeur de rot si modif de cet item 
local rebound = 0 -- anti rebond Enter key
local valeur = 0 -- valeur en cour de modif

local debut = 0 -- init

local curs = 0 -- position curseur tps sur graph (par pas de 0.5 s )  (de 0 a 119)
local interval = -1 -- numero de la minute a visualiser 0= de 0 a 0:59 min et -1 = tout

local numitem = 3 -- numero de l'item log a visualiser
item = "_" -- nom de l'item log a visualiser
local item_val = {}  -- Table pour stocker les valeurs de la colonne de l'item log a visualiser
local duree = 0  -- duree en minute du log


local mult = {} -- multiplicateur pour affichage valeur item      en fonction de numitem ,   mult[reper]
local unit = {} --  pour affichage unité item   
local curvmult = {} -- multiplicateur pour affichage courbe item   on a une plage en y de 45 pixel pour afficher courbe   
local curvdec = {} -- decalage pour affichage courbe item  
local ori = {} -- origine courbe 
local orival = {} -- val a afficher origine courbe
local reper = 1 -- decalage indexation table     assigner reper en fonction de numitem
local deci = {} -- nombre de zero decimale a afficher
local dent = 1



--_1_____2_____3_______4_________5_______6________7_______8________      9         10           11____                 ,    12     __  13               14______15___16__17_...._20__21....25___27_....._57_______58     numitem
--Date,Time,1RSS(dB),2RSS(dB),TPWR(mW),Lipo___,Curr(mA),Temp(°C),       bat       dent     Rpm(kmh)                    ,  Tmp2   ,       dist         Capa___, ST_, TH_, P1.....P4,SA......LSW,CH1.....CH32   , TxBat(V)
--_____________1_______2_________3_______4________5_______6________      7         8            9_____                 ,   10       _  11               12_______13...13__14.....14_15.......15_16.......16_______17       reper
unit =     {"db"    , "db"   ,  "mW"  , "V"   , "A"   ,  "°C"   ,     ""     ,  "dent"  ,      "kmh"                   ,  "°C"   ,      "m"         ,  "mAh" ,  " "    ,  "%"      ,   " "   ,  "us"          ,  "V"   }
mult=      {    1   ,    1   ,    1   ,0.001  , 0.001 ,     1   ,     1      ,    1     ,     2204/100000*14/46*dent/46,     1   ,dent*10/2         ,    1   ,    1    ,    1      ,    1    ,     1          ,   1    }
curvmult = { 0.375  , 0.375  ,  0.55  ,0.045  ,0.0005 ,   0.45  ,     1      ,    1     ,2204/100000*14/46*dent/46*0.55,   0.45  ,dent*10/2*0.0045  ,0.01    ,  0.021  ,  0.04     ,    20   ,     0.03       ,   18   }
curvdec =  {  120   , 120    ,    0   , -3300 ,   0   ,     0   ,     0      ,    0     ,        0                     ,     0   ,  0               ,    0   ,   1024  ,  0        ,    1    ,     -750       ,   -6   }
ori=       {    0   ,    0   ,    0   , 4000  ,   0   ,     0   ,     0      ,    0     ,        0                     ,     0   ,  0               ,    0   ,    0    ,    0      ,    0    ,     1500       ,   7    }
orival=    {   "M"  ,   "M"  ,   "0"  ,  "4"  ,  "0"  ,    "0"  ,    "0"     ,   "0"    ,       "0"                    ,    "0"  ,  "0"             ,   "0"  ,   "c"   ,   "0"     ,   "0"   ,    "c"         ,  "7"   }
deci=      {    1   ,    1   ,    1   ,  1000 ,  1000 ,     1   ,     1      ,    1     ,       10                     ,     1   ,  1               ,    1   ,    1    ,    1      ,    1    ,     1          , 100    }

 
 
function choose(val,mi,ma,int) -- fonction bouton rotary next ou prev avec intervalle de changement et min et max 
	val = val+int 
	if int>0  then
	
		if val>ma then
		val=ma
		else
		playTone(1200, 50,5) -- play tone
		end
	
	else
		if val<mi then
		val=mi
		else
		playTone(1200, 50,5) -- play tone
		end
	end
		
return val
end  
  
  
function shared.run(event)
  lcd.clear()



---- touche bascule entre ecran -----------------
 if event == EVT_VIRTUAL_NEXT_PAGE and modif == 0 then -- bouton menu 
 playTone(1200, 120,5) -- play tone
    shared.changeScreen(14)
  end
   if event == EVT_VIRTUAL_PREV_PAGE and modif == 0 then -- bouton menu 
 playTone(1200, 120,5) -- play tone
    shared.changeScreen(7)
  end
  
 if event == EVT_VIRTUAL_MENU_LONG and modif == 0 then -- bouton menu 
 playTone(1200, 120,5) -- play tone
    shared.changeScreen(1)
  end
    
lcd.drawText(1, 1, "LOG" , 0+INVERS) -- TITRE


if getValue('ls3') > 0 then -- si Log en cours
erreur = 1
end


if erreur == 0 then --  lance seulement si pas log en cour  


--- code rotary -----
if (modif == 0) then -- si mode choix item ====================
	if event == EVT_VIRTUAL_NEXT then -- bouton rotary next 
    rot = rot+1 -- allez item suivant
	
		if (rot >4) then -- max item
		rot =4
		else
		playTone(1200, 50,5) -- play tone
		end
	end
	if event == EVT_VIRTUAL_PREV then -- bouton rotary  prev
    rot = rot-1
	
		if (rot <1) then
		rot =1     --   max item
		else
		playTone(1200, 50,5) -- play tone
		end
	end
	if ( event == EVT_VIRTUAL_ENTER and (getTime() - rebound) > 20 ) then -- bouton rotary ENTER anti rebond
	playTone(1200, 120,5) -- play tone
		rebound = getTime()
	
	 modif = rot -- assigner num item a modif
	   
	end
else -- si mode modif ====================

	if ( event == EVT_VIRTUAL_ENTER and (getTime() - rebound) > 20 ) then -- bouton rotary ENTER anti rebond
	playTone(1200, 120,5) -- play tone
	rebound = getTime()
	
	if modif == 1 or modif == 4 then -- si entré sur nom de fichier ou sur item on lit le fichier
	affich = 1 --afficher graph
	debut = 0
	end
	
	
	
	modif = 0 -- revenir a mode choix item
	
	
	
	
	end	
end





if duree == 0 then  -- compter nb ligne et donc duree du fichier log

-- reset les curseur et item
 curs = 0  
 interval = -1


local file = io.open("/LOGS/" .. files[fich], "r")
	

		
	if file then
	   
		local buffer = ""  -- Buffer pour accumuler les caractères lus
	
		-- Position initiale du fichier
		local file_pos = 0

		local current_line = 1 -- ligne en cours

			io.seek(file, 0)  -- Déplacer le curseu