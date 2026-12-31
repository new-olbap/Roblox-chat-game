-- Le style « Autocollant » de l'interface, et les couleurs du décor.
-- Seulement des mots et des nombres : ce fichier sert aussi à construire.luau, hors de Roblox.
local function famille(nom: string): string
	return `rbxasset://fonts/families/{nom}.json`
end

local Style = {
	-- 1. L'interface : trois couleurs, plus ou moins transparentes, et deux polices. Rien d'autre.
	papier = "FFFFFF",
	encre = "0B1238",
	vif = "FFDD00",
	policeTitre = famille("Bangers"), -- boutons, titres, nombres
	graisseTitre = "Regular",
	policeTexte = famille("RobotoCondensed"), -- les phrases
	graisseTexte = "Bold",

	-- Les dessins des autocollants. Le jeu les fabrique lui-même en arrivant : tu n'as rien à faire.
	-- Dans un jeu publié, il faut pour cela « Allow Mesh / Image APIs » (Studio, Experience Settings, Security).
	-- Si tu préfères t'en passer : dans Studio, « Asset Manager », importe les trois images de jeu/icones, puis colle leurs numéros ici.
	planches = { normal = 0, appuye = 0, desactive = 0 },

	-- 2. Le décor : les quatre couleurs de la fête, dans cet ordre
	rouge = "D93A30",
	jaune = "F2B33D",
	canard = "2E8C93",
	grenat = "A8322C",
} :: any

-- Tout pour peindre l'enseigne d'une attraction à sa couleur : lettres crème, entourées de cette couleur, sur un panneau bleu nuit.
-- coin, bord et trait du cadre : en pixels ; contours (du dedans vers le dehors) et ombres : en part de la taille des lettres ;
-- marge : part du panneau à laisser libre au-dessus des lettres, car l'accent de « À » dépasse dans cette police.
function Style.enseigne(couleur: string): any
	return {
		police = Style.policeTitre,
		graisse = Style.graisseTitre,
		fond = "1A2450",
		coin = 0,
		bord = couleur,
		trait = 8,
		marge = 0.19,
		couleur = "FFF3DC",
		contours = { { couleur = couleur, trait = 0.05 } },
		ombres = { { couleur = "0B1238", flou = 0.12, y = 0.05, clair = 0.4 } },
	}
end

return Style
