local rbx = require("@lune/roblox")
local O = require("./outils")
local Roue = require("../src/commun/Roue")
local CFrame, V, TOUR = rbx.CFrame, rbx.Vector3.new, 2 * math.pi

local essais = {}
local function essai(nom: string, f: () -> string?)
	table.insert(essais, { nom, f })
end

local function angleRoue(sim: any): number
	return Roue.angle(Roue.lire(O.carte(sim.serveur).Attractions.GrandeRoue:GetAttribute("Horaire")), sim.heure)
end
local function cabineDe(sim: any, nom: string): any
	local siege = O.siegeDe(sim.serveur, nom)
	return siege and siege.Parent
end
-- Avance d'un coup jusqu'à ce que la cabine de ce joueur soit arrêtée en haut depuis « depuis » secondes.
local function enHaut(sim: any, nom: string, depuis: number)
	local n = tonumber(cabineDe(sim, nom).Name:match("%d+")) :: number
	sim.avancer(1)
	local h = Roue.lire(O.carte(sim.serveur).Attractions.GrandeRoue:GetAttribute("Horaire"))
	assert(Roue.hauteur(n, h.arret) > 0.9999, "le prochain arrêt est pour elle")
	sim.heure = math.max(sim.heure, Roue.arrive(h) - 0.2)
	sim.avancer(0.2 + depuis)
end
-- Ce qu'on lit à bord : la question, et les boutons visibles.
local function question(client: any): string?
	for _, objet in client.joueur.PlayerGui.Fete:GetDescendants() do
		if objet:IsA("TextLabel") and O.visible(objet) then
			for _, q in Roue.QUESTIONS do
				if objet.Text:gsub("\n", " ") == q then
					return q
				end
			end
		end
	end
	return nil
end

essai("l'horaire : aucun à-coup, cinq secondes pile en haut pour chaque cabine occupée", function()
	local VITESSE = 360 / Roue.TOUR
	local arrets, pire = 0, 0
	for cas = 1, 20 do
		local occupees, h = {}, Roue.lire(nil)
		for n = 1, Roue.CABINES do
			occupees[n] = cas > 1 and (cas == 2 or math.random(3) == 1) -- vide, pleine, puis au hasard
		end
		local depart = 1766900000 + math.random() * 1000
		local avant, immobile, prochain, allure = nil, nil, depart, VITESSE
		for i = 0, 200 * 60 do
			local t = depart + i / 60
			if t >= prochain then
				prochain = t + 0.25
				if cas > 2 and math.random(20) == 1 then -- quelqu'un monte ou descend
					local n = math.random(Roue.CABINES)
					occupees[n] = not occupees[n]
				end
				local nouveau = Roue.suivant(h, t, occupees)
				if nouveau then
					local relu = Roue.lire(Roue.ecrire(nouveau))
					assert(relu.depart == nouveau.depart and relu.angle == nouveau.angle and relu.arret == nouveau.arret, "relu sans perte")
					-- Un appareil l'apprend jusqu'à 0,5 s plus tard : pendant ce temps, l'ancien horaire doit donner le même angle.
					for _, d in { 0, 0.25, 0.5 } do
						local ecart = (Roue.angle(relu, t + d) - Roue.angle(h, t + d) + 180) % 360 - 180
						pire = math.max(pire, math.abs(ecart))
					end
					h = relu
				end
			end
			local a = Roue.angle(h, t)
			local vitesse = avant and ((a - avant + 180) % 360 - 180) * 60 or VITESSE
			assert(vitesse > -1e-3 and vitesse < VITESSE + 1e-3, "jamais en arrière, jamais plus vite : " .. vitesse)
			assert(math.abs(vitesse - allure) < 1.6 * VITESSE / Roue.DOUCEUR / 60, "coup de frein : " .. math.abs(vitesse - allure))
			allure = vitesse
			if vitesse > 1e-3 then
				if immobile then
					local duree = t - immobile
					assert(math.abs(duree - Roue.PAUSE) < 0.2, "arrêt de " .. duree)
					arrets += 1
				end
				immobile = nil
			elseif not immobile then
				immobile = t
				local haut = 0
				for n = 1, Roue.CABINES do
					haut = math.max(haut, Roue.hauteur(n, a))
				end
				assert(haut > 1 - 1e-9, "une cabine est exactement au sommet")
			end
			avant = a
		end
		assert(cas > 1 or not h.arret, "vide, la roue ne s'arrête pas")
	end
	assert(pire < 1e-3, "l'angle saute de " .. pire)
	return `{arrets} arrêts, écart {string.format("%.7f", pire)}°`
end)

essai("un tour complet : cabines droites, sièges stables, vague douce, feu d'artifice à deux", function()
	local sim = O.nouveau()
	local ana, ben, clo = sim.arriver("Ana"), sim.arriver("Ben"), sim.arriver("Clo")
	local dan, eli = sim.arriver("Dan", { mouvementReduit = true }), sim.arriver("Eli")
	eli.camera.Focus = CFrame.new(0, 5, 128) -- à l'autre bout de la carte
	O.monterRoue(sim, "Ana")
	O.monterRoue(sim, "Ben")
	local cabine = O.siegeDe(sim.serveur, "Ana").Parent
	assert(cabine == O.siegeDe(sim.serveur, "Ben").Parent, "on est placé avec quelqu'un")
	for _, client in sim.clients do
		assert(sim.serveur.double(cabine, client):GetAttribute("Passagers") == 2, "chacun sait qu'ils sont deux")
	end

	local roueServeur = O.carte(sim.serveur).Attractions.GrandeRoue
	local centre = roueServeur.Centre.CFrame
	local ampoules = {}
	for _, objet in O.carte(clo).Attractions.GrandeRoue.Tourne:GetDescendants() do
		if objet.Name:match("^Ampoule") then
			table.insert(ampoules, { part = objet, cretes = 0, avant = O.luminance(objet.Color), monte = false })
		end
	end
	assert(#ampoules >= 12, "ampoules trouvées : " .. #ampoules)

	-- La caméra de Roblox passe à la priorité 200 : elle doit déjà voir la cabine à sa place de cette image.
	local vuParCamera
	ana.jeu:GetService("RunService"):BindToRenderStep("Camera", 200, function()
		vuParCamera = O.corps(ana, "Ana").Position
	end)

	local pireVitesse, pirePenche, pireSiege, pireEcart, pireLoin, vague = 0, 0, 0, 0, 0, math.huge
	local avant, image, arret, debutArret = {}, 0, 0, nil
	sim.avancer(0.1)
	local fin = sim.heure + 70
	local function verifier()
		image += 1
		assert((vuParCamera - O.corps(ana, "Ana").Position).Magnitude < 1e-4, "la caméra ne court pas après la cabine")
		local tour = centre * CFrame.Angles(0, 0, math.rad(angleRoue(sim))) * centre:Inverse()
		-- Le siège et son passager, vus par le passager et par un voisin
		for _, client in { ana, clo } do
			local p = O.corps(client, "Ana").Position
			pireVitesse = math.max(pireVitesse, avant[client] and (p - avant[client]).Magnitude / sim.pas or 0)
			avant[client] = p
			local siege = O.siegeDe(client, "Ana")
			pireSiege = math.max(pireSiege, (siege.CFrame:ToObjectSpace(O.corps(client, "Ana").CFrame).Position - V(0, 2, 0)).Magnitude)
		end
		-- L'arrêt, vu par un voisin : la cabine est pile en haut et plus rien ne tourne.
		local bras = O.carte(clo).Attractions.GrandeRoue.Cabines[cabine.Name].Pivot.Position - centre.Position
		if avant.bras and (bras - avant.bras).Magnitude < 1e-6 then
			assert(math.abs(bras.X) < 1e-3 and math.abs(bras.Y - Roue.RAYON) < 1e-3, "arrêt exactement en haut")
			arret += sim.pas
			debutArret = debutArret or sim.heure
		end
		avant.bras = bras
		if image % 4 == 0 then
			for _, k in roueServeur.Cabines:GetChildren() do
				local repos = k.Pivot.CFrame
				for _, client in { clo, dan, eli } do
					local vu = sim.serveur.double(k, client)
					local pivot = vu.Pivot.CFrame
					local ecart = (pivot.Position - tour * repos.Position).Magnitude
					local droite = (pivot * repos:Inverse()).RightVector
					local penche = math.abs(math.atan2(droite.Y, droite.X))
					for _, siege in k:GetDescendants() do
						if siege:IsA("Seat") then
							local place = repos:ToObjectSpace(siege.CFrame)
							local reel = pivot:ToObjectSpace(sim.serveur.double(siege, client).CFrame)
							assert((place.Position - reel.Position).Magnitude < 1e-3, "siège solidaire de sa cabine")
						end
					end
					if client == clo then
						pireEcart, pirePenche = math.max(pireEcart, ecart), math.max(pirePenche, penche)
					else
						assert(penche < 1e-3, "aucun balancement en réduit ou de loin")
						pireLoin = math.max(pireLoin, if client == eli then ecart else 0)
						assert(client == eli or ecart < 1e-3, "la roue tourne aussi en réduit")
					end
				end
			end
		end
		local mini, maxi = 1, 0
		for _, a in ampoules do
			local repos = clo.double(a.part, sim.serveur).Color
			assert(clo.double(a.part, dan).Color == repos and clo.double(a.part, eli).Color == repos, "ampoules fixes en réduit et de loin")
			local l = O.luminance(a.part.Color)
			if l < a.avant - 1e-6 and a.monte then
				a.cretes += 1
			end
			if math.abs(l - a.avant) > 1e-6 then
				a.monte = l > a.avant
			end
			a.avant, mini, maxi = l, math.min(mini, l), math.max(maxi, l)
		end
		vague = math.min(vague, maxi - mini)
	end
	-- Un téléphone moyen : 30 images par seconde, avec des ralentissements à 15.
	while sim.heure < fin do
		sim.pas = if math.random(10) == 1 then 1 / 15 else 1 / 30
		sim.avancer(sim.pas, verifier)
	end
	sim.pas = 1 / 30
	assert(math.abs(arret - Roue.PAUSE) < 0.15, "cinq secondes d'arrêt : " .. arret)
	assert(pireEcart < 1e-3, "rotation régulière : " .. pireEcart)
	assert(pirePenche > math.rad(2) and pirePenche < math.rad(3.01), "léger balancement : " .. math.deg(pirePenche))
	assert(pireVitesse < 3.6, "aucun saut d'une image à l'autre : " .. pireVitesse) -- la roue avance de 3,05 par seconde
	assert(pireSiege < 1e-3, "le joueur ne bouge pas dans son siège : " .. pireSiege)
	assert(pireLoin < 0.3, "de loin, la roue continue de tourner : " .. pireLoin)
	assert(vague > 0.3, "il y a toujours une crête et un creux : " .. vague)
	for _, a in ampoules do
		assert(a.cretes >= 22 and a.cretes <= 24, "un éclat toutes les 3 s : " .. a.cretes)
	end

	for _, client in { ana, ben, clo } do
		local vues = O.emissions(sim, client)
		assert(#vues == 5, "un seul feu d'artifice par tour : " .. #vues)
		local cotes = {}
		for i, vue in vues do
			assert(i == 1 or vue.heure - vues[i - 1].heure > 0.5, "gerbes espacées")
			cotes[vue.gerbe.Parent.Position.Z > 0] = true
		end
		assert(cotes[true] and cotes[false], "des gerbes des deux côtés : les passagers regardent où ils veulent")
		assert(math.abs(vues[1].heure - debutArret) < 0.15, "au moment où la cabine s'arrête en haut")
	end
	assert(#O.emissions(sim, dan) == 0 and #O.emissions(sim, eli) == 0, "rien en réduit ni de loin")

	-- Ben descend : seule, Ana n'a pas de feu d'artifice.
	sim.sauter("Ben")
	sim.avancer(80)
	assert(cabine:GetAttribute("Passagers") == 1 and #O.emissions(sim, clo) == 5, "pas de feu d'artifice tout seul")
	return `balancement {string.format("%.1f", math.deg(pirePenche))}°, {#ampoules} ampoules`
end)

essai("40 joueurs : tout le monde trouve une place, puis la roue est complète", function()
	local sim = O.nouveau()
	local clo = sim.arriver("Clo")
	for i = 1, 48 do
		sim.arriver("J" .. i, { fantome = true })
		O.monterRoue(sim, "J" .. i)
		assert(O.siegeDe(sim.serveur, "J" .. i), "place pour J" .. i)
	end
	for _, k in O.carte(clo).Attractions.GrandeRoue.Cabines:GetChildren() do
		assert(k:GetAttribute("Passagers") == 4, "quatre par cabine")
	end
	O.monterRoue(sim, "Clo")
	assert(O.dernierMessage(sim, "Clo"):match("complet"), "message quand c'est plein")
	O.monterRoue(sim, "Clo", "amis")
	assert(O.dernierMessage(sim, "Clo"):match("^Plus de cabine libre"), "et pour ses amis aussi")
	-- Toutes les cabines pleines : c'est le pire cas pour les éclats de lumière.
	sim.avancer(28)
	local vues = O.emissions(sim, clo)
	assert(#vues >= 9, "feux d'artifice : " .. #vues)
	for i = 2, #vues do
		assert(vues[i].heure - vues[i - 1].heure >= 0.36, "jamais plus de 3 éclats par seconde")
	end

	-- La seule place libre est celle que J5 vient de quitter : au pire, Roblox la lui refuse pendant 3 s.
	sim.sauter("J5")
	sim.avancer(0.5)
	O.monterRoue(sim, "J5")
	assert(O.dernierMessage(sim, "J5") == "Réessaie dans un instant.", O.dernierMessage(sim, "J5"))
	sim.avancer(3)
	O.monterRoue(sim, "J5")
	assert(O.siegeDe(sim.serveur, "J5") and O.dernierMessage(sim, "J5"):match("^Tu montes avec J6, J7 et J8."), O.dernierMessage(sim, "J5"))
	return `{#vues} gerbes en 28 s`
end)

essai("rencontrer quelqu'un : deux inconnus ensemble, la même question pour toute la cabine", function()
	local sim = O.nouveau()
	local ana, ben, clo = sim.arriver("Ana"), sim.arriver("Ben"), sim.arriver("Clo")
	sim.appuyer("Ana", O.invite(sim, "GrandeRoue"))
	sim.avancer(0.2)
	assert(not O.siegeDe(sim.serveur, "Ana"), "l'invite demande d'abord avec qui")
	local _, textes = O.fenetre(ana)
	assert(textes and textes["Grande roue"] and O.bouton(ana, "Avec mes amis") and O.bouton(ana, "Rencontrer quelqu'un"), "les deux choix")
	sim.toucher("Ana", O.bouton(ana, "Fermer"))
	assert(not O.fenetre(ana) and not O.siegeDe(sim.serveur, "Ana"), "fermer ne fait rien d'autre")

	O.monterRoue(sim, "Ana")
	assert(not O.fenetre(ana), "la fenêtre se ferme")
	local premiere = question(ana)
	assert(premiere and O.bouton(ana, "Autre question") and O.bouton(ana, "Descendre"), "question et boutons à bord")
	sim.avancer(4)
	O.monterRoue(sim, "Ben")
	assert(cabineDe(sim, "Ana") == cabineDe(sim, "Ben"), "Ben rejoint Ana")
	assert(question(ana) ~= premiere and question(ana) == question(ben), "nouveau passager, nouvelle question, la même pour les deux")
	assert(O.dernierMessage(sim, "Ana") == "Ben monte avec toi. Dis-lui bonjour !", O.dernierMessage(sim, "Ana"))
	assert(O.dernierMessage(sim, "Ben") == "Tu montes avec Ana. Dis bonjour !", O.dernierMessage(sim, "Ben"))
	assert(question(clo) == nil and not O.bouton(clo, "Autre question"), "rien sur l'écran de ceux qui sont au sol")

	-- N'importe quel passager change la question pour tous, au plus une fois toutes les 3 s, même en trichant.
	local avant = question(ana)
	O.envoyer(sim, "Ben", "RoueQuestion")
	sim.avancer(0.2)
	assert(question(ana) == avant, "trop tôt")
	sim.avancer(Roue.DELAI_QUESTION)
	sim.toucher("Ben", O.bouton(ben, "Autre question"))
	sim.avancer(0.2)
	local apres = question(ana)
	assert(apres ~= avant and apres == question(ben), "changée pour les deux")
	sim.avancer(Roue.DELAI_QUESTION)
	O.envoyer(sim, "Clo", "RoueQuestion") -- elle n'est pas dans la cabine
	sim.avancer(0.2)
	assert(question(ana) == apres, "un joueur au sol ne change rien")
	sim.materiel("Ana", "Gamepad") -- à la manette : la croix, à gauche
	sim.avancer(0.3)
	sim.entree("Ana", { KeyCode = rbx.Enum.KeyCode.DPadLeft })
	sim.avancer(0.2)
	assert(question(ana) ~= apres and question(ana) == question(ben), "à la manette aussi")

	-- Une cabine compte quatre places : le cinquième en ouvre une autre.
	O.monterRoue(sim, "Clo")
	for _, nom in { "Dan", "Eli" } do
		sim.arriver(nom, { fantome = true })
		O.monterRoue(sim, nom)
	end
	assert(cabineDe(sim, "Clo") == cabineDe(sim, "Ana") and cabineDe(sim, "Dan") == cabineDe(sim, "Ana"), "quatre ensemble")
	assert(cabineDe(sim, "Eli") ~= cabineDe(sim, "Ana"), "la cinquième ailleurs")
	return nil
end)

essai("avec mes amis : jamais avec un inconnu, même quand Roblox tarde ou tombe en panne", function()
	local sim = O.nouveau()
	sim.arriver("Ana", { id = 11 })
	sim.arriver("Ben", { id = 12, amis = { 11 } })
	sim.arriver("Clo", { id = 13 })
	sim.arriver("Dan", { id = 14 })
	O.monterRoue(sim, "Dan")
	O.monterRoue(sim, "Ana", "amis")
	assert(cabineDe(sim, "Ana") ~= cabineDe(sim, "Dan"), "pas chez un inconnu")
	assert(O.dernierMessage(sim, "Ana"):match("^Cabine réservée"), O.dernierMessage(sim, "Ana"))
	O.monterRoue(sim, "Clo", "amis")
	assert(cabineDe(sim, "Clo") ~= cabineDe(sim, "Ana") and cabineDe(sim, "Clo") ~= cabineDe(sim, "Dan"), "Clo n'est l'amie de personne")
	O.monterRoue(sim, "Ben", "amis")
	assert(cabineDe(sim, "Ben") == cabineDe(sim, "Ana"), "Ben retrouve Ana")

	-- La cabine d'Ana et Ben se vide : la réservation s'en va avec eux.
	local cabine = cabineDe(sim, "Ana")
	sim.sauter("Ana")
	sim.sauter("Ben")
	sim.avancer(5)
	for i = 1, 11 * 4 - 1 do -- de quoi remplir tout le reste, sauf la cabine de Clo
		sim.arriver("J" .. i, { fantome = true })
		O.monterRoue(sim, "J" .. i)
		assert(cabineDe(sim, "J" .. i) ~= cabineDe(sim, "Clo"), "personne chez Clo")
	end
	assert(cabine:GetAttribute("Passagers") == 4, "la cabine d'Ana ressert à des inconnus")
	O.monterRoue(sim, "Ana")
	assert(not cabineDe(sim, "Ana") and O.dernierMessage(sim, "Ana"):match("complet"), "plutôt « complet » que chez Clo")

	-- Panne : on monte seul, avec un mot d'explication.
	local sim2 = O.nouveau()
	sim2.amisEnPanne = true
	sim2.arriver("Ana", { id = 11 })
	sim2.arriver("Ben", { id = 12, amis = { 11 } })
	O.monterRoue(sim2, "Ana", "amis")
	O.monterRoue(sim2, "Ben", "amis")
	assert(cabineDe(sim2, "Ben") and cabineDe(sim2, "Ben") ~= cabineDe(sim2, "Ana"), "dans le doute, pas ensemble")
	assert(O.dernierMessage(sim2, "Ben"):match("^Roblox ne trouve pas"), O.dernierMessage(sim2, "Ben"))
	return nil
end)

essai("amis : tout peut arriver pendant que Roblox répond", function()
	local sim = O.nouveau()
	sim.arriver("Clo", { id = 13 })
	O.monterRoue(sim, "Clo", "amis") -- quelqu'un à bord : Roblox a une question à laquelle répondre
	local amis = { 11, 12, 14, 15 }
	for i, nom in { "Ana", "Ben", "Dan", "Eli" } do
		sim.arriver(nom, { id = amis[i], amis = amis })
	end
	sim.amisLatence = 0.5
	for i, nom in { "Ana", "Ben", "Dan", "Eli" } do -- presque ensemble, comme deux amis qui appuient l'un après l'autre
		O.corps(sim.clientDe[nom], nom).CFrame = O.carte(sim.serveur).Attractions.GrandeRoue.Quai.CFrame + V(3 * i - 7, 4, 0)
	end
	sim.avancer(0.2)
	for _, nom in { "Ana", "Ben", "Dan", "Eli" } do
		O.envoyer(sim, nom, "RoueChoix", "amis")
		sim.avancer(0.1)
	end
	sim.partir("Dan")
	sim.reapparaitre("Eli")
	sim.avancer(2)
	assert(cabineDe(sim, "Ana") and cabineDe(sim, "Ana") == cabineDe(sim, "Ben"), "deux amis qui montent en même temps sont ensemble")
	assert(cabineDe(sim, "Ana") ~= cabineDe(sim, "Clo"), "toujours pas chez Clo")
	assert(cabineDe(sim, "Ana"):GetAttribute("Passagers") == 2, "celui qui est parti ne garde pas de place")
	assert(not cabineDe(sim, "Eli"), "réapparu loin du quai pendant l'attente : il n'est pas happé")
	return nil
end)

essai("en haut : arrivée tardive, départ, mort, et on descend quand on veut", function()
	local sim = O.nouveau()
	sim.pas = 1 / 30
	local ana, ben = sim.arriver("Ana"), sim.arriver("Ben")
	sim.arriver("Eli")
	for _, nom in { "Ana", "Ben", "Eli" } do
		O.monterRoue(sim, nom)
	end
	local roue = O.carte(sim.serveur).Attractions.GrandeRoue
	local sommet = roue.Centre.Position + V(0, Roue.RAYON, 0)
	enHaut(sim, "Ana", 1)
	local clo = sim.arriver("Clo")
	sim.avancer(0.2)
	for _, client in { ana, ben, clo } do
		local vu = sim.serveur.double(cabineDe(sim, "Ana"), client).Pivot.Position
		assert((vu - sommet).Magnitude < 1e-3, "la même cabine arrêtée en haut sur tous les écrans, même celui qui arrive")
	end
	-- La vue : la caméra de Roblox reste libre, et rien de visible dans la roue ne la fait avancer d'un coup.
	assert(ana.camera.CameraType.Name == "Custom" and ana.joueur.CameraMaxZoomDistance >= 20, "caméra libre, zoom permis")
	for _, dossier in { roue.Tourne, roue.Cabines } do
		for _, p in dossier:GetDescendants() do
			assert(not p:IsA("BasePart") or not p.CanCollide, p.Name .. " bloquerait la vue")
		end
	end

	local cabine = cabineDe(sim, "Ana")
	sim.partir("Ben")
	ana.parCle["humanoid:Ana"].Health = 0
	sim.avancer(0.3)
	assert(not question(ana) and not O.bouton(ana, "Descendre"), "mort : plus rien à l'écran")
	sim.reapparaitre("Ana")
	sim.avancer(0.5)
	assert(cabine:GetAttribute("Passagers") == 1, "il ne reste qu'Eli")
	assert(not question(ana) and ana.camera.CameraType.Name == "Custom" and ana.camera.CameraSubject == ana.parCle["humanoid:Ana"], "Ana retrouve sa caméra")
	assert(O.marcher(sim, "Ana", O.corps(ana, "Ana").Position + V(4, 0, 0)), "et elle marche")

	-- Eli descend d'en haut avec le bouton, Clo avec la manette.
	O.monterRoue(sim, "Clo")
	for _, nom in { "Eli", "Clo" } do
		local client = sim.clientDe[nom]
		if nom == "Eli" then
			sim.toucher("Eli", O.bouton(client, "Descendre"))
		else
			sim.materiel("Clo", "Gamepad")
			sim.avancer(0.3)
			sim.entree("Clo", { KeyCode = rbx.Enum.KeyCode.DPadRight })
		end
		sim.avancer(1.5)
		assert((O.corps(sim.serveur, nom).Position - roue.Quai.Position).Magnitude < 9, nom .. " est sur le quai")
		assert(not O.siegeDe(sim.serveur, nom) and not question(client) and not O.bouton(client, "Descendre"), "écran rendu à " .. nom)
		assert(O.bouton(client, "Réglages"), "le menu est là")
	end
	return nil
end)

essai("de retour en bas : « Encore un tour ? »", function()
	for _, reponse in { "Encore un tour", "Descendre", "" } do
		local sim = O.nouveau()
		sim.pas = 1 / 20
		local ana = sim.arriver("Ana")
		O.monterRoue(sim, "Ana")
		local roue, n = O.carte(sim.serveur).Attractions.GrandeRoue, tonumber(cabineDe(sim, "Ana").Name:match("%d+")) :: number
		sim.avancer(5)
		assert(not O.bouton(ana, "Encore un tour"), "pas au départ")
		enHaut(sim, "Ana", 1)
		local hauteur
		for _ = 1, 60 do
			sim.avancer(1)
			hauteur = Roue.hauteur(n, angleRoue(sim))
			if O.bouton(ana, "Encore un tour") then
				break
			end
		end
		assert(O.bouton(ana, "Encore un tour") and hauteur < -0.85, "la question vient en bas : " .. hauteur)
		assert(not O.bouton(ana, "Autre question"), "pas deux rangées de boutons à la fois")
		if reponse ~= "" then
			sim.toucher("Ana", O.bouton(ana, reponse))
		end
		sim.avancer(if reponse == "" then 11 else 1.5)
		assert(not O.bouton(ana, "Encore un tour"), "la question s'en va")
		if reponse == "Descendre" then
			assert(not cabineDe(sim, "Ana") and (O.corps(ana, "Ana").Position - roue.Quai.Position).Magnitude < 9, "descendue au quai")
			sim.avancer(10)
			assert(not O.bouton(ana, "Autre question"), "les boutons ne reviennent pas")
		else
			assert(cabineDe(sim, "Ana") and O.bouton(ana, "Autre question") and question(ana), "le voyage continue")
			enHaut(sim, "Ana", 0.5) -- et la roue s'arrête encore pour elle
		end
	end
	return nil
end)

essai("messages truqués : refusés sans rien casser", function()
	local sim = O.nouveau()
	sim.arriver("Ana")
	local quai = O.carte(sim.serveur).Attractions.GrandeRoue.Quai
	O.corps(sim.clientDe.Ana, "Ana").CFrame = quai.CFrame + V(0, 4, 0)
	sim.avancer(0.2)
	for _, faux in { "vip", "", 0 / 0, 1, true, {}, { "amis" }, quai } do
		O.envoyer(sim, "Ana", "RoueChoix", faux)
		sim.avancer(0.6)
	end
	O.envoyer(sim, "Ana", "RoueChoix")
	O.envoyer(sim, "Ana", "RoueQuestion", {}, 0 / 0)
	sim.avancer(0.6)
	assert(not cabineDe(sim, "Ana"), "aucun faux choix ne fait monter")
	O.corps(sim.clientDe.Ana, "Ana").CFrame = quai.CFrame + V(Roue.DISTANCE_QUAI + 5, 4, 0)
	sim.avancer(0.3)
	O.envoyer(sim, "Ana", "RoueChoix", "rencontre")
	sim.avancer(0.6)
	assert(not cabineDe(sim, "Ana") and O.dernierMessage(sim, "Ana") == "Rapproche-toi du quai pour monter.", "pas de loin")
	O.monterRoue(sim, "Ana")
	local siege = O.siegeDe(sim.serveur, "Ana")
	for _ = 1, 40 do
		O.envoyer(sim, "Ana", "RoueChoix", "amis")
	end
	sim.avancer(1)
	assert(siege and O.siegeDe(sim.serveur, "Ana") == siege, "à bord, on ne change pas de cabine")
	return nil
end)

return essais
