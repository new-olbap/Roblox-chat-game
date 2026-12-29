-- Réglages des coins détente. L'emplacement de chaque coin est dans jeu/carte/Coins.luau.
return {
	-- Un coussin quand quelqu'un est assis dessus, comparé à sa forme normale
	ECRASE = 0.72, -- hauteur
	ELARGI = 1.08, -- largeur
	REBOND = 0.35, -- secondes pour s'écraser, et pour reprendre sa forme

	-- Le vent dans les touffes et les fleurs
	PENCHE = 6, -- degrés, au plus fort
	RAFALE = 4, -- secondes d'une rafale à la suivante

	-- Les lucioles
	PROMENADE = 24, -- secondes pour refaire le même chemin
	ESPACE = 5, -- studs : elles s'écartent de qui passe plus près

	-- Plus loin que ça, plus rien ne bouge. Les coins sont à 60 studs l'un de l'autre : un seul bouge à la fois.
	PORTEE = 30,
}
