local rbx = require("@lune/roblox")
local O = require("./outils")
local Regles = require("../src/commun/Carrousel")
local CFrame, V, TOUR = rbx.CFrame, rbx.Vector3.new, 2 * math.pi
local N = #Regles.CHEVAUX

local essais = {}
local function essai(nom: string, f: () -> string?)
	table.insert(essais, { nom, f })
end

-- Aides ---------------------------------------------------------------------------------------------------------

local function manege(monde: any): any
	return O.carte(monde).Attractions.Carrousel
end
local function siege(monde: any, i: number): any
	return manege(monde).Cabines["Cheval" .. i]:FindFirstChildOfClass("Seat")
end
-- Avance l'horloge d'un coup jusqu'à cette seconde du tour, puis joue quelques images.
local function aller(sim: any, seconde: number)
	sim.heure += (seconde - Regles.depuis(sim.heure)) % Regles.DUREE
	sim.avancer(0.1)
end
-- Va jusqu'à cet écart (en secondes) avec le prochain anneau n ; la dernière seconde est jouée image par image.
local function viser(sim: any, n: number, ecart: number)
	local fin = sim.heure + (Regles.PREMIER + (n - 1) * Regles.ECART + ecart - Regles.depuis(sim.heure)) % Regles.DUREE
	sim.heure = math.max(sim.heure, fin - 1)
	while sim.heure < fin do
		sim.avancer(sim.pas)
	end
end
local function envoyer(monde: any, ...)
	monde.jeu:GetService("ReplicatedStorage").Reseau.Action:FireServer(...)
end
local function pres(sim: any, nom: string)
	O.corps(sim.clientDe[nom], nom).CFrame = manege(sim.serveur).Quai.CFrame + V(0, 4, 0)
	sim.avancer(0.1)
end
-- Fait monter le joueur sur ce cheval, comme le ferait la fenêtre.
local function monter(sim: any, nom: string, cheval: number)
	pres(sim, nom)
	envoyer(sim.clientDe[nom], "CarrouselMonter", cheval)
	sim.avancer(0.4)
	assert(O.donner(sim, nom, "CarrouselCheval") == cheval, `{nom} est sur le cheval {cheval}`)
end
local function dernier(sim: any, nom: string): string?
	for i = #sim.messages, 1, -1 do
		if sim.messages[i].joueur == nom and sim.messages[i].texte ~= "CarrouselChoix" then
			return sim.messages[i].texte
		end
	end
	return nil
end
local function lit(client: any, texte: string): boolean -- quelque part sur son écran
	for contenu, objet in O.menu(client) do
		if contenu:find(texte, 1, true) and O.visible(objet) then
			return true
		end
	end
	return false
end
local function poses(sim: any, nom: string): number
	local t = 0
	for _, objet in sim.serveur.parCle["humanoid:" .. nom]:GetChildren() do
		t += if objet:IsA("IKControl") then 1 else 0
	end
	return t
end

-- 1. Les règles, sans Roblox ------------------------------------------------------------------------------------

essai("règles : 60 s de tour, 10 s d'arrêt, départ et arrivée doux, chevaux décalés", function()
	assert(Regles.DUREE == 70 and Regles.TOUR == 60 and Regles.ARRET == 10)
	for _, heure in { 0, 60, 64.9, 69.999 } do -- toujours arrêté au même endroit, chevaux compris
		assert(math.abs(Regles.angle(heure) % TOUR) < 1e-9 or math.abs(Regles.angle(heure) % TOUR - TOUR) < 1e-9, "arrêté pile")
		assert(math.abs(Regles.hauteur(3, heure) - Regles.hauteur(3, 0)) < 1e-9)
	end
	assert(Regles.angle(59.9) < Regles.PISTES * TOUR, "à 59,9 s il roule encore")
	local debut = 70 * 25241428 + 65 -- à l'arrêt, avec une vraie heure de serveur
	local pas, avant, vitesse, maxi = 1 / 60, Regles.angle(debut), 0, 0
	for i = 1, 70 * 60 do -- un tour complet, à cheval sur deux départs
		local angle = Regles.angle(debut + i * pas)
		local v = (angle - avant) / pas
		if v >= 0 then -- à la remise à zéro du compteur, l'angle repart de 0 : c'est le même endroit
			assert(math.abs(v - vitesse) < 0.004, `pas d'à-coup : {v - vitesse}`)
			vitesse = v
		end
		maxi = math.max(maxi, v)
		avant = angle
	end
	assert(maxi < TOUR / 18, "un tour de piste prend au moins 18 s")

	for i = 1, N do
		local voisin, contraire, haut, bas = i % N + 1, 0, 0, 0
		for k = 0, 599 do
			local t = 10 + k / 10
			local h, autre = Regles.hauteur(i, t), Regles.hauteur(voisin, t)
			contraire += h * autre
			haut, bas = math.max(haut, h), math.min(bas, h)
		end
		assert(contraire < -100, `{i} et {voisin} montent quand l'autre descend`)
		assert(math.abs(haut - 0.9) < 0.01 and math.abs(bas + 0.9) < 0.01, "0,9 stud en haut et en bas")
	end
	return nil
end)

essai("règles : anneaux, jugement, ensemble, lumière", function()
	local vus, d = {}, 70 * 1000
	for n = 1, 6 do
		local numero, ecart = Regles.anneau(d + n * 8 - 0.2)
		assert(math.abs(ecart + 0.2) < 1e-6 and numero % 6 == n % 6, "le " .. n)
		vus[numero] = true
	end
	assert(vus[Regles.anneau(d + 8)] and not vus[Regles.anneau(d + 70 + 8)], "un numéro ne sert qu'une fois")
	for ecart, attendu in { [0] = "parfait", [0.15] = "parfait", [-0.15] = "parfait", [0.2] = "reussi", [-0.35] = "reussi", [-0.4] = "tot", [0.5] = "tard" } do
		assert(Regles.juger(ecart) == attendu, attendu)
	end
	assert(Regles.juger(-0.9) == nil and Regles.juger(3) == nil, "trop loin : ne compte pas")
	assert(Regles.prochain(d) == 8 and Regles.prochain(d + 9) == 7 and Regles.prochain(d + 47) == 1, "le prochain")
	assert(Regles.prochain(d + 50) == 28, "après le sixième, celui du tour suivant")
	assert(not Regles.ensemble(1, 1) and Regles.ensemble(2, 2) and Regles.ensemble(2, 4) and not Regles.ensemble(2, 5), "deux, et la moitié")
	assert(Regles.eclat(-1) == 0 and Regles.eclat(0.5) == 0.5 and Regles.eclat(3) == 1 and Regles.eclat(5.5) == 0.5 and Regles.eclat(7) == 0)
	return nil
end)

-- 2. Le mouvement -------------------------------------------------------------------------------------------------

essai("tout bouge selon les règles, et le cavalier ne tremble pas sur son cheval", function()
	local pire = 0
	for _, images in { 60, 20 } do
		local sim = O.nouveau()
		sim.pas = 1 / images
		local ana, ben = sim.arriver("Ana"), sim.arriver("Ben")
		monter(sim, "Ana", 4)
		aller(sim, 58)
		sim.avancer(5) -- la fin du tour, l'arrêt…
		aller(sim, 68)
		local assise = siege(sim.serveur, 4).CFrame:ToObjectSpace(manege(sim.serveur).Cabines.Cheval4.Pivot.CFrame)
		sim.avancer(6, function() -- … le départ et le galop
			for _, monde in { ana, ben } do
				local corps = O.corps(monde, "Ana").CFrame
				local pivot = manege(monde).Cabines.Cheval4.Pivot.CFrame
				local ecart = ((corps * CFrame.new(0, -2, 0) * assise).Position - pivot.Position).Magnitude
				pire = math.max(pire, ecart)
			end
		end)
		local centre = manege(sim.serveur).Centre.CFrame
		local tour = centre * CFrame.Angles(0, Regles.angle(sim.heure), 0) * centre:Inverse()
		local function verifier(dossier: any, cadre: any)
			for _, objet in dossier:GetDescendants() do
				if objet:IsA("BasePart") then
					local vu, prevu = sim.serveur.double(objet, ana).CFrame, cadre * objet.CFrame
					assert((vu.Position - prevu.Position).Magnitude < 1e-3 and vu.LookVector:Dot(prevu.LookVector) > 0.999, objet.Name)
				end
			end
		end
		verifier(manege(sim.serveur).Tourne, tour)
		for i = 1, N do
			verifier(manege(sim.serveur).Cabines["Cheval" .. i], CFrame.new(0, Regles.hauteur(i, sim.heure), 0) * tour)
		end
	end
	assert(pire < 0.02, "écart du cavalier : " .. pire)
	return `écart le plus grand {string.format("%.4f", pire)} stud`
end)

essai("animations réduites : ça tourne, sans galop ni étincelles, et le jeu marche encore", function()
	local sim = O.nouveau()
	local dan = sim.arriver("Dan", { mouvementReduit = true })
	monter(sim, "Dan", 2)
	envoyer(dan, "CarrouselJouer", true)
	viser(sim, 1, -1)
	assert(math.abs(manege(dan).Cabines.Cheval2.Pivot.Position.Y - manege(sim.serveur).Cabines.Cheval2.Pivot.Position.Y) < 1e-3, "pas de galop")
	assert((manege(dan).Cabines.Cheval2.Pivot.Position - manege(sim.serveur).Cabines.Cheval2.Pivot.Position).Magnitude > 1, "mais ça tourne")
	assert(manege(dan):FindFirstChild("AnneauCarrousel"), "l'anneau se voit")
	viser(sim, 1, 0)
	sim.toucher("Dan", O.bouton(dan, "Attraper"), "Begin")
	sim.avancer(0.2)
	assert(lit(dan, "Parfait !") and O.donner(sim, "Dan", "CarrouselAnneaux") == 1)
	assert(#O.emissions(sim, dan) == 0, "aucune étincelle")
	return nil
end)

-- 3. Choisir son cheval -------------------------------------------------------------------------------------------

essai("fenêtre : douze noms, libre ou pris, toujours à jour ; elle se ferme une fois assis", function()
	local sim = O.nouveau()
	local ana, ben = sim.arriver("Ana"), sim.arriver("Ben")
	pres(sim, "Ana")
	sim.appuyer("Ana", O.invite(sim, "Carrousel"))
	sim.avancer(0.2)
	local _, textes = O.fenetre(ana)
	assert(textes and not O.fenetre(ben), "la fenêtre s'ouvre pour elle seule")
	for _, fiche in Regles.CHEVAUX do
		assert(textes[fiche.nom .. "\nLibre"], fiche.nom)
	end
	assert(textes["Un cheval au hasard"], "manège vide : on ne promet pas de voisin")
	monter(sim, "Ben", 3)
	_, textes = O.fenetre(ana)
	assert(textes["Monsieur Flan\nBen"] and textes["Un cheval au hasard à côté de quelqu'un"], "Ben apparaît sans rouvrir la fenêtre")

	sim.toucher("Ana", textes["Monsieur Flan\nBen"])
	sim.avancer(0.4)
	assert(dernier(sim, "Ana") == "Ce cheval vient d'être pris,\nchoisis-en un autre !" and O.fenetre(ana), "pris : elle peut en choisir un autre")
	sim.toucher("Ana", textes["Comète Perdue\nLibre"])
	sim.avancer(0.4)
	assert(O.donner(sim, "Ana", "CarrouselCheval") == 4 and O.siegeDe(ana, "Ana").Parent.Name == "Cheval4", "la bonne place")
	assert(not O.fenetre(ana), "assise : la fenêtre se ferme")
	local invite = sim.serveur.double(O.invite(sim, "Carrousel"), ana)
	assert(not invite.Enabled and sim.serveur.double(invite, ben) ~= nil and O.invite(sim, "Carrousel").Enabled, "l'invite se cache pour elle seule")
	sim.sauter("Ana")
	sim.avancer(1)
	assert(invite.Enabled and O.donner(sim, "Ana", "CarrouselCheval") == nil, "elle revient")

	local clo = sim.arriver("Clo") -- arrivée tardive : elle voit Ben à sa place
	pres(sim, "Clo")
	sim.appuyer("Clo", O.invite(sim, "Carrousel"))
	sim.avancer(0.2)
	_, textes = O.fenetre(clo)
	assert(textes["Monsieur Flan\nBen"], "Clo voit Ben")
	return nil
end)

essai("deux joueurs sur le même cheval au même instant : un seul l'a", function()
	for _ = 1, 3 do
		local sim = O.nouveau()
		local ana, ben = sim.arriver("Ana"), sim.arriver("Ben")
		pres(sim, "Ana")
		pres(sim, "Ben")
		envoyer(ana, "CarrouselMonter", 7)
		envoyer(ben, "CarrouselMonter", 7)
		sim.avancer(0.6)
		assert(O.donner(sim, "Ana", "CarrouselCheval") == 7 and O.donner(sim, "Ben", "CarrouselCheval") == nil, "la première demande gagne")
		assert(not O.siegeDe(sim.serveur, "Ben") and dernier(sim, "Ben") == "Ce cheval vient d'être pris,\nchoisis-en un autre !")
		sim.avancer(0.4)
		envoyer(ben, "CarrouselMonter", 8)
		sim.avancer(0.4)
		assert(O.donner(sim, "Ben", "CarrouselCheval") == 8, "l'autre peut choisir à côté")
	end
	return nil
end)

essai("au hasard : à côté de quelqu'un, sinon n'importe où, et complet s'il n'y a plus de place", function()
	local sim = O.nouveau()
	local ana, ben = sim.arriver("Ana"), sim.arriver("Ben")
	monter(sim, "Ben", 1)
	pres(sim, "Ana")
	local vus = {}
	for _ = 1, 8 do
		envoyer(ana, "CarrouselMonter", 0)
		sim.avancer(0.4)
		local cheval = O.donner(sim, "Ana", "CarrouselCheval")
		assert(cheval == 2 or cheval == 12, "à côté de Ben, pas au cheval " .. tostring(cheval))
		vus[cheval] = true
		sim.sauter("Ana")
		sim.avancer(3.5) -- le siège qu'on vient de quitter refuse 3 s
	end
	assert(vus[2] and vus[12], "vraiment au hasard")
	for i = 2, N do
		sim.arriver("P" .. i, { fantome = true })
		if i > 2 and i < 12 then
			siege(sim.serveur, i):Sit(sim.serveur.parCle["humanoid:P" .. i])
		end
	end
	for i, voisin in { 2, 12 } do
		siege(sim.serveur, voisin):Sit(sim.serveur.parCle["humanoid:P" .. (if i == 1 then 2 else 12)])
	end
	sim.avancer(1)
	envoyer(ana, "CarrouselMonter", 0)
	sim.avancer(0.4)
	assert(dernier(sim, "Ana") == "C'est complet, reviens dans un instant !", tostring(dernier(sim, "Ana")))
	return nil
end)

essai("messages trafiqués, trop loin ou trop vite : rien ne se passe, rien ne casse", function()
	local sim = O.nouveau()
	local ana = sim.arriver("Ana")
	envoyer(ana, "CarrouselMonter", 5) -- depuis l'entrée de la fête
	sim.avancer(0.4)
	assert(not O.siegeDe(sim.serveur, "Ana") and dernier(sim, "Ana") == "Reviens près du quai pour monter.")
	pres(sim, "Ana")
	for _, faux in { 0 / 0, 1 / 0, -1, 13, 2.5, "3", {}, true, V(1, 2, 3), workspace } :: { any } do
		envoyer(ana, "CarrouselMonter", faux)
		envoyer(ana, "CarrouselJouer", faux)
		envoyer(ana, "CarrouselAnneau", faux)
		sim.avancer(0.35)
	end
	envoyer(ana, "CarrouselMonter")
	envoyer(ana, "CarrouselAnneau")
	sim.avancer(0.35)
	assert(not O.siegeDe(sim.serveur, "Ana") and O.donner(sim, "Ana", "CarrouselCheval") == nil, "debout")
	assert(O.donner(sim, "Ana", "CarrouselJeu") == true, "le seul message juste de la liste : vrai")
	envoyer(ana, "CarrouselMonter", 6)
	envoyer(ana, "CarrouselMonter", 7)
	sim.avancer(0.4)
	assert(O.donner(sim, "Ana", "CarrouselCheval") == 6, "la deuxième demande arrive trop vite")
	envoyer(ana, "CarrouselMonter", 9)
	sim.avancer(0.4)
	assert(O.donner(sim, "Ana", "CarrouselCheval") == 6 and dernier(sim, "Ana") == "Lève-toi d'abord.", "on ne change pas de cheval au galop")
	return nil
end)

-- 4. La pose et la descente -----------------------------------------------------------------------------------------

essai("pose du cavalier : mains sur la barre, pieds aux étriers, rendue à la descente, à la mort et au départ", function()
	local sim = O.nouveau()
	local ana, ben = sim.arriver("Ana"), sim.arriver("Ben")
	monter(sim, "Ana", 5)
	aller(sim, 20)
	assert(poses(sim, "Ana") == 4, "quatre appuis")
	local prises = { RightHand = "MainDroite", LeftHand = "MainGauche", RightFoot = "PiedDroit", LeftFoot = "PiedGauche" }
	sim.avancer(3, function() -- Ben, à côté, voit les mains rester sur la barre pendant le galop
		for bout, prise in prises do
			local ecart = (ben.parCle["perso:Ana"][bout].Position - siege(ben, 5)[prise].WorldPosition).Magnitude
			assert(ecart < 0.6, `{bout} à {ecart} de {prise}`)
		end
	end)
	sim.sauter("Ana")
	sim.avancer(1)
	assert(poses(sim, "Ana") == 0 and O.donner(sim, "Ana", "CarrouselCheval") == nil, "descente")
	monter(sim, "Ana", 6)
	sim.serveur.parCle["humanoid:Ana"].Health = 0
	sim.avancer(1)
	assert(O.donner(sim, "Ana", "CarrouselCheval") == nil, "mort")
	sim.avancer(6)
	assert(poses(sim, "Ana") == 0 and siege(sim.serveur, 6).Occupant == nil, "nouveau corps, sans pose")
	monter(sim, "Ana", 6)
	sim.reapparaitre("Ana")
	sim.avancer(1)
	assert(O.donner(sim, "Ana", "CarrouselCheval") == nil and poses(sim, "Ana") == 0, "réapparition")
	monter(sim, "Ana", 6)
	sim.partir("Ana")
	sim.avancer(1)
	assert(siege(sim.serveur, 6).Occupant == nil, "départ")
	monter(sim, "Ben", 6)
	assert(poses(sim, "Ben") == 4, "le cheval ressert")
	return nil
end)

essai("descente : posé sur le quai, siège remis à sa place, on peut remonter", function()
	for _, cas in {
		{ nom = "normale" },
		{ nom = "soudure lente", soudure = 0.3 },
		{ nom = "appareil muet", options = { sansAnimations = true } },
		{ nom = "SeatPart bloqué", bloque = true },
	} do
		local sim = O.nouveau()
		sim.pas = 1 / 20
		sim.seatPartBloque = cas.bloque == true
		local ana, ben = sim.arriver("Ana", cas.options), sim.arriver("Ben")
		local quai = manege(sim.serveur).Quai
		monter(sim, "Ana", 9)
		aller(sim, 30)
		local place = siege(sim.serveur, 9):GetAttribute("Place")
		sim.sauter("Ana", 0.1, cas.soudure)
		sim.avancer(0.2)
		siege(sim.serveur, 9).CFrame = siege(sim.serveur, 9).CFrame + V(0, -30, 0) -- bug connu : le joueur entraîne son siège en partant
		sim.avancer(1.3)
		for _, monde in { sim.serveur, ana, ben } do
			local loin = (O.corps(monde, "Ana").Position - quai.Position).Magnitude
			-- Appareil muet : le serveur ne rattrape que celui qui est à plus de 25 studs du quai.
			assert(loin < (if cas.options then 26 else 9), `{cas.nom} : à {loin} du quai`)
			assert(not O.siegeDe(monde, "Ana"), "le siège est libre")
		end
		assert((siege(sim.serveur, 9).CFrame.Position - place.Position).Magnitude < 1e-3, `{cas.nom} : siège à sa place`)
		sim.avancer(2)
		monter(sim, "Ana", 9)
		sim.avancer(1)
		assert(O.siegeDe(ana, "Ana"), `{cas.nom} : on reste assis`)
	end
	return nil
end)

essai("à l'arrêt : « Encore un tour ? », et sans réponse on reste", function()
	local sim = O.nouveau()
	local ana, ben, clo = sim.arriver("Ana"), sim.arriver("Ben"), sim.arriver("Clo")
	monter(sim, "Ana", 1)
	monter(sim, "Ben", 2)
	monter(sim, "Clo", 3)
	aller(sim, 59)
	assert(not O.bouton(ana, "Descendre"), "pas pendant le tour")
	sim.avancer(1.5)
	for _, client in { ana, ben, clo } do
		assert(O.bouton(client, "Encore un tour") and O.bouton(client, "Descendre") and lit(client, "Départ dans"))
	end
	sim.toucher("Ana", O.bouton(ana, "Encore un tour"))
	sim.toucher("Ben", O.bouton(ben, "Descendre"))
	sim.avancer(1)
	assert(not O.bouton(ana, "Descendre") and O.siegeDe(sim.serveur, "Ana") and O.bouton(ana, "Jouer aux anneaux"), "Ana reste")
	assert(not O.siegeDe(sim.serveur, "Ben") and (O.corps(ben, "Ben").Position - manege(ben).Quai.Position).Magnitude < 9, "Ben est sur le quai")
	assert(not O.bouton(ben, "Descendre") and not lit(ben, "Départ dans"), "et son écran est propre")
	monter(sim, "Ben", 4)
	sim.avancer(0.5)
	assert(not O.bouton(ben, "Descendre"), "on ne demande rien à qui vient de monter")
	assert(O.bouton(clo, "Descendre"), "Clo réfléchit encore")
	aller(sim, 1)
	assert(O.siegeDe(sim.serveur, "Clo") and not O.bouton(clo, "Descendre"), "sans réponse, Clo reste et la question s'en va")
	aller(sim, 61)
	sim.sauter("Clo") -- elle saute au lieu de répondre
	sim.avancer(1)
	assert(not O.bouton(clo, "Descendre") and not lit(clo, "Départ dans"), "rien ne traîne à l'écran")
	return nil
end)

-- 5. Les anneaux ----------------------------------------------------------------------------------------------------

essai("anneaux : facultatif, parfait, réussi, trop tôt, trop tard, une seule réponse", function()
	local sim = O.nouveau()
	local ana = sim.arriver("Ana", { materiel = "Touch", ecran = rbx.Vector2.new(667, 375) })
	monter(sim, "Ana", 1)
	local function bons(): number
		sim.avancer(0.2)
		return O.donner(sim, "Ana", "CarrouselAnneaux")
	end
	viser(sim, 1, 0)
	assert(not O.bouton(ana, "Attraper") and not manege(ana):FindFirstChild("AnneauCarrousel"), "coupé au départ")
	sim.entree("Ana", { UserInputType = rbx.Enum and rbx.Enum.UserInputType.Touch or "Touch", Position = V(300, 200, 0) })
	assert(bons() == 0, "sans jouer, toucher l'écran ne compte pas")
	sim.toucher("Ana", O.bouton(ana, "Jouer aux anneaux"))
	sim.avancer(1)
	assert(O.bouton(ana, "Anneau dans") and O.bouton(ana, "Arrêter"), "le jeu est là")

	viser(sim, 2, 0)
	assert(manege(ana):FindFirstChild("AnneauCarrousel"), "l'anneau arrive")
	sim.toucher("Ana", O.bouton(ana, "Attraper"))
	assert(bons() == 1 and lit(ana, "Parfait !"), "parfait")
	assert(#O.emissions(sim, ana) == 1, "une gerbe")
	viser(sim, 3, 0.25)
	sim.entree("Ana", { UserInputType = "Touch", Position = V(300, 200, 0) })
	assert(bons() == 2 and lit(ana, "Réussi !"), "réussi, en touchant l'écran n'importe où")
	viser(sim, 4, -0.5)
	sim.toucher("Ana", O.bouton(ana, "Attraper"))
	assert(bons() == 2 and lit(ana, "Trop tôt !"), "trop tôt")
	viser(sim, 4, 0) -- déjà répondu à celui-là
	sim.toucher("Ana", O.bouton(ana, "Attraper"))
	assert(bons() == 2, "une seule réponse par anneau")
	viser(sim, 5, 0.5)
	sim.toucher("Ana", O.bouton(ana, "Attraper"))
	assert(bons() == 2 and lit(ana, "Trop tard !"), "trop tard")
	viser(sim, 6, -0.9) -- appuyé bien trop tôt, relâché pile : ce n'est pas viser
	sim.toucher("Ana", O.bouton(ana, "Attraper"), "Begin")
	viser(sim, 6, 0)
	sim.toucher("Ana", O.bouton(ana, "Attraper"), "End")
	assert(bons() == 2, "relâcher ne compte pas")

	sim.toucher("Ana", O.bouton(ana, "Arrêter"))
	sim.avancer(0.2)
	assert(O.bouton(ana, "Jouer aux anneaux") and not O.bouton(ana, "Attraper"), "on arrête quand on veut")
	sim.toucher("Ana", O.bouton(ana, "Jouer aux anneaux"))
	sim.avancer(0.2)
	sim.sauter("Ana")
	sim.avancer(4)
	monter(sim, "Ana", 1)
	sim.avancer(0.2)
	assert(not O.bouton(ana, "Jouer aux anneaux") and O.bouton(ana, "Arrêter"), "son choix est gardé")
	return nil
end)

essai("anneaux au clavier et à la manette ; jamais avec les touches du saut", function()
	for _, cas in {
		{ "KeyboardAndMouse", "E", true },
		{ "KeyboardAndMouse", "Space", false },
		{ "Gamepad", "ButtonX", true },
		{ "Gamepad", "DPadLeft", true },
		{ "Gamepad", "ButtonA", false },
	} do
		local sim = O.nouveau()
		local ana = sim.arriver("Ana", { materiel = cas[1] })
		monter(sim, "Ana", 1)
		envoyer(ana, "CarrouselJouer", true)
		viser(sim, 1, 0.05)
		sim.entree("Ana", { KeyCode = cas[2] })
		sim.avancer(0.2)
		assert((O.donner(sim, "Ana", "CarrouselAnneaux") == 1) == cas[3], cas[2])
	end
	return nil
end)

essai("anneaux : le serveur refuse les heures trafiquées, les doublons et ceux qui ne jouent pas", function()
	local sim = O.nouveau()
	local ana = sim.arriver("Ana")
	monter(sim, "Ana", 1)
	local function bons(): number
		sim.avancer(0.1)
		return O.donner(sim, "Ana", "CarrouselAnneaux")
	end
	viser(sim, 1, 0)
	envoyer(ana, "CarrouselAnneau", sim.heure)
	assert(bons() == 0, "elle n'a pas demandé à jouer")
	envoyer(ana, "CarrouselJouer", true)
	viser(sim, 2, 2)
	envoyer(ana, "CarrouselAnneau", sim.heure - 2)
	assert(bons() == 0, "deux secondes de retard : refusé")
	viser(sim, 3, -1)
	envoyer(ana, "CarrouselAnneau", sim.heure + 1)
	assert(bons() == 0, "l'avenir : refusé")
	viser(sim, 3, 0)
	envoyer(ana, "CarrouselAnneau", sim.heure)
	envoyer(ana, "CarrouselAnneau", sim.heure)
	assert(bons() == 1, "deux réponses, un seul point")
	viser(sim, 4, -0.6)
	envoyer(ana, "CarrouselAnneau", sim.heure)
	viser(sim, 4, 0)
	envoyer(ana, "CarrouselAnneau", sim.heure)
	assert(bons() == 1, "raté, puis réussi : la première réponse compte")
	return nil
end)

-- 6. Ensemble -------------------------------------------------------------------------------------------------------

-- Les joueurs donnés attrapent l'anneau n, pile.
local function reussir(sim: any, n: number, noms: { string })
	viser(sim, n, 0)
	for _, nom in noms do
		envoyer(sim.clientDe[nom], "CarrouselAnneau", sim.heure)
	end
	sim.avancer(0.2)
end

essai("à deux, quatre anneaux ensemble : le carrousel s'illumine et chacun gagne 3 tickets, une seule fois", function()
	local sim = O.nouveau()
	local ana, ben, clo, dan = sim.arriver("Ana"), sim.arriver("Ben"), sim.arriver("Clo"), sim.arriver("Dan")
	aller(sim, 0)
	for i, nom in { "Ana", "Ben", "Clo", "Dan" } do
		monter(sim, nom, i)
	end
	for _, client in { ana, ben, clo } do -- Dan ne joue pas
		envoyer(client, "CarrouselJouer", true)
	end
	local debut = O.donner(sim, "Ana", "Tickets")
	local attribut = manege(sim.serveur)
	reussir(sim, 1, { "Ana" })
	assert(attribut:GetAttribute("Ensemble") == 0, "toute seule : pas ensemble")
	reussir(sim, 2, { "Ana", "Ben" })
	assert(attribut:GetAttribute("Ensemble") == 1 and lit(dan, "Ensemble : 1 / 4"), "tous les cavaliers voient le compteur")
	assert(lit(ana, "Ensemble : 1 / 4\nToi : 2 / 3"))
	reussir(sim, 3, { "Ana", "Ben", "Clo" })
	reussir(sim, 4, { "Ana", "Ben" })
	assert(attribut:GetAttribute("Ensemble") == 3 and not attribut:GetAttribute("Lumiere") and O.donner(sim, "Ana", "Tickets") == debut, "pas encore")
	reussir(sim, 5, { "Ana", "Clo" })
	assert(attribut:GetAttribute("Lumiere"), "quatre ensemble : lumière")
	assert(O.donner(sim, "Ana", "Tickets") == debut + 3 and O.donner(sim, "Ben", "Tickets") == debut + 3, "Ana (5) et Ben (3)")
	assert(O.donner(sim, "Clo", "Tickets") == debut, "Clo n'en a que 2")
	assert(lit(ana, "Bravo, tout s'illumine !") and lit(dan, "Bravo, tout s'illumine !"))
	reussir(sim, 6, { "Ana", "Ben", "Clo" })
	assert(O.donner(sim, "Clo", "Tickets") == debut + 3, "au dernier anneau, Clo arrive à 3 : elle gagne aussi")
	assert(O.donner(sim, "Ana", "Tickets") == debut + 3 and O.donner(sim, "Ben", "Tickets") == debut + 3, "une seule fois par tour")
	assert(O.donner(sim, "Dan", "Tickets") == debut, "Dan n'a rien fait")

	aller(sim, 2)
	assert(attribut:GetAttribute("Ensemble") == 0 and O.donner(sim, "Ana", "CarrouselAnneaux") == 0, "nouveau tour, compteurs à zéro")
	for n = 1, 4 do
		reussir(sim, n, { "Ana", "Ben" })
	end
	assert(O.donner(sim, "Ana", "Tickets") == debut + 6, "on peut recommencer au tour suivant")
	return nil
end)

essai("pas de bonus tout seul, ni pour deux sur cinq, ni pour qui est descendu", function()
	local sim = O.nouveau()
	local ana = sim.arriver("Ana")
	aller(sim, 0)
	monter(sim, "Ana", 1)
	envoyer(ana, "CarrouselJouer", true)
	sim.avancer(0.2)
	assert(lit(ana, "À deux, vous pouvez\nilluminer le carrousel !"), "elle sait quoi faire")
	local debut = O.donner(sim, "Ana", "Tickets")
	for n = 1, 6 do
		reussir(sim, n, { "Ana" })
	end
	local attribut = manege(sim.serveur)
	assert(O.donner(sim, "Ana", "CarrouselAnneaux") == 6 and attribut:GetAttribute("Ensemble") == 0 and O.donner(sim, "Ana", "Tickets") == debut)

	aller(sim, 1)
	for i, nom in { "Ben", "Clo", "Dan", "Eli" } do
		envoyer(sim.arriver(nom), "CarrouselJouer", true)
		monter(sim, nom, i + 1)
	end
	reussir(sim, 1, { "Ana", "Ben" })
	assert(attribut:GetAttribute("Ensemble") == 0, "2 sur 5 : moins de la moitié")
	for n = 2, 4 do
		reussir(sim, n, { "Ana", "Ben", "Clo" })
	end
	assert(attribut:GetAttribute("Ensemble") == 3)
	sim.sauter("Ben") -- 4 anneaux à lui, mais il descend avant la fin
	sim.avancer(1)
	reussir(sim, 5, { "Ana", "Clo", "Dan" })
	assert(attribut:GetAttribute("Lumiere") and O.donner(sim, "Ana", "Tickets") == debut + 3 and O.donner(sim, "Clo", "Tickets") == debut + 3)
	assert(O.donner(sim, "Ben", "Tickets") == debut, "Ben n'est plus là")
	return nil
end)

essai("descendre et remonter dans le même tour ne fait pas gagner deux fois", function()
	local sim = O.nouveau()
	for _, nom in { "Ana", "Ben" } do
		envoyer(sim.arriver(nom), "CarrouselJouer", true)
	end
	aller(sim, 0)
	monter(sim, "Ana", 1)
	monter(sim, "Ben", 2)
	local debut = O.donner(sim, "Ana", "Tickets")
	for n = 1, 4 do
		reussir(sim, n, { "Ana", "Ben" })
	end
	assert(O.donner(sim, "Ana", "Tickets") == debut + 3, "payée une fois")
	sim.sauter("Ana")
	sim.avancer(0.2)
	envoyer(sim.clientDe.Ana, "CarrouselMonter", 5)
	sim.avancer(0.1)
	assert(O.donner(sim, "Ana", "CarrouselCheval") == 5, "déjà remontée")
	for n = 4, 6 do -- une tricheuse répond une seconde fois à l'anneau 4
		envoyer(sim.clientDe.Ana, "CarrouselAnneau", if n == 4 then sim.heure - Regles.depuis(sim.heure) + 32.3 else sim.heure)
		sim.avancer(0.05)
		if n < 6 then
			viser(sim, n + 1, 0)
		end
	end
	assert(O.donner(sim, "Ana", "CarrouselAnneaux") == 3, "elle a bien ses trois anneaux")
	assert(O.donner(sim, "Ana", "Tickets") == debut + 3, "mais elle n'est pas payée deux fois")
	return nil
end)

essai("lumières : une vague douce autour du toit, puis chaudes et dorées pendant 6 s", function()
	local sim = O.nouveau()
	local ana, dan = sim.arriver("Ana"), sim.arriver("Dan", { mouvementReduit = true })
	pres(sim, "Ana")
	pres(sim, "Dan")
	local ampoules = {}
	for _, objet in manege(ana).Tourne:GetDescendants() do
		if objet:IsA("BasePart") and objet.Name:match("^Ampoule") then
			table.insert(ampoules, { objet = objet, hauts = 0, monte = false, avant = O.luminance(objet.Color) })
		end
	end
	assert(#ampoules == 16, #ampoules .. " ampoules")
	local saut, ensemble = 0, {}
	sim.avancer(6, function()
		local total = 0
		for _, a in ampoules do
			local l = O.luminance(a.objet.Color)
			saut = math.max(saut, math.abs(l - a.avant))
			if a.monte and l < a.avant then
				a.hauts += 1
			end
			a.monte = if l == a.avant then a.monte else l > a.avant
			a.avant = l
			total += l
		end
		table.insert(ensemble, total / #ampoules)
	end)
	for _, a in ampoules do
		assert(a.hauts >= 1 and a.hauts <= 3, `{a.hauts} éclats en 6 s`)
	end
	assert(saut < 0.12, "jamais un saut de lumière : " .. saut)
	table.sort(ensemble)
	assert(ensemble[#ensemble] - ensemble[1] < 0.08, "le manège entier ne clignote pas")

	local lampe = manege(ana):FindFirstChildWhichIsA("PointLight", true)
	local force, cadeau = lampe.Brightness, 0
	manege(sim.serveur):SetAttribute("Lumiere", sim.heure)
	local avant, montee = lampe.Brightness, 0
	sim.avancer(3, function()
		montee = math.max(montee, lampe.Brightness - avant)
		avant = lampe.Brightness
		cadeau = math.max(cadeau, lampe.Brightness)
	end)
	assert(cadeau > force * 2 and montee < force * 0.2, "plus fort, en une seconde")
	for _, monde in { ana, dan } do
		for _, a in ampoules do
			local c = ana.double(a.objet, monde).Color
			assert(c.R > c.B + 0.1, "chaude : " .. tostring(c))
		end
	end
	local function anneaux(monde: any): number
		local n = 0
		for _, objet in manege(monde):GetChildren() do
			n += if objet.Name == "AnneauCarrousel" then 1 else 0
		end
		return n
	end
	assert(anneaux(ana) == N and anneaux(dan) == N, "un anneau de lumière sur chaque cheval, même sans cavalier")
	assert(#O.emissions(sim, ana) == N and #O.emissions(sim, dan) == 0, "des étincelles sur chaque cheval, sauf animations réduites")
	sim.avancer(4)
	assert(math.abs(lampe.Brightness - force) < 1e-6, "puis tout redevient comme avant")
	assert(anneaux(ana) == 0, "les anneaux s'en vont")
	return `saut le plus grand {string.format("%.3f", saut)}`
end)

return essais
