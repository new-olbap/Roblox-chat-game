-- Machine à pince : un essai du début à la fin, les quatre côtés, toutes les façons de partir, et la boule mythique.
local rbx = require("@lune/roblox")
local O = require("./outils")
local creerSim = require("../simulateur")
local Config = require("../src/commun/Config") :: any
local Regles = require("../src/commun/Machine") :: any
local FILM, DUREE = Regles.FILM, Config.ESSAI.duree
local Touche = rbx.Enum.KeyCode

local essais = {}
local function essai(nom: string, f: () -> string?)
	table.insert(essais, { nom, f })
end
-- Chaque joueur arrive avec 1000 tickets et 1000 pièces. La machine donnera « tirage ».
local function partie(tirage: string, ...: string): (any, ...any)
	local sim, clients = O.nouveau(), {}
	for i, nom in { ... } do
		O.garde(sim, 100 + i, { tickets = 1000, pieces = 1000 })
		table.insert(clients, sim.arriver(nom, { id = 100 + i }))
	end
	sim.avancer(1)
	sim.serveur.require(sim.serveur.jeu:GetService("ReplicatedStorage").Commun.Lots).tirer = function()
		return tirage
	end
	return sim, table.unpack(clients)
end
local function coteDe(sim: any, i: number): any
	return O.carte(sim.serveur).Machine.Cotes["Cote" .. i]
end
local function inviteDe(sim: any, i: number): any
	return coteDe(sim, i).Sol:FindFirstChildOfClass("ProximityPrompt")
end
local function venir(sim: any, nom: string, i: number)
	O.corps(sim.clientDe[nom], nom).CFrame = coteDe(sim, i).Sol.CFrame + rbx.Vector3.new(0, 4, 0)
	sim.avancer(0.3)
	sim.appuyer(nom, inviteDe(sim, i))
	sim.avancer(0.8)
end
local function phase(sim: any, i: number): string?
	return coteDe(sim, i):GetAttribute("Phase")
end
local function payer(sim: any, nom: string, i: number, avec: string)
	local client = sim.clientDe[nom]
	local _, textes = O.fenetre(client)
	sim.toucher(nom, textes[avec].Parent)
	sim.avancer(0.1)
	sim.toucher(nom, O.bouton(client, "Confirmer : " .. avec))
	sim.avancer(0.2)
	assert(phase(sim, i) == "vise", "l'essai commence")
end
local function possede(sim: any, nom: string, lot: string): boolean
	return O.donner(sim, nom, "Lot_" .. lot:gsub("/", "_")) == true
end
local function tickets(sim: any, nom: string): number
	return O.donner(sim, nom, "Tickets")
end
local function sorties(client: any): number -- combien de « Quitter » se voient
	local n = 0
	for _, objet in client.joueur.PlayerGui:GetDescendants() do
		n += if objet:IsA("TextButton") and objet.Text == "Quitter" and O.visible(objet) then 1 else 0
	end
	return n
end

essai("un essai du début à la fin, au clavier : choisir, confirmer, viser, attraper, ouvrir, recommencer, quitter", function()
	local sim, ana, ben = partie("Aura/Lune", "Ana", "Ben")
	local depart = O.corps(sim.serveur, "Ana").Position
	O.corps(ana, "Ana").CFrame = coteDe(sim, 1).Sol.CFrame + rbx.Vector3.new(0, 4, 0)
	sim.avancer(0.3)
	depart = O.corps(sim.serveur, "Ana").Position
	venir(sim, "Ana", 1)
	assert(O.donner(sim, "Ana", "Activite") == "Machine" and phase(sim, 1) == "choix" and not inviteDe(sim, 1).Enabled)
	local _, textes = O.fenetre(ana)
	for _, attendu in { "200 tickets", "600 pièces", "Meilleur prix", "1000 / 200 tickets", "1000 / 600 pièces", "Titre · Commun", "50 %", "Traînée · Peu commun", "17,99 %", "??? · Mythique", "0,01 %" } do
		assert(textes[attendu], "à l'écran avant de payer : " .. attendu)
	end
	assert(not textes["VIP · Légendaire"], "le VIP n'est pas dans la machine")
	assert(not O.bouton(ana, "Confirmer"), "rien n'est choisi d'avance")
	assert(sorties(ana) == 1, "la fenêtre a son « Quitter » : celui du coin se cache")
	payer(sim, "Ana", 1, "200 tickets")
	assert(tickets(sim, "Ana") == 800 and not O.fenetre(ana) and O.menu(ana)["Passer"] and sorties(ana) == 1)

	-- La pince suit les touches, reste dans sa part, et les autres la voient bouger. Personne ne connaît encore le lot.
	sim.entree("Ana", { KeyCode = Touche.D, etat = "Begin" })
	sim.entree("Ana", { KeyCode = Touche.S, etat = "Begin" })
	sim.avancer(3)
	local cote = coteDe(sim, 1)
	local pince = cote:GetAttribute("Pince")
	assert(math.abs(pince.X + Regles.LARGE) < 0.05 and math.abs(pince.Z + Regles.PRES) < 0.05, tostring(pince))
	local vue = cote.Centre.CFrame:PointToObjectSpace(sim.serveur.double(cote.Pince.Pivot, ben).Position)
	assert((vue - rbx.Vector3.new(pince.X, Regles.HAUT, pince.Z)).Magnitude < 0.2, "Ben la voit au même endroit")
	for _, objet in { cote, sim.serveur.parCle["joueur:Ana"] } do
		for nom, valeur in objet:GetAttributes() do
			assert(not tostring(valeur):find("Lune") and nom ~= "Rarete", `le lot est déjà connu : {nom}`)
		end
	end
	sim.entree("Ana", { KeyCode = Touche.S, etat = "End" })
	sim.entree("Ana", { KeyCode = Touche.D, etat = "End" })
	sim.entree("Ana", { KeyCode = Touche.Space })
	sim.avancer(0.2)
	assert(phase(sim, 1) == "film" and not possede(sim, "Ana", "Aura/Lune"))
	sim.avancer(FILM.serre + 0.3)
	local boule = sim.serveur.double(cote.Boule.Pivot, ben)
	local tete = sim.serveur.double(cote.Pince.Pivot, ben)
	assert((boule.Position - tete.Position).Magnitude < 1 and tete.Position.Y < Regles.HAUT - 0.5, "la boule monte dans la pince")
	assert(sim.serveur.double(cote.Boule.Coque, ben):GetChildren()[1].Transparency == 0, "et elle se voit")

	-- Ouverte : la couleur et le nom, pour tous ; la phrase, pour elle.
	sim.avancer(FILM.ouvre - FILM.serre)
	assert(phase(sim, 1) == "lot" and cote:GetAttribute("Rarete") == "Rare" and possede(sim, "Ana", "Aura/Lune"))
	assert(O.visible(O.menu(ana)["Gagné : Aura « Lune bleue » !"]) and O.donner(sim, "Ana", "Aura") == "Aura/Lune")
	local affiche = sim.serveur.double(cote, ben).Lot
	assert(affiche.Enabled and affiche:GetChildren()[1].Text == "Rare" and affiche:GetChildren()[2].Text == "Lune bleue")
	assert(sim.serveur.double(cote.Boule.Coque, ben):GetChildren()[1].Color:ToHex():lower() == "5ab8ff", "bleue")
	assert(not O.bouton(ana, "Ne pas annoncer"), "seulement pour la mythique")

	-- Recommencer revient au choix : rien n'est repayé tout seul. Le même lot rend 100 tickets, même payé en pièces.
	sim.avancer(0.5)
	sim.toucher("Ana", O.bouton(ana, "Encore un essai"))
	sim.avancer(0.3)
	assert(phase(sim, 1) == "choix" and tickets(sim, "Ana") == 800 and not O.bouton(ana, "Confirmer"))
	payer(sim, "Ana", 1, "600 pièces")
	sim.avancer(0.5)
	sim.toucher("Ana", O.bouton(ana, "Passer"))
	sim.avancer(0.3)
	assert(phase(sim, 1) == "lot" and tickets(sim, "Ana") == 900 and O.visible(O.menu(ana)["Aura « Lune bleue » : tu l'as déjà. +100 tickets"]))

	sim.toucher("Ana", O.bouton(ana, "Quitter"))
	sim.avancer(1)
	assert(O.donner(sim, "Ana", "Activite") == nil and inviteDe(sim, 1).Enabled and phase(sim, 1) == nil and cote:GetAttribute("Joueur") == nil)
	assert((O.corps(sim.serveur, "Ana").Position - depart).Magnitude < 0.5 and not O.corps(sim.serveur, "Ana").Anchored, "elle retrouve sa place")
	assert(ana.camera.CameraType == rbx.Enum.CameraType.Custom and ana.camera.FieldOfView == 70)
	assert(not affiche.Enabled and sim.serveur.double(cote.Boule.Coque, ben):GetChildren()[1].Transparency == 1, "la boule s'en va")
	return nil
end)

essai("un double appui ne saute ni le jeu ni le lot, et ne fait pas partir : chaque bouton apparaît sous le doigt qui vient de toucher l'autre", function()
	local sim, ana = partie("Aura/Lune", "Ana")
	venir(sim, "Ana", 1)
	payer(sim, "Ana", 1, "200 tickets") -- il y a 0,2 seconde
	for _, etape in { { "Passer", "vise", "lot" }, { "Encore un essai", "lot", "choix" }, { "Quitter", "choix" } } do
		sim.toucher("Ana", O.bouton(ana, etape[1]))
		sim.avancer(0.2)
		assert(phase(sim, 1) == etape[2], `« {etape[1]} » trop tôt : {phase(sim, 1)}`)
		sim.avancer(0.5)
		sim.toucher("Ana", O.bouton(ana, etape[1]))
		sim.avancer(0.2)
		assert(phase(sim, 1) == etape[3], `« {etape[1]} » : {phase(sim, 1)}`)
	end
	return nil
end)

essai("la phrase du lot se lit, que le message arrive avant ou après la boule ouverte, et celle d'avant ne revient pas", function()
	local sim, ana = partie("Aura/Lune", "Ana")
	local noyau = sim.serveur.require(sim.serveur.jeu:GetService("ServerScriptService").Serveur.Noyau)
	local dire, retard = noyau.dire, 0
	function noyau.dire(joueur: any, nom: string, ...: any)
		local message = table.pack(joueur, nom, ...)
		if nom == "MachineLot" and retard > 0 then
			sim.serveur.jouer(function(env)
				env.task.delay(retard, dire, table.unpack(message, 1, message.n))
			end)
		else
			dire(joueur, nom, ...)
		end
	end
	venir(sim, "Ana", 1)
	for i, phrase in { "Gagné : Aura « Lune bleue » !", "Aura « Lune bleue » : tu l'as déjà. +100 tickets", "Aura « Lune bleue » : tu l'as déjà. +100 tickets" } do
		retard = if i == 1 then 0 else 0.3
		payer(sim, "Ana", 1, "200 tickets")
		sim.avancer(0.5)
		sim.toucher("Ana", O.bouton(ana, "Passer"))
		sim.avancer(0.2)
		for _, texte in ana.joueur.PlayerGui.Fete:GetDescendants() do
			if i > 1 and texte:IsA("TextLabel") and O.visible(texte) then
				assert(not texte.Text:find("Lune bleue"), "trop tôt : " .. texte.Text)
			end
		end
		sim.avancer(1)
		assert(O.visible(O.menu(ana)[phrase]), phrase)
		sim.toucher("Ana", O.bouton(ana, "Encore un essai"))
		sim.avancer(0.3)
	end
	return nil
end)

essai("au doigt et à la manette ; sans appuyer, la pince descend toute seule au bout de 10 secondes", function()
	local sim, ana, ben = partie("Titre/Voix", "Ana", "Ben")
	sim.materiel("Ana", "Touch")
	sim.materiel("Ben", "Gamepad")
	venir(sim, "Ana", 2)
	venir(sim, "Ben", 3)
	payer(sim, "Ana", 2, "200 tickets")
	payer(sim, "Ben", 3, "200 tickets")
	-- Le manche rond : on le trouve à sa forme, en bas à gauche.
	local socle, rouge
	for _, objet in ana.joueur.PlayerGui.Fete:GetChildren() do
		if objet:IsA("TextButton") and O.visible(objet) and objet.Text == "" then
			socle = if objet.AnchorPoint.X == 0 then objet else socle
			rouge = if objet.AnchorPoint.X == 1 then objet else rouge
		end
	end
	assert(not rouge:FindFirstChild("Touche"), "au doigt, pas de touche dessinée")
	local toucheA = nil
	for _, objet in ben.joueur.PlayerGui.Fete:GetChildren() do
		toucheA = toucheA or (objet:IsA("TextButton") and O.visible(objet) and objet.AnchorPoint == rouge.AnchorPoint and objet:FindFirstChild("Touche"))
	end
	assert(toucheA and toucheA.Visible, "à la manette, le gros bouton montre A")
	local milieu = socle.AbsolutePosition + socle.AbsoluteSize / 2
	-- Un doigt posé sur le manche, qui tire à gauche.
	sim.toucher("Ana", socle, "Begin")
	sim.entree("Ana", { UserInputType = rbx.Enum.UserInputType.Touch, Position = rbx.Vector3.new(milieu.X - 200, milieu.Y, 0), etat = "Change" })
	sim.entree("Ben", { KeyCode = Touche.Thumbstick1, Position = rbx.Vector3.new(0, 1, 0) })
	sim.avancer(1.5)
	local pince = coteDe(sim, 3):GetAttribute("Pince")
	assert(math.abs(pince.Z + Regles.LOIN) < 0.05, "le stick vers le haut pousse la pince vers le milieu : " .. tostring(pince))
	sim.toucher("Ana", socle, "End")
	assert(coteDe(sim, 2):GetAttribute("Pince").X > 1, "la pince va à gauche du joueur, même si le doigt sort du manche")
	assert(socle:FindFirstChildOfClass("Frame").Position.X.Offset == 0, "le pommeau revient au milieu")
	sim.entree("Ben", { KeyCode = Touche.ButtonA })
	sim.toucher("Ana", rouge)
	sim.avancer(0.2)
	assert(phase(sim, 2) == "film" and phase(sim, 3) == "film", "le gros bouton et A")
	sim.avancer(FILM.ouvre + 0.2)
	assert(phase(sim, 2) == "lot" and possede(sim, "Ana", "Titre/Voix") and possede(sim, "Ben", "Titre/Voix"))

	sim.avancer(0.5)
	sim.toucher("Ana", O.bouton(ana, "Encore un essai"))
	sim.avancer(0.2)
	payer(sim, "Ana", 2, "200 tickets")
	sim.avancer(DUREE + 0.7)
	assert(phase(sim, 2) == "film", "le temps est fini : elle descend")
	sim.avancer(FILM.ouvre)
	assert(phase(sim, 2) == "lot")
	-- Ben ne fait plus rien : sa place se libère.
	sim.avancer(Regles.GARDE - DUREE)
	assert(phase(sim, 3) == nil and O.donner(sim, "Ben", "Activite") == nil and inviteDe(sim, 3).Enabled)
	return `manche au point {math.round(milieu.X)}, {math.round(milieu.Y)}`
end)

essai("partir à n'importe quel moment : le lot est donné, une seule fois ; avant de payer, rien n'est pris", function()
	for _, comment in { "Quitter", "Fermer" } do
		local sim, ana = partie("Trainee/Bulles", "Ana")
		venir(sim, "Ana", 4)
		if comment == "Quitter" then
			sim.toucher("Ana", O.bouton(ana, "Quitter"))
		else
			O.envoyer(sim, "Ana", "Quitter")
		end
		sim.avancer(1)
		assert(not O.fenetre(ana) and ana.joueur.PlayerGui.Fete.Menu.Visible, comment .. " : la fenêtre se ferme, le menu revient")
		assert(tickets(sim, "Ana") == 1000 and not possede(sim, "Ana", "Trainee/Bulles") and inviteDe(sim, 4).Enabled)
	end
	for _, quand in { "vise", "film" } do
		for _, comment in { "quitter", "mourir", "partir" } do
			local cas = `{comment} pendant « {quand} »`
			local sim, ana = partie("Trainee/Bulles", "Ana", "Ben")
			venir(sim, "Ana", 4)
			payer(sim, "Ana", 4, "200 tickets")
			if quand == "film" then
				sim.entree("Ana", { KeyCode = Touche.Space })
				sim.avancer(1)
			end
			if comment == "quitter" then
				sim.toucher("Ana", O.bouton(ana, "Quitter"))
			elseif comment == "mourir" then
				sim.serveur.parCle["humanoid:Ana"].Health = 0
			else
				sim.partir("Ana")
			end
			sim.avancer(12)
			assert(phase(sim, 4) == nil and inviteDe(sim, 4).Enabled and coteDe(sim, 4):GetAttribute("Joueur") == nil, cas .. " : place libre")
			if comment == "partir" then
				local garde = sim.magasin.Joueurs_v1.j_101
				assert(garde.attente == "Trainee/Bulles" and garde.tickets == 800, cas .. " : le lot l'attend")
				sim.arriver("Ana", { id = 101 })
				sim.avancer(1)
			end
			assert(possede(sim, "Ana", "Trainee/Bulles") and tickets(sim, "Ana") == 800, cas .. " : le lot est à elle, payé une fois")
			assert(O.dernierMessage(sim, "Ana"):find("Bulles de savon"), cas .. " : " .. O.dernierMessage(sim, "Ana"))
			sim.avancer(20)
			assert(tickets(sim, "Ana") == 800, cas .. " : pas donné deux fois")
		end
	end
	return nil
end)

essai("quatre joueurs en même temps ; deux pinces ne se touchent jamais ; le cinquième attend", function()
	local sim = partie("Titre/Voix", "Ana", "Ben", "Clo", "Dan", "Eli")
	for i, nom in { "Ana", "Ben", "Clo", "Dan" } do
		venir(sim, nom, i)
		payer(sim, nom, i, "200 tickets")
	end
	sim.serveur.tirer(inviteDe(sim, 1), "Triggered", sim.serveur.parCle["joueur:Eli"])
	sim.avancer(0.2)
	assert(O.dernierMessage(sim, "Eli") == "Cette place vient d'être prise." and O.donner(sim, "Eli", "Activite") == nil)
	-- Partout où deux voisines peuvent aller, et sur le trajet de l'une vers le trou.
	local plusPres = math.huge
	local function place(i: number, x: number, z: number): any
		return (coteDe(sim, i).Centre.CFrame * rbx.CFrame.new(x, 0, z)).Position
	end
	local places = {}
	for x = -Regles.LARGE, Regles.LARGE + 0.01, 0.34 do
		for z = -3.6, -1.39, 0.4 do
			local bonX, bonZ = Regles.borner(x, z)
			table.insert(places, { bonX, bonZ })
		end
	end
	for _, a in places do
		for t = 0, 1, 0.25 do
			local x, z = a[1] + (Regles.TRAPPE[1] - a[1]) * t, a[2] + (Regles.TRAPPE[3] - a[2]) * t
			for _, b in places do
				for i = 2, 4 do
					plusPres = math.min(plusPres, (place(1, x, z) - place(i, b[1], b[2])).Magnitude)
				end
			end
		end
	end
	assert(plusPres > 1.76, "deux pinces ouvertes font 0,88 de rayon chacune : " .. plusPres)
	return `au plus près, {string.format("%.2f", plusPres)} studs entre deux pinces`
end)

essai("la mythique, parti avant l'ouverture : il n'a pas vu le bouton pour refuser, donc rien n'est annoncé", function()
	for _, comment in { "quitter", "mourir", "revenir aussitôt" } do
		local sim, ana = partie("Secret", "Ana", "Ben")
		venir(sim, "Ana", 1)
		payer(sim, "Ana", 1, "200 tickets")
		if comment == "mourir" then
			sim.serveur.parCle["humanoid:Ana"].Health = 0
		else
			sim.toucher("Ana", O.bouton(ana, "Quitter"))
		end
		if comment == "revenir aussitôt" then
			sim.appuyer("Ana", inviteDe(sim, 1))
			assert(O.donner(sim, "Ana", "Activite") == "Machine")
		end
		sim.avancer(Regles.ANNONCE + 2)
		assert(possede(sim, "Ana", "Secret") and O.dernierMessage(sim, "Ana") == `Gagné : {Config.SECRET.nom} !`, `{comment} : {O.dernierMessage(sim, "Ana")}`)
		assert(O.dernierMessage(sim, "Ben") == "", `{comment} : {O.dernierMessage(sim, "Ben")}`)
	end
	return nil
end)

essai("changer Config change les deux panneaux : la carte, elle, a gardé les textes du jour où elle a été fabriquée", function()
	local sim = creerSim(O.fichier)
	sim.attendus = {}
	local config = sim.serveur.jeu:GetService("ReplicatedStorage").Commun.Config
	for avant, apres in
		{
			["chance = 50,"] = "chance = 40,",
			["chance = 30,"] = "chance = 40,",
			["tickets = 200, pieces = 600"] = "tickets = 150, pieces = 500",
			["maximum = 20, duel = 3"] = "maximum = 30, duel = 4",
		}
	do
		local source, n = config.Source:gsub(avant, apres)
		assert(n == 1, avant)
		config.Source = source
	end
	sim.demarrer()
	sim.avancer(0.1)
	local vus = {}
	for _, objet in O.carte(sim.serveur).Machine:GetDescendants() do
		if objet:IsA("TextLabel") then
			vus[objet.Text] = (vus[objet.Text] or 0) + 1
		end
	end
	for texte, fois in
		{
			["ATTRAPE-SURPRISE"] = if O.fichier:find("modeles") then nil else 2, -- avec les modèles, les lettres sont en relief
			["Les chances"] = 1,
			["Traînée de pas"] = 1,
			["Peu commun"] = 1,
			["40 %"] = 2,
			["17,99 %"] = 1,
			[Regles.REGLE] = 1,
			["Comment gagner des tickets ?"] = 1,
			["Tir à la carabine : 5 à 30 par partie, 4 de plus en duel"] = 1,
			["Carrousel : 3 si le groupe réussit"] = 1,
			["Scène de talents : 5 par passage"] = 1,
			["Un essai : 150 tickets ou 500 pièces. Les chances sont les mêmes."] = 1,
		}
	do
		assert(vus[texte] == fois, `« {texte} » : {vus[texte]} fois`)
	end
	assert(not vus.VIP and not vus["0 %"], "le VIP n'est pas dans la machine")
	return nil
end)

essai("un tricheur n'obtient rien de plus", function()
	local sim = partie("Titre/Voix", "Ana", "Ben")
	for _, message in { { "MachinePayer", "tickets" }, { "MachineAttraper", 0, 0 }, { "MachinePasser" }, { "MachineEncore" }, { "MachinePince", 1, 1 } } do
		O.envoyer(sim, "Ben", table.unpack(message)) -- il n'est pas à la machine
	end
	sim.avancer(0.5)
	assert(tickets(sim, "Ben") == 1000 and not possede(sim, "Ben", "Titre/Voix"))
	venir(sim, "Ana", 1)
	O.envoyer(sim, "Ana", "MachinePasser")
	O.envoyer(sim, "Ana", "MachineAttraper", 0, 0)
	O.envoyer(sim, "Ana", "MachinePayer", "robux")
	O.envoyer(sim, "Ana", "MachinePayer", nil)
	sim.avancer(0.3)
	assert(phase(sim, 1) == "choix" and tickets(sim, "Ana") == 1000, "pas d'ouverture sans payer")
	O.envoyer(sim, "Ana", "MachinePayer", "tickets")
	O.envoyer(sim, "Ana", "MachinePayer", "tickets")
	O.envoyer(sim, "Ana", "MachinePayer", "pieces")
	sim.avancer(0.3)
	assert(tickets(sim, "Ana") == 800 and O.donner(sim, "Ana", "Pieces") >= 1000, "payé une seule fois")
	local avant = coteDe(sim, 1):GetAttribute("Pince")
	for _, faux in { { 0 / 0, 0 }, { "a", {} }, {} } :: { { any } } do
		sim.avancer(0.2)
		O.envoyer(sim, "Ana", "MachinePince", faux[1], faux[2])
	end
	assert(coteDe(sim, 1):GetAttribute("Pince") == avant)
	sim.avancer(0.2)
	O.envoyer(sim, "Ana", "MachinePince", 1e9, -1e9)
	local pince = coteDe(sim, 1):GetAttribute("Pince")
	assert(math.abs(pince.X) < Regles.LARGE + 0.01 and math.abs(pince.Z + Regles.PRES) < 0.01, "jamais hors de sa part")
	for _ = 1, 5 do
		O.envoyer(sim, "Ana", "MachinePasser")
		O.envoyer(sim, "Ana", "MachineAttraper", 0, 0)
	end
	sim.avancer(1)
	assert(phase(sim, 1) == "lot" and tickets(sim, "Ana") == 800, "ouverte une seule fois")
	return nil
end)

essai("la mythique : partir ne prive pas de la question, et rien n'est annoncé sans qu'elle soit posée", function()
	for _, quand in { "vise", "lot" } do
		local sim, ana = partie("Secret", "Ana", "Ben")
		venir(sim, "Ana", 1)
		payer(sim, "Ana", 1, "200 tickets")
		sim.avancer(0.5)
		if quand == "lot" then
			sim.toucher("Ana", O.bouton(ana, "Passer"))
			sim.avancer(1)
		end
		sim.toucher("Ana", O.bouton(ana, "Quitter"))
		sim.avancer(1)
		assert(possede(sim, "Ana", "Secret"), "le lot est à elle")
		local refus = O.bouton(ana, "Ne pas annoncer")
		assert(refus or quand == "vise", "elle peut encore refuser")
		if refus then
			sim.toucher("Ana", refus)
		end
		sim.avancer(Regles.ANNONCE + 0.5)
		assert(O.dernierMessage(sim, "Ben") == "", `partie pendant « {quand} » : {O.dernierMessage(sim, "Ben")}`)
	end
	return nil
end)

essai("la mythique : noire et étoilée, annoncée à tous sans dire ce que c'est, sauf si le gagnant refuse", function()
	for _, reponse in { "", "D'accord", "Ne pas annoncer" } do
		local sim, ana = partie("Secret", "Ana", "Ben")
		venir(sim, "Ana", 1)
		payer(sim, "Ana", 1, "200 tickets")
		sim.avancer(0.5)
		sim.toucher("Ana", O.bouton(ana, "Passer"))
		sim.avancer(0.7)
		local cote = coteDe(sim, 1)
		assert(cote:GetAttribute("Rarete") == "Mythique" and cote:GetAttribute("Lot") == "???", "les autres ne savent pas ce que c'est")
		local vus = sim.serveur.double(cote.Boule.Etoiles, ana):GetChildren()
		assert(#vus > 0 and vus[1].Transparency == 0, "étoilée")
		assert(O.dernierMessage(sim, "Ben") == "", O.dernierMessage(sim, "Ben"))
		assert(O.visible(O.menu(ana)[`Gagné : {Config.SECRET.nom} !`]), "elle, elle sait ce qu'elle a gagné")
		assert(O.bouton(ana, "Ne pas annoncer") and not O.bouton(ana, "Encore un essai"), "la question d'abord : la fenêtre du choix la cacherait")
		if reponse ~= "" then
			sim.toucher("Ana", O.bouton(ana, reponse))
			sim.avancer(0.1)
			assert(not O.bouton(ana, "Ne pas annoncer") and O.bouton(ana, "Encore un essai"), "répondu : elle peut rejouer")
		end
		sim.avancer(Regles.ANNONCE - 1.4)
		assert(O.dernierMessage(sim, "Ben") == "" and not O.bouton(ana, "Ne pas annoncer") and O.bouton(ana, "Encore un essai"), "la question s'en va juste avant l'annonce")
		sim.avancer(1.2)
		local recu = O.dernierMessage(sim, "Ben")
		assert(recu == (if reponse == "Ne pas annoncer" then "" else "Ana vient de gagner le lot le plus rare de la machine !"), recu)
		assert(not recu:find(Config.SECRET.nom))
	end
	return nil
end)

return essais
