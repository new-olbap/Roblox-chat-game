-- Sur le téléphone d'Ana, à cheval à côté de Ben : l'anneau arrive, « Parfait ! », et le carrousel s'illumine.
local V = require("@lune/roblox").Vector3.new
local Regles = require("../src/commun/Carrousel")

local function attraper(sim, nom)
	sim.clientDe[nom].jeu:GetService("ReplicatedStorage").Reseau.Action:FireServer("CarrouselAnneau", sim.heure)
end

return {
	images = 150,
	ips = 15,
	largeur = 844,
	hauteur = 390,
	debut = function(sim, O)
		local quai = O.carte(sim.serveur).Attractions.Carrousel.Quai
		sim.heure += 2 * Regles.DUREE - Regles.depuis(sim.heure) -- pile au départ, loin des pièces données chaque minute
		for i, nom in { "Ana", "Ben" } do
			local monde = sim.arriver(nom)
			O.corps(monde, nom).CFrame = quai.CFrame + V(0, 4, i * 3)
			sim.avancer(0.2)
			local action = monde.jeu:GetService("ReplicatedStorage").Reseau.Action
			action:FireServer("CarrouselMonter", i)
			action:FireServer("CarrouselJouer", true)
			sim.avancer(0.4)
		end
		for n = 1, 3 do -- déjà trois anneaux gagnés ensemble
			sim.heure += Regles.PREMIER + (n - 1) * Regles.ECART - Regles.depuis(sim.heure)
			attraper(sim, "Ana")
			attraper(sim, "Ben")
			sim.avancer(0.5)
		end
		sim.heure += 28 - Regles.depuis(sim.heure) -- le quatrième passe au bout de 4 s
		sim.avancer(0.1)
		return "Ana"
	end,
	chaque = function(sim, O, n)
		if n == 60 or n == 63 then
			sim.toucher("Ana", O.bouton(sim.clientDe.Ana, "Attraper"), if n == 60 then "Begin" else "End")
		elseif n == 62 then
			attraper(sim, "Ben")
		end
	end,
}
