-- Feu de camp : les coussins, la question et ses votes, la guimauve, la taille du feu et sa lumière.
local rbx = require("@lune/roblox")
local O = require("./outils")
local Feu = require("../src/commun/Feu")
local Buvettes = require("../src/commun/Buvettes")
local viser = require("../carte/outils").viser
local CFrame, V = rbx.CFrame, rbx.Vector3.new

local essais = {}
local function essai(nom: string, f: () -> string?)
	table.insert(essais, { nom, f })
end

-- 1. Outils de ces essais
local function foyer(monde: any): any
	return O.carte(monde).Coins.Feu
end
local function asseoir(sim: any, nom: string, place: number)
	sim.appuyer(nom, foyer(sim.serveur)["Coussin" .. place].Siege.Asseoir)
	sim.avancer(0.2)
	assert(O.siegeDe(sim.serveur, nom) == foyer(sim.serveur)["Coussin" .. place].Siege, nom .. " est au feu")
end
-- Des amis assis au feu, sur les premiers coussins. options : celles de sim.arriver.
local function veillee(noms: { string }, options: any): any
	local sim = O.nouveau()
	sim.pas = 1 / 20
	for i, nom in noms do
		sim.arriver(nom, options)
		asseoir(sim, nom, i)
	end
	return sim
end
local function numero(sim: any): number
	return foyer(sim.serveur):GetAttribute("FeuQuestion")
end
local function objet(monde: any, nom: string): any
	local perso = monde.parCle["perso:" .. nom]
	return perso and perso:FindFirstChildOfClass("Tool")
end
local function affiche(client: any): any
	return foyer(client).Lueur:FindFirstChildOfClass("BillboardGui")
end
local function lit(client: any, texte: string): any
	for _, o in affiche(client):GetDescendants() do
		if o:IsA("TextLabel") and o.Text:find(texte, 1, true) then
			return o
		end
	end
	return nil
end
local function toucher(sim: any, nom: string, texte: string)
	O.agir(sim, nom, texte)
	sim.avancer(0.1)
end
local function voit(client: any, texte: string): any -- un bouton de Roblox
	return O.prompt(client, texte)
end
-- Pose le bâton au-dessus du feu, attend, et le retire.
local function griller(sim: any, nom: string, secondes: number): string
	toucher(sim, nom, "Griller")
	sim.avancer(secondes - 0.1)
	toucher(sim, nom, "Retirer")
	return O.dernierMessage(sim, nom)
end
local function pareilles(a: any, b: any): boolean
	return math.abs(a.R - b.R) + math.abs(a.G - b.G) + math.abs(a.B - b.B) < 0.02
end
local function hauteur(client: any): number -- du bas à la pointe des flammes
	local haut = 0
	for _, piece in foyer(client).Flammes:GetDescendants() do
		if piece:IsA("BasePart") and piece.Transparency < 1 then
			local c, t = piece.CFrame, piece.Size / 2
			haut = math.max(haut, c.Position.Y + math.abs(c.RightVector.Y) * t.X + math.abs(c.UpVector.Y) * t.Y + math.abs(c.LookVector.Y) * t.Z)
		end
	end
	return haut
end

essai("huit coussins libres, qu'on rejoint à pied depuis le sentier, loin des autres conversations", function()
	local sim = O.nouveau()
	local carte = O.carte(sim.serveur)
	local feu, milieu = carte.Coins.Feu, V(-94, 0, 98.5)
	local loin = (V(-91, 0, 37) - milieu).Magnitude -- entre les deux dalles du débat
	for _, coin in carte.Coins:GetChildren() do
		if coin ~= feu then
			loin = math.min(loin, (coin.Lueur.Position * V(1, 0, 1) - milieu).Magnitude)
		end
	end
	assert(loin >= 60, "les conversations ne se mélangent pas : " .. loin)

	-- De proche en proche depuis le bout du sentier, sans traverser ce qui arrête un joueur (un stud de large de chaque côté).
	local murs = {}
	for _, p in carte:GetDescendants() do
		if p:IsA("BasePart") and p.CanCollide and p.Position.Y + p.Size.Magnitude / 2 > 1.1 and (p.Position * V(1, 0, 1) - milieu).Magnitude < 40 + p.Size.Magnitude then
			table.insert(murs, p)
		end
	end
	local function libre(x: number, z: number): boolean
		for _, p in murs do
			local d = p.CFrame:PointToObjectSpace(V(x, 2.5, z)):Abs() - p.Size / 2
			if math.max(d.X, d.Y, d.Z) < 1 then
				return false
			end
		end
		return true
	end
	local vus, file = { ["-84 90"] = true }, { { -84, 90 } }
	local sieges = {}
	for i = 1, Feu.PLACES do
		sieges[i] = feu["Coussin" .. i].Siege
		assert(not sieges[i].Occupant and sieges[i].Asseoir.Enabled)
	end
	local rejoints = {}
	for _, p in file do
		for i, siege in sieges do
			if (siege.Position - V(p[1], 3, p[2])).Magnitude < siege.Asseoir.MaxActivationDistance then
				rejoints[i] = true
			end
		end
		for _, pas in { { 1, 0 }, { -1, 0 }, { 0, 1 }, { 0, -1 } } do
			local x, z = p[1] + pas[1], p[2] + pas[2]
			if not vus[x .. " " .. z] and (V(x, 0, z) - milieu).Magnitude < 20 and libre(x, z) then
				vus[x .. " " .. z] = true
				table.insert(file, { x, z })
			end
		end
	end
	assert(#rejoints == Feu.PLACES, "coussins qu'on peut rejoindre : " .. #rejoints)
	assert(not vus["-94 98"] and not vus["-94 99"], "personne ne marche dans les flammes")
	return `au moins {math.round(loin)} studs`
end)

essai("les questions : courtes, toutes différentes, et jamais déjà posées dans la roue ou au débat", function()
	local vues = {}
	local function relever(t: any)
		for _, v in t do
			if type(v) == "table" then
				relever(v)
			elseif type(v) == "string" then
				vues[v:lower()] = "ailleurs"
			end
		end
	end
	relever(require("../src/commun/Roue") :: any)
	relever(require("../src/commun/Debat") :: any)
	assert(#Feu.QUESTIONS >= 40 and #Feu.QUESTIONS > Feu.ECART * 1.5, "assez de questions")
	for _, q in Feu.QUESTIONS do
		assert(not vues[q:lower()], `« {q} » : {vues[q:lower()]}`)
		vues[q:lower()] = "deux fois"
		assert(utf8.len(q) :: number <= 85 and q:match(" %?$"), q)
	end
	return #Feu.QUESTIONS .. " questions"
end)

essai("la question change toutes les 5 minutes, et c'est la même pour tous, même pour qui arrive au milieu", function()
	local sim = O.nouveau()
	sim.pas = 0.1
	local ana = sim.arriver("Ana")
	local suite, feu = { numero(sim) }, foyer(sim.serveur)
	feu:GetAttributeChangedSignal("FeuQuestion"):Connect(function()
		table.insert(suite, numero(sim))
	end)
	local fin = feu:GetAttribute("FeuFin")
	sim.avancer(140)
	local ben = sim.arriver("Ben")
	sim.avancer(1.2)
	for _, client in { ana, ben } do
		assert(lit(client, Feu.QUESTIONS[suite[1]]) and lit(client, "Nouvelle question dans 3 min"), "la même question, et le temps qui reste")
	end
	sim.avancer(140)
	assert(#suite == 1 and lit(ben, " s"), "pas avant l'heure")
	sim.avancer(20)
	assert(#suite == 2 and suite[2] ~= suite[1], "une nouvelle au bout de 5 minutes")
	assert(math.abs(feu:GetAttribute("FeuFin") - fin - Feu.DUREE) < 1.1)
	sim.avancer(1.1)
	for _, client in { ana, ben } do
		assert(lit(client, Feu.QUESTIONS[suite[2]]) and not lit(client, Feu.QUESTIONS[suite[1]]))
	end

	-- Beaucoup de changements à la suite : aucune ne revient avant vingt autres.
	asseoir(sim, "Ana", 1)
	for _ = 1, 60 do
		O.actifs(sim)
		sim.avancer(Feu.PAUSE + 0.2)
		O.envoyer(sim, "Ana", "FeuAutre", numero(sim), true)
	end
	assert(#suite == 62, "changements : " .. #suite)
	for i, q in suite do
		for j = math.max(1, i - Feu.ECART), i - 1 do
			assert(suite[j] ~= q, `la question {q} revient après {i - j} autres`)
		end
	end
	return nil
end)

essai("« Autre question » : il faut plus de la moitié des joueurs assis, à 1, 2, 3, 4 et 8", function()
	local noms = {}
	for i = 1, 8 do
		noms[i] = "J" .. i
	end
	local sim = veillee({}, nil)
	for assis, voulu in { 1, 2, 2, 3, 3, 4, 4, 5 } do
		sim.arriver(noms[assis], { fantome = true })
		asseoir(sim, noms[assis], assis)
		sim.avancer(Feu.PAUSE)
		local avant = numero(sim)
		for i = 1, voulu do
			assert(numero(sim) == avant and foyer(sim.serveur):GetAttribute("FeuPour") == i - 1, `{i - 1} voix sur {assis} : rien ne change`)
			O.envoyer(sim, noms[i], "FeuAutre", avant, true)
		end
		assert(numero(sim) ~= avant and foyer(sim.serveur):GetAttribute("FeuPour") == 0, `{voulu} voix sur {assis} : une autre question, et tout repart à zéro`)
		assert(not O.donner(sim, "J1", "FeuVote"))
	end
	return nil
end)

essai("le vote : son bouton, le retirer, se lever, partir, le double appui et la pause de lecture", function()
	local sim = veillee({ "Ana", "Ben", "Clo", "Dan" }, nil)
	local ana, ben, feu = sim.clientDe.Ana, sim.clientDe.Ben, foyer(sim.serveur)
	sim.avancer(Feu.PAUSE)
	local avant = numero(sim)
	toucher(sim, "Ana", "Autre question")
	sim.avancer(1)
	assert(lit(ben, "1 voix sur 3 pour changer") and voit(ana, "Annuler mon vote") and voit(ben, "Autre question"))
	toucher(sim, "Ana", "Annuler mon vote")
	assert(feu:GetAttribute("FeuPour") == 0 and voit(ana, "Autre question"), "un deuxième appui le retire")
	sim.avancer(1)
	sim.appuyer("Ana", voit(ana, "Autre question"))
	sim.avancer(0.1)
	sim.appuyer("Ana", voit(ana, "Annuler mon vote"))
	sim.avancer(0.1)
	assert(feu:GetAttribute("FeuPour") == 1, "un doigt qui tremble ne vote qu'une fois")

	-- Debout, plus de voix ni de bouton. Et ceux qui restent sont recomptés.
	toucher(sim, "Ben", "Autre question")
	sim.sauter("Ana")
	sim.avancer(1)
	assert(feu:GetAttribute("FeuPour") == 1 and feu:GetAttribute("FeuAssis") == 3 and numero(sim) == avant, "Ana se lève avec sa voix")
	assert(not voit(ana, "Autre question") and not voit(ana, "Griller") and not O.donner(sim, "Ana", "FeuVote"))
	O.envoyer(sim, "Ana", "FeuAutre", avant, true)
	assert(feu:GetAttribute("FeuPour") == 1, "un joueur debout ne vote pas")
	sim.partir("Ben")
	sim.avancer(0.6)
	assert(feu:GetAttribute("FeuPour") == 0 and feu:GetAttribute("FeuAssis") == 2, "parti avec sa voix")
	toucher(sim, "Clo", "Autre question")
	assert(numero(sim) == avant, "1 sur 2")
	sim.sauter("Dan")
	sim.avancer(0.1)
	assert(numero(sim) ~= avant, "Clo reste seule, et elle avait voté : 1 sur 1")

	-- Une majorité trop rapide attend la fin des 5 secondes, puis compte.
	local lue = numero(sim)
	O.envoyer(sim, "Clo", "FeuAutre", avant, true)
	assert(not O.donner(sim, "Clo", "FeuVote"), "un vote en retard, pour la question d'avant, ne compte pas")
	sim.avancer(0.5)
	toucher(sim, "Clo", "Autre question")
	assert(numero(sim) == lue and lit(sim.clientDe.Clo, "dans un instant"), "on a le temps de la lire")
	sim.avancer(Feu.PAUSE + 0.5)
	assert(numero(sim) ~= lue)
	return nil
end)

essai("la guimauve : blanche, dorée, brune ou brûlée, et retirée toute seule si on l'oublie", function()
	local sim = veillee({ "Ana", "Ben" }, nil)
	local ana, ben = sim.clientDe.Ana, sim.clientDe.Ben
	local argent = O.donner(sim, "Ana", "Pieces")
	for i, cas in { { 2, "blanche" }, { 6.2, "doree" }, { 8.8, "brune" }, { 11, "brulee" }, { 14, "brulee" } } do
		local vues, debut, avant = {}, sim.heure, #sim.emissions
		toucher(sim, "Ana", "Griller une guimauve")
		assert(objet(sim.serveur, "Ana"):GetAttribute("FeuGrille") and voit(ana, "Retirer"), "le bâton est au-dessus du feu")
		assert(not O.bouton(ana, "Manger") and not voit(ana, "Autre question") and not voit(ana, "Griller"), "un seul bouton : retirer")
		O.envoyer(sim, "Ana", "BuvetteManger")
		O.envoyer(sim, "Ana", "BuvetteOffrir", sim.serveur.parCle["joueur:Ben"])
		local bout = objet(sim.serveur, "Ana").Handle.CFrame:PointToWorldSpace(V(0, 1.5, 0)) - V(-94, 0, 98.5)
		assert((bout * V(1, 0, 1)).Magnitude < 4 and bout.Y > 1.8 and bout.Y < 4.5, `la guimauve est au bord des flammes : {bout}`)
		while sim.heure - debut < cas[1] - 0.1 and O.donner(sim, "Ana", "FeuGrille") do
			sim.avancer(0.5)
			local g = objet(ben, "Ana")
			table.insert(vues, g.Guimauve__Var.Color)
			local flamme = g:FindFirstChild("Guimauve__BraiseN")
			assert(not flamme or (flamme.Transparency < 1) == (sim.heure - debut > 10.1) or math.abs(sim.heure - debut - 10.1) < 0.3, "elle prend feu à 10 secondes")
		end
		if i < 5 then
			toucher(sim, "Ana", "Retirer")
		end
		local g, cuisson = objet(sim.serveur, "Ana"), Feu.cuisson(cas[1])
		assert(cuisson.nom == cas[2] and O.dernierMessage(sim, "Ana") == cuisson.texte, `{cas[1]} s : « {O.dernierMessage(sim, "Ana")} »`)
		assert(not g:GetAttribute("FeuGrille") and not g:FindFirstChild("Guimauve__BraiseN") and g.Grip == CFrame.new(), "elle revient, et ne brûle plus")
		for _, client in { ana, ben } do
			assert(pareilles(objet(client, "Ana").Guimauve__Var.Color, g.Guimauve__Var.Color), "la même couleur chez tous")
		end
		assert(#vues < 8 or O.luminance(vues[#vues]) < O.luminance(vues[1]) - 0.25, "le voisin l'a vue dorer petit à petit")
		assert((#sim.emissions > avant) == (cas[2] == "doree"), "des étincelles seulement pour la parfaite")
		sim.avancer(0.2)
		assert(O.bouton(ana, "Manger") and voit(ana, "Offrir ta guimauve") and not voit(ana, "Griller"), "ensuite, c'est une gourmandise")
		for _ = 1, 3 do
			sim.avancer(1.2)
			toucher(sim, "Ana", "Manger")
		end
		sim.avancer(1)
		assert(not objet(sim.serveur, "Ana") and voit(ana, "Griller"))
		sim.avancer(Feu.ENTRE_GUIMAUVES)
	end
	assert(O.donner(sim, "Ana", "Pieces") >= argent, "c'est gratuit")

	-- Deux appuis à la suite n'en donnent qu'une, et la suivante attend un peu.
	toucher(sim, "Ana", "Griller")
	O.envoyer(sim, "Ana", "FeuGriller")
	sim.appuyer("Ana", voit(ana, "Retirer"))
	sim.avancer(0.2)
	assert(O.donner(sim, "Ana", "FeuGrille"), "le deuxième appui d'un doigt pressé ne la retire pas")
	sim.avancer(1)
	toucher(sim, "Ana", "Retirer")
	for _ = 1, 3 do
		O.envoyer(sim, "Ana", "BuvetteManger")
		sim.avancer(1.2)
	end
	O.envoyer(sim, "Ana", "FeuGriller")
	assert(not objet(sim.serveur, "Ana") and O.dernierMessage(sim, "Ana"):find("encore quelques secondes"), "8 secondes d'une guimauve à l'autre")
	return nil
end)

essai("se lever, mourir ou partir en grillant : le bâton disparaît et rien ne reste coincé", function()
	local sim = veillee({ "Ana", "Ben" }, nil)
	local ana = sim.clientDe.Ana
	local function propre(quoi: string)
		for _, o in sim.serveur.jeu:GetDescendants() do
			assert(not (o:IsA("Tool") and o.Name == "Guimauve" and o:FindFirstAncestorOfClass("Workspace")), quoi .. " : un bâton traîne")
		end
		assert(not O.donner(sim, "Ana", "FeuGrille") and not O.donner(sim, "Ana", "BuvettePlat") and not O.donner(sim, "Ana", "FeuPlace"), quoi)
		assert(not voit(ana, "Retirer") and not voit(ana, "Griller") and not O.bouton(ana, "Manger"), quoi .. " : plus de boutons")
	end
	local camera = ana.camera.CameraType
	toucher(sim, "Ana", "Griller")
	assert(ana.camera.CameraType == camera, "la caméra reste au joueur")
	sim.avancer(3)
	sim.sauter("Ana")
	sim.avancer(1)
	propre("levée")
	assert(O.marcher(sim, "Ana", V(-84, 3, 88)), "elle marche")
	sim.avancer(Feu.ENTRE_GUIMAUVES)

	asseoir(sim, "Ana", 1)
	toucher(sim, "Ana", "Griller")
	sim.avancer(3)
	sim.serveur.parCle["humanoid:Ana"].Health = 0
	sim.avancer(1)
	propre("morte")
	sim.avancer(Feu.CUISSON)
	propre("bien plus tard")
	if not sim.serveur.parCle["perso:Ana"].Parent or sim.serveur.parCle["humanoid:Ana"].Health == 0 then
		sim.reapparaitre("Ana")
		sim.avancer(1)
	end

	asseoir(sim, "Ana", 1)
	toucher(sim, "Ana", "Griller")
	sim.partir("Ana")
	sim.avancer(Feu.CUISSON + 1)
	assert(foyer(sim.serveur):GetAttribute("FeuAssis") == 1 and not foyer(sim.serveur).Coussin1.Siege.Occupant, "sa place est rendue")
	sim.arriver("Clo")
	asseoir(sim, "Clo", 1)
	toucher(sim, "Clo", "Griller")
	assert(objet(sim.serveur, "Clo"), "la place sert à la suivante")
	return nil
end)

essai("offrir une guimauve à son voisin assis : il accepte ou il refuse", function()
	local sim = veillee({ "Ana", "Ben", "Clo" }, nil)
	griller(sim, "Ana", 6.2)
	local g = objet(sim.serveur, "Ana")
	local couleur = g.Guimauve__Var.Color
	toucher(sim, "Ana", "Offrir")
	assert(O.menu(sim.clientDe.Ben)["Ana t'offre une guimauve grillée !"], "son voisin est à portée")
	sim.avancer(1)
	toucher(sim, "Ben", "Refuser")
	assert(objet(sim.serveur, "Ana") == g and not objet(sim.serveur, "Ben"), "refusée : elle la garde")
	sim.avancer(Buvettes.ENTRE_OFFRES + 0.1)
	toucher(sim, "Ana", "Offrir")
	toucher(sim, "Ben", "Accepter")
	sim.avancer(1)
	assert(objet(sim.serveur, "Ben") == g and not objet(sim.serveur, "Ana"), "acceptée : la même change de main")
	for _, client in sim.clients do
		local vue = objet(client, "Ben")
		assert(pareilles(vue.Guimauve__Var.Color, couleur) and vue.Guimauve__Var.Transparency == 0, "toujours dorée, chez tout le monde")
	end
	assert(O.siegeDe(sim.serveur, "Ben") and O.bouton(sim.clientDe.Ben, "Manger") and voit(sim.clientDe.Ana, "Griller"), "et chacun reste assis")

	-- Celui qui tient déjà son bâton au-dessus du feu n'en reçoit pas une deuxième.
	sim.avancer(5)
	toucher(sim, "Ana", "Griller")
	O.envoyer(sim, "Ben", "BuvetteOffrir", sim.serveur.parCle["joueur:Ana"])
	sim.avancer(0.2)
	assert(not O.bouton(sim.clientDe.Ana, "Accepter") and objet(sim.serveur, "Ben") == g)
	return nil
end)

essai("messages trafiqués : rien ne casse, rien ne s'obtient", function()
	local sim = veillee({ "Ana", "Ben", "Clo" }, nil)
	sim.arriver("Dan") -- debout, à l'entrée
	sim.avancer(Feu.PAUSE)
	local avant, feu = numero(sim), foyer(sim.serveur)
	O.envoyer(sim, "Dan", "FeuGriller")
	O.envoyer(sim, "Dan", "FeuRetirer", 0)
	O.envoyer(sim, "Dan", "FeuAutre", avant, true)
	for _, n in { "Guimauve", 5, 5.5, -1, 0 / 0 } do
		O.envoyer(sim, "Dan", "BuvetteAcheter", n)
		O.envoyer(sim, "Dan", "BuvettePreparer", n)
	end
	assert(not objet(sim.serveur, "Dan") and feu:GetAttribute("FeuPour") == 0, "debout, rien")
	for _, v in { 0 / 0, math.huge, -1, "1", true, {}, avant + 0.5 } :: { any } do
		O.envoyer(sim, "Ana", "FeuAutre", v, true)
		O.envoyer(sim, "Ana", "FeuAutre", avant, v)
		O.envoyer(sim, "Ana", "FeuRetirer", v)
	end
	O.envoyer(sim, "Ana", "FeuAutre")
	O.envoyer(sim, "Ana", "FeuGriller", 0 / 0, {})
	sim.avancer(1)
	assert(feu:GetAttribute("FeuPour") <= 1 and numero(sim) == avant, "une voix au plus par joueur")
	-- Une heure inventée ne donne pas la guimauve parfaite : c'est l'heure du serveur qui compte.
	local debut = O.donner(sim, "Ana", "FeuGrille")
	assert(debut, "elle grille bien")
	sim.avancer(2)
	O.envoyer(sim, "Ana", "FeuRetirer", debut + 6)
	assert(O.dernierMessage(sim, "Ana") == Feu.CUISSONS[1].texte, "encore blanche : " .. O.dernierMessage(sim, "Ana"))
	O.envoyer(sim, "Ben", "FeuGriller")
	sim.avancer(3)
	O.envoyer(sim, "Ben", "FeuRetirer", 0 / 0)
	assert(O.dernierMessage(sim, "Ben") == Feu.CUISSONS[1].texte)
	return nil
end)

essai("plus il y a de joueurs assis, plus le feu grandit, jusqu'à huit ; animations réduites : tout est fixe", function()
	local sim = O.nouveau()
	sim.pas = 1 / 20
	local ana, dan = sim.arriver("Ana"), sim.arriver("Dan", { mouvementReduit = true })
	local loin = sim.arriver("Loin")
	for _, client in { ana, dan } do
		client.camera.CFrame, client.camera.Focus = viser(V(-80, 12, 80), V(-94, 3, 98.5)), CFrame.new(-94, 3, 98.5)
	end
	loin.camera.CFrame, loin.camera.Focus = CFrame.new(0, 10, 60), CFrame.new(0, 4, 50)
	sim.avancer(3)
	local function moyenne(client: any): number
		local total, n = 0, 0
		sim.avancer(4, function()
			total, n = total + hauteur(client), n + 1
		end)
		return total / n
	end
	local vide, portee = moyenne(ana), foyer(ana).Lueur.PointLight.Range
	local avant = vide
	for i = 1, Feu.PLACES do
		sim.arriver("J" .. i, { fantome = true })
		local saut, h = 0, hauteur(ana)
		sim.appuyer("J" .. i, foyer(sim.serveur)["Coussin" .. i].Siege.Asseoir)
		sim.avancer(2, function()
			saut, h = math.max(saut, math.abs(hauteur(ana) - h)), hauteur(ana)
		end)
		assert(saut < 0.35, "il grandit en douceur : " .. saut)
		local maintenant = moyenne(ana)
		assert(maintenant > avant + 0.15, `{i} assis : {maintenant} après {avant}`)
		avant = maintenant
	end
	local plein, large = avant, foyer(ana).Lueur.PointLight.Range
	assert(plein / vide > 1.7, `de {vide} à {plein} studs`)
	assert(portee >= 20 and portee < 24.5 and large > 31.5 and large <= 32, `la lumière porte de {portee} à {large} studs`)
	assert(Feu.taille(8) == Feu.taille(40), "une taille maximale")
	local bas = affiche(ana)
	assert(bas.Parent.Position.Y + bas.StudsOffsetWorldSpace.Y > plein + 0.2, "la question est au-dessus des flammes, même au plus grand")

	-- Réduites : la même taille, mais plus rien ne bouge ni ne varie.
	local function photo(client: any): string
		local t = { foyer(client).Lueur.PointLight.Brightness }
		for _, p in foyer(client):GetDescendants() do
			if p:IsA("BasePart") then
				table.insert(t, `{p.Position} {p.Size} {p.Transparency}`)
			end
		end
		return table.concat(t, "\n")
	end
	local fixe, vif = photo(dan), photo(ana)
	assert(math.abs(hauteur(dan) - plein) < 0.5, "aussi grand que chez les autres")
	for _ = 1, 20 do
		sim.avancer(0.35)
		assert(photo(dan) == fixe, "animations réduites : fixe")
	end
	assert(photo(ana) ~= vif, "chez Ana, il vit")

	-- De loin, la question s'efface avant de gêner.
	assert(affiche(ana).Enabled and not affiche(loin).Enabled)
	return `flammes : {string.format("%.1f", vide)} studs sans personne, {string.format("%.1f", plein)} à huit`
end)

essai("la lumière : 30 secondes sans le moindre éclat, jamais noire", function()
	local sim = O.nouveau()
	local ana = sim.arriver("Ana")
	ana.camera.CFrame, ana.camera.Focus = viser(V(-80, 12, 80), V(-94, 3, 98.5)), CFrame.new(-94, 3, 98.5)
	sim.avancer(1)
	-- Un éclat : la lumière monte puis redescend d'au moins 5 % de sa force.
	local lampe, mini, maxi, eclats, creux, bosse = foyer(ana).Lueur.PointLight, math.huge, 0, 0, math.huge, 0
	sim.avancer(30, function()
		local force = lampe.Brightness
		mini, maxi = math.min(mini, force), math.max(maxi, force)
		creux, bosse = math.min(creux, force), math.max(bosse, force)
		if bosse > creux * 1.05 and force < bosse * 0.95 then
			eclats += 1
			creux, bosse = force, force
		end
	end)
	assert(eclats > 0 and eclats / 30 < 1, "variations par seconde : " .. eclats / 30)
	assert(mini > 0.7 and maxi <= 1.3 and maxi / mini < 1.25, `force de {mini} à {maxi}`)
	return `{string.format("%.1f", eclats / 30)} variation douce par seconde, force de {string.format("%.2f", mini)} à {string.format("%.2f", maxi)}`
end)

return essais
