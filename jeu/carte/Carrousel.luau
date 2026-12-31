-- Carrousel : douze chevaux, chacun dans son modèle. src/client/Carrousel.luau les fait tourner et galoper.
local O = require("./outils")
local Regles = require("../src/commun/Carrousel")
local CFrame, V, A = O.CFrame, O.V, O.A
local P, cyl, pose, ampoule = O.P, O.cyl, O.pose, O.ampoule
local pi = math.pi
local fantome = { fantome = true }

local carrousel = O.modele("Carrousel", O.lieu("Attractions"))
carrousel:SetAttribute("Periode", Regles.DUREE)
carrousel:SetAttribute("AxeY", true)
local centre = CFrame.new(-95.5, 0, -31)
P(carrousel, V(1, 1, 1), centre * CFrame.new(0, 2, 0), O.BLANC, { nom = "Centre", trans = 1, fantome = true })
cyl(carrousel, 42, 1.6, centre * CFrame.new(0, 0.8, 0), O.ROUGE)
cyl(carrousel, 40, 2, centre * CFrame.new(0, 1, 0), O.ROUGE, { trans = 1, ombre = false }) -- le plancher qui tourne ne porte personne : on marche sur celui-ci

-- La partie qui tourne : plateau, axe, toit pointu
local tourne = O.modele("Tourne", carrousel)
local cabines = O.modele("Cabines", carrousel)
pose("CarrouselBase", "Attractions/Carrousel", centre)
pose("CarrouselTourne", "Attractions/Carrousel/Tourne", centre)
cyl(tourne, 40, 0.4, centre * CFrame.new(0, 1.8, 0), O.BLANC, fantome)
cyl(tourne, 8, 16, centre * CFrame.new(0, 9.6, 0), O.GRENAT, fantome)
for i = 0, 15 do
	local tranche = centre * A(0, i / 16 * 2 * pi, 0)
	for k = 0, 5 do
		local dehors, dedans = 21 - k * 3.5, 17.5 - k * 3.5
		local largeur = 2 * dehors * math.tan(pi / 16) + 0.2
		local cadre = tranche * CFrame.new(0, 18 + k * 1.9 + 0.95, -(dehors + dedans) / 2) * A(-0.5, 0, 0)
		P(tourne, V(largeur, 0.5, 4.3), cadre, if i % 2 == 0 then O.ROUGE else O.BLANC, fantome)
	end
	P(tourne, V(8.5, 2, 0.5), tranche * CFrame.new(0, 17.2, -20.8), if i % 2 == 0 then O.ROUGE else O.JAUNE, fantome)
	local lueur = if i % 4 == 0 then O.ROUGE else O.CHAUD
	pose("AmpoulesCarrousel", "Attractions/Carrousel/Tourne", tranche, lueur)
	ampoule(tourne, 1, tranche * CFrame.new(0, 16, -21), lueur).Name = "Ampoule"
end
ampoule(tourne, 3, centre * CFrame.new(0, 30.5, 0), O.CHAUD)

-- Où vont les mains (sur la barre) et les pieds (dans les étriers) du cavalier, vus du milieu du cheval.
local SELLE = V(0, 0.45, 0.4) -- le joueur est tenu 2 studs au-dessus : ses fesses touchent la selle
local PRISES = {
	MainDroite = V(0.2, 3.05, -0.8),
	MainGauche = V(-0.2, 2.5, -0.8),
	PiedDroit = V(1.35, 0, 0.05),
	PiedGauche = V(-1.35, 0, 0.05),
}
for i, fiche in Regles.CHEVAUX do
	local nom, robe = "Cheval" .. i, O.hex(fiche.robe)
	local rayon = if i % 2 == 1 then 16.5 else 11
	local cheval = centre * A(0, (i - 1) / #Regles.CHEVAUX * 2 * pi, 0) * CFrame.new(0, 6.2, -rayon) * A(0, pi / 2, 0)
	local modele = O.modele(nom, cabines)
	pose("Cheval", "Attractions/Carrousel/Cabines/" .. nom, cheval, robe)
	P(modele, V(1, 1, 1), cheval, O.BLANC, { nom = "Pivot", trans = 1, fantome = true })
	P(modele, V(1.8, 2, 4.6), cheval, robe, fantome)
	P(modele, V(1.1, 2.8, 1.2), cheval * CFrame.new(0, 1.8, -2.2) * A(-0.35, 0, 0), robe, fantome)
	P(modele, V(1, 1.1, 2.2), cheval * CFrame.new(0, 3, -3.2), robe, fantome)
	P(modele, V(0.4, 2.6, 1), cheval * CFrame.new(0, 2.1, -1.5) * A(-0.35, 0, 0), O.JAUNE, fantome)
	P(modele, V(2, 0.4, 2), cheval * CFrame.new(0, 1.1, 0.4), O.GRENAT, fantome)
	for _, x in { -0.6, 0.6 } do
		for _, z in { -1.7, 1.7 } do
			P(modele, V(0.6, 2.2, 0.6), cheval * CFrame.new(x, -1.8, z), robe, fantome)
		end
		P(modele, V(0.3, 0.2, 0.8), cheval * CFrame.new(x * 2.25, -0.25, 0.05), O.JAUNE, fantome) -- étrier
	end
	-- La barre monte et descend avec son cheval : en bas elle disparaît sous le plancher, en haut dans un fourreau fixe.
	cyl(modele, 0.4, 17.8, cheval * CFrame.new(0, 3.8, -0.9), O.JAUNE, fantome)
	local plafond = if i % 2 == 1 then 19.9 else 22.9
	local fourreau = cheval * CFrame.new(0, (17.7 + plafond) / 2 - 6.2, -0.9)
	cyl(tourne, 0.7, plafond - 17.7, fourreau, O.JAUNE, fantome)

	local siege = O.siege(modele, cheval * CFrame.new(SELLE))
	siege.Size = V(2.2, 1, 2)
	for prise, place in PRISES do
		O.creer("Attachment", siege, { Name = prise, CFrame = CFrame.new(place - SELLE) })
	end
end

-- L'anneau à attraper, rangé dans l'axe du manège. L'appareil en fait une copie par cheval.
local anneau = O.modele("AnneauCarrousel", carrousel)
local range = centre * CFrame.new(0, 9, 0)
pose("AnneauCarrousel", "Attractions/Carrousel/AnneauCarrousel", range, O.JAUNE)
P(anneau, V(1, 1, 1), range, O.BLANC, { nom = "Pivot", trans = 1, fantome = true })
for i = 0, 11 do
	P(anneau, V(1.4, 0.3, 0.3), range * A(0, 0, i / 6 * pi) * CFrame.new(0, 2.5, 0), O.JAUNE, { neon = true, fantome = true })
end

local quai = P(carrousel, V(10, 1, 16), centre * CFrame.new(26.2, 0.5, 0), O.GRENAT, { nom = "Quai" })
O.invite(quai, "Monter", "Monter", "Carrousel (gratuit)")
O.invite(quai, "ACote", "Monter avec quelqu'un", "Carrousel (gratuit)", true)
O.lumiere(ampoule(carrousel, 0.6, centre * CFrame.new(12, 14.5, 6), O.CHAUD), O.CHAUD, 46, 1.2)

return function(carte)
	local manege = carte.Attractions.Carrousel
	O.controlerManege(manege)
	assert(manege.AnneauCarrousel.Pivot)
	for i in Regles.CHEVAUX do
		local siege = manege.Cabines["Cheval" .. i]:FindFirstChildOfClass("Seat")
		for prise in PRISES do
			assert(siege:FindFirstChild(prise))
		end
	end
end
