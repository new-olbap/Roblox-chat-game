-- Carrousel : le rythme, les chevaux et le jeu des anneaux. Tout ce qui se règle est ici, en haut.
-- Seulement des mots et des nombres : la carte s'en sert aussi, hors de Roblox.
-- Le mouvement ne passe jamais par le réseau : le serveur et chaque appareil le calculent sur la même heure.
local Carrousel = {
	TOUR = 60, -- secondes de manège…
	ARRET = 10, -- … puis secondes d'arrêt, pour monter et descendre
	DOUCEUR = 4, -- secondes pour prendre de la vitesse, et autant pour s'arrêter
	PISTES = 3, -- tours de piste par tour de manège. Un nombre entier : il s'arrête toujours au même endroit
	GALOPS = 14, -- montées et descentes par tour : une toutes les 4 secondes. Un nombre entier, pour la même raison
	HAUTEUR = 0.9, -- studs vers le haut, et autant vers le bas

	-- Jeu des anneaux
	ANNEAUX = 6, -- par tour…
	PREMIER = 8, -- … le premier 8 secondes après le départ…
	ECART = 8, -- … puis un toutes les 8 secondes
	APPROCHE = 2.5, -- secondes pendant lesquelles on le voit arriver
	PARFAIT = 0.15, -- secondes d'écart au plus pour « Parfait ! »
	REUSSI = 0.35, -- et pour « Réussi ! »
	ECOUTE = 0.8, -- plus loin que ça, un appui ne compte pas : on n'a pas visé cet anneau
	ENSEMBLE = 4, -- anneaux gagnés ensemble pour illuminer le carrousel
	MINIMUM = 3, -- anneaux à attraper soi-même pour gagner des tickets
	TICKETS = 3,
	LUMIERE = 6, -- secondes d'illumination…
	FONDU = 1, -- … dont celle-ci pour s'allumer, et autant pour s'éteindre
}

-- Dans l'ordre autour du plateau : le voisin de chacun est celui d'avant et celui d'après.
Carrousel.CHEVAUX = {
	{ nom = "Licorne en Grève", robe = "FFFFFF" },
	{ nom = "Mamie Fusée", robe = "FF2F92" },
	{ nom = "Monsieur Flan", robe = "FFE14D" },
	{ nom = "Comète Perdue", robe = "21D4FD" },
	{ nom = "Tomate Timide", robe = "FF5A4D" },
	{ nom = "Zigzag", robe = "8B5CFF" },
	{ nom = "Turbo Tortue", robe = "4DE8A0" },
	{ nom = "Général Carotte", robe = "FF9A3D" },
	{ nom = "Nuage Pressé", robe = "BFE9FF" },
	{ nom = "Caramel Mou", robe = "B9703F" },
	{ nom = "Pantoufle", robe = "D9A6FF" },
	{ nom = "Tonnerre Discret", robe = "4C5BD6" },
}

local PLEIN = 2 * math.pi
Carrousel.DUREE = Carrousel.TOUR + Carrousel.ARRET -- d'un départ au suivant

-- Secondes depuis le dernier départ. À partir de TOUR, le manège est à l'arrêt.
function Carrousel.depuis(heure: number): number
	return heure % Carrousel.DUREE
end

-- La part du tour déjà faite, de 0 à 1 : la vitesse monte en douceur, reste la même, puis redescend.
local function avance(heure: number): number
	local t, d = math.min(Carrousel.depuis(heure), Carrousel.TOUR), Carrousel.DOUCEUR
	local chemin = Carrousel.TOUR - d -- démarrer en d secondes fait perdre d / 2 secondes, et s'arrêter autant
	if t < d then
		return t * t / (2 * d) / chemin
	elseif t > Carrousel.TOUR - d then
		return 1 - (Carrousel.TOUR - t) ^ 2 / (2 * d) / chemin
	end
	return (t - d / 2) / chemin
end

function Carrousel.angle(heure: number): number
	return avance(heure) * Carrousel.PISTES * PLEIN
end

-- Hauteur d'un cheval. 5/12 de galop entre deux voisins : l'un monte quand l'autre descend, et la vague fait le tour.
function Carrousel.hauteur(cheval: number, heure: number): number
	return Carrousel.HAUTEUR * math.sin((avance(heure) * Carrousel.GALOPS + cheval * 5 / 12) * PLEIN)
end

-- L'anneau le plus proche de cette heure, et l'écart en secondes : négatif tant qu'il arrive.
-- Son numéro ne sert qu'une fois (6 par tour, tour après tour) ; le dernier d'un tour est un multiple de ANNEAUX.
function Carrousel.anneau(heure: number): (number, number)
	local t = Carrousel.depuis(heure) - Carrousel.PREMIER
	local n = math.clamp(math.round(t / Carrousel.ECART), 0, Carrousel.ANNEAUX - 1)
	return heure // Carrousel.DUREE * Carrousel.ANNEAUX + n + 1, t - n * Carrousel.ECART
end

-- Secondes avant le prochain anneau, même s'il est au tour suivant.
function Carrousel.prochain(heure: number): number
	local t = Carrousel.depuis(heure) - Carrousel.PREMIER
	if t > (Carrousel.ANNEAUX - 1) * Carrousel.ECART then
		t -= Carrousel.DUREE
	end
	return if t < 0 then -t else -t % Carrousel.ECART
end

-- « parfait », « reussi », « tot » ou « tard » ; rien si l'appui est trop loin de l'anneau pour compter.
function Carrousel.juger(ecart: number): string?
	local loin = math.abs(ecart)
	return if loin <= Carrousel.PARFAIT
		then "parfait"
		elseif loin <= Carrousel.REUSSI then "reussi"
		elseif loin > Carrousel.ECOUTE then nil
		elseif ecart < 0 then "tot"
		else "tard"
end

-- Un anneau est gagné ensemble si deux cavaliers au moins l'attrapent, et au moins la moitié de ceux qui jouent.
function Carrousel.ensemble(reussites: number, joueurs: number): boolean
	return reussites >= 2 and reussites * 2 >= joueurs
end

-- Force de l'illumination, de 0 à 1, tant de secondes après son début.
function Carrousel.eclat(secondes: number): number
	return math.clamp(math.min(secondes, Carrousel.LUMIERE - secondes) / Carrousel.FONDU, 0, 1)
end

return Carrousel
