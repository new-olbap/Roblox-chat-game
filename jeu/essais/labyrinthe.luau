-- Labyrinthe : une seule entrée, on y marche jusqu'à la cloche, chronomètre et record. Étang : les canards restent dans l'eau.
local rbx = require("@lune/roblox")
local O = require("./outils")
local plan = require("../carte/labyrinthe_plan")
local V = rbx.Vector3.new

local essais = {}
local function essai(nom: string, f: () -> string?)
	table.insert(essais, { nom, f })
end
local function point(p: { number }): any
	return V(plan.x + p[1], 3, plan.z + p[2])
end
-- Va de la promenade à la cloche, en suivant le plus court chemin, et sonne.
local function courir(sim: any, nom: string)
	local dehors = point({ plan.entree[1] - 8, plan.entree[2] })
	O.corps(sim.serveur, nom).Parent:PivotTo(rbx.CFrame.new(dehors))
	sim.avancer(0.5)
	for i, p in plan.chemin do
		assert(O.marcher(sim, nom, point(p)), `{nom} est bloqué à l'étape {i}`)
	end
	sim.appuyer(nom, O.carte(sim.serveur).Labyrinthe.Cloche.Pivot.Sonner)
	sim.avancer(0.3)
end

essai("haies : une seule entrée, et la cloche au bout", function()
	local carte, haies = O.carte(O.nouveau().serveur).Labyrinthe, {}
	for _, p in carte:GetChildren() do
		if p.Name == "Haie" then
			assert(p.CanCollide and p.Position.Y + p.Size.Y / 2 > 0.3 + 68 ^ 2 / (2 * 196.2), "on ne saute pas par-dessus")
			table.insert(haies, { p.Position.X - p.Size.X / 2 - 1.2, p.Position.X + p.Size.X / 2 + 1.2, p.Position.Z - p.Size.Z / 2 - 1.2, p.Position.Z + p.Size.Z / 2 + 1.2 })
		end
	end
	local toit, pivot = carte:FindFirstChild("Toit"), carte.Cloche.Pivot
	assert(toit and toit.CanCollide and toit.Position.Y + toit.Size.Y / 2 + 3 - pivot.Position.Y > pivot.Sonner.MaxActivationDistance, "en volant, on sonne par-dessus les haies")
	-- On remplit tout l'extérieur au pas d'un demi-stud, avec la largeur d'un corps : on doit entrer par l'arche, et par là seulement.
	local function remplir(bouche: boolean): boolean
		local vus, file, but = {}, { { 0, 0 } }, { math.round((plan.coeur[1] + 6) * 2), math.round((plan.coeur[2] + 6) * 2) }
		for _, c in file do
			for _, d in { { 1, 0 }, { -1, 0 }, { 0, 1 }, { 0, -1 } } do
				local i, j = c[1] + d[1], c[2] + d[2]
				local cle, x, z = i * 1000 + j, plan.x - 6 + i / 2, plan.z - 6 + j / 2
				if vus[cle] or i < 0 or j < 0 or i > 90 or j > 165 or (bouche and math.abs(x - plan.x) < 1 and math.abs(z - plan.z - plan.entree[2]) < 4) then
					continue
				end
				vus[cle] = true
				local libre = true
				for _, h in haies do
					if x > h[1] and x < h[2] and z > h[3] and z < h[4] then
						libre = false
						break
					end
				end
				if libre then
					if math.abs(i - but[1]) + math.abs(j - but[2]) < 3 then
						return true
					end
					table.insert(file, { i, j })
				end
			end
		end
		return false
	end
	assert(remplir(false), "on n'arrive pas à la cloche")
	assert(not remplir(true), "il y a une autre entrée que l'arche")
	return `{#haies} haies, {math.round(plan.trajet)} studs jusqu'à la cloche`
end)

essai("chronomètre : l'arche le lance, la cloche l'arrête, le record reste", function()
	local sim = O.nouveau()
	sim.arriver("Lea", { id = 11 })
	sim.arriver("Tom", { id = 12 })
	local panneau = O.carte(sim.clientDe.Tom).Labyrinthe.Ecran.Gui.Temps
	assert(panneau.Text:find("Trouve la cloche"))
	courir(sim, "Lea")
	local message = O.dernierMessage(sim, "Lea")
	assert(message:find("^Ding ! %d+,%d s%. Reviens battre ton record !$"), message)
	local record = panneau.Text
	assert(record:find("^Meilleur temps : Lea, %d+,%d s$"), record)
	-- Sans repasser par l'arche : la cloche sonne, sans nouveau temps.
	sim.avancer(3)
	sim.appuyer("Lea", O.carte(sim.serveur).Labyrinthe.Cloche.Pivot.Sonner)
	sim.avancer(0.3)
	assert(O.dernierMessage(sim, "Lea") == message, "pas de deuxième temps sans repasser l'arche")
	-- Plus lentement : le record ne change pas.
	local dehors = point({ plan.entree[1] - 8, plan.entree[2] })
	O.corps(sim.serveur, "Lea").Parent:PivotTo(rbx.CFrame.new(dehors))
	sim.avancer(0.5)
	assert(O.marcher(sim, "Lea", point(plan.chemin[1])))
	sim.avancer(40)
	sim.appuyer("Lea", O.carte(sim.serveur).Labyrinthe.Cloche.Pivot.Sonner)
	sim.avancer(0.3)
	assert(O.dernierMessage(sim, "Lea"):find("Ton record : %d+,%d s%.$"), O.dernierMessage(sim, "Lea"))
	assert(panneau.Text == record, "le meilleur temps reste")
	-- En volant par-dessus les haies.
	O.corps(sim.serveur, "Tom").Parent:PivotTo(rbx.CFrame.new(dehors))
	sim.avancer(0.5)
	assert(O.marcher(sim, "Tom", point(plan.chemin[1])))
	sim.appuyer("Tom", O.carte(sim.serveur).Labyrinthe.Cloche.Pivot.Sonner)
	sim.avancer(0.3)
	assert(O.dernierMessage(sim, "Tom"):find("ça ne compte pas"), O.dernierMessage(sim, "Tom"))
	-- Ramenée d'un coup de l'arche à la cloche, comme à la fin de l'essai du Fly, après un temps vraisemblable.
	O.corps(sim.serveur, "Lea").Parent:PivotTo(rbx.CFrame.new(point({ plan.entree[1] - 1.5, plan.entree[2] })))
	sim.avancer(0.5)
	O.corps(sim.serveur, "Lea").Parent:PivotTo(rbx.CFrame.new(point(plan.coeur)))
	sim.avancer(5)
	sim.appuyer("Lea", O.carte(sim.serveur).Labyrinthe.Cloche.Pivot.Sonner)
	sim.avancer(0.3)
	assert(O.dernierMessage(sim, "Lea"):find("ça ne compte pas"), "ramenée d'un coup : " .. O.dernierMessage(sim, "Lea"))
	return message
end)

essai("cloche : elle se balance, puis reprend exactement sa place", function()
	local sim = O.nouveau()
	sim.arriver("Lea", { id = 11 })
	local client = sim.clientDe.Lea
	local cloche = O.carte(client).Labyrinthe.Cloche
	client.camera.Focus = cloche.Pivot.CFrame
	local avant, bouge = {}, 0
	for _, p in cloche:GetDescendants() do
		if p:IsA("BasePart") then
			avant[p] = p.CFrame
		end
	end
	sim.appuyer("Lea", O.carte(sim.serveur).Labyrinthe.Cloche.Pivot.Sonner)
	for _ = 1, 60 do
		sim.avancer(0.1)
		bouge = math.max(bouge, math.deg(math.acos(math.clamp(cloche.Pivot.CFrame.UpVector.Y, -1, 1))))
	end
	assert(bouge > 10 and bouge < 29, "elle penche de " .. bouge)
	for p, cadre in avant do
		assert((p.Position - cadre.Position).Magnitude < 1e-3, p.Name .. " a bougé")
	end
	return ("%.0f°"):format(bouge)
end)

essai("étang : les canards nagent dans l'eau, loin du ponton, et s'arrêtent en réduit", function()
	local sim = O.nouveau()
	sim.arriver("Lea", { id = 11 })
	local client = sim.clientDe.Lea
	local etang = O.carte(client).Etang
	local milieu = V(157.5, 0.6, 6) -- celui de carte/Etang.luau : avec les modèles, la pièce « Eau » s'en va
	client.camera.Focus = rbx.CFrame.new(milieu)
	sim.avancer(0.5)
	local avant, total = {}, 0
	for _ = 1, 24 do
		for _, canard in etang.Canards:GetChildren() do
			local corps
			for _, p in canard:GetChildren() do
				if p:IsA("BasePart") and p.Transparency < 1 then
					corps = p
				end
			end
			local d = corps.Position - milieu
			assert(math.abs(d.X) < 14.5 and math.abs(d.Z) < 31.5 and math.abs(d.Z) > 11.5 and math.abs(d.X) + math.abs(d.Z) < 38, `{canard.Name} sort de l'eau en ({math.round(d.X)}, {math.round(d.Z)})`)
			if avant[canard] then
				total += (corps.Position - avant[canard]).Magnitude
			end
			avant[canard] = corps.Position
		end
		sim.avancer(1.5)
	end
	local vitesse = total / 4 / (23 * 1.5)
	assert(math.abs(vitesse - 1.2) < 0.1, "vitesse : " .. vitesse)
	sim.serveur.parCle["joueur:Lea"]:SetAttribute("AnimReduites", true)
	sim.avancer(0.5)
	local arret = etang.Canards.Canard1.Centre.Position
	sim.avancer(2)
	assert((etang.Canards.Canard1.Centre.Position - arret).Magnitude < 1e-3, "immobile en réduit")
	return ("%.2f studs par seconde"):format(vitesse)
end)

return essais
