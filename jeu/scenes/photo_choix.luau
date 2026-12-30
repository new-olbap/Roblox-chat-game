-- Le photomaton sur un téléphone : l'accord, l'attente, le 3-2-1, une photo, la bande, l'album, et la question avant de supprimer.
local CFrame = require("@lune/roblox").CFrame

return {
	images = 7,
	ips = 1,
	largeur = 667,
	hauteur = 375,
	debut = function(sim, O)
		local cabine = O.carte(sim.serveur).Photomaton
		for i, nom in { "Ana", "Ben", "Clo", "Dan" } do
			sim.arriver(nom, { id = i, fantome = i > 1 })
		end
		sim.avancer(0.5)
		for _, nom in { "Ana", "Ben", "Clo", "Dan" } do
			O.corps(sim.clientDe[nom] or sim.serveur, nom).CFrame = cabine.Entree.CFrame * CFrame.new(0, -1.6, -3)
			sim.avancer(0.1)
			sim.appuyer(nom, cabine.Entree.Prendre)
			sim.avancer(0.5)
		end
		O.envoyer(sim, "Ben", "PhotoAccord", true)
		O.envoyer(sim, "Clo", "PhotoAccord", true)
		return "Ana"
	end,
	chaque = function(sim, O, n)
		local ana = sim.clientDe.Ana
		if n == 2 then
			sim.toucher("Ana", O.bouton(ana, "D'accord"))
		elseif n == 3 then
			O.envoyer(sim, "Dan", "PhotoAccord", true)
			sim.avancer(0.4)
		elseif n == 4 then
			sim.avancer(0.85) -- juste après l'éclair
		elseif n == 5 then
			sim.avancer(9)
			sim.toucher("Ana", O.bouton(ana, "Garder dans mon album"))
			sim.avancer(1)
		elseif n == 6 then
			sim.toucher("Ana", O.bouton(ana, "Fermer"))
			sim.avancer(1)
			sim.appuyer("Ana", O.carte(sim.serveur).Photomaton.Album.Voir)
		elseif n == 7 then
			sim.toucher("Ana", O.bouton(ana, "Ana, Ben, Clo et Dan"))
			sim.avancer(1)
			sim.toucher("Ana", O.bouton(ana, "Supprimer"))
		end
	end,
}
