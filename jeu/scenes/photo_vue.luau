-- La cabine vue du chemin, en arrivant : deux amis posent, un troisième approche. Puis son dos, vu depuis la fête.
local rbx = require("@lune/roblox")
local V = rbx.Vector3.new

return {
	images = 2,
	ips = 1,
	largeur = 1280,
	hauteur = 720,
	sansInterface = true,
	debut = function(sim, O)
		local cabine = O.carte(sim.serveur).Photomaton
		for i, nom in { "Ana", "Ben", "Clo", "Dan" } do
			sim.arriver(nom, { id = i, fantome = i ~= 4 })
		end
		sim.avancer(0.5)
		for _, nom in { "Ana", "Ben", "Clo" } do
			O.corps(sim.serveur, nom).CFrame = cabine.Entree.CFrame * rbx.CFrame.new(0, -1.6, -3)
			sim.avancer(0.1)
			sim.appuyer(nom, cabine.Entree.Prendre)
			sim.avancer(0.5)
		end
		O.envoyer(sim, "Ana", "PhotoFond", 6)
		O.corps(sim.clientDe.Dan, "Dan").CFrame = O.viser(V(27.5, 3, 76), V(28.5, 3, 66))
		sim.avancer(1)
		return "Dan"
	end,
	camera = function(_, O, n)
		if n == 1 then
			return O.viser(V(13, 6.5, 87), V(28.5, 6, 63)), 42
		end
		return O.viser(V(40, 6, 43), V(29.5, 6.5, 63)), 46
	end,
}
