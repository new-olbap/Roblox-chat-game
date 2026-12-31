-- Feu de camp : le foyer, les flammes et les braises, au milieu du coin « Feu ». L'herbe, la clairière, les huit coussins
-- et la lumière sont dans Coins.luau : c'est un coin détente comme les autres.
local O = require("./outils")
local Regles = require("../src/commun/Feu")
local CFrame, V, A = O.CFrame, O.V, O.A
local pose = O.pose
local feu, chemin = O.lieu("Coins").Feu, "Coins/Feu"
local PIERRE, BUCHE, BRAISE = O.hex("9A9388"), O.hex("7A4A2C"), O.hex("FF7A2F")
local FANTOME = { fantome = true }

-- Le dessus de la clairière, au milieu. L'entrée est du côté -Z.
local sol = feu.Terre.CFrame * A(0, 0, -math.pi / 2) * CFrame.new(0, feu.Terre.Size.X / 2, 0)
local function autour(tour: number, rayon: number, y: number): any
	return sol * A(0, tour * 2 * math.pi, 0) * CFrame.new(0, y, rayon)
end

-- 1. Le foyer. Personne ne se brûle, mais on ne marche pas dedans : un mur invisible, plus haut qu'un saut.
O.cyl(feu, 6.6, 9, sol * CFrame.new(0, 4.5, 0), PIERRE, { nom = "Foyer", trans = 1, ombre = false })
pose("Foyer", chemin, sol)
for i = 1, 12 do
	O.boule(feu, 1.4, autour(i / 12, 2.9, 0.3), PIERRE, FANTOME)
end
for i = 1, 4 do
	O.cyl(feu, 0.8, 4.4, sol * CFrame.new(0, 0.6, 0) * A(0, i * math.pi / 4, 0) * A(1.35, 0, 0), BUCHE, FANTOME)
end
pose("TasDeBois", chemin, autour(0, 11, 0))
O.P(feu, V(3.6, 1.3, 1.6), autour(0, 11, 0.65), BUCHE)

-- 2. Les flammes : chacune bouge autour de son pied (client/Feu.luau). Ici, à la taille d'un feu où personne n'est assis.
local flammes, repos = O.modele("Flammes", feu), Regles.taille(0)
for i, f in {
	-- modèle, tour, du milieu au pied, échelle, penchée vers l'extérieur
	{ "FlammeHaute", 0, 0, 1, 0 },
	{ "FlammeCoeur", 0.5, 0, 1, 0 },
	{ "FlammeLangue", 0.08, 1.25, 1, 0.2 },
	{ "FlammeLangue", 0.42, 1.2, 0.86, 0.24 },
	{ "FlammeLangue", 0.75, 1.3, 0.94, 0.18 },
} :: { any } do
	local flamme = O.modele("Flamme" .. i, flammes)
	local pied, taille = autour(f[2], f[3] * repos, 0.5) * A(f[5], 0, 0), f[4] * repos
	O.P(flamme, V(0.2, 0.2, 0.2), pied, O.BLANC, { nom = "Pivot", trans = 1, fantome = true })
	local haut = (if i == 1 then 4.8 else 2.8) * taille
	O.cyl(flamme, (if i == 2 then 2.2 else 1.4) * taille, haut, pied * CFrame.new(0, haut / 2, 0), if i == 2 then O.hex("E3A63A") else BRAISE, { neon = true, fantome = true })
	pose(f[1], `{chemin}/Flammes/Flamme{i}`, pied, nil, taille)
end

-- 3. Les braises : au repos dans la cendre, elles s'envolent quand le feu est animé.
local braises = O.modele("Braises", feu)
for i = 1, 8 do
	local place = autour(i * 0.382, 2, 0.6)
	O.ampoule(braises, 0.24, place, BRAISE)
	pose("BraiseVole", chemin .. "/Braises", place)
end

-- 4. Sa lumière est plus chaude que celle des autres coins. client/Feu.luau la fait grandir et vaciller doucement.
local lumiere = feu.Lueur.PointLight
lumiere.Color, lumiere.Range, lumiere.Brightness = O.hex("FFB066"), Regles.portee(Regles.taille(0)), 1.1

-- 5. Les deux boutons de Roblox. Éteints : client/Feu.luau les allume pour ceux qui sont assis.
O.invite(feu.Lueur, "Griller", "Griller une guimauve", "Feu de camp").Enabled = false
O.invite(feu.Lueur, "Question", "Autre question", "Feu de camp", true).Enabled = false

return function(carte)
	local f = carte.Coins.Feu
	assert(f.Lueur.PointLight and #f.Braises:GetChildren() == 8 and f:FindFirstChild("Coussin" .. Regles.PLACES))
	for _, flamme in f.Flammes:GetChildren() do
		assert(flamme.Pivot)
	end
end
