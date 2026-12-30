-- Main telemetry script


-- This is the manager script
-- Here will be the added variables
-- Screen Manager
local shared = { }   
shared.screens = {
"/SCRIPTS/TELEMETRY/0-M1S.lua", -- screen 1 : intermediaire accueil 
  "/SCRIPTS/TELEMETRY/0-M11.lua", -- screen 2 : pilotage telem 1
  "/SCRIPTS/TELEMETRY/0-M2.lua", -- screen 3 : lap et log
  "/SCRIPTS/TELEMETRY/0-M3.lua", -- screen 4 : memory setup 
  "/SCRIPTS/TELEMETRY/0-M4S.lua", -- screen 5 : intermediaire config
  "/SCRIPTS/TELEMETRY/0-M4.lua", -- screen 6 : lap timer
  "/SCRIPTS/TELEMETRY/0-M5.lua", -- screen 7 : config 1
  "/SCRIPTS/TELEMETRY/0-M6.lua", -- screen 8 : config 2
  "/SCRIPTS/TELEMETRY/0-M7.lua", -- screen 9 : log viewer
  "/SCRIPTS/TELEMETRY/0-M8.lua", -- screen 10 : help 1
  "/SCRIPTS/TELEMETRY/0-M9.lua", -- screen 11 : help 2
  "/SCRIPTS/TELEMETRY/0-M12.lua", -- screen 12 : pilotage telem 2
  "/SCRIPTS/TELEMETRY/0-M13.lua", -- screen 13 : pilotage telem 3
  "/SCRIPTS/TELEMETRY/0-M71.lua", -- screen 14 : session gps
  "/SCRIPTS/TELEMETRY/0-M72.lua", -- screen 15 : channel
  "/SCRIPTS/TELEMETRY/0-M91.lua", --  screen 16 : notes
  "/SCRIPTS/TELEMETRY/0-M10.lua", --  screen 17 : model select
    "/SCRIPTS/TELEMETRY/0-M73.lua" --  screen 18 : reglage esc
}



-- variables:
local fich1 = "/SCRIPTS/TELEMETRY/" .. string.sub(model.getInfo().name,1,1) .. "-timr.txt"

local lap = 60000-- pour stocker tps tour
shared.num = -1 -- numero du tour
local lapold = 0 -- pour stocker ancien tps 
local stock = 0 -- variable stockage temps repetition enregistrement log SD card
local tim1 -- variable timer 1
local tim3 -- variable timer 3
local mini = 60000 -- tour mini
local mina = 0 -- 
local ses = 1 -- session lancer
local dire = -1 -- annonce tps tour
local diresec = -1 -- annonce tps secteur 1
local minisec = 60000 -- secteur 1 mini
local sc --  valeur  switch sc   de -1024 a 1024 

local slow = 0 -- viteses gaz

local capa = 0 -- en mA/h - variable capacité calculé
local tempM = 0 -- en °C - variable temperature MAX calculé
local tempM2 = 0 -- en °C - variable temperature MAX calculé
local voltM = 0 -- en mv - variable tension lipo MIN calculé  (utiliser getvalue avec  RXBt-  )
local courantM = 0  -- en mA - variable courant max
local dist = 0 -- distance
local oldls47 = -100 -- timer 2 en marche ou pas

local volt = 5000  -- en mv - variable tension lipo live
local Rvolt = 5000  -- en mv - variable tension lipo live
								  
local voltON  -- true si telem transmise 

local oldI13 = -100
local I13 = math.floor(getValue('input13')/10.24) -- valeur reglage vitesse gaz

local pop1 = 0 -- variable stockage temps pour popup
local dent
dent = model.getLogicalSwitch(7).v2 -- nb de dent pignon moteur stocké dans LS08
setTelemetryValue(0x0020, 0, 0, dent) -- note nombre de dent pour log



shared.latO = 24569865  -- latitude origine (ligne de départ position sauvegardé sur SD) decalage par rapport a lat 45°
shared.lonO = -5430172   -- longitude origine ecalage par rapport a lon 5°

shared.lat1 = 24569865  -- latitude secteeur 1 (ligne de départ position sauvegardé sur SD) decalage par rapport a lat 45°
shared.lon1 = -5430172   -- longitude secteur 1 ecalage par rapport a lon 5°

local lat = 0 -- latitude
local lon = 0 -- longitude

local lat1 = 0 -- latitude secteur 1
local lon1 = 0 -- longitude secteur 1

local gpsData  -- donnee GPS
local gpsDataON  -- true si telem transmise 

local tab = model.getCurve(4) -- COURBE var 5 (pour stockage variable potar)
local var = tab.y -- var[1]  utiliser pour stocker variable 

local sens = 0 -- sensor a ajouter a dist et Capa
setTelemetryValue(0x0021, 0, 0, 0) -- remettre fake sensor distance a 0
setTelemetryValue(0x0022, 0, 0, 0) -- remettre fake sensor capa a 0		
setTelemetryValue(0x0023, 0, 0, 10000) -- remettre fake sensor capa a   100 00cm			
setTelemetryValue(0x0025, 0, 0, 10000) -- remettre fake sensor capa a   100 00cm
		
setTelemetryValue(0x0024, 0, 0, 5000 ) -- maintien capteur live																	 

local prevValue = 0 -- pour detection timer 2 en marche
local lastChange = 0 -- pour detection timer 2 en marche

		
-- Alerte BEC (l'ESP32 envoie Bat = 99 quand le BEC de l'ESC est revenu a 6 V)
local becArme = true        -- Alerte BEC : pret a ouvrir 0-M73 au prochain front montant
local becSans99 = getTime() -- Alerte BEC : dernier instant sans 99
local becSans0 = getTime()  -- Alerte BEC : dernier instant sans "tout va bien"

-- Screen Manager
function shared.changeScreen(ecran)
  shared.current =  ecran

  local chunk = loadScript(shared.screens[shared.current])
  chunk(shared)
end


local function data6(x)   -- sauvegarde mise en forme 6 carac
    x = tostring(x)  -- convertir en string
    
    if #x < 6 then
        -- Ajouter des "x" devant pour compléter jusqu'à 6 caractères
        x = string.rep("x", 6 - #x) .. x
    elseif #x > 6 then
        -- Si la chaîne est trop longue, la tronquer à 6 caractères
        x = string.sub(x, 1, 6)
    end

    return x
end


local function decal(f) -- f= 1 forcer decalage    0= juste copie date


	

if (f==1) then -- si session forcage decaler
			for i = 89,0,-1 do -- parcourir les 90 sessions en commencant par 89

				  -- copier par bloc de 200 carac : sequence complete

					local file = io.open(fich1, "r") -- ouvrir fichier 0-log.txt en acces lecture
					local curs = io.seek(file,1 + i*200 ) --  positionner curseur dans fichier log
					local temp = io.read (file, 200) -- lire 
					io.close(file) -- fermer fichier log
					
					local file = io.open(fich1, "a") -- ouvrir fichier 0-log.txt en acces ecriture et en preservant son contenu
					local curs = io.seek(file, 1 + 200 + i*200) --  positionner curseur dans fichier log decaler a session suivante
					local ecri = io.write (file, temp) -- ecri  carac   dans fichier log
					io.close(file) -- fermer fichier log
				

			end
end



local file = io.open(fich1, "a") -- ouvrir fichier 0-log.txt en acces ecriture et en preservant son contenu

local curs = io.seek(file,1 ) --  positionner curseur debut log


local ecri = io.write (file, string.rep("x", 200) ) -- remplir de x carte sd session 200 carac

	
	local curs = io.seek(file,1 ) --  positionner curseur debut log
	local ecri = io.write (file, getDateTime().day ) -- jour
	local curs = io.seek(file,3 ) --  positionner curseur debut log
	local ecri = io.write (file, getDateTime().mon ) -- mois
	local curs = io.seek(file,5 ) --  positionner curseur debut log
	local ecri = io.write (file, getDateTime().hour ) -- huere
	local curs = io.seek(file,7 ) --  positionner curseur debut log
	local ecri = io.write (file, getDateTime().min ) -- min
	

io.close(file) -- fermer fichier log

end

local function form(x,y) -- y = valeur de division
x = tonumber(x)
		x = math.floor(x/y+0.5)  --  converti mV en centiV  (3200 devient 320)
		x = tostring(x)  -- convertir en string  
		
		if (#x==1) then -- nombre a 1 chiffre
			x = "xx" .. x  -- completer pour 3 carac 
			
			elseif (#x==2) then -- si = 2
			x = "x" .. x  -- completer pour 3 carac 
				
			elseif (#x>3) then -- si = 4 ou plus
			x = "999"   -- completer pour 3 carac
			
		end
		
		return x
end


-- AJOUT : remet les lignes de mixage CH11 / CH6 / CH12 a leur valeur d'origine au lancement
-- (au cas ou la radio a ete eteinte pendant une modification dans 0-M6 ou 0-M73)
local function mixOrigine(ch, offset) -- ch : 5 = channel 6, 10 = channel 11, 11 = channel 12
	if model.getMix(ch, 1).offset ~= offset then
		local tab = model.getMix(ch, 0) -- copier ligne 1
		tab.multiplex = 2 -- remplacer channel
		tab.offset = offset
		model.deleteMix(ch, 1) -- suppr ligne 2
		model.insertMix(ch, 1, tab) -- coller dans ligne 2
	end
end

local function init()

	mixOrigine(10, 100) -- AJOUT : channel 11 (en premier : stoppe une ecriture coeff / moyenne)
	mixOrigine(5, 40)  -- AJOUT : channel 6  (ESC en pilotage)
	mixOrigine(11, 90) -- AJOUT : channel 12

-- recup pos gps origine pour calcul distance gps avec ligne depart

local file = io.open(fich1, "r") -- ouvrir fichier 0-timr.txt en acces lecture
		local curs = io.seek(file,1) --  positionner curseur dans fichier log
		local preset = io.read (file, 2) -- lire 2 carac de  dans fichier log et asssigner
		
		preset = tostring(preset)  -- convertir en strings
		preset = string.gsub(preset,"x","")  -- enlever les xx 
			if (preset=="") then -- variable non assigné
				preset = "1"  -- mettre variable a a
			end
		preset = tonumber(preset) -- convertir en nombre
				
		local curs = io.seek(file, 10+40+90*(preset-1)) --  positionner curseur dans fichier pour lire lat GPS origine
		shared.latO = io.read (file, 10) -- lire 10 carac de  dans fichier et asssigner
		
		shared.latO = tostring(shared.latO)  -- convertir en strings
		shared.latO = string.gsub(shared.latO,"x","")  -- enlever les xx 
			if (shared.latO=="") then -- variable non assigné
				shared.latO = "24569865"  -- mettre variable a a
			end
		shared.latO = tonumber(shared.latO) -- convertir en nombre ASSIGNER LATITUDE ORIGINE
		
		
		
		local curs = io.seek(file, 10+50+90*(preset-1)) --  positionner curseur dans fichier pour lire lon GPS origine
		shared.lonO = io.read (file, 10) -- lire 10 carac de  dans fichier et asssigner
		
		shared.lonO = tostring(shared.lonO)  -- convertir en strings
		shared.lonO = string.gsub(shared.lonO,"x","")  -- enlever les xx 
			if (shared.lonO=="") then -- variable non assigné
				shared.lonO = "-5430172"  -- mettre variable a a
			end
		shared.lonO = tonumber(shared.lonO) -- convertir en nombre ASSIGNER LONGITUDE ORIGINE
		
		
		local curs = io.seek(file, 10+60+90*(preset-1)) --  positionner curseur dans fichier pour lire lat GPS origine
		shared.lat1 = io.read (file, 10) -- lire 10 carac de  dans fichier et asssigner
		
		shared.lat1 = tostring(shared.lat1)  -- convertir en strings
		shared.lat1 = string.gsub(shared.lat1,"x","")  -- enlever les xx 
			if (shared.lat1=="") then -- variable non assigné
				shared.lat1 = "24569865"  -- mettre variable a a
			end
		shared.lat1 = tonumber(shared.lat1) -- convertir en nombre ASSIGNER LATITUDE secteur 1
		
		
		
		local curs = io.seek(file, 10+70+90*(preset-1)) --  positionner curseur dans fichier pour lire lon GPS origine
		shared.lon1 = io.read (file, 10) -- lire 10 carac de  dans fichier et asssigner
		
		shared.lon1 = tostring(shared.lon1)  -- convertir en strings
		shared.lon1 = string.gsub(shared.lon1,"x","")  -- enlever les xx 
			if (shared.lon1=="") then -- variable non assigné
				shared.lon1 = "-5430172"  -- mettre variable a a
			end
		shared.lon1 = tonumber(shared.lon1) -- convertir en nombre ASSIGNER LONGITUDE secteur 1
		
		
io.close(file) -- fermer fichier timr




fich1 = "/SCRIPTS/TELEMETRY/" .. string.sub(model.getInfo().name,1,1) .. "-log.txt"

-- verif si session pas vide (avec tps session pas vide sinon ne decale pas
	local file = io.open(fich1, "r") -- ouvrir fichier 0-log.txt en acces lecture
		local curs = io.seek(file,9) --  positionner curseur dans fichier log
		local li = io.read (file, 4) -- lire 4 carac de  dans fichier log et asssigner
		io.close(file) -- fermer fichier log

		li = tostring(li)  -- convertir en string	
		li = string.gsub(li,"x","")  -- enlever les xx 
		if (li=="") then -- variable non assigné
			li = "0"  -- mettre variable a zero
		end
		li = tonumber(li) -- convertir en nombre
		
if li > 15 then -- si supérieur a 15 sec
 decal(1) -- on decale les entrées de la carte sd
 else
 decal(0) -- on recopie par dessus  la carte sd
end








shared.strt = 0 -- init telco menu 1S
shared.ls13 = model.getLogicalSwitch(12).v2 -- recup tps lap mini
shared.bip = model.getLogicalSwitch(12).duration -- bip tps mini activation si = 5
shared.pop = 2

  shared.current = 1
  shared.changeScreen(1)
end



local function run(event)
  shared.run(event)
end



-- Alerte BEC : ouvre la page 0-M73 sur front montant de l'alerte
local function alerteBec()
	if shared.current == 8 then -- Alerte BEC : page CONFIGURATION, Bat y contient coeff / moyenne
		becSans99 = getTime()
		becSans0 = getTime()
		return
	end

	mixOrigine(10, 100) -- Alerte BEC : hors CONFIGURATION, CH11 revient a l'origine (Bat n'est plus un coeff)

	local bat, actuel = getSourceValue('Bat')
	if bat ~= 99 or not actuel then becSans99 = getTime() end
	-- rearmement seulement apres 3 s de Bat = 0 en pilotage (pas sur une coupure ou un reset ESP32)
	if bat ~= 0 or not actuel or model.getMix(5, 1).offset ~= 40 then becSans0 = getTime() end
	if getTime() - becSans0 > 300 then becArme = true end

	-- jamais depuis M1S (screen 1) : on y reste tant que potars / SA ne sont pas bons
	if becArme and shared.current ~= 1 and getTime() - becSans99 > 100 then
		becArme = false
		if shared.current ~= 18 then -- deja sur 0-M73 : ne pas la recharger
			playTone(900, 400, 20) -- Alerte BEC
			shared.changeScreen(18)
		end
	end
end


local function background()

	
-- ========== RECUP VALEUR SENSOR ==========
tim3 = model.getTimer(2).value -- recup valeur timer 3 pour reset
-- pour temps tour
sc = getValue('input14') -- valeur switch sc entree 14


	if (tim3>3) then 
	
		ses =0
				
	end
	
	if (tim3<2 and ses ==0) then -- variable timer 3 a 0 (ce qui veut dire debut de SESSION 
		 lap = 60000-- pour stocker tps tour
		 shared.num = -1 -- numero du tour
		 lapold = 0 -- pour stocker ancien tps 
		 mini = 60000 -- tour mini
		 minisec = 60000 -- secteur 1 mini
		 mina = 0 -- 
		diresec = -1 -- reset secteur 1
		
		
		-- reset les sensor telemetrie =   
		
		model.resetSensor(10) -- sensor 11 -- Lipo   0x0024
		setTelemetryValue(0x0024, 0, 0, 5000 ) -- maintien capteur live Lipo -- affecte 5000 pour faire clignoter telco
		
		model.resetSensor(11) -- sensor 12 -- Curr
		model.resetSensor(12) -- sensor 13 -- Temp
		model.resetSensor(13) -- Bat
	
		model.resetSensor(16) -- GPS
		model.resetSensor(17) -- Rpm
		model.resetSensor(18) -- Tmp2

		model.resetSensor(20) -- dist
		model.resetSensor(21) -- Capa
		model.resetSensor(22) -- disL
		model.resetSensor(23) -- CapL
		setTelemetryValue(0x0021, 0, 0, 0) -- remettre fake sensor distance a 0
		setTelemetryValue(0x0022, 0, 0, 0) -- remettre fake sensor capa a 0
	
		ses =1
		decal(1) -- on decale les entrées de la carte sd
		
		shared.pop = 1 -- variable partagé -- variable pour afficher popup
		pop1 = getTime()
		
	end


-- pour reset des lap quand reset timer 2
if getValue('ls47') < 0 and oldls47 > 0 then -- si timer 2 pas enclenché et avant était enclenché
 -- reset de toutes les valeurs tours :
 lap = 60000-- pour stocker tps tour
		 shared.num = -1 -- numero du tour
		 lapold = 0 -- pour stocker ancien tps 
		 mini = 60000 -- tour mini
		 minisec = 60000 -- secteur 1 mini
		 mina = 0 
		 dire = -1 -- ne pas dire lap
		diresec = -1 -- reset secteur 1
		
-- ecriture sd pour vides les laps :
local file = io.open(fich1, "a") -- ouvrir fichier 0-log.txt en acces ecriture et en preservant son contenu

-- lap :
local curs = io.seek(file, 33) --  positionner curseur dans fichier log


local ecri = io.write (file, string.rep("x", 138)) -- tps de roulage - ecri 138 carac x pour vider les laps


io.close(file) -- fermer  fichier log


		
end



-- pour reset des lap quand demarre timer 2
if getValue('ls47') > 0 and oldls47 < 0 then -- si timer 2  enclenché et avant était pas enclenché
 -- reset de toutes les valeurs tours :
 lap = 60000-- pour stocker tps tour
		 shared.num = 0 -- numero du tour
		 lapold = getTime() -- pour stocker ancien tps 
		 mini = 60000 -- tour mini
		 minisec = 60000 -- secteur 1 mini
		 dire = -1 -- ne pas dire lap
		 mina = 0 
		diresec = 0 
		
-- ecriture sd pour vides les laps :
local file = io.open(fich1, "a") -- ouvrir fichier 0-log.txt en acces ecriture et en preservant son contenu

-- lap :
local curs = io.seek(file, 33) --  positionner curseur dans fichier log


local ecri = io.write (file, string.rep("x", 138)) -- tps de roulage - ecri 138 carac x pour vider les laps


io.close(file) -- fermer  fichier log


		
end





oldls47 =  getValue('ls47') -- assigne old valeur


	
-- faire demarrer premier tour pas avant 2eme passage ligne depart si appui long sur SD

	local t = model.getTimer(1) -- timer 2
		
	-- valeur actuelle du timer 2
		if t.value ~= prevValue then
			lastChange = getTime()  -- tps changement valeur timer
			prevValue = t.value
		 end

		if getValue('ls47') > 0 and  getTime() - lastChange > 200  then -- si timer 2 enclenché (ls47) et pas encore démarré (getTime() - lastChange > 2 s ) et tour 0
		lapold = getTime() -- remettre au tps actuel laphold afin de bloquer j'usqu au moment ou timer 2 en marche (premier appui gaz apres appui long sur SD)
		end
	
	
	
-- pour temps tour :

if ( sc > 1 or (getValue('ls13') > 0 and shared.num>-1) ) and  ( (getTime() - lapold) > shared.ls13 * 100 )  then -- si appui bouton tps tour et superieur a  (model.getLogicalSwitch(12).v2)  lap mini stocké dans Ls13 seconde depuis dernier appui ou automatique avec ls13

lap = getTime() - lapold -- assigner tps tour
dire = lap
diresec = 0 -- activer detection secteur 1
mina= 1
lapold = getTime()

		if (shared.num>-1) then -- si pas premier tour
		
			if (lap<mini) then
		mini = lap
		playTone(1200, 400,20,0,2) -- play tone meilleur tour
		else
		playTone(2000, 150,20) -- play tone aigu
		end
		

	

		-- copie lap sur carte sd :

				if (shared.num<23) then -- si tour sup a 23 on nenregistre plus sur sd

					-- formater lap :
						lap = string.format("%06d", lap)
						lap = string.gsub(lap, "^0", "x")

					local file = io.open(fich1, "a") -- ouvrir fichier 0-log.txt en acces ecriture et en preservant son contenu


					-- lap :
						local curs = io.seek(file, 33+shared.num*6) --  positionner curseur dans fichier log
						local ecri = io.write (file, lap) -- tps de roulage - ecri 6 carac de lap dans fichier log


					io.close(file) -- fermer  fichier log

				end
				
		else  -- si premier  tour debut
		playTone(2000, 150,20) -- play tone aigu
		dire = 0

		end

shared.num = shared.num+1-- ajoute 1 au shared.num de tour
end


-- pour temps secteur :

if (  ( diresec == 0 ) and ( getValue('ls38') > 0 and shared.num>-1) )   then -- si detection distance gps par rapport au point secteur 1 (ls38) est ON   AND  si passage ligne tour effectué

diresec = getTime() - lapold -- assigner tps secteur 1 depuis ligne depart tour precedent

	if diresec < minisec then -- si on est en avance sur le tps secteur mini 
		if shared.num>1 then -- si pas premier ni 2eme tour
		playFile("/SCRIPTS/TELEMETRY/sect.wav") -- annonce secteur
		playFile("/SCRIPTS/TELEMETRY/moins.wav") -- annonce moins
		playNumber(math.floor(-(diresec-minisec)/10),0, PREC1)  -- lire nombre avec 1 decimale si 123 il lit 12.3
		end
	minisec = diresec -- assigner le secteur mini
	else -- si on est en retard sur le tps secteur mini 
		if shared.num>1 then -- si pas premier ni 2eme tour
		playFile("/SCRIPTS/TELEMETRY/sect.wav") -- annonce secteur
		playFile("/SCRIPTS/TELEMETRY/plus.wav") -- annonce plus
		playNumber(math.floor((diresec-minisec)/10),0, PREC1)  -- lire nombre avec 1 decimale si 123 il lit 12.3
		end
	end

diresec = -1 -- desactiver detection secteur jusqua prochain passage ligne depart
end


-- faire bipper au moment meilleur tour et annonce tour avec retard
if (shared.num>-1) then 
		

		if (getTime()> (lapold + mini) and mina==1) then
		
		if shared.bip == 5 then -- si bip alert best lap activé
			playTone(900, 350,20) -- play tone grave
		end
		
		mina = 0
		end
		
		if dire ~= -1 and (getTime() - lapold) > 250 then -- apres 2.5 sec
			if dire == 0 and (sc > 0 or getValue('ls47') > 0 or getValue('ls42') > 0  )then -- si tour 0 and (bouton SD enfoncé ou timer 2 enclenché)
			dire = -1 -- ne rien dire
			else
			playFile("/SCRIPTS/TELEMETRY/tour.wav") -- annonce tour
			playNumber(math.floor(dire/10),0, PREC1)  -- lire nombre avec 1 decimale si 123 il lit 12.3
			
			dire = -1
			end
			
		end
end

-- fin tps tour
	
	
	
	
-- Recup position GPS	
		gpsData, gpsDataON = getSourceValue('GPS') 
			
if 	gpsData == nil or gpsData == "" or gpsDataON == false then	-- verif si valeur gps
	lat = 0
	lon = 0
	
	else
				
	-- Conversion en int avant addition (très important)
	lat = math.floor(gpsData.lat * 10000000 )
	lon = math.floor(gpsData.lon * 10000000 ) -- en degré * 10e7    exemple: 458956321 correspond a 45.8956321 degré
	
end
	
	
	
	
	-- stokage valeur carte SD
if (getTime()> (5*100+ stock) ) then -- A FAIRE TOUTE LES :    5*100 x 10ms = 5s
			





dent = model.getLogicalSwitch(7).v2 -- nb de dent pignon moteur stocké dans LS08
setTelemetryValue(0x0020, 0, 0, dent) -- note nombre de dent pour log
	
	-- ======== FORMATAGE VALEUR SENSOR ==============
	
		-- tps de roulage :
		
		tim1 = model.getTimer(0).value -- recup valeur timer 1 pour tps de roulage - en seconde
		
		if (tim1==nil) then -- variable non assigné 
		tim1 = "0"  -- mettre variable a zero
		end
		
		tim1 = string.format("%04d", tim1) -- formater 4 carac
		tim1 = string.gsub(tim1, "^0", "x")
		
	
			
-- capteur en live recu recepteur CRSF

voltM = getSourceValue('Lipo-')  -- tension: recup valeur de sensor CRSF : tension mini
tempM = getSourceValue('Temp+')  -- temperature maxi : HACKED recup valeur de sensor CRSF : capacité
tempM2 = getSourceValue('Tmp2+')  -- temperature maxi : HACKED recup valeur de sensor CRSF : heading
capa = getSourceValue('Capa+')  -- capacité : custom sensor Cap de EdgeTX: valeur capacité avec consumpt de Curr
dist = getSourceValue('dist+')  -- distance sur 2 chiffre
volt = getSourceValue('Lipo') -- en mv - variable tension lipo live
																	 
courantM  = getSourceValue('Curr+') -- en ma - variable courant maximum


	------------- tension live lipo -------------
		if (volt==nil) then -- variable non assigné 
		volt = 0  -- mettre variable a zero
		end
		volt = form(volt,10)


	------------- tension mini lipo -------------
		if (voltM==nil) then -- variable non assigné 
		voltM = 0  -- mettre variable a zero
		end
		voltM = form(voltM,10)


------------- temperature max -------------
		
		if (tempM==nil) then -- variable non assigné 
		tempM = 0  -- mettre variable a zero
		end
		tempM = form(tempM,1)

		if (tempM2==nil) then -- variable non assigné 
		tempM2 = 0  -- mettre variable a zero
		end
		tempM2 = form(tempM2,1)

	------------- capacité conso -------------
		if (capa==nil) then -- variable non assigné 
		capa = 0  -- mettre variable a zero
		end
		capa = form(capa,10) -- en centiAh
		
	------------- courant max -------------
		if (courantM==nil) then -- variable non assigné 
		courantM = 0  -- mettre variable a zero
		end
	courantM = form(courantM,1000)

	------------- distance -------------
		if (dist==nil) then -- variable non assigné 
		dist = 0  -- mettre variable a zero
		end
		
		dist=math.floor(dist*dent*1/2) -- convertir en prenant nb de dent
		dist = form(dist,1) -- en dizaine de m
		
		
	-- ====================================	
		
		
	local file = io.open(fich1, "a") -- ouvrir fichier 0-log.txt en acces ecriture et en preservant son contenu

	-- ======== ECRITURE SD ==============
	
	-- tps roulage :
		local curs = io.seek(file, 9) --  positionner curseur dans fichier log
		local ecri = io.write (file, tim1) -- tps de roulage - ecri 4 carac de tim1 dans fichier log
		
	-- tension lipo mini :
		local curs = io.seek(file, 13) --  positionner curseur dans fichier log
		local ecri = io.write (file, voltM) -- ecri 3 carac dans fichier log


	-- alerte tension mini  :
		local curs = io.seek(file, 185) --  positionner curseur dans fichier log
		
		if getValue('ls31')>0 then -- si alerte a eu lieu durant session
			local ecri = io.write (file, "1") -- ecri 1 carac dans fichier log
		else
			local ecri = io.write (file, "0") -- ecri 1 carac dans fichier log
		end
		

-- temperature max :
		local curs = io.seek(file, 19) --  positionner curseur dans fichier log
		local ecri = io.write (file, tempM) -- ecri 3 carac dans fichier log
		
-- temperature max :
		local curs = io.seek(file, 180) --  positionner curseur dans fichier log
		local ecri = io.write (file, tempM2) -- ecri 3 carac dans fichier log

-- capacité conso :
		local curs = io.seek(file, 16) --  positionner curseur dans fichier log
		local ecri = io.write (file, capa) -- ecri 3 carac dans fichier log

	-- tension lipo live :
		if voltON == true then
		
			if tonumber(volt) < 490 then -- si tension inf a 4.9v sauvegarder, sinon non car on est en phase allumage ou autre plantage watchdog
				local curs = io.seek(file, 22) --  positionner curseur dans fichier log
				local ecri = io.write (file, volt) -- ecri 3 carac dans fichier log
			end
		end

-- distance :
		local curs = io.seek(file, 28) --  positionner curseur dans fichier log
		local ecri = io.write (file, dist) -- ecri 3 carac dans fichier log
		
	-- courant max :
		local curs = io.seek(file, 25) --  positionner curseur dans fichier log
		local ecri = io.write (file, courantM) -- ecri 3 carac dans fichier log

-- GPS
		if lat ~= 0 then -- Si GPS a un fix
			local curs = io.seek(file, 186) --  positionner curseur dans fichier log
			-- latitude a 10e-5  ( precison de 1.11m ) :
			local ecri = io.write (file, data6(math.floor(lat/100)) ) -- ecri 6 carac dans fichier log
			local curs = io.seek(file, 192) --  positionner curseur dans fichier log
			-- longitude  a 10e-5  ( precison de 0.7 m ) :
			local ecri = io.write (file, data6(math.floor(lon/100)) ) -- ecri 6 carac dans fichier log
		end


	-- ========================================


	io.close(file) -- fermer fichier log

	
	
	
-- sauvegarde valeur potar	
if shared.pop < 2 then -- si PAS premier lancement


 tab = model.getCurve(4) -- COURBE var 5 (pour stockage variable potar)
 var = tab.y -- var[1]  utiliser pour stocker variable 




	 var[1] = math.floor(getValue('input4')/10.24+0.5) -- valeur potar P1
	 var[2] = math.floor(getValue('input5')/10.24+0.5) -- valeur potar P2
	 tab.y = var
	 model.setCurve(4,tab)  -- sauvegarde valeur dans courbe 5
	
end

		
		
	
stock =  getTime() -- init tps
end






-- Gestion des capa et dist Si ESP32 a Planté et Reset
if getSourceValue('disL') == 0 and getSourceValue('CapL') == 0 then

	sens = getSourceValue('dist+')
	setTelemetryValue(0x0021, 0, 0, sens ) -- remettre fake sensor distance a ancienne valeur afin de lajouter a disL (live)
	
	sens = getSourceValue('Capa+')
	setTelemetryValue(0x0022, 0, 0, sens ) -- remettre fake sensor capa a ancienne valeur afin de lajouter a CapL (live)
	
end


-- remet la meme valeur dans sensor afin de les conserver actif (avec asterisque)
sens = getSourceValue('disF') 
setTelemetryValue(0x0021, 0, 0, sens )
sens = getSourceValue('CapF')
setTelemetryValue(0x0022, 0, 0, sens )
	

-- assigne valeur sensor lipo en evitant les fausses valeurs

Rvolt , voltON = getSourceValue('Rlip') -- en mv  variable telem volt active	

if not Rvolt or not voltON then -- si capteur transmet pas
setTelemetryValue(0x0024, 0, 0, 5000 ) -- maintien capteur live-- affecte 5000 pour faire clignoter telco

else -- si transmet 
	 
	if Rvolt > 1000 then -- verif tension transmise > 0
	setTelemetryValue(0x0024, 0, 0, Rvolt ) -- maintien capteur live
	else -- si tension transmise 0 c'est que ESP32 a planté et ne transmet plus csrf ?
	setTelemetryValue(0x0024, 0, 0, 5000 ) -- maintien capteur live-- affecte 5000 pour faire clignoter telco
	end
end


	
	
	
	

	
	
-- calcul distance avec position GPS sauvegardé (position origine)	
	
		-- pour le secteur 1 soustraction pour distance , on fera la racine ensuite
	   lon1 = (lon - shared.lon1)  * 67 // 100 -- coeff car difference entre latitude et longitude degré sur terre
	   lat1 = (lat - shared.lat1)
	
	-- soustraction pour distance , on fera la racine ensuite
	   lon = (lon - shared.lonO)  * 67 // 100 -- coeff car difference entre latitude et longitude degré sur terre
	   lat = (lat - shared.latO)

	lat1 = math.floor((( math.max(math.abs(lat1), math.abs(lon1)) + math.min(math.abs(lat1), math.abs(lon1)) ) //2 )*111/100 )-- approximation de la distance sans utiliser pythagore et conversion en cm pour secteur 1

		
	lat = math.floor((( math.max(math.abs(lat), math.abs(lon)) + math.min(math.abs(lat), math.abs(lon)) ) //2 )*111/100 )-- approximation de la distance sans utiliser pythagore et conversion en cm

		
setTelemetryValue(0x0023, 0, 0, lat ) -- assigne distance en cm dans sensor lapD pour origine GPS
	
setTelemetryValue(0x0025, 0, 0, lat1 ) -- assigne distance en cm dans sensor secD pour secteur 1	
	
	
	
-- différentes Vitesses des GAZ gerer avec Input13 G2
I13 = math.floor(getValue('input13')/10.24)

if I13 ~= oldI13 then -- si réglage valeur Input 13 G2 vitesse gaz a changé
	
	if I13 < 5 then -- vitesse instant donc rien faire
	slow = 0
	elseif I13 < 15 then
	slow = 8
	elseif I13 < 25 then
	slow = 20
	elseif I13 < 35 then
	slow = 33
	elseif I13 < 45 then
	slow = 48
	elseif I13 < 55 then
	slow = 65
	elseif I13 < 65 then
	slow = 84
	elseif I13 < 75 then
	slow = 104
	elseif I13 < 85 then
	slow = 125
	elseif I13 < 95 then
	slow = 147
	elseif I13 > 94 then
	slow = 170
end
	
	
model.deleteMix(26, 1) -- suppr ligne 2 de channel 27
local tab = model.getMix(26, 0) -- copier ligne 1
tab.speedUp = slow -- modif time de ligne copier
tab.multiplex = 2 -- remplacer channel
model.insertMix(26, 1, tab) -- copier une ligne de mix et la coller dans ligne 2

oldI13 = I13 -- assigne nouvelle valeur viteses gaz
end

	
	
	



-- pour vérif potar pas bougé :
if shared.strt == 0 then -- si premier lancement

	if var[1] > getValue('input4')/10.24 +1.5 or var[1] < getValue('input4')/10.24 -1.5 or var[2] > getValue('input5')/10.24 +1.5 or var[2] < getValue('input5')/10.24 -1.5 or getValue('sa') ~= 0 then -- si potar P1 déregler de pluss de 2
	shared.pop = 5+var[1]*10 + var[2]*10000 -- afficher popup potar bougé
	else
		shared.pop = 0
	end
	
	else -- si pas premier lancement
	
		
		-- pour popup new session 
		if (pop1< getTime() - 200) then -- si delai popup 2 sec
		shared.pop = 0
		end
	
end
	
	
	alerteBec() -- Alerte BEC
end

return { run = run, init = init, background = background}
