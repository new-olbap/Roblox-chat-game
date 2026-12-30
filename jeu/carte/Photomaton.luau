-- Photomaton : une cabine ouverte, à droite en arrivant, avant l'arche. La séance est dans src/serveur/Photo.luau ;
-- l'écran du joueur et la bande sont dans src/client/Photo.luau et src/client/Bande.luau.
local O = require("./outils")
local CFrame, V, A = O.CFrame, O.V, O.A
local P = O.P

local cabine = O.lieu("Photomaton")
local sol = O.viser(V(29, 0, 62.5), V(25.6, 0, 71.9)) -- elle regarde ceux qui arrivent
local function a(x: number, y: number, z: number): any
	return sol * CFrame.new(x, y, z)
end
O.pose("Photomaton", "Photomaton", sol)
local FANTOME = { fantome = true }
local INVISIBLE = { fantome = true, trans = 1 }
local function repere(nom: string, cadre: any): any
	local o = table.clone(INVISIBLE) :: any
	o.nom = nom
	return P(cabine, V(1, 1, 1), cadre, O.BLANC, o)
end

-- 1. Les murs. Devant, 8,6 studs d'ouverture : le rideau reste tiré sur le côté, l'intérieur se voit toujours.
P(cabine, V(12.9, 0.3, 6.9), a(0, 0.15, 0.1), O.DORE)
P(cabine, V(12.4, 9, 0.3), a(0, 4.8, 3.2), O.CANARD)
for _, s in { -1, 1 } do
	P(cabine, V(0.5, 9, 6.3), a(s * 6, 4.8, 0.1), O.CANARD)
end
P(cabine, V(3, 9, 0.4), a(-4.75, 4.8, -2.95), O.CANARD) -- la grande bande de photos est dessus
P(cabine, V(9.4, 1.5, 0.4), a(1.5, 8.55, -2.95), O.CANARD, FANTOME)
P(cabine, V(13.6, 0.9, 7.6), a(0, 9.75, 0.1), O.GRENAT)
P(cabine, V(1.1, 7.4, 0.5), a(5, 4, -2.5), O.hex("B32A2A"), FANTOME)
P(cabine, V(11.5, 2, 2.4), a(0, 1.3, 1.8), O.GRENAT) -- la marche du second rang : Photo.MARCHE et Photo.RECUL

-- 2. Le mur du fond, où se dessine le fond choisi
O.ecran(P(cabine, V(11.5, 8, 0.2), a(0, 5.2, 2.92), O.SOMBRE, { nom = "Ecran", fantome = true }), {})
cabine.Ecran.Gui.Brightness = 0.8 -- une toile peinte, plus douce qu'un écran allumé

-- 3. Là où l'on pose : le milieu du premier rang, au ras du plancher, face à l'appareil photo
repere("Centre", a(1.1, 0.3, -0.6))
O.invite(repere("Entree", a(1.1, 4.6, -3.4)), "Prendre", "Prendre une photo", "Photomaton")
-- Une autre touche et une autre hauteur : les deux invites se montrent ensemble sans se couvrir.
local voir = O.invite(repere("Album", a(-4.75, 2, -3.4)), "Voir", "Mon album", "Photomaton")
voir.KeyboardKeyCode, voir.GamepadKeyCode = O.Enum.KeyCode.F, O.Enum.KeyCode.ButtonY

-- 4. L'enseigne, des deux côtés, et la lampe qui respire à chaque photo
for i, z in { -0.6, 0.6 } do
	O.enseigne(P(cabine, V(9, 2.8, 0.8), a(0, 11.9, z) * A(0, (i - 1) * math.pi, 0), O.SOMBRE, FANTOME), "PHOTOS", O.JAUNE)
end
O.lumiere(P(cabine, V(0.9, 0.9, 0.9), a(1.1, 8.7, -1.6), O.CHAUD, { nom = "Lampe", forme = "Ball", neon = true, fantome = true }), O.CHAUD, 22, 1)

return nil
