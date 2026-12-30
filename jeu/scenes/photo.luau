-- Quatorze secondes de photomaton, sur l'écran d'Ana : quatre amis dans la cabine, 3-2-1, les quatre photos, puis la bande.
local AMIS = { "Ana", "Ben", "Clo", "Dan" }

return {
	images = 280,
	ips = 20,
	largeur = 1280,
	hauteur = 720,
	debut = function(sim, O)
		local cabine = O.carte(sim.serveur).Photomaton
		for i, nom in AMIS do
			sim.arriver(nom, { id = i, fantome = i > 1 })
		end
		sim.avancer(0.5)
		for _, nom in AMIS do
			O.corps(sim.clientDe[nom] or sim.serveur, nom).CFrame = cabine.Entree.CFrame * require("@lune/roblox").CFrame.new(0, -1.6, -3)
			sim.avancer(0.1)
			sim.appuyer(nom, cabine.Entree.Prendre)
			sim.avancer(0.5)
		end
		sim.toucher("Ana", O.bouton(sim.clientDe.Ana, "Fond"))
		sim.avancer(0.5)
		for _, nom in { "Ben", "Clo", "Dan" } do
			O.envoyer(sim, nom, "PhotoAccord", true)
		end
		sim.avancer(0.5)
		return "Ana"
	end,
	chaque = function(sim, O, n)
		if n == 8 then
			sim.toucher("Ana", O.bouton(sim.clientDe.Ana, "D'accord"))
		elseif n == 100 or n == 150 or n == 200 then -- chacun change de pose entre deux photos
			for i, nom in AMIS do
				O.envoyer(sim, nom, "PhotoPose", (i + n // 50) % 4 + 1)
			end
		end
	end,
}
