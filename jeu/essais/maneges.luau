local rbx = require("@lune/roblox")
local O = require("./outils")
local CFrame, V, TOUR = rbx.CFrame, rbx.Vector3.new, 2 * math.pi

local essais = {}
local function essai(nom: string, f: () -> string?)
	table.insert(essais, { nom, f })
end

essai("descente : posé sur le quai, siège remis à sa place, on peut remonter", function()
	for _, cas in {
		{ nom = "normale" },
		{ nom = "soudure lente", soudure = 0.3 },
		{ nom = "appareil muet", options = { sansAnimations = true } },
		{ nom = "SeatPart bloqué", bloque = true },
		{ nom = "siège connu trop tard", tard = true },
	} do
		for _, manege in { "GrandeRoue" } do -- pour le carrousel : essais/carrousel.luau
			local sim = O.nouveau()
			sim.pas = 1 / 20
			sim.seatPartBloque, sim.siegeTardif = cas.bloque == true, cas.tard == true
			local ana, ben = sim.arriver("Ana", cas.options), sim.arriver("Ben")
			local quai = O.carte(sim.serveur).Attractions[manege].Quai
			local function monter()
				if manege == "GrandeRoue" then
					O.monterRoue(sim, "Ana")
				else
					sim.appuyer("Ana", O.invite(sim, manege))
				end
			end
			monter()
			sim.avancer(12) -- en l'air
			assert(cas.options or O.bouton(ana, "Autre question"), `{cas.nom} : la question s'affiche`)
			local siege = O.siegeDe(sim.serveur, "Ana")
			local place = siege.CFrame
			sim.sauter("Ana", 0.1, cas.soudure)
			sim.avancer(0.2)
			local vite = (O.corps(ana, "Ana").Position - quai.Position).Magnitude < 9
			assert(vite or cas.options or cas.soudure, `{cas.nom} : son appareil la repose tout de suite, sans attendre le serveur`)
			siege.CFrame = siege.CFrame + V(0, -30, 0) -- bug connu de Roblox : le joueur entraîne son siège en partant
			sim.avancer(1.3)
			for _, monde in { sim.serveur, ana, ben } do
				local loin = (O.corps(monde, "Ana").Position - quai.Position).Magnitude
				assert(loin < 9, `{cas.nom}, {manege} : à {loin} du quai`)
				assert(not O.siegeDe(monde, "Ana"), "le siège est libre")
			end
			assert((siege.CFrame.Position - place.Position).Magnitude < 1e-3, `{cas.nom} : siège à sa place`)
			monter()
			assert(O.siegeDe(sim.serveur, "Ana"), `{cas.nom} : on peut remonter`)
			sim.avancer(1)
			assert(O.siegeDe(ana, "Ana"), `{cas.nom} : on reste assis`)
		end
	end
	return nil
end)

essai("les joueurs se traversent, avec un accessoire ajouté plus tard et après une réapparition", function()
	local sim = O.nouveau()
	sim.arriver("Ana")
	sim.avancer(1)
	local function pieces(): number
		local n = 0
		for _, objet in sim.serveur.parCle["perso:Ana"]:GetDescendants() do
			if objet:IsA("BasePart") then
				assert(objet.CollisionGroup == "Joueurs", objet.Name)
				n += 1
			end
		end
		return n
	end
	local avant = pieces()
	sim.serveur.parCle["humanoid:Ana"]:AddAccessory(sim.serveur.jeu.ServerStorage.Accessoires.Ailes:Clone())
	assert(avant > 1 and pieces() > avant)
	sim.reapparaitre("Ana")
	sim.avancer(1)
	assert(pieces() > 1)
	return nil
end)

essai("mort, départ et arrivée tardive : les places restent justes", function()
	local sim = O.nouveau()
	sim.arriver("Ana")
	sim.arriver("Ben")
	O.monterRoue(sim, "Ana")
	O.monterRoue(sim, "Ben")
	sim.avancer(1)
	local cabine = O.siegeDe(sim.serveur, "Ana").Parent
	local clo = sim.arriver("Clo")
	assert(sim.serveur.double(cabine, clo):GetAttribute("Passagers") == 2, "Clo arrive après et le sait")
	sim.reapparaitre("Ana")
	sim.avancer(1)
	assert(cabine:GetAttribute("Passagers") == 1, "Ana a réapparu")
	assert((O.corps(sim.serveur, "Ana").Position - V(0, 3, 36)).Magnitude < 1, "Ana est à l'arrivée, pas au quai")
	sim.partir("Ben")
	sim.avancer(1)
	assert(cabine:GetAttribute("Passagers") == 0, "Ben est parti")
	O.monterRoue(sim, "Clo")
	sim.avancer(1)
	assert(O.siegeDe(clo, "Clo"), "Clo monte à son tour")
	sim.appuyer("Clo", O.invite(sim, "Carrousel"))
	assert(sim.messages[#sim.messages].texte == "Lève-toi d'abord.", "un joueur assis lit pourquoi rien ne se passe")

	-- Dan arrive pile quand un siège a été entraîné par son joueur : il doit le voir dans sa cabine, comme Clo.
	local siege = cabine:FindFirstChildOfClass("Seat")
	siege.CFrame = siege.CFrame + V(0, -40, 0)
	local dan = sim.arriver("Dan")
	sim.avancer(0.1)
	local ecart = (sim.serveur.double(siege, dan).CFrame.Position - sim.serveur.double(siege, clo).CFrame.Position).Magnitude
	assert(ecart < 1e-3, "siège bien placé pour celui qui arrive : " .. ecart)
	return nil
end)

return essais
