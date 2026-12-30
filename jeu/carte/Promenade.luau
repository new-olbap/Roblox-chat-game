-- Le long de la promenade : lampadaires et bancs tournés vers la fête, parterres carrés ; et les trois terrains des grandes attractions à venir.
local O = require("./outils")
local CFrame, V, A = O.CFrame, O.V, O.A
local promenade = O.lieu("Promenade")

-- Un lampadaire et son banc, au bord extérieur du chemin. « sens » : de quel côté du lampadaire va le banc.
local HALTES = {
	{ -140.5, -88, 1 }, { -140.5, -46, 1 }, { -140.5, 44, 1 }, { -140.5, 92, 1 },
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
for i, p in { { -45, 58 }, { 47, 57 }, { -20, 90 }, { 14, 90 }, { 66, -46 }, { -124, 14 }, { 124, 16 }, { -44, 130 }, { 44, 130 }, { -20, -118 }, { 20, -118 } } do
	local cadre = CFrame.new(p[1], 0, p[2])
	O.pose("Parterre", "Promenade", cadre * A(0, i % 4 * math.pi / 2, 0), O.couleur(i))
	O.P(promenade, V(7, 1, 7), cadre * CFrame.new(0, 0.5, 0), O.hex("C98A55"))
end

-- Les terrains gardés. Chaque panneau s'en ira le jour où son attraction ouvrira ; il regarde la promenade.
for _, t in { { "Montagnes", 0, -139, 180 }, { "Maison", -124, -88, 90 }, { "Autos", 124, -88, -90 } } do
	local cadre = CFrame.new(t[2], 0, t[3]) * A(0, math.rad(t[4]), 0)
	O.pose("Chantier" .. t[1], "Promenade", cadre)
	O.P(promenade, V(24, 3.4, 1), cadre * CFrame.new(0, 1.7, 0), O.BLANC)
	O.P(promenade, V(15, 4.6, 0.6), cadre * CFrame.new(0, 6.6, 0), O.SOMBRE)
end

return nil
