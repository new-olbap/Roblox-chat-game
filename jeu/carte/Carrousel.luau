-- Carrousel : douze chevaux. src/client/Carrousel.luau le fait tourner.
local O = require("./outils")
local CFrame, V, A = O.CFrame, O.V, O.A
local P, cyl, pose, ampoule, couleur = O.P, O.cyl, O.pose, O.ampoule, O.couleur
local pi = math.pi
local fantome = { fantome = true }

local carrousel = O.modele("Carrousel", O.lieu("Attractions"))
carrousel:SetAttribute("Periode", 24)
carrousel:SetAttribute("AxeY", true)
local centre = CFrame.new(-84, 0, -22)
P(carrousel, V(1, 1, 1), centre * CFrame.new(0, 2, 0), O.BLANC, { nom = "Centre", trans = 1, fantome = true })
cyl(carrousel, 42, 1.6, centre * CFrame.new(0, 0.8, 0), O.ROSE)

-- La partie qui tourne : plateau, axe, toit pointu
local tourne = O.modele("Tourne", carrousel)
local cabines = O.modele("Cabines", carrousel)
pose("CarrouselBase", "Attractions/Carrousel", centre)
pose("CarrouselTourne", "Attractions/Carrousel/Tourne", centre)
cyl(tourne, 40, 0.4, centre * CFrame.new(0, 1.8, 0), O.BLANC, fantome)
cyl(tourne, 8, 16, centre * CFrame.new(0, 9.6, 0), O.VIOLET, fantome)
for i = 0, 15 do
	local tranche = centre * A(0, i / 16 * 2 * pi, 0)
	for k = 0, 5 do
		local dehors, dedans = 21 - k * 3.5, 17.5 - k * 3.5
		local largeur = 2 * dehors * math.tan(pi / 16) + 0.2
		local cadre = tranche * CFrame.new(0, 18 + k * 1.9 + 0.95, -(dehors + dedans) / 2) * A(-0.5, 0, 0)
		P(tourne, V(largeur, 0.5, 4.3), cadre, if i % 2 == 0 then O.ROSE else O.BLANC, fantome)
	end
	P(tourne, V(8.5, 2, 0.5), tranche * CFrame.new(0, 17.2, -20.8), if i % 2 == 0 then O.CYAN else O.JAUNE, fantome)
	ampoule(tourne, 1, tranche * CFrame.new(0, 16, -21), O.JAUNE)
end
ampoule(tourne, 3, centre * CFrame.new(0, 30.5, 0), O.JAUNE)

local chevaux = O.modele("Chevaux", cabines)
P(chevaux, V(1, 1, 1), centre * CFrame.new(0, 2, 0), O.BLANC, { nom = "Pivot", trans = 1, fantome = true })
for i = 0, 11 do
	local rayon = if i % 2 == 0 then 16.5 else 11
	local cheval = centre * A(0, i / 12 * 2 * pi, 0) * CFrame.new(0, 5 + (i % 3) * 0.6, -rayon) * A(0, pi / 2, 0)
	local robe = if i % 3 == 0 then O.BLANC else couleur(i)
	pose("Cheval", "Attractions/Carrousel/Cabines/Chevaux", cheval, robe)
	P(chevaux, V(1.8, 2, 4.6), cheval, robe, fantome)
	P(chevaux, V(1.1, 2.8, 1.2), cheval * CFrame.new(0, 1.8, -2.2) * A(-0.35, 0, 0), robe, fantome)
	P(chevaux, V(1, 1.1, 2.2), cheval * CFrame.new(0, 3, -3.2), robe, fantome)
	P(chevaux, V(0.4, 2.6, 1), cheval * CFrame.new(0, 2.1, -1.5) * A(-0.35, 0, 0), O.JAUNE, fantome)
	P(chevaux, V(2, 0.4, 2), cheval * CFrame.new(0, 1.1, 0.4), O.VIOLET, fantome)
	for _, x in { -0.6, 0.6 } do
		for _, z in { -1.7, 1.7 } do
			P(chevaux, V(0.6, 2.2, 0.6), cheval * CFrame.new(x, -1.8, z), robe, fantome)
		end
	end
	cyl(chevaux, 0.4, 14, cheval * CFrame.new(0, 4.5, -0.9), O.JAUNE, fantome)
	O.siege(chevaux, cheval * CFrame.new(0, 1.4, 0.4))
end

local quai = P(carrousel, V(10, 1, 16), centre * CFrame.new(25, 0.5, 0), O.VIOLET, { nom = "Quai" })
O.invite(quai, "Monter", "Monter", "Carrousel (gratuit)")
O.lumiere(ampoule(carrousel, 0.6, centre * CFrame.new(12, 14.5, 6), O.JAUNE), O.ROSE, 46, 1.8)

return function(carte)
	O.controlerManege(carte.Attractions.Carrousel)
end
