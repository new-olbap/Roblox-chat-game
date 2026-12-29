-- Deux photos sur un téléphone : le menu de gauche, puis la fenêtre « Lots et boutique ».
return {
	images = 2,
	ips = 1,
	largeur = 844,
	hauteur = 390,
	debut = function(sim)
		sim.arriver("Ana")
		return "Ana"
	end,
	chaque = function(sim, _, n)
		local ana = sim.clientDe.Ana
		for _, bouton in if n == 2 then ana.joueur.PlayerGui.Fete.Menu:GetChildren() else {} do
			if bouton:IsA("TextButton") and bouton.Text == "Lots et boutique" then
				ana.tirer(bouton, "Activated")
			end
		end
	end,
}
