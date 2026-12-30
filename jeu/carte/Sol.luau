-- Herbe, chemins, clôture, immeubles au loin.
local O = require("./outils")
local CHEMINS = require("./chemins")
local CFrame, V, A = O.CFrame, O.V, O.A
local P, cyl, pose = O.P, O.cyl, O.pose

local decor = O.lieu("Decor")
local MILIEU = CFrame.new(0, 0, -20) -- le terrain va plus loin derrière la grande roue que devant l'entrée
P(decor, V(800, 4, 800), MILIEU * CFrame.new(0, -2.5, 0), O.SOMBRE, { nom = "Sol", ombre = false }) -- la ville, un peu plus bas
P(decor, V(372, 4, 372), MILIEU * CFrame.new(0, -2, 0), O.HERBE, { nom = "Sol" })
pose("Pelouse", "Decor", CFrame.new())
pose("Chemins", "Decor", CFrame.new())
for _, c in CHEMINS do
	for i, point in c.points do
		local suivant = c.points[i + 1] or if c.ferme then c.points[1] else nil
		if suivant then
			local a, b = V(point[1], 0, point[2]), V(suivant[1], 0, suivant[2])
			P(decor, V(c.largeur, 0.18, (b - a).Magnitude + 0.5), O.viser((a + b) / 2, b) * CFrame.new(0, 0.09, 0), O.ALLEE, { nom = "Chemin", ombre = false })
		end
	end
end
pose("Place", "Decor", CFrame.new())
cyl(decor, 84, 0.2, CFrame.new(0, 0.1, 0), O.CHEMIN)
-- L'anneau rouge est un disque qui dépasse sous un autre.
cyl(decor, 46, 0.24, CFrame.new(0, 0.14, 0), O.ROUGE)
cyl(decor, 44.6, 0.28, CFrame.new(0, 0.16, 0), O.CHEMIN)

-- Clôture, et mur invisible juste derrière. Une ampoule tous les trois poteaux. Le dernier poteau d'un côté est le premier du suivant.
for i = 0, 3 do
	local cote = MILIEU * A(0, i * math.pi / 2, 0)
	P(decor, V(362, 60, 2), cote * CFrame.new(0, 30, -179), O.NUIT, { trans = 1, ombre = false, nom = "Limite" })
	for j = -17, 17 do
		local poteau = cote * CFrame.new(j * 10.4, 0, -17 * 10.4)
		if j < 17 then
			P(decor, V(1, 6, 1), poteau * CFrame.new(0, 3, 0), O.GRENAT)
			pose("Cloture", "Decor", poteau)
			P(decor, V(10.4, 0.5, 0.5), poteau * CFrame.new(5.2, 4.6, 0), O.FIL)
			if j % 3 == 0 then
				pose("AmpouleCloture", "Decor", poteau)
				O.ampoule(decor, 1, poteau * CFrame.new(0, 6.6, 0), O.CHAUD)
			end
		end
	end
end

-- Immeubles : toujours les mêmes tailles « au hasard ». Trois fenêtres allumées sur dix : la ville reste un fond discret.
local FENETRE = O.hex("C79A66")
local alea = 12345
local function hasard(): number
	alea = (alea * 16807) % 2147483647
	return alea / 2147483647
end
for i = 0, 47 do
	local angle = i / 48 * 2 * math.pi
	local hauteur = 40 + hasard() * 70
	local cadre = MILIEU * A(0, angle, 0) * CFrame.new(0, hauteur / 2 - 2, -(290 + hasard() * 25))
	local genre = if hauteur < 62 then "A" elseif hauteur < 86 then "B" else "C"
	pose("Immeuble" .. genre, "Decor", MILIEU * A(0, angle, 0) * CFrame.new(0, -2, -(290 + (i * 7) % 20)), nil, 1.3)
	P(decor, V(30, hauteur, 20), cadre, O.SOMBRE, { ombre = false, fantome = true })
	for k = 1, 5 do
		if (i * 7 + k * 3) % 10 < 3 then
			local fenetre = cadre * CFrame.new((k % 3 - 1) * 8, hauteur / 2 - 6 - k * 5, 10.2)
			P(decor, V(2.4, 2.4, 0.4), fenetre, FENETRE, { neon = true, fantome = true })
		end
	end
end

return nil
