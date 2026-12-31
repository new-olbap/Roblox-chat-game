-- Grande roue : douze cabines. src/client/Roue.luau la fait tourner.
local O = require("./outils")
local Roue = require("../src/commun/Roue")
local CFrame, V, A = O.CFrame, O.V, O.A
local P, pose, barre, ampoule, couleur = O.P, O.pose, O.barre, O.ampoule, O.couleur
-- Des ampoules rouges, et une sur trois bleu canard : la roue reste ce qui brille le plus dans la fête.
local function teinte(i: number): any
	return if i % 3 == 0 then O.CANARD else O.ROUGE
end
local pi = math.pi
local RAYON, CABINES, Z = Roue.RAYON, Roue.CABINES, -94

local roue = O.modele("GrandeRoue", O.lieu("Attractions"))
roue:SetAttribute("Periode", Roue.TOUR)
roue:SetAttribute("AxeY", false)
local centre = CFrame.new(0, RAYON + 9, Z)
P(roue, V(1, 1, 1), centre, O.BLANC, { nom = "Centre", trans = 1, fantome = true })
local function surRoue(angle: number, rayon: number, z: number): any
	return centre * CFrame.new(math.cos(angle) * rayon, math.sin(angle) * rayon, z)
end

-- La partie qui tourne
local tourne = O.modele("Tourne", roue)
local cabines = O.modele("Cabines", roue)
for i = 0, 11 do
	pose("AmpoulesRoue", "Attractions/GrandeRoue/Tourne", centre * A(0, 0, (i + 0.25) / 6 * pi), teinte(i))
end
pose("RoueTourne", "Attractions/GrandeRoue/Tourne", centre)
pose("RoueSupport", "Attractions/GrandeRoue", CFrame.new(0, 0, Z))
for _, z in { -5, 5 } do
	for k, rayon in { RAYON, RAYON * 0.7 } do
		for i = 0, 23 do
			local a, b = i / 24 * 2 * pi, (i + 1) / 24 * 2 * pi
			local de, vers = surRoue(a, rayon, z).Position, surRoue(b, rayon, z).Position
			barre(tourne, de, vers, if k == 1 then 1 else 0.7, if k == 1 then O.ROUGE else O.GRENAT, { neon = k == 1, fantome = true })
		end
	end
	for i = 0, CABINES - 1 do
		local bout = surRoue(i / CABINES * 2 * pi, RAYON, z).Position
		barre(tourne, (centre * CFrame.new(0, 0, z)).Position, bout, 0.5, O.BLANC, { fantome = true })
		ampoule(tourne, 2.2, CFrame.new(bout) + V(0, 0, if z > 0 then 0.8 else -0.8), teinte(i)).Name = "Ampoule"
	end
	for _, cote in { -1, 1 } do -- les pieds, eux, ne tournent pas
		barre(roue, V(0, RAYON + 9, Z + z * 1.5), V(cote * 20, 0, Z + z * 2.2), 2, O.CANARD)
	end
end
P(tourne, V(14, 5, 5), centre * A(0, pi / 2, 0), O.DORE, { forme = "Cylinder", fantome = true })

for i = 0, CABINES - 1 do
	local nom = "Cabine" .. (i + 1)
	local accroche = surRoue(math.rad(Roue.place(i + 1)), RAYON, 0)
	local cabine = O.modele(nom, cabines)
	pose("Cabine", "Attractions/GrandeRoue/Cabines/" .. nom, accroche, couleur(i))
	P(cabine, V(0.5, 0.5, 10.4), accroche, O.BLANC, { nom = "Pivot", fantome = true })
	local plancher = accroche * CFrame.new(0, -6.2, 0)
	local decor = { fantome = true }
	P(cabine, V(8, 0.6, 7), plancher, couleur(i), decor)
	for _, x in { -3.8, 3.8 } do
		P(cabine, V(0.5, 2.6, 7), plancher * CFrame.new(x, 1.4, 0), couleur(i), decor)
	end
	for _, z in { -3.3, 3.3 } do
		P(cabine, V(8, 1.4, 0.4), plancher * CFrame.new(0, 0.9, z), O.BLANC, decor)
	end
	for _, x in { -3.6, 3.6 } do
		P(cabine, V(0.3, 5.6, 0.3), plancher * CFrame.new(x, 3.2, 0), O.BLANC, decor)
	end
	P(cabine, V(9, 0.6, 8), plancher * CFrame.new(0, 6.1, 0), couleur(i + 1), decor)
	for _, z in { -1.5, 1.5 } do -- deux banquettes, face à face
		O.siege(cabine, plancher * CFrame.new(-2.5, 1.1, z) * A(0, -pi / 2, 0))
		O.siege(cabine, plancher * CFrame.new(2.5, 1.1, z) * A(0, pi / 2, 0))
	end
end

local quai = P(roue, V(26, 1, 12), CFrame.new(0, 0.5, Z + 22), O.GRENAT, { nom = "Quai" })
O.invite(quai, "Rencontre", "Rencontrer quelqu'un", "Grande roue (gratuite)")
O.invite(quai, "Amis", "Avec mes amis", "Grande roue (gratuite)", true)
P(roue, V(26, 0.4, 0.4), CFrame.new(0, 1.1, Z + 28), O.CANARD, { fantome = true })
O.lumiere(ampoule(roue, 1, CFrame.new(0, 14, Z + 16), O.CHAUD), O.CHAUD, 48, 1.3)

return function(carte)
	O.controlerManege(carte.Attractions.GrandeRoue)
end
