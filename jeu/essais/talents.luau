local rbx = require("@lune/roblox")
local O = require("./outils")
local Megaphone = require("../src/commun/Megaphone")
local Talents = require("../src/commun/Talents")
local CFrame, V = rbx.CFrame, rbx.Vector3.new
local VIEUX = Megaphone.ANCIENNETE + 1 -- assez de temps dans la partie pour que son signalement compte

local essais = {}
local function essai(nom: string, f: () -> string?)
	table.insert(essais, { nom, f })
end

local function scene(monde: any): any
	return O.carte(monde).Talents
end
local function etat(sim: any, attribut: string): any
	return scene(sim.serveur):GetAttribute(attribut)
end
local function id(sim: any, nom: string): number
	return sim.serveur.parCle["joueur:" .. nom].UserId
end
local function placer(sim: any, nom: string, x: number, z: number)
	O.corps(sim.clientDe[nom] or sim.serveur, nom).CFrame = CFrame.new(x, 3, z)
end
-- Fait entrer ces joueurs, devant la scène : à 25 studs, assez près pour tout faire.
local numero = 5000
local function public(sim: any, noms: { string }, options: any): any
	local client = nil
	for i, nom in noms do
		numero += 1
		O.garde(sim, numero) -- déjà venu : les tickets de bienvenue ne se mêlent pas aux comptes
		local o = table.clone(options or {})
		o.id = numero
		client = sim.arriver(nom, o)
		placer(sim, nom, 86, 78 + 3 * i)
	end
	sim.avancer(0.2) -- le serveur l'apprend
	return client
end
-- Le dernier message lu, sans les « +15 pièces ».
local function dernier(sim: any, nom: string): string
	for i = #sim.messages, 1, -1 do
		local m = sim.messages[i]
		if m.joueur == nom and not m.texte:match("^%+") then
			return m.texte
		end
	end
	return ""
end
local FANTOMES = { fantome = true } -- sans appareil : quand seul le serveur compte
local function toucher(sim: any, nom: string, texte: string)
	sim.toucher(nom, assert(O.bouton(sim.clientDe[nom], texte), `{nom} ne voit pas « {texte} »`))
end
-- Appuie sur une borne, puis sur un genre : comme un vrai joueur.
local function choisir(sim: any, nom: string, genre: string?)
	sim.appuyer(nom, scene(sim.serveur).Bornes:GetChildren()[1].Prendre)
	toucher(sim, nom, genre or "Blague")
	sim.avancer(0.6)
end
local function monter(sim: any, nom: string, genre: string?)
	sim.avancer(0.2)
	if sim.clientDe[nom] then
		choisir(sim, nom, genre)
		toucher(sim, nom, "Monter")
	else
		O.envoyer(sim, nom, "TalentsFile", 1)
		sim.avancer(0.5)
		O.envoyer(sim, nom, "TalentsReponse", true)
	end
	sim.avancer(0.2)
	assert(O.donner(sim, nom, "Activite") == "Talents", nom .. " est sur scène")
end
-- Un passage entier : il dure « secondes », puis chacun donne sa note. Rend ce que lit celui qui est passé.
local function passage(sim: any, nom: string, secondes: number, notes: { [string]: number }): string
	O.actifs(sim)
	monter(sim, nom)
	sim.avancer(secondes - 0.2)
	O.envoyer(sim, nom, "Quitter")
	sim.avancer(0.3)
	for qui, note in notes do
		O.envoyer(sim, qui, "TalentsNote", etat(sim, "Note"), note)
	end
	while etat(sim, "Parleur") do
		sim.avancer(0.5)
	end
	return dernier(sim, nom)
end
local function ecran(client: any, ligne: string): string
	return scene(client).Ecrans.Ecran.Gui[ligne].Text
end
-- Les cinq étoiles de cet écran : celle qu'on demande, si elle se voit.
local function etoile(client: any, n: number): any
	local bouton = client.joueur.PlayerGui.Fete:FindFirstChild("Etoile" .. n, true)
	return if O.visible(bouton) then bouton else nil
end
-- Roblox met ce script et ses danses dans chaque corps, et y joue le repos ; le simulateur, non.
local function apprendreADanser(sim: any, nom: string, avec: string)
	sim.serveur.jouer(function(env)
		local animate = env.Instance.new("LocalScript")
		animate.Name = "Animate"
		for _, danse in if avec == "dossiers" then { "idle", "dance", "dance2", "dance3" } else {} do
			local dossier, animation = env.Instance.new("StringValue"), env.Instance.new("Animation")
			dossier.Name, animation.Name = danse, danse
			animation.Parent, dossier.Parent = dossier, animate
		end
		animate.Parent = sim.serveur.parCle["perso:" .. nom]
	end)
end
local function danses(client: any, nom: string): string
	local noms = {}
	for _, piste in client.parCle["humanoid:" .. nom].Animator:GetPlayingAnimationTracks() do
		local nom = piste.Animation.Name
		assert(nom == "idle" or (piste.Looped and piste.Priority == rbx.Enum.AnimationPriority.Action), "en boucle, devant le repos du corps")
		table.insert(noms, nom)
	end
	return table.concat(noms, ", ")
end
-- 0 : on voit le pied de micro ; 1 : on ne voit rien de lui.
local function micro(client: any): number
	local moins = 1
	for _, objet in scene(client).Micro:GetDescendants() do
		moins = if objet:IsA("BasePart") then math.min(moins, objet.Transparency) else moins
	end
	return moins
end

essai("textes : les 5 genres demandés, 8 idées chacun qui tiennent à l'écran, et la moyenne", function()
	local noms = {}
	for _, theme in Talents.THEMES do
		table.insert(noms, theme.nom)
		assert(#theme.idees == 8, theme.nom)
		for _, idee in theme.idees do
			assert(utf8.len(idee) <= 85, "trop long : " .. idee)
		end
	end
	assert(table.concat(noms, ", ") == "Blague, Imitation, Chant, Danse, Histoire" and #Talents.ENCOURAGEMENTS == 6)
	for _, mot in Talents.ENCOURAGEMENTS do -- avec la note et les tickets, trois lignes sur un téléphone : Roblox n'affiche pas la quatrième
		assert(utf8.len(mot) <= 43, "trop long : " .. mot)
	end
	assert(Megaphone.temps(Talents.DUREE) == "1:00" and Talents.NOTER == 10)
	assert(Talents.moyenne({}) == nil and Talents.moyenne({ 5 }) == nil, "à un seul vote, on saurait qui a mis quoi")
	assert(Talents.sur5(Talents.moyenne({ 5, 4, 4 }) :: number) == "4,3 sur 5" and Talents.sur5(Talents.moyenne({ 1, 1 }) :: number) == "1,0 sur 5")
	return nil
end)

essai("trois joueurs dans la file visible, jusqu'au bout : chacun son tour, 60 secondes pile, puis on retrouve sa place", function()
	local sim = O.nouveau()
	local ana = public(sim, { "Ana" })
	public(sim, { "Vera", "Ben", "Clo", "Dan" })
	sim.avancer(0.2)
	assert(ecran(ana, "Suite"):match("libre"), ecran(ana, "Suite"))
	choisir(sim, "Ben", "Imitation")
	choisir(sim, "Clo", "Histoire")
	choisir(sim, "Dan", "Chant")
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
		assert(corps.Anchored and ((corps.Position - scene(ana).Centre.Position) * V(1, 0, 1)).Magnitude < 0.01, "au milieu de la scène")
		assert(corps.CFrame.LookVector.X < -0.99 and corps.Position.Y > 4, "debout, face aux bancs")
		assert(ecran(ana, "Haut") == "EN SCÈNE : " .. nom and ecran(ana, "Temps") == "1:00", ecran(ana, "Temps"))
		if i == 1 then
			assert(ecran(ana, "Milieu") == "Imitation" and ecran(ana, "Suite") == "Ensuite : Clo, Dan")
			sim.avancer(9)
			local chezLui = false
			for texte, objet in O.menu(sim.clientDe[nom]) do
				chezLui = chezLui or (texte:match("0:51") ~= nil and O.visible(objet))
			end
			assert(ecran(ana, "Temps") == "0:51" and chezLui, "le temps est affiché au public et à celui qui passe")
		end
		while O.donner(sim, nom, "Talents") and sim.heure < debut + 61 do
			sim.avancer(sim.pas)
		end
		table.insert(durees, sim.heure - debut)
		assert(math.abs(sim.heure - debut - 60) < 0.05, "60 secondes : " .. sim.heure - debut)
		assert(O.donner(sim, nom, "Activite") == nil and not corps.Anchored, "il est rendu à son joueur")
		sim.avancer(0.3)
		assert((O.corps(sim.clientDe[nom], nom).Position - avant).Magnitude < 0.5, "il est reposé où il était")
		assert(ecran(ana, "Haut") == `MERCI {nom} !` and ecran(ana, "Milieu") == "Donnez vos étoiles !", ecran(ana, "Milieu"))
		sim.avancer(Talents.NOTER + 0.5)
		assert(ecran(ana, "Milieu") == "Merci pour ce passage !", "personne n'a noté : " .. ecran(ana, "Milieu"))
		sim.avancer(Talents.RESULTAT)
	end
	sim.avancer(1)
	assert(etat(sim, "File") == "" and etat(sim, "Parleur") == nil and ecran(ana, "Haut") == "TALENTS", "la scène est libre")
	return string.format("%.2f, %.2f et %.2f s", table.unpack(durees))
end)

essai("chaque genre : ses idées, son conseil, ses boutons, la musique et le pied de micro", function()
	local sim = O.nouveau()
	local ana = public(sim, { "Ana" })
	local ben = public(sim, { "Vera", "Ben" }) -- Vera regarde sans rien faire
	for _, theme in Talents.THEMES do
		monter(sim, "Ana", theme.nom)
		sim.avancer(0.3)
		local textes = O.menu(ana)
		local idee = nil
		for texte, objet in textes do
			idee = if texte:match("^Idée : ") and O.visible(objet) then texte:gsub("^Idée : ", "") else idee
		end
		assert(table.find(theme.idees, idee), `{theme.nom} : une idée à elle, pas « {idee} »`)
		assert(ecran(ben, "Milieu") == theme.nom, ecran(ben, "Milieu"))
		local danse, chant = theme.nom == "Danse", theme.nom == "Chant"
		assert((O.bouton(ana, "Danse 2") ~= nil) == danse and (O.bouton(ana, "Autre idée") ~= nil) == not danse, theme.nom .. " : les bons boutons")
		assert((O.bouton(ana, "Musique : non") ~= nil) == chant and etat(sim, "Musique") == danse, theme.nom .. " : la musique")
		assert((micro(ben) == 1) == danse and (micro(ana) == 1) == danse, theme.nom .. " : le micro")
		if chant then
			toucher(sim, "Ana", "Musique : non")
			sim.avancer(0.3)
			assert(etat(sim, "Musique") and O.bouton(ana, "Musique : oui"), "celle qui chante met la musique")
			for _, faux in { "oui", 1, {} } do
				O.envoyer(sim, "Ana", "TalentsMusique", faux)
			end
			O.envoyer(sim, "Ben", "TalentsMusique", false)
			sim.avancer(0.2)
			assert(etat(sim, "Musique"), "ni un message trafiqué, ni quelqu'un du public n'y touchent")
			toucher(sim, "Ana", "Musique : oui")
			sim.avancer(0.2)
			assert(not etat(sim, "Musique"), "et elle l'enlève")
			local change = 0
			local suivi = scene(sim.serveur):GetAttributeChangedSignal("Musique"):Connect(function()
				change += 1
			end)
			for i = 1, 20 do -- une seconde à marteler : la musique repart du début chez tout le monde
				O.envoyer(sim, "Ana", "TalentsMusique", i % 2 == 1)
				sim.avancer(0.05)
			end
			suivi:Disconnect()
			assert(change <= 3, `elle bégaie : {change} fois en une seconde`)
		elseif not danse then
			O.envoyer(sim, "Ana", "TalentsMusique", true)
			sim.avancer(0.2)
			assert(not etat(sim, "Musique"), theme.nom .. " : pas de musique")
		end
		toucher(sim, "Ana", "Quitter")
		sim.avancer(1)
		assert(micro(ben) == 0 and micro(ana) == 0 and not O.bouton(ana, "Danse 1") and not O.bouton(ana, "Musique"), "tout est rendu")
		sim.avancer(Talents.NOTER + Talents.RESULTAT)
	end
	return nil
end)

essai("danse : la première part toute seule, les boutons en changent ou l'arrêtent, et rien ne continue après", function()
	local sim = O.nouveau()
	local ana = public(sim, { "Ana" })
	apprendreADanser(sim, "Ana", "dossiers")
	sim.avancer(0.2)
	ana.parCle["humanoid:Ana"].Animator:LoadAnimation(ana.parCle["perso:Ana"].Animate.idle.idle):Play()
	monter(sim, "Ana", "Danse")
	sim.avancer(0.5)
	assert(danses(ana, "Ana") == "dance", "la danse seule : les autres verraient le repos du corps mélangé dedans. " .. danses(ana, "Ana"))
	toucher(sim, "Ana", "Danse 3")
	assert(danses(ana, "Ana") == "dance3" and O.bouton(ana, "Danse 1"), "une seule danse à la fois : " .. danses(ana, "Ana"))
	for _ = 1, 100 do -- elle s'amuse avec les boutons : jamais une piste de plus (le simulateur refuse la 257e, comme Roblox)
		toucher(sim, "Ana", "Danse 1")
		toucher(sim, "Ana", "Danse 2")
		toucher(sim, "Ana", "Danse 3")
	end
	toucher(sim, "Ana", "Arrêter")
	assert(danses(ana, "Ana") == "idle" and O.bouton(ana, "Danse 3"), "arrêtée : le corps se repose")
	toucher(sim, "Ana", "Danse 2")
	toucher(sim, "Ana", "Quitter")
	sim.avancer(0.3)
	assert(danses(ana, "Ana") == "idle", "elle quitte : plus de danse")
	sim.avancer(Talents.NOTER + Talents.RESULTAT + 1)

	-- Un corps neuf en plein numéro, puis un corps qui ne connaît aucune danse.
	apprendreADanser(sim, "Ana", "dossiers")
	monter(sim, "Ana", "Danse")
	sim.avancer(0.5)
	assert(danses(ana, "Ana") == "dance", danses(ana, "Ana"))
	sim.reapparaitre("Ana")
	sim.avancer(Talents.NOTER + Talents.RESULTAT + 1)
	placer(sim, "Ana", 86, 81)
	assert(danses(ana, "Ana") == "" and etat(sim, "Parleur") == nil, "la danse s'arrête avec le corps")
	monter(sim, "Ana", "Danse")
	sim.avancer(0.5)
	assert(O.bouton(ana, "Danse 1") and O.menu(ana)["Ton avatar ne connaît pas cette danse. Fais la tienne en paroles !"], "on le lui dit, et elle garde la scène")
	return nil
end)

essai("étoiles : jamais pour soi, une seule note par joueur, qu'on peut changer ; ni de loin, ni arrivé trop tard, ni trafiquée", function()
	local sim = O.nouveau()
	local ana, ben = public(sim, { "Ana" }), public(sim, { "Vera", "Ben" })
	public(sim, { "Vera2", "Vera3", "Clo", "Dan", "Loin" })
	monter(sim, "Ana")
	sim.avancer(45)
	assert(not etoile(ben, 1), "pas d'étoiles pendant le passage")
	public(sim, { "Tard" })
	sim.avancer(9)
	placer(sim, "Loin", 110.8 - 47, 90)
	sim.avancer(0.2)
	toucher(sim, "Ana", "Quitter")
	sim.avancer(0.4)

	local fin = etat(sim, "Note")
	local question = O.menu(ben)["Tes étoiles pour Ana ? 10 s"]
	assert(etoile(ben, 5) and question, "Ben peut noter")
	assert(question.AutomaticSize == rbx.Enum.AutomaticSize.Y, "un long pseudo passe à la ligne : la pancarte doit grandir, sinon le temps se perd")
	assert(not O.bouton(ben, "Bravo"), "les étoiles remplacent les réactions")
	for _, nom in { "Ana", "Tard", "Loin" } do
		assert(not etoile(sim.clientDe[nom], 1), nom .. " n'a pas à noter")
		O.envoyer(sim, nom, "TalentsNote", fin, 1)
	end
	placer(sim, "Loin", 90, 90)
	placer(sim, "Vera2", 110.8 - 47, 90) -- elle a tout vu, mais s'en va avant de noter
	sim.avancer(0.2)
	assert(not etoile(sim.clientDe.Vera2, 1), "trop loin pour noter")
	for _, nom in { "Loin", "Vera2" } do
		O.envoyer(sim, nom, "TalentsNote", fin, 1)
	end
	sim.toucher("Ben", etoile(ben, 5))
	sim.avancer(0.2)
	assert(O.menu(ben)["Merci ! Tu peux changer d'avis : 10 s"], "on lui dit merci")
	sim.toucher("Ben", etoile(ben, 4))
	for _ = 1, 3 do
		sim.toucher("Clo", etoile(sim.clientDe.Clo, 5))
	end
	for _, faux in { 0, 6, 2.5, -1, 0 / 0, math.huge, "5", {} } do
		O.envoyer(sim, "Dan", "TalentsNote", fin, faux)
	end
	O.envoyer(sim, "Dan", "TalentsNote", fin)
	O.envoyer(sim, "Dan", "TalentsNote", fin - 1, 1)
	sim.avancer(1)
	assert(etat(sim, "Moyenne") == nil and ecran(ben, "Milieu") == "Donnez vos étoiles !", "rien ne sort avant la fin")
	sim.toucher("Dan", etoile(sim.clientDe.Dan, 4))
	sim.avancer(Talents.NOTER - 1)
	O.envoyer(sim, "Dan", "TalentsNote", fin, 1) -- trop tard
	sim.avancer(0.2)
	assert(etat(sim, "Moyenne") == 4.3, `4, 5 et 4 : {etat(sim, "Moyenne")}`)
	assert(ecran(ben, "Milieu") == "4,3 sur 5" and not etoile(ben, 1), ecran(ben, "Milieu"))
	assert(dernier(sim, "Ana") == "Le public te donne 4,3 sur 5. Meilleur du moment ! Tu gagnes 8 tickets.", dernier(sim, "Ana"))
	for _, m in sim.messages do
		assert(not (m.joueur == "Ana" and (m.texte:match("Ben") or m.texte:match("Clo"))), "elle ne sait pas qui a mis quoi")
	end
	assert(ana ~= ben)

	-- Un seul vote : pas de moyenne. Des notes basses : un mot gentil, et jamais « meilleur ».
	sim.avancer(Talents.RESULTAT)
	local seul = passage(sim, "Ben", 25, { Clo = 1, Ben = 5 })
	assert(seul == "Merci pour ce passage ! Tu gagnes 5 tickets.", seul)
	monter(sim, "Clo")
	sim.avancer(25)
	toucher(sim, "Clo", "Quitter")
	sim.avancer(0.4)
	for _, nom in { "Ana", "Ben", "Dan" } do
		sim.toucher(nom, etoile(sim.clientDe[nom], 2))
	end
	sim.avancer(Talents.NOTER + 0.3)
	local mot = ecran(ben, "Compte")
	assert(ecran(ben, "Milieu") == "2,0 sur 5" and table.find(Talents.ENCOURAGEMENTS, mot), mot)
	assert(dernier(sim, "Clo") == `Le public te donne 2,0 sur 5. {mot} Tu gagnes 5 tickets.`, dernier(sim, "Clo"))
	assert(etat(sim, "Meilleur") == "Ana, 4,3 sur 5", etat(sim, "Meilleur"))
	return nil
end)

essai("étoiles à la manette : la croix, moins et plus ; et le bouton de saut reste au jeu", function()
	local sim = O.nouveau()
	public(sim, { "Ana", "Clo" }, FANTOMES)
	local ben = public(sim, { "Vera", "Vera2", "Ben" })
	sim.materiel("Ben", "Gamepad")
	monter(sim, "Ana")
	sim.avancer(12)
	O.envoyer(sim, "Ana", "Quitter")
	sim.avancer(0.4)
	assert(O.bouton(ben, "Plus") and O.bouton(ben, "Moins"), "deux boutons pour la croix")
	local function croix(sens: string)
		sim.entree("Ben", { UserInputType = rbx.Enum.UserInputType.Gamepad1, KeyCode = rbx.Enum.KeyCode["DPad" .. sens] })
		sim.avancer(0.2)
	end
	for _, sens in { "Right", "Right", "Right", "Right", "Left" } do -- 3, 4, 5, encore 5, 4
		croix(sens)
	end
	O.envoyer(sim, "Clo", "TalentsNote", etat(sim, "Note"), 1)
	sim.avancer(Talents.NOTER)
	assert(etat(sim, "Moyenne") == 2.5, `4 et 1 : {etat(sim, "Moyenne")}`)
	return nil
end)

essai("tickets : 5 par passage, pas trop court, pas sans public, 30 par jour au plus, et ça repart le lendemain", function()
	local sim = O.nouveau()
	public(sim, { "Ana", "Ben" }, FANTOMES)
	local function gagne(secondes: number, attendu: number, texte: string)
		local avant = O.donner(sim, "Ana", "Tickets")
		local lu = passage(sim, "Ana", secondes, {})
		assert(O.donner(sim, "Ana", "Tickets") - avant == attendu and lu == "Merci pour ce passage ! " .. texte, lu)
	end
	for _, secondes in { 8, 19 } do -- à 8 secondes, personne n'a encore « vu » : la raison reste le temps, pas le public
		gagne(secondes, 0, "Pour les tickets, reste au moins 20 s.")
	end
	placer(sim, "Ben", 0, 36)
	gagne(21, 0, "Pour gagner des tickets, il faut du public.")
	placer(sim, "Ben", 90, 90)
	for _ = 1, 6 do
		gagne(21, 5, "Tu gagnes 5 tickets.")
	end
	gagne(21, 0, "Tes 30 tickets du jour sont déjà gagnés.")
	local compte = id(sim, "Ana")
	sim.partir("Ana")
	sim.magasin.Joueurs_v1["j_" .. compte].jour.date -= 1
	sim.arriver("Ana", { id = compte, fantome = true })
	placer(sim, "Ana", 86, 84)
	gagne(21, 5, "Tu gagnes 5 tickets.")
	return nil
end)

essai("quitter le jeu pendant que le public vote : les 5 tickets du passage sont déjà gardés", function()
	local sim = O.nouveau()
	public(sim, { "Ana", "Ben" }, FANTOMES)
	monter(sim, "Ana")
	sim.avancer(21)
	O.envoyer(sim, "Ana", "Quitter")
	sim.avancer(3)
	assert(etat(sim, "Note"), "le vote est ouvert")
	local compte = id(sim, "Ana")
	sim.partir("Ana")
	sim.avancer(15)
	local garde = sim.magasin.Joueurs_v1["j_" .. compte].tickets
	assert(garde == 5, `{garde} tickets`)
	return nil
end)

essai("meilleur du moment : 3 votes au moins, 3 tickets de plus dans la même limite, et la place se perd en 30 minutes", function()
	local sim = O.nouveau()
	public(sim, { "Ana", "Ben", "Clo", "Dan" }, FANTOMES)
	local eva = public(sim, { "Vera", "Vera2", "Eva" })
	local lu = passage(sim, "Ana", 21, { Ben = 5, Clo = 5 })
	assert(lu == "Le public te donne 5,0 sur 5. Tu gagnes 5 tickets." and etat(sim, "Meilleur") == nil, "deux votes ne suffisent pas : " .. lu)
	lu = passage(sim, "Ben", 21, { Ana = 4, Clo = 4, Dan = 4 })
	assert(lu == "Le public te donne 4,0 sur 5. Meilleur du moment ! Tu gagnes 8 tickets.", lu)
	sim.avancer(0.5)
	assert(ecran(eva, "Compte") == "Meilleur du moment : Ben, 4,0 sur 5", ecran(eva, "Compte"))
	lu = passage(sim, "Clo", 21, { Ana = 4, Ben = 4, Dan = 4 })
	assert(lu == "Le public te donne 4,0 sur 5. Tu gagnes 5 tickets." and etat(sim, "Meilleur"):match("^Ben"), "à égalité, le premier garde sa place : " .. lu)
	lu = passage(sim, "Dan", 15, { Ana = 5, Ben = 5, Clo = 5 })
	assert(not lu:match("Meilleur") and etat(sim, "Meilleur"):match("^Ben"), "un passage trop court ne compte pas : " .. lu)

	-- Il reste 2 tickets à Dan pour aujourd'hui : le bonus ne passe pas au-dessus de la limite.
	sim.serveur.require(sim.serveur.jeu:GetService("ServerScriptService").Serveur.Noyau).gagnerDuJour(sim.serveur.parCle["joueur:Dan"], "Talents", 28, 30)
	lu = passage(sim, "Dan", 21, { Ana = 5, Ben = 4, Clo = 5 })
	assert(lu == "Le public te donne 4,7 sur 5. Meilleur du moment ! Tu gagnes 2 tickets.", lu)
	sim.partir("Dan")
	sim.avancer(0.5)
	assert(etat(sim, "Meilleur") == "Dan, 4,7 sur 5", "son nom reste, même parti")
	sim.heure += Talents.MOMENT
	sim.avancer(1)
	assert(etat(sim, "Meilleur") == nil and ecran(eva, "Compte") == "", "une demi-heure après, la place est à prendre")
	return nil
end)

essai("passer, ne pas répondre, être assis, sortir de la file, s'éloigner, se déconnecter : au suivant", function()
	local sim = O.nouveau()
	public(sim, { "Ana", "Ben", "Clo", "Dan", "Eli" })
	choisir(sim, "Ana")
	choisir(sim, "Ben")
	choisir(sim, "Clo")
	toucher(sim, "Ana", "Passer mon tour")
	sim.avancer(0.5)
	assert(dernier(sim, "Ana") == "Tu as passé ton tour." and etat(sim, "Appel") == id(sim, "Ben"))

	-- Ben est assis sur un banc du public : il lit pourquoi, et garde son tour jusqu'à la fin des 12 secondes.
	local banc, places = nil, 0
	for _, objet in scene(sim.serveur):GetDescendants() do
		if objet:IsA("Seat") then
			banc, places = objet, places + 1
			assert((objet.Position - scene(sim.serveur).Centre.Position).Magnitude < Talents.PUBLIC, "un banc trop loin pour noter")
			assert(objet.CFrame.LookVector.X > 0.99, "un banc qui tourne le dos à la scène")
		end
	end
	assert(places >= 15, `{places} places assises`)
	banc:Sit(sim.serveur.parCle["humanoid:Ben"])
	sim.avancer(0.2)
	toucher(sim, "Ben", "Monter")
	sim.avancer(0.3)
	assert(dernier(sim, "Ben") == "Lève-toi d'abord.")
	sim.avancer(12)
	assert(dernier(sim, "Ben"):match("pas répondu") and etat(sim, "Appel") == id(sim, "Clo"), "12 secondes en tout, puis au suivant")

	-- Clo change de genre, puis sort de la file avec la fenêtre.
	choisir(sim, "Clo", "Danse")
	assert(dernier(sim, "Clo") == "Nouveau thème : Danse.")
	sim.appuyer("Clo", scene(sim.serveur).Bornes:GetChildren()[2].Prendre)
	sim.avancer(0.2)
	toucher(sim, "Clo", "Sortir de la file")
	sim.avancer(0.5)
	assert(etat(sim, "File") == "" and etat(sim, "Appel") == nil and dernier(sim, "Clo") == "Tu as quitté la file.")

	-- On peut attendre jusqu'à la place ; plus loin, on perd son tour. Réapparaître ne fait rien perdre.
	choisir(sim, "Dan")
	choisir(sim, "Eli")
	placer(sim, "Dan", 0, 36)
	sim.avancer(1)
	sim.reapparaitre("Dan")
	sim.avancer(1)
	assert(etat(sim, "File"):match(","), "sur la place, il garde son tour")
	placer(sim, "Dan", -45, 90)
	sim.avancer(1)
	assert(not etat(sim, "File"):match(",") and dernier(sim, "Dan"):match("trop loin"), dernier(sim, "Dan"))
	sim.partir("Eli")
	sim.avancer(1)
	assert(etat(sim, "File") == "" and etat(sim, "Appel") == nil, "partie du jeu : la file se vide")
	placer(sim, "Dan", 110.8 - 47, 90)
	sim.avancer(0.5)
	O.envoyer(sim, "Dan", "TalentsFile", 1)
	sim.avancer(0.2)
	assert(etat(sim, "File") == "" and dernier(sim, "Dan") == "Approche-toi de la scène.", dernier(sim, "Dan"))
	return `{places} places assises`
end)

essai("la file a dix places ; celui qui vient de passer laisse les autres d'abord, mais seul il remonte tout de suite", function()
	local sim = O.nouveau()
	local noms = {}
	for i = 1, 12 do
		noms[i] = "J" .. i
	end
	public(sim, noms, FANTOMES)
	for i = 1, 12 do
		placer(sim, "J" .. i, 90, 90)
	end
	monter(sim, "J1")
	for i = 2, 12 do
		O.envoyer(sim, "J" .. i, "TalentsFile", 1)
	end
	O.envoyer(sim, "J1", "TalentsFile", 1)
	for _, faux in { 0, 6, 1.5, "1", {} } do
		O.envoyer(sim, "J12", "TalentsFile", faux)
		sim.avancer(0.6)
	end
	local _, virgules = etat(sim, "File"):gsub(",", "")
	assert(virgules == 9 and not (etat(sim, "File") .. ","):match("^" .. id(sim, "J1") .. ","), etat(sim, "File"))
	O.envoyer(sim, "J12", "TalentsFile", 1)
	sim.avancer(0.2)
	assert(dernier(sim, "J12") == "La file est complète. Réessaie dans un instant !", dernier(sim, "J12"))
	for i = 4, 12 do
		sim.partir("J" .. i)
	end
	O.envoyer(sim, "J1", "Quitter")
	sim.avancer(1)

	-- J1 vient de passer. Il se remet dans la file avant J3 : J3 passe quand même d'abord.
	O.envoyer(sim, "J3", "TalentsFile")
	sim.avancer(0.6)
	O.envoyer(sim, "J1", "TalentsFile", 1)
	sim.avancer(0.6)
	O.envoyer(sim, "J3", "TalentsFile", 1)
	while etat(sim, "Appel") ~= id(sim, "J2") do
		sim.avancer(0.1)
	end
	O.envoyer(sim, "J2", "TalentsReponse", false)
	sim.avancer(0.5)
	assert(etat(sim, "Appel") == id(sim, "J3"), "J3 passe devant J1, qui vient de monter")
	O.envoyer(sim, "J3", "TalentsReponse", false)
	sim.avancer(0.5)
	assert(etat(sim, "Appel") == id(sim, "J1"), "seul dans la file, il n'attend pas deux minutes")
	return nil
end)

essai("une seule file à la fois : mégaphone ou talents, dans les deux sens", function()
	local sim = O.nouveau()
	public(sim, { "Ana" }, FANTOMES)
	local mega = O.carte(sim.serveur).Megaphone
	local function essayer(ou: string, x: number, z: number, attendu: string)
		placer(sim, "Ana", x, z)
		sim.avancer(0.6)
		O.envoyer(sim, "Ana", ou .. "File", 1)
		sim.avancer(0.1)
		local dedans = `{mega:GetAttribute("File") or ""}/{etat(sim, "File") or ""}`
		assert(dedans == attendu, `{ou} : {dedans}`)
	end
	local moi = tostring(id(sim, "Ana"))
	essayer("Megaphone", 0, 20, moi .. "/")
	O.envoyer(sim, "Ana", "MegaphoneReponse", true)
	sim.avancer(0.3)
	assert(O.donner(sim, "Ana", "Activite") == "Megaphone")
	essayer("Talents", 90, 90, "/") -- elle est sur l'autre scène : trop loin d'ici
	O.envoyer(sim, "Ana", "Quitter")
	sim.avancer(6)
	-- Assez près des deux à la fois : on garde l'une, et on lit pourquoi l'autre ne veut pas.
	essayer("Megaphone", 0, 20, moi .. "/")
	essayer("Talents", 75, 75, moi .. "/")
	assert(dernier(sim, "Ana") == "Tu attends déjà ton tour au mégaphone. Une seule file à la fois !", dernier(sim, "Ana"))
	O.envoyer(sim, "Ana", "MegaphoneFile")
	sim.avancer(0.2)
	essayer("Talents", 75, 75, "/" .. moi)
	essayer("Megaphone", 0, 20, "/" .. moi)
	assert(dernier(sim, "Ana") == "Tu attends déjà ton tour à la scène de talents. Une seule file à la fois !", dernier(sim, "Ana"))
	return nil
end)

essai("quitter, mourir, réapparaître ou se déconnecter sur scène : tout est rendu, et l'attribut s'en va toujours", function()
	local sim = O.nouveau()
	local ana = public(sim, { "Ana" }, { ecran = rbx.Vector2.new(844, 390), materiel = "Touch" })
	local clo = public(sim, { "Vera", "Clo" })
	local gui, tactile = ana.joueur.PlayerGui.Fete, ana.jeu:GetService("GuiService")
	local toit = scene(ana).Ecrans.Ecran
	local avant = O.corps(sim.serveur, "Ana").Position
	for i, finir in
		{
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
	do
		placer(sim, "Ana", 86, 81)
		ana.camera.CFrame = CFrame.new(86, 8, 81) * CFrame.Angles(0, 1, 0)
		local regard = ana.camera.CFrame.LookVector
		monter(sim, "Ana")
		assert(not tactile.TouchControlsEnabled and toit.Transparency == 1 and not toit.Gui.Enabled, "écran dégagé pour celle qui passe")
		assert(scene(clo).Ecrans.Ecran.Transparency == 0 and not gui.Menu.Visible and not O.bouton(ana, "Bravo"))
		sim.avancer(2)
		finir()
		sim.avancer(0.3)
		assert(O.donner(sim, "Ana", "Talents") == nil and O.donner(sim, "Ana", "Activite") == nil, "attribut retiré, cas " .. i)
		if i == 2 then
			sim.reapparaitre("Ana")
			sim.avancer(0.3)
		end
		assert(not O.corps(sim.serveur, "Ana").Anchored and tactile.TouchControlsEnabled and gui.Menu.Visible, "commandes et menu rendus")
		assert(toit.Transparency == 0 and toit.Gui.Enabled and not O.bouton(ana, "Autre idée"), "écrans rendus")
		assert(ana.camera.CameraType == rbx.Enum.CameraType.Custom, "caméra rendue")
		assert(ana.camera.CFrame.LookVector:Dot(regard) > 0.999, "tournée comme avant de monter, cas " .. i)
		assert(i > 1 or (O.corps(sim.serveur, "Ana").Position - avant).Magnitude < 0.5, "place rendue")
		assert(sim.serveur.parCle["humanoid:Ana"]:FindFirstChildOfClass("IKControl") == nil, "bras relâché")
		sim.avancer(Talents.RESULTAT + 1)
	end

	-- Déconnexion en plein passage : on n'attend ni étoiles ni merci, on passe vite à la suite.
	placer(sim, "Ana", 86, 81)
	monter(sim, "Ana")
	sim.avancer(12)
	choisir(sim, "Clo")
	sim.partir("Ana")
	sim.avancer(0.6)
	assert(etat(sim, "Parleur") == nil and O.bouton(clo, "Monter"), "au suivant")
	-- Et pendant qu'on la note : la moyenne sort quand même, sans erreur.
	toucher(sim, "Clo", "Monter")
	sim.avancer(12)
	toucher(sim, "Clo", "Quitter")
	sim.avancer(0.4)
	sim.partir("Clo")
	sim.avancer(Talents.NOTER + Talents.RESULTAT + 1)
	assert(etat(sim, "Parleur") == nil and etat(sim, "Note") == nil and etat(sim, "Moyenne") == nil, "la scène est libre")
	return nil
end)

essai("signaler : il faut 3 joueurs qui sont là depuis longtemps ; l'exclusion vaut aussi au mégaphone, et personne ne note un passage arrêté", function()
	local sim = O.nouveau()
	public(sim, { "Ana" }, FANTOMES)
	local ben = public(sim, { "Vera", "Ben" })
	public(sim, { "Clo", "Dan" }, FANTOMES)
	sim.heure += VIEUX
	public(sim, { "Nouveau" }, FANTOMES)
	monter(sim, "Ana")
	toucher(sim, "Ben", "Options")
	sim.avancer(0.2)
	toucher(sim, "Ben", "Signaler ce tour")
	sim.avancer(0.1)
	assert(dernier(sim, "Ben") == "Laisse-lui quelques secondes pour commencer.", dernier(sim, "Ben"))
	sim.avancer(12)
	local fin = etat(sim, "Fin")
	local function signaler(nom: string, attendu: string)
		O.envoyer(sim, nom, "TalentsSignaler", fin)
		sim.avancer(0.2)
		assert(dernier(sim, nom):match(attendu), `{nom} : {dernier(sim, nom)}`)
	end
	toucher(sim, "Ben", "Signaler ce tour")
	sim.avancer(0.2)
	assert(dernier(sim, "Ben"):match("^C'est noté"), dernier(sim, "Ben"))
	signaler("Ben", "déjà signalé")
	signaler("Nouveau", "ne compte pas")
	signaler("Ana", "ne compte pas")
	signaler("Clo", "^C'est noté")
	placer(sim, "Dan", 110.8 - 47, 90)
	sim.avancer(0.2)
	signaler("Dan", "ne compte pas")
	assert(O.donner(sim, "Ana", "Activite") == "Talents", "deux votes ne suffisent pas")
	placer(sim, "Dan", 90, 90)
	sim.avancer(0.2)
	signaler("Dan", "^C'est noté")
	assert(O.donner(sim, "Ana", "Activite") == nil, "trois votes arrêtent le passage")
	assert(dernier(sim, "Ana") == "Le public a arrêté ton tour. Tu pourras revenir dans 10 min.", dernier(sim, "Ana"))
	sim.avancer(0.5)
	assert(etat(sim, "Parleur") == nil and etat(sim, "Note") == nil and not etoile(ben, 1) and O.donner(sim, "Ana", "Tickets") == 0, "ni notes ni tickets")
	O.envoyer(sim, "Ana", "TalentsFile", 1)
	sim.avancer(0.2)
	assert(etat(sim, "File") == "" and dernier(sim, "Ana"):match("Reviens dans 10 min"), dernier(sim, "Ana"))
	placer(sim, "Ana", 0, 20)
	sim.avancer(0.2)
	O.envoyer(sim, "Ana", "MegaphoneFile", 1)
	sim.avancer(0.2)
	assert(not O.carte(sim.serveur).Megaphone:GetAttribute("File") and dernier(sim, "Ana"):match("Reviens dans 10 min"), "au mégaphone non plus")
	return nil
end)

essai("réactions : regroupées, pas de loin ni de celle qui passe ; elle lit son total sur l'écran ; assis sur un banc, on réagit et on note pareil", function()
	local sim = O.nouveau()
	public(sim, { "Ana", "Clo", "Loin" }, FANTOMES)
	local ben = public(sim, { "Vera", "Ben" })
	monter(sim, "Ana")
	placer(sim, "Loin", 110.8 - 47, 90)
	sim.avancer(0.2)
	local envois, sons = 0, #sim.sons
	scene(sim.serveur):GetAttributeChangedSignal("Bravo"):Connect(function()
		envois += 1
	end)
	for _ = 1, 20 do -- deux secondes à marteler le bouton
		toucher(sim, "Ben", "Bravo")
		for _, nom in { "Ana", "Clo", "Loin" } do
			O.envoyer(sim, nom, "TalentsReaction", 1)
		end
		sim.avancer(0.1)
	end
	sim.avancer(0.5)
	assert(etat(sim, "Bravo") == 4 and envois <= 5 and #sim.sons > sons, `deux joueurs, deux secondes : {etat(sim, "Bravo")}, {envois} envois`)
	toucher(sim, "Ben", "Confettis")
	sim.avancer(0.6)
	assert(ecran(ben, "Compte") == "4 bravos, 1 confetti" and #O.emissions(sim, ben) > 0, ecran(ben, "Compte"))
	assert(O.donner(sim, "Ben", "Tickets") == 0, "réagir ne rapporte rien")

	scene(sim.serveur):FindFirstChildWhichIsA("Seat", true):Sit(sim.serveur.parCle["humanoid:Ben"])
	sim.avancer(10)
	assert(ben.parCle["humanoid:Ben"].Sit, "Ben est assis")
	toucher(sim, "Ben", "Haha")
	sim.avancer(0.6)
	assert(etat(sim, "Haha") == 1)
	O.envoyer(sim, "Ana", "Quitter")
	sim.avancer(0.4)
	sim.toucher("Ben", etoile(ben, 5))
	O.envoyer(sim, "Clo", "TalentsNote", etat(sim, "Note"), 4)
	sim.avancer(Talents.NOTER + 0.3)
	assert(etat(sim, "Moyenne") == 4.5, `5 et 4 : {etat(sim, "Moyenne")}`)
	return `{envois} envois pour 80 messages`
end)

essai("voix : pleine jusqu'aux bancs, l'habituelle hors du public ; le mégaphone baisse au feu de camp et devant un passage ; tout est rendu à la fin", function()
	local sim = O.nouveau()
	local ana = public(sim, { "Ana" }, { micro = true }) -- elle passe
	local ben = public(sim, { "Vera", "Ben" }) -- sur les bancs
	local clo = sim.arriver("Clo") -- sur la place
	local dan = sim.arriver("Dan") -- au feu de camp
	local eva = public(sim, { "Eva" }) -- sur les bancs, mais elle a coupé la scène
	sim.arriver("Meg", { micro = true }) -- au mégaphone
	placer(sim, "Dan", -94, 98.5)
	eva.tirer(O.menu(eva)["Entendre la scène de talents : oui"], "Activated")
	-- Le volume de cette voix à cette distance, chez ce joueur : la courbe est droite entre deux points.
	local function volume(client: any, qui: string, distance: number): number
		local avant, apres = { -math.huge, nil }, { math.huge, nil } :: any
		for d, v in client.parCle["perso:" .. qui]:FindFirstChildWhichIsA("AudioEmitter", true):GetDistanceAttenuation() do
			avant = if d <= distance and d > avant[1] then { d, v } else avant
			apres = if d >= distance and d < apres[1] then { d, v } else apres
		end
		if not avant[2] or not apres[2] or avant[1] == apres[1] then
			return avant[2] or apres[2]
		end
		return avant[2] + (apres[2] - avant[2]) * (distance - avant[1]) / (apres[1] - avant[1])
	end
	local function verifier(client: any, qui: string, distance: number, voulu: number, quoi: string)
		local v = volume(client, qui, distance)
		assert(math.abs(v - voulu) < 0.011, `{quoi} : {client.joueur.Name} entend {qui} à {v} à {distance} studs`)
	end
	local meg = sim.serveur.parCle["joueur:Meg"]
	meg:SetAttribute("Megaphone", 1)
	sim.avancer(0.4)
	verifier(ben, "Ana", 25, 0.57, "personne sur scène : voix habituelle")
	verifier(ben, "Meg", 100, 1, "personne sur scène : le mégaphone s'entend")
	verifier(dan, "Meg", 100, 0.25, "au feu de camp, il baisse toujours")
	verifier(dan, "Meg", 400, 0.075, "au quart à toute distance")
	placer(sim, "Dan", -94, 75)
	sim.avancer(0.3)
	verifier(dan, "Meg", 100, 1, "à 23 studs du feu, il est rendu")

	monter(sim, "Ana", "Histoire")
	placer(sim, "Dan", 110, 33) -- sur le banc le plus proche du coin des lampions
	sim.avancer(0.3)
	for distance, voulu in { [5] = 1, [45] = 1, [60] = 0.5, [75] = 0, [200] = 0 } do
		verifier(ben, "Ana", distance, voulu, "sur scène")
	end
	verifier(clo, "Ana", 62, 0.06, "sur scène, de la place : voix habituelle")
	verifier(dan, "Ana", 57, 0.113, "sur scène, des lampions : elle ne couvre pas leur conversation")
	verifier(eva, "Ana", 2, 0, "elle a coupé la scène")
	verifier(ben, "Meg", 100, 0.25, "devant un passage, le mégaphone baisse")
	verifier(ana, "Meg", 100, 0.25, "pour celle qui passe aussi")
	verifier(clo, "Meg", 100, 1, "pas sur la place")
	local groupe = ben.jeu:GetService("SoundService").Musique
	sim.parler("Ana", 0.05)
	placer(sim, "Ben", 110.8 - 40, 90)
	sim.avancer(0.5)
	assert(math.abs(groupe.Volume - 0.3) < 0.01 and math.abs(clo.jeu:GetService("SoundService").Musique.Volume - 1) < 0.01, "sa voix baisse la musique au dernier rang, pas sur la place")
	assert(math.abs(eva.jeu:GetService("SoundService").Musique.Volume - 1) < 0.01, "ni chez celle qui a coupé la scène")

	toucher(sim, "Ana", "Quitter")
	sim.avancer(0.4)
	for _, client in { ben, clo, eva } do
		verifier(client, "Ana", 25, 0.57, "après : voix habituelle")
		verifier(client, "Meg", 100, 1, "après : le mégaphone est rendu")
	end
	-- Une réapparition fabrique une voix neuve : la bonne courbe revient.
	sim.avancer(Talents.NOTER + Talents.RESULTAT)
	monter(sim, "Ana", "Histoire")
	sim.reapparaitre("Meg")
	sim.avancer(0.4)
	verifier(ben, "Meg", 100, 0.25, "le mégaphone réapparaît")
	return nil
end)

essai("couper la scène pour soi : ni voix, ni réactions, ni étoiles, ni musique ; les autres ne perdent rien, et c'est gardé", function()
	local sim = O.nouveau()
	-- Le numéro du son n'est pas encore connu : on en met un faux, pour entendre quand la musique joue.
	local sons = sim.serveur.jeu:GetService("ReplicatedStorage").Commun.Sons
	sons.Source = (sons.Source:gsub("talents = { id = 0", "talents = { id = 4242"))
	public(sim, { "Ana" }, FANTOMES)
	local ben, clo = public(sim, { "Vera", "Ben" }), public(sim, { "Vera2", "Vera3", "Clo" })
	local function musique(client: any): any
		for _, son in scene(client).Centre:GetChildren() do
			if son:IsA("Sound") and son.SoundId == "rbxassetid://4242" and son.Volume > 0 then
				return son
			end
		end
		return nil
	end
	O.envoyer(sim, "Ana", "TalentsFile", 4) -- danse
	sim.avancer(0.5)
	assert(not musique(ben), "pas encore")
	O.envoyer(sim, "Ana", "TalentsReponse", true)
	sim.avancer(0.5)
	local son = musique(ben)
	assert(son and son.Playing and son.Looped and son.RollOffMaxDistance == 75 and son.SoundGroup.Name == "Musique", "la musique de danse, seulement près de la scène")
	toucher(sim, "Ben", "Options")
	sim.avancer(0.2)
	toucher(sim, "Ben", "Couper la scène pour moi")
	sim.avancer(0.3)
	assert(O.donner(sim, "Ben", "SansTalents") == true and O.donner(sim, "Clo", "SansTalents") ~= true, "réglage gardé par le serveur")
	toucher(sim, "Ben", "Fermer")
	sim.avancer(1.5)
	assert(not musique(ben) and musique(clo), "la musique se tait chez Ben seulement")
	assert(not O.bouton(ben, "Bravo") and O.bouton(clo, "Bravo") and O.bouton(ben, "Options"), "il peut toujours la remettre")
	local avant, mots = #sim.sons, { [ben] = 0, [clo] = 0 }
	toucher(sim, "Clo", "Haha")
	sim.avancer(1.1, function() -- une réaction par seconde au plus
		for client in mots do
			for _, objet in scene(client).Centre:GetDescendants() do
				mots[client] += if objet:IsA("BillboardGui") and objet.Enabled then 1 else 0
			end
		end
	end)
	toucher(sim, "Clo", "Confettis")
	sim.avancer(0.6)
	for i = avant + 1, #sim.sons do
		assert(sim.sons[i].monde ~= ben, "les rires se taisent chez Ben")
	end
	assert(mots[ben] == 0 and mots[clo] > 0, "les mots ne volent que chez Clo")
	assert(#O.emissions(sim, ben) == 0 and #O.emissions(sim, clo) > 0, "les confettis aussi")
	sim.avancer(8)
	O.envoyer(sim, "Ana", "Quitter")
	sim.avancer(0.4)
	assert(not etoile(ben, 1) and etoile(clo, 1), "pas d'étoiles chez Ben")
	sim.avancer(1.5)
	assert(not musique(clo) and #scene(clo).Centre:GetChildren() == #scene(ben).Centre:GetChildren(), "la musique s'arrête avec le passage, et ne laisse rien")
	return nil
end)

essai("rideau et projecteur : ils suivent le spectacle en douceur, d'un coup en animations réduites, et le nouveau venu voit l'état du moment", function()
	local sim = O.nouveau()
	public(sim, { "Ana" }, FANTOMES)
	local ben = public(sim, { "Vera", "Ben" })
	local calme = public(sim, { "Calme" }, { mouvementReduit = true })
	calme.joueur:SetAttribute("AnimReduites", true)
	-- La largeur du rideau de gauche, en part de sa largeur entière.
	local function rideau(client: any): number
		local function large(monde: any): number
			local x = 0
			for _, objet in scene(monde).Rideau.Gauche:GetDescendants() do
				x = if objet:IsA("BasePart") and objet.Name ~= "Pivot" then math.max(x, objet.Size.X) else x
			end
			return x
		end
		return large(client) / large(sim.serveur)
	end
	local function lampe(client: any): number
		return scene(client).Projecteur.Tete.Lampe.SpotLight.Brightness
	end
	local function faisceau(client: any): number -- sa longueur
		local taille = scene(client).Projecteur.Faisceau:FindFirstChildWhichIsA("BasePart", true).Size
		return math.max(taille.X, taille.Y, taille.Z)
	end
	sim.avancer(3)
	assert(math.abs(rideau(ben) - 0.5) < 0.02 and lampe(ben) == 0 and faisceau(ben) < 1.1, `au repos, à moitié ouvert : {rideau(ben)}`)
	O.envoyer(sim, "Ana", "TalentsFile", 1)
	sim.avancer(3)
	assert(rideau(ben) > 0.97, `fermé pendant qu'on appelle : {rideau(ben)}`)
	O.envoyer(sim, "Ana", "TalentsReponse", true)
	local avantL, avantR, pire, pireR = lampe(ben), rideau(ben), 0, 0
	sim.avancer(0.3)
	assert(rideau(calme) < 0.2 and lampe(calme) > 2.9, "animations réduites : tout de suite")
	assert(rideau(ben) > 0.4 and lampe(ben) < 2, "en douceur pour les autres")
	sim.avancer(4, function()
		pire, pireR = math.min(pire, lampe(ben) - avantL), math.max(pireR, rideau(ben) - avantR)
		avantL, avantR = lampe(ben), rideau(ben)
	end)
	assert(rideau(ben) < 0.2 and lampe(ben) > 2.9 and pire >= -0.001 and pireR <= 0.001, "ouvert et allumé, sans jamais clignoter")
	local tete, corps = scene(ben).Projecteur.Tete, O.corps(ben, "Ana")
	local vers = (corps.Position - tete.Pivot.Position).Unit
	assert(tete.Lampe.CFrame.LookVector:Dot(vers) > 0.999 and faisceau(ben) > 18, "le projecteur vise celle qui passe")

	-- Elle arrive au milieu : elle voit le passage en cours, et tout le public avec elle.
	sim.avancer(30)
	local tard = public(sim, { "Tard" })
	sim.avancer(0.5)
	assert(ecran(tard, "Haut") == "EN SCÈNE : Ana" and ecran(tard, "Temps") == ecran(ben, "Temps") and ecran(tard, "Milieu") == "Blague", ecran(tard, "Haut"))
	assert(O.bouton(tard, "Bravo"), "elle peut applaudir")
	sim.avancer(3)
	assert(rideau(tard) < 0.2 and lampe(tard) > 2.9)
	O.envoyer(sim, "Ana", "Quitter")
	sim.avancer(3)
	assert(rideau(ben) > 0.9 and lampe(ben) < 0.1, `rideau, et noir : {rideau(ben)}, {lampe(ben)}`)
	return nil
end)

return essais
