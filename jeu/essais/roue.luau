local rbx = require("@lune/roblox")
local O = require("./outils")
local CFrame, V, TOUR = rbx.CFrame, rbx.Vector3.new, 2 * math.pi

local essais = {}
local function essai(nom: string, f: () -> string?)
	table.insert(essais, { nom, f })
end

essai("un tour complet : cabines droites, sièges stables, vague douce, feu d'artifice à deux", function()
	local sim = O.nouveau()
	local ana, ben, clo = sim.arriver("Ana"), sim.arriver("Ben"), sim.arriver("Clo")
	local dan, eli = sim.arriver("Dan", { mouvementReduit = true }), sim.arriver("Eli")
	eli.camera.Focus = CFrame.new(0, 5, 128) -- à l'autre bout de la carte
	sim.appuyer("Ana", O.invite(sim, "GrandeRoue"))
	sim.appuyer("Ben", O.invite(sim, "GrandeRoue"))
	local cabine = O.siegeDe(sim.serveur, "Ana").Parent
	assert(cabine == O.siegeDe(sim.serveur, "Ben").Parent, "on est placé avec quelqu'un")
	for _, client in sim.clients do
		assert(sim.serveur.double(cabine, client):GetAttribute("Passagers") == 2, "chacun sait qu'ils sont deux")
	end

	local roueServeur = O.carte(sim.serveur).Attractions.GrandeRoue
	local centre = roueServeur.Centre.CFrame
	local ampoules = {}
	for _, objet in O.carte(clo).Attractions.GrandeRoue.Tourne:GetDescendants() do
		if objet.Name:match("^Ampoule") then
			table.insert(ampoules, { part = objet, cretes = 0, avant = O.luminance(objet.Color), monte = false })
		end
	end
	assert(#ampoules >= 24, "ampoules trouvées : " .. #ampoules)

	-- La caméra de Roblox passe à la priorité 200 : elle doit déjà voir la cabine à sa place de cette image.
	local vuParCamera
	ana.jeu:GetService("RunService"):BindToRenderStep("Camera", 200, function()
		vuParCamera = O.corps(ana, "Ana").Position
	end)

	local pireVitesse, pirePenche, pireSiege, pireEcart, pireLoin, vague = 0, 0, 0, 0, 0, math.huge
	local avant, image = {}, 0
	sim.avancer(0.1)
	local fin = sim.heure + 70
	local function verifier()
		image += 1
		assert((vuParCamera - O.corps(ana, "Ana").Position).Magnitude < 1e-4, "la caméra ne court pas après la cabine")
		local tour = centre * CFrame.Angles(0, 0, sim.heure % 70 / 70 * TOUR) * centre:Inverse()
		-- Le siège et son passager, vus par le passager et par un voisin
		for _, client in { ana, clo } do
			local p = O.corps(client, "Ana").Position
			pireVitesse = math.max(pireVitesse, avant[client] and (p - avant[client]).Magnitude / sim.pas or 0)
			avant[client] = p
			local siege = O.siegeDe(client, "Ana")
			pireSiege = math.max(pireSiege, (siege.CFrame:ToObjectSpace(O.corps(client, "Ana").CFrame).Position - V(0, 2, 0)).Magnitude)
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
			local l = O.luminance(a.part.Color)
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
		local vues = O.emissions(sim, client)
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
	assert(#O.emissions(sim, dan) == 0 and #O.emissions(sim, eli) == 0, "rien en réduit ni de loin")

	-- Ben descend : seule, Ana n'a pas de feu d'artifice.
	sim.sauter("Ben")
	sim.avancer(70)
	assert(cabine:GetAttribute("Passagers") == 1 and #O.emissions(sim, clo) == 5, "pas de feu d'artifice tout seul")
	return `balancement {string.format("%.1f", math.deg(pirePenche))}°, {#ampoules} ampoules`
end)

essai("40 joueurs : tout le monde trouve une place, puis la roue est complète", function()
	local sim = O.nouveau()
	local clo = sim.arriver("Clo")
	for i = 1, 48 do
		sim.arriver("J" .. i, { fantome = true })
		sim.appuyer("J" .. i, O.invite(sim, "GrandeRoue"))
		assert(O.siegeDe(sim.serveur, "J" .. i), "place pour J" .. i)
	end
	for _, k in O.carte(clo).Attractions.GrandeRoue.Cabines:GetChildren() do
		assert(k:GetAttribute("Passagers") == 4, "quatre par cabine")
	end
	sim.appuyer("Clo", O.invite(sim, "GrandeRoue"))
	assert(sim.messages[#sim.messages].texte:match("complet"), "message quand c'est plein")
	-- Toutes les cabines pleines : c'est le pire cas pour les éclats de lumière.
	sim.avancer(24)
	local vues = O.emissions(sim, clo)
	assert(#vues >= 9, "feux d'artifice : " .. #vues)
	for i = 2, #vues do
		assert(vues[i].heure - vues[i - 1].heure >= 0.36, "jamais plus de 3 éclats par seconde")
	end

	-- La seule place libre est celle que J5 vient de quitter : au pire, Roblox la lui refuse pendant 3 s.
	sim.sauter("J5")
	for _, essai in { { 0.5, "Réessaie dans un instant." }, { 3, "Saute pour descendre." } } do
		sim.avancer(essai[1])
		sim.appuyer("J5", O.invite(sim, "GrandeRoue"))
		sim.avancer(0.5)
		assert(sim.messages[#sim.messages].texte == essai[2], sim.messages[#sim.messages].texte)
	end
	return `{#vues} gerbes en 24 s`
end)

return essais
