-- Quatre photos sur un téléphone : la colonne de gauche, « Mes récompenses », la boutique, puis la fiche des titres.
return {
	images = 4,
	ips = 1,
	largeur = 844,
	hauteur = 390,
	debut = function(sim, O)
		O.garde(sim, 1, {
			pieces = 350,
			tickets = 120,
			actif = 12,
			lots = { ["Titre/Voix"] = "jeu", ["Titre/PopCorn"] = "jeu", ["Trainee/Bulles"] = "jeu", ["Aura/Lune"] = "jeu", Fly = "robux" },
			porte = { Titre = "Titre/Voix" },
		})
		local config = sim.serveur.jeu:GetService("ReplicatedStorage").Commun.Config
		config.Source = config.Source:gsub("id = 0, cle = \"Titre\"", "id = 101, cle = \"Titre\"")
		sim.arriver("Ana", { id = 1 })
		return "Ana"
	end,
	chaque = function(sim, O, n)
		local ana = sim.clientDe.Ana
		if n == 2 then
			sim.toucher("Ana", O.bouton(ana, "Mes récompenses"))
		elseif n == 3 then
			sim.toucher("Ana", O.bouton(ana, "Fermer"))
			sim.toucher("Ana", ana.joueur.PlayerGui.Fete.Menu:FindFirstChild("Boutique", true))
		elseif n == 4 then
			sim.toucher("Ana", O.bouton(ana, "Titre : "))
		end
	end,
}
