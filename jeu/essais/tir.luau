-- Stand de tir : les règles, une partie entière à chaque commande, le duel, toutes les façons de partir, les messages truqués.
local rbx = require("@lune/roblox")
local O = require("./outils")
local Tir = require("../src/commun/Tir") :: any
local Config = require("../src/commun/Config") :: any
local DEBUT = Config.PIECES_DEPART
local tireur = (require("../scenes/tir") :: any).tireur
local V, V2, Enum = rbx.Vector3.new, rbx.Vector2.new, rbx.Enum
local Entree, Touche = Enum.UserInputType, Enum.KeyCode

local function tickets(score: number, duel: boolean?): number
	return Tir.tickets(Config.TIR, score, duel == true)
end

local essais = {}
local function essai(nom: string, f: () -> string?)
	table.insert(essais, { nom, f })
end

local function ligneDe(monde: any, n: number): any
	return O.carte(monde).StandTir.Lignes["Ligne" .. n]
end
local function inviteDe(sim: any, n: number): any
	return ligneDe(sim.serveur, n).Sol:FindFirstChildOfClass("ProximityPrompt")
end
-- Le joueur va devant la ligne n. Tant qu'il y est, on attend un peu qu'il vienne jouer aussi.
local function approcher(sim: any, nom: string, n: number)
	O.corps(sim.clientDe[nom] or sim.serveur, nom).CFrame = ligneDe(sim.serveur, n).Sol.CFrame + V(0, 3, 0)
	sim.avancer(0.2)
end
-- Pareil, puis il appuie sur « Jouer ».
local function jouer(sim: any, nom: string, n: number)
	approcher(sim, nom, n)
	sim.appuyer(nom, inviteDe(sim, n))
	sim.avancer(0.1)
end
local function nouveau(...: string): (any, ...any)
	local sim, clients = O.nouveau(), {}
	sim.pas = 1 / 30
	for i, nom in { ... } do
		O.garde(sim, 10 + i) -- leur première partie, offerte, est déjà jouée : voir essais/argent.luau
		clients[i] = sim.arriver(nom, { id = 10 + i })
	end
	sim.avancer(0.5)
	return sim, table.unpack(clients)
end
local function depart(sim: any, n: number): number
	return ligneDe(sim.serveur, n):GetAttribute("Depart")
end
local function jusqua(sim: any, heure: number, f: (() -> ())?)
	sim.avancer(heure - sim.heure, f)
end
local function messages(sim: any, nom: string): { string }
	local t = {}
	for _, m in sim.messages do
		if m.joueur == nom then
			table.insert(t, m.texte)
		end
	end
	return t
end
-- Tout ce que l'appareil de ce joueur reçoit pour une attraction : { quoi, … }
local function ecouter(client: any, quoi: string): { any }
	local t = {}
	client.jeu:GetService("ReplicatedStorage").Reseau.Evenement.OnClientEvent:Connect(function(nom, ...)
		if nom == quoi then
			table.insert(t, { ... })
		end
	end)
	return t
end
local function envoyer(client: any, ...: any)
	client.jeu:GetService("ReplicatedStorage").Reseau.Action:FireServer(...)
end
-- Tout est rendu : place, caméra, menu, commandes, souris.
local function verifierRendu(sim: any, client: any, nom: string, n: number)
	sim.avancer(0.2)
	assert(O.donner(sim, nom, "Activite") == nil, "libre")
	assert(client.camera.CameraType == Enum.CameraType.Custom and client.camera.FieldOfView == 70, "caméra rendue")
	assert(client.jeu:GetService("GuiService").TouchControlsEnabled and client.jeu:GetService("UserInputService").MouseIconEnabled, "commandes rendues")
	assert(client.joueur.PlayerGui.Fete.Menu.Visible and not O.bouton(client, "Quitter"), "écran rangé")
	assert(inviteDe(sim, n).Enabled and ligneDe(sim.serveur, n).Ecran.Gui.Nom.Text == "Place libre", "place libre")
	assert(not O.corps(sim.serveur, nom).Anchored, "il peut marcher")
	assert(not sim.serveur.parCle["humanoid:" .. nom]:FindFirstChildOfClass("IKControl"), "les mains lâchent la carabine")
end

essai("règles : vitesse, séries, piège, tickets", function()
	for _, cas in {
		{ 10, 0.2, 1, 15 }, -- base, réaction, série, points attendus
		{ 10, 0.8, 1, 13 },
		{ 10, 2, 1, 10 },
		{ 25, 0.3, 1, 38 },
		{ 50, 1.3, 5, 50 },
		{ 10, 0.3, 6, 30 },
		{ 50, 0.8, 11, 125 },
		{ 50, 0.3, 12, 225 },
		{ -10, 0.2, 30, -10 },
	} do
		local points = Tir.points(cas[1], cas[2], cas[3])
		assert(points == cas[4], `{cas[1]} points en {cas[2]} s, série {cas[3]} : {points} au lieu de {cas[4]}`)
	end
	for score = 1, Tir.SCORE_PARFAIT do
		assert(tickets(score) >= tickets(score - 1), "un meilleur score ne donne jamais moins")
	end
	return nil
end)

essai("cibles : 100 programmes sans doublon, de plus en plus rapides, et des tickets selon l'adresse", function()
	local hasard = O.nouveau().serveur.jouer(function(env)
		return env.Random.new(3)
	end)
	local totaux = { 0, 0, 0, 0 }
	local JOUEURS = { { 0.55, 1.1 }, { 0.8, 0.8 }, { 0.93, 0.6 }, { 1, 0.35 } } -- débutant, moyen, bon, parfait : adresse et réaction
	for _ = 1, 100 do
		local levers = Tir.programme(hasard)
		local occupe, sorties = {}, { 0, 0 }
		for i, l in levers do
			local _, y = Tir.place(l.place)
			local x = Tir.place(l.place) + l.glisse
			assert(math.abs(x) <= Tir.ECART + 1e-6 and y > 0, "la cible reste devant sa ligne")
			assert(l.heure + l.duree <= Tir.DUREE and (i > 3 or l.cible ~= 6), "pas de piège au tout début")
			assert(i == 1 or l.heure > levers[i - 1].heure and l.duree < levers[i - 1].duree, "debout de moins en moins longtemps")
			for _, cle in { "cible" .. l.cible, "place" .. l.place } do
				assert((occupe[cle] or 0) < l.heure, cle .. " déjà debout")
				occupe[cle] = l.heure + l.duree
			end
			sorties[1] += if l.heure < 12 then 1 else 0
			sorties[2] += if l.heure > Tir.DUREE - 12 then 1 else 0
		end
		assert(sorties[2] > sorties[1] * 1.5, `le rythme accélère : {sorties[1]} puis {sorties[2]}`)
		for k, j in JOUEURS do
			local score, serie = 0, 0
			for _, l in levers do
				local base = Tir.CIBLES[l.cible].points
				if base > 0 then
					serie = if hasard:NextNumber() < j[1] then serie + 1 else 0
					score += if serie > 0 then Tir.points(base, j[2], serie) else 0
				end
			end
			totaux[k] += tickets(score) / 100
		end
	end
	for k, attendu in { 9, 12, 16, 20 } do
		assert(math.abs(totaux[k] - attendu) < 2.5, `joueur {k} : {totaux[k]} tickets, environ {attendu} voulus`)
	end
	return string.format("%.0f, %.0f, %.0f et %.0f tickets", table.unpack(totaux))
end)

essai("partie entière au doigt : 20 pièces une seule fois, score calculé à la main, record, rejouer avec le bouton de Roblox, Quitter", function()
	local sim, ana = nouveau("Ana", "Clo")
	sim.materiel("Ana", "Touch")
	local fins, fetes, coups = ecouter(ana, "TirFin"), ecouter(ana, "TirFete"), ecouter(sim.clientDe.Clo, "TirCoup")
	-- L'invite se voit à 12 studs : la partie doit marcher à 12 studs (avant, elle exigeait moins de 10 et gardait les pièces).
	local l = ligneDe(sim.serveur, 2)
	assert(inviteDe(sim, 2).MaxActivationDistance == 12)
	O.corps(ana, "Ana").CFrame = l.Sol.CFrame * rbx.CFrame.new(0, 3, -11.6)
	sim.avancer(0.2)
	assert((O.corps(sim.serveur, "Ana").Position - l.Sol.Position).Magnitude > 11.9)
	local avant = O.corps(sim.serveur, "Ana").Position
	sim.appuyer("Ana", inviteDe(sim, 2))
	sim.avancer(0.8) -- la caméra glisse jusqu'à sa place
	assert(O.donner(sim, "Ana", "Pieces") == DEBUT - 20, "20 pièces la partie")
	local corps = O.corps(sim.serveur, "Ana")
	local place = l.Centre.Place.WorldCFrame
	assert(corps.Anchored and ((corps.Position - place.Position) * V(1, 0, 1)).Magnitude < 0.01, "placé derrière le comptoir")
	assert(corps.CFrame.LookVector:Dot(l.Centre.CFrame.LookVector) < -0.8, "face aux cibles")
	assert(ana.camera.CameraType == Enum.CameraType.Scriptable and (ana.camera.CFrame.Position - l.Vue.Position).Magnitude < 0.01, "caméra derrière l'épaule")
	assert((l.Vue.Position - corps.Position).Magnitude < 10 and l.Vue.CFrame:PointToObjectSpace(corps.Position).Z < 0, "le tireur est devant la caméra")
	assert(not ana.jeu:GetService("GuiService").TouchControlsEnabled, "ni manche ni saut pendant la partie")
	assert(O.bouton(ana, "Quitter"))

	-- Un seul appui : personne d'autre au stand, donc 3, 2, 1 tout de suite.
	local d = depart(sim, 2)
	for i, texte in { "3", "2", "1", "Tire !" } do
		jusqua(sim, d + ({ -2.1, -1.5, -0.5, 0.3 })[i])
		local objet = O.menu(ana)[texte]
		assert(objet and O.visible(objet), "compte à rebours : " .. texte)
	end
	assert(O.bouton(ana, "Tir"), "gros bouton de tir")

	local tirer, levers = tireur(sim, "Ana", 0.5)
	local score, serie, series, juges, bandeau = 0, 0, {}, 0, nil
	jusqua(sim, d + Tir.DUREE + 0.3, function()
		tirer()
		for _, lever in levers do
			if lever.tire and not lever.juge then
				lever.juge = true
				juges += 1
				serie += 1
				local fois = if serie >= 12 then 3 elseif serie >= 6 then 2 else 1
				local rapide = math.clamp(lever.tire - lever.heure - 0.3, 0, 1)
				score += math.round(Tir.CIBLES[lever.cible].points * (1.5 - 0.5 * rapide) * fois)
				series[fois] = true
				assert(l:GetAttribute("Score") == score, `score {l:GetAttribute("Score")} au lieu de {score}`)
			end
		end
		if serie == 7 and not bandeau and sim.heure > levers[#levers].tire + 0.1 then
			bandeau = O.menu(ana)[`{score} pts · x2 · {math.ceil(Tir.DUREE - (sim.heure - d))} s`]
			assert(bandeau and O.visible(bandeau), "points, série et temps restant en haut de l'écran")
		end
	end)
	assert(juges > 30 and bandeau and #coups == juges and series[1] and series[2] and series[3], "séries x1, x2 et x3")
	sim.avancer(0.6)
	assert(#fins == 1 and fins[1][1] == score and fins[1][3] == 0, "le score du serveur est celui calculé à la main")
	local gagnes = O.donner(sim, "Ana", "Tickets")
	assert(gagnes == tickets(score) and gagnes >= 14, "tickets : " .. gagnes)
	assert(#fetes == 1 and fetes[1][1] == "Ligne2" and #O.emissions(sim, ana) == 4, "confettis et cloche")
	sim.avancer(1)
	for _, texte in { `+{gagnes} tickets`, `{score} points · record : {score}\nNouveau record !` } do
		local objet = O.menu(ana)[texte]
		assert(objet and O.visible(objet), "le résultat, sans fenêtre : " .. texte)
	end
	assert(not O.fenetre(ana))
	jusqua(sim, d + Tir.DUREE + 0.7 + Tir.GARDE + 0.5)
	verifierRendu(sim, ana, "Ana", 2) -- sans rien toucher
	assert((O.corps(sim.serveur, "Ana").Position - avant).Magnitude < 0.01, "il retrouve sa position")
	assert(ligneDe(ana, 2).Sol.Jouer.ActionText == "Rejouer (20 pièces)", "le bouton de Roblox propose de rejouer")

	-- Rejouer en double appui : une seule partie payée.
	local pieces = O.donner(sim, "Ana", "Pieces") -- une minute a pu passer
	assert(pieces >= 20)
	sim.appuyer("Ana", inviteDe(sim, 2))
	sim.serveur.tirer(inviteDe(sim, 2), "Triggered", sim.serveur.parCle["joueur:Ana"])
	sim.avancer(0.2)
	assert(O.donner(sim, "Ana", "Pieces") == pieces - 20 and depart(sim, 2) > sim.heure, "rejouer ne paie qu'une fois")
	sim.toucher("Ana", O.bouton(ana, "Quitter"))
	verifierRendu(sim, ana, "Ana", 2)
	assert(O.donner(sim, "Ana", "Pieces") == pieces, "partie pas commencée : pièces rendues")
	assert((O.corps(sim.serveur, "Ana").Position - avant).Magnitude < 0.01, "il retrouve sa position")
	sim.partir("Ana")
	assert(sim.magasin.Joueurs_v1.j_11.records.Tir == score and sim.magasin.Joueurs_v1.j_11.tickets == gagnes, "record et tickets gardés")
	return `{juges} cibles, {score} points, {gagnes} tickets`
end)

essai("piège et tir dans le vide : la série casse, jamais sous zéro ; un score de 0 n'est pas félicité", function()
	local sim, ana = nouveau("Ana")
	jouer(sim, "Ana", 1)
	local l, d = ligneDe(sim.serveur, 1), depart(sim, 1)
	local touches, pieges, vide = 0, 0, false
	-- Souris : que le premier piège ; puis tout jusqu'à une série de 7 suivie d'un autre piège.
	local tirer, levers = tireur(sim, "Ana", 0.4, function(lever)
		return if pieges == 0 or touches >= 7 then lever.cible == 6 else lever.cible ~= 6
	end)
	jusqua(sim, d + Tir.DUREE - 0.5, function()
		local score, serie = l:GetAttribute("Score"), l:GetAttribute("Serie")
		tirer()
		for _, lever in levers do
			if lever.tire and not lever.juge then
				lever.juge = true
				if lever.cible == 6 then
					pieges += 1
					assert(l:GetAttribute("Score") == math.max(0, score - 10) and l:GetAttribute("Serie") == 0, "piège : 10 points de moins")
					touches = 0
				else
					touches += 1
					assert(l:GetAttribute("Serie") == serie + 1 and l:GetAttribute("Score") > score)
				end
			end
		end
	end)
	assert(pieges >= 2, "deux pièges touchés")
	jusqua(sim, d + Tir.DUREE + 2.5)
	sim.toucher("Ana", O.bouton(ana, "Quitter"))
	verifierRendu(sim, ana, "Ana", 1)

	-- Deuxième partie : série de 3, un tir dans le vide, puis plus rien.
	sim.avancer(20)
	jouer(sim, "Ana", 1)
	d, touches = depart(sim, 1), 0
	local tirer2, levers2 = tireur(sim, "Ana", 0.4, function(lever)
		touches += if lever.cible ~= 6 and touches < 3 then 1 else 0
		return lever.cible ~= 6 and touches <= 3 and not vide
	end)
	jusqua(sim, d + 12, function()
		tirer2()
		if touches == 3 and not vide and levers2[#levers2].vue and sim.heure > levers2[#levers2].heure + 1 then
			local score = l:GetAttribute("Score")
			assert(l:GetAttribute("Serie") == 3)
			sim.entree("Ana", { UserInputType = Entree.MouseButton1, Position = V2(5, 300) })
			vide = true
			sim.avancer(0.1)
			assert(l:GetAttribute("Serie") == 0 and l:GetAttribute("Score") == score, "tir dans le vide : la série casse, pas le score")
		end
	end)
	assert(vide)
	jusqua(sim, d + Tir.DUREE + 2)
	sim.toucher("Ana", O.bouton(ana, "Quitter"))

	-- Zoé, qui n'a encore aucun record, ne tire pas du tout.
	O.garde(sim, 20)
	local zoe = sim.arriver("Zoé", { id = 20 })
	sim.avancer(0.5)
	local fins, fetes = ecouter(zoe, "TirFin"), ecouter(zoe, "TirFete")
	jouer(sim, "Zoé", 1)
	d = depart(sim, 1)
	jusqua(sim, d + Tir.DUREE + 2)
	local vus = O.menu(zoe)
	assert(vus["+5 tickets"] and vus["0 point · record : 0\nPlus tu tires vite, plus ça rapporte."], "aucun compliment")
	assert(#fins == 1 and #fetes == 0 and O.donner(sim, "Zoé", "Tickets") == 5, "0 point : les 5 tickets du minimum, pas de fête")
	jusqua(sim, d + Tir.DUREE + 0.7 + Tir.GARDE + 0.5)
	verifierRendu(sim, zoe, "Zoé", 1) -- sans réponse, la place se libère
	return nil
end)

essai("duel : départ ensemble, mêmes cibles, scores vus par tous, un gagnant ; le suivant ouvre sa manche ; le cinquième attend", function()
	local sim, ana, ben, clo = nouveau("Ana", "Ben", "Clo", "Dan", "Eli")
	local levesAna, levesBen = ecouter(ana, "TirLever"), ecouter(ben, "TirLever")
	local finsAna, finsBen, fetes = ecouter(ana, "TirFin"), ecouter(ben, "TirFin"), ecouter(clo, "TirFete")
	for n, nom in { "Ana", "Ben", "Clo", "Dan" } do
		approcher(sim, nom, n)
	end
	jouer(sim, "Ana", 1)
	sim.avancer(3)
	local d = depart(sim, 1)
	assert(d - sim.heure > 4, "d'autres joueurs au stand : on leur laisse le temps de venir")
	jouer(sim, "Ben", 2)
	assert(depart(sim, 1) == d and depart(sim, 2) == d, "même départ")
	assert(O.menu(ana)["Clique sur les cibles, évite le piège !\nDuel contre Ben !"], "Ana sait contre qui elle joue")
	jusqua(sim, d - 2)
	jouer(sim, "Clo", 3)
	assert(depart(sim, 3) > d + 4, "pendant le compte à rebours, on entre dans la manche suivante")

	local tireAna, tireBen = tireur(sim, "Ana", 0.4), tireur(sim, "Ben", 0.9)
	jouer(sim, "Dan", 4)
	assert(depart(sim, 4) == depart(sim, 3), "Clo et Dan jouent ensemble")
	local place = O.corps(sim.serveur, "Eli").Position
	for n = 1, 4 do
		assert(not inviteDe(sim, n).Enabled, "quatre places prises : plus d'invite")
	end
	sim.serveur.tirer(inviteDe(sim, 1), "Triggered", sim.serveur.parCle["joueur:Eli"]) -- il a appuyé juste avant que l'invite s'en aille
	local recus = messages(sim, "Eli")
	assert(recus[#recus]:find("vient d'être prise") and O.donner(sim, "Eli", "Pieces") == DEBUT and O.donner(sim, "Eli", "Activite") == nil)
	assert(O.corps(sim.serveur, "Eli").Position == place)

	jusqua(sim, d + 30, function()
		tireAna()
		tireBen()
	end)
	-- Vu par Clo, sur l'écran de chaque ligne ; et par Ben, dans son bandeau.
	for n = 1, 2 do
		local ecran = ligneDe(clo, n).Ecran.Gui
		assert(ecran.Nom.Text == ({ "Ana", "Ben" })[n] and ecran.Score.Text == `{ligneDe(sim.serveur, n):GetAttribute("Score")} pts`, ecran.Score.Text)
	end
	assert(O.carte(clo).StandTir.Ecran.Gui.Texte.Text == "DUEL")
	local bandeau = nil
	for texte, objet in O.menu(ben) do
		bandeau = if texte:find("\nAna : ") and O.visible(objet) then texte else bandeau
	end
	assert(bandeau and bandeau:find(`Ana : {ligneDe(sim.serveur, 1):GetAttribute("Score")} pts`), bandeau or "Ben voit le score d'Ana")

	local vues = {}
	for i, l in { levesAna, levesBen } do
		vues[i] = {}
		for _, m in l do
			if table.find(m[1], "Ligne1") then
				assert(table.find(m[1], "Ligne2"), "les mêmes cibles pour les deux")
				table.insert(vues[i], table.concat({ m[2], m[3], m[4], m[5], m[6] }, " "))
			end
		end
	end
	assert(#vues[1] > 15 and table.concat(vues[1], "|") == table.concat(vues[2], "|"), "au même moment")

	jusqua(sim, d + Tir.DUREE + 1, function()
		tireAna()
		tireBen()
	end)
	assert(finsAna[1][1] > finsBen[1][1] and finsAna[1][4] == "Tu gagnes le duel !" and finsBen[1][4] == "Ana gagne le duel.")
	assert(O.carte(clo).StandTir.Ecran.Gui.Texte.Text == "Ana gagne !" and #fetes >= 1)
	assert(O.donner(sim, "Ben", "Tickets") == tickets(finsBen[1][1], true) and O.donner(sim, "Ana", "Tickets") == tickets(finsAna[1][1], true), "3 tickets de plus en duel, pour les deux")
	return `{#vues[1]} cibles en 30 s, {finsAna[1][1]} à {finsBen[1][1]}`
end)

essai("partir quand on veut : bouton, mort, réapparition, déconnexion, avant et pendant la partie", function()
	local sim, ana, ben = nouveau("Ana", "Ben")
	local vraies = DEBUT
	local function pieces(attendu: number, quoi: string)
		assert(O.donner(sim, "Ana", "Pieces") == attendu, `{quoi} : {O.donner(sim, "Ana", "Pieces")} pièces au lieu de {attendu}`)
	end
	-- Avant le départ : bouton, puis réapparition. Les pièces reviennent.
	jouer(sim, "Ana", 3)
	pieces(vraies - 20, "payé")
	sim.toucher("Ana", O.bouton(ana, "Quitter"))
	verifierRendu(sim, ana, "Ana", 3)
	pieces(vraies, "rendu")
	jouer(sim, "Ana", 3)
	sim.reapparaitre("Ana")
	verifierRendu(sim, ana, "Ana", 3)
	pieces(vraies, "rendu après une réapparition")

	-- Pendant : elle meurt. Ses points déjà faits deviennent des tickets, ses pièces ne reviennent pas.
	approcher(sim, "Ben", 2)
	jouer(sim, "Ana", 3)
	jouer(sim, "Ben", 2)
	local d = depart(sim, 3)
	local tirer = tireur(sim, "Ana", 0.4)
	jusqua(sim, d + 15, tirer)
	local score = ligneDe(sim.serveur, 3):GetAttribute("Score")
	assert(score > 60)
	sim.serveur.parCle["humanoid:Ana"].Health = 0
	sim.avancer(0.2)
	pieces(vraies - 20, "partie commencée")
	assert(O.donner(sim, "Ana", "Tickets") == tickets(score) and O.donner(sim, "Ana", "Activite") == nil, "tickets déjà gagnés")
	sim.reapparaitre("Ana")
	verifierRendu(sim, ana, "Ana", 3)
	assert(O.donner(sim, "Ben", "Activite") == "Tir", "Ben continue")

	-- Ben se déconnecte en pleine partie : la place se libère, et la sauvegarde contient ce qu'il a gagné.
	local tireBen = tireur(sim, "Ben", 0.4)
	jusqua(sim, d + 30, tireBen)
	local scoreBen = ligneDe(sim.serveur, 2):GetAttribute("Score")
	sim.magasinLatence = 0.3
	sim.partir("Ben")
	sim.avancer(1)
	local garde = sim.magasin.Joueurs_v1.j_12
	assert(scoreBen > 60 and garde.tickets == tickets(scoreBen) and garde.records.Tir == scoreBen, "tickets et record enregistrés au départ")
	assert(inviteDe(sim, 2).Enabled and ligneDe(sim.serveur, 2):GetAttribute("Tireur") == nil)
	jusqua(sim, d + Tir.DUREE + 2)
	assert(O.carte(sim.serveur).StandTir.Ecran.Gui.Texte.Text ~= "DUEL", "le panneau ne reste pas sur « DUEL »")

	-- Déconnexion pendant l'attente : les pièces reviennent dans la sauvegarde.
	vraies = O.donner(sim, "Ana", "Pieces")
	jouer(sim, "Ana", 1)
	sim.partir("Ana")
	sim.avancer(1)
	assert(sim.magasin.Joueurs_v1.j_11.pieces == vraies, "pièces rendues dans la sauvegarde")
	return nil
end)

essai("le serveur s'arrête pendant l'attente ou en pleine partie : rien n'est perdu", function()
	for _, seconde in { -2, 20 } do
		local sim = nouveau("Ana")
		sim.magasinLatence = 0.3
		jouer(sim, "Ana", 1)
		jusqua(sim, depart(sim, 1) + seconde, tireur(sim, "Ana", 0.4))
		local score = ligneDe(sim.serveur, 1):GetAttribute("Score") or 0
		assert(seconde < 0 or score > 60)
		sim.fermer()
		sim.partir("Ana") -- Roblox ne renvoie les joueurs qu'après
		sim.avancer(2)
		local garde = sim.magasin.Joueurs_v1.j_11
		assert(garde.pieces == (if seconde < 0 then DEBUT else DEBUT - Config.TIR.prix), `{seconde} s : {garde.pieces} pièces`)
		assert(garde.tickets == (if seconde < 0 then 0 else tickets(score)), `{seconde} s : {garde.tickets} tickets pour {score} points`)
	end
	return nil
end)

essai("pas assez de pièces, ou trop loin : rien n'est pris et rien ne bouge", function()
	local sim, ana = nouveau("Ana")
	jouer(sim, "Ana", 1)
	jusqua(sim, depart(sim, 1) + 1)
	sim.toucher("Ana", O.bouton(ana, "Quitter"))
	sim.avancer(0.3)
	jouer(sim, "Ana", 1)
	jusqua(sim, depart(sim, 1) + 1)
	sim.toucher("Ana", O.bouton(ana, "Quitter"))
	sim.avancer(0.3)
	assert(O.donner(sim, "Ana", "Pieces") == DEBUT - 40)
	jouer(sim, "Ana", 1)
	local recus = messages(sim, "Ana")
	assert(recus[#recus]:find("Il te faut 20 pièces"), recus[#recus])
	assert(O.donner(sim, "Ana", "Pieces") == DEBUT - 40)
	verifierRendu(sim, ana, "Ana", 1)
	assert((O.corps(sim.serveur, "Ana").Position - ligneDe(sim.serveur, 1).Sol.Position - V(0, 3, 0)).Magnitude < 0.01, "elle n'a pas bougé")
	sim.avancer(121)
	local pieces = O.donner(sim, "Ana", "Pieces")
	assert(pieces >= 20)
	O.corps(ana, "Ana").CFrame = ligneDe(sim.serveur, 1).Sol.CFrame + V(0, 3, 30)
	sim.avancer(0.2)
	sim.appuyer("Ana", inviteDe(sim, 1))
	sim.avancer(0.2)
	assert(O.donner(sim, "Ana", "Pieces") == pieces and O.donner(sim, "Ana", "Activite") == nil, "trop loin")
	return nil
end)

essai("messages truqués ou trop rapides : refusés", function()
	local sim, ana, ben = nouveau("Ana", "Ben")
	local leves = ecouter(ana, "TirLever")
	jouer(sim, "Ana", 1)
	envoyer(ana, "TirTirer", 1, sim.heure, 0, 7) -- pas encore commencé
	local l = ligneDe(sim.serveur, 1)
	jusqua(sim, depart(sim, 1) + 0.1)
	-- Attend une cible qui rapporte, et rend de quoi tirer dessus.
	local function cible(): any
		local deja = #leves
		while #leves == deja or leves[#leves][2] == 6 do
			sim.avancer(sim.pas)
		end
		return leves[#leves]
	end
	local c = cible() -- annoncée 0,4 s d'avance
	assert(c[4] - sim.heure > 0.3, "personne ne connaît la suite plus tôt")
	envoyer(ana, "TirTirer", c[2], sim.heure, 0, 7) -- encore couchée
	envoyer(ana, "TirTirer", c[2], c[4] + 0.05, 0, 7) -- heure à venir, et plus vite qu'un humain
	jusqua(sim, c[4] + 0.05)
	envoyer(ana, "TirTirer", c[2], sim.heure, 0, 7)
	jusqua(sim, c[4] + 0.4)
	local zero = 0 / 0
	for _, faux in {
		{ c[2], zero, 0, 7 },
		{ c[2], math.huge, 0, 7 },
		{ c[2], sim.heure + 5, 0, 7 },
		{ c[2], sim.heure - 5, 0, 7 },
		{ c[2], tostring(sim.heure), 0, 7 },
		{ c[2], sim.heure, zero, 7 },
		{ c[2], sim.heure, 0, "7" },
		{ c[2], sim.heure },
		{ if c[2] == 5 then 4 else 5, sim.heure, 0, 7 }, -- une autre, couchée
		{ 7, sim.heure, 0, 7 },
		{ zero, sim.heure, 0, 7 },
		{ "Cible1", sim.heure, 0, 7 },
		{ {}, sim.heure, 0, 7 },
		{},
	} do
		envoyer(ana, "TirTirer", table.unpack(faux, 1, 4))
	end
	envoyer(ben, "TirTirer", c[2], sim.heure, 0, 7) -- Ben ne joue pas
	assert(l:GetAttribute("Score") == 0 and l:GetAttribute("Serie") == 0, "aucun point volé")
	envoyer(ana, "TirTirer", c[2], sim.heure, 1e9, -1e9)
	local score = l:GetAttribute("Score")
	assert(score > 0, "le vrai tir compte")
	sim.avancer(0.05)
	envoyer(ana, "TirTirer", 0, sim.heure, 0, 7)
	assert(l:GetAttribute("Serie") == 1, "0,05 s après, c'est trop vite")
	sim.avancer(0.3)
	envoyer(ana, "TirTirer", c[2], sim.heure, 0, 7)
	assert(l:GetAttribute("Score") == score and l:GetAttribute("Serie") == 1, "une cible ne compte qu'une fois")
	assert(O.donner(sim, "Ben", "Pieces") == DEBUT and #sim.avertissements == 0)
	return nil
end)

essai("doigt, souris, manette : viser, tirer et quitter", function()
	local sim, ana = nouveau("Ana")
	local coups = ecouter(ana, "TirCoup")
	local fete = ana.joueur.PlayerGui.Fete
	local gachette = nil
	for _, objet in fete:GetChildren() do
		gachette = if objet:IsA("TextButton") and objet.Text == "Tir" then objet else gachette
	end
	local reticule = nil
	for _, objet in fete:GetChildren() do
		reticule = if objet:IsA("Frame") and objet.ZIndex == 4 then objet else reticule
	end
	local function lieu(): any
		return V2(reticule.Position.X.Offset, reticule.Position.Y.Offset)
	end
	local function tirs(n: number, quoi: string)
		sim.avancer(0.3)
		assert(#coups == n, `{quoi} : {#coups} tirs au lieu de {n}`)
	end

	-- Doigt. Toucher le vide tire au relâchement ; glisser déplace le réticule sans tirer ; le gros bouton tire au réticule.
	sim.materiel("Ana", "Touch")
	jouer(sim, "Ana", 1)
	assert(gachette.AbsoluteSize.X >= 96, "gros bouton")
	jusqua(sim, depart(sim, 1) + 0.1)
	sim.entree("Ana", { UserInputType = Entree.Touch, Position = V2(300, 60) })
	tirs(1, "doigt dans le vide")
	assert(coups[1][2] == 0 and (lieu() - V2(300, 60)).Magnitude < 1)
	sim.entree("Ana", { UserInputType = Entree.Touch, Position = V2(200, 300), etat = "Begin" })
	sim.entree("Ana", { UserInputType = Entree.Touch, Position = V2(240, 330), etat = "Change" })
	sim.avancer(0.1)
	assert((lieu() - V2(340, 90)).Magnitude < 1, "le réticule suit le glissé du doigt")
	-- L'autre pouce, pendant que le premier vise.
	ana.tirer(gachette, "InputBegan", sim.entree("Ana", { UserInputType = Entree.Touch, Position = gachette.AbsolutePosition, doigt = 2, prisParInterface = true }))
	sim.entree("Ana", { UserInputType = Entree.Touch, Position = V2(240, 330), etat = "End" })
	tirs(2, "gros bouton, et un glissé ne tire pas")
	sim.toucher("Ana", O.bouton(ana, "Quitter"))
	verifierRendu(sim, ana, "Ana", 1)

	-- Souris
	sim.materiel("Ana", "KeyboardAndMouse")
	jouer(sim, "Ana", 1)
	jusqua(sim, depart(sim, 1) + 0.1)
	assert(not gachette.Visible and not ana.jeu:GetService("UserInputService").MouseIconEnabled, "à la souris : le réticule remplace la flèche")
	sim.entree("Ana", { UserInputType = Entree.MouseMovement, Position = V2(500, 200) })
	sim.avancer(0.1)
	assert((lieu() - V2(500, 200)).Magnitude < 1, "le réticule suit la souris")
	sim.entree("Ana", { UserInputType = Entree.MouseButton1, Position = V2(510, 200) })
	tirs(3, "clic")
	sim.entree("Ana", { KeyCode = Touche.Space, prisParInterface = true }) -- le saut de Roblox la prend toujours
	tirs(4, "barre d'espace")
	sim.toucher("Ana", O.bouton(ana, "Quitter"))
	sim.avancer(241) -- le temps de regagner deux parties

	-- Manette
	sim.materiel("Ana", "Gamepad")
	jouer(sim, "Ana", 1)
	jusqua(sim, depart(sim, 1) + 0.1)
	local depuis = lieu()
	sim.entree("Ana", { KeyCode = Touche.Thumbstick2, Position = V(1, 1, 0) })
	sim.avancer(0.2)
	sim.entree("Ana", { KeyCode = Touche.Thumbstick2, Position = V(0, 0, 0) })
	sim.avancer(0.1)
	assert(lieu().X > depuis.X + 30 and lieu().Y < depuis.Y - 30, "le stick en haut à droite monte le réticule à droite")
	sim.entree("Ana", { KeyCode = Touche.ButtonR2 })
	tirs(5, "R2")
	sim.entree("Ana", { KeyCode = Touche.ButtonA, prisParInterface = true })
	tirs(6, "A, que le saut de Roblox prend aussi")
	jusqua(sim, depart(sim, 1) + Tir.DUREE + 2)
	sim.entree("Ana", { KeyCode = Touche.ButtonB })
	verifierRendu(sim, ana, "Ana", 1) -- B quitte sans attendre, pendant qu'on lit son score
	return nil
end)

essai("aide à la visée : un peu plus large au doigt qu'à la souris, jamais pour le piège", function()
	local sim, ana = nouveau("Ana")
	local coups, leves = ecouter(ana, "TirCoup"), ecouter(ana, "TirLever")
	jouer(sim, "Ana", 2)
	local l = ligneDe(ana, 2)
	local bonnes, piege = 0, false
	jusqua(sim, depart(sim, 2) + Tir.DUREE, function()
		local c = leves[#leves]
		if not c or c.vu or sim.heure < c[4] + 0.5 or bonnes >= 2 and (piege or c[2] ~= 6) or c[6] ~= 0 then
			return
		end
		c.vu = true
		local x, y = Tir.place(c[3])
		local milieu = l.Centre.CFrame * V(x, y + Tir.CENTRE, Tir.FOND)
		local a, b = ana.camera:WorldToScreenPoint(milieu), ana.camera:WorldToScreenPoint(milieu + ana.camera.CFrame.RightVector * Tir.CIBLES[c[2]].rayon)
		local bord = V2(a.X + (b.X - a.X) * 1.2, a.Y) -- juste à côté de la cible
		local avant = #coups
		sim.materiel("Ana", "KeyboardAndMouse")
		sim.entree("Ana", { UserInputType = Entree.MouseButton1, Position = bord })
		sim.avancer(0.25)
		assert(#coups == avant + 1 and coups[avant + 1][2] ~= c[2], "à la souris, à côté c'est à côté")
		sim.materiel("Ana", "Touch")
		sim.entree("Ana", { UserInputType = Entree.Touch, Position = bord })
		sim.avancer(0.05)
		assert(#coups == avant + 2)
		if c[2] == 6 then
			assert(coups[#coups][2] ~= 6, "l'aide ne pousse jamais vers le piège")
			piege = true
		else
			assert(coups[#coups][2] == c[2], "au doigt, l'aide accroche la cible")
			bonnes += 1
		end
	end)
	assert(bonnes >= 2 and piege, "essai utile")
	return nil
end)

essai("les autres voient le tir ; un corps devant la caméra s'efface, ses propres ailes aussi ; on peut arriver en pleine partie", function()
	local sim, ana, ben = nouveau("Ana", "Ben")
	O.ailes(sim, "Ana") -- celles de la boutique de Roblox vont jusqu'à 10 studs de large
	jouer(sim, "Ana", 2)
	local l = ligneDe(sim.serveur, 2)
	O.corps(ben, "Ben").CFrame = l.Vue.CFrame * rbx.CFrame.new(0, 0, -3)
	sim.avancer(0.5)
	local tete = ana.parCle["perso:Ben"].Head
	assert(tete.LocalTransparencyModifier == 1, "Ben ne cache pas les cibles d'Ana")
	local moi = ana.parCle["perso:Ana"]
	local plume = moi.Ailes:FindFirstChildWhichIsA("BasePart", true)
	assert(plume.LocalTransparencyModifier == 1 and moi.Head.LocalTransparencyModifier == 0, "ses ailes non plus, mais elle se voit")
	jusqua(sim, depart(sim, 2) + 8, tireur(sim, "Ana", 0.4))
	local clo = sim.arriver("Clo")
	O.corps(clo, "Clo").CFrame = l.Sol.CFrame + V(4, 3, -4)
	local coups = ecouter(clo, "TirCoup")
	local vu, carabine = ligneDe(clo, 2), ligneDe(clo, 2).Carabine.Pivot
	local repos = ligneDe(sim.serveur, 2).Carabine.Pivot.Position
	local bouge, tirer = 0, tireur(sim, "Ana", 0.4)
	local hauts = { [ana] = 0, [clo] = 0 } -- jusqu'où monte une cible de la ligne d'à côté, que personne n'occupe
	jusqua(sim, depart(sim, 2) + 20, function()
		tirer()
		for k = 1, 6 do
			local piece = vu.Cibles["Cible" .. k]:FindFirstChildWhichIsA("BasePart")
			bouge = math.max(bouge, (piece.Position - sim.serveur.double(piece, sim.serveur).Position).Magnitude)
		end
		for client, haut in hauts do
			local disque = ligneDe(client, 3).Cibles.Cible1:FindFirstChildWhichIsA("BasePart")
			hauts[client] = math.max(haut, disque.Position.Y)
		end
	end)
	assert(#coups > 3 and bouge > 1 and (carabine.Position - repos).Magnitude > 1, "Clo voit les cibles, les tirs et la carabine")
	assert(vu.Ecran.Gui.Nom.Text == "Ana")
	assert(hauts[clo] > hauts[ana] + 1, "Ana ne voit debout que ses cibles ; Clo voit aussi la ligne libre se montrer")
	sim.toucher("Ana", O.bouton(ana, "Quitter"))
	sim.avancer(1)
	assert(tete.LocalTransparencyModifier == 0 and plume.LocalTransparencyModifier == 0, "tout se revoit")
	assert((carabine.Position - repos).Magnitude < 0.01, "la carabine est reposée")
	return nil
end)

return essais
