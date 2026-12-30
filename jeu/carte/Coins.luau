-- Coins détente : une herbe plus claire, des coussins en cercle tournés vers le milieu, une lumière douce. Tout reste ouvert et visible.
-- Pour ajouter un coin : une ligne dans COINS, et un sentier dans chemins.luau. Laisse 60 studs entre deux milieux, sinon les conversations se mélangent.
local O = require("./outils")
local CFrame, V, A = O.CFrame, O.V, O.A
local pose = O.pose
local coins = O.lieu("Coins")
local HERBE, HERBE_MOYENNE, HERBE_CLAIRE = O.hex("4DB389"), O.hex("43A67E"), O.hex("5FDCA4")
local BORD = O.hex("3C9E78") -- entre l'herbe du coin et celle de la carte : on passe de l'une à l'autre en douceur
local LUEUR = O.hex("FFD9A8")

-- x, z : le milieu. angle : vers où le cercle est ouvert, en degrés (0 : vers la grande roue).
-- cercle : du milieu aux coussins. herbe : rayon de la nappe. poteaux : du milieu à ceux des fils de lumière.
-- lucioles : combien (elles ne montent pas à 3 studs).
local COINS = {
	{ nom = "GrandeRonde", x = 0, z = 112, angle = 0, places = 6, cercle = 6.2, herbe = 22, lumiere = "guirlande", poteaux = 14, lucioles = 6 },
	{ nom = "Balcon", x = -51.5, z = -95.5, angle = -115, places = 4, cercle = 5, herbe = 15, lucioles = 8 }, -- au pied de la grande roue
	{ nom = "Lanterne", x = 116.3, z = -35.5, angle = 120, places = 3, cercle = 4.7, herbe = 10.5, lumiere = "lanterne" },
	{ nom = "Lampions", x = 113, z = 30, angle = 43.8, places = 3, cercle = 4.7, herbe = 12, lumiere = "lampions", poteaux = 7 },
	{ nom = "Lucioles", x = 50, z = -94, angle = 90, places = 2, cercle = 3.2, herbe = 10, lucioles = 8 }, -- de l'autre côté de la roue
}

-- Un point de l'herbe : « tour » de 0 à 1 autour du milieu (0 : au fond, 0,5 : l'entrée), « rayon » en studs. Son avant regarde le milieu.
local function autour(c: any, tour: number, rayon: number, y: number?): any
	return c.cadre * A(0, tour * 2 * math.pi, 0) * CFrame.new(0, y or 0, rayon)
end
-- Le i-ème nombre d'une suite bien étalée entre 0 et 1 : semer « au hasard » sans jamais faire de paquet.
local function etale(i: number, pas: number): number
	return i * pas % 1
end

local function coussin(c: any, i: number, cadre: any)
	local nom = "Coussin" .. i
	local modele, couleur = O.modele(nom, c.lieu), O.couleur(i - 1)
	pose("Coussin", `Coins/{c.nom}/{nom}`, cadre, couleur)
	O.cyl(modele, 3.4, 1.5, cadre * CFrame.new(0, 0.75, 0), couleur, { fantome = true })
	-- Roblox tient un joueur assis 1,5 stud au-dessus du haut du siège : ici, posé sur le coussin écrasé (1,5 x 0,72 = 1,08).
	local siege = O.siegeLibre(modele, V(2.4, 1, 2.4), cadre * CFrame.new(0, 0.5, 0))
	O.invite(siege, "Asseoir", "S'asseoir", "Coussin").MaxActivationDistance = 5 -- assis, on ne voit pas celles des voisins
end

-- Des poteaux derrière les passages, jamais derrière un joueur assis : sa caméra ne voit pas de poteau.
local function guirlande(c: any, modele: string)
	local avant = nil
	for i = 1, c.places - 1 do
		local pied = autour(c, (i - c.places / 2) * c.pas, c.poteaux)
		pose("Poteau", c.chemin, pied)
		O.cyl(c.lieu, 0.5, 8.5, pied * CFrame.new(0, 4.25, 0), O.VIOLET)
		local haut = (pied * CFrame.new(0, 8.3, 0)).Position
		if avant then
			pose(modele, c.chemin, O.viser(avant, haut), nil, (haut - avant).Magnitude / 12)
			O.guirlande(c.lieu, avant, haut, 6, 1.2)
		end
		avant = haut
	end
	return 6
end
-- Chacune dessine son décor et rend la hauteur de la lumière, au-dessus du milieu.
local LUMIERES = {
	guirlande = function(c)
		return guirlande(c, "GuirlandeCoin")
	end,
	lampions = function(c)
		return guirlande(c, "Lampions")
	end,
	lanterne = function(c)
		pose("Lanterne", c.chemin, c.cadre)
		O.cyl(c.lieu, 1.4, 1.6, c.cadre * CFrame.new(0, 0.8, 0), O.CHAUD, { neon = true })
		return 2.5
	end,
}

for rang, c in COINS :: { any } do
	c.lieu, c.chemin = O.modele(c.nom, coins), "Coins/" .. c.nom
	c.pas = if c.places == 2 then 1 / 2 else 1 / (c.places + 1) -- une place vide fait l'entrée ; à deux, on est face à face
	-- 1. L'herbe, presque à plat : le sentier passe par-dessus. Le modèle fait 10 studs de rayon.
	local y, sol = 0.005 * c.herbe, CFrame.new(c.x, 0, c.z) * A(0, math.rad(c.angle), 0)
	c.cadre = sol * CFrame.new(0, y, 0)
	for _, h in { { "Herbe", HERBE }, { "HerbeTaches", HERBE_MOYENNE }, { "HerbeBord", BORD } } do
		pose(h[1], c.chemin, sol, h[2], c.herbe / 10)
	end
	O.cyl(c.lieu, c.herbe * 1.8, y, sol * CFrame.new(0, y / 2, 0), HERBE, { nom = "Herbe", ombre = false })
	for i = 0, 8 do
		O.cyl(c.lieu, c.herbe * 0.66, y / 2, autour(c, i / 9, c.herbe * 0.67, -y * 0.75), BORD, { nom = "Herbe", fantome = true, ombre = false })
	end

	-- 2. Les coussins
	for i = 1, c.places do
		coussin(c, i, autour(c, (i - (c.places + 1) / 2) * c.pas, c.cercle))
	end

	-- 3. Touffes et fleurs, derrière les coussins et jamais devant l'entrée. Une fleur sur trois plantes.
	local flore, bout = O.modele("Flore", c.lieu), math.min(c.herbe, 15) -- plus loin, on toucherait la clôture
	for n = 1, math.round(bout * 1.1) do
		local i = n + rang * 7 -- d'autres places et d'autres couleurs dans chaque coin
		local rayon = c.cercle + 2.4 + etale(i, 0.7549) * (bout - c.cercle - 3.6)
		local pied = autour(c, (etale(i, 0.618) - 0.5) * 0.8, rayon) * A(0, i, 0)
		if i % 3 == 0 then
			local couleur = if i % 5 == 0 then O.BLANC else O.couleur(i // 3)
			pose("Tiges", c.chemin .. "/Flore", pied, HERBE_CLAIRE)
			pose("Petales", c.chemin .. "/Flore", pied, couleur)
			O.cyl(flore, 0.15, 1, pied * CFrame.new(0, 0.5, 0), HERBE_CLAIRE, { fantome = true })
			O.boule(flore, 0.7, pied * CFrame.new(0, 1.1, 0), couleur, { fantome = true })
		else
			pose("Touffe", c.chemin .. "/Flore", pied, if i % 2 == 0 then HERBE_MOYENNE else HERBE_CLAIRE, 0.8 + etale(i, 0.37) * 0.5)
			O.P(flore, V(0.7, 0.9, 0.3), pied * CFrame.new(0, 0.45, 0), HERBE_CLAIRE, { classe = "WedgePart", fantome = true })
		end
	end

	-- 4. La lumière : une seule par coin, sans ombre. Les lucioles sont des points brillants, qui bougent sur l'appareil des joueurs.
	local hauteur = if c.lumiere then LUMIERES[c.lumiere](c) else 2
	local lueur = O.P(c.lieu, V(1, 1, 1), c.cadre * CFrame.new(0, hauteur, 0), LUEUR, { nom = "Lueur", trans = 1, fantome = true })
	O.lumiere(lueur, LUEUR, c.cercle * 2 + 14, if c.lumiere then 1 else 0.7)
	local lucioles = O.modele("Lucioles", c.lieu)
	for i = 1, c.lucioles or 0 do
		local place = autour(c, etale(i, 0.618), bout * (0.3 + 0.55 * etale(i, 0.7549)), 1 + 1.4 * etale(i, 0.37))
		pose("Luciole", c.chemin .. "/Lucioles", place)
		O.ampoule(lucioles, 0.35, place, O.JAUNE)
	end
end

return nil
