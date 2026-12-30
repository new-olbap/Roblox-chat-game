-- Les chemins vus du dessus, en studs : x vers la droite, z vers l'entrée. Une grande boucle passe devant tous les stands.
-- carte/Sol.luau les pose, construire.luau les donne à Blender (poses.json), essais/plan.luau vérifie que rien ne les bouche.
local PAS = 6 -- morceaux dessinés d'un repère au suivant

-- Une courbe douce (Catmull-Rom) qui passe par tous les repères.
local function lisse(reperes: { { number } }, ferme: boolean): { { number } }
	local n, courbe = #reperes, {}
	local function repere(i: number): { number }
		return reperes[if ferme then (i - 1) % n + 1 else math.clamp(i, 1, n)]
	end
	for i = 1, if ferme then n else n - 1 do
		local a, b, c, d = repere(i - 1), repere(i), repere(i + 1), repere(i + 2)
		for k = 0, PAS - 1 do
			local t, point = k / PAS, {}
			for m = 1, 2 do
				point[m] = 0.5 * (2 * b[m] + (c[m] - a[m]) * t + (2 * a[m] - 5 * b[m] + 4 * c[m] - d[m]) * t ^ 2 + (3 * b[m] - a[m] - 3 * c[m] + d[m]) * t ^ 3)
			end
			table.insert(courbe, point)
		end
	end
	if not ferme then
		table.insert(courbe, reperes[n])
	end
	return courbe
end

local CHEMINS = {
	{ nom = "Boucle", largeur = 11, ferme = true, reperes = {
		{ 0, -59 }, { 34, -58 }, { 56, -45 }, { 70, -24 }, { 73, 6 }, { 71, 32 }, { 60, 53 }, { 43, 70 }, { 22, 79 },
		{ 0, 81 }, { -22, 79 }, { -43, 70 }, { -56, 52 }, { -60, 32 }, { -59.5, 6 }, { -59, -22 }, { -53, -44 }, { -34, -58 },
	} },
	-- De la place (son bord est à 42 studs) à la boucle
	{ nom = "Nord", largeur = 14, reperes = { { 0, -40.6 }, { 0, -60 } } },
	{ nom = "Sud", largeur = 14, reperes = { { 0, 40.6 }, { 0, 82 } } },
	{ nom = "Ouest", largeur = 12, reperes = { { -38, -14 }, { -61, -18 } } },
	{ nom = "Est", largeur = 12, reperes = { { 38, -14 }, { 71, -18 } } },
	-- Les sentiers, de la boucle aux endroits calmes
	{ nom = "Feu", largeur = 6, reperes = { { -50, 61 }, { -62, 72 }, { -74, 84 }, { -84, 90 } } },
	{ nom = "Talents", largeur = 6, reperes = { { 56, 58 }, { 66, 70 }, { 72, 82 }, { 76, 90 } } },
	{ nom = "GrandeRonde", largeur = 6, reperes = { { 0, 82 }, { 0, 104 } } },
	{ nom = "Lampions", largeur = 6, reperes = { { 73, 9 }, { 90, 9 }, { 102, 14 }, { 108, 24 } } },
	{ nom = "Lanterne", largeur = 6, reperes = { { 98, 12 }, { 110, 4 }, { 115, -10 }, { 111.5, -30.5 } } },
	{ nom = "Balcon", largeur = 6, reperes = { { -24, -60 }, { -26, -74 }, { -34, -85 }, { -44, -91 } } },
	{ nom = "Lucioles", largeur = 6, reperes = { { 24, -60 }, { 26, -74 }, { 34, -85.5 }, { 44, -92.5 } } },
} :: { any }
for _, c in CHEMINS do
	c.ferme = c.ferme == true
	c.points = lisse(c.reperes, c.ferme)
end
return CHEMINS
