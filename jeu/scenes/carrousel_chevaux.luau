-- Photo sur un téléphone : la fenêtre où l'on choisit son cheval, avec trois places déjà prises.
local V = require("@lune/roblox").Vector3.new

return {
	images = 1,
	ips = 1,
	largeur = 844,
	hauteur = 390,
	debut = function(sim, O)
		local quai = O.carte(sim.serveur).Attractions.Carrousel.Quai
		for nom, cheval in { Ben = 2, Clo = 3, Dan = 5 } do
			local monde = sim.arriver(nom)
			O.corps(monde, nom).CFrame = quai.CFrame + V(0, 4, 0)
			sim.avancer(0.2)
			monde.jeu:GetService("ReplicatedStorage").Reseau.Action:FireServer("CarrouselMonter", cheval)
			sim.avancer(0.4)
		end
		local ana = sim.arriver("Ana")
		O.corps(ana, "Ana").CFrame = O.viser(quai.Position + V(0, 4, 0), V(-95.5, 4.5, -31))
		sim.avancer(0.2)
		sim.appuyer("Ana", O.invite(sim, "Carrousel"))
		sim.avancer(5) -- le temps que le message d'accueil s'en aille
		return "Ana"
	end,
}
