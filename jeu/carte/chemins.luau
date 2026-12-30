-- Les chemins vus du dessus, en studs : x vers la droite, z vers l'entrée. Des droites et de vrais angles ; chacun mène à un lieu.
-- Au centre, une boucle passe devant les stands. Plus loin, la promenade fait le tour de la fête. Des allées droites les relient.
-- carte/Sol.luau les pose, construire.luau les donne à Blender (poses.json), essais/plan.luau vérifie que rien ne les bouche.
return {
	{ nom = "Boucle", largeur = 11, ferme = true, points = { { -36, -59 }, { 36, -59 }, { 72, -23 }, { 72, 40 }, { 32, 80 }, { -32, 80 }, { -60, 52 }, { -60, -35 } } },
	{ nom = "Promenade", largeur = 9, ferme = true, points = { { -104, -126 }, { 104, -126 }, { 134, -96 }, { 134, 112 }, { 104, 142 }, { -104, 142 }, { -134, 112 }, { -134, -96 } } },
	-- De la place (son bord est à 42 studs) à la boucle
	{ nom = "Nord", largeur = 14, points = { { 0, -40.6 }, { 0, -66.5 } } },
	{ nom = "Sud", largeur = 14, points = { { 0, 40.6 }, { 0, 80 } } },
	{ nom = "Ouest", largeur = 12, points = { { -38, -14 }, { -60, -14 } } },
	{ nom = "Est", largeur = 12, points = { { 38, -14 }, { 72, -14 } } },
	-- De la boucle à la promenade
	{ nom = "VersColline", largeur = 8, points = { { -60, 4 }, { -138.4, 4 } } },
	{ nom = "VersEtang", largeur = 8, points = { { 72, 6 }, { 138.4, 6 } } },
	{ nom = "SousLaRoueGauche", largeur = 7, points = { { -27.5, -59 }, { -27.5, -126 } } }, -- les cabines passent au-dessus
	{ nom = "SousLaRoueDroite", largeur = 7, points = { { 27.5, -59 }, { 27.5, -126 } } },
	{ nom = "EntreeGauche", largeur = 7, points = { { -32, 80 }, { -32, 142 } } },
	{ nom = "EntreeDroite", largeur = 7, points = { { 32, 80 }, { 32, 142 } } },
	-- Les sentiers, jusqu'aux endroits calmes. Le même nom que dans Coins.luau : essais/plan.luau vérifie qu'on arrive au milieu du cercle.
	{ nom = "Feu", largeur = 6, points = { { -50.5, 61.5 }, { -84.5, 90.4 } } },
	{ nom = "Talents", largeur = 6, points = { { 56, 56 }, { 76, 76 }, { 76, 90 } } },
	{ nom = "GrandeRonde", largeur = 6, points = { { 0, 80 }, { 0, 104 } } },
	{ nom = "Lampions", largeur = 6, points = { { 116.3, 6 }, { 116.3, 23.5 } } },
	{ nom = "Lanterne", largeur = 6, points = { { -138.4, -66 }, { -151, -66 } } },
	{ nom = "Balcon", largeur = 6, points = { { -27.5, -97.5 }, { -47.5, -97.5 } } },
	{ nom = "Lucioles", largeur = 6, points = { { 27.5, -94 }, { 45.4, -94 } } },
}
