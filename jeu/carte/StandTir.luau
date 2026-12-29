-- Stand de tir : quatre lignes côte à côte, pour discuter en jouant.
local O = require("./outils")
local CFrame, V, A = O.CFrame, O.V, O.A
local P, cyl, boule, pose, couleur = O.P, O.cyl, O.boule, O.pose, O.couleur
local pi = math.pi
local LARGEUR = 44

local stand = O.lieu("StandTir")
local cadre = O.viser(V(74, 0, -20), V(0, 0, -20))
pose("StandTir", "StandTir", cadre)
P(stand, V(LARGEUR, 1, 20), cadre * CFrame.new(0, 0.3, 8), O.SOMBRE)
P(stand, V(LARGEUR, 18, 1), cadre * CFrame.new(0, 9, 18), O.VIOLET)
for _, x in { -LARGEUR / 2, LARGEUR / 2 } do
	P(stand, V(1, 18, 19), cadre * CFrame.new(x, 9, 8.5), O.ROSE)
	cyl(stand, 1, 17, cadre * CFrame.new(x, 8.5, -5), O.BLANC)
end
P(stand, V(LARGEUR, 3.4, 2.4), cadre * CFrame.new(0, 1.7, 0), O.CYAN)
P(stand, V(LARGEUR + 1, 0.5, 3.2), cadre * CFrame.new(0, 3.6, 0), O.BLANC)
P(stand, V(LARGEUR, 0.4, 0.4), cadre * CFrame.new(0, 3.2, -1.5), O.JAUNE, { neon = true, fantome = true })
O.auvent(stand, cadre * CFrame.new(0, 0, 5), LARGEUR + 2, 24, 18.5, O.ROSE)
O.enseigne(P(stand, V(30, 6, 1), cadre * CFrame.new(0, 24, -6), O.SOMBRE), "STAND DE TIR", O.CYAN)
P(stand, V(31, 0.6, 1.4), cadre * CFrame.new(0, 27.3, -6), O.JAUNE, { neon = true })
P(stand, V(31, 0.6, 1.4), cadre * CFrame.new(0, 20.7, -6), O.JAUNE, { neon = true })

local lignes = O.modele("Lignes", stand)
for i = 1, 4 do
	local c = cadre * CFrame.new((i - 2.5) * 11, 0, 0)
	local ligne = O.modele("Ligne" .. i, lignes)
	local chemin = "StandTir/Lignes/Ligne" .. i
	local sol = P(ligne, V(8, 0.3, 6), c * CFrame.new(0, 0.25, -5), couleur(i - 1), { nom = "Sol", neon = true, trans = 0.35, ombre = false })
	O.invite(sol, "Jouer", "Jouer (20 pièces)", "Stand de tir")
	-- Place de la caméra pendant la partie
	local vue = O.viser((c * CFrame.new(0, 8.4, -1)).Position, (c * CFrame.new(0, 8.4, 16)).Position)
	P(ligne, V(1, 1, 1), vue, O.BLANC, { nom = "Vue", trans = 1, fantome = true })
	if i < 4 then
		P(ligne, V(0.5, 7, 14), c * CFrame.new(5.5, 4, 10), O.SOMBRE)
	end
	for _, y in { 5.6, 9.8 } do
		P(ligne, V(9.6, 0.5, 1), c * CFrame.new(0, y - 1.9, 16), O.BLANC)
	end

	local cibles = O.modele("Cibles", ligne)
	for rangee = 0, 1 do
		for k = -1, 1 do
			local nom = "Cible" .. (rangee * 3 + k + 2)
			local cible = O.modele(nom, cibles)
			local q = c * CFrame.new(k * 3.2, 5.6 + rangee * 4.2, 15.6)
			pose("Cible", chemin .. "/Cibles/" .. nom, q)
			P(cible, V(0.6, 2.9, 2.9), q * A(0, pi / 2, 0), O.hex("463C6E"), { nom = "Disque", forme = "Cylinder", solide = false })
			P(cible, V(0.7, 1.1, 1.1), q * A(0, pi / 2, 0) * CFrame.new(0.1, 0, 0), O.BLANC, { nom = "Coeur", forme = "Cylinder", solide = false })
			O.creer("ClickDetector", cible, { MaxActivationDistance = 48 })
		end
	end
	pose("Pistolet", chemin, c * CFrame.new(2.8, 4.4, 0) * A(0, pi, 0), couleur(i - 1))
	P(ligne, V(1.4, 0.8, 4.4), c * CFrame.new(2.8, 4.4, 0), couleur(i - 1), { nom = "Pistolet", neon = true, fantome = true })
end

-- Peluches au plafond
for i = 0, 8 do
	local q = cadre * CFrame.new(-18 + i * 4.5, 14.6, 16.2)
	pose("Peluche", "StandTir", q, couleur(i))
	boule(stand, 2.2, q, couleur(i), { fantome = true })
	boule(stand, 1.6, q * CFrame.new(0, 1.5, 0), couleur(i), { fantome = true })
	for _, x in { -0.6, 0.6 } do
		boule(stand, 0.7, q * CFrame.new(x, 2.3, 0), couleur(i), { fantome = true })
	end
end
for _, x in { -12, 12 } do
	O.lumiere(O.ampoule(stand, 0.8, cadre * CFrame.new(x, 14, 5), O.BLANC), O.BLANC, 30, 1.3)
end

return function(carte)
	local relues = carte.StandTir.Lignes:GetChildren()
	assert(#relues == 4)
	for _, ligne in relues do
		assert(ligne.Sol:FindFirstChildOfClass("ProximityPrompt") and ligne.Vue and #ligne.Cibles:GetChildren() == 6)
	end
end
