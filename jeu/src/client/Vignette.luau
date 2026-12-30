-- Une case de lot : son dessin et son nom. Sert à « Mes récompenses » et à la boutique. Pas d'image : tout est fait de cadres arrondis.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Commun.Config)
local Lots = require(ReplicatedStorage.Commun.Lots)
local Interface = require(script.Parent.Interface)
local creer = Interface.creer

local SILHOUETTE, NOM_ETEINT = "7469B5", "8C82C4"

local Vignette = {}
Vignette.TAILLE = UDim2.new(1 / 3, -6, 0, 116) -- trois par ligne

-- Chaque dessin tient dans 60 × 44 pixels autour du milieu. « c(i) » : la couleur numéro i du modèle, ou celle de la silhouette ; c(0) : le fond de la case.
type Couleur = (number) -> Color3
local function forme(parent: Instance, x: number, y: number, l: number, h: number, couleur: Color3, coin: number?, angle: number?): Frame
	local f = creer("Frame", parent, {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.new(0.5, x, 0.5, y),
		Size = UDim2.fromOffset(l, h),
		Rotation = angle or 0,
		BackgroundColor3 = couleur,
		BorderSizePixel = 0,
	})
	if coin ~= 0 then
		creer("UICorner", f, { CornerRadius = UDim.new(coin or 0.5, 0) })
	end
	return f
end
local function anneau(parent: Instance, x: number, y: number, taille: number, trait: number, couleur: Color3): Frame
	local f = forme(parent, x, y, taille, taille, couleur)
	f.BackgroundTransparency = 1
	creer("UIStroke", f, { Color = couleur, Thickness = trait })
	return f
end
local function etoile(parent: Instance, x: number, y: number, taille: number, couleur: Color3)
	forme(parent, x, y, taille, taille, couleur, 0.15)
	forme(parent, x, y, taille, taille, couleur, 0.15, 45)
end
-- Autour d'un cercle, comme une aura vue du dessus.
local function autour(nombre: number, rayon: number, f: (number, number, number) -> ())
	for i = 1, nombre do
		local a = i / nombre * 2 * math.pi
		f(i, math.cos(a) * rayon, math.sin(a) * rayon)
	end
end
local DESSINS: { [string]: (Instance, Couleur) -> () } = {
	["Trainee/Etoiles"] = function(p, c)
		etoile(p, -20, 9, 7, c(2))
		etoile(p, 0, -2, 10, c(1))
		etoile(p, 20, -8, 14, c(1))
	end,
	["Trainee/Bulles"] = function(p, c)
		anneau(p, -21, 8, 9, 2, c(2))
		anneau(p, -2, -3, 14, 2, c(1))
		anneau(p, 19, 3, 20, 2, c(2))
	end,
	["Trainee/Petales"] = function(p, c)
		forme(p, -20, 8, 12, 7, c(2), nil, 20)
		forme(p, -2, -4, 16, 9, c(1), nil, -35)
		forme(p, 19, 2, 20, 11, c(1), nil, 30)
	end,
	["Trainee/Confettis"] = function(p, c)
		for i, l in { { -23, 6, 25 }, { -10, -8, -20 }, { 2, 8, 50 }, { 13, -6, 10 }, { 24, 7, -40 } } do
			forme(p, l[1], l[2], 11, 6, c(i), 0.2, l[3])
		end
	end,
	["Trainee/Lucioles"] = function(p, c)
		for i, l in { { -20, 7, 5 }, { -1, -7, 7 }, { 20, 4, 9 } } do
			forme(p, l[1], l[2], l[3] * 2.4, l[3] * 2.4, c(i)).BackgroundTransparency = 0.75
			forme(p, l[1], l[2], l[3], l[3], c(i))
		end
	end,
	["Trainee/Nuages"] = function(p, c)
		forme(p, -9, 4, 20, 20, c(2))
		forme(p, 10, 3, 22, 22, c(2))
		forme(p, 0, -4, 24, 24, c(1))
		forme(p, 0, 10, 46, 13, c(1))
	end,
	["Aura/Doree"] = function(p, c)
		anneau(p, 0, 0, 36, 4, c(1))
		autour(4, 18, function(_, x, y)
			forme(p, x, y, 8, 8, c(2))
		end)
	end,
	["Aura/Lune"] = function(p, c)
		anneau(p, 0, 0, 38, 2, c(1))
		forme(p, 0, 0, 24, 24, c(2))
		forme(p, 6, -3, 20, 20, c(0)) -- la partie cachée de la lune : la couleur de la case
	end,
	["Aura/ArcEnCiel"] = function(p, c)
		for i = 1, 5 do
			anneau(p, 0, 0, 44 - i * 7, 3, c(i))
		end
	end,
	["Aura/Fleurs"] = function(p, c)
		anneau(p, 0, 0, 32, 2, c(3))
		autour(6, 17, function(i, x, y)
			forme(p, x, y, 12, 12, c(1 + i % 2))
			forme(p, x, y, 4, 4, c(2 - i % 2))
		end)
	end,
	["Aura/Constellation"] = function(p, c)
		local points = { { -22, 8 }, { -8, -10 }, { 6, 4 }, { 22, -9 } }
		for i = 2, #points do
			local a, b = points[i - 1], points[i]
			local dx, dy = b[1] - a[1], b[2] - a[2]
			forme(p, (a[1] + b[1]) / 2, (a[2] + b[2]) / 2, math.sqrt(dx * dx + dy * dy), 2, c(2), 0, math.deg(math.atan2(dy, dx)))
		end
		for _, l in points do
			etoile(p, l[1], l[2], 8, c(1))
		end
	end,
	Fly = function(p, c)
		for _, cote in { -1, 1 } do
			for i = 1, 3 do
				forme(p, cote * (6 + i * 6), 8 - i * 6, 20, 9, c(i), nil, -cote * (18 + i * 12))
			end
		end
		forme(p, 0, 6, 12, 12, c(1))
	end,
	VIP = function(p, c)
		for i = -1, 1 do
			forme(p, i * 13, -4 - (1 - math.abs(i)) * 5, 13, 13, c(1), 0.1, 45)
			forme(p, i * 17, -13 - (1 - math.abs(i)) * 6, 7, 7, c(2))
		end
		forme(p, 0, 10, 44, 16, c(1), 0.2)
	end,
}
local COULEURS = { Fly = { "B57BFF", "D3B0FF", "EBDCFF" }, VIP = { "E9B44C", "FFE3A3" } }

local modeles: { [string]: any } = {}
for sorte, liste in Config.MODELES do
	for _, m in liste do
		modeles[`{sorte}/{m.cle}`] = m
	end
end

export type Case = { bouton: TextButton, montrer: (obtenu: boolean, etat: string, choisi: boolean) -> () }

-- « montrer » dit si le lot est à soi (sinon : sa silhouette), ce qui est écrit dessous, et s'il est entouré.
function Vignette.creer(parent: Instance, lot: string, action: () -> ()): Case
	local dessin = DESSINS[lot]
	local haut = if dessin then 52 else 8 -- un titre n'a pas de dessin : ses mots suffisent
	local bouton = Interface.bouton(parent, "", false, action, { Name = lot })
	local nom = Interface.texte(bouton, "", { Position = UDim2.fromOffset(5, haut), Size = UDim2.new(1, -10, 1, -haut - 24), TextSize = 15 })
	local bas = Interface.texte(bouton, "", { Position = UDim2.new(0, 5, 1, -25), Size = UDim2.new(1, -10, 0, 20), TextSize = 15 })
	local bord = bouton:FindFirstChildOfClass("UIStroke") :: UIStroke
	local zone: Frame? = nil
	local avant: boolean? = nil

	local function dessiner(obtenu: boolean)
		if zone then
			zone:Destroy()
		end
		local liste = COULEURS[lot] or modeles[lot].couleurs
		zone = creer("Frame", bouton, {
			AnchorPoint = Vector2.new(0.5, 0),
			Position = UDim2.new(0.5, 0, 0, 8),
			Size = UDim2.fromOffset(60, 44),
			BackgroundTransparency = 1,
		})
		dessin(zone :: Frame, function(i)
			if i == 0 then
				return bouton.BackgroundColor3
			end
			return Color3.fromHex(if obtenu then liste[(i - 1) % #liste + 1] else SILHOUETTE)
		end)
	end

	local function montrer(obtenu: boolean, etat: string, choisi: boolean)
		if dessin and obtenu ~= avant then
			dessiner(obtenu)
		end
		avant = obtenu
		nom.Text = if lot == "Secret" and obtenu then Config.SECRET.nom else Lots.nom(lot)
		nom.TextColor3 = if obtenu then Interface.couleur("texte") else Color3.fromHex(NOM_ETEINT)
		bas.Text = etat
		bas.TextColor3 = Interface.couleur(if choisi then "jaune" else "cyan")
		bord.Color = Interface.couleur(if choisi then "jaune" else "doux")
		bord.Thickness = if choisi then 4 else 2
	end
	return { bouton = bouton, montrer = montrer }
end

-- Le dessin d'un lot, en couleurs, au milieu d'un bouton.
function Vignette.dessiner(bouton: Instance, lot: string)
	local liste = COULEURS[lot] or modeles[lot].couleurs
	DESSINS[lot](bouton, function(i)
		return Color3.fromHex(liste[(i - 1) % #liste + 1])
	end)
end

-- Le petit sac de la boutique, posé sur un bouton.
function Vignette.sac(bouton: Instance)
	forme(bouton, 0, 0, 28, 30, Interface.couleur("texte"), 0.2)
	local bas = forme(bouton, 0, -4, 20, 12, Interface.couleur("nuit"), 0) -- on n'y voit que le bas de l'anse, un « U »
	bas.BackgroundTransparency, bas.ClipsDescendants = 1, true
	anneau(bas, 0, -6, 13, 3, Interface.couleur("nuit"))
end

-- Une grille de cases, dans une fenêtre.
function Vignette.grille(parent: Instance, ordre: number): Frame
	local grille = creer("Frame", parent, {
		LayoutOrder = ordre,
		Size = UDim2.new(1, -10, 0, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		BackgroundTransparency = 1,
	})
	creer("UIGridLayout", grille, {
		CellSize = Vignette.TAILLE,
		CellPadding = UDim2.fromOffset(8, 8),
		SortOrder = Enum.SortOrder.LayoutOrder,
		HorizontalAlignment = Enum.HorizontalAlignment.Center,
	})
	return grille
end

return Vignette
