-- Le labyrinthe de haies : une seule entrée, côté promenade, et une cloche au milieu. src/serveur/Labyrinthe.luau tient le chronomètre.
-- La boîte de collision des haies monte plus haut qu'elles, et que le super saut (Config.SAUT) : on ne passe pas par-dessus.
local O = require("./outils")
local plan = require("./labyrinthe_plan")
local CFrame, V, A = O.CFrame, O.V, O.A
local labyrinthe = O.lieu("Labyrinthe")
labyrinthe:SetAttribute("Trajet", plan.trajet)

local origine = CFrame.new(plan.x, 0, plan.z)
O.pose("Haies", "Labyrinthe", origine)
for _, m in plan.murs do
	local a, b = V(m[1], 7, m[2]), V(m[3], 7, m[4])
	local long = (b - a).Magnitude + plan.epaisseur
	local taille = if m[1] == m[3] then V(plan.epaisseur, 14, long) else V(long, 14, plan.epaisseur)
	O.P(labyrinthe, taille, origine * CFrame.new((a + b) / 2), O.hex("4E9C5C"), { nom = "Haie" })
end
-- L'arche de l'entrée. « Depart » dit au serveur où elle est.
local entree = origine * CFrame.new(plan.entree[1], 0, plan.entree[2]) * A(0, -math.pi / 2, 0) -- son avant regarde dedans
O.pose("PorteLabyrinthe", "Labyrinthe", entree)
O.P(labyrinthe, V(4.4, 7, 1), entree * CFrame.new(0, 3.5, 0), O.JAUNE, { nom = "Depart", trans = 1, fantome = true })
O.lumiere(O.ampoule(labyrinthe, 1, entree * CFrame.new(0, 7.3, 0), O.CHAUD), O.CHAUD, 26, 1)
local ecran = O.P(labyrinthe, V(7.6, 2.8, 0.3), entree * CFrame.new(8.5, 4.2, 1.15) * A(0, math.pi, 0), O.SOMBRE, { nom = "Ecran", fantome = true })
O.ecran(ecran, { { nom = "Temps", t = "Trouve la cloche le plus vite possible !", x = 0.05, y = 0.1, w = 0.9, h = 0.8, c = O.BLANC } })
-- La cloche, au milieu.
local coeur = origine * CFrame.new(plan.coeur[1], 0, plan.coeur[2])
O.pose("ClocheLabyrinthe", "Labyrinthe", coeur)
for _, x in { -2, 2 } do
	O.P(labyrinthe, V(0.6, 7, 0.6), coeur * CFrame.new(x, 3.5, 0), O.hex("A8623A"))
end
local cloche = O.modele("Cloche", labyrinthe)
O.pose("ClocheDoree", "Labyrinthe/Cloche", coeur * CFrame.new(0, 6.4, 0))
O.cyl(cloche, 2, 2, coeur * CFrame.new(0, 5.2, 0), O.DORE, { fantome = true })
local pivot = O.P(cloche, V(0.4, 0.4, 0.4), coeur * CFrame.new(0, 6.4, 0), O.DORE, { nom = "Pivot", trans = 1, fantome = true })
O.invite(pivot, "Sonner", "Sonner la cloche", "Labyrinthe").MaxActivationDistance = 8
O.P(labyrinthe, V(33.5, 1, 69.7), origine * CFrame.new(15.5, 14.5, 34.1), O.HERBE, { nom = "Toit", trans = 1, ombre = false })
O.lumiere(O.ampoule(labyrinthe, 0.9, coeur * CFrame.new(0, 8, 0), O.CHAUD), O.CHAUD, 26, 1)

return nil
