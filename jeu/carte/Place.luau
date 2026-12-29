-- Autour du porte-voix : bancs en cercle, tables, lampadaires et guirlandes.
local O = require("./outils")
local CFrame, V, A = O.CFrame, O.V, O.A
local P, cyl, pose, couleur = O.P, O.cyl, O.pose, O.couleur
local pi = math.pi
local place = O.lieu("Place")

for i = 0, 7 do
	local a = i / 8 * 2 * pi + pi / 8
	local cadre = O.viser(V(math.sin(a) * 20.5, 0, math.cos(a) * 20.5), V(0, 0, 0)) -- 6,4 studs entre deux bancs : on passe à deux
	pose("Banc", "Place", cadre, couleur(i))
	P(place, V(9, 0.8, 2.6), cadre * CFrame.new(0, 1.6, 0), couleur(i))
	P(place, V(9, 2.4, 0.6), cadre * CFrame.new(0, 3.4, 1.2), couleur(i))
	for _, x in { -3.6, 3.6 } do
		P(place, V(0.8, 1.3, 2.2), cadre * CFrame.new(x, 0.65, 0), O.BLANC)
	end
	for _, x in { -3, 0, 3 } do
		O.siegeLibre(place, V(2.4, 0.3, 2.2), cadre * CFrame.new(x, 2.1, -0.1))
	end
end

for _, q in { { -31, 31 }, { 31, 31 }, { -31, -29 }, { 31, -29 } } do
	local cadre = CFrame.new(q[1], 0, q[2])
	pose("Table", "Place", cadre, if q[1] * q[2] > 0 then O.ROSE else O.CYAN)
	cyl(place, 4.6, 1.2, cadre * CFrame.new(0, 3, 0), O.BLANC)
	cyl(place, 0.9, 2.6, cadre * CFrame.new(0, 1.3, 0), O.VIOLET)
	for k = 0, 3 do
		local tabouret = cadre * A(0, k * pi / 2, 0) * CFrame.new(0, 1, -4.4)
		cyl(place, 2.4, 1.8, tabouret * CFrame.new(0, -0.1, 0), couleur(k))
		O.siegeLibre(place, V(2, 0.3, 2), tabouret * CFrame.new(0, 0.95, 0) * A(0, pi, 0))
	end
end

local sommets = {}
for i = 0, 7 do
	local a = (i + 0.5) / 8 * 2 * pi
	local sommet = V(math.sin(a) * 40, 17, math.cos(a) * 40)
	table.insert(sommets, sommet)
	pose("Lampadaire", "Place", A(0, a, 0) * CFrame.new(0, 0, 40), couleur(i))
	cyl(place, 0.9, 17, CFrame.new(sommet - V(0, 8.5, 0)), O.VIOLET)
	O.lumiere(O.ampoule(place, 2.2, CFrame.new(sommet + V(0, 0.8, 0)), couleur(i)), couleur(i), 34, 1.2)
end
for i, sommet in sommets do
	local suivant = sommets[i % 8 + 1]
	pose("Guirlande", "Place", O.viser(sommet, suivant))
	O.guirlande(place, sommet, suivant, 9, 4)
end

return nil
