-- Écran des débats, et les deux dalles où l'on se place pour voter. src/client/Debat.luau les anime.
local O = require("./outils")
local CFrame, V = O.CFrame, O.V
local P = O.P
local Regles = require("../src/commun/Debat")

local debat = O.lieu("Debat")
local cadre = O.viser(V(-91, 0, 37), V(0, 0, 60)) -- tourné vers l'entrée : on lit la question en arrivant
local question = Regles.QUESTIONS[1] -- pour l'aperçu dans Studio : en jeu, l'appareil de chacun réécrit tout
O.pose("EcranDebat", "Debat", cadre)
-- D'une dalle, la caméra ne voit que la moitié basse : la question, la consigne et les votes y sont. Les réponses, au-dessus, se lisent de loin.
local lignes = {
	{ nom = "Ou", t = "OU", x = 0.455, y = 0.2, w = 0.09, h = 0.19, c = O.JAUNE },
	{ nom = "Question", t = question[1], x = 0.03, y = 0.585, w = 0.94, h = 0.28 },
	{ nom = "Consigne", t = "LE DÉBAT : place-toi sur une dalle !", x = 0.03, y = 0.87, w = 0.94, h = 0.115, c = O.JAUNE },
}
for camp, l in { A = { 0.035, 0.035, 0.205, question[2] }, B = { 0.58, 0.8, 0.555, question[3] } } do
	table.insert(lignes, { nom = "Reponse" .. camp, t = l[4], x = l[1], y = 0.05, w = 0.385, h = 0.3 })
	table.insert(lignes, { nom = "Part" .. camp, t = "", x = l[2], y = 0.355, w = 0.165, h = 0.19 })
	table.insert(lignes, { nom = "Votes" .. camp, t = "", x = l[3], y = 0.355, w = 0.24, h = 0.095 })
	table.insert(lignes, { nom = "Convaincus" .. camp, t = "", x = l[3], y = 0.45, w = 0.24, h = 0.095, c = O.JAUNE })
end
O.ecran(P(debat, V(40, 17, 1.4), cadre * CFrame.new(0, 16, 0), O.SOMBRE, { nom = "Ecran" }), lignes)
for _, y in { 7.2, 24.8 } do
	P(debat, V(41, 0.7, 1.8), cadre * CFrame.new(0, y, 0), O.GRENAT)
end
for _, x in { -17, 17 } do
	P(debat, V(2, 8, 2), cadre * CFrame.new(x, 4, 0.4), O.GRENAT)
end
O.lumiere(O.ampoule(debat, 0.8, cadre * CFrame.new(0, 26.5, -3), O.CHAUD), O.BLANC, 36, 1.1)

-- Vu de face, la gauche de l'écran est côté +X local : la dalle A est sous la réponse A.
for _, c in { { "A", 10, O.ROUGE, question[2] }, { "B", -10, O.CANARD, question[3] } } do
	local sol, couleur = cadre * CFrame.new(c[2], 0, -11), c[3]
	local camp, chemin = O.modele("Camp" .. c[1], debat), "Debat/Camp" .. c[1]
	O.pose("DalleDebat", chemin, sol, couleur)
	local dalle = P(debat, V(17, 0.4, 14), sol * CFrame.new(0, 0.2, 0), O.NUIT, { nom = "Dalle" .. c[1] })
	O.lumiere(dalle, couleur, 20, 1)
	for x = -2, 2 do
		for z = -1.5, 1.5 do
			local place = sol * CFrame.new(x * 3.3, 0.42, z * 3.35)
			O.pose("Carreau", chemin, place, couleur)
			P(camp, V(3, 0.1, 3), place, couleur, { nom = "Carreau", ombre = false, fantome = true })
		end
	end
	-- Le nom de la réponse, au bord de la dalle, assez haut pour qu'on le lise par-dessus sa propre tête.
	local bord = sol * CFrame.new(0, 0, 7.7)
	O.pose("PanneauDebat", chemin, bord, couleur)
	O.ecran(P(camp, V(13, 2.6, 0.5), bord * CFrame.new(0, 5, 0), O.SOMBRE, { nom = "Ecran" }), {
		{ nom = "Reponse", t = c[4], x = 0.03, y = 0.06, w = 0.94, h = 0.88 },
	})
	for _, x in { -5, 5 } do
		P(camp, V(0.6, 3.8, 0.6), bord * CFrame.new(x, 1.9, 0), O.GRENAT)
	end
end

return function(carte)
	local gui = carte.Debat.Ecran.Gui
	for _, camp in { "A", "B" } do
		assert(gui["Reponse" .. camp] and gui["Part" .. camp] and gui["Votes" .. camp] and gui["Convaincus" .. camp])
		local dalle, panneau = carte.Debat["Dalle" .. camp], carte.Debat["Camp" .. camp].Ecran
		assert(dalle.PointLight and panneau.Gui.Reponse)
		-- Sur l'écran, la réponse A est à gauche : vue de face, sa dalle doit l'être aussi.
		local x = carte.Debat.Ecran.CFrame:PointToObjectSpace(dalle.CFrame.Position).X
		assert((x > 0) == (gui["Reponse" .. camp].Position.X.Scale < 0.5))
	end
end
