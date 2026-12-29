-- Style des enseignes, des écrans et des boutons. Les 5 styles sont dessinés dans apercus/styles.png.
-- Seulement des mots et des nombres : ce fichier sert aussi à construire.luau, hors de Roblox.

local NUMERO = 1 -- LE numéro à changer, de 1 à 5

-- Les néons du décor, les mêmes dans tous les styles.
local ROSE, JAUNE, CYAN, VIOLET = "FF2F92", "FFE14D", "21D4FD", "8B5CFF"

local function famille(nom: string): string
	return `rbxasset://fonts/families/{nom}.json`
end

-- Dans chaque style :
-- · nuit = fond des fenêtres, texte = ce qu'on y lit, fort = bouton principal, doux = autres boutons ;
-- · echelle : à TextSize égal, les polices n'ont pas la même taille à l'œil, ce facteur les remet d'accord ;
-- · titre et enseigne : contours du dedans vers le dehors, puis ombres ; mesures en part de la taille des lettres ;
-- · fenetre et boutons : mesures en pixels ; coin, bord et trait du cadre d'une enseigne : en pixels aussi ;
-- · clair : 0 = lumière pleine (ou rien d'écrit), 1 = invisible ;
-- · marge : part du panneau à laisser libre au-dessus des lettres (UIPadding.PaddingTop), car « À » dépasse dans certaines polices ;
-- · « * » = la couleur de l'attraction, que Style.enseigne remplace.
local STYLES = {
	{
		nom = "Tube néon",
		policeTitre = famille("FredokaOne"),
		graisseTitre = "Regular",
		echelleTitre = 1,
		policeTexte = famille("Nunito"),
		graisseTexte = "ExtraBold",
		echelleTexte = 1.13,
		nuit = "171136",
		texte = "FFFFFF",
		fort = "C41869",
		doux = "2C2163",
		titre = {
			couleur = "FFF0FA",
			contours = { { couleur = ROSE, trait = 0.05 } },
			ombres = { { couleur = ROSE, flou = 0.5 }, { couleur = ROSE, flou = 1.3, clair = 0.35 } },
		},
		enseigne = {
			fond = "1B1440",
			coin = 30,
			marge = 0,
			bord = "*",
			trait = 8,
			couleur = "FFFFFF",
			contours = { { couleur = "*", trait = 0.05 } },
			ombres = { { couleur = "*", flou = 0.35 }, { couleur = "*", flou = 0.9, clair = 0.3 } },
		},
		fenetre = { coin = 20, bord = CYAN, trait = 3, ombres = { { couleur = CYAN, flou = 28, clair = 0.35 } } },
		boutonFort = { texte = "FFFFFF", coin = 24, bord = "FF9CCB", trait = 2, ombres = { { couleur = ROSE, flou = 18, clair = 0.1 } } },
		boutonDoux = { texte = "FFFFFF", coin = 24, bord = CYAN, trait = 2, ombres = {} },
	},
	{
		nom = "Bonbon",
		policeTitre = famille("LuckiestGuy"),
		graisseTitre = "Regular",
		echelleTitre = 0.9,
		policeTexte = famille("FredokaOne"),
		graisseTexte = "Regular",
		echelleTexte = 1,
		nuit = "2B1155",
		texte = "FFFFFF",
		fort = JAUNE,
		doux = "7A52EA",
		titre = {
			couleur = JAUNE,
			contours = { { couleur = "4A0F6B", trait = 0.05 }, { couleur = ROSE, trait = 0.11 } },
			ombres = {},
		},
		enseigne = {
			fond = "2B1155",
			coin = 40,
			marge = 0.27,
			bord = "FFFFFF",
			trait = 8,
			couleur = "*",
			contours = { { couleur = "4A0F6B", trait = 0.06 }, { couleur = "FFFFFF", trait = 0.11 } },
			ombres = {},
		},
		fenetre = { coin = 24, bord = ROSE, trait = 4, ombres = { { couleur = "8E1257", flou = 0, y = 8 } } },
		boutonFort = { texte = "3A1060", coin = 18, bord = "FFF6C2", trait = 2, ombres = { { couleur = "D98A00", flou = 0, y = 5 } } },
		boutonDoux = { texte = "FFFFFF", coin = 18, bord = "B9A0FF", trait = 2, ombres = { { couleur = "452A9E", flou = 0, y = 5 } } },
	},
	{
		nom = "Affiche",
		policeTitre = famille("Bangers"),
		graisseTitre = "Regular",
		echelleTitre = 1.1,
		policeTexte = famille("Montserrat"),
		graisseTexte = "Bold",
		echelleTexte = 1,
		nuit = "16122E",
		texte = "FFFFFF",
		fort = JAUNE,
		doux = "D8CCFF",
		titre = { couleur = JAUNE, contours = {}, ombres = {} },
		enseigne = { fond = "*", coin = 8, marge = 0.19, bord = "FFFFFF", trait = 8, couleur = "1B1338", contours = {}, ombres = {} },
		fenetre = { coin = 6, bord = JAUNE, trait = 5, ombres = { { couleur = JAUNE, flou = 30, clair = 0.5 } } },
		boutonFort = { texte = "1B1338", coin = 6, bord = "FFFFFF", trait = 3, ombres = { { couleur = JAUNE, flou = 22, clair = 0.25 } } },
		boutonDoux = { texte = "1B1338", coin = 6, bord = "FFFFFF", trait = 3, ombres = {} },
	},
	{
		nom = "Arcade",
		policeTitre = famille("Sarpanch"),
		graisseTitre = "Bold",
		echelleTitre = 1.15,
		policeTexte = famille("Ubuntu"),
		graisseTexte = "Bold",
		echelleTexte = 1,
		nuit = "0E0B2E",
		texte = "FFFFFF",
		fort = ROSE,
		doux = "0E0B2E",
		titre = { couleur = CYAN, contours = {}, ombres = { { couleur = "4B22B8", flou = 0, x = 0.045, y = 0.045 } } },
		enseigne = {
			fond = "0E0B2E",
			coin = 0,
			marge = 0,
			bord = "*",
			trait = 8,
			couleur = "*",
			contours = {},
			ombres = { { couleur = "4B22B8", flou = 0, x = 0.06, y = 0.06 } },
		},
		fenetre = { coin = 0, bord = CYAN, trait = 4, ombres = { { couleur = VIOLET, flou = 0, x = 7, y = 7 } } },
		boutonFort = { texte = "12082E", coin = 0, bord = "FFFFFF", trait = 2, ombres = { { couleur = VIOLET, flou = 0, x = 5, y = 5 } } },
		boutonDoux = { texte = CYAN, coin = 0, bord = CYAN, trait = 2, ombres = { { couleur = VIOLET, flou = 0, x = 5, y = 5 } } },
	},
	{
		nom = "Guinguette",
		policeTitre = famille("PermanentMarker"),
		graisseTitre = "Regular",
		echelleTitre = 1.1,
		policeTexte = famille("PatrickHand"),
		graisseTexte = "Regular",
		echelleTexte = 1.3,
		nuit = "2A1840",
		texte = "FFF6E0",
		fort = "FFE9A8",
		doux = "2A1840",
		titre = { couleur = "FFF3D0", contours = {}, ombres = { { couleur = JAUNE, flou = 0.8, clair = 0.45 } } },
		enseigne = {
			fond = "2A1840",
			coin = 60,
			marge = 0,
			bord = "*",
			trait = 8,
			couleur = "FFF3D0",
			contours = {},
			ombres = { { couleur = JAUNE, flou = 0.7, clair = 0.4 } },
		},
		fenetre = { coin = 28, bord = "FFE9A8", trait = 2, ombres = { { couleur = JAUNE, flou = 24, clair = 0.65 } } },
		boutonFort = { texte = "4A1E3F", coin = 24, bord = "FFFFFF", trait = 2, ombres = { { couleur = JAUNE, flou = 18, clair = 0.4 } } },
		boutonDoux = { texte = "FFF6E0", coin = 24, bord = "FFE9A8", trait = 2, ombres = {} },
	},
}

local actif = STYLES[NUMERO] or STYLES[1]
local Style = table.clone(actif) :: any
Style.tous = STYLES
Style.rose, Style.jaune, Style.cyan, Style.violet = ROSE, JAUNE, CYAN, VIOLET

local function teindre(v: any, couleur: string): any
	if type(v) ~= "table" then
		return if v == "*" then couleur else v
	end
	local copie = {}
	for cle, x in v do
		copie[cle] = teindre(x, couleur)
	end
	return copie
end

-- Tout pour peindre l'enseigne d'une attraction à sa couleur : police, graisse, fond, coin, bord, trait,
-- marge, couleur, contours, ombres.
function Style.enseigne(couleur: string): any
	local enseigne = teindre(actif.enseigne, couleur)
	enseigne.police, enseigne.graisse = actif.policeTitre, actif.graisseTitre
	return enseigne
end

return Style
