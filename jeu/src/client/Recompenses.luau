-- « Mes récompenses » : les lots qu'on a, à mettre ou à ranger ; ceux qui manquent, en silhouette ; et la vitesse et le saut à débloquer.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Commun.Config)
local Lots = require(ReplicatedStorage.Commun.Lots)
local Interface = require(script.Parent.Interface)
local Liaison = require(script.Parent.Liaison)
local Vignette = require(script.Parent.Vignette)
local player = Players.LocalPlayer

local Recompenses = {}
local fenetre = Interface.fenetre("Mes récompenses")
local rafraichir: { () -> () } = {}

local function lire(cle: string): number
	return player:GetAttribute(cle) or 0
end
local function pluriel(n: number, mot: string): string
	return `{n} {mot}{if n > 1 then "s" else ""}`
end

local function construire()
	local soldes = Interface.texte(fenetre.corps, "", { LayoutOrder = 1, Size = UDim2.new(1, -10, 0, 26), TextColor3 = Interface.couleur("jaune") })
	table.insert(rafraichir, function()
		soldes.Text = `{pluriel(lire("Tickets"), "ticket")} · {pluriel(lire("Pieces"), "pièce")}`
	end)

	-- La vitesse et le super saut, gratuits après quelques minutes de jeu
	local avance = Interface.texte(fenetre.corps, "", { LayoutOrder = 2, Size = UDim2.new(1, -10, 0, 44), TextSize = 15 })
	local rail = Interface.creer("Frame", fenetre.corps, {
		LayoutOrder = 3,
		Size = UDim2.new(1, -30, 0, 14),
		BackgroundColor3 = Interface.couleur("doux"),
		BorderSizePixel = 0,
	})
	local barre = Interface.creer("Frame", rail, { BackgroundColor3 = Interface.couleur("cyan"), BorderSizePixel = 0 })
	for _, cadre in { rail, barre } do
		Interface.creer("UICorner", cadre, { CornerRadius = UDim.new(0.5, 0) })
	end
	table.insert(rafraichir, function()
		local minutes = lire("Actif")
		local reste = Config.MINUTES_AVANTAGES - minutes
		barre.Size = UDim2.fromScale(math.max(minutes / Config.MINUTES_AVANTAGES, 0.03), 1)
		rail.Visible = reste > 0
		avance.Text = if reste > 0
			then `Vitesse et super saut : encore {pluriel(reste, "minute")} de jeu, et ils sont à toi pour toujours.`
			else "Vitesse et super saut : à toi pour toujours. Tu peux les couper dans « Réglages »."
	end)

	local uniques = Vignette.grille(fenetre.corps, 100) -- Fly, VIP et ??? : un seul modèle chacun, ensemble à la fin
	for rang, sorte in Config.SORTES do
		local modeles = Config.MODELES[sorte.cle] ~= nil
		local titre = modeles and Interface.titre(fenetre.corps, "", { LayoutOrder = rang * 10, Size = UDim2.new(1, -10, 0, 36), TextSize = 18 })
		local grille = if modeles then Vignette.grille(fenetre.corps, rang * 10 + 1) else uniques
		local cases = {}
		for place, lot in Lots.TOUS do
			if (Lots.sorte(lot) :: Lots.Sorte).cle == sorte.cle then
				cases[lot] = Vignette.creer(grille, lot, function()
					if not player:GetAttribute(Lots.attribut(lot)) then
						return
					elseif modeles then
						Liaison.envoyer("Porter", lot)
					elseif lot == "VIP" then
						Liaison.envoyer("Reglage", "SansBadge", not player:GetAttribute("SansBadge"))
					elseif lot == "Secret" then
						fenetre.fermer() -- pour voir le ciel
						Liaison.envoyer("Eclipse")
					end
				end)
				cases[lot].bouton.LayoutOrder = place
			end
		end
		table.insert(rafraichir, function()
			local n, total = 0, 0
			for lot, case in cases do
				local obtenu = player:GetAttribute(Lots.attribut(lot)) == true
				local porte = if lot == "VIP" then obtenu and not player:GetAttribute("SansBadge") else player:GetAttribute(sorte.cle) == lot
				total += 1
				n += if obtenu then 1 else 0
				case.montrer(obtenu, if not obtenu then "" elseif lot == "Secret" then "Lancer" elseif lot == "Fly" then "Obtenu" elseif porte then "Ranger" else "Mettre", porte)
			end
			if titre then
				titre.Text = `{sorte.nom} : {n} sur {total}`
			end
		end)
	end
end

local function toutRafraichir()
	if fenetre.ouverte() then
		for _, f in rafraichir do
			f()
		end
	end
end
player.AttributeChanged:Connect(toutRafraichir)

function Recompenses.ouvrir()
	if #rafraichir == 0 then
		construire() -- à la première ouverture seulement : beaucoup de joueurs ne l'ouvriront jamais
	end
	fenetre.ouvrir()
	toutRafraichir()
end

return Recompenses
