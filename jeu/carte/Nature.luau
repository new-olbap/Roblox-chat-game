-- Arbres ronds, buissons et bancs, pour casser le vide. essais/plan.luau vérifie qu'ils laissent les chemins libres.
local O = require("./outils")
local CFrame, V, A = O.CFrame, O.V, O.A
local nature = O.lieu("Nature")

local ARBRES = {
	-- Autour de la place et le long des chemins
	{ 37, -44 }, { -38, -42 }, { 55, 0 }, { 51, 24 }, { 43, 40 }, { -38, 88 }, { -24, 94 },
	-- Contre la clôture, de la gauche à la droite
	{ -124, -5 }, { -119, 28 }, { -112, 48 }, { -120, 66 }, { -119, 86 }, { -121, 106 }, { -110, 119 }, { -84, 122 }, { -70, 112 }, { -42, 112 },
	{ -26, 121 }, { 24, 122 }, { 43, 110 }, { 64, 119 }, { 88, 121 }, { 108, 117 }, { 122, 108 }, { 121, 62 }, { 103, 54 }, { 126, -9 },
	-- Sur les terrains gardés : à enlever le jour où viendront la maison hantée (à gauche) et les autos tamponneuses (à droite)
	{ -108, -106 }, { -84, -98 }, { -104, -66 }, { -90, -76 }, { 80, -98 }, { 108, -106 }, { 116, -62 }, { 90, -70 }, { 118, -32 }, { -170, -80 }, { -170, -52 },
}
local BUISSONS = {
	{ 45, -30 }, { -42.5, -34 }, { 57, -4 }, { 47, 30 }, { 36, 45 }, { 22, 55 }, { 50, 47 }, { -34, 51 }, { -46, 34 }, { -49, 12 }, { -50, 2 },
	{ -110, 12 }, { -114, 36 }, { -104, 60 }, { -116, 76 }, { -104, 116 }, { -76, 118 }, { -62, 98 }, { -34, 104 }, { -18, 122 }, { 19, 122 },
	{ 35, 104 }, { 66, 104 }, { 76, 116 }, { 98, 120 }, { 122, 100 }, { 118, 72 }, { 107, 46 }, { 100, 60 }, { 59, -102 },
}
-- Les bois, de l'autre côté de la promenade : combien d'arbres, de x à x, de z à z. Un buisson pour deux arbres.
local BOIS = {
	{ 15, -172, -146, 48, 150 }, { 4, 150, 172, 132, 150 }, -- devant : à gauche, puis derrière le labyrinthe
	{ 5, -172, -146, -118, -88 }, { 2, -172, -152, -46, -34 }, { 9, 146, 172, -118, -36 }, -- le long de la maison hantée et des autos tamponneuses
	{ 8, -172, -132, -190, -126 }, { 8, 132, 172, -190, -126 }, -- les deux angles du fond
}
for b, bois in BOIS do
	for i = 1, bois[1] * 1.5 do
		-- Une suite bien étalée : on dirait du hasard, mais deux arbres ne se touchent jamais.
		local x, z = bois[2] + (i * 0.7549 + b * 0.31) % 1 * (bois[3] - bois[2]), bois[4] + (i * 0.5698) % 1 * (bois[5] - bois[4])
		if math.abs(x) < 143 and math.abs(x) + math.abs(z - 8) < 246 then
			continue -- la promenade passe là
		end
		for _, banc in { -81, -39, 51, 99, 134 } do -- ceux de Promenade.luau : assis, on verrait l'intérieur d'un arbre
			if math.abs(z - banc) < 9 and math.abs(x) < 162 then
				x += math.sign(x) * 16
			end
		end
		x = math.sign(x) * math.min(math.abs(x), 172)
		table.insert(if i <= bois[1] then ARBRES else BUISSONS, { x, z })
	end
end
-- Où, puis ce que regardent les gens assis
local BANCS = {
	{ -47.5, -33, -94, -31 }, { 48, -32, 88, -28 }, { -20, -49, 0, -94 }, { 20, -49, 0, -94 },
	{ 62, 14, 86, 24 }, { -50, 22, -90, 30 }, { -24, 68, -30, 90 }, { 23, 90, 12, 80 },
}

-- Tailles et angles changent d'un plant à l'autre, et restent les mêmes à chaque fabrication.
for i, p in ARBRES do
	local cadre = CFrame.new(p[1], 0, p[2]) * A(0, i * 2.4, 0)
	local taille = 0.85 + i * 0.618 % 1 * 0.35
	O.pose("Arbre", "Nature", cadre, nil, taille)
	O.cyl(nature, 1.4 * taille, 6 * taille, cadre * CFrame.new(0, 3 * taille, 0), O.hex("7A4A2C"), { nom = "Tronc" })
	O.boule(nature, 8 * taille, cadre * CFrame.new(0, 8.3 * taille, 0), O.hex("4E9C5C"), { fantome = true })
end
for i, p in BUISSONS do
	local cadre = CFrame.new(p[1], 0, p[2]) * A(0, i * 2.4, 0)
	local taille = 1 + i * 0.618 % 1 * 0.4
	O.pose("Buisson", "Nature", cadre, nil, taille)
	O.boule(nature, 3 * taille, cadre * CFrame.new(0, 0.9 * taille, 0), O.hex("66B06B"), { fantome = true })
end
for i, b in BANCS do
	O.banc(nature, "Nature", O.viser(V(b[1], 0, b[2]), V(b[3], 0, b[4])), O.couleur(i))
end

return nil
