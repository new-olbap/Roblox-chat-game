-- Les quatre états d'un bouton : normal, survolé, appuyé, éteint. Une souris ne fait qu'une chose à la fois :
-- photo 1, un autocollant survolé ; 2, un autocollant appuyé ; 3 et 4, la même chose avec les cartes.
local rbx = require("@lune/roblox")
local boutons: { { any } } = {}

return {
	images = 4,
	ips = 1,
	largeur = 1280,
	hauteur = 560,
	debut = function(sim)
		local ana = sim.arriver("Ana")
		sim.avancer(5) -- les messages d'accueil s'en vont
		local gui = ana.joueur.PlayerGui.Fete
		local Interface = ana.require(ana.jeu:GetService("StarterPlayer").StarterPlayerScripts.Client.Interface)
		ana.jouer(function(env)
			local UDim2 = env.UDim2
			local function rien() end
			local grille = Interface.grille(gui, 4)
			grille.Position, grille.Size = UDim2.fromOffset(60, 200), UDim2.fromOffset(1108, 0)
			boutons = { {}, {} }
			for i, etat in { "Normal", "Survolé", "Appuyé", "Éteint" } do
				local x = 60 + (i - 1) * 279
				Interface.texte(gui, etat, { Position = UDim2.fromOffset(x, 4), Size = UDim2.fromOffset(268, 24), TextSize = 20 })
				boutons[1][i] = Interface.autocollant(gui, "autre", "Autre question", rien, { Position = UDim2.fromOffset(x, 60) })
				boutons[2][i] = Interface.carte(grille, "musique", "Musique", rien, { LayoutOrder = i })
				boutons[2][i]:SetAttribute("Detail", "Oui")
			end
			gui.Menu.Visible = false
		end)
		return "Ana"
	end,
	chaque = function(sim, _, n)
		sim.avancer(0.5) -- les dessins arrivent
		if n == 3 then
			sim.toucher("Ana", boutons[1][3], "End")
		end
		local suite = boutons[if n <= 2 then 1 else 2]
		suite[4].Interactable = false
		if n % 2 == 1 then
			sim.survoler("Ana", suite[2])
		else
			sim.toucher("Ana", suite[3], "Begin")
		end
		sim.avancer(0.5)
	end,
	camera = function()
		return rbx.CFrame.new(0, 20, 0), 70
	end,
}
