-- Menu de gauche : pièces et tickets, lots et boutique, réglages. Rien ne s'ouvre jamais tout seul.
local GuiService = game:GetService("GuiService")
local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Config = require(ReplicatedStorage.Commun.Config)
local Interface = require(script.Parent.Interface)
local Liaison = require(script.Parent.Liaison)
local player = Players.LocalPlayer

local rafraichir: { () -> () } = {}
local ordre = 0
local function rangee(corps: Instance, contenu: string, fort: boolean, action: () -> ()): TextButton
	ordre += 1
	return Interface.bouton(corps, contenu, fort, action, { LayoutOrder = ordre, Size = UDim2.new(1, -10, 0, 48) })
end
local function sousTitre(corps: Instance, contenu: string): TextLabel
	ordre += 1
	return Interface.titre(corps, contenu, { LayoutOrder = ordre, Size = UDim2.new(1, -10, 0, 40), TextSize = 18 })
end

-- 1. Lots et boutique
local boutique = Interface.fenetre("Lots et boutique")
local enTete = sousTitre(boutique.corps, "")
table.insert(rafraichir, function()
	local n = player:GetAttribute("Tickets") or 0
	enTete.Text = `Lots à échanger (tu as {n} ticket{if n > 1 then "s" else ""})`
end)
for _, lot in Config.LOTS do
	local ligne = rangee(boutique.corps, "", false, function()
		local reponse = ReplicatedStorage.Reseau.Echange:InvokeServer(lot.cle)
		if reponse ~= "" then
			Interface.afficher(reponse)
		end
	end)
	table.insert(rafraichir, function()
		local etat = `{lot.prix} tickets`
		if player:GetAttribute("Lot_" .. lot.cle) then
			etat = if lot.genre ~= "accessoire"
				then "obtenu"
				elseif player:GetAttribute("Porte") == lot.cle then "ranger"
				else "mettre"
		end
		ligne.Text = `{lot.nom} : {etat}`
	end)
end

sousTitre(boutique.corps, "Boutique (Robux)")
local function vendre(article: any, genre: Enum.InfoType, demander: () -> (), cle: string?)
	local prix = article.robux
	local ligne = rangee(boutique.corps, "", true, function()
		if article.id == 0 then
			Interface.afficher("Bientôt disponible !")
		elseif not (cle and player:GetAttribute("Lot_" .. cle)) then
			demander()
		end
	end)
	local function ecrire()
		local etat = if article.id == 0 then "bientôt" else `{prix} Robux`
		if cle and player:GetAttribute("Lot_" .. cle) then
			etat = "obtenu"
		end
		ligne.Text = `{article.nom} : {etat}`
	end
	table.insert(rafraichir, ecrire)
	if article.id ~= 0 then -- Roblox adapte le prix au pays du joueur : on lui demande le vrai
		task.spawn(function()
			local ok, info = pcall(function()
				return MarketplaceService:GetProductInfoAsync(article.id, genre)
			end)
			if ok and info.PriceInRobux then
				prix = info.PriceInRobux
				ecrire()
			end
		end)
	end
end
for _, pass in Config.PASS do
	vendre(pass, Enum.InfoType.GamePass, function()
		MarketplaceService:PromptGamePassPurchase(player, pass.id)
	end, pass.cle)
end
for _, produit in Config.PRODUITS do
	vendre(produit, Enum.InfoType.Product, function()
		MarketplaceService:PromptProductPurchase(player, produit.id)
	end)
end
Workspace.Carte.Lots.Comptoir.Ouvrir.Triggered:Connect(boutique.ouvrir)

-- 2. Réglages, gardés par le serveur d'une partie à l'autre
local reglages = Interface.fenetre("Réglages")
local function regler(cle: string, valeur: boolean)
	player:SetAttribute(cle, valeur)
	Liaison.envoyer("Reglage", cle, valeur)
end
for _, r in {
	{ cle = "AnimReduites", nom = "Animations", non = "toutes", oui = "réduites" },
	{ cle = "SansMusique", nom = "Musique", non = "oui", oui = "non" },
	{ cle = "SansSons", nom = "Sons", non = "oui", oui = "non" },
	{ cle = "SansMegaphone", nom = "Entendre le mégaphone", non = "oui", oui = "non" },
} do
	local bouton = rangee(reglages.corps, "", false, function()
		regler(r.cle, not player:GetAttribute(r.cle))
	end)
	table.insert(rafraichir, function()
		bouton.Text = `{r.nom} : {if player:GetAttribute(r.cle) then r.oui else r.non}`
	end)
end
-- « Animations réduites » suit le réglage de Roblox au départ, puis le dernier choix du joueur.
if player:GetAttribute("AnimReduites") == nil then
	player:SetAttribute("AnimReduites", GuiService.ReducedMotionEnabled)
end
GuiService:GetPropertyChangedSignal("ReducedMotionEnabled"):Connect(function()
	regler("AnimReduites", GuiService.ReducedMotionEnabled)
end)

-- 3. Colonne de gauche
local solde = Interface.texte(Interface.menu, "", {
	LayoutOrder = 1,
	Size = UDim2.fromOffset(150, 52),
	TextSize = 16,
	BackgroundColor3 = Interface.couleur("nuit"),
	BackgroundTransparency = 0,
})
Interface.entourer(solde)
Interface.bouton(Interface.menu, "Lots et boutique", true, boutique.ouvrir, { LayoutOrder = 2, TextSize = 16 })
Interface.bouton(Interface.menu, "Réglages", false, reglages.ouvrir, { LayoutOrder = 3, TextSize = 16 })
table.insert(rafraichir, function()
	local pieces, tickets = player:GetAttribute("Pieces") or 0, player:GetAttribute("Tickets") or 0
	solde.Text = `{pieces} pièce{if pieces > 1 then "s" else ""}\n{tickets} ticket{if tickets > 1 then "s" else ""}`
end)

local function toutRafraichir()
	for _, f in rafraichir do
		f()
	end
end
player.AttributeChanged:Connect(toutRafraichir)
toutRafraichir()

return nil
