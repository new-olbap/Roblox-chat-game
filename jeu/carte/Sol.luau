-- Sol, chemins, clôture, immeubles au loin.
local O = require("./outils")
local CFrame, V, A = O.CFrame, O.V, O.A
local P, cyl, pose, couleur = O.P, O.cyl, O.pose, O.couleur

local decor = O.lieu("Decor")
pose("Place", "Decor", CFrame.new())
P(decor, V(300, 4, 300), CFrame.new(0, -2, 0), O.NUIT, { nom = "Sol" })
cyl(decor, 84, 0.2, CFrame.new(0, 0.1, 0), O.CHEMIN)
-- Le cercle de néon est un disque qui dépasse sous un autre.
cyl(decor, 46, 0.24, CFrame.new(0, 0.14, 0), O.VIOLET, { neon = true })
cyl(decor, 44.6, 0.28, CFrame.new(0, 0.16, 0), O.CHEMIN)
for _, c in { { 0, -58, 14, 40 }, { -52, -14, 42, 12 }, { 52, -14, 42, 12 }, { 0, 48, 14, 34 } } do
	P(decor, V(c[3], 0.16, c[4]), CFrame.new(c[1], 0.09, c[2]), O.CHEMIN)
end

-- Clôture, et mur invisible juste derrière
for i = 0, 3 do
	local cote = A(0, i * math.pi / 2, 0)
	P(decor, V(260, 60, 2), cote * CFrame.new(0, 30, -130), O.NUIT, { trans = 1, ombre = false, nom = "Limite" })
	for j = -12, 12 do
		local poteau = cote * CFrame.new(j * 10.4, 0, -128)
		P(decor, V(1, 6, 1), poteau * CFrame.new(0, 3, 0), O.VIOLET)
		O.ampoule(decor, 1.2, poteau * CFrame.new(0, 6.6, 0), couleur(j + i))
		if j < 12 then
			pose("Cloture", "Decor", poteau, couleur(j + i))
			P(decor, V(10.4, 0.5, 0.5), poteau * CFrame.new(5.2, 4.6, 0), O.ROSE, { neon = true })
		end
	end
end

-- Immeubles : toujours les mêmes tailles « au hasard »
local alea = 12345
local function hasard(): number
	alea = (alea * 16807) % 2147483647
	return alea / 2147483647
end
for i = 0, 47 do
	local angle = i / 48 * 2 * math.pi
	local hauteur = 30 + hasard() * 55
	local cadre = A(0, angle, 0) * CFrame.new(0, hauteur / 2 - 2, -(215 + hasard() * 25))
	local genre = if hauteur < 48 then "A" elseif hauteur < 66 then "B" else "C"
	pose("Immeuble" .. genre, "Decor", A(0, angle, 0) * CFrame.new(0, -2, -(215 + (i * 7) % 20)), couleur(i))
	P(decor, V(24, hauteur, 16), cadre, O.SOMBRE, { ombre = false, fantome = true })
	for k = 1, 5 do -- fenêtres
		local fenetre = cadre * CFrame.new((k % 3 - 1) * 6.5, hauteur / 2 - 6 - k * 4.5, 8.2)
		P(decor, V(2.4, 2.4, 0.4), fenetre, couleur(i + k), { neon = true, fantome = true })
	end
end

return nil
