-- Buvettes : acheter, préparer, manger, trinquer, offrir, et tout ce qui peut mal tourner.
local rbx = require("@lune/roblox")
local O = require("./outils")
local Buvettes = require("../src/commun/Buvettes")
local CFrame, V = rbx.CFrame, rbx.Vector3.new

local essais = {}
local function essai(nom: string, f: () -> string?)
	table.insert(essais, { nom, f })
end

-- 1. Outils de ces essais
local function buvette(monde: any, numero: number): any
	return O.carte(monde).Decor["Buvette" .. numero]
end
-- Devant le comptoir, « x » studs à côté du milieu.
local function placer(sim: any, nom: string, numero: number, x: number)
	O.corps(sim.clientDe[nom], nom).CFrame = buvette(sim.serveur, numero).Comptoir.CFrame * CFrame.new(x, 1.2, -4)
end
-- Des joueurs côte à côte devant une buvette, tous les 3 studs.
local function fete(numero: number, noms: { string }, options: any): any
	local sim = O.nouveau()
	sim.pas = 1 / 20
	for i, nom in noms do
		sim.arriver(nom, options)
		placer(sim, nom, numero, i * 3 - 6)
	end
	sim.avancer(0.1)
	return sim
end
local function joueur(sim: any, nom: string): any
	return sim.serveur.parCle["joueur:" .. nom]
end
local function objet(monde: any, nom: string): any
	local perso = monde.parCle["perso:" .. nom]
	return perso and perso:FindFirstChildOfClass("Tool")
end
local function envoyer(sim: any, nom: string, ...: any)
	sim.clientDe[nom].jeu:GetService("ReplicatedStorage").Reseau.Action:FireServer(...)
end
local function commander(sim: any, nom: string, numero: number, quoi: string) -- « Acheter » ou « Preparer »
	sim.appuyer(nom, buvette(sim.serveur, numero).Comptoir[quoi])
end
-- Une gourmandise en main, animation d'arrivée finie.
local function acheter(sim: any, nom: string, numero: number)
	placer(sim, nom, numero, 0)
	sim.avancer(0.6)
	commander(sim, nom, numero, "Acheter")
	sim.avancer(1.5)
	assert(objet(sim.serveur, nom), nom .. " a sa gourmandise")
end
-- Vrai si ce joueur a reçu ce message depuis la dernière fois qu'on a demandé.
local lus = {}
local function lu(sim: any, nom: string, texte: string): boolean
	local trouve = false
	for i = lus[sim] or 1, #sim.messages do
		local m = sim.messages[i]
		trouve = trouve or (m.joueur == nom and tostring(m.texte):find(texte, 1, true) ~= nil)
	end
	lus[sim] = #sim.messages + 1
	return trouve
end
local function pieces(sim: any, nom: string): number
	return O.donner(sim, nom, "Pieces")
end
-- Joue le mini-jeu : un vrai par geste à réussir, un faux par geste à rater ; sans valeur, il ne touche à rien.
local function cuisiner(sim: any, nom: string, gestes: { boolean })
	local debut = O.donner(sim, nom, "BuvetteDebut")
	for n, reussir in gestes do
		local bas, largeur = Buvettes.zone(debut, n)
		repeat
			sim.avancer(sim.pas)
			local t = sim.heure - debut
			local ecart = math.abs(Buvettes.repere(t) - bas - largeur / 2) - largeur / 2 -- négatif : dans le vert
		until Buvettes.geste(t) == n and (if reussir then ecart < -0.05 else ecart > 0.08)
		sim.toucher(nom, O.bouton(sim.clientDe[nom], Buvettes.PLATS[O.donner(sim, nom, "BuvetteStand")].geste))
	end
	sim.avancer(debut + Buvettes.DUREE + 0.6 - sim.heure)
end
-- La taille des morceaux, sans la poignée invisible (GetExtentsSize changerait quand la main tourne).
local function grosseur(tenue: any): number
	local total = 0
	for _, p in tenue:GetChildren() do
		total += if p.Name == "Handle" then 0 else p.Size.Magnitude
	end
	return total
end
local function compter(monde: any): number
	local n = 0
	for _, o in monde.jeu.Workspace:GetDescendants() do
		n += if o:IsA("Tool") then 1 else 0
	end
	return n
end

-- 2. La règle du mini-jeu
essai("mini-jeu : 10 secondes, 3 gestes, une zone verte qui rétrécit et reste dans la barre", function()
	assert(Buvettes.DUREE == 10 and #Buvettes.ZONES == 3)
	for i = 0, 400 do
		local debut = 1766900000 + i * 37.913
		assert(Buvettes.geste(0.99) == nil and Buvettes.geste(10.01) == nil and Buvettes.juger(debut, debut - 5) == nil)
		local avant = 1
		for n = 1, 3 do
			local bas, largeur = Buvettes.zone(debut, n)
			assert(largeur < avant and bas >= 0.19 and bas + largeur <= 0.97, "zone dans la barre, plus petite à chaque fois")
			avant = largeur
			local bon, mauvais = 0, 0
			for k = 0, 299 do -- toutes les 10 ms
				local t = 1 + (n - 1) * 3 + k / 100
				local x = Buvettes.repere(t)
				local geste, reussi = Buvettes.juger(debut, debut + t)
				assert(geste == n and x >= 0 and x <= 1)
				assert(reussi or x < bas or x > bas + largeur, "ce qui est dans le vert est réussi")
				assert(not reussi or (x > bas - 0.03 and x < bas + largeur + 0.03), "ce qui est loin du vert est raté")
				bon += if reussi then 1 else 0
				mauvais += if reussi then 0 else 1
			end
			assert(bon >= 40 and mauvais >= 100, "ni impossible, ni gagné d'avance")
		end
	end
	return nil
end)

-- 3. Acheter
essai("acheter : payé une seule fois, objet en main, double appui, sans argent, trop loin", function()
	local sim = fete(3, { "Ana", "Ben" })
	local ana, ben = sim.clientDe.Ana, sim.clientDe.Ben
	local acheterIci, preparerIci = O.prompt(ana, "Acheter (10 pièces)"), O.prompt(ana, "Préparer moi-même")
	assert(acheterIci.ObjectText == "Crêpes" and preparerIci.ObjectText == "Crêpes (gratuit)" and acheterIci.HoldDuration == 0, "deux boutons de Roblox")
	assert(acheterIci.KeyboardKeyCode ~= preparerIci.KeyboardKeyCode and acheterIci.GamepadKeyCode ~= preparerIci.GamepadKeyCode, "deux touches : on les voit ensemble")
	assert(not O.bouton(ana, "Manger") and not O.prompt(ana, "Offrir") and not O.prompt(ana, "Trinquer"), "rien en main : rien d'autre")
	commander(sim, "Ana", 3, "Acheter")
	for _ = 1, 5 do -- double appui, et un tricheur qui insiste
		envoyer(sim, "Ana", "BuvetteAcheter", 3, false)
		envoyer(sim, "Ana", "BuvetteAcheter", 3, true)
	end
	assert(pieces(sim, "Ana") == 30, "payé une seule fois : " .. pieces(sim, "Ana"))
	assert(not O.fenetre(ana), "aucune fenêtre")
	sim.avancer(1.5)
	for _, monde in { sim.serveur, sim.clientDe.Ana, sim.clientDe.Ben } do
		assert(objet(monde, "Ana").Name == "Crepe" and compter(monde) == 1, "une crêpe, une seule, vue de tous")
	end
	local crepe = objet(sim.serveur, "Ana")
	assert((crepe.Handle.Position - sim.serveur.parCle["perso:Ana"].RightHand.Position).Magnitude < 1, "dans la main droite")
	assert(O.bouton(ana, "Manger") and O.prompt(ana, "Offrir ta crêpe").ObjectText == "Ben" and not O.prompt(ana, "Trinquer"), "manger, ou offrir à Ben")
	assert(not O.prompt(ben, "Offrir") and not O.bouton(ben, "Manger"), "Ben n'a rien en main")

	-- La remplacer : le bouton dit ce qu'on perd, et il faut le tenir appuyé.
	envoyer(sim, "Ana", "BuvetteAcheter", 3, false)
	assert(objet(sim.serveur, "Ana") == crepe and pieces(sim, "Ana") == 30, "un appareil qui ne sait pas encore qu'il en a une ne la perd pas")
	for _, bouton in { acheterIci, preparerIci } do
		assert(bouton.HoldDuration > 0.5 and bouton.ObjectText == "À la place de ta crêpe", bouton.ObjectText)
	end
	assert(O.prompt(ben, "Acheter").HoldDuration == 0, "chez elle seulement")
	sim.avancer(0.6)
	commander(sim, "Ana", 3, "Acheter")
	sim.avancer(1.5)
	assert(objet(sim.serveur, "Ana") ~= crepe and crepe.Parent == nil and compter(sim.serveur) == 1 and pieces(sim, "Ana") == 20, "remplacée")

	-- Sans argent
	sim.serveur.require(sim.serveur.jeu:GetService("ServerScriptService").Serveur.Noyau).donnees[joueur(sim, "Ben")].pieces = 9
	commander(sim, "Ben", 3, "Acheter")
	assert(lu(sim, "Ben", "Il te faut 10 pièces") and not objet(sim.serveur, "Ben"), "9 pièces ne suffisent pas")
	-- Trop loin
	O.corps(sim.clientDe.Ana, "Ana").CFrame = CFrame.new(0, 3, 0)
	sim.avancer(0.6)
	envoyer(sim, "Ana", "BuvetteAcheter", 3, true)
	assert(lu(sim, "Ana", "Rapproche-toi") and pieces(sim, "Ana") == 20, "on n'achète pas de l'autre bout de la fête")
	return nil
end)

essai("à l'achat : la gourmandise rebondit sur le comptoir, puis arrive dans la main", function()
	local sim = fete(1, { "Ana", "Ben" })
	local function copie(monde: any): any -- celle qui fait le trajet
		for _, o in monde.jeu.Workspace:GetChildren() do
			if o:IsA("Model") and o.Name == "Model" and #o:GetChildren() > 0 then
				return o
			end
		end
		return nil
	end
	commander(sim, "Ana", 1, "Acheter")
	sim.avancer(sim.pas) -- ses pièces arrivent une par une
	for _, nom in { "Ana", "Ben" } do
		assert(copie(sim.clientDe[nom]), "l'animation se voit chez " .. nom)
	end
	local monde = sim.clientDe.Ben
	local comptoir = buvette(monde, 1).Comptoir.CFrame
	local hauts = {}
	sim.avancer(1.25, function()
		local vole = copie(monde)
		if vole then
			table.insert(hauts, comptoir:PointToObjectSpace(vole:GetChildren()[1].Position))
		end
		for _, p in objet(monde, "Ana"):GetChildren() do
			assert(p.Name == "Handle" or p.Transparency == if vole then 1 else 0, "jamais deux barbes à papa à la fois")
		end
	end)
	local bas, haut, sauts = math.huge, -math.huge, 0
	for i = 2, 16 do -- les 0,85 premières secondes : elle saute deux fois sur place
		bas, haut = math.min(bas, hauts[i].Y), math.max(haut, hauts[i].Y)
		if i > 2 and hauts[i].Y < hauts[i - 1].Y and hauts[i - 1].Y >= hauts[i - 2].Y then
			sauts += 1
		end
	end
	assert(haut - bas > 0.8 and sauts == 2, `deux rebonds : {sauts}, {haut - bas} studs`)
	sim.avancer(0.3)
	assert(compter(monde) == 1 and #hauts > 20, "la copie a fait le trajet")
	for _, p in objet(monde, "Ana"):GetChildren() do
		assert(p.Transparency == if p.Name == "Handle" then 1 else 0, "à la fin, la vraie est visible")
	end
	assert(not copie(monde), "et la copie a disparu")
	-- Animations réduites : elle est tout de suite dans la main.
	sim = fete(1, { "Zoe" }, { mouvementReduit = true })
	commander(sim, "Zoe", 1, "Acheter")
	for _, p in objet(sim.clientDe.Zoe, "Zoe"):GetChildren() do
		assert(p.Transparency == if p.Name == "Handle" then 1 else 0)
	end
	return nil
end)

-- 4. Préparer
essai("préparer : 2 gestes réussis sur 3 donnent la version maison, plus grande et décorée", function()
	for numero = 1, Buvettes.STANDS do
		local plat = Buvettes.PLATS[numero]
		local sim = fete(numero, { "Ana", "Ben" })
		local ana = sim.clientDe.Ana
		local avant = O.corps(sim.serveur, "Ana").Position
		commander(sim, "Ana", numero, "Preparer")
		assert(O.donner(sim, "Ana", "Activite") == "Cuisine" and pieces(sim, "Ana") == 40, "gratuit")
		sim.avancer(0.7)
		local place = buvette(sim.serveur, numero).Place1
		local corps = O.corps(sim.serveur, "Ana")
		assert((corps.Position - place.Centre.Position - V(0, 3, 0)).Magnitude < 0.3, "derrière le comptoir")
		assert(ana.camera.CameraType.Name == "Scriptable" and not ana.jeu:GetService("GuiService").TouchControlsEnabled)
		assert(O.bouton(ana, plat.geste) and O.bouton(ana, "Quitter"), "le bouton du geste, et la sortie")
		for main, cote in { RightHand = "MainDroite", LeftHand = "MainGauche" } do
			local ecart = (sim.serveur.parCle["perso:Ana"][main].Position - place:FindFirstChild(cote, true).WorldPosition).Magnitude
			assert(ecart < 0.6, `{plat.cle} : {main} tient l'appareil ({ecart})`)
		end
		cuisiner(sim, "Ana", { true, false, true })
		local fait = objet(sim.serveur, "Ana")
		assert(fait and fait.Name == plat.cle .. "Maison", "version maison")
		assert(lu(sim, "Ana", plat.bravo))
		assert((O.corps(sim.serveur, "Ana").Position - avant).Magnitude < 0.5 and not O.corps(sim.serveur, "Ana").Anchored, "de retour devant le comptoir")
		assert(ana.camera.CameraType.Name == "Custom" and ana.jeu:GetService("GuiService").TouchControlsEnabled, "caméra et commandes rendues")
		assert(place:GetAttribute("Debut") == nil and not sim.serveur.parCle["humanoid:Ana"]:FindFirstChildOfClass("IKControl"), "place libre, bras libres")
		local simple = sim.serveur.jeu:GetService("ServerStorage").Accessoires[plat.cle]
		assert(fait:GetExtentsSize().Magnitude > simple:GetExtentsSize().Magnitude * 1.2, "plus grande")
		assert(#fait:GetChildren() > #simple:GetChildren(), "et décorée")
	end
	return nil
end)

essai("préparer : raté, on reçoit quand même la simple ; quitté, rien ; 20 secondes entre deux ; deux places", function()
	local sim = fete(3, { "Ana", "Ben", "Clo" })
	commander(sim, "Ana", 3, "Preparer")
	cuisiner(sim, "Ana", { true, false, false })
	assert(objet(sim.serveur, "Ana").Name == "Crepe" and lu(sim, "Ana", "Pas mal ! Elle est un peu tordue, mais elle est bonne."))
	assert(objet(sim.serveur, "Ana").Grip ~= CFrame.new(), "un peu tordue, pour de vrai")

	envoyer(sim, "Ana", "BuvettePreparer", 3, true)
	assert(O.donner(sim, "Ana", "Activite") == nil and lu(sim, "Ana", "20 secondes"), "pas deux d'affilée")
	sim.avancer(10)
	envoyer(sim, "Ana", "BuvettePreparer", 3, false)
	assert(O.donner(sim, "Ana", "Activite") == nil and lu(sim, "Ana", "déjà une gourmandise"), "elle n'est pas remplacée sans confirmer")
	sim.avancer(0.6)
	envoyer(sim, "Ana", "BuvettePreparer", 3, true)
	assert(O.donner(sim, "Ana", "Activite") == "Cuisine" and not objet(sim.serveur, "Ana"), "l'ancienne est rangée pendant qu'elle cuisine")
	commander(sim, "Ben", 3, "Preparer")
	commander(sim, "Clo", 3, "Preparer")
	assert(O.donner(sim, "Ben", "BuvettePlace") == "Place2" and O.donner(sim, "Clo", "Activite") == nil and lu(sim, "Clo", "Les deux places sont prises"))
	sim.avancer(2)
	sim.toucher("Ana", O.bouton(sim.clientDe.Ana, "Quitter"))
	assert(objet(sim.serveur, "Ana").Name == "Crepe", "elle retrouve celle qu'elle avait")
	sim.avancer(0.6)
	commander(sim, "Clo", 3, "Preparer")
	assert(O.donner(sim, "Clo", "BuvettePlace") == "Place1", "la place d'Ana est libre tout de suite")
	sim.partir("Ben")
	sim.avancer(12)
	assert(objet(sim.serveur, "Clo").Name == "Crepe" and objet(sim.serveur, "Ana").Name == "Crepe" and compter(sim.serveur) == 2, "sans toucher à rien : une simple")
	assert(not buvette(sim.serveur, 3).Place2:GetAttribute("Debut"), "Ben est parti : sa place est libre")
	return nil
end)

essai("préparer : un client debout devant l'appareil s'efface pour le cuisinier, l'autre cuisinier non ; ensuite on le revoit", function()
	local sim = fete(1, { "Ana", "Ben", "Clo" })
	commander(sim, "Ana", 1, "Preparer")
	commander(sim, "Clo", 1, "Preparer")
	local stand = buvette(sim.serveur, 1)
	local devant = stand.Comptoir.CFrame:PointToObjectSpace(stand[O.donner(sim, "Ana", "BuvettePlace")].Vue.Position).X
	placer(sim, "Ben", 1, devant)
	O.corps(sim.clientDe.Ben, "Ben").CFrame *= CFrame.new(0, 0, 1.9) -- tout contre le comptoir
	sim.avancer(0.6)
	local function cache(nom: string): boolean
		return sim.clientDe.Ana.parCle["perso:" .. nom].Head.LocalTransparencyModifier == 1
	end
	assert(O.donner(sim, "Clo", "Activite") == "Cuisine", "Clo cuisine à côté")
	assert(cache("Ben") and not cache("Clo") and not cache("Ana"), "seul le client s'efface")
	commander(sim, "Ben", 1, "Acheter")
	sim.avancer(1.5)
	for _, piece in objet(sim.clientDe.Ana, "Ben"):GetDescendants() do
		assert(not piece:IsA("BasePart") or piece.LocalTransparencyModifier == 1, "sa gourmandise aussi")
	end
	sim.toucher("Ana", O.bouton(sim.clientDe.Ana, "Quitter"))
	sim.avancer(0.5)
	assert(not cache("Ben"), "on revoit Ben")
	return nil
end)

essai("préparer : Espace et A comptent, même prises par le saut de Roblox ; un doigt posé longtemps ne compte qu'une fois", function()
	for _, cas in { { "KeyboardAndMouse", "Space" }, { "Gamepad", "ButtonA" }, { "Gamepad", "ButtonR2" }, { "Touch" } } do
		local sim = fete(1, { "Ana" }, { materiel = cas[1] })
		local ana, gestes = sim.clientDe.Ana, 0
		ana.jeu:GetService("ReplicatedStorage").Reseau.Evenement.OnClientEvent:Connect(function(nom)
			gestes += if nom == "BuvetteGeste" then 1 else 0
		end)
		commander(sim, "Ana", 1, "Preparer")
		local debut = O.donner(sim, "Ana", "BuvetteDebut")
		for n = 1, 3 do
			sim.avancer(debut + Buvettes.ENTREE + n * 3 - 2 - sim.heure)
			if cas[2] then
				sim.entree("Ana", { KeyCode = rbx.Enum.KeyCode[cas[2]], prisParInterface = true })
			elseif n < 3 then -- posé au premier geste, relevé pendant le deuxième
				sim.toucher("Ana", O.bouton(ana, Buvettes.PLATS[1].geste), if n == 1 then "Begin" else "End")
			end
		end
		sim.avancer(0.5)
		assert(gestes == if cas[2] then 3 else 1, `{cas[2] or "doigt posé"} : {gestes} gestes`)
	end
	return nil
end)

essai("préparer : un appui par geste, les heures inventées ne comptent pas, mort et réapparition rendent tout", function()
	local sim = fete(4, { "Ana", "Ben" })
	commander(sim, "Ana", 4, "Preparer")
	local debut = O.donner(sim, "Ana", "BuvetteDebut")
	-- Un tricheur envoie d'un coup toutes les bonnes heures, passées et à venir.
	for n = 1, 3 do
		local bas, largeur = Buvettes.zone(debut, n)
		envoyer(sim, "Ana", "BuvetteGeste", debut + 1 + (n - 1) * 3 + (bas + largeur / 2) * Buvettes.ALLER)
	end
	sim.avancer(4)
	for _, faux in { 0 / 0, math.huge, -1, "4", true, {}, sim.heure - 2, sim.heure + 2 } :: { any } do
		envoyer(sim, "Ana", "BuvetteGeste", faux)
	end
	sim.avancer(debut + 10.6 - sim.heure)
	assert(objet(sim.serveur, "Ana").Name == "Gaufre", "aucun geste inventé ne compte")

	-- Rate, puis martèle le bouton : le premier appui de chaque geste fait foi.
	sim.avancer(12)
	commander(sim, "Ben", 4, "Preparer")
	debut = O.donner(sim, "Ben", "BuvetteDebut")
	sim.avancer(1.05)
	local ben = sim.clientDe.Ben
	for _ = 1, 170 do
		if O.bouton(ben, Buvettes.PLATS[4].geste) then
			sim.toucher("Ben", O.bouton(ben, Buvettes.PLATS[4].geste))
		end
		sim.avancer(0.05)
	end
	sim.avancer(1.5)
	assert(objet(sim.serveur, "Ben").Name == "Gaufre", "marteler le bouton ne sert à rien")

	-- Mort en pleine cuisine
	sim.avancer(20)
	envoyer(sim, "Ana", "BuvettePreparer", 4, true)
	sim.avancer(3)
	assert(O.donner(sim, "Ana", "Activite") == "Cuisine")
	sim.serveur.parCle["humanoid:Ana"].Health = 0
	sim.avancer(0.1)
	assert(O.donner(sim, "Ana", "Activite") == nil and not buvette(sim.serveur, 4).Place1:GetAttribute("Debut"))
	assert(O.donner(sim, "Ana", "BuvettePlat") == nil and compter(sim.serveur) == 1, "la gourmandise disparaît à la mort")
	sim.avancer(12)
	assert(not objet(sim.serveur, "Ana") and not O.corps(sim.serveur, "Ana").Anchored, "rien ne tombe dans la main du nouveau corps")
	assert(sim.clientDe.Ana.camera.CameraType.Name == "Custom" and sim.clientDe.Ana.jeu:GetService("GuiService").TouchControlsEnabled)
	return nil
end)

-- 5. Manger
essai("manger : trois bouchées, elle rapetisse, des miettes chez les voisins, puis plus rien", function()
	local sim = fete(4, { "Ana", "Ben" })
	acheter(sim, "Ana", 4)
	local humanoid = sim.serveur.parCle["humanoid:Ana"]
	local vitesse, sante = humanoid.WalkSpeed, humanoid.Health
	local gaufre = objet(sim.serveur, "Ana")
	local taille = grosseur(gaufre)
	for bouchee = 1, 3 do
		local avant = #O.emissions(sim, sim.clientDe.Ben)
		sim.toucher("Ana", O.bouton(sim.clientDe.Ana, "Manger"))
		sim.toucher("Ana", O.bouton(sim.clientDe.Ana, "Manger")) -- double appui : une seule bouchée
		sim.avancer(0.3)
		local bouche = sim.serveur.parCle["perso:Ana"].Head.Position
		assert((sim.serveur.parCle["perso:Ana"].RightHand.Position - bouche).Magnitude < 2.3, "la main va vers la bouche")
		sim.avancer(0.1)
		assert(#O.emissions(sim, sim.clientDe.Ben) == avant + 1, "des miettes, vues par Ben")
		if bouchee < 3 then
			local reste = grosseur(gaufre)
			assert(gaufre.Parent and reste < taille * 0.9, "elle rapetisse")
			for _, monde in { sim.clientDe.Ana, sim.clientDe.Ben } do
				assert(math.abs(grosseur(objet(monde, "Ana")) - reste) < 0.05, "chez tout le monde")
			end
			taille = reste
		end
		sim.avancer(0.8)
	end
	assert(gaufre.Parent == nil and compter(sim.serveur) == 0 and O.donner(sim, "Ana", "BuvettePlat") == nil, "tout mangé")
	assert(not O.bouton(sim.clientDe.Ana, "Manger"), "les boutons s'en vont")
	assert(humanoid.WalkSpeed == vitesse and humanoid.Health == sante, "aucun effet sur le jeu")
	envoyer(sim, "Ana", "BuvetteManger")
	sim.avancer(1)
	return nil
end)

-- 6. Trinquer
essai("trinquer : avec le plus proche, les deux bras se tendent, « Tchin ! » se voit autour et pas de loin", function()
	local sim = fete(3, { "Ana", "Ben", "Clo", "Dan" })
	acheter(sim, "Ana", 3)
	assert(not O.prompt(sim.clientDe.Ana, "Trinquer"), "personne n'a de quoi trinquer")
	envoyer(sim, "Ana", "BuvetteTrinquer")
	assert(lu(sim, "Ana", "Approche-toi de quelqu'un qui a aussi une gourmandise"), "le serveur le vérifie aussi")
	sim.avancer(Buvettes.ENTRE_TCHINS)
	acheter(sim, "Ben", 3)
	acheter(sim, "Clo", 3)
	placer(sim, "Ana", 3, 0)
	placer(sim, "Ben", 3, 4)
	placer(sim, "Clo", 3, -9)
	O.corps(sim.clientDe.Dan, "Dan").CFrame = CFrame.new(0, 3, -60)
	sim.avancer(2)
	local avant = #sim.emissions
	O.agir(sim, "Ana", "Trinquer")
	O.agir(sim, "Ben", "Trinquer") -- les deux appuient ensemble : un seul « Tchin ! »
	sim.avancer(0.5)
	local mains = {}
	for _, nom in { "Ana", "Ben", "Clo" } do
		mains[nom] = sim.serveur.parCle["perso:" .. nom].RightHand.Position
	end
	assert((mains.Ana - mains.Ben).Magnitude < 1.6, `les mains se rejoignent : {(mains.Ana - mains.Ben).Magnitude}`)
	assert(not sim.serveur.parCle["humanoid:Clo"]:FindFirstChildOfClass("IKControl"), "Clo est plus loin")
	sim.avancer(0.2)
	local function tchins(client: any): number
		local n = 0
		for _, o in client.jeu.Workspace:GetDescendants() do
			n += if o:IsA("TextLabel") and o.Text == "Tchin !" then 1 else 0
		end
		return n
	end
	assert(tchins(sim.clientDe.Ana) == 1 and tchins(sim.clientDe.Clo) == 1, "visible par ceux d'à côté")
	assert(tchins(sim.clientDe.Dan) == 0, "pas de l'autre bout de la fête")
	assert(#sim.emissions == avant + 2 * 3, "des étincelles sur les deux, chez les trois")
	sim.avancer(1.6)
	assert(tchins(sim.clientDe.Ana) == 0 and not sim.serveur.parCle["humanoid:Ana"]:FindFirstChildOfClass("IKControl"), "tout s'en va")
	assert(objet(sim.serveur, "Ana") and objet(sim.serveur, "Ben"), "chacun garde la sienne")
	placer(sim, "Clo", 3, 2)
	sim.avancer(0.1)
	O.agir(sim, "Clo", "Trinquer")
	sim.avancer(0.7)
	assert(tchins(sim.clientDe.Clo) == 1, "deux secondes plus tard, une autre amie trinque à son tour")
	return nil
end)

-- 7. Offrir
essai("offrir : accepté, l'objet change de main sans jamais être copié", function()
	local sim = fete(3, { "Ana", "Ben" })
	acheter(sim, "Ana", 3)
	local crepe = objet(sim.serveur, "Ana")
	placer(sim, "Ben", 3, 3)
	sim.avancer(0.1)
	O.agir(sim, "Ana", "Offrir")
	assert(O.menu(sim.clientDe.Ben)["Ana t'offre une crêpe !"] and O.bouton(sim.clientDe.Ben, "Refuser"), "la question arrive")
	assert(lu(sim, "Ana", "Tu proposes ta crêpe à Ben."))
	sim.avancer(1)
	sim.toucher("Ben", O.bouton(sim.clientDe.Ben, "Accepter"))
	assert(objet(sim.serveur, "Ben") == crepe and not objet(sim.serveur, "Ana") and compter(sim.serveur) == 1, "le même objet")
	assert(lu(sim, "Ana", "Ben prend ta crêpe !"))
	assert(not O.bouton(sim.clientDe.Ben, "Accepter"), "la question s'en va")
	assert(O.bouton(sim.clientDe.Ben, "Manger") and not O.bouton(sim.clientDe.Ana, "Manger"), "les boutons suivent")
	sim.avancer(1)
	for _, p in objet(sim.clientDe.Ana, "Ben"):GetChildren() do
		assert(p.Transparency == if p.Name == "Handle" then 1 else 0, "bien visible dans l'autre main")
	end

	-- 50 allers et retours
	local avant = #sim.serveur.jeu:GetDescendants()
	local noms = { "Ben", "Ana" }
	for i = 1, 50 do
		local de, a = noms[(i - 1) % 2 + 1], noms[i % 2 + 1]
		sim.avancer(Buvettes.ENTRE_OFFRES / 2 + 0.1)
		envoyer(sim, de, "BuvetteOffrir", sim.clientDe[de].parCle["joueur:" .. a])
		envoyer(sim, a, "BuvetteReponse", true)
		envoyer(sim, a, "BuvetteReponse", true)
		assert(objet(sim.serveur, a) == crepe and compter(sim.serveur) == 1, "échange " .. i)
	end
	sim.avancer(2)
	assert(#sim.serveur.jeu:GetDescendants() == avant, `rien en plus dans le monde : {avant} avant, {#sim.serveur.jeu:GetDescendants()} après`)
	return "50 échanges, toujours une seule crêpe"
end)

essai("offrir : refus poli, silence, et personne ne peut insister", function()
	local sim = fete(3, { "Ana", "Ben" })
	acheter(sim, "Ana", 3)
	placer(sim, "Ben", 3, 3)
	sim.avancer(0.1)
	O.agir(sim, "Ana", "Offrir")
	O.agir(sim, "Ana", "Offrir")
	assert(lu(sim, "Ana", "les mains prises"), "une seule offre à la fois")
	sim.toucher("Ben", O.bouton(sim.clientDe.Ben, "Refuser"))
	assert(lu(sim, "Ana", "Pas cette fois.") and objet(sim.serveur, "Ana") and not objet(sim.serveur, "Ben"))
	O.agir(sim, "Ana", "Offrir")
	assert(lu(sim, "Ana", "Attends un peu") and not O.bouton(sim.clientDe.Ben, "Accepter"), "5 secondes entre deux offres")
	sim.avancer(5.1)
	O.agir(sim, "Ana", "Offrir")
	assert(O.bouton(sim.clientDe.Ben, "Accepter"))
	sim.avancer(10.1)
	assert(not O.bouton(sim.clientDe.Ben, "Accepter"), "sans réponse, la question s'en va")
	sim.avancer(0.6)
	assert(lu(sim, "Ana", "Pas cette fois."), "un silence vaut un refus")
	envoyer(sim, "Ben", "BuvetteReponse", true)
	assert(objet(sim.serveur, "Ana") and not objet(sim.serveur, "Ben"), "trop tard pour changer d'avis")

	-- Deux fois non : plus d'offre pendant 10 minutes, même en partant et en revenant.
	sim.partir("Ana")
	sim.arriver("Ana", { id = 1 })
	sim.avancer(1)
	acheter(sim, "Ana", 3)
	sim.avancer(5)
	O.agir(sim, "Ana", "Offrir")
	assert(lu(sim, "Ana", "Ben n'en veut pas pour le moment.") and not O.bouton(sim.clientDe.Ben, "Accepter"), "Ben est tranquille")
	acheter(sim, "Ben", 3)
	placer(sim, "Ana", 3, 3)
	envoyer(sim, "Ana", "BuvetteManger")
	sim.avancer(1)
	envoyer(sim, "Ana", "BuvetteManger")
	sim.avancer(1)
	envoyer(sim, "Ana", "BuvetteManger")
	sim.avancer(1)
	O.agir(sim, "Ben", "Offrir")
	assert(O.bouton(sim.clientDe.Ana, "Accepter"), "dans l'autre sens, rien n'est bloqué")
	sim.toucher("Ana", O.bouton(sim.clientDe.Ana, "Accepter"))
	sim.pas = 1
	sim.avancer(601)
	sim.pas = 1 / 20
	placer(sim, "Ana", 3, 0)
	placer(sim, "Ben", 3, 3)
	sim.avancer(0.1)
	O.agir(sim, "Ana", "Offrir")
	assert(O.bouton(sim.clientDe.Ben, "Accepter"), "dix minutes plus tard, on peut redemander")
	return nil
end)

essai("offrir : trop loin, parti, déjà mangée, mains prises, entamée", function()
	local sim = fete(3, { "Ana", "Ben", "Clo" })
	acheter(sim, "Ana", 3)
	O.corps(sim.clientDe.Clo, "Clo").CFrame = CFrame.new(0, 3, 0)
	placer(sim, "Ben", 3, 3)
	sim.avancer(0.1)
	local function proposer()
		sim.avancer(5.1)
		placer(sim, "Ana", 3, 0)
		placer(sim, "Ben", 3, 3)
		sim.avancer(0.1)
		O.agir(sim, "Ana", "Offrir")
		assert(O.bouton(sim.clientDe.Ben, "Accepter"), "Ben a la question")
	end
	proposer() -- Ben s'éloigne avant de répondre
	O.corps(sim.clientDe.Ben, "Ben").CFrame = CFrame.new(0, 3, 30)
	sim.avancer(0.2)
	sim.toucher("Ben", O.bouton(sim.clientDe.Ben, "Accepter"))
	assert(lu(sim, "Ben", "Ana est trop loin") and objet(sim.serveur, "Ana") and not objet(sim.serveur, "Ben"))
	envoyer(sim, "Ana", "BuvetteOffrir", sim.clientDe.Ana.parCle["joueur:Clo"])
	assert(lu(sim, "Ana", "Clo est trop loin"), "on n'offre pas à distance")

	proposer() -- une bouchée pendant l'offre : Ben reçoit ce qui reste, et la question suivante le dit
	sim.toucher("Ana", O.bouton(sim.clientDe.Ana, "Manger"))
	sim.avancer(1)
	sim.toucher("Ben", O.bouton(sim.clientDe.Ben, "Refuser"))
	proposer()
	assert(O.menu(sim.clientDe.Ben)["Ana t'offre la fin de sa crêpe !"], "on ne cache pas qu'elle est entamée")
	for _ = 1, 2 do -- tout mangé pendant l'offre
		sim.toucher("Ana", O.bouton(sim.clientDe.Ana, "Manger"))
		sim.avancer(1)
	end
	sim.toucher("Ben", O.bouton(sim.clientDe.Ben, "Accepter"))
	assert(lu(sim, "Ben", "Ana n'a plus rien à offrir") and compter(sim.serveur) == 0)

	acheter(sim, "Ana", 3) -- Ben achète la sienne pendant l'offre
	proposer()
	commander(sim, "Ben", 3, "Acheter")
	sim.toucher("Ben", O.bouton(sim.clientDe.Ben, "Accepter"))
	assert(lu(sim, "Ben", "Tu as déjà les mains prises") and compter(sim.serveur) == 2)
	sim.avancer(5.1)
	envoyer(sim, "Ana", "BuvetteOffrir", sim.clientDe.Ana.parCle["joueur:Ben"])
	assert(lu(sim, "Ana", "Ben a les mains prises"))

	sim.partir("Ben") -- celui qui offre part pendant l'offre
	sim.arriver("Dan")
	placer(sim, "Dan", 3, 3)
	sim.avancer(0.1)
	O.agir(sim, "Ana", "Offrir")
	assert(O.bouton(sim.clientDe.Dan, "Accepter"))
	sim.partir("Ana")
	sim.toucher("Dan", O.bouton(sim.clientDe.Dan, "Accepter"))
	assert(lu(sim, "Dan", "Ana n'est plus là") and compter(sim.serveur) == 0, "la crêpe est partie avec Ana")
	sim.avancer(11)
	return nil
end)

essai("à plusieurs : le bouton va sur le plus proche ; on choisit en s'approchant", function()
	local sim = fete(2, { "Ana", "Ben", "Clo", "Dan" })
	local ana = sim.clientDe.Ana
	acheter(sim, "Ana", 2)
	acheter(sim, "Dan", 2)
	placer(sim, "Ana", 2, 0)
	placer(sim, "Ben", 2, 7)
	placer(sim, "Clo", 2, 3)
	O.corps(sim.clientDe.Dan, "Dan").CFrame = CFrame.new(0, 3, 0)
	sim.avancer(0.4)
	local function seul(texte: string, qui: string) -- un seul bouton, sur ce joueur
		local n = 0
		for _, o in ana.jeu.Workspace:GetDescendants() do
			n += if o:IsA("ProximityPrompt") and o.Name == "Voisin" then 1 else 0
		end
		local bouton = O.prompt(ana, texte)
		assert(n == 1 and bouton and bouton.ObjectText == qui and bouton.Parent == O.corps(ana, qui), `{texte} : {bouton and bouton.ObjectText}`)
	end
	seul("Offrir ton pop-corn", "Clo")
	placer(sim, "Dan", 2, 1.5)
	sim.avancer(0.4)
	seul("Trinquer", "Dan")
	O.corps(sim.clientDe.Dan, "Dan").CFrame = CFrame.new(0, 3, 0)
	placer(sim, "Ana", 2, 6)
	sim.avancer(0.4)
	seul("Offrir ton pop-corn", "Ben")
	O.agir(sim, "Ana", "Offrir")
	assert(O.bouton(sim.clientDe.Ben, "Accepter") and not O.bouton(sim.clientDe.Clo, "Accepter"))
	sim.toucher("Ben", O.bouton(sim.clientDe.Ben, "Accepter"))
	sim.avancer(0.4)
	assert(objet(sim.serveur, "Ben").Name == "Popcorn" and not O.prompt(ana, "Offrir") and O.prompt(sim.clientDe.Ben, "Offrir"), "le bouton suit la gourmandise")
	return nil
end)

-- 8. Le reste
essai("messages trafiqués : rien ne casse, rien ne s'obtient", function()
	local sim = fete(3, { "Ana", "Ben" })
	acheter(sim, "Ben", 3)
	placer(sim, "Ben", 3, 3)
	local ana = sim.clientDe.Ana
	local faux: { any } = {
		0 / 0, math.huge, -1, 0, 5, 1.5, 1e300, "3", "", true, {}, { 3 }, ana.jeu.Workspace, ana.parCle["perso:Ben"], ana.parCle["joueur:Ana"],
	}
	table.insert(faux, 3) -- le vrai numéro, mais on est trop loin
	O.corps(ana, "Ana").CFrame = CFrame.new(0, 3, 0)
	sim.avancer(0.1)
	for _, nom in { "BuvetteAcheter", "BuvettePreparer", "BuvetteGeste", "BuvetteManger", "BuvetteTrinquer", "BuvetteOffrir", "BuvetteReponse" } do
		for _, x in faux do
			envoyer(sim, "Ana", nom, x)
			envoyer(sim, "Ana", nom, x, true)
			sim.avancer(0.1)
		end
		envoyer(sim, "Ana", nom)
	end
	sim.avancer(1)
	assert(not objet(sim.serveur, "Ana") and pieces(sim, "Ana") == 40 and O.donner(sim, "Ana", "Activite") == nil)
	assert(objet(sim.serveur, "Ben") and compter(sim.serveur) == 1, "Ben n'a rien perdu")
	-- Offrir quand on n'a rien, ou accepter une offre faite à quelqu'un d'autre
	placer(sim, "Ana", 3, 0)
	sim.avancer(0.1)
	envoyer(sim, "Ana", "BuvetteOffrir", ana.parCle["joueur:Ben"])
	envoyer(sim, "Ana", "BuvetteReponse", true)
	assert(not objet(sim.serveur, "Ana") and not O.bouton(sim.clientDe.Ben, "Accepter"))
	return nil
end)

essai("rangée pendant une activité, rendue après ; perdue à la mort et au départ", function()
	local sim = fete(3, { "Ana", "Ben" })
	acheter(sim, "Ana", 3)
	local crepe = objet(sim.serveur, "Ana")
	local noyau = sim.serveur.require(sim.serveur.jeu:GetService("ServerScriptService").Serveur.Noyau)
	local poste
	sim.serveur.jouer(function()
		poste = noyau.installer(joueur(sim, "Ana"), "Essai", nil, function() end)
	end)
	assert(crepe.Parent == nil and not objet(sim.clientDe.Ben, "Ana") and not O.bouton(sim.clientDe.Ana, "Manger"), "la main est libre pour la carabine")
	envoyer(sim, "Ana", "BuvetteManger")
	envoyer(sim, "Ana", "BuvetteTrinquer")
	sim.avancer(1)
	sim.serveur.jouer(function()
		poste.quitter()
	end)
	assert(objet(sim.serveur, "Ana") == crepe and O.bouton(sim.clientDe.Ana, "Manger") and crepe:GetAttribute("Reste") == 3, "elle revient intacte")
	sim.reapparaitre("Ana")
	sim.avancer(1)
	assert(not objet(sim.serveur, "Ana") and compter(sim.serveur) == 0 and not O.bouton(sim.clientDe.Ana, "Manger"), "nouveau corps, mains vides")
	acheter(sim, "Ana", 3)
	sim.partir("Ana")
	assert(compter(sim.serveur) == 0 and compter(sim.clientDe.Ben) == 0, "partie avec elle")
	return nil
end)

essai("assis sur un banc : on mange, on trinque et on offre", function()
	local sim = fete(3, { "Ana", "Ben" })
	acheter(sim, "Ana", 3)
	acheter(sim, "Ben", 3)
	local sieges = {}
	for _, o in O.carte(sim.serveur):GetDescendants() do
		if o:IsA("Seat") and o.Name == "Siege" and o.CanTouch then
			table.insert(sieges, o)
		end
	end
	local a, b = nil, nil
	for _, s in sieges do
		for _, autre in sieges do
			local d = (s.Position - autre.Position).Magnitude
			if not a and d > 1.5 and d < 6 then
				a, b = s, autre
			end
		end
	end
	for nom, siege in { Ana = a, Ben = b } do
		sim.serveur.jouer(function()
			siege:Sit(sim.serveur.parCle["humanoid:" .. nom])
		end)
	end
	sim.avancer(3)
	assert(O.siegeDe(sim.serveur, "Ana") and O.siegeDe(sim.serveur, "Ben") and objet(sim.serveur, "Ana"), "assises avec leur crêpe")
	local avant = #sim.emissions
	O.agir(sim, "Ana", "Trinquer")
	sim.avancer(1.2)
	assert(#sim.emissions > avant, "tchin")
	for _ = 1, 3 do
		sim.toucher("Ben", O.bouton(sim.clientDe.Ben, "Manger"))
		sim.avancer(1)
	end
	assert(not objet(sim.serveur, "Ben"))
	O.agir(sim, "Ana", "Offrir")
	sim.toucher("Ben", O.bouton(sim.clientDe.Ben, "Accepter"))
	assert(objet(sim.serveur, "Ben") and not objet(sim.serveur, "Ana"))
	assert(O.siegeDe(sim.serveur, "Ana") and O.siegeDe(sim.serveur, "Ben"), "personne ne s'est levé")
	return nil
end)

essai("décor : grains qui sautent, crêpe toutes les 5 secondes, vapeur, un degré de vent ; au repos de loin et en animations réduites", function()
	local function bouger(sim: any, duree: number): { [string]: number }
		local monde, vus = sim.clientDe.Ana, {}
		local function suivre(nom: string, piece: any)
			vus[nom] = vus[nom] or { bas = math.huge, haut = -math.huge }
			vus[nom].bas, vus[nom].haut = math.min(vus[nom].bas, piece.Position.Y), math.max(vus[nom].haut, piece.Position.Y)
		end
		sim.avancer(duree, function()
			for i = 1, 6 do
				suivre("grain" .. i, buvette(monde, 2).Place1["Grain" .. i].Pivot)
			end
			suivre("crepe", buvette(monde, 3).Place1.Galette.Pivot)
			local _, angle = buvette(monde, 3).Auvent.Pivot.CFrame:ToObjectSpace(buvette(sim.serveur, 3).Auvent.Pivot.CFrame):ToAxisAngle()
			assert(math.abs(angle) <= math.rad(2), "un ou deux degrés, pas plus")
		end)
		local t = {}
		for nom, v in vus do
			t[nom] = v.haut - v.bas
		end
		return t
	end
	local sim = fete(2, { "Ana" })
	local t = bouger(sim, 6)
	for i = 1, 6 do
		assert(t["grain" .. i] > 0.7 and t["grain" .. i] < 1.2, "chaque grain saute, calmement")
	end
	assert(t.crepe == 0, "de l'autre côté de la fête, la crêpe est au repos")
	placer(sim, "Ana", 3, 0)
	sim.avancer(0.5)
	local sauts, haute = 0, false
	local galette = buvette(sim.clientDe.Ana, 3).Place1.Galette.Pivot
	local repos = buvette(sim.serveur, 3).Place1.Galette.Pivot.Position.Y
	sim.avancer(20, function()
		local vole = galette.Position.Y > repos + 1
		sauts += if vole and not haute then 1 else 0
		haute = vole
	end)
	assert(sauts == 4, "elle se retourne toutes les 5 secondes : " .. sauts)
	placer(sim, "Ana", 4, 0)
	sim.avancer(0.5)
	local vapeur = 0
	for _, o in sim.clientDe.Ana.jeu.Workspace:GetChildren() do
		vapeur += if o:IsA("Part") and o.Shape.Name == "Ball" and o.Transparency < 1 then 1 else 0
	end
	assert(vapeur == 6, "vapeur sur les deux gaufriers : " .. vapeur)
	sim = fete(2, { "Ana" }, { mouvementReduit = true })
	for nom, amplitude in bouger(sim, 3) do
		assert(amplitude == 0, nom .. " ne bouge pas en animations réduites")
	end
	return nil
end)

return essais
