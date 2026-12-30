-- Ce que montrent les lots : traînées de pas, auras, Fly et Éclipse.
local rbx = require("@lune/roblox")
local O = require("./outils")
local Config = require("../src/commun/Config") :: any
local Ambiance = require("../src/commun/Ambiance") :: any
local V, Enum = rbx.Vector3.new, rbx.Enum

local essais = {}
local function essai(nom: string, f: () -> string?)
	table.insert(essais, { nom, f })
end
local function joueur(sim: any, nom: string, id: number, lots: any, porte: any): any
	O.garde(sim, id, { lots = lots, porte = porte })
	return sim.arriver(nom, { id = id })
end
local function espace(client: any): any
	return client.jeu:GetService("Workspace")
end
local function dossier(client: any, nom: string): any
	return espace(client):FindFirstChild("Parures"):FindFirstChild(nom)
end
-- Les pièces dessinées pour ce joueur qui sont au-dessus du sol.
local function visibles(client: any, nom: string): { any }
	local t, d = {}, dossier(client, nom)
	for _, p in if d then d:GetDescendants() else {} do
		if p:IsA("BasePart") and p.Position.Y > -5 then
			table.insert(t, p)
		end
	end
	return t
end

essai("traînée : elle suit les pas, s'efface seule, et chaque appareil la dessine", function()
	local sim = O.nouveau()
	local ana = joueur(sim, "Ana", 1, { ["Trainee/Petales"] = "jeu" }, { Trainee = "Trainee/Petales" })
	local ben = sim.arriver("Ben")
	sim.avancer(1.2)
	assert(#visibles(ana, "Ana") == 0 and #visibles(ben, "Ana") == 0, "immobile : rien")
	local depart = O.corps(ana, "Ana").Position
	O.marcher(sim, "Ana", depart + V(12, 0, 0))
	for _, client in { ana, ben } do
		local traces = visibles(client, "Ana")
		assert(#traces >= 3 and #traces <= 8, "traces vues : " .. #traces)
		for _, p in traces do
			local d = p.Position - depart
			assert(d.X > -1 and d.X < 13 and math.abs(d.Z) < 1.5 and p.Position.Y < depart.Y, "sur le chemin, plus bas que la tête")
			assert(not p.CanCollide and p.Anchored)
		end
	end
	sim.avancer(2)
	assert(#visibles(ana, "Ana") == 0 and #visibles(ben, "Ana") == 0, "arrêtée depuis 2 secondes : tout est parti")
	local pieces = #dossier(ana, "Ana"):GetDescendants()
	O.marcher(sim, "Ana", depart)
	assert(#dossier(ana, "Ana"):GetDescendants() == pieces, "les mêmes pièces resservent toujours")
	assert(dossier(ben, "Ben") == nil, "Ben ne porte rien")
	return `{#visibles(ana, "Ana")} traces en marchant`
end)

essai("les 6 traînées et les 5 auras se dessinent, avec leurs couleurs", function()
	local sim = O.nouveau()
	local ana = joueur(sim, "Ana", 1, {}, {})
	sim.avancer(1)
	local depart, n = O.corps(ana, "Ana").Position, 0
	for sorte, modeles in { Trainee = Config.MODELES.Trainee, Aura = Config.MODELES.Aura } do
		for _, m in modeles do
			ana.joueur:SetAttribute("Essai_" .. sorte, `{sorte}/{m.cle}`)
			sim.avancer(0.7)
			O.marcher(sim, "Ana", depart + V(if n % 2 == 0 then 10 else 0, 0, 0))
			n += 1
			local vues = visibles(ana, "Ana")
			assert(#vues > 0, m.cle)
			local trouvees = {}
			for _, p in vues do
				trouvees[p.Color:ToHex():lower()] = true
			end
			if sorte == "Trainee" then
				for i = 1, math.min(#m.couleurs, 2) do
					assert(trouvees[m.couleurs[i]:lower()], `{m.cle} : la couleur {m.couleurs[i]} manque`)
				end
			end
			ana.joueur:SetAttribute("Essai_" .. sorte, nil)
		end
	end
	sim.avancer(0.7)
	assert(dossier(ana, "Ana") == nil, "l'essai fini, il ne reste rien")
	return `{n} modèles`
end)

essai("aura : autour des pieds, cachée assis ou en activité, rangée quand on veut", function()
	local sim = O.nouveau()
	local ana = joueur(sim, "Ana", 1, { ["Aura/Lune"] = "jeu" }, { Aura = "Aura/Lune" })
	sim.avancer(1)
	local corps = O.corps(ana, "Ana")
	local function hauteur(): number
		local vues = visibles(ana, "Ana")
		assert(#vues > 0)
		local bas = math.huge
		for _, p in vues do
			local d = (p.Position - corps.Position) * V(1, 0, 1)
			assert(d.Magnitude < 3, "autour du joueur")
			bas = math.min(bas, p.Position.Y)
		end
		return bas
	end
	assert(hauteur() < corps.Position.Y - 1.5, "aux pieds : le visage et le pseudo restent libres")
	O.marcher(sim, "Ana", corps.Position + V(15, 0, 0))
	hauteur()
	ana.joueur:SetAttribute("Activite", "Essai")
	sim.avancer(0.2)
	assert(#visibles(ana, "Ana") == 0, "cachée pendant une activité")
	ana.joueur:SetAttribute("Activite", nil)
	sim.avancer(0.2)
	hauteur()
	O.envoyer(sim, "Ana", "Porter", "Aura/Lune")
	sim.avancer(1)
	assert(dossier(ana, "Ana") == nil, "rangée")
end)

essai("40 joueurs : seulement les 12 plus proches sont dessinés, et ceux qui partent s'effacent", function()
	local sim = O.nouveau()
	sim.pas = 0.1
	local ana = sim.arriver("Ana")
	for i = 2, 40 do
		O.garde(sim, i, { lots = { ["Aura/Doree"] = "jeu", ["Trainee/Nuages"] = "jeu" }, porte = { Aura = "Aura/Doree", Trainee = "Trainee/Nuages" } })
		sim.arriver("J" .. i, { id = i, fantome = true })
	end
	sim.avancer(1.5)
	local n, pieces = #espace(ana).Parures:GetChildren(), 0
	for _, o in espace(ana).Parures:GetDescendants() do
		pieces += if o:IsA("BasePart") then 1 else 0
	end
	assert(n <= 12 and n >= 8, "joueurs dessinés : " .. n)
	local parti = espace(ana).Parures:GetChildren()[1].Name
	sim.partir(parti)
	sim.avancer(1)
	assert(dossier(ana, parti) == nil, parti .. " est parti")
	return `{n} joueurs dessinés, {pieces} pièces`
end)

-- Fly. Le simulateur n'a pas de pesanteur : on avance le corps d'après la force, comme le ferait Roblox.
local function force(client: any): any
	return O.corps(client, client.joueur.Name):FindFirstChildOfClass("LinearVelocity")
end
local function voler(sim: any, client: any, duree: number, saute: boolean?)
	sim.avancer(duree, function()
		local f, corps = force(client), O.corps(client, client.joueur.Name)
		if saute then
			client.tirer(client.jeu:GetService("UserInputService"), "JumpRequest") -- redit tant que la touche est tenue
		end
		if f and not corps.Anchored then
			corps.CFrame += f.VectorVelocity * sim.pas
		end
	end)
end

essai("Fly : la vitesse suit le manche, le saut fait monter, le regard ne compte que s'il plonge vraiment", function()
	local sim = O.nouveau()
	local ana = sim.arriver("Ana")
	sim.avancer(0.3)
	local Vol = ana.require(ana.jeu:GetService("StarterPlayer").StarterPlayerScripts.Client.Vol)
	local VOL = Config.VOL
	local devant, droite = V(0, 0, -1), V(1, 0, 0)
	local camera = V(0, -0.3, -0.95).Unit -- celle de Roblox au repos : elle regarde un peu vers le bas
	local bas, haut = V(0, -0.95, -0.3).Unit, V(0, 0.6, -0.8).Unit
	assert(Vol.vitesse(devant, camera, false, 10) == V(0, 0, -VOL.vitesse), "avancer : tout droit, à plat")
	assert(Vol.vitesse(V(0, 0, 0), camera, false, 10) == V(0, 0, 0), "sans rien toucher, il reste sur place")
	assert(Vol.vitesse(V(0, 0, 0), bas, false, 10) == V(0, 0, 0), "regarder en bas sans avancer ne fait pas descendre")
	assert(Vol.vitesse(V(0, 0, 0), camera, true, 10) == V(0, VOL.montee, 0))
	assert(Vol.vitesse(devant, bas, false, 10).Y < -VOL.montee * 0.9 and Vol.vitesse(devant, haut, false, 10).Y > VOL.montee * 0.9)
	assert(Vol.vitesse(droite, bas, false, 10).Y == 0, "de côté : à plat")
	assert(Vol.vitesse(devant, haut, true, 10).Y == VOL.montee, "jamais plus vite")
	assert(Vol.vitesse(V(0, 0, 0), camera, true, VOL.plafond).Y == 0 and Vol.vitesse(V(0, 0, 0), camera, true, VOL.plafond + 3).Y == -3, "le plafond")
end)

essai("Fly : décoller, monter, s'arrêter au plafond, se poser ; à la souris, au clavier, au doigt et à la manette", function()
	local sim = O.nouveau()
	local ana = joueur(sim, "Ana", 1, { Fly = "jeu" }, {})
	local ben = joueur(sim, "Ben", 2, { VIP = "robux" }, {})
	local clo = sim.arriver("Clo")
	sim.avancer(1)
	local ailes = ana.joueur.PlayerGui.Fete.Vol
	assert(O.visible(ailes) and O.visible(ben.joueur.PlayerGui.Fete.Vol) and not O.visible(clo.joueur.PlayerGui.Fete.Vol), "le Fly et le VIP volent, pas les autres")
	sim.entree("Clo", { KeyCode = Enum.KeyCode.V, UserInputType = Enum.UserInputType.Keyboard })
	sim.avancer(0.2)
	assert(force(clo) == nil)

	local corps, sol = O.corps(ana, "Ana"), O.corps(ana, "Ana").Position.Y
	local humanoid = ana.parCle["humanoid:Ana"]
	humanoid.FloorMaterial = Enum.Material.Air
	sim.toucher("Ana", ailes)
	voler(sim, ana, 2)
	assert(force(ana) and corps.Position.Y > sol + 3 and corps.Position.Y < sol + 9, "il décolle, puis reste sur place : " .. corps.Position.Y - sol)
	voler(sim, ana, 12, true)
	assert(math.abs(corps.Position.Y - Config.VOL.plafond) < 1, "le plafond : " .. corps.Position.Y)
	voler(sim, ana, 1)
	humanoid.FloorMaterial = Enum.Material.SmoothPlastic -- posé sur un toit
	voler(sim, ana, 0.2)
	assert(force(ana) == nil and corps:FindFirstChild("Vol") == nil, "les pieds posés, il marche à nouveau")
	humanoid.FloorMaterial = Enum.Material.Air

	-- Les trois façons d'appuyer
	sim.entree("Ana", { KeyCode = Enum.KeyCode.V, UserInputType = Enum.UserInputType.Keyboard })
	sim.avancer(0.2)
	assert(force(ana), "F")
	sim.entree("Ana", { KeyCode = Enum.KeyCode.V, UserInputType = Enum.UserInputType.Keyboard })
	sim.avancer(0.2)
	assert(not force(ana), "F encore : il redescend")
	sim.materiel("Ana", "Gamepad")
	sim.entree("Ana", { KeyCode = Enum.KeyCode.ButtonL2, UserInputType = Enum.UserInputType.Gamepad1 })
	sim.avancer(0.2)
	assert(force(ana), "L2")
	sim.materiel("Ana", "Touch")
	sim.toucher("Ana", ailes)
	sim.avancer(0.2)
	assert(not force(ana), "au doigt")
end)

essai("Fly : coupé par une activité, un siège ou la mort, et refusé dans un manège", function()
	local sim = O.nouveau()
	local ana = joueur(sim, "Ana", 1, { Fly = "jeu" }, {})
	sim.avancer(1)
	local function humanoid(): any
		local h = ana.parCle["humanoid:Ana"]
		h.FloorMaterial = Enum.Material.Air
		return h
	end
	local function decoller()
		humanoid()
		sim.toucher("Ana", ana.joueur.PlayerGui.Fete.Vol)
		sim.avancer(1)
		assert(force(ana), "il vole")
	end
	decoller()
	sim.serveur.parCle["joueur:Ana"]:SetAttribute("Activite", "Essai")
	sim.avancer(0.3)
	assert(not force(ana) and not O.visible(ana.joueur.PlayerGui.Fete.Vol), "une activité : au sol, et plus de bouton")
	sim.serveur.parCle["joueur:Ana"]:SetAttribute("Activite", nil)
	sim.avancer(0.3)

	decoller()
	local banc = sim.serveur.jeu:GetService("Workspace").Carte.Coins:FindFirstChildWhichIsA("Seat", true)
	banc:Sit(sim.serveur.parCle["humanoid:Ana"])
	sim.avancer(0.5)
	assert(not force(ana) and O.siegeDe(ana, "Ana"), "assis")
	humanoid()
	local sauter = sim.sauter
	function sim.sauter(nom: string)
		sauter(nom, nil, 0.05) -- le corps peut rester soudé au coussin quelques images
	end
	sim.toucher("Ana", ana.joueur.PlayerGui.Fete.Vol)
	sim.avancer(1)
	sim.sauter = sauter
	assert(force(ana) and not O.siegeDe(ana, "Ana"), "les ailes font aussi se lever d'un coussin")
	assert(force(ana).MaxForce > 0 and force(ana).MaxForce < 1e6, "le coussin est fixé au sol : sa masse, infinie, ne compte pas dans la force du vol")
	sim.toucher("Ana", ana.joueur.PlayerGui.Fete.Vol)
	sim.avancer(0.5)

	decoller()
	sim.serveur.parCle["humanoid:Ana"].Health = 0
	sim.avancer(0.3)
	assert(not force(ana), "mort")
	sim.avancer(8)
	decoller()
	sim.toucher("Ana", ana.joueur.PlayerGui.Fete.Vol)
	sim.avancer(0.3)

	O.monterRoue(sim, "Ana")
	sim.avancer(1)
	humanoid()
	if O.visible(ana.joueur.PlayerGui.Fete.Vol) then
		sim.toucher("Ana", ana.joueur.PlayerGui.Fete.Vol)
		sim.avancer(0.3)
	end
	assert(not force(ana) and O.siegeDe(ana, "Ana"), "dans la roue, il reste assis")
end)

essai("Fly : l'essai de la boutique décolle seul, dure 10 secondes et ramène au départ", function()
	local sim = O.nouveau()
	local ana = sim.arriver("Ana")
	sim.avancer(1)
	ana.parCle["humanoid:Ana"].FloorMaterial = Enum.Material.Air
	local depart = O.corps(ana, "Ana").Position
	sim.toucher("Ana", ana.joueur.PlayerGui.Fete.Menu:FindFirstChild("Boutique", true))
	sim.avancer(0.3)
	sim.toucher("Ana", O.bouton(ana, "Fly : Bientôt"))
	sim.avancer(0.3)
	sim.toucher("Ana", O.bouton(ana, "Essayer 10 s"))
	voler(sim, ana, 5)
	assert(force(ana) and O.corps(ana, "Ana").Position.Y > depart.Y + 3 and O.fenetre(ana) == nil, "il vole, la boutique est fermée")
	voler(sim, ana, 6, true)
	assert(not force(ana), "10 secondes")
	assert((O.corps(ana, "Ana").Position - depart).Magnitude < 1, "revenu au départ")
	assert(not O.visible(ana.joueur.PlayerGui.Fete.Vol))
end)

-- Éclipse
local function attendreCalme(sim: any) -- loin du spectacle de lumières
	while Ambiance.moment(sim.heure) > -200 do
		sim.heure += 60
	end
end
local function lancer(sim: any, nom: string)
	O.envoyer(sim, nom, "Eclipse")
	sim.avancer(0.3)
end
local AIR = { "Ambient", "OutdoorAmbient" }

essai("Éclipse : 30 secondes de ciel pour tous, sans clignoter, puis tout redevient exactement comme avant", function()
	local sim = O.nouveau()
	attendreCalme(sim)
	local ana = joueur(sim, "Ana", 1, { Secret = "jeu" }, {})
	local ben, dan = sim.arriver("Ben"), sim.arriver("Dan", { mouvementReduit = true })
	sim.avancer(1)
	local lumiere = ben.jeu:GetService("Lighting")
	local avant, nombre = {}, #espace(ben):GetDescendants()
	for _, cle in AIR do
		avant[cle] = lumiere[cle]
	end
	lancer(sim, "Ana")
	assert(O.fenetre(ben) == nil)
	local clo = nil
	local change, brusque, filantes, reduites = false, 0, 0, 0
	local dernier = lumiere.OutdoorAmbient
	sim.avancer(29, function()
		local c = lumiere.OutdoorAmbient
		brusque = math.max(brusque, math.abs(c.R - dernier.R), math.abs(c.G - dernier.G), math.abs(c.B - dernier.B))
		dernier = c
		change = change or c ~= avant.OutdoorAmbient
		for k, client in { ben, dan } do
			local vues = 0
			for _, o in espace(client).Eclipse:GetChildren() do
				if o.Name == "EclipseEtoile" then
					for _, p in o:GetChildren() do
						vues += if p.Position.Y > 0 then 1 else 0
					end
				end
			end
			if k == 1 then
				filantes = math.max(filantes, vues)
			else
				reduites = math.max(reduites, vues)
			end
		end
	end)
	assert(change and brusque < 0.03, "le ciel change en douceur : " .. brusque)
	assert(filantes >= 1 and filantes <= 2, "une ou deux étoiles filantes à la fois : " .. filantes)
	assert(reduites == 0, "animations réduites : pas d'étoile filante")
	clo = sim.arriver("Clo") -- arrivée tout à la fin
	sim.avancer(3)
	for _, client in { ana, ben, clo } do
		local l = client.jeu:GetService("Lighting")
		for _, cle in AIR do
			assert(l[cle] == avant[cle], cle .. " revient")
		end
		assert(espace(client):FindFirstChild("Eclipse") == nil, "plus rien dans le ciel")
	end
	return `plus grand pas de lumière : {string.format("%.4f", brusque)}`
end)

essai("Éclipse : le lot seulement, jamais deux ensemble, 15 minutes d'attente, même après une déconnexion", function()
	local sim = O.nouveau()
	sim.pas = 0.1
	attendreCalme(sim)
	joueur(sim, "Ana", 1, { Secret = "jeu" }, {})
	joueur(sim, "Ben", 2, { Secret = "jeu" }, {})
	joueur(sim, "Clo", 3, { VIP = "jeu" }, {})
	sim.avancer(1)
	local ciel = sim.serveur.jeu:GetService("Workspace")
	lancer(sim, "Clo")
	assert(ciel:GetAttribute("Eclipse") == nil, "le VIP ne l'a pas")
	lancer(sim, "Ana")
	local debut = ciel:GetAttribute("Eclipse")
	assert(debut)
	lancer(sim, "Ben")
	assert(ciel:GetAttribute("Eclipse") == debut and O.dernierMessage(sim, "Ben"):find("déjà là"), O.dernierMessage(sim, "Ben"))
	sim.avancer(31)
	lancer(sim, "Ana")
	assert(ciel:GetAttribute("Eclipse") == debut and O.dernierMessage(sim, "Ana") == "Ton Éclipse revient dans 15 minutes.", O.dernierMessage(sim, "Ana"))
	sim.partir("Ana")
	sim.avancer(2)
	sim.arriver("Ana", { id = 1 })
	sim.avancer(2)
	lancer(sim, "Ana")
	assert(ciel:GetAttribute("Eclipse") == debut, "se reconnecter ne raccourcit pas l'attente")
	lancer(sim, "Ben")
	assert(ciel:GetAttribute("Eclipse") > debut, "Ben, lui, peut")
end)

essai("Éclipse : jamais avec le spectacle de lumières ; « Lancer » dans « Mes récompenses »", function()
	local sim = O.nouveau()
	sim.pas = 0.1
	attendreCalme(sim)
	sim.heure += -20 - Ambiance.moment(sim.heure)
	local ana = joueur(sim, "Ana", 1, { Secret = "jeu" }, {})
	sim.avancer(1)
	local ciel = sim.serveur.jeu:GetService("Workspace")
	lancer(sim, "Ana")
	assert(ciel:GetAttribute("Eclipse") == nil and O.dernierMessage(sim, "Ana"):find("spectacle"), O.dernierMessage(sim, "Ana"))
	sim.avancer(55)
	sim.toucher("Ana", O.bouton(ana, "Mes récompenses"))
	sim.avancer(0.5)
	local cadre = O.fenetre(ana)
	local case = cadre:FindFirstChild("Secret", true)
	assert(case, "la case du lot secret")
	sim.toucher("Ana", case)
	sim.avancer(0.5)
	assert(ciel:GetAttribute("Eclipse") and O.fenetre(ana) == nil, "le ciel change, et la fenêtre se ferme pour le voir")
end)

return essais
