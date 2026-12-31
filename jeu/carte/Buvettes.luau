-- Quatre buvettes entre les pôles : un comptoir, deux places pour cuisiner, et les gourmandises qu'on tient en main.
local rbx = require("@lune/roblox")
local O = require("./outils")
local Buvettes = require("../src/commun/Buvettes")
local PLATS = Buvettes.PLATS :: any
local CFrame, V, A = O.CFrame, O.V, O.A
local P, pose = O.P, O.pose
local CREME, DORE, BOIS, NOIR = O.hex("FFE9C7"), O.DORE, O.hex("A8623A"), O.hex("121833")
local FANTOME = { fantome = true }
local HAUT = 3.95 -- le dessus du comptoir

-- 1. Les gourmandises : des objets à tenir (Tool). L'origine est là où la main serre. Chaque bloc : { taille, place, couleur, forme?, nom? }
local BLOCS = {
	Barbapapa = { { V(0.2, 1.3, 0.2), V(0, 0.1, 0), O.BLANC }, { V(1.5, 1.5, 1.5), V(0, 1.4, 0), O.ROUGE, "Ball" } },
	Popcorn = { { V(1.1, 1.2, 1.1), V(0, 0.1, -0.6), O.ROUGE }, { V(1, 0.4, 1), V(0, 0.9, -0.6), CREME } },
	Crepe = { { V(1.3, 1.5, 0.25), V(0, 0.7, 0), DORE }, { V(0.7, 0.9, 0.35), V(0, 0, 0), O.CANARD } },
	Gaufre = { { V(1.2, 1.5, 0.3), V(0, 0.7, 0), BOIS }, { V(1.25, 0.7, 0.4), V(0, 0, 0), O.GRENAT } },
	Guimauve = { -- deux pièces ont le nom de celles du modèle : serveur/Feu.luau les colore et les éteint, avec ou sans modèles
		{ V(0.16, 3.4, 0.16), V(0, -0.5, 0), BOIS },
		{ V(0.8, 0.95, 0.8), V(0, 1.5, 0), O.BLANC, "Block", "Guimauve__Var" },
		{ V(1, 1, 1), V(0, 1.5, 0.7), O.hex("FF7A2F"), "Ball", "Guimauve__BraiseN" },
	},
}
local MAISON = { -- en plus, sur la version décorée : chantilly, fraise, étoile en sucre
	{ V(0.9, 0.9, 0.9), V(0, 1.7, -0.1), O.BLANC, "Ball" },
	{ V(0.4, 0.4, 0.4), V(0.2, 2.2, -0.1), O.ROUGE, "Ball" },
	{ V(0.3, 0.3, 0.3), V(-0.3, 2, -0.3), O.JAUNE, "Block" },
}
local GRANDIT = 1.3 -- la version maison, à côté de la simple
local function montrer(parent: any, cle: string, maison: boolean, cadre: any, echelle: number, chacun: ((any) -> ())?)
	local e = echelle * (if maison then GRANDIT else 1)
	for _, liste in { BLOCS[cle], if maison then MAISON else nil } do
		for _, b in liste do
			local p = P(parent, b[1] * e, cadre * CFrame.new(b[2] * e), b[3], { nom = b[5], forme = b[4], fantome = true })
			if chacun then
				chacun(p)
			end
		end
	end
end

-- Miettes et étincelles : déjà dans l'objet, car Roblox oublie celles d'un émetteur créé au dernier moment.
local function gerbe(poignee: any, nom: string, couleur: any, props: { [string]: any })
	local g = O.creer("ParticleEmitter", poignee, {
		Name = nom,
		Enabled = false,
		Color = rbx.ColorSequence.new(couleur),
		Lifetime = rbx.NumberRange.new(0.4, 0.8),
		SpreadAngle = rbx.Vector2.new(180, 180),
	})
	for cle, valeur in props do
		g[cle] = valeur
	end
end
local coffre = O.creer("Folder", O.jeu:GetService("ServerStorage"), { Name = "Accessoires" })
for i, plat in PLATS do
	for _, maison in if i <= Buvettes.STANDS then { false, true } else { false } do
		local objet = O.creer("Tool", coffre, {
			Name = plat.cle .. (if maison then "Maison" else ""),
			CanBeDropped = false,
			ManualActivationOnly = true, -- cliquer ailleurs ne fait rien
		})
		objet:AddTag("Gourmandise")
		local poignee = P(objet, V(0.2, 0.2, 0.2), CFrame.new(), O.BLANC, { nom = "Handle", trans = 1, ancre = false, fantome = true })
		poignee.Massless = true
		gerbe(poignee, "Miettes", CREME, { Speed = rbx.NumberRange.new(2, 5), Size = rbx.NumberSequence.new(0.14), Acceleration = V(0, -20, 0) })
		gerbe(poignee, "Etincelles", O.JAUNE, { Speed = rbx.NumberRange.new(5, 9), Size = rbx.NumberSequence.new(0.22), LightEmission = 1, Drag = 3 })
		montrer(objet, plat.cle, maison, CFrame.new(), 1, function(p)
			p.Anchored, p.Massless = false, true
			O.creer("Weld", p, { Part0 = poignee, Part1 = p, C0 = p.CFrame })
		end)
	end
end

-- 2. Les appareils. « q » : le dessus du comptoir, au milieu de l'appareil ; +Z est du côté du cuisinier.
-- « Bouge » suit les gestes ; MainDroite et MainGauche sont les endroits que le cuisinier tient.
local function pivot(parent: any, cadre: any): any
	return P(parent, V(0.2, 0.2, 0.2), cadre, O.BLANC, { nom = "Pivot", trans = 1, fantome = true })
end
local function mains(piece: any, cadre: any, droite: any, gauche: any)
	for nom, place in { MainDroite = droite, MainGauche = gauche } do
		O.creer("Attachment", piece, { Name = nom, CFrame = piece.CFrame:Inverse() * cadre * CFrame.new(place) })
	end
end
local APPAREILS = {
	Barbapapa = function(place, chemin, q)
		O.cyl(place, 2.4, 0.6, q * CFrame.new(0, 0.3, 0), O.GRENAT, FANTOME)
		pose("CuveBarbapapa", chemin, q)
		local bouge, axe = O.modele("Bouge", place), q * CFrame.new(0, 0.75, 0)
		pivot(bouge, axe)
		montrer(bouge, "Barbapapa", false, axe, 1)
		pose("Barbapapa", chemin .. "/Bouge", axe)
		mains(place.Centre, q, V(1.1, 0.5, 0.75), V(-1.1, 0.5, 0.75)) -- sur le bord de la cuve, qui ne tourne pas
	end,
	Popcorn = function(place, chemin, q)
		O.cyl(place, 2, 0.4, q * CFrame.new(0, 0.2, 0), O.SOMBRE, FANTOME)
		pose("Rechaud", chemin, q)
		local bouge = O.modele("Bouge", place)
		O.cyl(bouge, 2.2, 0.8, q * CFrame.new(0, 0.9, 0), O.ROUGE, FANTOME)
		mains(pivot(bouge, q), q, V(1.4, 1, 0.35), V(-1.4, 1, 0.35))
		pose("MarmitePopcorn", chemin .. "/Bouge", q)
		for i = 1, 6 do
			local a = i / 6 * 2 * math.pi
			local grain, c = O.modele("Grain" .. i, place), q * CFrame.new(0.55 * math.cos(a), 1.3, 0.55 * math.sin(a)) * A(0, a, 0)
			pivot(grain, c)
			O.boule(grain, 0.35, c, CREME, FANTOME)
			pose("GrainPopcorn", `{chemin}/Grain{i}`, c)
		end
	end,
	Crepe = function(place, chemin, q)
		O.cyl(place, 2, 0.4, q * CFrame.new(0, 0.2, 0), O.SOMBRE, FANTOME)
		pose("Rechaud", chemin, q)
		local bouge = O.modele("Bouge", place)
		O.cyl(bouge, 2.4, 0.16, q * CFrame.new(0, 0.58, 0), NOIR, FANTOME)
		mains(pivot(bouge, q), q, V(0.75, 0.85, 1.75), V(-0.95, 0.2, 1.2))
		pose("PoeleCrepe", chemin .. "/Bouge", q)
		local galette, c = O.modele("Galette", place), q * CFrame.new(0, 0.72, 0)
		pivot(galette, c)
		O.cyl(galette, 1.9, 0.08, c, CREME, FANTOME)
		pose("CrepeRonde", chemin .. "/Galette", c)
	end,
	Gaufre = function(place, chemin, q)
		P(place, V(2.2, 0.5, 1.8), q * CFrame.new(0, 0.25, 0), O.GRENAT, FANTOME)
		pose("Gaufrier", chemin, q)
		local bouge, axe = O.modele("Bouge", place), q * CFrame.new(-1.05, 0.6, 0) -- la charnière : le couvercle s'ouvre comme un livre
		mains(pivot(bouge, axe), q, V(1.35, 0.8, 0.5), V(-0.95, 0.2, 1.2))
		P(bouge, V(2.1, 0.3, 1.8), q * CFrame.new(0, 0.75, 0), O.SOMBRE, FANTOME)
		pose("GaufrierCouvercle", chemin .. "/Bouge", axe)
	end,
}

-- 3. Les stands
local STANDS = {
	{ x = -42, z = -73, couleur = O.ROUGE, titre = "BARBE À PAPA" },
	{ x = 42, z = -73, couleur = O.JAUNE, titre = "POP-CORN" },
	{ x = -51, z = 83, couleur = O.CANARD, titre = "CRÊPES" },
	{ x = 51, z = 83, couleur = O.GRENAT, titre = "GAUFRES" },
}
local decor = O.lieu("Decor")
for i, b in STANDS do
	local plat = PLATS[i]
	local buvette = O.modele("Buvette" .. i, decor)
	local chemin = "Decor/Buvette" .. i
	local cadre = O.viser(V(b.x, 0, b.z), V(0, 0, if b.z > 0 then 4 else 0)) -- tournée vers la grande boucle
	pose("Buvette", chemin, cadre, b.couleur)
	local comptoir = P(buvette, V(14, 3.6, 2.4), cadre * CFrame.new(0, 1.8, 0), b.couleur, { nom = "Comptoir" })
	O.invite(comptoir, "Acheter", "Acheter", plat.nom)
	O.invite(comptoir, "Preparer", "Préparer moi-même", plat.nom .. " (gratuit)", true)
	P(buvette, V(15, 0.5, 3.2), cadre * CFrame.new(0, HAUT - 0.25, 0), O.BLANC)
	P(buvette, V(14, 11, 0.8), cadre * CFrame.new(0, 5.5, 8), O.GRENAT) -- mur du fond
	for _, x in { -7, 7 } do
		P(buvette, V(0.8, 11, 8), cadre * CFrame.new(x, 5.5, 4), b.couleur)
	end
	O.lumiere(O.ampoule(buvette, 0.7, cadre * CFrame.new(0, 8.5, 2), O.CHAUD), O.CHAUD, 24, 1.3)

	-- Ce que le vent fait bouger
	local auvent = O.modele("Auvent", buvette)
	pivot(auvent, cadre * CFrame.new(0, 13, 8.6))
	O.auvent(auvent, cadre * CFrame.new(0, 0, 3), 15, 12, 11.6, b.couleur)
	pose("BuvetteAuvent", chemin .. "/Auvent", cadre * CFrame.new(0, 13, 8.6), b.couleur)
	local enseigne = O.modele("Enseigne", buvette)
	pivot(enseigne, cadre * CFrame.new(0, 13, -3))
	O.enseigne(P(enseigne, V(13, 3, 0.8), cadre * CFrame.new(0, 14.6, -3), O.SOMBRE), b.titre, O.BLANC)
	pose("Enseigne" .. i, chemin .. "/Enseigne", cadre * CFrame.new(0, 14.6, -3))

	-- En vitrine : la version maison au milieu, la simple sur les côtés
	for _, v in { { 0, "Maison", 1.25 }, { -6.1, "", 1.15 }, { 6.1, "", 1.15 } } do
		local q = cadre * CFrame.new(v[1], HAUT + 0.75, 0)
		montrer(buvette, plat.cle, v[2] ~= "", q, v[3])
		pose(plat.cle .. v[2], chemin, q, nil, v[3])
	end

	for k, x in { -3.3, 3.3 } do
		local place = O.modele("Place" .. k, buvette)
		P(place, V(2.8, 1, 1.8), cadre * CFrame.new(x, 0.9, 2.9), BOIS, { nom = "Marche" })
		P(place, V(0.2, 0.2, 0.2), cadre * CFrame.new(x, 1.4, 2.5), O.BLANC, { nom = "Centre", trans = 1, fantome = true }) -- sous les pieds du cuisinier
		P(place, V(1, 1, 1), O.viser((cadre * CFrame.new(x, 7.4, -6.2)).Position, (cadre * CFrame.new(x, 4.6, 1)).Position), O.BLANC, { nom = "Vue", trans = 1, fantome = true })
		APPAREILS[plat.cle](place, `{chemin}/Place{k}`, cadre * CFrame.new(x, HAUT, 0.3))
	end
end

-- 4. Contrôle : tout ce que les scripts vont chercher
return function(carte, jeu)
	for i, plat in PLATS do
		local stand = i <= Buvettes.STANDS
		local b = if stand then carte.Decor["Buvette" .. i] else nil
		assert(not stand or b.Comptoir.Acheter and b.Comptoir.Preparer and b.Auvent.Pivot and b.Enseigne.Pivot)
		for k = 1, if stand then 2 else 0 do
			local place = b["Place" .. k]
			assert(place.Centre and place.Vue and place.Bouge.Pivot)
			assert(place:FindFirstChild("MainDroite", true) and place:FindFirstChild("MainGauche", true))
			assert(plat.cle ~= "Popcorn" or place.Grain6.Pivot)
			assert(plat.cle ~= "Crepe" or place.Galette.Pivot)
		end
		for _, fin in if stand then { "", "Maison" } else { "" } do
			local objet = jeu:GetService("ServerStorage").Accessoires[plat.cle .. fin]
			assert(objet.ClassName == "Tool" and objet:HasTag("Gourmandise") and objet.Handle.Miettes and objet.Handle.Etincelles)
			assert(not objet.CanBeDropped and objet.ManualActivationOnly)
			for _, p in objet:GetChildren() do
				assert(p.Massless and not p.Anchored and not p.CanCollide and not p.CanQuery and not p.CanTouch, objet.Name)
			end
		end
	end
end