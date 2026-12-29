-- Autour du porte-voix : bancs en cercle, tables, lampadaires et guirlandes.
local O = require("./outils")
local FAISCEAU = require("../src/commun/Ambiance").FAISCEAU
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

-- Chaque lampadaire et chaque guirlande a son Model : src/client/Ambiance.luau balance les guirlandes,
-- src/client/Spectacle.luau change les couleurs et sort les faisceaux.
local lampadaires, guirlandes = O.modele("Lampadaires", place), O.modele("Guirlandes", place)
local sommets = {}
for i = 0, 7 do
	local nom = "Lampadaire" .. i + 1
	local lampadaire = O.modele(nom, lampadaires)
	local pied = A(0, (i + 0.5) / 8 * 2 * pi, 0) * CFrame.new(0, 0, 40)
	local sommet = pied * CFrame.new(0, 17, 0)
	table.insert(sommets, sommet.Position)
	pose("Lampadaire", "Place/Lampadaires/" .. nom, pied, couleur(i))
	cyl(lampadaire, 0.9, 17, pied * CFrame.new(0, 8.5, 0), O.VIOLET)
	O.lumiere(O.ampoule(lampadaire, 2.2, sommet * CFrame.new(0, 0.8, 0), couleur(i)), couleur(i), 34, 1.2)
	-- Le faisceau attend le spectacle dans le globe, minuscule : personne ne le voit, même dans Studio.
	local faisceau = O.modele("Faisceau", lampadaire)
	faisceau:SetAttribute("Attache", sommet)
	pose("Faisceau", `Place/Lampadaires/{nom}/Faisceau`, sommet, couleur(i), 1 / FAISCEAU)
	cyl(faisceau, 0.02, 1.3, sommet * CFrame.new(0, 0.65, 0), couleur(i), { neon = true, fantome = true })
end
for i, sommet in sommets do
	local suivant = sommets[i % 8 + 1]
	local nom = "Guirlande" .. i
	local guirlande = O.modele(nom, guirlandes)
	local milieu = O.viser((sommet + suivant) / 2, suivant) -- son axe Z passe par les deux bouts
	guirlande:SetAttribute("Attache", milieu)
	pose("Guirlande", "Place/Guirlandes/" .. nom, milieu)
	O.guirlande(guirlande, sommet, suivant, 5, 4)
end

return nil
