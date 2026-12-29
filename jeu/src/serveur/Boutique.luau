-- Comptoir des lots (tickets) et achats en Robux.
local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Commun.Config)
local Joueurs = require(script.Parent.Joueurs)
local Noyau = require(script.Parent.Noyau)
local donnees = Noyau.donnees

-- Comptoir des lots
ReplicatedStorage.Reseau.Echange.OnServerInvoke = function(player: Player, cle: any): string
	local d = donnees[player]
	if not d or type(cle) ~= "string" then
		return "Réessaie dans un instant."
	end
	for _, lot in Config.LOTS do
		if lot.cle == cle then
			if lot.genre == "accessoire" and d.lots[cle] then
				d.porte = if d.porte == cle then "" else cle
				Noyau.publier(player)
				Joueurs.appliquer(player)
				return if d.porte == cle then "C'est mis !" else "C'est rangé."
			end
			if lot.genre ~= "pieces" and Noyau.possede(player, cle) then
				return "Tu l'as déjà."
			end
			if d.tickets < lot.prix then
				return `Il te manque {lot.prix - d.tickets} tickets.`
			end
			d.tickets -= lot.prix
			if lot.genre == "pieces" then
				d.pieces += lot.pieces or 0
			else
				d.lots[cle] = true
				if lot.genre == "accessoire" then
					d.porte = cle
				end
			end
			Noyau.publier(player)
			Joueurs.appliquer(player)
			return `Gagné : {lot.nom} !`
		end
	end
	return "Lot inconnu."
end

-- Achats en Robux
MarketplaceService.PromptGamePassPurchaseFinished:Connect(function(player, passId, achete)
	if not achete then
		return
	end
	for _, pass in Config.PASS do
		if pass.id == passId and passId ~= 0 then
			player:SetAttribute("Pass_" .. pass.cle, true)
			Noyau.publier(player)
			Joueurs.appliquer(player)
			Noyau.notifier(player, `Merci ! {pass.nom} est activé.`)
		end
	end
end)

MarketplaceService.ProcessReceipt = function(recu)
	local player = Players:GetPlayerByUserId(recu.PlayerId)
	local d = player and donnees[player]
	if not player or not d then
		return Enum.ProductPurchaseDecision.NotProcessedYet
	end
	if table.find(d.recus, recu.PurchaseId) then
		-- Déjà crédité : on confirme seulement si c'est bien enregistré.
		return if Joueurs.sauver(player)
			then Enum.ProductPurchaseDecision.PurchaseGranted
			else Enum.ProductPurchaseDecision.NotProcessedYet
	end
	for _, produit in Config.PRODUITS do
		if produit.id == recu.ProductId and produit.id ~= 0 then
			d.pieces += produit.pieces
			table.insert(d.recus, recu.PurchaseId)
			if #d.recus > 50 then
				table.remove(d.recus, 1)
			end
			Noyau.publier(player)
			Noyau.notifier(player, `Merci ! +{produit.pieces} pièces.`)
			return if Joueurs.sauver(player)
				then Enum.ProductPurchaseDecision.PurchaseGranted
				else Enum.ProductPurchaseDecision.NotProcessedYet
		end
	end
	return Enum.ProductPurchaseDecision.NotProcessedYet
end

return nil
