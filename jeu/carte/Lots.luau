-- Comptoir des lots, et accessoires à gagner (ils servent aussi de vitrine).
local O = require("./outils")
local CFrame, V, A = O.CFrame, O.V, O.A
local P, cyl, pose, couleur = O.P, O.cyl, O.pose, O.couleur
local pi = math.pi
local HAUT, DOS = "HatAttachment", "BodyBackAttachment"

-- 1. Accessoires. Chaque bloc : { taille, cadre, couleur, néon ? }
local oreilles = {
	{ V(1.5, 0.15, 0.3), CFrame.new(), O.SOMBRE },
	{ V(0.5, 0.6, 0.15), CFrame.new(-0.5, 0.35, 0) * A(0, 0, 0.35), O.ROSE, true },
	{ V(0.5, 0.6, 0.15), CFrame.new(0.5, 0.35, 0) * A(0, 0, -0.35), O.ROSE, true },
}
local couronne, halo = {}, {}
for i = 0, 7 do
	local tour = A(0, i / 8 * 2 * pi, 0)
	table.insert(couronne, { V(0.52, 0.35, 0.12), tour * CFrame.new(0, 0, -0.6), O.JAUNE })
	if i % 2 == 0 then
		table.insert(couronne, { V(0.22, 0.5, 0.12), tour * CFrame.new(0, 0.35, -0.6), couleur(i / 2), true })
	end
end
for i = 0, 11 do
	table.insert(halo, { V(0.42, 0.16, 0.16), A(0, i / 12 * 2 * pi, 0) * CFrame.new(0, 0, -0.75), O.CYAN, true })
end
local ailes = { { V(0.4, 1, 0.2), CFrame.new(), O.SOMBRE } }
for _, cote in { -1, 1 } do
	for k = 0, 3 do
		local plume = CFrame.new(cote * (0.55 + k * 0.5), 0.7 - k * 0.32, 0.12) * A(0, 0, -cote * (0.5 + k * 0.32))
		table.insert(ailes, { V(0.3, 2.2 - k * 0.35, 0.12), plume, if k % 2 == 0 then O.CYAN else O.VIOLET, true })
	end
end

-- Un accessoire = un modèle Blender du même nom, demandé par construire.luau. « decalage » : par rapport à l'attache du corps.
local ACCESSOIRES = {
	{ nom = "Halo", attache = HAUT, decalage = V(0, -0.9, 0), blocs = halo },
	{ nom = "Couronne", attache = HAUT, decalage = V(0, -0.1, 0), blocs = couronne },
	{ nom = "Oreilles", attache = HAUT, decalage = V(0, -0.1, 0), blocs = oreilles },
	{ nom = "Ailes", attache = DOS, decalage = V(0, 0, -0.3), blocs = ailes },
}
local dossier = O.creer("Folder", O.jeu:GetService("ServerStorage"), { Name = "Accessoires" })
for _, d in ACCESSOIRES do
	local accessoire = O.creer("Accessory", dossier, { Name = d.nom })
	local poignee = P(accessoire, V(0.2, 0.2, 0.2), CFrame.new(), O.BLANC, { nom = "Handle", trans = 1, ancre = false, fantome = true })
	poignee.Massless = true
	O.creer("Attachment", poignee, { Name = d.attache, CFrame = CFrame.new(d.decalage) })
	for _, bloc in d.blocs do
		local p = P(accessoire, bloc[1], bloc[2], bloc[3], { neon = bloc[4], ancre = false, fantome = true })
		p.Massless = true
		O.creer("Weld", p, { Part0 = poignee, Part1 = p, C0 = bloc[2] })
	end
end

-- 2. Comptoir
local lots = O.lieu("Lots")
local cadre = O.viser(V(64, 0, 34), V(0, 0, 8))
pose("StandLots", "Lots", cadre)
local comptoir = P(lots, V(24, 3.4, 3), cadre * CFrame.new(0, 1.7, 0), O.ROSE, { nom = "Comptoir" })
O.invite(comptoir, "Ouvrir", "Voir les lots", "Comptoir des lots")
P(lots, V(25, 0.5, 4), cadre * CFrame.new(0, 3.6, 0), O.BLANC)
P(lots, V(24, 16, 1), cadre * CFrame.new(0, 8, 11), O.VIOLET)
for _, x in { -12, 12 } do
	P(lots, V(1, 16, 12), cadre * CFrame.new(x, 8, 5.5), O.CYAN)
	cyl(lots, 0.9, 15, cadre * CFrame.new(x, 7.5, -3), O.BLANC)
end
O.auvent(lots, cadre * CFrame.new(0, 0, 4), 26, 16, 16.5, O.CYAN)
O.enseigne(P(lots, V(20, 5, 1), cadre * CFrame.new(0, 21, -4), O.SOMBRE), "LOTS À GAGNER", O.JAUNE)
P(lots, V(21, 0.6, 1.4), cadre * CFrame.new(0, 23.8, -4), O.ROSE, { neon = true })

-- 3. Vitrine : les accessoires en grand, chacun sur son socle. Chacun son modèle : src/client/Lots.luau les fait sautiller.
local ECHELLE = 1.9
local vitrines = O.modele("Vitrine", lots)
for i, lot in { { "Oreilles", oreilles, 6.4 }, { "Couronne", couronne, 6.4 }, { "Halo", halo, 6.4 }, { "Ailes", ailes, 7.4 } } do
	local socle = cadre * CFrame.new(-8 + (i - 1) * 5.3, 0, 3.4)
	local vitrine = socle * CFrame.new(0, lot[3], 0)
	local modele = O.modele(lot[1], vitrines)
	pose(lot[1], "Lots/Vitrine/" .. lot[1], vitrine, nil, ECHELLE)
	cyl(lots, 3.4, 5, socle * CFrame.new(0, 2.5, 0), O.BLANC)
	for _, bloc in lot[2] do
		local place, rotation = bloc[2].Position, bloc[2] - bloc[2].Position
		P(modele, bloc[1] * ECHELLE, vitrine * CFrame.new(place * ECHELLE) * rotation, bloc[3], { neon = bloc[4], fantome = true })
	end
end
O.lumiere(O.ampoule(lots, 0.8, cadre * CFrame.new(0, 13, 3), O.BLANC), O.BLANC, 30, 1.5)

return function(carte, jeu)
	assert(carte.Lots.Comptoir.Ouvrir)
	for _, lot in require("../src/commun/Config").LOTS do
		assert(lot.genre ~= "accessoire" or jeu:GetService("ServerStorage").Accessoires[lot.cle])
	end
end
