-- Scène ouverte au centre de la place : on y parle au mégaphone. Tout le jeu est dans src/*/Megaphone.luau.
local O = require("./outils")
local CFrame, V, A = O.CFrame, O.V, O.A
local P, cyl, pose = O.P, O.cyl, O.pose
local pi = math.pi

local scene = O.lieu("Megaphone")
local FANTOME = { fantome = true }
local NEON = { fantome = true, neon = true }

-- 1. La scène, et une marche tout autour
pose("MegaphoneScene", "Megaphone", CFrame.new())
cyl(scene, 17, 0.6, CFrame.new(0, 0.3, 0), O.GRENAT)
cyl(scene, 14, 1.2, CFrame.new(0, 0.6, 0), O.ROUGE)
cyl(scene, 14.2, 0.2, CFrame.new(0, 1, 0), O.DORE, FANTOME)
-- Où se tient celui qui parle, face à l'entrée de la fête.
P(scene, V(1, 1, 1), CFrame.new(0, 1.2, 0) * A(0, pi, 0), O.BLANC, { nom = "Centre", trans = 1, fantome = true })
local micro = cyl(scene, 0.2, 4.2, CFrame.new(0, 3.3, 1.2), O.BLANC, { nom = "Micro", fantome = true })
O.boule(scene, 0.6, CFrame.new(0, 5.5, 1.1), O.GRENAT, FANTOME)
O.creer("Attachment", micro, { Name = "Prise", CFrame = micro.CFrame:ToObjectSpace(CFrame.new(-0.3, 4.5, 1.2)) }) -- sa main droite
-- On passe à travers les deux mâts : sinon, la caméra du parleur sursauterait en passant derrière.
for _, x in { -1, 1 } do
	O.barre(scene, V(x * 6, 1.2, 0), V(x * 5.2, 8.6, 0), 0.8, O.BLANC, FANTOME)
end

-- 2. Quatre bornes sur la marche, une par côté, pour entrer dans la file
local bornes = O.modele("Bornes", scene)
for i = 0, 3 do
	local borne = P(bornes, V(1, 2.2, 1), A(0, i * pi / 2 + pi / 4, 0) * CFrame.new(0, 1.7, -7.8), O.CANARD, { nom = "Borne" })
	O.invite(borne, "Prendre", "Prendre le mégaphone", "Scène ouverte")
end

-- 3. Les quatre écrans et leur toit
local ecrans = O.modele("Ecrans", scene)
pose("MegaphoneEcrans", "Megaphone/Ecrans", CFrame.new())
for i = 0, 3 do
	local cadre = A(0, i * pi / 2, 0) * CFrame.new(0, 11, -5.8)
	O.ecran(P(ecrans, V(11.6, 4.8, 0.4), cadre, O.SOMBRE, { nom = "Ecran", fantome = true }), {
		{ nom = "Haut", t = "MÉGAPHONE", x = 0.04, y = 0.05, w = 0.7, h = 0.2, c = O.JAUNE },
		{ nom = "Temps", t = "", x = 0.76, y = 0.05, w = 0.2, h = 0.2 },
		{ nom = "Milieu", t = "Parle à toute la fête !", x = 0.04, y = 0.27, w = 0.92, h = 0.35 },
		{ nom = "Compte", t = "", x = 0.04, y = 0.64, w = 0.92, h = 0.15, c = O.CANARD },
		{ nom = "Suite", t = "", x = 0.04, y = 0.81, w = 0.92, h = 0.15 },
	})
	P(ecrans, V(12, 0.4, 0.4), cadre * CFrame.new(0, -2.6, 0), O.DORE, FANTOME)
	P(ecrans, V(12, 0.4, 0.4), cadre * CFrame.new(0, 2.6, 0), O.ROUGE, FANTOME)
end
P(ecrans, V(12, 0.6, 12), CFrame.new(0, 13.8, 0), O.GRENAT, FANTOME)
O.lumiere(P(ecrans, V(3, 0.2, 3), CFrame.new(0, 8.6, 0), O.CHAUD, NEON), O.hex("FFE9C7"), 16, 1.4) -- éclaire le parleur

-- 4. Le porte-voix, que src/client/Megaphone.luau fait vivre, et ses six anneaux. L'anneau 1 est un peu plus bas que le 2, etc. :
-- l'aperçu Blender les reconnaît à leur place.
local moyeu = CFrame.new(0, 16.6, 0)
local tete = O.modele("Tete", scene)
pose("PorteVoix", "Megaphone/Tete", moyeu)
P(tete, V(1, 1, 1), moyeu, O.BLANC, { nom = "Pivot", trans = 1, fantome = true })
O.lumiere(O.boule(tete, 2.4, moyeu, O.GRENAT, FANTOME), O.CHAUD, 44, 1.1)
local ondes = O.modele("Ondes", scene)
for k = 1, 6 do
	O.modele("Onde" .. k, ondes)
	pose("MegaphoneOnde", "Megaphone/Ondes/Onde" .. k, moyeu + V(0, (k - 3.5) * 0.06, 0), O.ROUGE)
end
for i = 0, 3 do -- quatre pavillons, un par coin
	local pavillon = moyeu * A(0, i * pi / 2 + pi / 4, 0)
	for k = 0, 3 do
		cyl(tete, 1.4 + k * 1.2, 1.1, pavillon * CFrame.new(0, 0, -1.2 - k * 1.1) * A(pi / 2, 0, 0), if k == 3 then O.JAUNE else O.ROUGE, if k == 3 then NEON else FANTOME)
	end
	for _, onde in ondes:GetChildren() do
		cyl(onde, 5, 0.2, pavillon * CFrame.new(0, 0, -5.4) * A(pi / 2, 0, 0), O.ROUGE, { neon = true, fantome = true, trans = 1 })
	end
end

return function(carte)
	local m = carte.Megaphone
	assert(m.Centre and m.Micro.Prise and m.Tete.Pivot and #m.Bornes:GetChildren() == 4 and #m.Ondes:GetChildren() == 6)
end
