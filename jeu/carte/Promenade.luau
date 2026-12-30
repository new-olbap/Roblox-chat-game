-- Le long de la promenade : lampadaires et bancs tournés vers la fête, parterres carrés ; et les trois terrains des grandes attractions à venir.
local O = require("./outils")
local CFrame, V, A = O.CFrame, O.V, O.A
local promenade = O.lieu("Promenade")

-- Un lampadaire et son banc, au bord extérieur du chemin. « sens » : de quel côté du lampadaire va le banc.
local HALTES = {
	{ -140.5, -88, 0 }, { -140.5, -46, 0 }, { -140.5, 44, 1 }, { -140.5, 92, 1 },
	{ 140.5, -88, 1 }, { 140.5, -46, 1 }, { 140.5, 46, 0 }, { 140.5, 127, 1 },
	{ -84, -132.5, 1 }, { -30, -132.5, 1 }, { 30, -132.5, -1 }, { 84, -132.5, -1 },
	{ -84, 148.5, 1 }, { -24, 148.5, 1 }, { 24, 148.5, -1 }, { 84, 148.5, -1 },
}
for i, h in HALTES do
	local pied = CFrame.new(h[1], 0, h[2])
	O.pose("Lampadaire", "Promenade", pied, O.CHAUD, 0.75)
	O.cyl(promenade, 0.8, 12.6, pied * CFrame.new(0, 6.3, 0), O.GRENAT)
	O.lumiere(O.ampoule(promenade, 1.8, pied * CFrame.new(0, 13.3, 0), O.CHAUD), O.CHAUD, 34, 0.8)
	if h[3] ~= 0 then
		local cote = math.abs(h[1]) == 140.5 -- à gauche ou à droite de la fête ; sinon, devant ou derrière
		local place = V(h[1], 0, h[2]) + (if cote then V(math.sign(h[1]), 0, 7 * h[3]) else V(7 * h[3], 0, math.sign(h[2])))
		O.banc(promenade, "Promenade", O.viser(place, if cote then V(0, 0, place.Z) else V(place.X, 0, 0)), O.couleur(i))
	end
end
-- Des parterres carrés, bordés de planches, aux angles des chemins.
for i, p in { { -41, 54 }, { 42.5, 52.5 }, { -20, 90 }, { 14, 90 }, { 66, -46 }, { -124, 14 }, { 124, 16 }, { -44, 130 }, { 44, 130 }, { -20, -118 }, { 20, -118 } } do
	local cadre = CFrame.new(p[1], 0, p[2])
	O.pose("Parterre", "Promenade", cadre * A(0, i % 4 * math.pi / 2, 0), O.couleur(i))
	O.P(promenade, V(7, 1, 7), cadre * CFrame.new(0, 0.5, 0), O.hex("C98A55"))
end

-- Les terrains gardés. Chaque panneau s'en ira le jour où son attraction ouvrira ; il regarde la promenade.
for _, t in { { "Montagnes", 0, -139, 180, "MONTAGNES RUSSES" }, { "Maison", -124, -86, 90, "MAISON HANTÉE" }, { "Autos", 124, -86, -90, "AUTOS TAMPONNEUSES" } } do
	local cadre = CFrame.new(t[2], 0, t[3]) * A(0, math.rad(t[4]), 0)
	O.pose("Chantier" .. t[1], "Promenade", cadre)
	O.P(promenade, V(24, 3.4, 1), cadre * CFrame.new(0, 1.7, 0), O.BLANC)
	O.enseigne(O.P(promenade, V(15, 4.6, 0.6), cadre * CFrame.new(0, 6.6, 0), O.SOMBRE), t[5] .. " : BIENTÔT", O.JAUNE)
	O.P(promenade, V(5.8, 2.6, 2.8), cadre * CFrame.new(10.9, 1.3, 3.5), O.hex("C98A55"))
	O.P(promenade, V(1.8, 1.8, 1.8), cadre * CFrame.new(10.4, 3.5, 3.5), O.hex("C98A55"))
end

-- Trois poteaux à flèches : où, puis l'angle de chaque flèche, vu du dessus (0 : vers la droite de la carte, 90 : vers le fond).
for _, p in {
	{ 17, 27, Colline = 175, Etang = 8, Labyrinthe = -20, Promenade = 90 }, -- à l'arrivée
	{ -66.5, 10.5, Colline = 180, Promenade = 180, Labyrinthe = -15, Etang = 0 },
	{ 78.5, 12.5, Etang = 0, Promenade = 0, Labyrinthe = -45, Colline = 180 },
} do
	local pied = CFrame.new(p[1], 0, p[2])
	O.pose("PoteauFleches", "Promenade", pied)
	O.P(promenade, V(0.7, 10, 0.7), pied * CFrame.new(0, 5, 0), O.hex("A8623A"))
	for i, nom in { "Colline", "Etang", "Labyrinthe", "Promenade" } do
		local fleche = pied * CFrame.new(0, 9.9 - 1.5 * i, 0) * A(0, math.rad(p[nom]), 0) * CFrame.new(2.6, 0, 0)
		O.pose("Fleche" .. nom, "Promenade", fleche)
		O.P(promenade, V(6.4, 1.2, 0.3), fleche, O.hex("C98A55"), { fantome = true })
	end
end

return nil
