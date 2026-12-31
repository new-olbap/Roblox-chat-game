local rbx = require("@lune/roblox")
local O = require("./outils")
local Regles = require("../src/commun/Debat")
local CFrame, V = rbx.CFrame, rbx.Vector3.new

local essais = {}
local function essai(nom: string, f: () -> string?)
	table.insert(essais, { nom, f })
end

-- Un serveur, et des joueurs qui ne font que voter : pas besoin de leur appareil.
local function foire(votants: { string }): (any, any)
	local sim = O.nouveau()
	sim.pas = 1 / 20 -- un débat dure 100 secondes
	for _, nom in votants do
		sim.arriver(nom, { fantome = true })
	end
	sim.avancer(1)
	return sim, O.carte(sim.serveur).Debat
end
-- Place un joueur à cet endroit, vu depuis l'écran : x vers la gauche de qui le regarde, z en s'éloignant.
local function poser(sim: any, nom: string, x: number, z: number)
	local ecran = O.carte(sim.serveur).Debat.Ecran.CFrame
	O.corps(sim.clientDe[nom] or sim.serveur, nom).CFrame = ecran * CFrame.new(x, 3.4 - ecran.Position.Y, -z)
end
-- « A » ou « B » : au milieu de cette dalle. Rien : à côté.
local function aller(sim: any, camp: string?, ...: string)
	for _, nom in { ... } do
		poser(sim, nom, if camp == "A" then 10 elseif camp == "B" then -10 else 0, if camp then 11 else 22)
	end
end
-- Avance jusqu'au début de cette étape, puis laisse le temps à chacun de la voir. Rend l'heure où elle a commencé.
local function jusqua(sim: any, phase: string): number
	local debat, limite = O.carte(sim.serveur).Debat, sim.heure + 130
	while debat:GetAttribute("Phase") ~= phase do
		assert(sim.heure < limite, "jamais arrivé à " .. phase)
		sim.avancer(sim.pas)
	end
	local debut = sim.heure
	sim.avancer(0.3)
	return debut
end
local function vote(debat: any): string
	return `{debat:GetAttribute("A")} contre {debat:GetAttribute("B")}, convaincus {debat:GetAttribute("ConvaincusA")} et {debat:GetAttribute("ConvaincusB")}`
end
local function egal(vu: any, voulu: any)
	assert(vu == voulu, `ligne {debug.info(2, "l")} : « {vu} » au lieu de « {voulu} »`)
end
-- Les textes de l'écran de débat, tels que ce joueur les voit.
local function ecran(client: any): { [string]: string }
	local t = {}
	for _, objet in O.carte(client).Debat.Ecran.Gui:GetChildren() do
		if objet:IsA("TextLabel") then
			t[objet.Name] = objet.Text
		end
	end
	return t
end
local function confettis(client: any): { any }
	local t = {}
	for _, objet in O.carte(client).Debat:GetChildren() do
		if objet.Name == "Confetti" then
			table.insert(t, objet)
		end
	end
	return t
end
-- Combien de fois chaque son du débat a été joué chez ce joueur.
local function sons(sim: any, client: any): { [string]: number }
	local t = setmetatable({}, { __index = function()
		return 0
	end })
	for _, s in sim.sons do
		if s.monde == client then
			t[s.son.Name] += 1
		end
	end
	return t :: any
end
local function carreaux(client: any, camp: string): { any }
	local t = {}
	for _, objet in O.carte(client).Debat["Camp" .. camp]:GetChildren() do
		if objet.Name:match("^Carreau") then
			table.insert(t, objet)
		end
	end
	assert(#t == 20, "carreaux trouvés : " .. #t)
	return t
end
local function eclat(client: any, camp: string): number
	local somme = 0
	for _, c in carreaux(client, camp) do
		somme += O.luminance(c.Color)
	end
	return somme / 20
end
local function bandeau(client: any): any -- celui du débat, s'il se voit
	for _, objet in client.joueur.PlayerGui.Fete:GetDescendants() do
		if objet:IsA("TextLabel") and objet.LayoutOrder == 40 and O.visible(objet) then
			return objet
		end
	end
	return nil
end

essai("50 questions courtes et toutes différentes, sans un signe que la police de l'écran n'a pas", function()
	egal(#Regles.QUESTIONS, 50)
	local vues, longues = {}, { 0, 0, 0 }
	for _, question in Regles.QUESTIONS do
		egal(#question, 3)
		for i, texte in question do
			local signes = utf8.len(texte) :: number
			longues[i] = math.max(longues[i], signes)
			assert(signes > 0 and signes <= (if i == 1 then 60 else 22), `trop long : {texte}`)
			egal(texte:gsub("[%w ?!:.,'-]", ""):gsub("[àâçèéêëîïôùûœÀÇÉ]", ""), "")
		end
		assert(question[1]:match("[^ ] %?$"), `une question finit par « ? » : {question[1]}`)
		assert(question[2] ~= question[3] and not vues[question[1]], `posée deux fois : {question[1]}`)
		vues[question[1]] = true
	end
	return `au plus {longues[1]} signes, réponses {longues[2]} et {longues[3]}`
end)

essai("un débat entier à six : deux changent de camp, leur nouveau camp gagne", function()
	local sim, debat = foire({ "Ben", "Clo", "Dan", "Eva", "Fay", "Gus" })
	local ana = sim.arriver("Ana") -- elle regarde
	aller(sim, nil, "Ana")
	sim.avancer(0.5)
	local numero = debat:GetAttribute("Question")
	local question = Regles.QUESTIONS[numero]
	local vu = ecran(ana)
	egal(debat:GetAttribute("Phase"), "Attente")
	egal(vu.Consigne, "LE DÉBAT : place-toi sur une dalle !")
	egal((vu.Question:gsub("\n", " ")), question[1])
	egal(vu.ReponseA, question[2])
	egal(vu.ReponseB, question[3])
	egal(vu.PartA .. vu.VotesA .. vu.PartB .. vu.VotesB, "")
	for camp, i in { A = 2, B = 3 } do
		egal(O.carte(ana).Debat["Camp" .. camp].Ecran.Gui.Reponse.Text, question[i])
	end

	aller(sim, "A", "Ben", "Clo")
	aller(sim, "B", "Dan", "Eva", "Fay", "Gus")
	table.clear(sim.sons)
	local debuts = { jusqua(sim, "Choix") }
	sim.avancer(2)
	vu = ecran(ana)
	egal(vote(debat), "2 contre 4, convaincus 0 et 0")
	egal(vu.Consigne, "Choisis ton camp ! 18 s")
	egal(`{vu.PartA} {vu.VotesA} {vu.PartB} {vu.VotesB}`, "33 % 2 votes 67 % 4 votes")
	local barre
	for _, objet in O.carte(ana).Debat.Ecran.Gui:GetDescendants() do
		barre = barre or (objet:IsA("Frame") and math.abs(objet.Size.X.Scale - 1 / 3) < 0.01 and objet)
	end
	assert(barre, "une barre remplie au tiers")

	table.insert(debuts, jusqua(sim, "Discussion"))
	egal(ecran(ana).Consigne, "Convaincs les autres ! 60 s")
	sim.avancer(30)
	aller(sim, "A", "Dan")
	sim.avancer(1)
	egal(vote(debat), "3 contre 3, convaincus 1 et 0")
	egal(ecran(ana).ConvaincusA, "+1 convaincu")
	assert(math.abs(barre.Size.X.Scale - 0.5) < 0.01, "la barre suit les votes")

	table.insert(debuts, jusqua(sim, "Vote"))
	egal(ecran(ana).Consigne, "Dernier vote ! 10 s")
	sim.avancer(9.4) -- Fay se décide dans la dernière demi-seconde
	local brillaitA, brillaitB = eclat(ana, "A"), eclat(ana, "B")
	aller(sim, "A", "Fay")
	table.insert(debuts, jusqua(sim, "Resultat"))
	egal(vote(debat), "4 contre 2, convaincus 2 et 0")
	vu = ecran(ana)
	egal(vu.Question, `Le camp {question[2]}\na convaincu 2 personnes !`)
	egal(vu.ConvaincusA, "+2 convaincus")
	local gui = O.carte(ana).Debat.Ecran.Gui
	assert(gui.ReponseB.TextTransparency > 0.3 and gui.ReponseA.TextTransparency == 0, "le camp perdant s'éteint")
	local pluie = confettis(ana)
	assert(#pluie >= 40, "confettis : " .. #pluie)
	local c, depart = pluie[1].Color, pluie[1].Position
	assert(c.R > 1.5 * math.max(c.G, c.B), "ils ont le rouge du camp gagnant, plus ou moins clair")
	aller(sim, nil, "Ben", "Clo")
	sim.avancer(1)
	assert((pluie[1].Position - depart).Magnitude > 1 and pluie[1].Position.Y > 1, "ils volent")
	egal(vote(debat), "4 contre 2, convaincus 2 et 0") -- le score final ne bouge plus
	assert(eclat(ana, "A") > brillaitA and eclat(ana, "B") < brillaitB, "la dalle gagnante brille, l'autre s'éteint")
	sim.avancer(3)
	egal(#confettis(ana), 0)

	table.insert(debuts, jusqua(sim, "Choix"))
	for i, duree in { 20, 60, 10, 10 } do
		assert(math.abs(debuts[i + 1] - debuts[i] - duree) < 0.2, `étape {i} : {debuts[i + 1] - debuts[i]} s`)
	end
	egal(debat:GetAttribute("Question"), numero % 50 + 1)
	egal(vote(debat), "2 contre 2, convaincus 0 et 0") -- on repart de zéro
	local entendus = sons(sim, ana)
	egal(`{entendus.depart} {entendus.vote} {entendus.gagne} {entendus.confettis} {entendus.applaudir} {entendus.rebours}`, "3 1 1 1 0 9")
	return nil
end)

essai("égalité : autant de convaincus de chaque côté, ou personne", function()
	local sim, debat = foire({ "Ben", "Clo" })
	local ana = sim.arriver("Ana")
	aller(sim, "A", "Ben")
	aller(sim, "B", "Clo")
	jusqua(sim, "Discussion")
	aller(sim, "A", "Clo")
	aller(sim, "B", "Ben")
	jusqua(sim, "Resultat")
	egal(vote(debat), "1 contre 1, convaincus 1 et 1")
	egal(ecran(ana).Question, "Égalité !\n1 partout.")
	jusqua(sim, "Discussion")
	jusqua(sim, "Resultat")
	egal(vote(debat), "1 contre 1, convaincus 0 et 0")
	egal(ecran(ana).Question, "Égalité !\nPersonne n'a changé d'avis.")
	local gui = O.carte(ana).Debat.Ecran.Gui
	assert(gui.ReponseA.TextTransparency == 0 and gui.ReponseB.TextTransparency == 0, "aucun camp ne s'éteint")
	assert(#confettis(ana) == 0 and sons(sim, ana).confettis == 0, "pas de confettis")
	return nil
end)

essai("on compte ceux qui ont voté les deux fois : pas qui part, meurt, s'assoit, joue ailleurs ou arrive après", function()
	local sim, debat = foire({ "Ben", "Clo", "Dan", "Eva", "Fay", "Gus", "Hal" })
	local serveur = sim.serveur
	aller(sim, "A", "Ben")
	aller(sim, "B", "Clo", "Dan", "Eva", "Fay", "Gus")
	jusqua(sim, "Discussion")
	aller(sim, "A", "Clo", "Dan", "Eva", "Fay", "Gus", "Hal") -- Hal n'avait pas voté
	sim.avancer(1)
	egal(vote(debat), "7 contre 0, convaincus 5 et 0")
	sim.partir("Clo")
	serveur.parCle["humanoid:Dan"].Health = 0
	serveur.jouer(function(env)
		local siege = env.Instance.new("Seat")
		siege.Anchored, siege.CFrame, siege.Parent = true, debat.DalleA.CFrame + V(4, 1, 0), env.workspace
		siege:Sit(serveur.parCle["humanoid:Eva"])
	end)
	local Noyau = serveur.require(serveur.jeu.ServerScriptService.Serveur.Noyau)
	assert(Noyau.installer(serveur.parCle["joueur:Fay"], "Essai", nil, function() end))
	sim.avancer(1)
	egal(vote(debat), "3 contre 0, convaincus 1 et 0")
	egal(O.donner(sim, "Gus", "DebatCamp"), "A")
	egal(O.donner(sim, "Eva", "DebatCamp"), nil)
	jusqua(sim, "Resultat")
	egal(vote(debat), "3 contre 0, convaincus 1 et 0")
	return nil
end)

essai("on vote debout sur la dalle : un super saut compte encore, voler plus haut non", function()
	local sim, debat = foire({ "Ben" })
	for _, cas in { { 3, "A" }, { 15, "A" }, { 20 }, { 40 } } do
		O.corps(sim.serveur, "Ben").CFrame = CFrame.new(debat.DalleA.Position + V(0, cas[1], 0))
		sim.avancer(0.6)
		egal(O.donner(sim, "Ben", "DebatCamp"), cas[2])
	end
	return nil
end)

essai("tout seul : « appelle quelqu'un ! », et la question reste jusqu'à ce qu'on soit deux", function()
	local sim, debat = foire({ "Ben", "Clo" })
	local ana = sim.arriver("Ana")
	local numero = debat:GetAttribute("Question")
	aller(sim, "A", "Ben")
	local debut = jusqua(sim, "Choix")
	assert(not ecran(ana).Consigne:match("deux"), "d'abord, on le laisse choisir")
	for tour = 1, 2 do
		sim.avancer(debut + 20 * tour + 1.5 - sim.heure)
		egal(debat:GetAttribute("Phase"), "Choix")
		egal(ecran(ana).Consigne, "Il faut être deux pour débattre : appelle quelqu'un ! 19 s")
	end
	aller(sim, "A", "Clo") -- même dans le même camp, on peut parler
	sim.avancer(1)
	egal(ecran(ana).Consigne, "Choisis ton camp ! 18 s")
	assert(math.abs(jusqua(sim, "Discussion") - debut - 60) < 0.2, "le débat part à la fin des 20 secondes")
	egal(debat:GetAttribute("Question"), numero)
	return nil
end)

essai("plus personne : retour à l'attente, et la question ne change que si on l'a débattue", function()
	local sim, debat = foire({ "Ben", "Clo" })
	local ana = sim.arriver("Ana")
	local numero = debat:GetAttribute("Question")
	aller(sim, "B", "Ben")
	jusqua(sim, "Choix")
	aller(sim, nil, "Ben")
	jusqua(sim, "Attente")
	egal(debat:GetAttribute("Question"), numero)
	sim.avancer(30)
	egal(debat:GetAttribute("Phase"), "Attente")
	aller(sim, "B", "Ben", "Clo")
	jusqua(sim, "Discussion")
	aller(sim, nil, "Ben", "Clo")
	table.clear(sim.sons)
	jusqua(sim, "Attente")
	egal(debat:GetAttribute("Question"), numero % 50 + 1)
	egal(ecran(ana).Consigne, "LE DÉBAT : place-toi sur une dalle !")
	egal(sons(sim, ana).applaudir, 0) -- aucun verdict s'il ne reste personne
	return nil
end)

essai("arrivée en plein débat : le bon écran tout de suite, sans son ni confettis en retard", function()
	local sim, debat = foire({ "Ben", "Clo", "Dan" })
	local ana = sim.arriver("Ana")
	aller(sim, "A", "Ben", "Dan")
	aller(sim, "B", "Clo")
	for i, phase in { "Choix", "Discussion", "Vote", "Resultat" } do
		jusqua(sim, phase)
		if phase == "Discussion" then
			aller(sim, "B", "Dan")
		end
		sim.avancer(5)
		local nom = "Eli" .. i
		local eli = sim.arriver(nom)
		sim.avancer(0.2)
		local vu, voulu = ecran(eli), ecran(ana)
		for objet, texte in voulu do
			egal(vu[objet], texte)
		end
		assert(voulu.Consigne:match("%d s$"), voulu.Consigne)
		local entendus = sons(sim, eli)
		egal(entendus.depart + entendus.vote + entendus.gagne + entendus.confettis, 0)
		egal(#confettis(eli), 0)
		sim.partir(nom)
	end
	egal(vote(debat), "1 contre 2, convaincus 0 et 1")
	return nil
end)

essai("la dalle éclaire plus fort à chaque votant, et le carreau sous ses pieds s'allume", function()
	local sim = foire({ "Ben", "Clo", "Dan", "Eva" })
	local ana, bob = sim.arriver("Ana"), sim.arriver("Bob", { mouvementReduit = true })
	poser(sim, "Ben", 16, 6)
	jusqua(sim, "Choix")
	sim.avancer(2)
	local avant, lumiere = eclat(ana, "A"), O.carte(ana).Debat.DalleA.PointLight
	local douce, detail = lumiere.Brightness, { avant }
	for i, nom in { "Clo", "Dan", "Eva" } do
		poser(sim, nom, 16, 6) -- tous au même endroit : seul le nombre change
		sim.avancer(2)
		local e = eclat(ana, "A")
		assert(e > avant * 1.05 and lumiere.Brightness > douce, `{i + 1} votants : {e} après {avant}`)
		avant, douce = e, lumiere.Brightness
		table.insert(detail, e)
	end
	-- Le plus clair est sous leurs pieds
	local clair
	for _, c in carreaux(ana, "A") do
		clair = if clair and O.luminance(clair.Color) > O.luminance(c.Color) then clair else c
	end
	local ecart = clair.Position - O.corps(sim.serveur, "Ben").Position
	assert(math.abs(ecart.X) < 2.4 and math.abs(ecart.Z) < 2.4, "carreau sous les pieds")
	-- En réduit : la même lumière pour toute la dalle, sans vague
	local couleurs = {}
	for _, c in carreaux(bob, "A") do
		couleurs[tostring(c.Color)] = true
	end
	assert(next(couleurs) and not next(couleurs, next(couleurs)), "une seule couleur")
	return ("%.3f, %.3f, %.3f, %.3f"):format(table.unpack(detail))
end)

essai("animations réduites : le verdict et son bruit, sans confettis ni vague", function()
	local sim = foire({ "Ben", "Clo" })
	local bob = sim.arriver("Bob", { mouvementReduit = true })
	poser(sim, "Bob", 0, 26) -- assez près pour entendre
	sim.avancer(1)
	local immobile = eclat(bob, "A")
	sim.avancer(0.8)
	egal(eclat(bob, "A"), immobile)
	aller(sim, "A", "Ben")
	aller(sim, "B", "Clo")
	jusqua(sim, "Discussion")
	aller(sim, "A", "Clo")
	jusqua(sim, "Resultat")
	assert(ecran(bob).Question:match("a convaincu 1 personne !$"), ecran(bob).Question)
	assert(#confettis(bob) == 0 and sons(sim, bob).confettis == 0 and sons(sim, bob).gagne == 1)
	return nil
end)

essai("le bandeau suit ceux qui sont là, sans cacher l'écran de débat ni gêner qui fait autre chose", function()
	local sim, debat = foire({ "Ben" })
	local ana = sim.arriver("Ana")
	local reponses = Regles.QUESTIONS[debat:GetAttribute("Question")]
	local function regarder(face: boolean?): any -- face à l'écran de débat, ou dos à lui
		local tete = O.corps(ana, "Ana").Position + V(0, 1.5, 0)
		ana.camera.CFrame = debat.Ecran.CFrame.Rotation * CFrame.Angles(0, if face then math.pi else 0, 0) + tete
		ana.camera.Focus = CFrame.new(tete)
		sim.avancer(0.2)
		return bandeau(ana)
	end
	aller(sim, nil, "Ana")
	egal(regarder(), nil) -- en attente, rien
	aller(sim, "A", "Ana")
	aller(sim, "B", "Ben")
	jusqua(sim, "Choix")
	local b = regarder()
	assert(b, "dos à l'écran, elle le voit")
	assert(b.Text:match("^Choisis ton camp ! %d+ s\nTon camp : ") and b.Text:sub(-#reponses[2]) == reponses[2], b.Text)
	assert(b.UIStroke.Color.R > 0.7, "au bord rouge, comme son camp")
	aller(sim, "B", "Ana")
	sim.avancer(1)
	assert(bandeau(ana).Text:sub(-#reponses[3]) == reponses[3] and b.UIStroke.Color.R < 0.3, "elle change de camp : bleu canard")
	aller(sim, nil, "Ana")
	sim.avancer(1)
	egal((bandeau(ana).Text:gsub("^[^\n]+\n", ""):gsub("\n", " ")), reponses[1]) -- hors des dalles : la question
	egal(regarder(true), nil) -- face à l'écran, il ne le cache pas
	assert(regarder())

	local joueur = sim.serveur.parCle["joueur:Ana"]
	joueur:SetAttribute("Activite", "Essai")
	sim.avancer(0.2)
	egal(bandeau(ana), nil)
	joueur:SetAttribute("Activite", nil)
	sim.avancer(0.2)
	assert(bandeau(ana))
	poser(sim, "Ana", 0, 40)
	egal(regarder(), nil) -- trop loin
	aller(sim, nil, "Ana")
	assert(regarder())
	O.corps(ana, "Ana").CFrame = CFrame.new(0, 3, 400) -- emmenée d'un coup très loin
	ana.camera.Focus = CFrame.new(0, 5, 400)
	sim.avancer(0.2)
	egal(bandeau(ana), nil)
	return nil
end)

essai("un débat commence : les promeneurs sont prévenus dès l'arrivée dans la fête, pas plus loin", function()
	local sim, debat = foire({ "Ben" })
	local centre = (debat.DalleA.Position + debat.DalleB.Position) / 2
	local mondes = {}
	assert((O.carte(sim.serveur).Entree.Arrivee.Position - centre).Magnitude < Regles.ANNONCE, "l'arrivée est à portée")
	-- Distance du milieu des dalles, et ce que chacun fait
	for nom, z in { Ana = 40, Clo = 100, Dan = 40, Eva = 40, Fay = 20 } do
		mondes[nom] = sim.arriver(nom)
		poser(sim, nom, 0, z + 11)
		mondes[nom].camera.Focus = CFrame.new(O.corps(mondes[nom], nom).Position)
	end
	sim.serveur.parCle["joueur:Dan"]:SetAttribute("Activite", "Essai")
	for _, objet in O.carte(sim.serveur).Attractions:GetDescendants() do
		if objet:IsA("Seat") and (objet.Position - centre).Magnitude < 60 then
			objet:Sit(sim.serveur.parCle["humanoid:Eva"])
			mondes.Eva.camera.Focus = CFrame.new(objet.Position)
			break
		end
	end
	assert(O.siegeDe(sim.serveur, "Eva"), "Eva est sur un manège, à portée")
	aller(sim, "A", "Ben")
	jusqua(sim, "Choix")
	for nom, client in mondes do
		local prevenu = false
		for _, objet in client.joueur.PlayerGui.Fete:GetDescendants() do
			prevenu = prevenu or (objet:IsA("TextLabel") and objet.Text:match("^Un débat commence !") ~= nil and O.visible(objet))
		end
		assert(prevenu == (nom == "Ana"), `{nom} : {if prevenu then "prévenu" else "pas prévenu"}`)
	end
	for _, m in sim.messages do
		assert(not m.texte:match("débat"), "le serveur n'annonce rien à toute la carte") -- les tickets de bienvenue, si
	end
	return nil
end)

essai("une heure de fin reçue avant son étape n'arrête pas l'écran", function()
	local sim = foire({ "Ben" })
	local ana = sim.arriver("Ana")
	O.carte(ana).Debat:SetAttribute("Fin", sim.heure + 20) -- Roblox ne promet pas de tout livrer dans la même image
	sim.avancer(1)
	aller(sim, "A", "Ben")
	jusqua(sim, "Choix")
	assert(ecran(ana).Consigne:match("^Choisis ton camp"), ecran(ana).Consigne)
	return nil
end)

return essais
