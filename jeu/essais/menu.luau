local rbx = require("@lune/roblox")
local O = require("./outils")
local CFrame, V, TOUR = rbx.CFrame, rbx.Vector3.new, 2 * math.pi

local essais = {}
local function essai(nom: string, f: () -> string?)
	table.insert(essais, { nom, f })
end

essai("réglage « animations réduites » : suit Roblox, puis le choix du joueur, et reste enregistré", function()
	local sim = O.nouveau()
	local dan = sim.arriver("Dan", { id = 7, mouvementReduit = true })
	local bouton = O.menu(dan)["Animations : réduites"]
	assert(bouton and bouton.Visible, "suit le réglage de Roblox")
	dan.tirer(bouton, "Activated")
	assert(bouton.Text == "Animations : toutes" and O.donner(sim, "Dan", "AnimReduites") == false, "le bouton change le réglage")
	sim.partir("Dan")
	dan = sim.arriver("Dan", { id = 7, mouvementReduit = true })
	assert(O.menu(dan)["Animations : toutes"], "le choix du joueur est gardé")
	dan.jeu:GetService("GuiService").ReducedMotionEnabled = false
	dan.jeu:GetService("GuiService").ReducedMotionEnabled = true
	assert(O.menu(dan)["Animations : réduites"], "changer le réglage de Roblox en jeu marche aussi")
	local reseau = dan.jeu:GetService("ReplicatedStorage").Reseau
	for _, faux in { "oui", 1, {} } do
		reseau.Action:FireServer("Reglage", "AnimReduites", faux)
		assert(O.donner(sim, "Dan", "AnimReduites") == true, "le serveur refuse autre chose que vrai ou faux")
	end
	return nil
end)

essai("menu : la boutique ne s'ouvre jamais toute seule", function()
	local sim = O.nouveau()
	local ana = sim.arriver("Ana")
	local gui = ana.joueur.PlayerGui.Fete
	local boutique = O.menu(ana)["Boutique (Robux)"].Parent.Parent
	local function ouvertes(): number
		local n = 0
		for _, objet in gui:GetChildren() do
			n += if objet:FindFirstChildOfClass("ScrollingFrame") and objet.Visible then 1 else 0
		end
		return n
	end
	sim.avancer(1, function()
		assert(ouvertes() == 0, "aucune fenêtre ne s'ouvre seule")
	end)
	local function toucher(parent: any, contenu: string)
		for _, objet in parent:GetDescendants() do
			if objet:IsA("TextButton") and objet.Text == contenu then
				return ana.tirer(objet, "Activated")
			end
		end
		error(contenu .. " introuvable")
	end
	toucher(gui.Menu, "Lots et boutique")
	assert(boutique.Visible and ouvertes() == 1)
	toucher(gui.Menu, "Réglages")
	assert(not boutique.Visible and ouvertes() == 1, "une seule fenêtre à la fois")
	toucher(gui.Menu, "Lots et boutique")
	toucher(boutique, "Fermer")
	assert(ouvertes() == 0)
	return nil
end)

return essais
