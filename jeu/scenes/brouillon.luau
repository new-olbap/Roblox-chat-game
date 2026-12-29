local V = require("@lune/roblox").Vector3.new
local s = require("./carrousel")
return { images = 3, ips = 1, largeur = 1280, hauteur = 720, sansInterface = true, debut = s.debut,
	chaque = function(sim, O, n)
		if n == 2 then
			sim.heure += 1.9
			for _, nom in { "Ana", "Ben" } do
				sim.clientDe[nom].jeu:GetService("ReplicatedStorage").Reseau.Action:FireServer("CarrouselAnneau", sim.heure)
			end
		end
	end,
	camera = function(sim, O, n) return O.viser(V(-42, 11, 8), V(-84, 13, -24)), 50 end }
