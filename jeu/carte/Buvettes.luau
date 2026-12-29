-- Quatre buvettes entre les pôles : décoratives pour l'instant.
local O = require("./outils")
local CFrame, V = O.CFrame, O.V
local P, pose = O.P, O.pose
local BUVETTES = {
	{ x = -38, z = -62, couleur = O.ROSE, titre = "BARBE À PAPA", plat = "Barbapapa" },
	{ x = 40, z = -64, couleur = O.JAUNE, titre = "POP-CORN", plat = "Popcorn" },
	{ x = -34, z = 74, couleur = O.CYAN, titre = "CRÊPES", plat = "Crepe" },
	{ x = 36, z = 74, couleur = O.VIOLET, titre = "GAUFRES", plat = "Gaufre" },
}

local decor = O.lieu("Decor")
for i, b in BUVETTES do
	local buvette = O.modele("Buvette" .. i, decor)
	local chemin = "Decor/Buvette" .. i
	local cadre = O.viser(V(b.x, 0, b.z), V(0, 0, if b.z > 0 then 50 else 0))
	pose("Buvette", chemin, cadre, b.couleur)
	pose("Enseigne" .. i, chemin, cadre * CFrame.new(0, 14.6, -3))
	P(buvette, V(14, 3.6, 2.4), cadre * CFrame.new(0, 1.8, 0), b.couleur)
	P(buvette, V(15, 0.5, 3.2), cadre * CFrame.new(0, 3.8, 0), O.BLANC)
	P(buvette, V(14, 11, 0.8), cadre * CFrame.new(0, 5.5, 8), O.VIOLET)
	for _, x in { -7, 7 } do
		P(buvette, V(0.8, 11, 8), cadre * CFrame.new(x, 5.5, 4), b.couleur)
	end
	O.auvent(buvette, cadre * CFrame.new(0, 0, 3), 15, 12, 11.6, b.couleur)
	O.enseigne(P(buvette, V(13, 3, 0.8), cadre * CFrame.new(0, 14.6, -3), O.SOMBRE), b.titre, O.BLANC)
	for k = -2, 2 do
		local q = cadre * CFrame.new(k * 2.4, 4, 0)
		pose(b.plat, chemin, q, O.couleur(k + i))
		O.cyl(buvette, 0.9, 1.2, q * CFrame.new(0, 0.6, 0), if k % 2 == 0 then O.ROSE else O.BLANC, { fantome = true })
		O.boule(buvette, 1.5, q * CFrame.new(0, 1.8, 0), O.couleur(k + i), { fantome = true })
	end
	O.lumiere(O.ampoule(buvette, 0.7, cadre * CFrame.new(0, 8.5, 2), O.BLANC), b.couleur, 24, 1.6)
end

return nil
