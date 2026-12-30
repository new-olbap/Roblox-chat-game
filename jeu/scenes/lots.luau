-- Comptoir des lots : Ana s'approche, et les accessoires en vitrine sautillent chacun leur tour.
local rbx = require("@lune/roblox")
local CFrame, V = rbx.CFrame, rbx.Vector3.new

return {
	images = 90,
	ips = 15,
	largeur = 1280,
	hauteur = 720,
	sansInterface = true,
	debut = function(sim, O)
		local comptoir = O.carte(sim.serveur).Lots.Comptoir
		O.corps(sim.arriver("Ana"), "Ana").CFrame = O.viser((comptoir.CFrame * CFrame.new(3, 1, -9)).Position, comptoir.Position + V(0, 1, 0))
		sim.avancer(0.5)
		return "Ana"
	end,
	camera = function(_, O)
		return O.viser(V(56.8, 8, 24.6), V(88.2, 12.3, 30.2)), 52
	end,
}
