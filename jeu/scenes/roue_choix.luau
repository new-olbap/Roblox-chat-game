-- Une photo sur un téléphone : au quai de la grande roue, avec qui monter ?
local V = require("@lune/roblox").Vector3.new

return {
	images = 1,
	ips = 1,
	largeur = 844,
	hauteur = 390,
	debut = function(sim, O)
		local ana = sim.arriver("Ana")
		O.corps(ana, "Ana").CFrame = O.viser(V(4, 4, -65), V(0, 4, -88))
		sim.avancer(0.3)
		sim.appuyer("Ana", O.invite(sim, "GrandeRoue"))
		sim.avancer(0.3)
		return "Ana"
	end,
	camera = function(_, O)
		return O.viser(V(6, 9, -52), V(2, 14, -88)), 70
	end,
}
