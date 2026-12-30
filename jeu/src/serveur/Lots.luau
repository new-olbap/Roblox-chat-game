-- Les lots de chaque joueur : essais de la machine à pince, ce qu'il a, ce qu'il porte.
-- Le lot est tiré et enregistré au moment du paiement : partir ou perdre la connexion ne fait rien perdre et ne donne rien deux fois.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Commun.Config)
local Regles = require(ReplicatedStorage.Commun.Lots)
local Joueurs = require(script.Parent.Joueurs)
local Noyau = require(script.Parent.Noyau)
local donnees = Noyau.donnees
local hasard = Random.new()

local Lots = {}
export type Resultat = { lot: string, rendu: number? } -- le lot tiré, et les tickets rendus s'il l'avait déjà

-- « origine » est gardée pour savoir ce qui a été payé. Elle ne change rien dans le jeu.
function Lots.ajouter(player: Player, lot: string, origine: "jeu" | "robux")
	local d = donnees[player] :: Noyau.Donnees
	d.lots[lot] = d.lots[lot] or origine
	local sorte = (Regles.sorte(lot) :: Regles.Sorte).cle
	if Config.MODELES[sorte] and not d.porte[sorte] then
		d.porte[sorte] = lot -- le premier de sa sorte se met tout seul ; après, le joueur choisit
	end
	Noyau.publier(player)
end

-- Prend le prix et tire le lot. Vrai si l'essai commence. « avec » : « tickets » ou « pieces », les chances sont les mêmes.
function Lots.essayer(player: Player, avec: any): boolean
	local d = donnees[player]
	if not d or d.attente or (avec ~= "tickets" and avec ~= "pieces") then
		return false
	end
	local manque = Config.ESSAI[avec] - (d :: any)[avec]
	if manque > 0 then
		Noyau.notifier(player, `Il te manque {manque} {if avec == "tickets" then "ticket" else "pièce"}{if manque > 1 then "s" else ""}.`)
		return false
	end
	d.attente = Regles.tirer(hasard) -- avant de payer : si les chances de Config ne font pas 100, l'erreur arrive sans rien prendre
	;(d :: any)[avec] -= Config.ESSAI[avec]
	Noyau.publier(player)
	task.spawn(Joueurs.sauver, player)
	return true
end

-- Ouvre la boule : donne le lot tiré par « essayer ». Vide s'il n'y en a pas.
function Lots.ouvrir(player: Player): Resultat?
	local d = donnees[player]
	local lot = d and d.attente
	if not d or not lot then
		return nil
	end
	d.attente = nil
	local resultat: Resultat = { lot = lot }
	if Noyau.possede(player, lot) then -- gagné ou acheté, c'est pareil ; un VIP a déjà le Fly
		resultat.rendu = Config.ESSAI.rendu
		Noyau.gagner(player, 0, Config.ESSAI.rendu)
	else
		Lots.ajouter(player, lot, "jeu")
		Joueurs.appliquer(player)
	end
	task.spawn(Joueurs.sauver, player)
	return resultat
end

-- Ce que dit le jeu quand la boule s'ouvre.
function Lots.phrase(r: Resultat): string
	local sorte = Regles.sorte(r.lot) :: Regles.Sorte
	local nom = if r.lot == "Secret" then Config.SECRET.nom else Regles.nom(r.lot)
	local complet = if Config.MODELES[sorte.cle] then `{sorte.nom} « {nom} »` else nom
	return if r.rendu then `{complet} : tu l'as déjà. +{r.rendu} tickets` else `Gagné : {complet} !`
end

-- Mettre ou ranger un titre, une traînée ou une aura. Un seul de chaque sorte à la fois.
Noyau.ecouter("Porter", function(player, lot)
	local d, sorte = donnees[player], Regles.sorte(lot)
	if d and sorte and Config.MODELES[sorte.cle] and Noyau.possede(player, lot) and not Noyau.tropVite(player, "porter", 0.2) then
		d.porte[sorte.cle] = if d.porte[sorte.cle] == lot then "" else lot
		Noyau.publier(player)
	end
end)

-- Parti avant d'ouvrir sa boule : le lot l'attendait. D'abord ses passes : sinon, un VIP payé recevrait un Fly qu'il a déjà, et pas ses tickets.
Joueurs.arrive(function(player)
	local d = donnees[player] :: Noyau.Donnees
	local boule = d.attente
	for _, pass in if boule then Config.PASS else {} do
		if pass.id ~= 0 then
			Joueurs.verifierPass(player, pass)
		end
	end
	local r = d.attente == boule and Lots.ouvrir(player) -- Roblox a pu tarder : la sienne est peut-être déjà ouverte, et une autre payée
	if r then
		Noyau.notifier(player, `La machine t'avait gardé une boule. {Lots.phrase(r)}`)
	end
end)

return Lots
