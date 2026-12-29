-- Fait jouer les vrais scripts dans le simulateur et vérifie les règles du jeu, avec les formes simples puis les modèles Blender.
-- Usage : lune run tester_jeu.luau [simples|modeles]   (après construire.luau, ../blender/modeles.py et tester_installateur.luau)
local fs, process, rbx = require("@lune/fs"), require("@lune/process"), require("@lune/roblox")
local creerSim = require("./simulateur")
local CFrame, V, TOUR = rbx.CFrame, rbx.Vector3.new, 2 * math.pi

local fichier: string
local function nouveau(): any
	local sim = creerSim(fichier)
	sim.demarrer()
	return sim
end
local function carte(monde: any): any
	return monde.jeu.Workspace.Carte
end
local function invite(sim: any, manege: string): any
	return carte(sim.serveur).Attractions[manege].Quai:FindFirstChildOfClass("ProximityPrompt")
end
local function corps(monde: any, nom: string): any
	return monde.parCle["perso:" .. nom].HumanoidRootPart
end
local function siegeDe(monde: any, nom: string): any
	return monde.assisSur[monde.parCle["humanoid:" .. nom]]
end
local function donner(sim: any, nom: string, attribut: string): any
	return sim.serveur.parCle["joueur:" .. nom]:GetAttribute(attribut)
end
local function menu(client: any): { [string]: any }
	local t = {}
	for _, objet in client.joueur.PlayerGui.Fete:GetDescendants() do
		if objet:IsA("TextButton") or objet:IsA("TextLabel") then
			t[objet.Text] = objet
		end
	end
	return t
end
local function emissions(sim: any, client: any): { any }
	local t = {}
	for _, e in sim.emissions do
		if e.monde == client then
			table.insert(t, e)
		end
	end
	return t
end
local function luminance(c: any): number
	return 0.2126 * c.R + 0.7152 * c.G + 0.0722 * c.B
end

local essais: { { any } } = {}
local function essai(nom: string, f: () -> string?)
	table.insert(essais, { nom, f })
end

essai("un tour complet : cabines droites, sièges stables, vague douce, feu d'artifice à deux", function()
	local sim = nouveau()
	local ana, ben, clo = sim.arriver("Ana"), sim.arriver("Ben"), sim.arriver("Clo")
	local dan, eli = sim.arriver("Dan", { mouvementReduit = true }), sim.arriver("Eli")
	eli.camera.Focus = CFrame.new(0, 5, 128) -- à l'autre bout de la carte
	sim.appuyer("Ana", invite(sim, "GrandeRoue"))
	sim.appuyer("Ben", invite(sim, "GrandeRoue"))
	local cabine = siegeDe(sim.serveur, "Ana").Parent
	assert(cabine == siegeDe(sim.serveur, "Ben").Parent, "on est placé avec quelqu'un")
	for _, client in sim.clients do
		assert(sim.serveur.double(cabine, client):GetAttribute("Passagers") == 2, "chacun sait qu'ils sont deux")
	end

	local roueServeur = carte(sim.serveur).Attractions.GrandeRoue
	local centre = roueServeur.Centre.CFrame
	local ampoules = {}
	for _, objet in carte(clo).Attractions.GrandeRoue.Tourne:GetDescendants() do
		if objet.Name:match("^Ampoule") then
			table.insert(ampoules, { part = objet, cretes = 0, avant = luminance(objet.Color), monte = false })
		end
	end
	assert(#ampoules >= 24, "ampoules trouvées : " .. #ampoules)

	-- La caméra de Roblox passe à la priorité 200 : elle doit déjà voir la cabine à sa place de cette image.
	local vuParCamera
	ana.jeu:GetService("RunService"):BindToRenderStep("Camera", 200, function()
		vuParCamera = corps(ana, "Ana").Position
	end)

	local pireVitesse, pirePenche, pireSiege, pireEcart, pireLoin, vague = 0, 0, 0, 0, 0, math.huge
	local avant, image = {}, 0
	sim.avancer(0.1)
	local fin = sim.heure + 70
	local function verifier()
		image += 1
		assert((vuParCamera - corps(ana, "Ana").Position).Magnitude < 1e-4, "la caméra ne court pas après la cabine")
		local tour = centre * CFrame.Angles(0, 0, sim.heure % 70 / 70 * TOUR) * centre:Inverse()
		-- Le siège et son passager, vus par le passager et par un voisin
		for _, client in { ana, clo } do
			local p = corps(client, "Ana").Position
			pireVitesse = math.max(pireVitesse, avant[client] and (p - avant[client]).Magnitude / sim.pas or 0)
			avant[client] = p
			local siege = siegeDe(client, "Ana")
			pireSiege = math.max(pireSiege, (siege.CFrame:ToObjectSpace(corps(client, "Ana").CFrame).Position - V(0, 2, 0)).Magnitude)
		end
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
			local l = luminance(a.part.Color)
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
		local vues = emissions(sim, client)
		assert(#vues == 5, "un seul feu d'artifice par tour : " .. #vues)
		local cotes = {}
		for i, vue in vues do
			assert(i == 1 or vue.heure - vues[i - 1].heure > 0.5, "gerbes espacées")
			cotes[vue.gerbe.Parent.Position.Z > 0] = true
		end
		assert(cotes[true] and cotes[false], "des gerbes des deux côtés : les passagers regardent où ils veulent")
		local angle = (centre:Inverse() * roueServeur.Cabines[cabine.Name].Pivot.Position)
		local alors = math.atan2(angle.Y, angle.X) + vues[1].heure % 70 / 70 * TOUR
		assert(math.abs(math.cos(alors)) < 0.02 and math.sin(alors) > 0, "au moment où la cabine est en haut")
	end
	assert(#emissions(sim, dan) == 0 and #emissions(sim, eli) == 0, "rien en réduit ni de loin")

	-- Ben descend : seule, Ana n'a pas de feu d'artifice.
	sim.sauter("Ben")
	sim.avancer(70)
	assert(cabine:GetAttribute("Passagers") == 1 and #emissions(sim, clo) == 5, "pas de feu d'artifice tout seul")
	return `balancement {string.format("%.1f", math.deg(pirePenche))}°, {#ampoules} ampoules`
end)

essai("descente : posé sur le quai, siège remis à sa place, on peut remonter", function()
	for _, cas in {
		{ nom = "normale" },
		{ nom = "soudure lente", soudure = 0.3 },
		{ nom = "appareil muet", options = { sansAnimations = true } },
		{ nom = "SeatPart bloqué", bloque = true },
	} do
		for _, manege in { "GrandeRoue", "Carrousel" } do
			local sim = nouveau()
			sim.pas = 1 / 20
			sim.seatPartBloque = cas.bloque == true
			local ana, ben = sim.arriver("Ana", cas.options), sim.arriver("Ben")
			local quai = carte(sim.serveur).Attractions[manege].Quai
			sim.appuyer("Ana", invite(sim, manege))
			sim.avancer(12) -- en l'air
			local siege = siegeDe(sim.serveur, "Ana")
			local place = siege.CFrame
			sim.sauter("Ana", 0.1, cas.soudure)
			sim.avancer(0.2)
			siege.CFrame = siege.CFrame + V(0, -30, 0) -- bug connu de Roblox : le joueur entraîne son siège en partant
			sim.avancer(1.3)
			for _, monde in { sim.serveur, ana, ben } do
				local loin = (corps(monde, "Ana").Position - quai.Position).Magnitude
				-- Le quai du carrousel est à côté : sans script, on descend juste là où on était assis.
				assert(loin < (if manege == "Carrousel" and cas.options then 50 else 9), `{cas.nom}, {manege} : à {loin} du quai`)
				assert(not siegeDe(monde, "Ana"), "le siège est libre")
			end
			assert((siege.CFrame.Position - place.Position).Magnitude < 1e-3, `{cas.nom} : siège à sa place`)
			sim.appuyer("Ana", invite(sim, manege))
			assert(siegeDe(sim.serveur, "Ana"), `{cas.nom} : on peut remonter`)
			sim.avancer(1)
			assert(siegeDe(ana, "Ana"), `{cas.nom} : on reste assis`)
		end
	end
	return nil
end)

essai("mort, départ et arrivée tardive : les places restent justes", function()
	local sim = nouveau()
	sim.arriver("Ana")
	sim.arriver("Ben")
	sim.appuyer("Ana", invite(sim, "GrandeRoue"))
	sim.appuyer("Ben", invite(sim, "GrandeRoue"))
	sim.avancer(1)
	local cabine = siegeDe(sim.serveur, "Ana").Parent
	local clo = sim.arriver("Clo")
	assert(sim.serveur.double(cabine, clo):GetAttribute("Passagers") == 2, "Clo arrive après et le sait")
	sim.reapparaitre("Ana")
	sim.avancer(1)
	assert(cabine:GetAttribute("Passagers") == 1, "Ana a réapparu")
	assert((corps(sim.serveur, "Ana").Position - V(0, 3, 36)).Magnitude < 1, "Ana est à l'arrivée, pas au quai")
	sim.partir("Ben")
	sim.avancer(1)
	assert(cabine:GetAttribute("Passagers") == 0, "Ben est parti")
	sim.appuyer("Clo", invite(sim, "GrandeRoue"))
	sim.avancer(1)
	assert(siegeDe(clo, "Clo").Parent.Name == cabine.Name, "la cabine ressert")

	-- Dan arrive pile quand un siège a été entraîné par son joueur : il doit le voir dans sa cabine, comme Clo.
	local siege = cabine:FindFirstChildOfClass("Seat")
	siege.CFrame = siege.CFrame + V(0, -40, 0)
	local dan = sim.arriver("Dan")
	sim.avancer(0.1)
	local ecart = (sim.serveur.double(siege, dan).CFrame.Position - sim.serveur.double(siege, clo).CFrame.Position).Magnitude
	assert(ecart < 1e-3, "siège bien placé pour celui qui arrive : " .. ecart)
	return nil
end)

essai("40 joueurs : tout le monde trouve une place, puis la roue est complète", function()
	local sim = nouveau()
	local clo = sim.arriver("Clo")
	for i = 1, 48 do
		sim.arriver("J" .. i, { fantome = true })
		sim.appuyer("J" .. i, invite(sim, "GrandeRoue"))
		assert(siegeDe(sim.serveur, "J" .. i), "place pour J" .. i)
	end
	for _, k in carte(clo).Attractions.GrandeRoue.Cabines:GetChildren() do
		assert(k:GetAttribute("Passagers") == 4, "quatre par cabine")
	end
	sim.appuyer("Clo", invite(sim, "GrandeRoue"))
	assert(sim.messages[#sim.messages].texte:match("complet"), "message quand c'est plein")
	-- Toutes les cabines pleines : c'est le pire cas pour les éclats de lumière.
	sim.avancer(24)
	local vues = emissions(sim, clo)
	assert(#vues >= 9, "feux d'artifice : " .. #vues)
	for i = 2, #vues do
		assert(vues[i].heure - vues[i - 1].heure >= 0.36, "jamais plus de 3 éclats par seconde")
	end

	-- La seule place libre est celle que J5 vient de quitter : au pire, Roblox la lui refuse pendant 3 s.
	sim.sauter("J5")
	for _, essai in { { 0.5, "Réessaie dans un instant." }, { 3, "Saute pour descendre." } } do
		sim.avancer(essai[1])
		sim.appuyer("J5", invite(sim, "GrandeRoue"))
		sim.avancer(0.5)
		assert(sim.messages[#sim.messages].texte == essai[2], sim.messages[#sim.messages].texte)
	end
	return `{#vues} gerbes en 24 s`
end)

essai("carrousel : exactement le même mouvement qu'avant", function()
	local sim = nouveau()
	local ana = sim.arriver("Ana")
	sim.appuyer("Ana", invite(sim, "Carrousel"))
	sim.avancer(7.3)
	local c = carte(sim.serveur).Attractions.Carrousel
	local centre = c.Centre.CFrame
	local tour = centre * CFrame.Angles(0, sim.heure % 24 / 24 * TOUR, 0) * centre:Inverse()
	for _, dossier in { c.Tourne, c.Cabines } do
		for _, objet in dossier:GetDescendants() do
			if objet:IsA("BasePart") then
				local vu, prevu = sim.serveur.double(objet, ana).CFrame, tour * objet.CFrame
				assert((vu.Position - prevu.Position).Magnitude < 1e-3 and vu.LookVector:Dot(prevu.LookVector) > 0.999, objet.Name)
			end
		end
	end
	return nil
end)

essai("réglage « animations réduites » : suit Roblox, puis le choix du joueur, et reste enregistré", function()
	local sim = nouveau()
	local dan = sim.arriver("Dan", { id = 7, mouvementReduit = true })
	local bouton = menu(dan)["Animations : réduites"]
	assert(bouton and bouton.Visible, "suit le réglage de Roblox")
	dan.tirer(bouton, "Activated")
	assert(bouton.Text == "Animations : toutes" and donner(sim, "Dan", "AnimReduites") == false, "le bouton change le réglage")
	sim.partir("Dan")
	dan = sim.arriver("Dan", { id = 7, mouvementReduit = true })
	assert(menu(dan)["Animations : toutes"], "le choix du joueur est gardé")
	dan.jeu:GetService("GuiService").ReducedMotionEnabled = false
	dan.jeu:GetService("GuiService").ReducedMotionEnabled = true
	assert(menu(dan)["Animations : réduites"], "changer le réglage de Roblox en jeu marche aussi")
	local reseau = dan.jeu:GetService("ReplicatedStorage").Reseau
	for _, faux in { "oui", 1, {} } do
		reseau.Reglage:FireServer(faux)
		assert(donner(sim, "Dan", "AnimReduites") == true, "le serveur refuse autre chose que vrai ou faux")
	end
	return nil
end)

essai("menu : la boutique ne s'ouvre jamais toute seule", function()
	local sim = nouveau()
	local ana = sim.arriver("Ana")
	local textes = menu(ana)
	local panneau = textes["Fermer"].Parent
	sim.avancer(1, function()
		assert(not panneau.Visible)
	end)
	ana.tirer(textes["Lots et boutique"], "Activated")
	assert(panneau.Visible)
	ana.tirer(textes["Fermer"], "Activated")
	assert(not panneau.Visible)
	return nil
end)

essai("pièces, stand de tir, tickets, lots et sauvegarde", function()
	local sim = nouveau()
	sim.pas = 1 / 20
	local ana, ben = sim.arriver("Ana", { id = 11 }), sim.arriver("Ben")
	sim.arriver("Clo")
	corps(ana, "Ana").CFrame, corps(ben, "Ben").CFrame = CFrame.new(-10, 3, 0), CFrame.new(-10, 3, 8)
	corps(sim.clientDe.Clo, "Clo").CFrame = CFrame.new(90, 3, 90)
	sim.avancer(61)
	assert(donner(sim, "Ana", "Pieces") == 55 and donner(sim, "Clo", "Pieces") == 50, "15 pièces à deux, 10 tout seul")

	local ligne = carte(sim.serveur).StandTir.Lignes.Ligne2
	corps(ana, "Ana").CFrame = ligne.Sol.CFrame + V(0, 3, 0)
	sim.avancer(0.1)
	sim.appuyer("Ana", ligne.Sol:FindFirstChildOfClass("ProximityPrompt"))
	assert(donner(sim, "Ana", "Pieces") == 35, "20 pièces la partie")
	assert(ana.camera.CameraType == rbx.Enum.CameraType.Scriptable, "caméra du stand")
	local joueurAna, joueurBen = sim.serveur.parCle["joueur:Ana"], sim.serveur.parCle["joueur:Ben"]
	local touches = 0
	sim.avancer(27, function()
		for _, cible in ligne.Cibles:GetChildren() do
			local neon = cible.Disque.Material == rbx.Enum.Material.Neon
			sim.serveur.tirer(cible:FindFirstChildOfClass("ClickDetector"), "MouseClick", if neon and touches < 12 then joueurAna else joueurBen)
			touches += if neon and touches < 12 then 1 else 0
		end
	end)
	local tickets = donner(sim, "Ana", "Tickets")
	assert(tickets >= 12 and tickets <= 25 and donner(sim, "Ben", "Tickets") == 0, "tickets selon l'adresse : " .. tickets)
	assert(ana.camera.CameraType == rbx.Enum.CameraType.Custom, "caméra rendue")

	local echange = ana.jeu:GetService("ReplicatedStorage").Reseau.Echange
	assert(echange:InvokeServer("Couronne"):match("Il te manque"), "pas de lot sans tickets")
	sim.partir("Ana")
	local garde = sim.magasin.Joueurs_v1["j_11"]
	assert(garde.tickets == tickets, "tickets enregistrés")
	garde.tickets = 65
	ana = sim.arriver("Ana", { id = 11 })
	echange = ana.jeu:GetService("ReplicatedStorage").Reseau.Echange
	assert(echange:InvokeServer("Couronne"):match("Gagné") and donner(sim, "Ana", "Tickets") == 5, "lot échangé")
	assert(sim.serveur.parCle["perso:Ana"]:FindFirstChild("Couronne"), "lot porté")

	-- Panne de lecture : la vraie sauvegarde n'est jamais écrasée.
	sim.partir("Ana")
	sim.magasinEnPanne = true
	sim.arriver("Ana", { id = 11 })
	sim.avancer(4)
	sim.magasinEnPanne = false
	sim.partir("Ana")
	assert(sim.magasin.Joueurs_v1["j_11"].lots.Couronne == true, "sauvegarde intacte")
	sim.fermer()
	assert(sim.magasin.Joueurs_v1["j_2"].pieces == donner(sim, "Ben", "Pieces"), "tout est gardé quand le serveur s'arrête")
	return nil
end)

assert(not process.args[1] or process.args[1] == "simples" or process.args[1] == "modeles", "écris « simples » ou « modeles »")
local rates = 0
for _, version in { { "simples", "FeteForaine.rbxl" }, { "modeles", "/tmp/FeteForaine_modeles.rbxl" } } do
	if process.args[1] and process.args[1] ~= version[1] then
		continue
	end
	assert(fs.isFile(version[2]), version[2] .. " manque : lance d'abord tester_installateur.luau")
	fichier = version[2]
	print(version[1])
	for _, e in essais do
		math.randomseed(1)
		local debut = os.clock()
		local ok, detail = pcall(e[2])
		rates += if ok then 0 else 1
		print(`  {if ok then "ok  " else "RATÉ"} {e[1]}{if detail then " : " .. tostring(detail) else ""} ({math.round(os.clock() - debut)} s)`)
	end
end
process.exit(if rates > 0 then 1 else 0)
