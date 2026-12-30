-- Tous les réglages du jeu sont ici. Seulement des mots et des nombres : la carte s'en sert aussi, hors de Roblox.
local Config = {}

-- 1. Pièces et tickets : seulement en jouant. Ne vends jamais de pièces, de tickets ni d'essais en Robux :
-- Roblox compterait la machine à pince comme un tirage payant, avec d'autres règles.
Config.PIECES_DEPART = 40
Config.PIECES_PAR_MINUTE = { seul = 10, ensemble = 15, absent = 4 } -- « ensemble » : près d'un joueur actif
Config.DISTANCE_ENSEMBLE = 20
Config.TICKETS_BIENVENUE = 100 -- une seule fois par compte
Config.TIR = { prix = 20, minimum = 5, maximum = 20, duel = 3 } -- la première partie de chaque compte est offerte
Config.CARROUSEL = { tickets = 3, parJour = 30 } -- « parJour » : au plus, pour chaque joueur
Config.TALENTS = { tickets = 5, bonus = 3, parJour = 30 } -- « bonus » : en plus, pour le meilleur du moment

-- 2. Absent (AFK) : aucun signe de vie pendant « delai » secondes. L'appareil en envoie un toutes les « signe » secondes au plus.
Config.ABSENT = { delai = 300, signe = 20 }

-- 3. Vitesse et super saut : gratuits pour toujours après ces minutes de jeu actif, toutes visites comprises.
Config.MINUTES_AVANTAGES = 20
Config.VITESSE = { normale = 16, rapide = 24 }
Config.SAUT = { normal = 50, haut = 68 }

-- Le Fly : studs par seconde, et hauteur au plus. Lent exprès.
Config.VOL = { vitesse = 14, montee = 8, plafond = 45 }

-- 4. Machine à pince : le prix d'un essai, les tickets rendus pour un lot qu'on a déjà (gagné ou acheté), le temps pour viser (secondes).
Config.ESSAI = { tickets = 200, pieces = 600, rendu = 100, duree = 10 }
-- Les chances, en %. Le total doit faire 100 (vérifié par essais/chances.luau). La virgule s'écrit avec un point, et deux chiffres après, pas plus.
-- À 0, le lot n'est pas dans la machine, ni sur ses panneaux : le VIP se trouve seulement dans la boutique.
Config.SORTES = {
	{ cle = "Titre", nom = "Titre", rarete = "Commun", chance = 50, couleur = "F4F1FF" },
	{ cle = "Trainee", nom = "Traînée de pas", rarete = "Peu commun", chance = 30, couleur = "5EDB8C" },
	{ cle = "Aura", nom = "Aura", rarete = "Rare", chance = 17.99, couleur = "5AB8FF" },
	{ cle = "Fly", nom = "Fly", rarete = "Épique", chance = 2, couleur = "B57BFF" },
	{ cle = "VIP", nom = "VIP", rarete = "Légendaire", chance = 0, couleur = "FFC94D" },
	{ cle = "Secret", nom = "???", rarete = "Mythique", chance = 0.01, couleur = "1B1436" },
}
-- Le lot secret, une fois gagné : le ciel change pour tout le serveur. « attente » : entre deux fois, pour le même joueur (secondes).
Config.SECRET = { nom = "Éclipse", duree = 30, attente = 900 }
-- Les modèles. « part » : le poids de chacun parmi ceux de sa sorte. Tous à 1 : à chances égales. Avec 3 contre 1, trois fois plus souvent. « 0.5 » marche aussi.
Config.MODELES = {
	Titre = {
		{ cle = "PopCorn", nom = "Majesté du pop-corn", part = 1 },
		{ cle = "Crepes", nom = "Maître des crêpes", part = 1 },
		{ cle = "Cheval", nom = "Pilote de cheval en bois", part = 1 },
		{ cle = "Cibles", nom = "Terreur des cibles en carton", part = 1 },
		{ cle = "Astronaute", nom = "Astronaute de grande roue", part = 1 },
		{ cle = "Guimauve", nom = "Gardien des guimauves", part = 1 },
		{ cle = "Vertige", nom = "Vertige professionnel", part = 1 },
		{ cle = "Gaufres", nom = "Agent secret des gaufres", part = 1 },
		{ cle = "Sortie", nom = "Cherche encore la sortie", part = 1 },
		{ cle = "Fourchette", nom = "Barbe à papa à la fourchette", part = 1 },
		{ cle = "Carrousel", nom = "Fan numéro 1 du carrousel", part = 1 },
		{ cle = "TourGratuit", nom = "Spécialiste du tour gratuit", part = 1 },
		{ cle = "Coussins", nom = "Légende des coussins", part = 1 },
		{ cle = "Voix", nom = "Voix de mégaphone", part = 1 },
		{ cle = "Lucioles", nom = "Cible préférée des lucioles", part = 1 },
		{ cle = "BrasDeFer", nom = "Bras de fer avec une gaufre", part = 1 },
		{ cle = "Confettis", nom = "Confettis plein les poches", part = 1 },
		{ cle = "TroisTours", nom = "Trois tours sans vertige", part = 1 },
		{ cle = "DernierePart", nom = "Dernière part de crêpe", part = 1 },
		{ cle = "Cabine", nom = "Capitaine de cabine", part = 1 },
	},
	Trainee = { -- « couleurs » : douces, jamais fluo
		{ cle = "Etoiles", nom = "Petites étoiles", part = 1, couleurs = { "FFE9A8", "FFFFFF" } },
		{ cle = "Bulles", nom = "Bulles de savon", part = 1, couleurs = { "BFEFFF", "E4D4FF" } },
		{ cle = "Petales", nom = "Pétales", part = 1, couleurs = { "FFB3D1", "FFE3EE" } },
		{ cle = "Confettis", nom = "Confettis", part = 1, couleurs = { "FF8FB8", "FFD86B", "7FD8E8", "A98BFF" } },
		{ cle = "Lucioles", nom = "Lucioles", part = 1, couleurs = { "FFE08A", "C8F08A" } },
		{ cle = "Nuages", nom = "Petits nuages", part = 1, couleurs = { "F4F1FF", "D9D2FF" } },
	},
	Aura = {
		{ cle = "Doree", nom = "Anneau doré", part = 1, couleurs = { "E9B44C", "FFE3A3" } },
		{ cle = "Lune", nom = "Lune bleue", part = 1, couleurs = { "9CC4FF", "E6F0FF" } },
		{ cle = "ArcEnCiel", nom = "Arc-en-ciel pastel", part = 1, couleurs = { "FFB3B3", "FFE3A3", "B8F0C8", "A8D8FF", "D9C2FF" } },
		{ cle = "Fleurs", nom = "Couronne de fleurs", part = 1, couleurs = { "FFB3D1", "FFF3C4", "B8F0C8" } },
		{ cle = "Constellation", nom = "Constellation", part = 1, couleurs = { "CFE4FF", "8FA8FF" } },
	},
}

-- 5. Boutique en Robux. Colle ici les identifiants créés sur le Creator Hub (0 = « Bientôt »).
-- « robux » : le prix à écrire là-bas. Le jeu, lui, affiche celui que Roblox demande à chaque joueur.
-- Un seul achat pour toujours : des « passes ».
Config.PASS = {
	{ id = 0, cle = "Fly", nom = "Fly", robux = 299, texte = "Vole doucement au-dessus de la fête. Le vol se coupe pendant les activités." },
	{ id = 0, cle = "VIP", nom = "VIP", robux = 499, texte = "Le badge VIP à côté de ton pseudo, et le Fly compris." },
	{ id = 0, cle = "Chapeau", nom = "Chapeau de magicien", robux = 149 },
	{ id = 0, cle = "Commandes", nom = "Commandes amusantes", robux = 399 },
	{ id = 0, cle = "Monture", nom = "Monture", robux = 249 },
	{ id = 0, cle = "Pancarte", nom = "Pancarte", robux = 79 },
	{ id = 0, cle = "Danses", nom = "Danses", robux = 99 },
	{ id = 0, cle = "Soutien", nom = "Soutien", robux = 49 },
}
-- Un achat par modèle, choisi avant de payer : des « produits pour développeurs », un par sorte.
Config.ESSAI_BOUTIQUE = 10 -- secondes pour essayer sur soi, gratuitement
Config.PRODUITS = {
	{ id = 0, cle = "Titre", nom = "Titre", robux = 49 },
	{ id = 0, cle = "Trainee", nom = "Traînée de pas", robux = 99 },
	{ id = 0, cle = "Aura", nom = "Aura", robux = 129 },
}

-- 6. Animations : plus loin que cette distance, on ne garde que la rotation des manèges.
Config.DISTANCE_ANIMATIONS = 150

-- 7. Réglages oui ou non que chaque joueur peut changer, et que le serveur garde.
Config.REGLAGES = { "AnimReduites", "SansMusique", "SansSons", "SansMegaphone", "SansTalents", "SansVitesse", "SansSaut", "SansBadge" }

return Config
