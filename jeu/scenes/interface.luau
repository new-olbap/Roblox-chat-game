-- Trois photos de l'interface sur un téléphone : le menu, « Réglages », puis la question à bord de la grande roue.
-- Sur un ordinateur (interface_pc), la souris survole d'abord « Boutique ».
local rbx = require("@lune/roblox")

return {
	images = 3,
	ips = 1,
	largeur = 844,
	hauteur = 390,
	debut = function(sim, O)
		O.garde(sim, 1, { pieces = 350, tickets = 120, actif = 12 })
		sim.arriver("Ana", { id = 1 })
		sim.arriver("Ben")
		sim.avancer(5) -- les messages d'accueil s'en vont
		return "Ana"
	end,
	chaque = function(sim, O, n)
		local ana = sim.clientDe.Ana
		if n == 1 and ana.materiel == "KeyboardAndMouse" then
			sim.survoler("Ana", O.bouton(ana, "Boutique"))
		elseif n == 2 then
			sim.toucher("Ana", O.bouton(ana, "Réglages"))
		elseif n > 2 then
			sim.toucher("Ana", O.bouton(ana, "Fermer"))
			O.monterRoue(sim, "Ben")
			O.monterRoue(sim, "Ana")
			sim.avancer(1)
			O.siegeDe(sim.serveur, "Ana").Parent:SetAttribute("Question", 2)
			sim.avancer(5) -- on peut de nouveau changer de question
		end
		sim.avancer(0.5)
	end,
	camera = function()
		return rbx.CFrame.new(0, 300, 0), 70 -- le fond est une image déjà faite : pas de pseudo par-dessus
	end,
}
