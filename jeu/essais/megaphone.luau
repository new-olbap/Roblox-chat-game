local rbx = require("@lune/roblox")
local O = require("./outils")
local Megaphone = require("../src/commun/Megaphone")
local LISTE = require("../src/commun/Sons") :: any
local CFrame, V = rbx.CFrame, rbx.Vector3.new
local VIEUX = Megaphone.ANCIENNETE + 1 -- assez de temps dans la partie pour que son signalement compte

local essais = {}
local function essai(nom: string, f: () -> string?)
	table.insert(essais, { nom, f })
end

local function scene(monde: any): any
	return O.carte(monde).Megaphone
end
local function etat(sim: any, attribut: string): any
	return scene(sim.serveur):GetAttribute(attribut)
end
local function id(sim: any, nom: string): number
	return sim.serveur.parCle["joueur:" .. nom].UserId
end
-- Appuie sur une borne, puis sur un thème : comme un vrai joueur.
local function choisir(sim: any, nom: string, theme: string?)
	sim.appuyer(nom, scene(sim.serveur).Bornes:GetChildren()[1].Prendre)
	sim.toucher(nom, O.bouton(sim.clientDe[nom], theme or "Blague"))
	sim.avancer(0.6)
end
local function toucher(sim: any, nom: string, texte: string)
	sim.toucher(nom, assert(O.bouton(sim.clientDe[nom], texte), `{nom} ne voit pas « {texte} »`))
end
local function monter(sim: any, nom: string, theme: string?)
	choisir(sim, nom, theme)
	toucher(sim, nom, "Monter")
	sim.avancer(0.2)
	assert(O.donner(sim, nom, "Activite") == "Megaphone", nom .. " est sur scène")
end
local function envoyer(sim: any, nom: string, ...: any)
	sim.clientDe[nom].jeu:GetService("ReplicatedStorage").Reseau.Action:FireServer(...)
end
local function placer(sim: any, nom: string, x: number, z: number)
	O.corps(sim.clientDe[nom] or sim.serveur, nom).CFrame = CFrame.new(x, 3, z)
end
local function dernier(sim: any, nom: string): string
	for i = #sim.messages, 1, -1 do
		local m = sim.messages[i]
		if m.joueur == nom and not m.texte:match("^%+") then -- « +15 pièces » : ce n'est pas nous
			return m.texte
		end
	end
	return ""
end
-- Ce que dit un écran de la scène chez ce joueur ; les quatre disent la même chose.
local function ecran(client: any, ligne: string): string
	local texte = nil
	for _, objet in scene(client).Ecrans:GetChildren() do
		if objet.Name == "Ecran" then
			local t = objet.Gui[ligne].Text
			assert(texte == nil or texte == t, "les quatre écrans disent la même chose")
			texte = t
		end
	end
	return texte
end

essai("textes : 4 thèmes de 8 idées qui tiennent à l'écran, et les petits calculs", function()
	assert(#Megaphone.THEMES == 4 and #Megaphone.REACTIONS == 3)
	local noms = {}
	for _, theme in Megaphone.THEMES do
		table.insert(noms, theme.nom)
		assert(#theme.idees == 8, theme.nom)
		for _, idee in theme.idees do
			assert(utf8.len(idee) <= 85, "trop long : " .. idee)
		end
	end
	assert(table.concat(noms, ", ") == "Blague, Question au public, Imitation, Annonce")
	for _, r in Megaphone.REACTIONS do
		assert(LISTE[r.son], r.son .. " manque dans commun/Sons.luau")
	end
	assert(Megaphone.temps(22.1) == "0:23" and Megaphone.temps(30) == "0:30" and Megaphone.temps(-1) == "0:00")
	assert(Megaphone.bilan({ 12, 5, 0 }) == "12 bravos, 5 rires" and Megaphone.bilan({ 0, 0, 1 }) == "1 confetti")
	for _, cas in { { 0, 3 }, { 10, 3 }, { 11, 4 }, { 20, 6 }, { 39, 12 } } do
		assert(Megaphone.seuil(cas[1]) == cas[2], `{cas[1]} auditeurs`)
	end
	return nil
end)

essai("trois joueurs dans la file, jusqu'au bout : chacun son tour, 30 secondes pile, puis on retrouve sa place", function()
	local sim = O.nouveau()
	local ana = sim.arriver("Ana")
	for i, nom in { "Ben", "Clo", "Dan" } do
		sim.arriver(nom)
		placer(sim, nom, i * 5, 20)
	end
	sim.avancer(0.2)
	assert(ecran(ana, "Suite"):match("libre"), ecran(ana, "Suite"))
	choisir(sim, "Ben", "Imitation")
	choisir(sim, "Clo")
	choisir(sim, "Dan", "Annonce")
	assert(dernier(sim, "Dan") == "Tu es numéro 3 dans la file. Reste près de la scène !", dernier(sim, "Dan"))
	assert(ecran(ana, "Milieu") == "Ben, à toi !" and ecran(ana, "Suite") == "Ensuite : Clo, Dan", ecran(ana, "Suite"))

	local durees = {}
	for i, nom in { "Ben", "Clo", "Dan" } do
		local avant = O.corps(sim.serveur, nom).Position
		sim.avancer(1)
		toucher(sim, nom, "Monter")
		local debut = sim.heure
		sim.avancer(0.4)
		local corps = O.corps(sim.serveur, nom)
		assert(corps.Anchored and (corps.Position * V(1, 0, 1)).Magnitude < 0.01, "au milieu de la scène")
		assert(corps.CFrame.LookVector.Z > 0.99 and corps.Position.Y > 4, "debout, face au public")
		assert(math.abs(O.donner(sim, nom, "Megaphone") - debut - 30) < 0.1, "sa voix porte jusqu'à la fin de son tour")
		assert(ecran(ana, "Haut") == "AU MICRO : " .. nom and ecran(ana, "Temps") == "0:30", ecran(ana, "Temps"))
		if i == 1 then
			assert(ecran(ana, "Milieu") == "Imitation" and ecran(ana, "Suite") == "Ensuite : Clo, Dan")
			sim.avancer(9)
			assert(ecran(ana, "Temps") == "0:21", ecran(ana, "Temps"))
		end
		while O.donner(sim, nom, "Megaphone") and sim.heure < debut + 31 do
			sim.avancer(sim.pas)
		end
		table.insert(durees, sim.heure - debut)
		assert(math.abs(sim.heure - debut - 30) < 0.05, "30 secondes : " .. sim.heure - debut)
		assert(O.donner(sim, nom, "Activite") == nil and not corps.Anchored, "il est rendu à son joueur")
		sim.avancer(0.2)
		assert((O.corps(sim.clientDe[nom], nom).Position - avant).Magnitude < 0.5, "il est reposé où il était")
		assert(ecran(ana, "Haut") == `MERCI {nom} !`, ecran(ana, "Haut"))
		sim.avancer(Megaphone.PAUSE)
	end
	sim.avancer(1)
	assert(etat(sim, "File") == "" and etat(sim, "Parleur") == nil and ecran(ana, "Haut") == "MÉGAPHONE", "la scène est libre")
	return string.format("%.2f, %.2f et %.2f s", table.unpack(durees))
end)

essai("passer, ne pas répondre, être assis, sortir de la file, s'éloigner, se déconnecter : au suivant", function()
	local sim = O.nouveau()
	for _, nom in { "Ana", "Ben", "Clo", "Dan", "Eli" } do
		sim.arriver(nom)
	end
	choisir(sim, "Ana")
	choisir(sim, "Ben")
	choisir(sim, "Clo")
	toucher(sim, "Ana", "Passer mon tour")
	sim.avancer(0.5)
	assert(dernier(sim, "Ana") == "Tu as passé ton tour." and etat(sim, "Appel") == id(sim, "Ben"))
	assert(O.bouton(sim.clientDe.Ben, "Monter") and not O.bouton(sim.clientDe.Ana, "Monter"), "la question passe à Ben")

	-- Ben est assis : il lit pourquoi, la question revient, et il garde son tour jusqu'à la fin des 12 secondes.
	local banc = nil
	for _, objet in O.carte(sim.serveur).Place:GetDescendants() do
		banc = if objet:IsA("Seat") then objet else banc
	end
	sim.serveur.asseoir(banc, sim.serveur.parCle["humanoid:Ben"])
	sim.avancer(0.2)
	toucher(sim, "Ben", "Monter")
	sim.avancer(0.3)
	assert(dernier(sim, "Ben") == "Lève-toi d'abord." and not O.bouton(sim.clientDe.Ben, "Monter"))
	sim.avancer(1)
	assert(O.bouton(sim.clientDe.Ben, "Monter"), "la question revient")
	local debut = sim.heure
	while etat(sim, "File"):match(",") do
		sim.avancer(0.1)
	end
	assert(sim.heure - debut < 11 and dernier(sim, "Ben"):match("pas répondu"), "12 secondes en tout, puis on passe au suivant")
	sim.avancer(0.5)
	assert(O.bouton(sim.clientDe.Clo, "Monter"), "c'est à Clo")

	-- Clo change de thème, puis sort de la file avec la fenêtre.
	choisir(sim, "Clo", "Annonce")
	assert(dernier(sim, "Clo") == "Nouveau thème : Annonce.")
	sim.appuyer("Clo", scene(sim.serveur).Bornes:GetChildren()[2].Prendre)
	sim.avancer(0.2)
	toucher(sim, "Clo", "Sortir de la file")
	sim.avancer(0.5)
	assert(etat(sim, "File") == "" and etat(sim, "Appel") == nil and dernier(sim, "Clo") == "Tu as quitté la file.")

	-- 120 studs : Dan perd sa place. Réapparaître, non.
	choisir(sim, "Dan")
	choisir(sim, "Eli")
	placer(sim, "Dan", 0, 119)
	sim.avancer(1)
	assert(etat(sim, "File"):match(","), "à 119 studs, il garde sa place")
	sim.reapparaitre("Dan")
	sim.avancer(1)
	assert(etat(sim, "File"):match(","), "réapparaître ne fait pas perdre sa place")
	placer(sim, "Dan", 0, 122)
	sim.avancer(1)
	assert(not etat(sim, "File"):match(",") and dernier(sim, "Dan"):match("trop loin"), dernier(sim, "Dan"))
	sim.avancer(0.3)
	assert(O.bouton(sim.clientDe.Eli, "Monter"), "c'est à Eli")
	sim.partir("Eli")
	sim.avancer(1)
	assert(etat(sim, "File") == "" and etat(sim, "Appel") == nil, "partie du jeu : la file se vide")
	return nil
end)

essai("la file a dix places, une par joueur, et après son tour on repart au bout", function()
	local sim = O.nouveau()
	for i = 1, 12 do
		sim.arriver("J" .. i, { fantome = i > 2 })
	end
	monter(sim, "J1")
	local action = sim.clientDe.J2.jeu:GetService("ReplicatedStorage").Reseau.Action
	action:FireServer("MegaphoneFile", 1)
	sim.avancer(0.6)
	action:FireServer("MegaphoneFile", 2)
	sim.avancer(0.6)
	assert(not etat(sim, "File"):match(","), "une seule place par joueur")
	local reseau = sim.serveur.jeu:GetService("ReplicatedStorage").Reseau.Action
	for i = 3, 12 do -- des joueurs sans appareil : le message arrive droit au serveur
		sim.serveur.tirer(reseau, "OnServerEvent", sim.serveur.parCle["joueur:J" .. i], "MegaphoneFile", 1)
	end
	sim.avancer(0.6)
	local _, virgules = etat(sim, "File"):gsub(",", "")
	assert(virgules == 9, `{virgules + 1} dans la file`)
	assert(dernier(sim, "J12") == "La file est complète. Réessaie dans un instant !", dernier(sim, "J12"))
	assert(ecran(sim.clientDe.J2, "Suite") == "Ensuite : J2, J3, +8", ecran(sim.clientDe.J2, "Suite"))

	-- J1 ne peut pas se réinscrire pendant son tour ; après, il est dernier.
	envoyer(sim, "J1", "MegaphoneFile", 1)
	sim.partir("J12")
	sim.partir("J11")
	sim.avancer(0.6)
	assert(not etat(sim, "File"):match("," .. id(sim, "J1") .. "$"), "pas pendant son tour")
	toucher(sim, "J1", "Quitter")
	sim.avancer(0.5)
	envoyer(sim, "J1", "MegaphoneFile", 1)
	sim.avancer(0.5)
	assert(etat(sim, "File"):match("," .. id(sim, "J1") .. "$"), "au bout de la file : " .. etat(sim, "File"))
	return nil
end)

essai("quitter, mourir, réapparaître ou se déconnecter sur scène : tout est rendu, et l'attribut s'en va toujours", function()
	local sim = O.nouveau()
	local ana, clo = sim.arriver("Ana", { ecran = rbx.Vector2.new(844, 390), materiel = "Touch" }), sim.arriver("Clo")
	local corps, gui = O.corps(sim.serveur, "Ana"), ana.joueur.PlayerGui.Fete
	local avant, tactile = corps.Position, ana.jeu:GetService("GuiService")
	local toit = scene(ana).Ecrans.Ecran
	local regard = nil -- la caméra du simulateur revient toujours au nord : on retient ce que le script lui a demandé
	ana.camera:GetPropertyChangedSignal("CFrame"):Connect(function()
		regard = ana.camera.CFrame.LookVector
	end)
	local fins = {
		function()
			toucher(sim, "Ana", "Quitter")
		end,
		function()
			sim.serveur.parCle["humanoid:Ana"].Health = 0
		end,
		function()
			sim.reapparaitre("Ana")
		end,
	}
	for i, finir in fins do
		monter(sim, "Ana")
		assert(not tactile.TouchControlsEnabled and toit.Transparency == 1 and not toit.Gui.Enabled, "écran dégagé pour le parleur")
		assert(scene(clo).Ecrans.Ecran.Transparency == 0, "mais pas pour les autres")
		assert(regard and regard.Z > 0.9, "il regarde le public")
		assert(O.bouton(ana, "Autre idée") and not gui.Menu.Visible and not O.bouton(ana, "Bravo"))
		sim.avancer(2)
		finir()
		sim.avancer(0.3)
		assert(O.donner(sim, "Ana", "Megaphone") == nil and O.donner(sim, "Ana", "Activite") == nil, "attribut retiré, cas " .. i)
		assert(ecran(clo, "Haut") == "MERCI Ana !", ecran(clo, "Haut"))
		if i == 2 then
			sim.reapparaitre("Ana")
			sim.avancer(0.3)
		end
		assert(not O.corps(sim.serveur, "Ana").Anchored and tactile.TouchControlsEnabled and gui.Menu.Visible, "commandes et menu rendus")
		assert(toit.Transparency == 0 and toit.Gui.Enabled and not O.bouton(ana, "Autre idée"), "écrans rendus")
		assert(ana.camera.CameraType == rbx.Enum.CameraType.Custom, "caméra rendue")
		assert(i > 1 or (O.corps(sim.serveur, "Ana").Position - avant).Magnitude < 0.5, "place rendue")
		assert(sim.serveur.parCle["humanoid:Ana"]:FindFirstChildOfClass("IKControl") == nil, "bras relâché")
		sim.avancer(Megaphone.PAUSE)
	end

	-- Déconnexion en plein tour : pas d'applaudissements dans le vide, on passe vite au suivant.
	monter(sim, "Ana")
	choisir(sim, "Clo")
	local joueur = sim.serveur.parCle["joueur:Ana"]
	sim.partir("Ana")
	sim.avancer(0.6)
	assert(joueur:GetAttribute("Megaphone") == nil and etat(sim, "Parleur") == nil and O.bouton(clo, "Monter"), "au suivant")
	return nil
end)

essai("signaler : 2 votes ne suffisent pas, 3 oui ; sans les nouveaux venus, les lointains, les doubles et le parleur", function()
	local sim = O.nouveau()
	for _, nom in { "Ana", "Ben", "Clo", "Dan", "Eli" } do
		sim.arriver(nom)
	end
	sim.heure += VIEUX
	sim.arriver("Nouveau")
	monter(sim, "Ana")
	toucher(sim, "Ben", "Options")
	sim.avancer(0.2)
	toucher(sim, "Ben", "Signaler ce tour")
	sim.avancer(0.1)
	assert(dernier(sim, "Ben") == "Laisse-lui quelques secondes pour commencer.", dernier(sim, "Ben"))
	sim.avancer(Megaphone.CALME)
	local fin = etat(sim, "Fin")
	local function signaler(nom: string, attendu: string)
		envoyer(sim, nom, "MegaphoneSignaler", fin)
		sim.avancer(0.2)
		assert(dernier(sim, nom):match(attendu), `{nom} : {dernier(sim, nom)}`)
	end
	toucher(sim, "Ben", "Signaler ce tour")
	sim.avancer(0.2)
	assert(dernier(sim, "Ben"):match("^C'est noté"), dernier(sim, "Ben"))
	signaler("Ben", "déjà signalé")
	signaler("Clo", "^C'est noté")
	placer(sim, "Eli", 0, 61)
	sim.avancer(0.2)
	signaler("Eli", "ne compte pas")
	signaler("Nouveau", "ne compte pas")
	signaler("Ana", "ne compte pas")
	for _, faux in { 0 / 0, "x", {}, fin + 1, -1 } do
		envoyer(sim, "Dan", "MegaphoneSignaler", faux)
	end
	sim.avancer(0.2)
	assert(O.donner(sim, "Ana", "Activite") == "Megaphone", "deux votes ne suffisent pas")
	signaler("Dan", "^C'est noté")
	assert(O.donner(sim, "Ana", "Activite") == nil and O.donner(sim, "Ana", "Megaphone") == nil, "trois votes arrêtent le tour")
	assert(dernier(sim, "Ana") == "Le public a arrêté ton tour. Tu pourras revenir dans 10 min.", dernier(sim, "Ana"))
	for _, m in sim.messages do
		assert(not (m.joueur == "Ana" and (m.texte:match("Ben") or m.texte:match("Dan"))), "elle ne sait pas qui a signalé")
	end

	-- Dix minutes sans mégaphone, même en changeant de partie.
	sim.avancer(0.5)
	assert(etat(sim, "Parleur") == nil, "pas d'applaudissements")
	choisir(sim, "Ana")
	assert(etat(sim, "File") == "" and dernier(sim, "Ana"):match("Reviens dans 10 min"), dernier(sim, "Ana"))
	local compte = id(sim, "Ana")
	sim.partir("Ana")
	sim.arriver("Ana", { id = compte })
	sim.heure += Megaphone.ATTENTE - 60
	choisir(sim, "Ana")
	assert(etat(sim, "File") == "" and dernier(sim, "Ana"):match("Reviens dans 1 min"), dernier(sim, "Ana"))
	sim.heure += 60
	monter(sim, "Ana")
	return nil
end)

essai("signaler devant 20 auditeurs : il en faut 30 %, et un message en retard ne touche pas le parleur suivant", function()
	local sim = O.nouveau()
	for i = 1, 21 do
		sim.arriver("J" .. i, { fantome = i > 2 })
	end
	local reseau = sim.serveur.jeu:GetService("ReplicatedStorage").Reseau.Action
	local function signaler(i: number, fin: number)
		sim.serveur.tirer(reseau, "OnServerEvent", sim.serveur.parCle["joueur:J" .. i], "MegaphoneSignaler", fin)
	end
	sim.heure += VIEUX
	for i = 1, 5 do -- cinq nouveaux venus dans le public : ils ne changent rien au compte
		sim.arriver("N" .. i, { fantome = true })
	end
	monter(sim, "J1")
	sim.avancer(Megaphone.CALME)
	local vieux = etat(sim, "Fin")
	for i = 2, 6 do
		signaler(i, vieux)
	end
	sim.avancer(0.2)
	assert(O.donner(sim, "J1", "Activite") == "Megaphone", "5 sur 20 ne suffisent pas")
	signaler(7, vieux)
	sim.avancer(0.5)
	assert(O.donner(sim, "J1", "Activite") == nil, "6 sur 20 suffisent")

	monter(sim, "J2")
	sim.avancer(Megaphone.CALME)
	for i = 8, 20 do
		signaler(i, vieux)
	end
	sim.avancer(0.5)
	assert(O.donner(sim, "J2", "Activite") == "Megaphone", "ces votes étaient pour le tour d'avant")
	return nil
end)

essai("abus de signalements : 3 en 10 minutes au plus, et 2 que personne ne suit font attendre 10 minutes", function()
	local sim = O.nouveau()
	for _, nom in { "Ana", "Ben", "Clo" } do
		sim.arriver(nom)
	end
	sim.heure += VIEUX
	local function attendre() -- dix minutes, mais sans devenir absents : un absent ne compte pas dans les votes
		sim.heure += Megaphone.ATTENTE
		O.actifs(sim)
	end
	-- Un tour, avec ces signaleurs ; rend les réponses qu'ils ont lues.
	local function tour(...: string): string
		monter(sim, "Ana")
		sim.avancer(Megaphone.CALME)
		local reponses = {}
		for _, nom in { ... } do
			envoyer(sim, nom, "MegaphoneSignaler", etat(sim, "Fin"))
			sim.avancer(0.1)
			table.insert(reponses, dernier(sim, nom):match("noté") or dernier(sim, nom):match("dans %d+ min") or dernier(sim, nom))
		end
		toucher(sim, "Ana", "Quitter")
		sim.avancer(Megaphone.PAUSE + 0.6)
		return table.concat(reponses, ", ")
	end
	assert(tour("Ben", "Clo") == "noté, noté" and tour("Ben", "Clo") == "noté, noté" and tour("Ben", "Clo") == "noté, noté")
	local quatre = tour("Ben")
	assert(quatre == "dans 10 min", "le quatrième en 10 minutes ne compte pas : " .. quatre)
	attendre()
	assert(tour("Ben") == "noté" and tour("Ben", "Clo") == "noté, noté", "suivi une fois : son compteur repart de zéro")
	attendre()
	assert(tour("Ben") == "noté" and tour("Ben") == "noté")
	local trois = tour("Ben")
	assert(trois == "dans 10 min", "deux signalements que personne n'a suivis : " .. trois)
	attendre()
	assert(tour("Ben") == "noté", "dix minutes après, il peut de nouveau signaler")
	return nil
end)

essai("réactions : regroupées, une par seconde et par joueur, pas de loin ni du parleur ; le parleur lit son total", function()
	local sim = O.nouveau()
	local ana, ben = sim.arriver("Ana"), sim.arriver("Ben")
	sim.arriver("Clo")
	sim.arriver("Loin")
	envoyer(sim, "Ben", "MegaphoneReaction", 1)
	sim.avancer(1.1)
	assert(etat(sim, "Bravo") == 0 and not O.bouton(ben, "Bravo"), "personne au micro : rien à applaudir")
	monter(sim, "Ana")
	placer(sim, "Loin", 0, 62)
	sim.avancer(0.2)
	assert(not O.bouton(ana, "Bravo") and not O.bouton(sim.clientDe.Loin, "Bravo"), "ni le parleur, ni ceux qui sont loin")

	local envois, sons = 0, #sim.sons
	scene(sim.serveur):GetAttributeChangedSignal("Bravo"):Connect(function()
		envois += 1
	end)
	for _ = 1, 20 do -- deux secondes à marteler le bouton
		toucher(sim, "Ben", "Bravo")
		envoyer(sim, "Clo", "MegaphoneReaction", 1)
		envoyer(sim, "Ana", "MegaphoneReaction", 1)
		envoyer(sim, "Loin", "MegaphoneReaction", 1)
		sim.avancer(0.1)
	end
	sim.avancer(0.5)
	assert(etat(sim, "Bravo") == 4, `deux joueurs, deux secondes : {etat(sim, "Bravo")}`)
	assert(envois <= 5 and #sim.sons > sons, `{envois} envois pour 80 messages`)
	for _, faux in { 0 / 0, 0, 4, 1.5, "1", {} } do
		envoyer(sim, "Clo", "MegaphoneReaction", faux)
	end
	sim.avancer(1)
	toucher(sim, "Ben", "Confettis")
	sim.avancer(0.6)
	assert(etat(sim, "Haha") == 0 and ecran(ben, "Compte") == "4 bravos, 1 confetti", ecran(ben, "Compte"))
	local grains = 0
	for _, e in O.emissions(sim, ben) do
		grains += e.nombre
	end
	assert(grains > 0 and grains <= 20, `{grains} grains`)
	assert(O.donner(sim, "Ben", "Pieces") == O.donner(sim, "Clo", "Pieces"), "réagir ne rapporte rien")
	toucher(sim, "Ana", "Quitter")
	sim.avancer(Megaphone.PAUSE + 0.5)
	assert(dernier(sim, "Ana") == "Le public t'a envoyé 4 bravos, 1 confetti !", dernier(sim, "Ana"))
	sim.avancer(1)
	assert(etat(sim, "Bravo") == 0 and not O.bouton(ben, "Bravo"), "tout repart de zéro")
	return `{envois} envois pour 80 messages`
end)

essai("anneaux et porte-voix : un par seconde sans voix, davantage quand on parle fort, jamais 3 ; rien en animations réduites", function()
	local sim = O.nouveau()
	local ana = sim.arriver("Ana", { micro = true })
	local ben = sim.arriver("Ben")
	local calme = sim.arriver("Calme", { mouvementReduit = true })
	calme.joueur:SetAttribute("AnimReduites", true)
	-- Compte les départs d'anneaux et la plus grande taille du porte-voix, chez ce joueur.
	local function regarder(client: any, duree: number): (number, number)
		local departs, grand, avant = 0, 0, {}
		local bout = nil
		for _, p in scene(client).Tete:GetDescendants() do
			bout = if p:IsA("BasePart") and p.Name ~= "Pivot" then p else bout
		end
		sim.avancer(duree, function()
			grand = math.max(grand, bout.Size.X)
			for _, onde in scene(client).Ondes:GetChildren() do
				local t = onde:FindFirstChildWhichIsA("BasePart", true).Transparency
				departs += if avant[onde] and t < avant[onde] - 0.3 then 1 else 0
				avant[onde] = t
			end
		end)
		return departs, grand
	end
	local rien, repos = regarder(ben, 3)
	assert(rien == 0, "au repos, pas d'anneau")
	monter(sim, "Ana")
	sim.avancer(3)
	local silence, gonfle = regarder(ben, 5)
	assert(silence == 5, `silence : rythme fixe, {silence} en 5 s`)
	assert(gonfle > repos * 1.02 and gonfle < repos * 1.081, `il gonfle : x {gonfle / repos}`)
	sim.parler("Ana", 0.06)
	sim.avancer(2)
	local fort, tresGonfle = regarder(ben, 5)
	assert(fort >= 12 and fort < 15, `voix forte : {fort} en 5 s`)
	assert(tresGonfle > gonfle and tresGonfle <= repos * 1.0801, `x {tresGonfle / repos}`)
	local doux, plat = regarder(calme, 3)
	assert(doux == 0 and math.abs(plat - repos) < 0.01, "animations réduites : ni anneaux ni gonflement")
	sim.parler("Ana", 0)
	toucher(sim, "Ana", "Quitter")
	sim.avancer(4)
	local fini, normal = regarder(ben, 3)
	assert(fini == 0 and math.abs(normal - repos) < 0.01, "il se rendort")
	assert(ana.camera.CameraType == rbx.Enum.CameraType.Custom)
	return `{silence} anneaux en silence et {fort} à voix forte en 5 s, taille x {math.round(tresGonfle / repos * 100) / 100}`
end)

essai("couper pour soi : plus de boutons, plus de sons, plus de texte ; les autres entendent toujours, et c'est gardé", function()
	local sim = O.nouveau()
	sim.arriver("Ana")
	local ben, clo = sim.arriver("Ben"), sim.arriver("Clo")
	monter(sim, "Ana")
	assert(sim.clientDe.Ana.joueur.PlayerGui.Fete.Haut:FindFirstChildWhichIsA("TextLabel"), "bandeau")
	assert(next(O.menu(sim.clientDe.Ana)) and not O.menu(sim.clientDe.Ana)["On t'entend sur toute la place !"], "sans micro, on ne lui fait pas croire qu'on l'entend")
	-- Ana n'a pas de micro : ce qu'elle écrit, filtré par Roblox, s'affiche sur la scène. Les autres salons et les autres joueurs, non.
	local function ecrire(client: any, qui: string, salon: string, texte: string)
		client.tirer(client.jeu:GetService("TextChatService"), "MessageReceived", {
			TextSource = { UserId = id(sim, qui) },
			TextChannel = { Name = salon },
			Text = texte,
		})
	end
	for _, client in { ben, clo } do
		ecrire(client, "Ana", "RBXGeneral", "Bonsoir la place")
		ecrire(client, "Ana", "RBXSystem", "système")
		ecrire(client, "Clo", "RBXGeneral", "moi aussi")
	end
	sim.avancer(0.2)
	assert(ecran(ben, "Milieu") == "Bonsoir la place", ecran(ben, "Milieu"))

	toucher(sim, "Ben", "Options")
	sim.avancer(0.2)
	toucher(sim, "Ben", "Couper le mégaphone pour moi")
	sim.avancer(0.3)
	assert(O.donner(sim, "Ben", "SansMegaphone") == true and O.donner(sim, "Clo", "SansMegaphone") ~= true, "réglage gardé par le serveur")
	assert(not O.bouton(ben, "Bravo") and O.bouton(clo, "Bravo"), "boutons cachés chez Ben seulement")
	assert(ecran(ben, "Milieu") == "Blague" and ecran(clo, "Milieu") == "Bonsoir la place", "le texte aussi est coupé")
	local avant = #sim.sons
	toucher(sim, "Clo", "Haha")
	sim.avancer(0.6)
	local chez = {}
	for i = avant + 1, #sim.sons do
		chez[sim.sons[i].monde] = (chez[sim.sons[i].monde] or 0) + 1
	end
	assert(not chez[ben] and chez[clo], "les rires se taisent chez Ben")
	toucher(sim, "Ben", "Fermer")
	sim.avancer(0.2)
	assert(not O.bouton(ben, "Bravo"))
	toucher(sim, "Ben", "Options")
	toucher(sim, "Ben", "Remettre le mégaphone")
	toucher(sim, "Ben", "Fermer")
	sim.avancer(0.3)
	assert(O.donner(sim, "Ben", "SansMegaphone") == false and O.bouton(ben, "Bravo") and ecran(ben, "Milieu") == "Bonsoir la place")

	-- À la manette : la croix réagit, et Y ouvre les options.
	sim.materiel("Clo", "Gamepad")
	sim.avancer(1)
	local bravos = etat(sim, "Bravo")
	sim.entree("Clo", { UserInputType = rbx.Enum.UserInputType.Gamepad1, KeyCode = rbx.Enum.KeyCode.DPadLeft })
	sim.avancer(0.6)
	assert(etat(sim, "Bravo") == bravos + 1, "croix à gauche : Bravo")
	sim.entree("Clo", { UserInputType = rbx.Enum.UserInputType.Gamepad1, KeyCode = rbx.Enum.KeyCode.ButtonY })
	sim.avancer(0.2)
	assert(O.bouton(clo, "Signaler ce tour"), "Y : Options")
	return nil
end)

return essais
