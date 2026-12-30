-- Buvettes : tous les réglages, les textes, et la règle du mini-jeu. Le serveur et l'appareil font le même calcul.
local Buvettes = {}

Buvettes.PRIX = 10 -- pièces, pour une gourmandise toute prête
Buvettes.COMPTOIR = 16 -- studs : plus loin, on ne peut plus commander
Buvettes.BOUCHEES = 3 -- pour tout manger
Buvettes.REBOND = 0.9 -- s : la gourmandise rebondit sur le comptoir, puis file dans la main

-- Le mini-jeu : un repère va et vient dans une barre, on appuie quand il est dans la zone verte.
Buvettes.ENTREE = 1 -- s pour s'installer avant le premier geste
Buvettes.GESTE = 3 -- s par geste
Buvettes.ZONES = { 0.34, 0.28, 0.22 } -- largeur de la zone verte à chaque geste (1 : toute la barre)
Buvettes.ALLER = 1.2 -- s pour traverser la barre
Buvettes.REUSSITES = 2 -- gestes réussis pour avoir la version maison
Buvettes.PAUSE = 20 -- s entre deux préparations d'un même joueur
Buvettes.DUREE = Buvettes.ENTREE + Buvettes.GESTE * #Buvettes.ZONES -- 10 s

-- Partager
Buvettes.PROCHE = 10 -- studs, pour trinquer ou offrir
Buvettes.ENTRE_TCHINS = 1.5 -- s : assez court pour trinquer avec toute une bande, l'un après l'autre
Buvettes.REPONSE = 10 -- s pour accepter ou refuser
Buvettes.ENTRE_OFFRES = 5 -- s
Buvettes.REFUS = 2 -- après tant de refus ou de silences de la même personne…
Buvettes.TREVE = 600 -- … on ne peut plus rien lui proposer pendant tant de secondes

-- Une buvette pour chacun des premiers plats, de Decor/Buvette1 à Buvette4. « cle » : le nom des modèles, avec « Maison » au bout pour la version décorée.
Buvettes.STANDS = 4
Buvettes.PLATS = {
	{
		cle = "Barbapapa",
		nom = "Barbe à papa",
		une = "une barbe à papa",
		ta = "ta barbe à papa",
		sa = "sa barbe à papa",
		geste = "Enroule !",
		voila = "Voilà ta barbe à papa ! Trinque ou offre-la à quelqu'un.",
		bravo = "Magnifique ! Fais-la goûter à quelqu'un.",
		rate = "Pas mal ! Elle est un peu tordue, mais elle est bonne.",
	},
	{
		cle = "Popcorn",
		nom = "Pop-corn",
		une = "du pop-corn",
		ta = "ton pop-corn",
		sa = "son pop-corn",
		geste = "Secoue !",
		voila = "Voilà ton pop-corn ! Trinque ou offre-le à quelqu'un.",
		bravo = "Magnifique ! Fais-le goûter à quelqu'un.",
		rate = "Pas mal ! Il est un peu grillé, mais il est bon.",
	},
	{
		cle = "Crepe",
		nom = "Crêpes",
		une = "une crêpe",
		ta = "ta crêpe",
		sa = "sa crêpe",
		geste = "Retourne !",
		voila = "Voilà ta crêpe ! Trinque ou offre-la à quelqu'un.",
		bravo = "Magnifique ! Fais-la goûter à quelqu'un.",
		rate = "Pas mal ! Elle est un peu tordue, mais elle est bonne.",
	},
	{
		cle = "Gaufre",
		nom = "Gaufres",
		une = "une gaufre",
		ta = "ta gaufre",
		sa = "sa gaufre",
		geste = "Ouvre le gaufrier !",
		voila = "Voilà ta gaufre ! Trinque ou offre-la à quelqu'un.",
		bravo = "Magnifique ! Fais-la goûter à quelqu'un.",
		rate = "Pas mal ! Elle est un peu tordue, mais elle est bonne.",
	},
	{ cle = "Guimauve", une = "une guimauve grillée", ta = "ta guimauve", sa = "sa guimauve" }, -- pas à vendre : serveur/Feu.luau
}

-- Le geste en cours, « t » secondes après le début. Rien pendant l'entrée, ni une fois fini.
function Buvettes.geste(t: number): number?
	local n = math.floor((t - Buvettes.ENTREE) / Buvettes.GESTE) + 1
	return if n >= 1 and n <= #Buvettes.ZONES then n else nil
end

-- Où est le repère dans la barre, de 0 à 1. Il repart de la gauche à chaque geste.
function Buvettes.repere(t: number): number
	local u = (t - Buvettes.ENTREE) % Buvettes.GESTE / Buvettes.ALLER % 2
	return if u > 1 then 2 - u else u
end

-- Où commence la zone verte, et sa largeur. Sa place change à chaque partie, sans hasard : les deux côtés connaissent « debut ».
function Buvettes.zone(debut: number, geste: number): (number, number)
	local largeur = Buvettes.ZONES[geste]
	return 0.2 + (debut * 7.31 + geste * 0.37) % 1 * (0.76 - largeur), largeur
end

-- Le geste concerné par un appui, et s'il est réussi. Un cheveu de marge : ce qui a l'air bon à l'écran est bon.
local MARGE = 0.02
function Buvettes.juger(debut: number, heure: number): (number?, boolean)
	local n = Buvettes.geste(heure - debut)
	if not n then
		return nil, false
	end
	local x, bas, largeur = Buvettes.repere(heure - debut), Buvettes.zone(debut, n)
	return n, x >= bas - MARGE and x <= bas + largeur + MARGE
end

return Buvettes