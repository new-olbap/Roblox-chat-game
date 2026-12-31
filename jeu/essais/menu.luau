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
	local carte = O.menu(dan).Animations
	assert(carte.Visible and carte:GetAttribute("Detail") == "Réduites" and not carte:GetAttribute("Choisi"), "suit le réglage de Roblox")
	dan.tirer(carte, "Activated")
	assert(carte:GetAttribute("Detail") == "Toutes" and carte:GetAttribute("Choisi") and O.donner(sim, "Dan", "AnimReduites") == false, "la carte change le réglage")
	sim.partir("Dan")
	dan = sim.arriver("Dan", { id = 7, mouvementReduit = true })
	carte = O.menu(dan).Animations
	assert(carte:GetAttribute("Detail") == "Toutes", "le choix du joueur est gardé")
	dan.jeu:GetService("GuiService").ReducedMotionEnabled = false
	dan.jeu:GetService("GuiService").ReducedMotionEnabled = true
	assert(carte:GetAttribute("Detail") == "Réduites", "changer le réglage de Roblox en jeu marche aussi")
	local reseau = dan.jeu:GetService("ReplicatedStorage").Reseau
	for _, faux in { "oui", 1, {} } do
		reseau.Action:FireServer("Reglage", "AnimReduites", faux)
		assert(O.donner(sim, "Dan", "AnimReduites") == true, "le serveur refuse autre chose que vrai ou faux")
	end
	return nil
end)

-- Les lignes visibles d'une fenêtre ouverte, et la case d'un lot par son nom.
local function ouvrir(sim: any, bouton: string): any
	local gui = sim.clientDe.Ana.joueur.PlayerGui.Fete
	local sac = gui.Menu:FindFirstChild("Boutique", true)
	sim.toucher("Ana", if bouton == "Boutique" then sac else O.bouton(sim.clientDe.Ana, bouton))
	sim.avancer(0.1)
	return (O.fenetre(sim.clientDe.Ana))
end
local function case(cadre: any, lot: string): any
	return cadre:FindFirstChild(lot, true) or error(lot .. " introuvable")
end
local function mots(objet: any): string
	local t = {}
	for _, o in objet:GetDescendants() do
		if o:IsA("TextLabel") and o.Text ~= "" then
			table.insert(t, o.Text)
		end
	end
	return table.concat(t, " | ")
end
-- Des articles créés sur le site : leurs numéros, pour les joueurs qui arrivent ensuite.
local function numeroter(sim: any, numeros: { [string]: number }): any
	local config = sim.serveur.jeu:GetService("ReplicatedStorage").Commun.Config
	for cle, id in numeros do
		config.Source = config.Source:gsub(`id = 0, cle = "{cle}"`, `id = {id}, cle = "{cle}"`)
	end
	return config
end
-- Ouvre la fiche d'un article, choisit le modèle s'il y en a un, et touche « Essayer 10 s ».
local function essayer(sim: any, article: string, lot: string?)
	local ana = sim.clientDe.Ana
	ouvrir(sim, "Boutique")
	sim.toucher("Ana", O.bouton(ana, article .. " : Bientôt"))
	sim.avancer(0.1)
	if lot then
		sim.toucher("Ana", case(O.fenetre(ana), lot))
	end
	sim.toucher("Ana", O.bouton(ana, "Essayer 10 s"))
end

essai("menu : rien ne s'ouvre jamais tout seul, et une seule fenêtre à la fois", function()
	local sim = O.nouveau()
	local ana = sim.arriver("Ana")
	sim.avancer(1, function()
		assert(not O.fenetre(ana), "aucune fenêtre ne s'ouvre seule")
	end)
	local boutique = ouvrir(sim, "Boutique")
	local croix = O.bouton(ana, "Fermer")
	assert(boutique and croix.Modal, "à la première personne, Roblox retient la souris : la fenêtre la libère")
	for _, bouton in ana.joueur.PlayerGui.Fete.Menu:GetDescendants() do -- caché derrière la fenêtre, sauf pour un appui parti juste avant
		if bouton:IsA("TextButton") and bouton.Text == "Mes récompenses" then
			ana.tirer(bouton, "Activated")
		end
	end
	sim.avancer(0.1)
	assert(not boutique.Visible and O.fenetre(ana) ~= nil, "une seule fenêtre à la fois")
	sim.toucher("Ana", O.bouton(ana, "Fermer"))
	assert(not O.fenetre(ana) and not croix.Modal, "fermée, la souris revient à la caméra")
	return nil
end)

essai("boutique : le vrai prix de Roblox, « Bientôt » sans numéro, « Obtenu », et pas de Fly pour un VIP", function()
	local sim = O.nouveau()
	local config = numeroter(sim, { Fly = 201, Aura = 301 })
	for _, produit in sim.serveur.require(config).PRODUITS do -- le serveur, lui, a déjà lu ses réglages
		produit.id = if produit.cle == "Aura" then 301 else 0
	end
	O.garde(sim, 11, { lots = { ["Aura/Lune"] = "jeu" } })
	local ana = sim.arriver("Ana", { id = 11 })
	sim.avancer(0.3)
	ouvrir(sim, "Boutique")
	for _, ligne in { "Fly : 1 Robux", "Aura : 1 Robux", "Titre : Bientôt", "Danses : Bientôt" } do -- le faux Roblox vend tout à 1 Robux
		assert(O.bouton(ana, ligne), ligne)
	end
	local _, textes = O.fenetre(ana)
	for texte in textes do
		assert(not texte:find("pièces pour") and not texte:find("Pièces x2") and not texte:find("???", 1, true), texte)
	end
	sim.toucher("Ana", O.bouton(ana, "Danses : Bientôt"))
	assert(#sim.demandes == 0, "rien à payer pour ce qui n'existe pas encore")

	-- Une aura : on choisit le modèle, on paie dans la fenêtre de Roblox, et le serveur sait lequel donner.
	sim.toucher("Ana", O.bouton(ana, "Aura : 1 Robux"))
	sim.avancer(0.1)
	local fiche = O.fenetre(ana)
	assert(not O.bouton(ana, "Acheter"), "pas d'achat avant d'avoir choisi")
	assert(mots(case(fiche, "Aura/Lune")):find("Obtenu"), mots(case(fiche, "Aura/Lune")))
	sim.toucher("Ana", case(fiche, "Aura/Lune"))
	sim.avancer(0.1)
	assert(O.bouton(ana, "Obtenu") and not O.bouton(ana, "Acheter"), "déjà à soi : rien à payer")
	sim.toucher("Ana", case(fiche, "Aura/Fleurs"))
	sim.toucher("Ana", O.bouton(ana, "Acheter : 1 Robux"))
	sim.avancer(0.5)
	assert(#sim.demandes == 1 and sim.demandes[1].genre == "produit" and sim.demandes[1].id == 301)
	assert(sim.magasin.Joueurs_v1.j_11.choix.Aura == "Aura/Fleurs", "le choix est enregistré avant de payer")
	sim.acheter("Ana", 301)
	sim.avancer(0.5)
	assert(O.donner(sim, "Ana", "Lot_Aura_Fleurs") == true and mots(case(fiche, "Aura/Fleurs")):find("Obtenu"))

	sim.toucher("Ana", O.bouton(ana, "Retour"))
	sim.serveur.parCle["joueur:Ana"]:SetAttribute("Pass_VIP", true)
	sim.serveur.require(sim.serveur.jeu:GetService("ServerScriptService").Serveur.Noyau).publier(sim.serveur.parCle["joueur:Ana"])
	sim.avancer(0.2)
	assert(O.bouton(ana, "VIP : Obtenu") and not O.bouton(ana, "Fly"), "le VIP a déjà le Fly")
	return nil
end)

essai("boutique : jamais de prix inventé ; pas en vente ou pas construit, « Bientôt » ; après une panne, on redemande", function()
	local sim = O.nouveau()
	numeroter(sim, { Fly = 201, VIP = 202, Danses = 203, Aura = 301 })
	sim.prixEnPanne, sim.horsVente = true, { 202 }
	local ana = sim.arriver("Ana")
	sim.avancer(0.3)
	ouvrir(sim, "Boutique")
	assert(O.bouton(ana, "Fly").Text == "Fly" and O.bouton(ana, "Aura").Text == "Aura", "Roblox ne répond pas : aucun nombre")
	assert(O.bouton(ana, "Danses").Text == "Danses : Bientôt", "un numéro ne suffit pas : cet article n'existe pas encore")
	sim.toucher("Ana", O.bouton(ana, "Fly"))
	sim.avancer(0.1)
	assert(O.bouton(ana, "Acheter").Text == "Acheter", O.bouton(ana, "Acheter").Text)
	sim.toucher("Ana", O.bouton(ana, "Acheter"))
	assert(#sim.demandes == 1, "la fenêtre de Roblox, elle, dit le vrai prix")
	sim.toucher("Ana", O.bouton(ana, "Retour"))
	sim.toucher("Ana", O.bouton(ana, "Fermer"))
	sim.prixEnPanne = false
	ouvrir(sim, "Boutique")
	assert(O.bouton(ana, "Fly : 1 Robux") and O.bouton(ana, "Aura : 1 Robux"), "redemandé à l'ouverture")
	sim.toucher("Ana", O.bouton(ana, "VIP : Bientôt"))
	sim.avancer(0.1)
	sim.toucher("Ana", O.bouton(ana, "Bientôt"))
	assert(#sim.demandes == 1, "retiré de la vente : rien à acheter")
	return nil
end)

essai("boutique : celle de Roblox reste fermée, elle vendrait sans le choix du modèle", function()
	local ana = O.nouveau().arriver("Ana")
	assert(ana.jeu:GetService("StarterGui"):GetCoreGuiEnabled("ExperienceShop") == false)
	return nil
end)

essai("boutique : à la première personne, la souris est libre dans la liste et dans les fiches, puis revient à la caméra", function()
	local sim = O.nouveau()
	local ana = sim.arriver("Ana")
	sim.avancer(0.3)
	local function libre(ou: string, voulu: boolean)
		sim.avancer(0.1)
		local n, vus = 0, 0
		for _, objet in ana.joueur.PlayerGui:GetDescendants() do
			if objet:IsA("GuiButton") and objet.Modal then
				n += 1
				vus += if O.visible(objet) then 1 else 0
			end
		end
		assert(if voulu then vus > 0 else n == 0, `{ou} : {n} boutons libèrent la souris, dont {vus} visibles`)
	end
	ouvrir(sim, "Boutique")
	libre("liste", true)
	for _, article in { "Titre", "Fly", "VIP" } do
		sim.toucher("Ana", O.bouton(ana, article .. " : Bientôt"))
		libre(article, true)
		sim.toucher("Ana", O.bouton(ana, "Retour"))
	end
	sim.toucher("Ana", O.bouton(ana, "Fermer"))
	libre("tout fermé", false)
	return nil
end)

essai("boutique : chaque essai dure 10 secondes, même si on essaie autre chose entre-temps", function()
	local sim = O.nouveau()
	sim.pas = 0.1
	local ana = sim.arriver("Ana")
	sim.avancer(0.3)
	ana.parCle["humanoid:Ana"].FloorMaterial = rbx.Enum.Material.Air
	local fins = {} :: { [string]: number }
	local function attendre(duree: number)
		sim.avancer(duree, function()
			for _, cle in { "Essai_Fly", "Essai_Titre" } do
				fins[cle] = if ana.joueur:GetAttribute(cle) then sim.heure else fins[cle]
			end
		end)
	end
	essayer(sim, "Fly")
	local vol = sim.heure
	attendre(3)
	essayer(sim, "Titre", "Titre/PopCorn")
	attendre(3)
	essayer(sim, "Titre", "Titre/Crepes")
	local titre = sim.heure
	attendre(20)
	assert(math.abs(fins.Essai_Fly - vol - 10) < 0.3, `le Fly a duré {fins.Essai_Fly - vol} s`)
	assert(math.abs(fins.Essai_Titre - titre - 10) < 0.3, `le second titre a duré {fins.Essai_Titre - titre} s`)
	assert(not O.visible(ana.joueur.PlayerGui.Fete.Vol), "plus d'ailes")
	return nil
end)

essai("boutique : l'essai se voit : le VIP prête son Fly, une aura fait se lever, une traînée dit de marcher, un manège passe d'abord", function()
	local sim = O.nouveau()
	sim.pas = 0.1
	local ana = sim.arriver("Ana")
	sim.avancer(0.3)
	essayer(sim, "VIP")
	assert(ana.joueur:GetAttribute("Essai_Fly"), "le VIP contient le Fly")
	sim.avancer(11)

	O.carte(sim.serveur).Coins:FindFirstChildWhichIsA("Seat", true):Sit(sim.serveur.parCle["humanoid:Ana"])
	sim.avancer(0.5)
	assert(O.siegeDe(ana, "Ana"), "assise")
	essayer(sim, "Aura", "Aura/Lune")
	sim.avancer(1)
	assert(not O.siegeDe(ana, "Ana") and ana.joueur:GetAttribute("Essai_Aura"), "assis, une aura ne se voit pas")
	sim.avancer(10)
	essayer(sim, "Traînée de pas", "Trainee/Bulles")
	assert(O.visible(O.menu(ana)["Essai gratuit : 10 secondes. Marche pour la voir."]))
	sim.avancer(11)

	O.monterRoue(sim, "Ana")
	for sorte, lot in { Aura = "Aura/Lune", Trainee = "Trainee/Bulles", Fly = false } do
		essayer(sim, if sorte == "Trainee" then "Traînée de pas" else sorte, lot or nil)
		assert(ana.joueur:GetAttribute("Essai_" .. sorte) == nil and O.visible(O.menu(ana)["Finis d'abord ton tour."]), sorte)
		sim.toucher("Ana", O.bouton(ana, "Retour"))
		sim.toucher("Ana", O.bouton(ana, "Fermer"))
	end
	assert(O.siegeDe(ana, "Ana"), "elle reste dans la cabine")
	essayer(sim, "Titre", "Titre/Voix")
	assert(ana.joueur:GetAttribute("Essai_Titre"), "un titre se voit même assis")
	return nil
end)

essai("boutique : l'essai gratuit dure 10 secondes, seulement sur cet appareil, et rien ne se rouvre", function()
	local sim = O.nouveau()
	sim.pas = 0.1
	O.garde(sim, 11, { lots = { ["Aura/Lune"] = "jeu" }, porte = { Aura = "Aura/Lune" } })
	local ana = sim.arriver("Ana", { id = 11 })
	sim.avancer(0.3)
	essayer(sim, "Aura", "Aura/Fleurs")
	sim.avancer(0.1)
	assert(not O.fenetre(ana) and ana.joueur:GetAttribute("Essai_Aura") == "Aura/Fleurs" and ana.joueur:GetAttribute("Aura") == "Aura/Lune")
	assert(O.donner(sim, "Ana", "Essai_Aura") == nil, "le serveur et les autres ne voient rien")
	sim.avancer(9)
	assert(ana.joueur:GetAttribute("Essai_Aura") == "Aura/Fleurs")
	sim.avancer(1.5)
	assert(ana.joueur:GetAttribute("Essai_Aura") == nil and not O.fenetre(ana), "fini, et la boutique reste fermée")
	return nil
end)

essai("mes récompenses : ce qu'on a, ce qui manque en silhouette, mettre et ranger, et la vitesse à débloquer", function()
	local sim = O.nouveau()
	O.garde(sim, 11, { tickets = 120, pieces = 350, actif = 12, lots = { ["Titre/Voix"] = "jeu", ["Titre/Vertige"] = "robux", VIP = "jeu" } })
	local ana = sim.arriver("Ana", { id = 11 })
	sim.avancer(0.3)
	local cadre = ouvrir(sim, "Mes récompenses")
	local textes = O.menu(ana)
	assert(textes["120 tickets · 350 pièces"] and textes["Titre : 2 sur 20"] and textes["Aura : 0 sur 5"])
	assert(textes["Vitesse et super saut : encore 8 minutes de jeu, et ils sont à toi pour toujours."])
	assert(mots(case(cadre, "Fly")):find("Obtenu") and mots(case(cadre, "VIP")):find("Ranger"), "le VIP a le Fly, et son badge se range")
	for _, range in { true, false } do
		sim.toucher("Ana", case(cadre, "VIP"))
		sim.avancer(0.3)
		assert(O.donner(sim, "Ana", "SansBadge") == range and mots(case(cadre, "VIP")):find(if range then "Mettre" else "Ranger"), mots(case(cadre, "VIP")))
	end
	assert(mots(case(cadre, "Secret")) == "???", "on ne dit pas ce que c'est")
	assert(mots(case(cadre, "Titre/PopCorn")) == "Majesté du pop-corn", "manquant : ni mettre ni ranger")
	sim.toucher("Ana", case(cadre, "Titre/PopCorn"))
	sim.avancer(0.3)
	assert(not O.donner(sim, "Ana", "Titre"), "on ne porte pas ce qu'on n'a pas")
	sim.toucher("Ana", case(cadre, "Titre/Voix"))
	sim.avancer(0.3)
	assert(O.donner(sim, "Ana", "Titre") == "Titre/Voix" and mots(case(cadre, "Titre/Voix")):find("Ranger"), mots(case(cadre, "Titre/Voix")))
	sim.toucher("Ana", case(cadre, "Titre/Vertige"))
	sim.avancer(0.3)
	assert(mots(case(cadre, "Titre/Voix")):find("Mettre") and mots(case(cadre, "Titre/Vertige")):find("Ranger"), "un seul titre à la fois")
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
	sim.toucher("Ana", O.bouton(ana, "Mes récompenses"))
	toutes(false, "fenêtre ouverte")
	Demande.poser(message, { { texte = "Accepter" } }, 20)
	local fenetre = O.fenetre(ana)
	local annonce = fenetre.Message:FindFirstChildOfClass("TextLabel")
	assert(annonce and annonce.Text == message and O.visible(annonce), "la question arrive quand même en message")
	assert(fenetre.Message.Position.Y.Scale == 1 and fenetre.Message.Position.Y.Offset < 0, "en bas, au-dessus des boutons : le titre reste entier")
	sim.toucher("Ana", O.bouton(ana, "Fermer"))
	toutes(true, "fenêtre refermée")
	assert(annonce.Parent == Interface.haut and O.visible(annonce), "le message revient en haut avec l'écran")
	return nil
end)

return essais
