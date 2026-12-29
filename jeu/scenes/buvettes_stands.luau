-- Les quatre buvettes de près, sans menus.
local V = require("@lune/roblox").Vector3.new
return {
	images = 4,
	ips = 1,
	largeur = 960,
	hauteur = 540,
	sansInterface = true,
	debut = function(sim)
		sim.arriver("Ana")
		return "Ana"
	end,
	chaque = function(sim, O, n)
		local comptoir = O.carte(sim.serveur).Decor["Buvette" .. n].Comptoir
		O.corps(sim.clientDe.Ana, "Ana").CFrame = comptoir.CFrame * require("@lune/roblox").CFrame.new(5.5, 1.2, -4) * require("@lune/roblox").CFrame.Angles(0, math.pi, 0)
		sim.avancer(0.5 + n * 0.3)
	end,
	camera = function(sim, O, n)
		local cadre = O.carte(sim.serveur).Decor["Buvette" .. n].Comptoir.CFrame
		return O.viser((cadre * require("@lune/roblox").CFrame.new(-4, 6.5, -17)).Position, (cadre * require("@lune/roblox").CFrame.new(0.5, 5, 0)).Position), 50
	end,
}
