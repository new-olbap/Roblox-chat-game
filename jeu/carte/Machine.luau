-- Machine à pince « Attrape-surprise », seule et en plein air, à la place de l'ancien comptoir des lots. Quatre côtés, un joueur à chacun.
-- Dans le repère d'un côté, « devant », c'est le joueur (-Z) ; sa droite est vers -X. Aucun prix en Robux ici, ni autour.
local O = require("./outils")
local Config = require("../src/commun/Config") :: any
local Machine = require("../src/commun/Machine") :: any
local CFrame, V, A = O.CFrame, O.V, O.A
local P, cyl, boule, pose = O.P, O.cyl, O.boule, O.pose
local pi = math.pi
local ARGENT, ROUGE = O.hex("C9CEDF"), O.hex("D93A30")
local DECOR = { fantome = true, ombre = false }

local lieu, textes = O.lieu("Machine"), Machine.textes(Config)
local cadre = O.viser(V(88, 0, 30), V(0, 0, 30)) -- le premier côté regarde le chemin
pose("MachineSol", "Machine", cadre)
cyl(lieu, 26, 0.2, cadre * CFrame.new(0, 0.1, 0), O.ALLEE, { nom = "Dalle", ombre = false })

-- 1. La machine : 16 studs de haut, trois fois un joueur
for _, nom in { "MachinePince", "MachineBoules", "MachineVitre" } do
	pose(nom, "Machine", cadre)
end
P(lieu, V(9.6, 3.6, 9.6), cadre * CFrame.new(0, 1.9, 0), O.GRENAT)
P(lieu, V(9, 7.4, 9), cadre * CFrame.new(0, 7.4, 0), O.BLANC, { trans = 0.8, ombre = false })
for i = 0, 7 do
	P(lieu, V(1.6, 0.5, 6), cadre * A(0, i * pi / 4, 0) * CFrame.new(0, 12.4, -2.9) * A(-0.5, 0, 0), if i % 2 == 0 then O.GRENAT else O.DORE, { fantome = true })
end
cyl(lieu, 12, 0.6, cadre * CFrame.new(0, 11.1, 0), O.DORE, { fantome = true })
boule(lieu, 1.4, cadre * CFrame.new(0, 15.3, 0), O.DORE, { fantome = true })
for i = 1, 16 do
	local place = cadre * A(0, i * 2.4, 0) * CFrame.new(0, 4.4, -0.95 * math.sqrt(i))
	boule(lieu, 1.1, place, ARGENT, DECOR)
end
O.lumiere(P(lieu, V(1, 1, 1), cadre * CFrame.new(0, 9.5, 0), O.CHAUD, { nom = "Centre", trans = 1, fantome = true }), O.CHAUD, 26, 1.1)
for _, a in { 0, pi } do -- vers le chemin, et vers le coin des lampions
	local place = cadre * A(0, a, 0) * CFrame.new(0, 12.9, -6.8)
	pose("EnseigneMachine", "Machine", place)
	O.enseigne(P(lieu, V(11, 2.2, 0.5), place, O.SOMBRE, { fantome = true }), "ATTRAPE-SURPRISE", O.DORE)
end

-- 2. Les quatre côtés
local cotes = O.modele("Cotes", lieu)
local function pivot(parent: any, place: any): any
	return P(parent, V(0.4, 0.4, 0.4), place, O.BLANC, { nom = "Pivot", trans = 1, fantome = true })
end
for i = 1, 4 do
	local c = cadre * A(0, (i - 1) * pi / 2, 0)
	local cote, chemin = O.modele("Cote" .. i, cotes), "Machine/Cotes/Cote" .. i
	local function morceau(nom: string, modele: string, place: any, parent: any?, couleur: any?): any
		local m = O.modele(nom, parent or cote)
		pose(modele, if parent then `{chemin}/{parent.Name}/{nom}` else `{chemin}/{nom}`, place, couleur)
		return m
	end
	P(cote, V(1, 1, 1), c, O.BLANC, { nom = "Centre", trans = 1, fantome = true })
	-- Où se tient le joueur, tourné vers la machine
	local sol = P(cote, V(4.4, 0.3, 2.8), c * CFrame.new(0, 0.2, -7.4) * A(0, pi, 0), O.couleur(i - 1), { nom = "Sol", trans = 0.35, ombre = false })
	for n, cle in { "Tickets", "Pieces" } do
		local invite = O.invite(sol, cle, textes[cle], if n == 1 then "Meilleur prix" else "Attrape-surprise", n == 2)
		invite.MaxActivationDistance, invite.HoldDuration = 7, 0.6 -- tenir appuyé, c'est confirmer
	end
	-- La caméra, au-dessus de sa tête : elle voit toute la zone de la pince, la trappe et les commandes.
	P(cote, V(1, 1, 1), O.viser((c * CFrame.new(0, 10.6, -13)).Position, (c * CFrame.new(0, 6.5, -1.6)).Position), O.BLANC, { nom = "Vue", trans = 1, fantome = true })

	-- Les commandes : le manche sous sa main gauche, le gros bouton rouge sous sa main droite
	local levier, place = O.modele("Levier", cote), c * CFrame.new(1.4, 3.85, -5.45)
	pose("Levier", chemin .. "/Levier", place)
	cyl(levier, 0.24, 1, place * CFrame.new(0, 0.5, 0), O.DORE, DECOR)
	boule(levier, 0.62, place * CFrame.new(0, 1.05, 0), ROUGE, DECOR)
	O.creer("Attachment", pivot(levier, place), { Name = "Main", Position = V(0, 1.2, 0) })
	local rouge
	rouge, place = O.modele("Rouge", cote), c * CFrame.new(-1.3, 3.85, -5.45)
	pose("BoutonRouge", chemin .. "/Rouge", place)
	cyl(rouge, 1.1, 0.4, place * CFrame.new(0, 0.2, 0), ROUGE, DECOR)
	O.creer("Attachment", pivot(rouge, place), { Name = "Main", Position = V(0, 0.5, 0) })

	-- La pince : son chariot au plafond, son câble (étiré par l'appareil), sa tête et ses trois doigts
	local repos = c * CFrame.new(table.unpack(Machine.REPOS))
	place = repos * CFrame.new(0, Machine.PLAFOND, 0)
	P(morceau("Chariot", "Chariot", place), V(1.1, 0.4, 1.1), place * CFrame.new(0, -0.2, 0), O.DORE, DECOR)
	pivot(cote.Chariot, place)
	P(cote, V(0.14, Machine.PLAFOND - Machine.HAUT, 0.14), repos * CFrame.new(0, (Machine.PLAFOND + Machine.HAUT) / 2, 0), O.SOMBRE, { nom = "Cable", fantome = true, ombre = false })
	place = repos * CFrame.new(0, Machine.HAUT, 0)
	local pince = morceau("Pince", "PinceTete", place)
	boule(pince, 0.9, place, O.DORE, DECOR)
	pivot(pince, place)
	for k = 1, 3 do
		local doigt = place * A(0, k * 2 * pi / 3, 0) * CFrame.new(0, -0.1, -0.2)
		local m = morceau("Doigt" .. k, "PinceDoigt", doigt)
		P(m, V(0.16, 1.3, 0.16), doigt * CFrame.new(0, -0.6, -0.35), O.DORE, DECOR)
		pivot(m, doigt)
	end

	-- La boule gagnée : grise jusqu'à l'ouverture. « Etoiles » ne se voit que sur la boule mythique.
	place = c * CFrame.new(table.unpack(Machine.SORTIE))
	local lot = O.modele("Boule", cote)
	pose("BouleSigne", chemin .. "/Boule", place)
	pivot(lot, place)
	boule(morceau("Coque", "BouleLot", place, lot, ARGENT), 1.1, place, ARGENT, DECOR)
	local etoiles = morceau("Etoiles", "BouleEtoiles", place, lot)
	for k = 0, 3 do
		boule(etoiles, 0.3, place * A(0, k * pi / 2, 0) * CFrame.new(0, 0.2, -0.45), O.JAUNE, DECOR)
	end
end

-- 3. Les deux panneaux, de chaque côté, face au chemin. Sauf les titres, leurs textes viennent de Config : voir Machine.textes.
local function panneau(x: number, lignes: { any })
	local place = O.viser((cadre * CFrame.new(x, 5.6, -3)).Position, (cadre * CFrame.new(x * 0.25, 5.6, -17)).Position)
	pose("PanneauMachine", "Machine", place)
	P(lieu, V(9.4, 9.4, 0.4), place * CFrame.new(0, 0, 0.3), O.GRENAT)
	for _, cote in { -3.6, 3.6 } do
		P(lieu, V(0.6, 1.2, 0.6), place * CFrame.new(cote, -5, 0.3), O.DORE)
	end
	local ecran = P(lieu, V(8.4, 8.4, 0.2), place, O.SOMBRE, { nom = "Ecran", fantome = true, ombre = false })
	for _, l in lignes do
		l.t = l.t or textes[l.nom]
	end
	O.ecran(ecran, lignes)
	ecran.Gui.PixelsPerStud = 50 -- du texte plus petit que sur les autres écrans : plus net
end

local DOUX = O.hex("F0DDB8")
local chances = { { nom = "Titre", t = "Les chances", x = 0.04, y = 0.03, w = 0.92, h = 0.13, c = O.JAUNE } }
for _, s in Config.SORTES do
	if s.chance == 0 then
		continue -- pas dans la machine
	end
	local y = 0.18 + #chances // 3 * 0.124 -- trois étiquettes par lot, après le titre
	local couleur = if s.cle == "Secret" then DOUX else O.hex(s.couleur) -- noir sur noir ne se lirait pas
	table.insert(chances, { nom = "Nom" .. s.cle, x = 0.04, y = y, w = 0.4, h = 0.1 })
	table.insert(chances, { nom = "Rarete" .. s.cle, x = 0.46, y = y + 0.01, w = 0.27, h = 0.08, c = couleur })
	table.insert(chances, { nom = "Chance" .. s.cle, x = 0.75, y = y, w = 0.21, h = 0.1, c = O.JAUNE })
end
table.insert(chances, { nom = "Regle", x = 0.04, y = 0.82, w = 0.92, h = 0.15, c = DOUX })
panneau(12, chances)

panneau(-12, {
	{ nom = "Titre", t = "Comment gagner des tickets ?", x = 0.04, y = 0.03, w = 0.92, h = 0.14, c = O.JAUNE },
	{ nom = "Tir", x = 0.04, y = 0.2, w = 0.92, h = 0.15 },
	{ nom = "Carrousel", x = 0.04, y = 0.37, w = 0.92, h = 0.13 },
	{ nom = "Talents", x = 0.04, y = 0.52, w = 0.92, h = 0.13 },
	{ nom = "Essai", x = 0.04, y = 0.7, w = 0.92, h = 0.26, c = DOUX },
})

-- 4. Quelques coussins derrière, pour regarder et discuter
for i, p in { { 5.9, 8.4 }, { -5.9, 8.4 }, { 9.1, 4.8 }, { -9.1, 4.8 } } do
	local ici = (cadre * CFrame.new(p[1], 0.2, p[2])).Position
	O.coussin(lieu, "Machine", i, O.viser(ici, V(88, 0.2, 30)))
end

return function(carte: any)
	assert(#carte.Machine.Cotes:GetChildren() == 4)
	for _, cote in carte.Machine.Cotes:GetChildren() do
		assert(cote.Centre and cote.Cable and cote.Levier.Pivot.Main and cote.Rouge.Pivot.Main and cote.Chariot.Pivot and cote.Pince.Pivot and cote.Doigt3.Pivot and cote.Boule.Pivot)
		assert(cote.Sol.Tickets and cote.Sol.Pieces and cote.Boule.Coque and cote.Boule.Etoiles)
	end
end
