local V = require("@lune/roblox").Vector3.new
local Regles = require("../src/commun/Carrousel")
return {
	images = 4, ips = 1, largeur = 960, hauteur = 540, sansInterface = true,
	debut = function(sim, O)
		local quai = O.carte(sim.serveur).Attractions.Carrousel.Quai
		sim.heure += 2 * Regles.DUREE - Regles.depuis(sim.heure)
		for i, nom in { "Ana", "Ben" } do
			local monde = sim.arriver(nom)
			O.corps(monde, nom).CFrame = quai.CFrame + V(0, 4, i * 3)
			sim.avancer(0.2)
			local action = monde.jeu:GetService("ReplicatedStorage").Reseau.Action
			action:FireServer("CarrouselMonter", i)
			action:FireServer("CarrouselJouer", true)
			sim.avancer(0.4)
		end
		sim.heure += 30.9 - Regles.depuis(sim.heure)
		sim.avancer(0.1)
		return "Ana"
	end,
	camera = function(sim, O, n)
		local corps = O.corps(sim.clientDe.Ana, "Ana").CFrame
		local ou = ({ V(7, 1, -1), V(5, 1.5, -6), V(-5, 1.5, 4), V(8, 1, -9) })[n]
		local vers = if n == 4 then V(0, 0, -3) else V(0, -0.8, -0.8)
		return O.viser(corps * ou, corps * vers), 45
	end,
	chaque = function(sim) sim.heure -= 0.9 end,
}
