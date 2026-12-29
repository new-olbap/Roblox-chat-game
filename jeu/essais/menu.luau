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
	local croix = O.bouton(ana, "Fermer")
	assert(croix.Modal, "à la première personne, Roblox retient la souris : la fenêtre la libère")
	toucher(gui.Menu, "Réglages")
	assert(not boutique.Visible and ouvertes() == 1, "une seule fenêtre à la fois")
	toucher(gui.Menu, "Lots et boutique")
	toucher(boutique, "Fermer")
	assert(ouvertes() == 0 and not croix.Modal, "fermée, la souris revient à la caméra")
	return nil
end)

essai("la boutique montre le prix que Roblox donne à ce joueur, pas celui écrit dans Config", function()
	local sim = O.nouveau()
	local config = sim.serveur.jeu:GetService("ReplicatedStorage").Commun.Config
	config.Source = config.Source:gsub("id = 0", "id = 201", 1) -- la vitesse
	local ana = sim.arriver("Ana")
	sim.avancer(0.2)
	assert(O.menu(ana)["Vitesse : 1 Robux"], "le faux Roblox vend tout à 1 Robux")
	assert(O.menu(ana)["Super saut : bientôt"], "sans numéro, rien n'est à vendre")
	return nil
end)

essai("une fenêtre ouverte cache les bandeaux et les boutons du bas, mais laisse passer un message", function()
	local sim = O.nouveau()
	local ana = sim.arriver("Ana")
	local client = ana.jeu:GetService("StarterPlayer").StarterPlayerScripts.Client
	local Interface, Demande = ana.require(client.Interface), ana.require(client.Demande)
	local bandeau, message = Interface.bandeau(10, { Text = "Manche 2", Visible = true }), "Ben t'offre une crêpe"
	local function vus(): (boolean, boolean, boolean)
		sim.avancer(0.1)
		return O.visible(bandeau), O.bouton(ana, "Accepter") ~= nil, O.visible(ana.joueur.PlayerGui.Fete.Menu)
	end
	local function toutes(voulu: boolean, quand: string)
		local haut, bas, menu = vus()
		assert(haut == voulu and bas == voulu and menu == voulu, `{quand} : bandeau {haut}, bas {bas}, menu {menu}`)
	end
	Demande.poser(message, { { texte = "Accepter" } }, 20)
	toutes(true, "sans fenêtre")
	sim.toucher("Ana", O.bouton(ana, "Lots et boutique"))
	toutes(false, "fenêtre ouverte")
	Demande.poser(message, { { texte = "Accepter" } }, 20)
	local annonce = Interface.haut:FindFirstChildOfClass("TextLabel")
	assert(annonce.Text == message and O.visible(annonce), "la question arrive quand même en message")
	sim.toucher("Ana", O.bouton(ana, "Fermer"))
	toutes(true, "fenêtre refermée")
	return nil
end)

return essais
