-- Achats en Robux : les passes (pour toujours) et les titres, traînées et auras, dont le modèle est choisi avant de payer.
-- Rien ici ne donne de pièces, de tickets ni d'essais, et rien n'est tiré au hasard.
local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Commun.Config)
local Regles = require(ReplicatedStorage.Commun.Lots)
local Joueurs = require(script.Parent.Joueurs)
local Lots = require(script.Parent.Lots)
local Noyau = require(script.Parent.Noyau)
local donnees = Noyau.donnees

-- Passes
MarketplaceService.PromptGamePassPurchaseFinished:Connect(function(player, passId, achete)
	if not achete then
		return
	end
	for _, pass in Config.PASS do
		-- On redemande à Roblox : un tricheur pourrait inventer ce message-ci.
		if pass.id == passId and passId ~= 0 and Joueurs.verifierPass(player, pass) then
			Noyau.notifier(player, `Merci ! {pass.nom} est à toi.`)
		end
	end
end)

-- Titres, traînées, auras. Le choix est enregistré avant d'ouvrir la fenêtre de Roblox : le reçu peut arriver plus tard, sur un autre serveur.
-- Un seul choix est gardé par sorte : payé (« paye » : à quelle heure) mais pas encore reçu, un autre choix prendrait sa place. On fait donc attendre.
-- shortcut: 20 s au plus, un reçu encore plus lent peut donner le choix suivant, garder une file de choix si ça arrive.
local achats: { [Player]: { lot: string, paye: number? } } = {}
MarketplaceService.PromptProductPurchaseFinished:Connect(function(userId, _, achete)
	local achat = achats[Players:GetPlayerByUserId(userId) :: Player]
	if achat and achete then
		achat.paye = os.clock()
	end
end)
Players.PlayerRemoving:Connect(function(player)
	achats[player] = nil
end)

Noyau.ecouter("Acheter", function(player, lot)
	local d, sorte = donnees[player], Regles.sorte(lot)
	if not d or not sorte or Noyau.possede(player, lot) or Noyau.tropVite(player, "acheter", 1) then
		return
	end
	local achat = achats[player]
	if achat and achat.paye and os.clock() - achat.paye < 20 and not Noyau.possede(player, achat.lot) then
		Noyau.notifier(player, "Ton achat arrive. Un instant !")
		return
	end
	for _, produit in Config.PRODUITS do
		if produit.cle == sorte.cle and produit.id ~= 0 then
			d.choix = d.choix or {}
			d.choix[sorte.cle] = lot
			achats[player] = { lot = lot }
			if Joueurs.sauver(player) then
				MarketplaceService:PromptProductPurchase(player, produit.id)
			else
				Noyau.notifier(player, "La boutique ne répond pas. Réessaie dans un instant.")
			end
		end
	end
end)

-- Le modèle payé : celui qu'il a choisi, sinon le premier qui lui manque. Jamais au hasard.
-- Plus rien dans cette sorte : le premier d'une autre, la plus chère d'abord. Vide s'il a vraiment tout.
local function modelePaye(player: Player, sorte: string): string?
	local choix = (donnees[player] :: Noyau.Donnees).choix
	local lot = choix and choix[sorte]
	if lot and not Noyau.possede(player, lot) then
		return lot
	end
	for _, s in { sorte, "Aura", "Trainee", "Titre" } do
		for _, l in Regles.TOUS do
			if (Regles.sorte(l) :: Regles.Sorte).cle == s and not Noyau.possede(player, l) then
				return l
			end
		end
	end
	return nil
end

MarketplaceService.ProcessReceipt = function(recu)
	-- Roblox redemandera, mais seulement à son prochain achat ou à sa prochaine visite. Il ne rend jamais les Robux tout seul.
	local PLUS_TARD = Enum.ProductPurchaseDecision.NotProcessedYet
	local player = Players:GetPlayerByUserId(recu.PlayerId)
	-- L'achat peut arriver avant la sauvegarde (en entrant dans le jeu) : on attend ses données, le temps qu'il faut.
	while player and player.Parent and not donnees[player] do
		task.wait(0.2)
	end
	local d = player and donnees[player]
	if not player or not d then
		return PLUS_TARD
	end
	if not table.find(d.recus, recu.PurchaseId) then
		local vendu, lot = nil, nil
		for _, produit in Config.PRODUITS do
			if produit.id == recu.ProductId and produit.id ~= 0 then
				vendu, lot = produit, modelePaye(player, produit.cle)
			end
		end
		if not vendu then
			return PLUS_TARD
		elseif not lot then
			Noyau.notifier(player, "Tu as déjà tous les modèles. Ton achat est gardé : tu auras le prochain qui sortira.")
			return PLUS_TARD
		end
		table.insert(d.recus, recu.PurchaseId)
		if #d.recus > 50 then
			table.remove(d.recus, 1)
		end
		Lots.ajouter(player, lot, "robux")
		local nom, sorte = Regles.nom(lot), Regles.sorte(lot) :: Regles.Sorte
		Noyau.notifier(player, if sorte.cle == vendu.cle
			then `Merci ! « {nom} » est à toi.`
			else `Merci ! Tu as déjà tout dans « {vendu.nom} ». À la place : {sorte.nom} « {nom} ».`)
	end
	-- Confirmé seulement si c'est bien enregistré. Sinon Roblox redemande, et le reçu déjà noté évite de donner deux fois.
	return if Joueurs.sauver(player) then Enum.ProductPurchaseDecision.PurchaseGranted else PLUS_TARD
end

return nil
