-- Les sons du jeu. Ceux du dossier jeu/sons ont été fabriqués pour toi ; pour les entendre dans Roblox :
-- 1. Dans Studio, menu « Window » > « Asset Manager », bouton d'import : choisis tous les fichiers .ogg de jeu/sons.
-- 2. Attends que Roblox les accepte. Il ne promet aucun délai : souvent moins d'une heure d'après les créateurs, parfois des jours.
-- 3. Clic droit sur un son > « Copy Asset ID », puis colle ce numéro ici à la place du 0 de « id », sur la ligne du même nom.
-- Tant que « id » vaut 0, on entend un petit son fourni par Roblox (« secours »), ou rien pour les musiques.
local PING, BOUTON, CLIC, CLAC, VICTOIRE = 12221990, 12221967, 12221976, 12222140, 12222253

return {
	message = { id = 0, secours = PING, volume = 0.4 },
	bouton = { id = 0, secours = CLIC, volume = 0.3 },
	refus = { id = 0, secours = BOUTON, volume = 0.4, vitesse = 0.6 },
	rebours = { id = 0, secours = BOUTON, volume = 0.4 },
	depart = { id = 0, secours = PING, volume = 0.6, vitesse = 1.5 },
	gagne = { id = 0, secours = VICTOIRE, volume = 0.6 },
	-- Stand de tir
	bouchon = { id = 0, secours = CLAC, volume = 0.5 },
	touche = { id = 0, secours = PING, volume = 0.5, vitesse = 1.25 },
	piege = { id = 0, secours = BOUTON, volume = 0.5, vitesse = 0.5 },
	cloche = { id = 0, secours = VICTOIRE, volume = 0.6, vitesse = 1.2 },
	-- Manèges
	feuArtifice = { id = 0, secours = CLAC, volume = 0.5, vitesse = 0.5 },
	anneau = { id = 0, secours = PING, volume = 0.5, vitesse = 1.4 },
	fanfare = { id = 0, secours = VICTOIRE, volume = 0.6, vitesse = 0.9 },
	-- Mégaphone et débat
	applaudir = { id = 0, secours = CLAC, volume = 0.4, vitesse = 1.3 },
	rire = { id = 0, secours = PING, volume = 0.4, vitesse = 0.8 },
	confettis = { id = 0, secours = CLAC, volume = 0.4, vitesse = 0.8 },
	vote = { id = 0, secours = BOUTON, volume = 0.4, vitesse = 1.3 },
	-- Buvettes et coussins
	plop = { id = 0, secours = CLAC, volume = 0.4, vitesse = 1.6 },
	croquer = { id = 0, secours = CLIC, volume = 0.4, vitesse = 0.7 },
	trinquer = { id = 0, secours = CLAC, volume = 0.4, vitesse = 1.2 },
	pouf = { id = 0, secours = CLIC, volume = 0.3, vitesse = 0.5 },
	-- Feu de camp : une boucle, silencieuse tant que le fichier n'est pas en ligne
	crepitement = { id = 0, volume = 0.3, boucle = true, proche = 8, loin = 40 },
	-- Photomaton
	declic = { id = 0, secours = CLAC, volume = 0.4, vitesse = 1.8 },
	-- Musiques. « proche » et « loin », en studs : à plein volume jusqu'à « proche », plus rien après « loin ».
	musique = { id = 0, volume = 0.35, boucle = true, proche = 50, loin = 150 },
	spectacle = { id = 0, volume = 0.6 },
	talents = { id = 0, volume = 0.5, boucle = true, proche = 30, loin = 75 }, -- pour danser ou chanter sur la scène de talents
}
