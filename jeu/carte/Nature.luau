-- Arbres et buissons taillés en blocs, et bancs, pour casser le vide. essais/plan.luau vérifie qu'ils laissent les chemins libres.
local O = require("./outils")
local CFrame, V, A = O.CFrame, O.V, O.A
local nature = O.lieu("Nature")

-- Les modèles de blender/pieces/Nature.py, en formes simples : la couleur des feuilles, la largeur et la hauteur du tronc,
-- puis chaque bloc { largeur, hauteur, milieu }. Le tronc arrête les joueurs, pas les feuilles.
local VERT, SAPIN, TILLEUL, MIEL = O.hex("4E9C5C"), O.hex("2F7A62"), O.hex("86AE4E"), O.hex("D9983A")
local MODELES: { [string]: { any } } = {
	Fourchu = { VERT, 2, 9, { 11, 5, 11.6 }, { 5, 3.4, 15.2 } },
	FourchuTilleul = { TILLEUL, 2, 9, { 11, 5, 11.6 }, { 5, 3.4, 15.2 } },
	FourchuMiel = { MIEL, 2, 9, { 11, 5, 11.6 }, { 5, 3.4, 15.2 } },
	Parasol = { VERT, 1.8, 10, { 12, 2.8, 11 }, { 6, 2, 13.5 } },
	ParasolMiel = { MIEL, 1.8, 10, { 12, 2.8, 11 }, { 6, 2, 13.5 } },
	Bouleau = { TILLEUL, 1.2, 7, { 5, 6.4, 9.6 }, { 3.8, 5.4, 15.4 } },
	BouleauVert = { VERT, 1.2, 7, { 5, 6.4, 9.6 }, { 3.8, 5.4, 15.4 } },
	Sapin = { SAPIN, 1.7, 4, { 8, 4, 5 }, { 5.6, 4, 9 }, { 3, 5, 13.5 } },
	SapinFin = { SAPIN, 1.7, 4, { 5.4, 6, 5.4 }, { 3.8, 6, 11.4 }, { 1.8, 7, 17.9 } },
	SapinCarre = { VERT, 1.8, 4, { 7.4, 3.4, 4.3 }, { 5.6, 3.4, 7.7 }, { 3.4, 4, 11.4 } },
	ArbreNu = { O.hex("5C3A28"), 2, 7, { 1, 7, 9.5 } },
	ArbreCubes = { VERT, 3.4, 2.2, { 4.6, 4.6, 5.4 }, { 3.4, 3.4, 9.3 }, { 2.2, 2.2, 12.2 } },
	Saule = { TILLEUL, 2, 10, { 11, 4, 11 }, { 6, 2, 14 } },
	Buisson = { VERT, 0, 0, { 3.4, 2.6, 1.3 } },
	BuissonCarre = { VERT, 0, 0, { 4, 2.2, 1.1 }, { 1.7, 1.7, 2.9 } },
	BuissonPointu = { SAPIN, 0, 0, { 2.8, 2.4, 1.2 } },
}
-- Où, puis quel arbre. Près des chemins et des enseignes : des feuilles hautes, ou un arbre étroit.
local ARBRES: { { any } } = {
	-- Autour de la place et le long des chemins
	{ 37, -44, "Bouleau" }, { -38, -42, "BouleauVert" }, { 54, 2, "Bouleau" }, { 51, 24, "ArbreCubes" }, { 43, 40, "Fourchu" }, { -46, 100, "Bouleau" }, { -19, 98, "ArbreCubes" },
	{ -12, -46, "ArbreCubes" }, { 12, -46, "ArbreCubes" }, { -11.5, 71, "ArbreCubes" }, { 11.5, 71, "ArbreCubes" }, -- par deux, de chaque côté du chemin
	-- Contre la clôture, de la gauche à la droite
	{ -124, -5, "Sapin" }, { -119, 28, "Fourchu" }, { -112, 48, "SapinCarre" }, { -120, 66, "FourchuMiel" }, { -119, 86, "SapinFin" }, { -121, 106, "Bouleau" }, { -110, 119, "Sapin" }, { -84, 122, "FourchuTilleul" }, { -70, 112, "SapinCarre" }, { -42, 112, "Fourchu" },
	{ -20, 128, "Sapin" }, { 24, 122, "SapinCarre" }, { 43, 110, "FourchuMiel" }, { 64, 119, "Sapin" }, { 88, 121, "Parasol" }, { 108, 117, "SapinFin" }, { 122, 108, "Fourchu" }, { 103, 54, "Bouleau" }, { 126, -9, "ParasolMiel" },
	-- Sur les terrains gardés : à enlever le jour où viendront la maison hantée (à gauche) et les autos tamponneuses (à droite)
	{ -108, -106, "ArbreNu" }, { -84, -98, "SapinFin" }, { -104, -66, "SapinFin" }, { -90, -76, "ArbreNu" }, { 80, -98, "Sapin" }, { 108, -106, "FourchuTilleul" }, { 116, -62, "Fourchu" }, { 90, -70, "Bouleau" }, { 118, -32, "SapinCarre" }, { -170, -80, "Sapin" }, { -170, -52, "SapinFin" },
	-- Au bord de l'eau
	{ 161, 46, "Saule" }, { 166, -37, "Saule" },
}
local BUISSONS: { { any } } = {
	{ 42, -26 }, { -42.5, -34 }, { 60, 4 }, { 47, 30 }, { 36, 45 }, { 19, 52 }, { 50, 47 }, { -30, 51 }, { -46, 34 }, { -49, 12 }, { -50, 2 },
	{ -110, 12 }, { -114, 36 }, { -104, 60 }, { -116, 76 }, { -104, 116 }, { -76, 118 }, { -62, 98 }, { -40, 104 }, { -24.5, 120 }, { 20, 128 },
	{ 40, 102 }, { 66, 104 }, { 76, 116 }, { 98, 120 }, { 122, 100 }, { 118, 72 }, { 107, 46 }, { 100, 60 }, { 59, -102 },
}
-- Les bois, de l'autre côté de la promenade : combien d'arbres, de x à x, de z à z. Un buisson pour deux arbres.
local BOIS = {
	{ 15, -172, -146, 48, 150 }, { 4, 150, 172, 132, 150 }, -- devant : à gauche, puis derrière le labyrinthe
	{ 5, -172, -146, -118, -88 }, { 2, -172, -152, -46, -34 }, { 9, 146, 172, -118, -36 }, -- le long de la maison hantée et des autos tamponneuses
	{ 8, -172, -132, -190, -126 }, { 8, 132, 172, -190, -126 }, -- les deux angles du fond
}
-- Dans les bois, le modèle vient tout seul ; jamais deux fois le même côte à côte.
local AU_BOIS = { "Sapin", "Fourchu", "SapinFin", "Bouleau", "SapinCarre", "Parasol", "FourchuTilleul", "SapinFin", "FourchuMiel", "Sapin", "BouleauVert", "ArbreNu", "SapinCarre", "ParasolMiel" }
local MASSIFS = { "Buisson", "BuissonPointu", "BuissonCarre" }
local function libre(x: number, z: number, distance: number, nom: string?): boolean -- pas d'autre arbre (de ce modèle) si près
	for _, p in ARBRES do
		if (not nom or p[3] == nom) and (V(p[1], 0, p[2]) - V(x, 0, z)).Magnitude < distance then
			return false
		end
	end
	return true
end
for b, bois in BOIS do
	local plantes = 0
	for i = 1, 60 do
		-- Une suite bien étalée, qui ressemble au hasard : d'abord les arbres, puis les buissons entre eux.
		local x, z = bois[2] + (i * 0.7549 + b * 0.31) % 1 * (bois[3] - bois[2]), bois[4] + (i * 0.5698) % 1 * (bois[5] - bois[4])
		for _, banc in { -81, -39, 51, 99, 134 } do -- ceux de Promenade.luau : assis, on verrait l'intérieur d'un arbre
			if math.abs(z - banc) < 9 and math.abs(x) < 162 then
				x += math.sign(x) * 16
			end
		end
		x = math.sign(x) * math.min(math.abs(x), 172)
		local arbre = plantes < bois[1]
		local promenade = math.abs(x) < 143 and math.abs(x) + math.abs(z - 8) < 246
		if promenade or not libre(x, z, if arbre then 7 else 4) then
			continue
		elseif arbre then
			local k = i * 5 + b * 3
			while not libre(x, z, 28, AU_BOIS[k % #AU_BOIS + 1]) do
				k += 1
			end
			table.insert(ARBRES, { x, z, AU_BOIS[k % #AU_BOIS + 1] })
		else
			table.insert(BUISSONS, { x, z })
		end
		plantes += 1
		if plantes >= bois[1] * 1.5 then
			break
		end
	end
end
-- Où, puis ce que regardent les gens assis
local BANCS = {
	{ -47.5, -33, -94, -31 }, { 48, -32, 88, -28 }, { -20, -49, 0, -94 }, { 20, -49, 0, -94 },
	{ 62, 14, 86, 24 }, { -50, 22, -90, 30 }, { -24, 68, -30, 90 }, { 23, 90, 12, 80 },
}

-- Tailles et angles changent d'un plant à l'autre, et restent les mêmes à chaque fabrication.
local function planter(i: number, p: { any }, nom: string, taille: number)
	local cadre, forme = CFrame.new(p[1], 0, p[2]) * A(0, i * 2.4, 0), MODELES[nom]
	O.pose(nom, "Nature", cadre, nil, taille)
	if forme[2] > 0 then
		O.P(nature, V(forme[2], forme[3], forme[2]) * taille, cadre * CFrame.new(0, forme[3] * taille / 2, 0), O.hex(if nom == "ArbreCubes" then "C98A55" else "5C3A28"), { nom = "Tronc" })
	end
	for k = 4, #forme do
		local b = forme[k]
		O.P(nature, V(b[1], b[2], b[1]) * taille, cadre * CFrame.new(0, b[3] * taille, 0) * A(0, k * 0.6, 0), forme[1], { fantome = true })
	end
end
for i, p in ARBRES do
	planter(i, p, p[3], if p[3] == "ArbreCubes" then 0.8 else 0.8 + i * 0.618 % 1 * 0.4)
end
for i, p in BUISSONS do
	planter(i, p, MASSIFS[i % #MASSIFS + 1], 0.9 + i * 0.618 % 1 * 0.5)
end
for i, b in BANCS do
	O.banc(nature, "Nature", O.viser(V(b[1], 0, b[2]), V(b[3], 0, b[4])), O.couleur(i))
end

return nil
