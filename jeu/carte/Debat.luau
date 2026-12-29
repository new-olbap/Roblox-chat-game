-- Écran des débats, et les deux dalles où l'on se place pour voter.
local O = require("./outils")
local CFrame, V = O.CFrame, O.V
local P = O.P

local debat = O.lieu("Debat")
local cadre = O.viser(V(-66, 0, 36), V(0, 0, 6))
O.pose("EcranDebat", "Debat", cadre)
O.ecran(P(debat, V(40, 17, 1.4), cadre * CFrame.new(0, 16, 0), O.SOMBRE, { nom = "Ecran" }), {
	{ nom = "Entete", t = "LE DÉBAT", x = 0.3, y = 0.04, w = 0.4, h = 0.16, c = O.JAUNE },
	{ nom = "Question", t = "Pain au chocolat ou chocolatine ?", x = 0.05, y = 0.24, w = 0.9, h = 0.38 },
	{ nom = "ChoixA", t = "Pain au chocolat : 0", x = 0.03, y = 0.7, w = 0.45, h = 0.2, c = O.hex("FF7DBB") },
	{ nom = "ChoixB", t = "Chocolatine : 0", x = 0.52, y = 0.7, w = 0.45, h = 0.2, c = O.CYAN },
})
for _, y in { 7.2, 24.8 } do
	P(debat, V(41, 0.7, 1.8), cadre * CFrame.new(0, y, 0), O.ROSE, { neon = true })
end
for _, x in { -17, 17 } do
	P(debat, V(2, 8, 2), cadre * CFrame.new(x, 4, 0.4), O.VIOLET)
end
-- Vu de face, la gauche de l'écran est côté +X local.
for _, d in { { "DalleA", 10, O.ROSE }, { "DalleB", -10, O.CYAN } } do
	P(debat, V(17, 0.3, 14), cadre * CFrame.new(d[2], 0.2, -11), d[3], { nom = d[1], neon = true, trans = 0.45, ombre = false })
end
O.lumiere(O.ampoule(debat, 0.8, cadre * CFrame.new(0, 26.5, -3), O.ROSE), O.BLANC, 36, 1.2)

return function(carte)
	local gui = carte.Debat.Ecran.Gui
	assert(gui.Question and gui.ChoixA and gui.ChoixB and carte.Debat.DalleA and carte.Debat.DalleB)
end
