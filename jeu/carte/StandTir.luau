-- Stand de tir : quatre lignes côte à côte, pour discuter en jouant. « devant », c'est la place (-Z) ; les cibles sont au fond.
local O = require("./outils")
local Tir = require("../src/commun/Tir") :: any
local CFrame, V, A = O.CFrame, O.V, O.A
local P, cyl, boule, pose, couleur = O.P, O.cyl, O.boule, O.pose, O.couleur
local pi = math.pi
local LARGEUR = 44

local stand = O.lieu("StandTir")
local cadre = O.viser(V(74, 0, -20), V(0, 0, -20))
pose("StandTir", "StandTir", cadre)
P(stand, V(LARGEUR, 1, 20), cadre * CFrame.new(0, 0.3, 8), O.SOMBRE)
P(stand, V(LARGEUR, 18, 1), cadre * CFrame.new(0, 9, 18), O.VIOLET)
for _, x in { -LARGEUR / 2, LARGEUR / 2 } do
	P(stand, V(1, 18, 19), cadre * CFrame.new(x, 9, 8.5), O.ROSE)
	cyl(stand, 1, 17, cadre * CFrame.new(x, 8.5, -5), O.BLANC)
end
P(stand, V(LARGEUR, 3.4, 2.4), cadre * CFrame.new(0, 1.7, 0), O.CYAN)
P(stand, V(LARGEUR + 1, 0.5, 3.2), cadre * CFrame.new(0, 3.6, 0), O.BLANC)
P(stand, V(LARGEUR, 0.4, 0.4), cadre * CFrame.new(0, 3.2, -1.5), O.JAUNE, { neon = true, fantome = true })
O.auvent(stand, cadre * CFrame.new(0, 0, 5), LARGEUR + 2, 24, 18.5, O.ROSE)

-- L'enseigne est à part : ses néons battent quand quelqu'un gagne.
local enseigne = O.modele("Enseigne", stand)
local haut = cadre * CFrame.new(0, 24.6, -6)
pose("EnseigneTir", "StandTir/Enseigne", haut)
O.enseigne(P(enseigne, V(30, 6, 1), haut, O.SOMBRE), "STAND DE TIR", O.CYAN)
for _, y in { -3.3, 3.3 } do
	P(enseigne, V(31, 0.6, 1.4), haut * CFrame.new(0, y, 0), O.JAUNE, { neon = true })
end
-- « DUEL », puis le gagnant
O.ecran(
	P(stand, V(15, 2.6, 0.4), cadre * CFrame.new(0, 18.9, -8.3), O.SOMBRE, { nom = "Ecran", fantome = true }),
	{ { nom = "Texte", t = "Qui vise le mieux ?", x = 0.03, y = 0.12, w = 0.94, h = 0.76, c = O.JAUNE } }
)

-- Une cible, debout. Chaque genre a sa forme en plus de sa couleur : on les reconnaît même sans distinguer les couleurs.
local MODELES = { "Cible", "Cible", "Cible", "CiblePetite", "CibleDoree", "CiblePiege" }
local DECOR = { fantome = true, ombre = false }
local NEON = { fantome = true, neon = true }
local function cible(parent: any, k: number, pied: any)
	local r, milieu = Tir.CIBLES[k].rayon, pied * CFrame.new(0, Tir.CENTRE, 0)
	P(parent, V(0.3, Tir.CENTRE, 0.3), pied * CFrame.new(0, Tir.CENTRE / 2, 0.3), O.NUIT, DECOR)
	if k <= 4 then
		for i, part in { 1, 0.7, 0.4 } do
			P(parent, V(0.3 + i * 0.1, r * 2 * part, r * 2 * part), milieu * A(0, pi / 2, 0), if i == 2 then O.BLANC elseif k == 4 then O.CYAN else O.ROSE, {
				nom = if i == 1 then "Disque" else nil,
				forme = "Cylinder",
				neon = i ~= 2,
				fantome = true,
			})
		end
	else
		for a = 0, 1 do
			P(parent, V(r * 1.42, r * 1.42, 0.4), milieu * A(0, 0, a * pi / 4), if k == 5 then O.JAUNE else O.NUIT, if k == 5 then NEON else DECOR)
		end
		for _, sens in if k == 6 then { -1, 1 } else {} do
			P(parent, V(0.3, r * 1.3, 0.6), milieu * A(0, 0, sens * pi / 4), O.BLANC, NEON)
		end
	end
end

local lignes = O.modele("Lignes", stand)
for i = 1, 4 do
	local c = cadre * CFrame.new((i - 2.5) * 11, 0, 0)
	local ligne = O.modele("Ligne" .. i, lignes)
	local chemin = "StandTir/Lignes/Ligne" .. i
	local sol = P(ligne, V(8, 0.3, 6), c * CFrame.new(0, 0.25, -5), couleur(i - 1), { nom = "Sol", neon = true, trans = 0.35, ombre = false })
	O.invite(sol, "Jouer", `Jouer ({Tir.PRIX} pièces)`, "Tir à la carabine")
	-- Le milieu de la ligne, et où se tient le tireur : à gauche de l'image, tourné comme on tient une carabine.
	local centre = P(ligne, V(1, 1, 1), c, O.BLANC, { nom = "Centre", trans = 1, fantome = true })
	O.creer("Attachment", centre, { Name = "Place", CFrame = CFrame.new(2.4, 0.4, -2.9) * A(0, pi - 0.5, 0) })
	-- La caméra de la partie, derrière son épaule droite. Calculée pour qu'il se voie, et que sa carabine ne cache jamais une cible.
	local vue = O.viser((c * CFrame.new(-2.2, 4.6, -10.5)).Position, (c * CFrame.new(1.6, 10.2, Tir.FOND)).Position)
	P(ligne, V(1, 1, 1), vue, O.BLANC, { nom = "Vue", trans = 1, fantome = true })
	-- Lisible depuis la place : qui joue, son score, sa série
	O.ecran(P(ligne, V(8, 2.4, 0.4), c * CFrame.new(0, 14.9, -5.6) * A(-0.12, 0, 0), O.SOMBRE, { nom = "Ecran", fantome = true }), {
		{ nom = "Nom", t = "Place libre", x = 0.04, y = 0.06, w = 0.92, h = 0.44 },
		{ nom = "Score", t = `{Tir.PRIX} pièces`, x = 0.04, y = 0.52, w = 0.62, h = 0.42, c = O.JAUNE },
		{ nom = "Serie", t = "", x = 0.7, y = 0.52, w = 0.26, h = 0.42, c = O.CYAN },
	})
	if i < 4 then
		P(ligne, V(0.5, 7, 14), c * CFrame.new(5.5, 4, 10), O.SOMBRE)
	end

	-- Les étagères, et la planche qui cache les cibles couchées
	for _, n in { 1, 4 } do
		local _, y = Tir.place(n)
		P(ligne, V(9.8, 0.4, 4), c * CFrame.new(0, y - 0.2, Tir.FOND + 1.5), O.NUIT)
		P(ligne, V(9.8, 1.1, 0.3), c * CFrame.new(0, y + 0.1, Tir.FOND - 0.7), couleur(i - 1))
	end
	local cibles = O.modele("Cibles", ligne)
	for k, nom in MODELES do
		local x, y = Tir.place(k)
		local pied = c * CFrame.new(x, y, Tir.FOND)
		pose(nom, `{chemin}/Cibles/Cible{k}`, pied)
		cible(O.modele("Cible" .. k, cibles), k, pied)
	end

	-- Posée sur le comptoir, le canon vers les cibles. Les mains du tireur viendront sur les deux prises.
	local carabine = O.modele("Carabine", ligne)
	local posee = c * CFrame.new(-1.6, 4.25, 0.2) * A(0, pi + 0.35, 0)
	pose("Carabine", chemin .. "/Carabine", posee, couleur(i - 1))
	P(carabine, V(0.5, 0.6, 1.6), posee * CFrame.new(0, -0.05, 0.4), O.BLANC, { fantome = true })
	cyl(carabine, 0.4, 1.8, posee * CFrame.new(0, 0.1, -1.3) * A(pi / 2, 0, 0), couleur(i - 1), { fantome = true, neon = true })
	local pivot = P(carabine, V(0.4, 0.4, 0.4), posee, O.BLANC, { nom = "Pivot", trans = 1, fantome = true })
	for nom, point in { PriseDroite = V(0, -0.35, 0.2), PriseGauche = V(0, -0.2, -1.1), Bouche = V(0, 0.1, -2.4) } do
		O.creer("Attachment", pivot, { Name = nom, Position = point })
	end

	-- La cloche de la ligne, à droite du tireur
	local cloche = O.modele("Cloche", ligne)
	local accroche = c * CFrame.new(-4.4, 7.9, -0.4)
	cyl(ligne, 0.25, 4.4, c * CFrame.new(-4.4, 6, 0.4), O.JAUNE, DECOR)
	pose("Cloche", chemin .. "/Cloche", accroche)
	P(cloche, V(0.3, 0.3, 0.3), accroche, O.JAUNE, { nom = "Pivot", trans = 1, fantome = true })
	cyl(cloche, 1.2, 1.1, accroche * CFrame.new(0, -0.8, 0), O.JAUNE, DECOR)
end

-- Peluches au plafond
for i = 0, 8 do
	local q = cadre * CFrame.new(-18 + i * 4.5, 14.6, 16.2)
	pose("Peluche", "StandTir", q, couleur(i))
	boule(stand, 2.2, q, couleur(i), { fantome = true })
	boule(stand, 1.6, q * CFrame.new(0, 1.5, 0), couleur(i), { fantome = true })
	for _, x in { -0.6, 0.6 } do
		boule(stand, 0.7, q * CFrame.new(x, 2.3, 0), couleur(i), { fantome = true })
	end
end
for _, x in { -12, 12 } do
	O.lumiere(O.ampoule(stand, 0.8, cadre * CFrame.new(x, 14, 5), O.BLANC), O.BLANC, 30, 1.3)
end

return function(carte)
	local relu = carte.StandTir
	local relues = relu.Lignes:GetChildren()
	assert(#relues == 4 and relu.Ecran.Gui.Texte and #relu.Enseigne:GetChildren() > 0)
	for _, ligne in relues do
		assert(ligne.Sol:FindFirstChildOfClass("ProximityPrompt") and ligne.Centre.Place and ligne.Vue and ligne.Ecran.Gui.Score)
		assert(#ligne.Cibles:GetChildren() == #Tir.CIBLES and ligne.Carabine.Pivot.Bouche and ligne.Cloche.Pivot)
	end
	-- Une partie coûte 2 minutes de jeu, et une partie parfaite rapporte moins qu'elle n'a coûté : pas d'argent infini.
	local Config = require("../src/commun/Config") :: any
	assert(Config.gainMinute(false, false, false) * 2 == Tir.PRIX and Tir.tickets(1e6) == Tir.TICKETS_MAX and Tir.tickets(-1) == 0)
	for _, lot in Config.LOTS do
		assert(lot.genre ~= "pieces" or Tir.TICKETS_MAX / lot.prix * lot.pieces < Tir.PRIX, lot.nom)
	end
end
