-- L'étang : de l'eau jusqu'aux chevilles, un ponton avec deux bancs face à face, et des petits canards que src/client/Etang.luau fait nager.
local O = require("./outils")
local CFrame, V, A = O.CFrame, O.V, O.A
local P = O.P
local etang = O.lieu("Etang")
local BOIS, PIERRE, EAU = O.hex("C98A55"), O.hex("9A9388"), O.hex("2F7F9A")

local milieu = CFrame.new(157.5, 0, 6)
O.pose("Etang", "Etang", milieu) -- mêmes tailles dans blender/pieces/Etang.py
P(etang, V(33, 0.6, 67), milieu * CFrame.new(0, 0.3, 0), EAU, { nom = "Eau", fantome = true, ombre = false })
-- Le bord : huit pierres, qu'on enjambe.
local BORD = { { -8, -34 }, { 8, -34 }, { 17, -25 }, { 17, 25 }, { 8, 34 }, { -8, 34 }, { -17, 25 }, { -17, -25 } }
for i, a in BORD do -- le dernier longe le chemin : le ponton passe par-dessus
	local b = BORD[i % #BORD + 1]
	O.barre(etang, (milieu * CFrame.new(a[1], 0.5, a[2])).Position, (milieu * CFrame.new(b[1], 0.5, b[2])).Position, 1, PIERRE)
end
-- Le ponton : deux marches, une passerelle, puis un carré avec les bancs.
P(etang, V(2, 0.6, 8), milieu * CFrame.new(-18, 0.3, 0), BOIS)
P(etang, V(14, 1.2, 8), milieu * CFrame.new(-10, 0.6, 0), BOIS)
P(etang, V(17, 1.2, 19), milieu * CFrame.new(5, 0.6, 0), BOIS)
for i, b in { { 5, -7, math.pi }, { 11.5, 5, math.pi / 2 } } do -- x, z, angle
	O.banc(etang, "Etang", milieu * CFrame.new(b[1], 1.2, b[2]) * A(0, b[3], 0), O.couleur(i + 1))
end
local lanterne = milieu * CFrame.new(12.4, 1.2, 0)
O.pose("LanternePonton", "Etang", lanterne)
O.cyl(etang, 0.5, 6.5, lanterne * CFrame.new(0, 3.25, 0), O.GRENAT)
O.lumiere(O.ampoule(etang, 1, lanterne * CFrame.new(-1.4, 5.6, 0), O.CHAUD), O.CHAUD, 28, 1)

-- Chacun nage en rond autour de son « Centre » ; l'attribut « Rayon » dit à quelle distance.
local canards = O.modele("Canards", etang)
for i, c in { { -1, -23, 7 }, { -1, -23, 3.5 }, { -2, 23, 6.5 }, { -2, 23, 3 } } do
	local nom, rond = "Canard" .. i, milieu * CFrame.new(c[1], 0.6, c[2]) * A(0, i * 1.7, 0)
	local canard = O.modele(nom, canards)
	canard:SetAttribute("Rayon", c[3])
	P(canard, V(0.2, 0.2, 0.2), rond, O.JAUNE, { nom = "Centre", trans = 1, fantome = true })
	local place = rond * CFrame.new(c[3], 0, 0)
	O.pose("PetitCanard", "Etang/Canards/" .. nom, place, nil, if i == 2 or i == 4 then 0.65 else 1)
	O.boule(canard, 1.8, place * CFrame.new(0, 0.6, 0), O.JAUNE, { fantome = true })
end

return nil
