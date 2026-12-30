-- Une photo : trois amis sur leurs coussins, au Balcon, devant la grande roue. Les lucioles volent autour d'eux.
local V = require("@lune/roblox").Vector3.new

return {
	images = 1,
	ips = 1,
	largeur = 1280,
	hauteur = 720,
	sansInterface = true,
	debut = function(sim, O)
		for i, nom in { "Ana", "Ben", "Clo" } do
			sim.arriver(nom)
			sim.appuyer(nom, O.carte(sim.serveur).Coins.Balcon["Coussin" .. i].Siege.Asseoir)
		end
		sim.avancer(1)
		return "Ana"
	end,
	camera = function(_, O)
		return O.viser(V(-76, 11, -106), V(-24, 9.5, -91)), 50
	end,
}
