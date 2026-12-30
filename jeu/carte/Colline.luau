-- La colline : des terrasses d'un stud, qu'on monte à pied de tous les côtés, et deux bancs en haut pour regarder la fête.
local O = require("./outils")
local CFrame, V = O.CFrame, O.V
local colline = O.lieu("Colline")

local X, Z, MARCHES = -157.5, 4, 7
O.pose("Colline", "Colline", CFrame.new(X, 0, Z)) -- mêmes tailles dans blender/pieces/Colline.py
for k = 0, MARCHES - 1 do
	O.P(colline, V(35 - 4 * k, 1, 58 - 4 * k), CFrame.new(X, k + 0.5, Z), if k % 2 == 0 then O.HERBE else O.hex("4E9C5C"), { nom = "Terrasse" })
end
local haut = CFrame.new(X - 1.5, MARCHES, Z)
for i, z in { -9, 9 } do
	O.banc(colline, "Colline", O.viser((haut * CFrame.new(0, 0, z)).Position, V(0, MARCHES, z)), O.couleur(i))
end
O.pose("Lampadaire", "Colline", haut, O.CHAUD, 0.7)
O.cyl(colline, 0.7, 12, haut * CFrame.new(0, 6, 0), O.GRENAT)
O.lumiere(O.ampoule(colline, 1.6, haut * CFrame.new(0, 12.4, 0), O.CHAUD), O.CHAUD, 34, 0.9)

return nil
