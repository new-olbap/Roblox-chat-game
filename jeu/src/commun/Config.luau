-- Tous les réglages du jeu sont ici.
local Config = {}

-- Argent
Config.PIECES_DEPART = 40
Config.PIECES_PAR_MINUTE = 10
Config.BONUS_ENSEMBLE = 1.5 -- quand un autre joueur est à côté
Config.DISTANCE_ENSEMBLE = 20
Config.BONUS_VIP = 5

-- Stand de tir
Config.PRIX_TIR = 20 -- 2 minutes de jeu
Config.DUREE_TIR = 25
Config.TICKETS_MAX = 25

-- Animations : plus loin que cette distance, on ne garde que la rotation des manèges.
Config.DISTANCE_ANIMATIONS = 150

-- Réglages oui ou non que chaque joueur peut changer, et que le serveur garde.
Config.REGLAGES = { "AnimReduites", "SansMusique", "SansSons", "SansMegaphone" }

-- Avantages
Config.VITESSE = { normale = 16, rapide = 28 }
Config.SAUT = { normal = 50, haut = 90 }

-- Colle ici les identifiants créés sur le Creator Hub (0 = « Bientôt »).
Config.PASS = {
	{ id = 0, cle = "Vitesse", nom = "Vitesse", robux = 149 },
	{ id = 0, cle = "Saut", nom = "Super saut", robux = 99 },
	{ id = 0, cle = "DoublePieces", nom = "Pièces x2", robux = 199 },
	{ id = 0, cle = "VIP", nom = "VIP", robux = 199 },
}
Config.PRODUITS = {
	{ id = 0, pieces = 100, nom = "100 pièces", robux = 25 },
	{ id = 0, pieces = 500, nom = "500 pièces", robux = 99 },
}

-- Lots du comptoir, payés en tickets. Jamais de hasard : on choisit son lot.
Config.LOTS = {
	{ cle = "Oreilles", nom = "Oreilles de chat néon", prix = 30, genre = "accessoire" },
	{ cle = "Couronne", nom = "Couronne lumineuse", prix = 60, genre = "accessoire" },
	{ cle = "Halo", nom = "Halo néon", prix = 100, genre = "accessoire" },
	{ cle = "Ailes", nom = "Ailes néon", prix = 160, genre = "accessoire" },
	{ cle = "Sac", nom = "Sac de 30 pièces", prix = 40, genre = "pieces", pieces = 30 },
	{ cle = "DoublePieces", nom = "Pièces x2", prix = 250, genre = "avantage" },
	{ cle = "Saut", nom = "Super saut", prix = 300, genre = "avantage" },
	{ cle = "Vitesse", nom = "Vitesse", prix = 400, genre = "avantage" },
	{ cle = "VIP", nom = "VIP", prix = 600, genre = "avantage" },
}

Config.DUREE_DEBAT = 300
Config.DEBATS = {
	{ "Pain au chocolat ou chocolatine ?", "Pain au chocolat", "Chocolatine" },
	{ "Tu préfères voler ou être invisible ?", "Voler", "Invisible" },
	{ "Les frites, avec quoi ?", "Ketchup", "Mayo" },
	{ "Les céréales : lait avant ou après ?", "Avant", "Après" },
	{ "Ananas sur la pizza ?", "Oui", "Jamais" },
	{ "Plutôt mer ou montagne ?", "Mer", "Montagne" },
	{ "Vivre sans musique ou sans vidéos ?", "Sans musique", "Sans vidéos" },
	{ "Les fantômes, tu y crois ?", "Oui", "Non" },
	{ "Remonter dans le passé ou voir le futur ?", "Passé", "Futur" },
	{ "Parler aux animaux ou toutes les langues ?", "Animaux", "Langues" },
	{ "Raclette en plein été ?", "Évidemment", "Faut arrêter" },
	{ "Montagnes russes ou maison hantée ?", "Montagnes russes", "Maison hantée" },
}

function Config.gainMinute(ensemble: boolean, vip: boolean, double: boolean): number
	local gain = Config.PIECES_PAR_MINUTE
	if ensemble then
		gain *= Config.BONUS_ENSEMBLE
	end
	if vip then
		gain += Config.BONUS_VIP
	end
	if double then
		gain *= 2
	end
	return math.floor(gain)
end

function Config.tickets(score: number): number
	return math.clamp(math.floor(score), 0, Config.TICKETS_MAX)
end

return Config
