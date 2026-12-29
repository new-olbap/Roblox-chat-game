-- Les sons du jeu. Pour mettre les tiens : envoie le fichier du dossier sons/ sur Roblox et colle son numéro dans « id ».
-- Tant que « id » vaut 0, on entend un petit son fourni par Roblox (« secours »), ou rien.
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
	trinquer = { id = 0, secours = PING, volume = 0.4, vitesse = 1.8 },
	pouf = { id = 0, secours = CLIC, volume = 0.3, vitesse = 0.5 },
	-- Musiques, en boucle
	musique = { id = 0, volume = 0.35 },
	spectacle = { id = 0, volume = 0.6 },
}
